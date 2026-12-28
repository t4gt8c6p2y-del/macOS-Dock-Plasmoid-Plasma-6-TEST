pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects

// Le verre du Dock calculé par la carte graphique.
//
// Ce qui se trouve derrière le Dock est reconstitué dans une « scène » : le
// fond d'écran à sa place sur l'écran, puis les fenêtres qui passent derrière,
// capturées par des flux PipeWire (comme les aperçus des icônes). Cette scène
// est floutée par le flou « optimisé » (image réduite puis gaussien : shaders
// fineblur et finetent) ; pour le Liquid Glass, l'image floutée est ensuite
// déformée sur les bords par un petit shader (glassrefract.frag.qsb). Ces
// shaders sont compilés par install.sh. Rien ne passe par KWin.
//
// Quand le flou est actif, l'image est FIGÉE : les captures ne tournent que le
// temps de la prendre, puis sont fermées. Elle est reprise quand une fenêtre
// derrière le verre apparaît, bouge, change de taille ou de place dans
// l'empilement (et quand le fond d'écran change). Tant qu'une fenêtre bouge, le
// verre la suit en direct. Une vidéo derrière reste en revanche immobile.
Item {
    id: gpu

    // Fenêtres derrière le Dock : [{ id, x, y, w, h }], du dessous au dessus,
    // en coordonnées écran (fournies par DockBackground via GlassLayer).
    property var windows: []
    // Position du Dock à l'écran (coin supérieur gauche).
    property real originX: 0
    property real originY: 0
    // Réglages du verre (voir DockBackground.glassConfig).
    property var cfg: ({})
    // Position du curseur sur le verre, en 0..1 (-1 : absent). Sert au reflet de
    // coin du Liquid Glass du menu d'applications.
    property real mouseU: -1
    property real mouseV: -1
    // Rayon des coins imposé pendant une animation (-1 : celui des réglages),
    // sans reconfigurer tout le verre à chaque image.
    property real radiusOverride: -1

    // Vrai quand le verre peut être affiché : fond d'écran chargé, ou image
    // déjà prise (le fond d'écran peut alors avoir été libéré).
    readonly property bool ready: wallpaper.status === Image.Ready
        || (freezes && hasImage)
    // Le fond d'écran décodé occupe de la mémoire (processeur et carte
    // graphique). Une fois l'image figée, il ne sert plus : il est libéré
    // après 30 s et relu à la prise suivante.
    property bool wallpaperReleased: false
    // Spotlight (cfg.releaseHidden) : rien n'est gardé quand il est fermé, le
    // fond est de toute façon différent à chaque ouverture.
    readonly property bool wallpaperDropped: wallpaperReleased
        || (Boolean(cfg.releaseHidden) && !windowShown)
    // Vrai si le shader du Liquid Glass n'a pas pu être chargé : GlassLayer
    // bascule alors sur le calcul par le processeur.
    property bool shaderFailed: false
    // Vrai si le shader du Liquid Glass du menu d'applications (glassliquid)
    // n'a pas pu être chargé : le verre reprend alors le shader d'origine, avec
    // les réglages d'origine (épaisseur, force, profil…), sans passer par le
    // processeur.
    property bool liquidFailed: false
    // Vrai quand la fenêtre du Dock est affichée : sinon les flux de capture
    // restent éteints.
    // Faux quand la surface qui porte ce verre est cachée (par exemple la fenêtre
    // de conversation du Spotlight tant qu'on n'y est pas) : ses flux de capture
    // restent éteints. Chaque verre ouvre ses propres flux, un par fenêtre
    // derrière lui, et chacun garde une image d'écran entier en mémoire : d'où
    // l'image figée (voir plus bas).
    property bool active: true
    readonly property bool windowShown: active && Window.window !== null
        && Window.window !== undefined && Window.window.visible

    // Le verre n'apparaît qu'une fois les fenêtres derrière le Dock capturées
    // (sinon on verrait un instant le fond d'écran seul, par exemple quand le
    // Dock réapparaît au-dessus d'une fenêtre agrandie). Au bout de 1,2 s, il
    // s'affiche de toute façon.
    // Toutes les captures ont livré une image.
    readonly property bool captureIdle: liveLoader.item
        ? (liveLoader.item.evaluated && liveLoader.item.pendingCount === 0)
        : true
    // Aucune fenêtre ne touche le Dock : rien à attendre.
    readonly property bool nothingToCapture: liveLoader.item
        ? (liveLoader.item.evaluated && liveLoader.item.activeCount === 0)
        : true
    // Une capture annonce « prête » un peu avant que son image soit à l'écran :
    // on laisse passer un court instant avant d'afficher le verre.
    property bool captureHeld: false
    readonly property bool windowsReady: windowShown && captureIdle
        && (nothingToCapture || captureHeld)
    onCaptureIdleChanged: {
        if (!captureIdle) {
            captureHeld = false;
        }
    }
    property bool settleTimedOut: false
    property bool settled: false
    // Vrai quand ce verre est affiché pour de bon : le fond de l'autre fenêtre
    // du Dock (Basis / Overlay) peut alors s'effacer sans que l'on voie un trou
    // (voir DockBackground.glassHandoffReady).
    readonly property bool handoffReady: settled
    // Durée du fondu d'apparition (0 : instantané, pour le passage d'une fenêtre
    // du Dock à l'autre).
    readonly property int fadeMs: cfg.fadeMs === undefined
        ? 160 : Number(cfg.fadeMs)
    readonly property bool glassReady: ready && windowShown
        && (windowsReady || settleTimedOut) && (!freezes || hasImage)
    onGlassReadyChanged: {
        if (glassReady) {
            settled = true;
        }
    }
    onWindowShownChanged: {
        if (windowShown) {
            refreshScene();
        } else {
            settled = false;
            settleTimedOut = false;
            captureHeld = false;
            freezeTimer.stop();
            capturing = false;
            freezing = false;
            grabExpired = false;
            hasImage = false;
            // Dock : relu pendant qu'il est caché, pour réapparaître sans délai.
            wallpaperReleased = false;
        }
    }

    // --- L'image figée ------------------------------------------------------------
    // Sans flou, pas d'image figée : le verre est clair, une vidéo arrêtée
    // derrière lui se verrait comme un défaut.
    readonly property bool freezes: blurOn || slab
    // Les flux de capture sont ouverts (l'image est en train d'être reprise).
    property bool capturing: false
    // Une capture n'est pas arrivée à temps : on prend l'image sans elle.
    property bool grabExpired: false
    // Dernière prise en cours, avant de fermer les flux.
    property bool freezing: false
    // Une image a été prise depuis le dernier affichage.
    property bool hasImage: false
    property int freezeRetries: 0
    // L'image suit la scène en direct.
    readonly property bool grabbing: capturing && windowShown
        && wallpaper.status === Image.Ready && (windowsReady || grabExpired)

    // Tout ce qui change l'image : zone lue, fond d'écran et fenêtres qui la
    // touchent (dans l'ordre d'empilement).
    readonly property string sceneKey: {
        var left = Math.round(grabX);
        var top = Math.round(grabY);
        var right = left + Math.round(grabWidth);
        var bottom = top + Math.round(grabHeight);
        var parts = [left, top, right, bottom, String(wallpaperInfo.source),
            wallpaperInfo.fillMode, wallpaperInfo.width, wallpaperInfo.height,
            String(cfg.underlay)];
        var list = windows || [];
        for (var i = 0; i < list.length; ++i) {
            var w = list[i];
            if (w && w.w > 1 && w.h > 1 && w.x < right && w.x + w.w > left
                    && w.y < bottom && w.y + w.h > top) {
                parts.push(String(w.id), w.x, w.y, w.w, w.h);
            }
        }
        return parts.join("|");
    }
    onSceneKeyChanged: refreshScene()
    onFreezesChanged: refreshScene()
    Component.onCompleted: refreshScene()

    function refreshScene() {
        if (!windowShown) {
            return;
        }
        wallpaperReleased = false;
        freezeTimer.stop();
        freezing = false;
        freezeRetries = 0;
        grabExpired = false;
        capturing = true;
        if (grabbing) {
            freezeTimer.restart();
        }
    }

    onGrabbingChanged: {
        if (grabbing) {
            hasImage = true;
            frozen.scheduleUpdate();
            freezeTimer.restart();
        } else {
            freezeTimer.stop();
        }
    }

    // Plus rien ne bouge : une dernière prise, puis les flux sont fermés.
    Timer {
        id: freezeTimer

        interval: 500
        onTriggered: {
            if (!gpu.freezes || !gpu.grabbing) {
                return;
            }
            // Une capture tarde encore : on lui laisse un peu de temps.
            if (!gpu.windowsReady && gpu.freezeRetries < 4) {
                ++gpu.freezeRetries;
                freezeTimer.restart();
                return;
            }
            gpu.freezing = true;
            frozen.scheduleUpdate();
        }
    }

    Timer {
        interval: 1000
        running: gpu.freezes && gpu.capturing && !gpu.grabbing
        onTriggered: gpu.grabExpired = true
    }
    Timer {
        interval: 30000
        running: gpu.freezes && gpu.windowShown && gpu.hasImage
            && !gpu.capturing && !gpu.wallpaperReleased
        onTriggered: gpu.wallpaperReleased = true
    }
    // Jamais tout à fait 0 : un élément transparent n'est plus dessiné, et la
    // scène des fenêtres ne se mettrait plus à jour.
    opacity: settled || glassReady ? 1.0 : 0.01
    Behavior on opacity {
        NumberAnimation { duration: gpu.fadeMs }
    }

    Timer {
        // Marge de sécurité entre « la capture annonce une image » et « cette
        // image est à l'écran » : sans elle, on verrait un instant le fond
        // d'écran seul. C'est la partie la plus visible du délai avant que le
        // flou et le Liquid Glass n'apparaissent quand le Dock réapparaît au-
        // dessus d'une fenêtre agrandie ; 120 ms suffisent (elle était de 300).
        interval: 120
        running: gpu.windowShown && gpu.captureIdle && !gpu.nothingToCapture
        onTriggered: gpu.captureHeld = true
    }

    Timer {
        interval: 1200
        running: gpu.windowShown && !gpu.settled && !gpu.settleTimedOut
        onTriggered: gpu.settleTimedOut = true
    }

    readonly property bool refraction: Boolean(cfg.refraction)
    // Verre de l'application Réglages (GlassSlab + shader liquidglass) demandé
    // par la barre de recherche du Spotlight : le fond d'écran et les fenêtres
    // derrière sont lus tels quels par ce shader, qui les floute légèrement et
    // les réfracte sur les bords. S'il ne peut pas être chargé, le verre
    // d'origine reprend la main.
    readonly property bool slab: Boolean(cfg.slab) && !slabFailed
    property bool slabFailed: false
    property int slabTry: 0
    readonly property url slabShader: Qt.resolvedUrl(slabTry === 0
        ? "glass/liquidglass-fixed.frag.qsb" : "glass/liquidglass.frag.qsb")
    // Vrai quand ce verre est affiché pour de bon : les fonds de secours de la
    // barre (dégradé noir) peuvent alors s'effacer.
    readonly property bool slabActive: slab && settled
    // Flou et teinte : même échelle que le curseur « Liquid Glass » de Réglages.
    readonly property real slabBlur: Math.max(0, Math.min(1,
        Number(cfg.slabBlur === undefined ? 0.12 : cfg.slabBlur)))
    // Liquid Glass « Snell sur un dôme » (shader glassliquid) demandé par le
    // menu d'applications du Spotlight.
    readonly property bool liquid: refraction && Boolean(cfg.liquid)
        && !liquidFailed
    // Flou : rayon en pixels (l'écart type du gaussien en vaut la moitié).
    readonly property real blurRadius:
        Math.min(64, Math.max(0, Number(cfg.blur || 0)))
    readonly property bool blurOn: blurRadius > 0.064 && !slab
    readonly property real blurSigma: Math.max(0.35, blurRadius * 0.5)
    // Réduction de l'image avant le flou, choisie pour que l'écart type y reste
    // de 3 texels au plus.
    readonly property int fineDiv: !blurOn || blurSigma <= 1.5 ? 1
        : (blurSigma <= 6 ? 2 : (blurSigma <= 12 ? 4
        : (blurSigma <= 24 ? 8 : 16)))
    readonly property real cornerRadius:
        radiusOverride >= 0 ? radiusOverride : Number(cfg.radius || 0)
    readonly property real thickness: Math.max(2, Number(cfg.thickness || 16))
    readonly property real lensStrength: Number(cfg.strength === undefined
        ? 1 : cfg.strength)
    readonly property var wallpaperInfo: ({
        "source": String(cfg.source || ""),
        "fillMode": cfg.fillMode === undefined ? 2 : Number(cfg.fillMode),
        "width": Number(cfg.screenWidth || 0),
        "height": Number(cfg.screenHeight || 0)
    })

    // Marge autour du Dock : le flou et la réfraction lisent au-delà des bords.
    // Le verre de Réglages lit jusqu'à une cinquantaine de pixels au-delà des bords.
    readonly property real pad: slab ? 56 : Math.min(220, Math.max(8,
        Math.ceil(blurRadius * 1.5) + 8
        + (refraction && !liquid
            ? Math.ceil(thickness * lensStrength * 1.6) : 0)))

    function fileUrl(path) {
        var text = String(path || "");
        if (text.length > 0 && text.indexOf("://") < 0
                && text.charAt(0) === "/") {
            return "file://" + text;
        }
        return text;
    }

    // Zone (écran) la plus grande que le fond puisse couvrir, ou vide. Quand
    // elle est donnée, la scène est construite à cette taille une fois pour
    // toutes : pendant que le Dock grandit sous le pointeur, ses textures ne
    // sont pas réallouées et le flou n'est pas recalculé, seul le contour du
    // verre change. La zone doit être centrée sur le fond.
    property rect stableArea: Qt.rect(0, 0, 0, 0)
    readonly property bool stableScene: stableArea.width > 0
        && stableArea.width >= width && stableArea.height >= height
    // Coin (écran) et taille de la scène, puis sa place dans ce verre.
    readonly property real sceneX: (stableScene ? stableArea.x : originX) - pad
    readonly property real sceneY: (stableScene ? stableArea.y : originY) - pad
    readonly property real sceneWidth:
        (stableScene ? stableArea.width : width) + 2 * pad
    readonly property real sceneHeight:
        (stableScene ? stableArea.height : height) + 2 * pad
    readonly property real sceneLeft: stableScene ? sceneX - originX : -pad
    readonly property real sceneTop: stableScene ? sceneY - originY : -pad

    // Zone (écran) dans laquelle le verre se déplace ou change de taille
    // (Spotlight), ou vide : l'image est prise une fois sur toute cette zone, et
    // le verre y découpe sa partie, sans la reprendre à chaque étape.
    property rect grabArea: Qt.rect(0, 0, 0, 0)
    readonly property real grabSlack: 32
    readonly property bool cropped: !stableScene && grabArea.width > 0
        && originX >= grabArea.x - grabSlack
        && originY >= grabArea.y - grabSlack
        && originX + width <= grabArea.x + grabArea.width + grabSlack
        && originY + height <= grabArea.y + grabArea.height + grabSlack
    // Zone lue (écran) : la scène, ou la zone de déplacement avec ses marges.
    readonly property real grabX: cropped
        ? Math.round(grabArea.x - grabSlack - pad) : sceneX
    readonly property real grabY: cropped
        ? Math.round(grabArea.y - grabSlack - pad) : sceneY
    readonly property real grabWidth: cropped
        ? Math.ceil(grabArea.width + 2 * (grabSlack + pad)) : sceneWidth
    readonly property real grabHeight: cropped
        ? Math.ceil(grabArea.height + 2 * (grabSlack + pad)) : sceneHeight

    // Image lue par les shaders du verre : la zone de la scène, floutée. Sans
    // flou, c'est la scène elle-même.
    readonly property Item glassSource: cropped ? croppedTex
        : (!blurOn ? frozen : (fineDiv >= 4 ? upTex : vTex))
    readonly property size fineSize: Qt.size(
        Math.max(2, Math.ceil(grabWidth / fineDiv)),
        Math.max(2, Math.ceil(grabHeight / fineDiv)))

    // --- La scène : le fond d'écran et les fenêtres ---------------------------
    // La scène doit rester « visible » pour Qt : un flux de capture PipeWire
    // s'éteint dès que son élément est invisible, et les fenêtres ne seraient
    // alors jamais mises à jour. On la range donc très loin hors de la fenêtre
    // du Dock (on ne voit jamais cette copie, seulement son image floutée).
    Item {
        id: sceneContent

        x: gpu.sceneLeft - 100000
        y: gpu.sceneTop
        width: gpu.grabWidth
        height: gpu.grabHeight

        Image {
            id: wallpaper

            x: -gpu.grabX
            y: -gpu.grabY
            width: gpu.wallpaperInfo.width
            height: gpu.wallpaperInfo.height
            source: gpu.wallpaperDropped
                ? "" : gpu.fileUrl(gpu.wallpaperInfo.source)
            fillMode: gpu.wallpaperInfo.fillMode
            asynchronous: true
            cache: true
            smooth: true
            sourceSize.width: gpu.wallpaperInfo.width
            sourceSize.height: gpu.wallpaperInfo.height
        }

        // Les fenêtres, capturées et posées à leur place réelle. Chargé
        // à part : si le module PipeWire manquait, le verre garderait le fond
        // d'écran seul.
        Loader {
            id: liveLoader

            anchors.fill: parent
            source: "LiveWindows.qml"
            onLoaded: {
                item.windows = Qt.binding(function() {
                    return gpu.windows;
                });
                item.regionX = Qt.binding(function() {
                    return gpu.grabX;
                });
                item.regionY = Qt.binding(function() {
                    return gpu.grabY;
                });
                item.running = Qt.binding(function() {
                    return gpu.windowShown && (!gpu.freezes || gpu.capturing);
                });
            }
        }

        // Voile posé sur le fond d'écran et les fenêtres avant le verre de
        // Réglages : le texte blanc de la barre reste lisible sur un fond clair.
        Rectangle {
            anchors.fill: parent
            visible: gpu.slab
            color: gpu.cfg.underlay !== undefined ? gpu.cfg.underlay : "transparent"
        }
    }

    // Masque aux coins arrondis du Dock (même taille que la scène).
    Item {
        id: maskItem

        x: gpu.sceneLeft
        y: gpu.sceneTop
        width: gpu.sceneWidth
        height: gpu.sceneHeight
        layer.enabled: !gpu.refraction
        visible: false

        Rectangle {
            x: -gpu.sceneLeft
            y: -gpu.sceneTop
            width: gpu.width
            height: gpu.height
            radius: gpu.cornerRadius
            color: "black"
        }
    }

    // La scène dans une texture : c'est elle qui reste quand les flux sont
    // fermés. Les mipmaps servent à la réduire sans crénelage.
    ShaderEffectSource {
        id: frozen

        width: sceneContent.width
        height: sceneContent.height
        sourceItem: sceneContent
        hideSource: true
        live: !gpu.freezes || (gpu.grabbing && !gpu.freezing)
        mipmap: true
        smooth: true
        // Transparente et non « invisible » : voir les textures du flou.
        opacity: 0
        onScheduledUpdateCompleted: {
            if (gpu.freezing) {
                gpu.capturing = false;
                gpu.freezing = false;
            }
        }
    }

    // --- Le flou « optimisé » ------------------------------------------------------
    // Réduction, gaussien horizontal, gaussien vertical, puis (réduction de 4x et
    // plus) un agrandissement doux. Les textures sont petites, et rien n'est
    // recalculé tant que l'image ne change pas. Elles sont transparentes
    // (opacity: 0) et non « visible: false » : Qt tient alors leurs réglages à
    // jour, et elles ne sont calculées que si le verre les lit.
    ShaderEffect {
        id: fineDown

        width: sceneContent.width
        height: sceneContent.height
        visible: false
        property var source: frozen
    }
    ShaderEffectSource {
        id: downTex

        width: sceneContent.width
        height: sceneContent.height
        sourceItem: gpu.blurOn ? fineDown : null
        textureSize: gpu.fineSize
        smooth: true
        opacity: 0
    }
    ShaderEffect {
        id: fineH

        width: sceneContent.width
        height: sceneContent.height
        visible: false
        property var source: downTex
        property real sigma: gpu.blurSigma / gpu.fineDiv
        property vector2d texelStep: Qt.vector2d(1 / gpu.fineSize.width, 0)
        fragmentShader: Qt.resolvedUrl("effects/fineblur.frag.qsb")
        onStatusChanged: gpu.checkBlurShader(status, log)
    }
    ShaderEffectSource {
        id: hTex

        width: sceneContent.width
        height: sceneContent.height
        sourceItem: gpu.blurOn ? fineH : null
        textureSize: gpu.fineSize
        smooth: true
        opacity: 0
    }
    ShaderEffect {
        id: fineV

        width: sceneContent.width
        height: sceneContent.height
        visible: false
        property var source: hTex
        property real sigma: gpu.blurSigma / gpu.fineDiv
        property vector2d texelStep: Qt.vector2d(0, 1 / gpu.fineSize.height)
        fragmentShader: Qt.resolvedUrl("effects/fineblur.frag.qsb")
        onStatusChanged: gpu.checkBlurShader(status, log)
    }
    ShaderEffectSource {
        id: vTex

        width: sceneContent.width
        height: sceneContent.height
        sourceItem: gpu.blurOn ? fineV : null
        textureSize: gpu.fineSize
        smooth: true
        opacity: 0
    }
    ShaderEffect {
        id: fineUp

        width: sceneContent.width
        height: sceneContent.height
        visible: false
        property var source: vTex
        property vector2d halfTexel: Qt.vector2d(0.5 / gpu.fineSize.width,
            0.5 / gpu.fineSize.height)
        fragmentShader: Qt.resolvedUrl("effects/finetent.frag.qsb")
        onStatusChanged: gpu.checkBlurShader(status, log)
    }
    ShaderEffectSource {
        id: upTex

        width: sceneContent.width
        height: sceneContent.height
        sourceItem: gpu.blurOn && gpu.fineDiv >= 4 ? fineUp : null
        textureSize: Qt.size(2 * gpu.fineSize.width, 2 * gpu.fineSize.height)
        smooth: true
        opacity: 0
    }
    // Zone lue plus grande que la scène : on y découpe la partie du verre.
    ShaderEffectSource {
        id: croppedTex

        // Résolution de l'image découpée, par rapport à l'écran.
        readonly property real ratio: !gpu.blurOn ? 1
            : (gpu.fineDiv >= 4 ? 2 : 1) / gpu.fineDiv

        width: sceneContent.width
        height: sceneContent.height
        sourceItem: !gpu.cropped ? null : (!gpu.blurOn ? fineDown
            : (gpu.fineDiv >= 4 ? fineUp : fineV))
        sourceRect: Qt.rect(gpu.sceneX - gpu.grabX, gpu.sceneY - gpu.grabY,
            gpu.sceneWidth, gpu.sceneHeight)
        // Par pas de 16 pixels : la texture n'est pas réallouée à chaque image
        // quand le menu change de hauteur.
        textureSize: Qt.size(16 * Math.ceil(gpu.sceneWidth * ratio / 16),
            16 * Math.ceil(gpu.sceneHeight * ratio / 16))
        smooth: true
        opacity: 0
    }

    // Shader du flou absent (install.sh n'a pas pu le compiler) : chemin de
    // secours par le processeur, comme pour le shader du Liquid Glass.
    function checkBlurShader(status, log) {
        if (status === ShaderEffect.Error) {
            console.warn("macOS Dock: blur shader unavailable:", log);
            shaderFailed = true;
        }
    }

    // Sans Liquid Glass : l'image floutée aux coins arrondis est la forme finale.
    Loader {
        active: !gpu.refraction

        sourceComponent: MultiEffect {
            x: gpu.sceneLeft
            y: gpu.sceneTop
            width: gpu.sceneWidth
            height: gpu.sceneHeight
            source: gpu.glassSource
            autoPaddingEnabled: false
            maskEnabled: true
            maskSource: maskItem
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
    }

    // --- Le Liquid Glass ----------------------------------------------------------
    // Menu d'applications du Spotlight : Liquid Glass « Snell sur un dôme »
    // (shader glassliquid, porté du dépôt liquidglass-kde-widgets).
    Loader {
        active: gpu.liquid

        sourceComponent: ShaderEffect {
            x: gpu.sceneLeft
            y: gpu.sceneTop
            width: gpu.sceneWidth
            height: gpu.sceneHeight

            property var source: gpu.glassSource
            property vector2d regionSize: Qt.vector2d(width, height)
            property vector2d glassSize: Qt.vector2d(gpu.width, gpu.height)
            property real glassRadius: gpu.cornerRadius
            property real glassRoundness: Number(gpu.cfg.roundness === undefined
                ? 5 : gpu.cfg.roundness)
            property real refractThickness: Number(gpu.cfg.liquidThickness === undefined
                ? 35 : gpu.cfg.liquidThickness)
            property real refractIOR: Number(gpu.cfg.ior === undefined
                ? 1.7 : gpu.cfg.ior)
            property real refractScale: Number(gpu.cfg.liquidScale === undefined
                ? 65 : gpu.cfg.liquidScale)
            property real chromaStrength: Number(gpu.cfg.chroma === undefined
                ? 0.3 : gpu.cfg.chroma)
            property vector4d tint: gpu.cfg.tint !== undefined
                ? gpu.cfg.tint : Qt.vector4d(0, 0, 0, 0)
            property vector2d mousePos: Qt.vector2d(gpu.mouseU, gpu.mouseV)
            property real mouseFade: gpu.mouseU >= 0 && gpu.mouseV >= 0 ? 1 : 0
            property real specStrength: Number(gpu.cfg.spec === undefined
                ? 0.7 : gpu.cfg.spec)
            property real ringWidth: Number(gpu.cfg.ringWidth || 0)
            property real ringStrength: Number(gpu.cfg.ringStrength || 0)

            Behavior on mouseFade {
                NumberAnimation { duration: 180; easing.type: Easing.OutQuad }
            }

            fragmentShader: Qt.resolvedUrl("effects/glassliquid.frag.qsb")

            onStatusChanged: {
                if (status === ShaderEffect.Error) {
                    console.warn("macOS Dock: Spotlight Liquid Glass shader unavailable:",
                        log);
                    gpu.liquidFailed = true;
                }
            }
        }
    }

    // Verre de l'application Réglages (barre de recherche du Spotlight).
    Loader {
        anchors.fill: parent
        active: gpu.slab

        sourceComponent: Item {
            GlassSlab {
                anchors.fill: parent
                glass: true
                shaderUrl: gpu.slabShader
                dark: true
                // La scène (fond d'écran + fenêtres), avec des mipmaps : le
                // shader les lit pour flouter.
                src: frozen
                srcSize: Qt.size(sceneContent.width, sceneContent.height)
                origin: Qt.point(gpu.originX - gpu.grabX, gpu.originY - gpu.grabY)
                cornerR: gpu.cornerRadius
                thickness: 18
                strengthMul: 1.1
                liquid: 1.0
                rim: 0.225
                grain: 0.03
                tint: 0.1 + gpu.slabBlur * 0.8
                tintMul: Number(gpu.cfg.slabTintMul === undefined ? 1 : gpu.cfg.slabTintMul)
                blurPx: gpu.slabBlur * 9
                shadowAmt: 0
                flatInner: 1
                onFailed: {
                    if (gpu.slabTry === 0) {
                        gpu.slabTry = 1;
                    } else {
                        console.warn("macOS Dock: Settings glass shader unavailable");
                        gpu.slabFailed = true;
                    }
                }

                CornerBorder {
                    z: 2
                    anchors.fill: parent
                    visible: gpu.cfg.slabBorder !== false
                    cornerR: gpu.cornerRadius
                    dark: true
                    tint: "#8A9AB5"
                    amount: 1
                    lineW: 0.8
                }
            }
        }
    }

    // Verre d'origine (Dock, barre et fenêtre de conversation du Spotlight).
    Loader {
        active: gpu.refraction && !gpu.liquid && !gpu.slab

        sourceComponent: ShaderEffect {
            x: gpu.sceneLeft
            y: gpu.sceneTop
            width: gpu.sceneWidth
            height: gpu.sceneHeight

            property var source: gpu.glassSource
            property vector2d regionSize: Qt.vector2d(width, height)
            property vector2d dockSize: Qt.vector2d(gpu.width, gpu.height)
            property real cornerRadius: gpu.cornerRadius
            property real thickness: gpu.thickness
            property real strength: gpu.lensStrength
            property real dispersion: Number(gpu.cfg.dispersion === undefined
                ? 0.25 : gpu.cfg.dispersion)
            property real profile: Number(gpu.cfg.profile === undefined
                ? 1 : gpu.cfg.profile)
            property real rim: Number(gpu.cfg.rim === undefined
                ? 1 : gpu.cfg.rim)
            // Réservés au Spotlight (le Dock laisse 0 : aucun effet).
            property real ringWidth: Number(gpu.cfg.ringWidth || 0)
            property real ringStrength: Number(gpu.cfg.ringStrength || 0)
            property real ringOnly: gpu.cfg.ringOnly ? 1 : 0
            property vector4d tint: gpu.cfg.tint !== undefined
                ? gpu.cfg.tint : Qt.vector4d(0, 0, 0, 0)

            fragmentShader: Qt.resolvedUrl("effects/glassrefract.frag.qsb")

            onStatusChanged: {
                if (status === ShaderEffect.Error) {
                    console.warn("macOS Dock: Liquid Glass shader unavailable:",
                        log);
                    gpu.shaderFailed = true;
                }
            }
        }
    }
}
