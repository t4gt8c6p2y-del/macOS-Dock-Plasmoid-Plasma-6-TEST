import QtQuick

// Barre ou bouton en Liquid Glass, comme la barre de recherche de l'application
// Réglages : une plaque GlassSlab (même shader, même flou, même liseré) posée
// sur un fond local. Ce fond est une couleur unie (baseColor), avec par-dessus,
// s'il y en a une, la copie de ce qui défile derrière (`scene`) : le verre la
// réfracte sur ses bords, comme la liste qui passe sous la recherche de Réglages.
//
// À poser comme PREMIER enfant de la barre ou du bouton (avant son contenu) : il
// en prend toute la taille (anchors.fill: parent). Sans le shader (fichiers glass/*.qsb absents ou
// refusés), la plaque devient un verre dépoli simple.
Item {
    id: pill

    // Remplit la barre ou le bouton qui le contient.
    anchors.fill: parent

    // Ce qui défile derrière : l'élément copié (le fil de conversation, la liste).
    // Absent : fond uni seulement.
    property Item scene: null
    // Mode sombre (le shader assombrit la teinte) ou clair (il l'éclaircit).
    property bool dark: true
    // Fond du verre. Son opacité (alpha) est celle du verre : le shader rend le verre
    // aussi transparent que ce fond, et laisse voir à travers lui ce qui est derrière
    // la barre. Le shader éclaircit ce fond (mode clair) ou l'assombrit (mode sombre).
    property color baseColor: dark ? Qt.rgba(0.14, 0.14, 0.16, 0.75) : Qt.rgba(1, 1, 1, 0.6)
    // Part de la copie de la scène visible à travers le verre (0..1).
    property real sceneGain: 1
    // Flou et teinte : même échelle que le curseur « Liquid Glass » de
    // Réglages (Apparence). 0 = clair, 1 = dépoli ; rayon du flou = 9 px × valeur.
    property real blurValue: 0.12
    // Rayon des coins (par défaut : la moitié de la hauteur, pastille ronde).
    property real cornerR: height / 2
    // Épaisseur et force de la réfraction (valeurs de la recherche de Réglages).
    property real thickness: 18
    property real strengthMul: 1.1
    // Multiplicateur de la teinte (1 = celle de Réglages).
    property real tintMul: 1
    // Force du reflet des bords (Réglages : 0,225).
    property real rim: 0.225
    // Ombre portée douce sous le verre (Réglages : 0). Utile sur un fond uni et clair,
    // où le verre n'a rien à réfracter.
    property real shadowAmt: 0
    // 1 : bords sans ombrage intérieur (Réglages). 0 : bords légèrement assombris, ce
    // qui donne du relief au verre sur un fond blanc.
    property real flatInner: 1
    // Liseré fin autour du verre (celui de Réglages).
    property bool bordered: true
    property color borderTint: "#8A9AB5"
    // Faux : la copie de la scène n'est plus mise à jour (barre cachée).
    property bool live: true

    // Marge du fond local autour du verre : la réfraction lit au-delà des bords.
    readonly property real margin: 40
    // Shader : d'abord la version « fixed », puis l'autre, puis le verre dépoli.
    property int shaderTry: 0
    property bool glassOk: true
    readonly property url shaderUrl: Qt.resolvedUrl(shaderTry === 0
        ? "glass/liquidglass-fixed.frag.qsb" : "glass/liquidglass.frag.qsb")

    function reposition() {
        if (!pill.scene || pill.width <= 0 || pill.height <= 0) {
            return;
        }
        var origin = pill.mapToItem(pill.scene, 0, 0);
        sceneCopy.sourceRect = Qt.rect(origin.x - pill.margin, origin.y - pill.margin,
            back.width, back.height);
    }

    Component.onCompleted: reposition()
    onWidthChanged: reposition()
    onHeightChanged: reposition()
    onSceneChanged: reposition()
    onVisibleChanged: if (visible) reposition()

    Connections {
        target: pill.parent

        function onXChanged() { pill.reposition(); }
        function onYChanged() { pill.reposition(); }
        function onWidthChanged() { pill.reposition(); }
        function onHeightChanged() { pill.reposition(); }
    }

    Connections {
        target: pill.scene

        function onWidthChanged() { pill.reposition(); }
        function onHeightChanged() { pill.reposition(); }
    }

    // Rattrape ce que les signaux ne disent pas (fenêtre qui s'agrandit, déplacement
    // d'un parent plus haut).
    Timer {
        interval: 300
        repeat: true
        // Inutile dans une fenêtre à l'arrière-plan, réduite ou fermée (les
        // signaux ci-dessus suffisent à y suivre les déplacements).
        running: pill.visible && pill.scene !== null && pill.Window.active
        onTriggered: pill.reposition()
    }

    // Fond local : couleur unie, puis la copie de la scène par-dessus.
    Item {
        id: back

        visible: pill.glassOk
        x: -pill.margin
        y: -pill.margin
        width: pill.width + 2 * pill.margin
        height: pill.height + 2 * pill.margin

        Rectangle {
            anchors.fill: parent
            color: pill.baseColor
        }

        ShaderEffectSource {
            id: sceneCopy

            anchors.fill: parent
            visible: pill.scene !== null
            opacity: pill.sceneGain
            sourceItem: pill.scene
            live: pill.live && pill.visible
            smooth: true
        }
    }

    ShaderEffectSource {
        id: backSource

        sourceItem: pill.glassOk ? back : null
        hideSource: true
        live: pill.live && pill.visible
        mipmap: true
        visible: false
    }

    GlassSlab {
        anchors.fill: parent
        glass: pill.glassOk
        shaderUrl: pill.shaderUrl
        dark: pill.dark
        src: backSource
        srcSize: Qt.size(back.width, back.height)
        origin: Qt.point(pill.margin, pill.margin)
        baseColor: pill.baseColor
        cornerR: pill.cornerR
        thickness: pill.thickness
        strengthMul: pill.strengthMul
        liquid: 1.0
        rim: pill.rim
        grain: 0.03
        tint: 0.1 + Math.max(0, Math.min(1, pill.blurValue)) * 0.8
        tintMul: pill.tintMul
        blurPx: Math.max(0, Math.min(1, pill.blurValue)) * 9
        shadowAmt: pill.shadowAmt
        flatInner: pill.flatInner
        onFailed: {
            if (pill.shaderTry === 0) {
                pill.shaderTry = 1;
            } else {
                pill.glassOk = false;
            }
        }

        CornerBorder {
            z: 2
            anchors.fill: parent
            visible: pill.bordered && pill.glassOk
            cornerR: pill.cornerR
            dark: pill.dark
            tint: pill.borderTint
            amount: 1
            lineW: 0.8
        }
    }
}
