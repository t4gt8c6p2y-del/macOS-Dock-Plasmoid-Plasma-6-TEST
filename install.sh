#!/usr/bin/env bash

set -euo pipefail

PLASMOID_ID="org.kde.plasma.macosdock"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LOCALE_NAME="${LC_ALL:-${LC_MESSAGES:-${LANG:-en_US}}}"

case "$LOCALE_NAME" in
    de*)
        MSG_NO_KPACKAGE='FEHLER: kpackagetool6 wurde nicht gefunden. KDE Plasma 6 wird benötigt.'
        MSG_NO_CMAKE='FEHLER: cmake wurde nicht gefunden und wird zum Bau des nativen Dock-Moduls benötigt.'
        MSG_NO_MSGFMT='FEHLER: msgfmt wurde nicht gefunden. Gettext wird zum Bau der Übersetzungen benötigt.'
        MSG_TRANSLATIONS='==> Baue Übersetzungen ...'
        MSG_BUILD='==> Baue natives Dock-Modul ...'
        MSG_INSTALL="==> Installiere/Aktualisiere Plasmoid '$PLASMOID_ID' für KDE Plasma 6 ..."
        MSG_SUCCESS='==> Plasmoid erfolgreich installiert.'
        MSG_ADD="    Füge es über 'Miniprogramme hinzufügen' direkt zur Arbeitsfläche hinzu, nicht zu einer Plasma-Leiste."
        MSG_SHADER='==> Kompiliere den Liquid-Glass-Shader ...'
        MSG_NO_QSB='HINWEIS: qsb wurde nicht gefunden (Paket qt6-shadertools). Liquid Glass läuft dann über den langsameren Prozessor-Pfad; die Hintergrundunschärfe ist nicht betroffen.'
        MSG_QSB_FAILED='HINWEIS: Der Liquid-Glass-Shader konnte nicht kompiliert werden. Liquid Glass läuft über den langsameren Prozessor-Pfad.'
        MSG_NO_VIEWER='FEHLER: plasmoidviewer wurde nicht gefunden (Paket plasma-sdk).'
        MSG_PREVIEW='==> Starte Vorschau in plasmoidviewer ...'
        MSG_SPOTLIGHT='==> Richte die Spotlight-Integration ein (Windows-Taste, KRunner) ...'
        MSG_SPOTLIGHT_DONE='    Melde dich einmal ab und wieder an, damit die Windows-Taste das Spotlight öffnet. Rückgängig: ~/.local/share/macosdock/spotlight-integration.sh disable'
        MSG_WINRULE='==> Siri KI: Fensterposition und -größe werden gemerkt (KWin-Fensterregel) ...'
        MSG_AVOIDDOCK='==> Fenster bleiben über dem Dock (KWin-Skript; maximierte und Vollbildfenster werden nie angefasst) ...'
        MSG_AVOIDDOCK_DONE='    Abschalten: Dock-Einstellungen > Fensterverhalten > „Fenster können nicht unter das Dock“.'
        MSG_RESTART='==> Starte den Plasma-Desktop neu, um den Dock neu zu laden ...'
        MSG_RESTART_FAILED='HINWEIS: Neustart fehlgeschlagen. Melde dich ab und wieder an.'
        ;;
    fr*)
        MSG_NO_KPACKAGE='ERREUR : kpackagetool6 est introuvable. KDE Plasma 6 est requis.'
        MSG_NO_CMAKE='ERREUR : cmake est introuvable et est nécessaire pour compiler le module natif du Dock.'
        MSG_NO_MSGFMT='ERREUR : msgfmt est introuvable. Gettext est nécessaire pour compiler les traductions.'
        MSG_TRANSLATIONS='==> Compilation des traductions...'
        MSG_BUILD='==> Compilation du module natif du Dock...'
        MSG_INSTALL="==> Installation/mise à jour du composant graphique '$PLASMOID_ID' pour KDE Plasma 6..."
        MSG_SUCCESS='==> Composant graphique installé avec succès.'
        MSG_ADD="    Ajoutez-le directement au bureau via « Ajouter des composants graphiques », pas à un panneau Plasma."
        MSG_SHADER='==> Compilation du shader Liquid Glass...'
        MSG_NO_QSB='INFO : qsb est introuvable (paquet qt6-shadertools). Le Liquid Glass utilisera le calcul par le processeur, plus lent ; le flou de l’arrière-plan n’est pas concerné.'
        MSG_QSB_FAILED='INFO : le shader Liquid Glass n’a pas pu être compilé. Le Liquid Glass utilisera le calcul par le processeur, plus lent.'
        MSG_NO_VIEWER='ERREUR : plasmoidviewer est introuvable (paquet plasma-sdk).'
        MSG_PREVIEW='==> Lancement de l’aperçu dans plasmoidviewer...'
        MSG_SPOTLIGHT='==> Configuration de l’intégration du Spotlight (touche Windows, KRunner)...'
        MSG_SPOTLIGHT_DONE='    Déconnectez-vous puis reconnectez-vous une fois pour que la touche Windows ouvre le Spotlight. Pour annuler : ~/.local/share/macosdock/spotlight-integration.sh disable'
        MSG_WINRULE='==> Siri IA : mémorisation de la position et de la taille de la fenêtre (règle de fenêtre KWin)...'
        MSG_AVOIDDOCK='==> Les fenêtres restent au-dessus du Dock (script KWin ; les fenêtres maximisées et en plein écran ne sont jamais touchées)...'
        MSG_AVOIDDOCK_DONE='    Pour le désactiver : réglages du Dock > Comportement des fenêtres > « Les fenêtres ne passent pas sous le Dock ».'
        MSG_RESTART='==> Redémarrage du bureau Plasma pour recharger le Dock...'
        MSG_RESTART_FAILED='INFO : le redémarrage a échoué. Déconnectez-vous puis reconnectez-vous.'
        ;;
    *)
        MSG_NO_KPACKAGE='ERROR: kpackagetool6 was not found. KDE Plasma 6 is required.'
        MSG_NO_CMAKE='ERROR: cmake was not found and is required to build the native Dock module.'
        MSG_NO_MSGFMT='ERROR: msgfmt was not found. Gettext is required to build the translations.'
        MSG_TRANSLATIONS='==> Building translations...'
        MSG_BUILD='==> Building the native Dock module...'
        MSG_INSTALL="==> Installing/updating plasmoid '$PLASMOID_ID' for KDE Plasma 6..."
        MSG_SUCCESS='==> Plasmoid installed successfully.'
        MSG_ADD="    Add it directly to the desktop through 'Add Widgets', not to a Plasma panel."
        MSG_SHADER='==> Compiling the Liquid Glass shader...'
        MSG_NO_QSB='NOTE: qsb was not found (qt6-shadertools package). Liquid Glass will use the slower CPU path; the background blur is not affected.'
        MSG_QSB_FAILED='NOTE: the Liquid Glass shader could not be compiled. Liquid Glass will use the slower CPU path.'
        MSG_NO_VIEWER='ERROR: plasmoidviewer was not found (plasma-sdk package).'
        MSG_PREVIEW='==> Starting preview in plasmoidviewer...'
        MSG_SPOTLIGHT='==> Setting up the Spotlight integration (Windows key, KRunner)...'
        MSG_SPOTLIGHT_DONE='    Log out and back in once so the Windows key opens Spotlight. To undo: ~/.local/share/macosdock/spotlight-integration.sh disable'
        MSG_WINRULE='==> Siri AI: remembering the window position and size (KWin window rule)...'
        MSG_AVOIDDOCK='==> Windows stay above the Dock (KWin script; maximized and fullscreen windows are never touched)...'
        MSG_AVOIDDOCK_DONE='    To turn it off: Dock settings > Window behavior > "Windows cannot go under the Dock".'
        MSG_RESTART='==> Restarting the Plasma desktop to reload the Dock...'
        MSG_RESTART_FAILED='NOTE: the restart failed. Log out and back in.'
        ;;
esac

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    printf '%s\n' "$MSG_NO_KPACKAGE" >&2
    exit 1
fi

if ! command -v cmake >/dev/null 2>&1; then
    printf '%s\n' "$MSG_NO_CMAKE" >&2
    exit 1
fi

if ! command -v msgfmt >/dev/null 2>&1; then
    printf '%s\n' "$MSG_NO_MSGFMT" >&2
    exit 1
fi

printf '%s\n' "$MSG_TRANSLATIONS"
shopt -s nullglob
po_files=("$SCRIPT_DIR"/po/*/plasma_applet_${PLASMOID_ID}.po)
for po_file in "${po_files[@]}"; do
    language="$(basename -- "$(dirname -- "$po_file")")"
    mo_dir="$SCRIPT_DIR/contents/locale/$language/LC_MESSAGES"
    install -d "$mo_dir"
    msgfmt --check --output-file="$mo_dir/plasma_applet_${PLASMOID_ID}.mo" "$po_file"
done
shopt -u nullglob

# Keep all native module build output inside the checked-out project. The
# directory is ignored by Git and can be reused by subsequent installations.
BUILD_DIR="$SCRIPT_DIR/build"

printf '%s\n' "$MSG_BUILD"
cmake -S "$SCRIPT_DIR/native" -B "$BUILD_DIR" -DCMAKE_BUILD_TYPE=Release
cmake --build "$BUILD_DIR" --parallel
install -Dm755 "$BUILD_DIR/libmacosdockeffectsplugin.so" \
    "$SCRIPT_DIR/contents/ui/effects/libmacosdockeffectsplugin.so"

# Shader du Liquid Glass (calculé par la carte graphique). qsb fait partie de
# qt6-shadertools ; s'il manque, l'installation continue : le Liquid Glass
# retombe alors sur le calcul par le processeur.
printf '%s\n' "$MSG_SHADER"
QSB_BIN=""
for candidate in qsb qsb6 qsb-qt6 /usr/lib/qt6/bin/qsb /usr/lib64/qt6/bin/qsb \
        /usr/lib/qt6/libexec/qsb; do
    if command -v "$candidate" >/dev/null 2>&1; then
        QSB_BIN="$(command -v "$candidate")"
        break
    fi
done
# glassrefract : verre du Dock, de la barre et de la fenêtre de conversation ;
# glassliquid : Liquid Glass du menu d'applications du Spotlight.
# fineblur, finetent : flou « optimisé » du verre.
for SHADER_NAME in glassrefract glassliquid fineblur finetent; do
    SHADER_OUT="$SCRIPT_DIR/contents/ui/effects/$SHADER_NAME.frag.qsb"
    rm -f -- "$SHADER_OUT"
    if [[ -z "$QSB_BIN" ]]; then
        if [[ "$SHADER_NAME" == "glassrefract" ]]; then
            printf '%s\n' "$MSG_NO_QSB" >&2
        fi
    elif ! "$QSB_BIN" --qt6 -o "$SHADER_OUT" \
            "$SCRIPT_DIR/native/shaders/$SHADER_NAME.frag"; then
        rm -f -- "$SHADER_OUT"
        printf '%s\n' "$MSG_QSB_FAILED" >&2
    fi
done

# KPackage receives a minimal staging tree. Passing the repository root would
# also install compiler output, source files, documentation, and Git metadata.
PACKAGE_DIR="$(mktemp -d "${TMPDIR:-/tmp}/macosdock-package.XXXXXX")"
cleanup_package() {
    if [[ -n "${PACKAGE_DIR:-}" && -d "$PACKAGE_DIR" ]]; then
        rm -rf -- "$PACKAGE_DIR"
    fi
}
trap cleanup_package EXIT

install -d "$PACKAGE_DIR/contents"
cp -a "$SCRIPT_DIR/metadata.json" "$PACKAGE_DIR/"
cp -a "$SCRIPT_DIR/contents/." "$PACKAGE_DIR/contents/"

printf '%s\n' "$MSG_INSTALL"

if kpackagetool6 -t Plasma/Applet --show "$PLASMOID_ID" >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Applet --upgrade "$PACKAGE_DIR"
else
    kpackagetool6 -t Plasma/Applet --install "$PACKAGE_DIR"
fi

cleanup_package
trap - EXIT

printf '%s\n' "$MSG_SUCCESS"
printf '%s\n' "$MSG_ADD"

# Lanceurs « Spotlight » et « Siri IA » : de vraies entrées d'applications,
# épinglées au Dock comme les autres (donc déplaçables où l'on veut).
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
for tool in spotlight siri; do
    install -Dm644 "$SCRIPT_DIR/data/macosdock-$tool.desktop" \
        "$DATA_HOME/applications/macosdock-$tool.desktop"
    install -Dm644 "$SCRIPT_DIR/contents/ui/icons/$tool.svg" \
        "$DATA_HOME/icons/hicolor/scalable/apps/macosdock-$tool.svg"
done
# Index des applications : le Dock doit connaître les deux lanceurs avant de
# les épingler.
if command -v kbuildsycoca6 >/dev/null 2>&1; then
    kbuildsycoca6 >/dev/null 2>&1 || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1 && [[ -f "$DATA_HOME/icons/hicolor/index.theme" ]]; then
    gtk-update-icon-cache -q -t "$DATA_HOME/icons/hicolor" >/dev/null 2>&1 || true
fi

# Spotlight : le script est copié dans le dossier de données du Dock (le
# plasmoïde l'y retrouve pour activer/désactiver l'option des réglages) et
# appliqué une fois. MACOSDOCK_SKIP_SPOTLIGHT=1 ignore cette étape.
install -Dm755 "$SCRIPT_DIR/spotlight-integration.sh" \
    "${XDG_DATA_HOME:-$HOME/.local/share}/macosdock/spotlight-integration.sh"
if [[ "${MACOSDOCK_SKIP_SPOTLIGHT:-0}" != "1" ]]; then
    printf '%s\n' "$MSG_SPOTLIGHT"
    if "${XDG_DATA_HOME:-$HOME/.local/share}/macosdock/spotlight-integration.sh" enable; then
        printf '%s\n' "$MSG_SPOTLIGHT_DONE"
    fi
fi

# Siri IA : à chaque réouverture, KWin replace la fenêtre là où il veut. Une
# règle de fenêtre « Mémoriser » (valeur 4) lui fait garder sa position et sa
# taille quand la fenêtre se ferme, et les rétablir à l'ouverture suivante. La
# règle est ajoutée à celles de l'utilisateur (jamais remplacées) ; sa position
# et sa taille mémorisées ne sont pas écrasées par une nouvelle installation.
# Pour l'annuler : Réglages système > Gestion des fenêtres > Règles de fenêtre.
if command -v kwriteconfig6 >/dev/null 2>&1 && command -v kreadconfig6 >/dev/null 2>&1; then
    printf '%s\n' "$MSG_WINRULE"
    RULE_ID="macosdock-siri-window"
    rules="$(kreadconfig6 --file kwinrulesrc --group General --key rules --default '' 2>/dev/null || true)"
    case ",$rules," in
        *",$RULE_ID,"*) ;;
        *)
            rules="${rules:+$rules,}$RULE_ID"
            rule_count="$(awk -F, '{ print NF }' <<<"$rules")"
            kwriteconfig6 --file kwinrulesrc --group General --key rules "$rules" || true
            kwriteconfig6 --file kwinrulesrc --group General --key count "$rule_count" || true
            ;;
    esac
    rule_set() {
        kwriteconfig6 --file kwinrulesrc --group "$RULE_ID" "$@" || true
    }
    rule_set --key Description "Siri IA (macOS Dock)"
    rule_set --key title "Siri IA"
    rule_set --key titlematch 1
    rule_set --key wmclass "org.kde.plasmashell"
    rule_set --key wmclasscomplete --type bool false
    rule_set --key wmclassmatch 1
    rule_set --key types 1
    rule_set --key positionrule 4
    rule_set --key sizerule 4
    # KWin relit ses règles tout de suite (sinon : à la prochaine session).
    for qdbus_tool in qdbus6 qdbus-qt6 qdbus; do
        if command -v "$qdbus_tool" >/dev/null 2>&1; then
            "$qdbus_tool" org.kde.KWin /KWin reconfigure >/dev/null 2>&1 && break
        fi
    done || true
    if command -v dbus-send >/dev/null 2>&1; then
        dbus-send --session --type=method_call --dest=org.kde.KWin /KWin \
            org.kde.KWin.reconfigure >/dev/null 2>&1 || true
    fi
fi

# Fenêtres ordinaires (ni maximisées ni en plein écran) : elles ne passent pas
# sous le Dock, comme sur macOS. C'est un script KWin installé dans votre dossier
# personnel (rien n'est modifié ailleurs) ; il ne touche jamais aux fenêtres
# maximisées ou en plein écran. Il se désactive depuis les réglages du Dock
# (option « Les fenêtres ne passent pas sous le Dock »).
AVOID_ID="macosdock-avoid-dock"
AVOID_SRC="$SCRIPT_DIR/data/kwin/$AVOID_ID"
if [[ -d "$AVOID_SRC" ]] && command -v kwriteconfig6 >/dev/null 2>&1; then
    printf '%s\n' "$MSG_AVOIDDOCK"
    AVOID_DST="${XDG_DATA_HOME:-$HOME/.local/share}/kwin/scripts/$AVOID_ID"
    rm -rf -- "$AVOID_DST"
    install -Dm644 "$AVOID_SRC/metadata.json" "$AVOID_DST/metadata.json"
    install -Dm644 "$AVOID_SRC/contents/code/main.js" "$AVOID_DST/contents/code/main.js"
    kwriteconfig6 --file kwinrc --group Plugins --key "${AVOID_ID}Enabled" true || true
    # Rechargement immédiat dans la session en cours (sinon : à la prochaine
    # connexion) : on décharge l'ancienne version puis on démarre les scripts activés.
    for qdbus_tool in qdbus6 qdbus-qt6 qdbus; do
        if command -v "$qdbus_tool" >/dev/null 2>&1; then
            "$qdbus_tool" org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript \
                "$AVOID_ID" >/dev/null 2>&1 || true
            "$qdbus_tool" org.kde.KWin /Scripting org.kde.kwin.Scripting.start \
                >/dev/null 2>&1 && break
        fi
    done || true
    if command -v dbus-send >/dev/null 2>&1; then
        dbus-send --session --type=method_call --dest=org.kde.KWin /Scripting \
            org.kde.kwin.Scripting.start >/dev/null 2>&1 || true
    fi
    printf '%s\n' "$MSG_AVOIDDOCK_DONE"
fi

# Recharger tout de suite : plasmashell garde l'ancien code en mémoire tant
# qu'il n'est pas redémarré.
if command -v systemctl >/dev/null 2>&1; then
    printf '%s\n' "$MSG_RESTART"
    systemctl --user restart plasma-plasmashell \
        || printf '%s\n' "$MSG_RESTART_FAILED" >&2
fi

case "${1:-}" in
    --preview|-p)
        if ! command -v plasmoidviewer >/dev/null 2>&1; then
            printf '%s\n' "$MSG_NO_VIEWER" >&2
            exit 1
        fi
        printf '%s\n' "$MSG_PREVIEW"
        exec plasmoidviewer -a "$PLASMOID_ID" -l desktop -f planar
        ;;
esac
