import QtQuick

// Le verre du Dock (voir DockBackground). Chargé à part par un Loader : si les
// modules manquaient, seul le verre disparaîtrait.
//
// Deux façons de le dessiner :
//  - GlassGpu : par la carte graphique (flou « optimisé », image figée tant
//    que rien ne bouge). C'est le chemin normal.
//  - GlassCpu : calcul par le processeur (module natif GlassPane), plus lent.
//    Il ne sert que si le chemin GPU est inutilisable (par exemple le shader du
//    Liquid Glass n'a pas été compilé par install.sh : qsb absent).
Item {
    id: layer

    // Fenêtres derrière le Dock : [{ id, x, y, w, h }], en coordonnées écran.
    property var windows: []
    // Position du Dock à l'écran (coin supérieur gauche).
    property real originX: 0
    property real originY: 0
    // Zone la plus grande que ce verre puisse couvrir (voir GlassGpu).
    property rect stableArea: Qt.rect(0, 0, 0, 0)
    // Zone dans laquelle le verre se déplace (voir GlassGpu.grabArea).
    property rect grabArea: Qt.rect(0, 0, 0, 0)
    // Réglages reçus de DockBackground (voir configure).
    property var cfg: ({})
    // Position du curseur sur le verre, en 0..1 (-1 : absent) : reflet de coin
    // du Liquid Glass du menu d'applications du Spotlight (chemin GPU seulement).
    property real mouseU: -1
    property real mouseV: -1
    // Rayon des coins pendant une animation (-1 : celui de cfg), chemin GPU.
    property real radiusOverride: -1
    // Faux : le verre n'ouvre aucune capture de fenêtre (surface cachée).
    property bool active: true
    // Vrai quand le chemin GPU est inutilisable : on passe au processeur.
    property bool gpuBroken: false

    readonly property bool ready: gpuBroken
        ? (cpuLoader.item ? Boolean(cpuLoader.item.ready) : false)
        : (gpuLoader.item ? Boolean(gpuLoader.item.ready) : false)

    // Vrai quand le verre est affiché pour de bon (voir GlassGpu.handoffReady).
    readonly property bool handoffReady: gpuBroken
        ? true : (gpuLoader.item ? Boolean(gpuLoader.item.handoffReady) : false)

    // Verre de l'application Réglages demandé (et pas refusé) ; affiché pour de
    // bon. Faux sur le chemin processeur.
    readonly property bool slabRequested: gpuBroken ? false
        : (gpuLoader.item ? Boolean(gpuLoader.item.slab) : Boolean(cfg.slab))
    readonly property bool slabActive: gpuBroken ? false
        : (gpuLoader.item ? Boolean(gpuLoader.item.slabActive) : false)

    function configure(settings) {
        cfg = settings;
        if (cpuLoader.item) {
            cpuLoader.item.configure(settings);
        }
    }

    Loader {
        id: gpuLoader

        anchors.fill: parent
        active: !layer.gpuBroken
        source: "GlassGpu.qml"
        onLoaded: {
            item.cfg = Qt.binding(function() {
                return layer.cfg;
            });
            item.windows = Qt.binding(function() {
                return layer.windows;
            });
            item.originX = Qt.binding(function() {
                return layer.originX;
            });
            item.originY = Qt.binding(function() {
                return layer.originY;
            });
            item.stableArea = Qt.binding(function() {
                return layer.stableArea;
            });
            item.grabArea = Qt.binding(function() {
                return layer.grabArea;
            });
            item.active = Qt.binding(function() {
                return layer.active;
            });
            item.mouseU = Qt.binding(function() {
                return layer.mouseU;
            });
            item.mouseV = Qt.binding(function() {
                return layer.mouseV;
            });
            item.radiusOverride = Qt.binding(function() {
                return layer.radiusOverride;
            });
        }
        onStatusChanged: {
            if (status === Loader.Error) {
                console.warn("macOS Dock: GPU glass unavailable, using the CPU path");
                layer.gpuBroken = true;
            }
        }
    }

    Connections {
        target: gpuLoader.item

        function onShaderFailedChanged() {
            if (gpuLoader.item && gpuLoader.item.shaderFailed) {
                layer.gpuBroken = true;
            }
        }
    }

    Loader {
        id: cpuLoader

        anchors.fill: parent
        active: layer.gpuBroken
        source: "GlassCpu.qml"
        onLoaded: {
            item.configure(layer.cfg);
            item.windows = Qt.binding(function() {
                return layer.windows;
            });
            item.originX = Qt.binding(function() {
                return layer.originX;
            });
            item.originY = Qt.binding(function() {
                return layer.originY;
            });
        }
    }
}
