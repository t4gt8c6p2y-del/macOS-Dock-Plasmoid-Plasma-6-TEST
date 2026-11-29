import QtQuick

// Aspect « Liquid Glass » d'un bouton rond ou en pastille (fermer, agrandir,
// modèle d'IA…), à poser par-dessus son fond translucide :
//  - un reflet de volume : le verre est un peu plus clair sur les bords du
//    haut et du bas, et reste transparent au centre ;
//  - une lueur intérieure qui suit le bord, comme l'épaisseur d'un verre
//    bombé ;
//  - un fin liseré, discret, plus marqué en haut et en bas ;
//  - un reflet brillant en arc dans le coin haut-gauche, et un reflet plus
//    faible dans le coin bas-droit.
// Le bouton qui le porte doit être rond (rayon = la moitié du plus petit côté).
// Dessiné une seule fois (pas de capture d'écran ni de shader) : aucun coût
// pendant l'affichage.
Canvas {
    id: ring

    // Couleur des reflets (blanc sur fond sombre, noir sur fond clair).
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
        var k = ring.strength;
        var cr = rim.r, cg = rim.g, cb = rim.b;

        // Contour arrondi, rentré de « inset » pixels.
        var outline = function (inset) {
            var x = inset;
            var y = inset;
            var rw = w - 2 * inset;
            var rh = h - 2 * inset;
            var r = Math.min(rw, rh) / 2;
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
        };

        // Dégradé vertical : fort en haut et en bas, presque nul au milieu.
        var edges = function (top, mid) {
            var g = ctx.createLinearGradient(0, 0, 0, h);
            g.addColorStop(0.0, Qt.rgba(cr, cg, cb, Math.min(1, top * k)));
            g.addColorStop(0.25, Qt.rgba(cr, cg, cb, Math.min(1, (top * 0.45 + mid * 0.55) * k)));
            g.addColorStop(0.5, Qt.rgba(cr, cg, cb, Math.min(1, mid * k)));
            g.addColorStop(0.75, Qt.rgba(cr, cg, cb, Math.min(1, (top * 0.45 + mid * 0.55) * k)));
            g.addColorStop(1.0, Qt.rgba(cr, cg, cb, Math.min(1, top * k)));
            return g;
        };

        // 1. Volume + lueur intérieure (découpés dans la forme du bouton).
        ctx.save();
        outline(0.5);
        ctx.clip();
        outline(0.5);
        ctx.fillStyle = edges(0.12, 0.0);
        ctx.fill();
        var glow = [[7, 0.05], [4.5, 0.08], [2.5, 0.12]];
        for (var i = 0; i < glow.length; ++i) {
            outline(0.5);
            ctx.lineWidth = glow[i][0];
            ctx.strokeStyle = edges(glow[i][1] * 1.5, glow[i][1] * 0.35);
            ctx.stroke();
        }
        ctx.restore();

        // 2. Liseré fin, discret.
        outline(0.7);
        ctx.lineWidth = 1.2;
        ctx.strokeStyle = edges(0.34, 0.03);
        ctx.stroke();

        // 3. Reflets brillants en arc, dans les calottes gauche (haut-gauche) et
        // droite (bas-droite) du bouton.
        var r = Math.min(w, h) / 2;
        var arcR = Math.max(2, r - 3.2);
        ctx.lineCap = "round";
        ctx.lineWidth = 1.7;
        ctx.strokeStyle = Qt.rgba(cr, cg, cb, Math.min(1, 0.42 * k));
        ctx.beginPath();
        ctx.arc(r, r, arcR, Math.PI * 1.08, Math.PI * 1.45, false);
        ctx.stroke();
        ctx.lineWidth = 1.4;
        ctx.strokeStyle = Qt.rgba(cr, cg, cb, Math.min(1, 0.2 * k));
        ctx.beginPath();
        ctx.arc(w - r, h - r, arcR, Math.PI * 0.08, Math.PI * 0.42, false);
        ctx.stroke();
    }
}
