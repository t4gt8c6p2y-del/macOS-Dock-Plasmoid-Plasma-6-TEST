/*
 * macOS Dock : les fenêtres ordinaires ne passent pas sous le Dock.
 *
 * Le plasmoïde du Dock publie la zone qu'il occupe (D-Bus org.macosdock.Dock,
 * méthode dockZone : {"edge":"bottom","thickness":96,"screen":"DP-1"}). Ce script
 * rabat au-dessus de cette zone les fenêtres NI maximisées NI en plein écran,
 * quand elles sont déplacées, redimensionnées ou ouvertes.
 *
 * Règles de sécurité (l'ancienne version redimensionnait les fenêtres maximisées
 * quand on changeait de bureau) :
 *  - une fenêtre maximisée, en plein écran ou qui recouvre tout l'écran n'est
 *    JAMAIS touchée (le Dock se masque alors tout seul) ;
 *  - rien n'est fait au changement de bureau, ni quand le Dock apparaît, se
 *    masque ou change de taille : seules les fenêtres qui bougent ou changent de
 *    taille sont corrigées, et jamais en masse ;
 *  - tout est protégé par try/catch : une erreur n'a jamais d'effet sur KWin.
 * Si le Dock ne répond pas (arrêté, option désactivée), le script ne fait rien.
 *
 * Comment une fenêtre est corrigée (selon ce qu'elle vient de faire) :
 *  - elle a CHANGÉ DE TAILLE (on tire sur son bord, ou l'application grandit) :
 *    seul son bord côté Dock recule ; l'autre bord ne bouge pas. Une fenêtre ne
 *    s'agrandit donc jamais dans l'autre sens ;
 *  - elle a seulement BOUGÉ : elle est repoussée, sa taille intacte ;
 *  - elle vient de s'ouvrir : repoussée si elle tient au-dessus du Dock, sinon
 *    raccourcie à la place disponible.
 * Une fenêtre qui chevauchait déjà le Dock n'est pas déplacée tant que ce qu'elle
 * fait n'aggrave pas le chevauchement.
 */
"use strict";

var SERVICE = "org.macosdock.Dock";
var PATH = "/Dock";
var INTERFACE = "org.macosdock.Dock";
var REFRESH_MS = 3000;
var TOLERANCE = 3;
var EPSILON = 0.5;

var zone = null;
var lastFetch = 0;
var waiting = false;
var applying = false;

function fetchZone(force) {
    var now = Date.now();
    if (!force && now - lastFetch < REFRESH_MS) {
        return;
    }
    lastFetch = now;
    if (waiting) {
        // La requête précédente n'a jamais reçu de réponse : le Dock ne tourne plus.
        zone = null;
    }
    waiting = true;
    try {
        callDBus(SERVICE, PATH, INTERFACE, "dockZone", function (reply) {
            waiting = false;
            try {
                var text = reply === undefined || reply === null ? "" : String(reply);
                var parsed = text.length > 0 ? JSON.parse(text) : null;
                zone = parsed && parsed.thickness > 0 ? parsed : null;
            } catch (error) {
                zone = null;
            }
        });
    } catch (error) {
        waiting = false;
        zone = null;
    }
}

function eligible(window) {
    if (!window || !window.normalWindow) {
        return false;
    }
    if (window.fullScreen || window.minimized || window.dialog) {
        return false;
    }
    if (window.moveable === false) {
        return false;
    }
    // KWin >= 6.3 : 3 = maximisée en hauteur ET en largeur.
    if (window.maximizeMode === 3) {
        return false;
    }
    return true;
}

// Vrai si la fenêtre recouvre toute la zone de maximisation ou tout l'écran :
// elle est (ou va être) maximisée ou en plein écran, on n'y touche pas. Sert
// aussi quand KWin change la géométrie avant d'avoir mis à jour maximizeMode.
function coversScreen(window, geometry, output) {
    var areas = [];
    try {
        areas.push(output.geometry);
    } catch (error) {
        // ignoré
    }
    try {
        areas.push(workspace.clientArea(KWin.MaximizeArea, window));
    } catch (error) {
        // ignoré
    }
    for (var i = 0; i < areas.length; ++i) {
        var area = areas[i];
        if (area && geometry.width >= area.width - TOLERANCE
                && geometry.height >= area.height - TOLERANCE) {
            return true;
        }
    }
    return false;
}

// Copie une géométrie en simples nombres (null si elle est vide ou inconnue).
function plain(rect) {
    if (!rect || typeof rect.width !== "number" || typeof rect.height !== "number") {
        return null;
    }
    if (rect.width <= 0 || rect.height <= 0) {
        return null;
    }
    return { "x": rect.x, "y": rect.y, "width": rect.width, "height": rect.height };
}

// Parmi les arguments d'un signal frameGeometryChanged, l'ancienne géométrie.
function previousFrom(args) {
    for (var i = args.length - 1; i >= 0; --i) {
        var rect = args[i];
        if (rect && typeof rect === "object" && typeof rect.width === "number"
                && typeof rect.height === "number") {
            return plain(rect);
        }
    }
    return null;
}

// Côté « loin » (bas ou droite) : la fenêtre ne doit pas dépasser `limit`.
// start : coordonnée du bord opposé de la zone utilisable (haut ou gauche).
// Renvoie [position, taille].
function fixFar(position, size, start, limit, mode) {
    var over = position + size - limit;
    if (over <= EPSILON) {
        return [position, size];
    }
    if (mode === "resize") {
        // Seul le bord côté Dock recule ; la position (l'autre bord) ne bouge pas.
        return [position, Math.max(1, limit - position)];
    }
    if (size <= limit - start) {
        return [limit - size, size];
    }
    if (mode === "place") {
        return [start, limit - start];
    }
    return [Math.max(start, limit - size), size];
}

// Côté « proche » (haut ou gauche) : la fenêtre ne doit pas passer avant `limit`.
// end : coordonnée du bord opposé de la zone utilisable (bas ou droite).
function fixNear(position, size, limit, end, mode) {
    var over = limit - position;
    if (over <= EPSILON) {
        return [position, size];
    }
    if (mode === "resize") {
        // Seul le bord côté Dock recule ; l'autre bord (position + size) ne bouge pas.
        return [limit, Math.max(1, size - over)];
    }
    if (size <= end - limit || mode === "move") {
        return [limit, size];
    }
    return [limit, end - limit];
}

function constrain(window, previous) {
    try {
        if (applying) {
            return;
        }
        fetchZone(false);
        if (!zone || !eligible(window)) {
            return;
        }
        var output = window.output;
        if (!output || (zone.screen && output.name !== zone.screen)) {
            return;
        }
        var geometry = plain(window.frameGeometry);
        if (!geometry || coversScreen(window, geometry, output)) {
            return;
        }

        var screen = output.geometry;
        var left = screen.x;
        var top = screen.y;
        var right = screen.x + screen.width;
        var bottom = screen.y + screen.height;
        var thickness = zone.thickness;
        var vertical = zone.edge === "bottom" || zone.edge === "top";
        if (!vertical && zone.edge !== "left" && zone.edge !== "right") {
            return;
        }
        if (zone.edge === "bottom") {
            bottom -= thickness;
        } else if (zone.edge === "top") {
            top += thickness;
        } else if (zone.edge === "left") {
            left += thickness;
        } else {
            right -= thickness;
        }

        // Ce que la fenêtre vient de faire, sur l'axe du Dock.
        var size = vertical ? geometry.height : geometry.width;
        var position = vertical ? geometry.y : geometry.x;
        var mode = "place";
        var wasOver = 0;
        if (previous) {
            var previousSize = vertical ? previous.height : previous.width;
            var previousPosition = vertical ? previous.y : previous.x;
            mode = Math.abs(size - previousSize) > EPSILON ? "resize" : "move";
            // Chevauchement avant ce mouvement.
            if (zone.edge === "bottom") {
                wasOver = previousPosition + previousSize - bottom;
            } else if (zone.edge === "right") {
                wasOver = previousPosition + previousSize - right;
            } else if (zone.edge === "top") {
                wasOver = top - previousPosition;
            } else {
                wasOver = left - previousPosition;
            }
        }

        var fixed;
        var over;
        if (zone.edge === "bottom") {
            over = position + size - bottom;
            fixed = fixFar(position, size, top, bottom, mode);
        } else if (zone.edge === "right") {
            over = position + size - right;
            fixed = fixFar(position, size, left, right, mode);
        } else if (zone.edge === "top") {
            over = top - position;
            fixed = fixNear(position, size, top, bottom, mode);
        } else {
            over = left - position;
            fixed = fixNear(position, size, left, right, mode);
        }
        // Elle chevauchait déjà et ce qu'elle fait n'aggrave rien : on la laisse.
        if (wasOver > EPSILON && over <= wasOver + EPSILON) {
            return;
        }

        var x = geometry.x;
        var y = geometry.y;
        var width = geometry.width;
        var height = geometry.height;
        if (vertical) {
            y = fixed[0];
            height = fixed[1];
        } else {
            x = fixed[0];
            width = fixed[1];
        }
        if (Math.abs(x - geometry.x) < EPSILON && Math.abs(y - geometry.y) < EPSILON
                && Math.abs(width - geometry.width) < EPSILON
                && Math.abs(height - geometry.height) < EPSILON) {
            return;
        }
        applying = true;
        try {
            window.frameGeometry = makeRect(Math.round(x), Math.round(y),
                                            Math.round(width), Math.round(height));
        } finally {
            applying = false;
        }
    } catch (error) {
        applying = false;
        console.warn("macosdock-avoid-dock: " + error);
    }
}

// Qt.rect existe dans le moteur de KWin ; sinon un objet simple est converti.
function makeRect(x, y, width, height) {
    if (typeof Qt !== "undefined" && Qt.rect) {
        return Qt.rect(x, y, width, height);
    }
    return { "x": x, "y": y, "width": width, "height": height };
}

// Abonne une fenêtre. initial : corriger tout de suite (fenêtre qui s'ouvre) ;
// les fenêtres déjà ouvertes ne sont, elles, jamais déplacées à l'abonnement.
function track(window, initial) {
    try {
        if (!window || !window.frameGeometryChanged) {
            return;
        }
        var last = plain(window.frameGeometry);
        var started = null;
        window.frameGeometryChanged.connect(function () {
            // Si le signal ne donne pas l'ancienne géométrie, on prend la dernière vue.
            var previous = previousFrom(arguments) || last;
            constrain(window, previous);
            last = plain(window.frameGeometry) || last;
        });
        if (window.interactiveMoveResizeStarted) {
            window.interactiveMoveResizeStarted.connect(function () {
                started = plain(window.frameGeometry);
            });
        }
        if (window.interactiveMoveResizeFinished) {
            window.interactiveMoveResizeFinished.connect(function () {
                // Filet de sécurité en fin de glisser : même règle, d'après la
                // géométrie du début du glisser.
                constrain(window, started || last);
                started = null;
                last = plain(window.frameGeometry) || last;
            });
        }
        if (initial) {
            constrain(window, null);
            last = plain(window.frameGeometry) || last;
        }
    } catch (error) {
        console.warn("macosdock-avoid-dock: " + error);
    }
}

fetchZone(true);
workspace.windowAdded.connect(function (window) {
    track(window, true);
});
try {
    var existing = workspace.windowList ? workspace.windowList() : workspace.stackingOrder;
    for (var i = 0; i < existing.length; ++i) {
        track(existing[i], false);
    }
} catch (error) {
    console.warn("macosdock-avoid-dock: " + error);
}
