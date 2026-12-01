import QtQuick

// Liseré d'un bouton rond ou en pastille (fermer, agrandir, modèle d'IA,
// barre de saisie…) : un petit trait fin et discret, visible seulement en haut
// et en bas du bouton (presque invisible sur les côtés), comme les boutons de
// Siri. À poser par-dessus le fond du bouton, qui doit être rond (rayon = la
// moitié du plus petit côté). Dessiné une seule fois : aucun coût à
// l'affichage.
Canvas {
    id: ring

    // Couleur du liseré (blanc sur fond sombre, noir sur fond clair).
    property color rim: "white"
    // Intensité globale (1 = normale).
    property real strength: 1
    // Rayon des coins (-1 : tout rond, la moitié du plus petit côté).
    property real radius: -1

    anchors.fill: parent
    antialiasing: true

    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onRimChanged: requestPaint()
    onStrengthChanged: requestPaint()
    onRadiusChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d");
        ctx.reset();
        var w = width;
        var h = height;
        if (w < 4 || h < 4) {
            return;
        }
        var line = 1.1;
        var x = line / 2;
        var y = line / 2;
        var rw = w - line;
        var rh = h - line;
        var r = ring.radius >= 0 ? Math.min(ring.radius, Math.min(rw, rh) / 2)
            : Math.min(rw, rh) / 2;
        var k = ring.strength;
        var cr = rim.r, cg = rim.g, cb = rim.b;
        var gradient = ctx.createLinearGradient(0, 0, 0, h);
        gradient.addColorStop(0.0, Qt.rgba(cr, cg, cb, Math.min(1, 0.50 * k)));
        gradient.addColorStop(0.2, Qt.rgba(cr, cg, cb, Math.min(1, 0.18 * k)));
        gradient.addColorStop(0.5, Qt.rgba(cr, cg, cb, Math.min(1, 0.03 * k)));
        gradient.addColorStop(0.8, Qt.rgba(cr, cg, cb, Math.min(1, 0.18 * k)));
        gradient.addColorStop(1.0, Qt.rgba(cr, cg, cb, Math.min(1, 0.50 * k)));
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
