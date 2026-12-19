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
 */
"use strict";

var SERVICE = "org.macosdock.Dock";
var PATH = "/Dock";
var INTERFACE = "org.macosdock.Dock";
var REFRESH_MS = 3000;
var TOLERANCE = 3;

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

// Qt.rect existe dans le moteur de KWin ; sinon un objet simple est converti.
function makeRect(x, y, width, height) {
    if (typeof Qt !== "undefined" && Qt.rect) {
        return Qt.rect(x, y, width, height);
    }
    return { "x": x, "y": y, "width": width, "height": height };
}

function constrain(window) {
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
        var geometry = window.frameGeometry;
        if (coversScreen(window, geometry, output)) {
            return;
        }

        var screen = output.geometry;
        var left = screen.x;
        var top = screen.y;
        var right = screen.x + screen.width;
        var bottom = screen.y + screen.height;
        var thickness = zone.thickness;
        var x = geometry.x;
        var y = geometry.y;
        var width = geometry.width;
        var height = geometry.height;
        var resizing = window.resize === true;

        if (zone.edge === "bottom") {
            bottom -= thickness;
            if (y + height > bottom + 0.5) {
                if (resizing) {
                    height = Math.max(1, bottom - y);
                } else if (height <= bottom - top) {
                    y = bottom - height;
                } else {
                    y = top;
                    height = bottom - top;
                }
            }
        } else if (zone.edge === "top") {
            top += thickness;
            if (y < top - 0.5) {
                if (resizing) {
                    height = Math.max(1, height - (top - y));
                    y = top;
                } else if (height <= bottom - top) {
                    y = top;
                } else {
                    y = top;
                    height = bottom - top;
                }
            }
        } else if (zone.edge === "left") {
            left += thickness;
            if (x < left - 0.5) {
                if (resizing) {
                    width = Math.max(1, width - (left - x));
                    x = left;
                } else if (width <= right - left) {
                    x = left;
                } else {
                    x = left;
                    width = right - left;
                }
            }
        } else if (zone.edge === "right") {
            right -= thickness;
            if (x + width > right + 0.5) {
                if (resizing) {
                    width = Math.max(1, right - x);
                } else if (width <= right - left) {
                    x = right - width;
                } else {
                    x = left;
                    width = right - left;
                }
            }
        } else {
            return;
        }

        if (Math.abs(x - geometry.x) < 0.5 && Math.abs(y - geometry.y) < 0.5
                && Math.abs(width - geometry.width) < 0.5
                && Math.abs(height - geometry.height) < 0.5) {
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

function track(window) {
    try {
        if (!window || !window.frameGeometryChanged) {
            return;
        }
        window.frameGeometryChanged.connect(function () {
            constrain(window);
        });
        if (window.interactiveMoveResizeFinished) {
            window.interactiveMoveResizeFinished.connect(function () {
                constrain(window);
            });
        }
        // Une nouvelle fenêtre est corrigée à son ouverture ; les fenêtres déjà
        // ouvertes ne le sont que lorsqu'elles bougent (jamais en masse).
        constrain(window);
    } catch (error) {
        console.warn("macosdock-avoid-dock: " + error);
    }
}

fetchZone(true);
workspace.windowAdded.connect(track);
try {
    var existing = workspace.windowList ? workspace.windowList() : workspace.stackingOrder;
    for (var i = 0; i < existing.length; ++i) {
        // Seulement l'abonnement : aucune fenêtre existante n'est déplacée ici.
        (function (window) {
            try {
                window.frameGeometryChanged.connect(function () {
                    constrain(window);
                });
                if (window.interactiveMoveResizeFinished) {
                    window.interactiveMoveResizeFinished.connect(function () {
                        constrain(window);
                    });
                }
            } catch (error) {
                // ignoré
            }
        })(existing[i]);
    }
} catch (error) {
    console.warn("macosdock-avoid-dock: " + error);
}
