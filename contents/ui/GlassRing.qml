import QtQuick

// Liseré d'un bouton rond en verre (fermer, agrandir, modèle d'IA…) : un fin
// trait lumineux, le plus marqué en haut et en bas du bouton et presque
// invisible sur les côtés, comme les boutons de Siri sur macOS / iOS.
// À poser par-dessus le fond du bouton (il remplit son parent, qui doit être
// rond : rayon = la moitié du plus petit côté).
Canvas {
    id: ring

    // Couleur du liseré (blanc sur fond sombre, noir sur fond clair).
    property color rim: "white"
    // Intensité globale (1 = normale).
    property real strength: 1

    anchors.fill: parent
    antialiasing: true

    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onRimChanged: requestPaint()
    onStrengthChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d");
        ctx.reset();
        var w = width;
        var h = height;
        if (w < 4 || h < 4) {
            return;
        }
        var line = 1.4;
        var x = line / 2;
        var y = line / 2;
        var rw = w - line;
        var rh = h - line;
        var r = Math.min(rw, rh) / 2;
        var k = ring.strength;
        var gradient = ctx.createLinearGradient(0, 0, 0, h);
        gradient.addColorStop(0.0, Qt.rgba(rim.r, rim.g, rim.b, Math.min(1, 0.70 * k)));
        gradient.addColorStop(0.22, Qt.rgba(rim.r, rim.g, rim.b, Math.min(1, 0.26 * k)));
        gradient.addColorStop(0.5, Qt.rgba(rim.r, rim.g, rim.b, Math.min(1, 0.05 * k)));
        gradient.addColorStop(0.78, Qt.rgba(rim.r, rim.g, rim.b, Math.min(1, 0.26 * k)));
        gradient.addColorStop(1.0, Qt.rgba(rim.r, rim.g, rim.b, Math.min(1, 0.70 * k)));
        ctx.strokeStyle = gradient;
        ctx.lineWidth = line;
        ctx.beginPath();
        ctx.moveTo(x + r, y);
        ctx.lineTo(x + rw - r, y);
        ctx.arc(x + rw - r, y + r, r, -Math.PI / 2, 0, false);
        ctx.lineTo(x + rw, y + rh - r);
        ctx.arc(x + rw - r, y + rh - r, r, 0, Math.PI / 2, false);
        ctx.lineTo(x + r, y + rh);
        ctx.arc(x + r, y + rh - r, r, Math.PI / 2, Math.PI, false);
        ctx.lineTo(x, y + r);
        ctx.arc(x + r, y + r, r, Math.PI, Math.PI * 1.5, false);
        ctx.closePath();
        ctx.stroke();
    }
}
