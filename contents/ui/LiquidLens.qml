import QtQuick
import QtQuick.Effects

// Lentille de Liquid Glass d'un bouton ou d'une barre ronde DE LA FENÊTRE : ce
// qui se trouve derrière (le texte de la conversation qui défile) est copié,
// éventuellement flouté, puis déformé sur les bords par le shader de
// réfraction du Dock (glassrefract : lentille, franges de couleur), comme à
// travers un verre bombé. Le fond du bouton (gris translucide) reste celui du
// bouton : la lentille ne fait que déformer le texte qui passe derrière.
//
// À poser comme PREMIER enfant du bouton (avant son pictogramme), qui doit
// être rond (rayon = la moitié du plus petit côté). Sans le shader (qsb absent
// à l'installation), la lentille n'affiche rien : le bouton reste un verre
// gris translucide.
Item {
    id: lens

    // Ce qui défile derrière : l'élément copié (ChatTranscript).
    property Item scene: null
    // Marge autour du bouton lue par la lentille (pixels).
    property real margin: 14
    // Épaisseur du bord réfracteur, force de la déformation, franges de couleur.
    property real thickness: 11
    property real strength: 0.95
    property real dispersion: 0.3
    // Flou de la copie (0 = net, 1 = très flou).
    property real blur: 0
    // Opacité de la copie déformée (le texte vu à travers le verre).
    property real gain: 0.8
    // Rayon des coins (-1 : bouton tout rond, la moitié du plus petit côté).
    property real radius: -1
    // Faux : la copie n'est plus mise à jour (bouton caché).
    property bool live: true

    readonly property bool refracting: fx.status === ShaderEffect.Compiled

    anchors.fill: parent

    function reposition() {
        if (!lens.scene || lens.width <= 0 || lens.height <= 0) {
            return;
        }
        var origin = lens.mapToItem(lens.scene, 0, 0);
        copy.sourceRect = Qt.rect(origin.x - lens.margin, origin.y - lens.margin,
            lens.width + 2 * lens.margin, lens.height + 2 * lens.margin);
    }

    Component.onCompleted: reposition()
    onWidthChanged: reposition()
    onHeightChanged: reposition()
    onSceneChanged: reposition()
    onVisibleChanged: if (visible) reposition()

    Connections {
        target: lens.parent

        function onXChanged() { lens.reposition(); }
        function onYChanged() { lens.reposition(); }
        function onWidthChanged() { lens.reposition(); }
        function onHeightChanged() { lens.reposition(); }
    }

    Connections {
        target: lens.scene

        function onWidthChanged() { lens.reposition(); }
        function onHeightChanged() { lens.reposition(); }
    }

    // Copie de ce qui défile derrière le bouton.
    ShaderEffectSource {
        id: copy

        x: -lens.margin
        y: -lens.margin
        width: lens.width + 2 * lens.margin
        height: lens.height + 2 * lens.margin
        visible: false
        live: lens.live && lens.visible
        sourceItem: lens.scene
        smooth: true
    }

    // Flou de la copie (sans effet quand blur vaut 0).
    MultiEffect {
        id: blurred

        x: -lens.margin
        y: -lens.margin
        width: lens.width + 2 * lens.margin
        height: lens.height + 2 * lens.margin
        source: copy
        autoPaddingEnabled: false
        blurEnabled: lens.blur > 0
        blur: lens.blur
        blurMax: 24
        layer.enabled: true
        visible: false
    }

    ShaderEffect {
        id: fx

        x: -lens.margin
        y: -lens.margin
        width: lens.width + 2 * lens.margin
        height: lens.height + 2 * lens.margin
        visible: lens.refracting && lens.scene !== null
        opacity: lens.gain

        property var source: blurred
        property vector2d regionSize: Qt.vector2d(width, height)
        property vector2d dockSize: Qt.vector2d(lens.width, lens.height)
        property real cornerRadius: lens.radius >= 0
            ? Math.min(lens.radius, Math.min(lens.width, lens.height) / 2)
            : Math.min(lens.width, lens.height) / 2
        property real thickness: lens.thickness
        property real strength: lens.strength
        property real dispersion: lens.dispersion
        property real profile: 1
        property real rim: 0
        property real ringWidth: 0
        property real ringStrength: 0
        property real ringOnly: 0
        property vector4d tint: Qt.vector4d(0, 0, 0, 0)

        fragmentShader: Qt.resolvedUrl("effects/glassrefract.frag.qsb")
    }
}
