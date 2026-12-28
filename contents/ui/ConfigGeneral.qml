pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import QtQuick.Layouts
import QtCore
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQuickControls

KCM.SimpleKCM {
    id: configPage

    // Largeur réservée aux valeurs affichées à droite des curseurs : la plus
    // large possible (« 1000 ms », « Désactivé »…), pour que la mise en page ne
    // bouge pas pendant qu'on déplace un curseur.
    readonly property real valueLabelWidth: Math.ceil(Math.max(
        valueMetricsA.advanceWidth, valueMetricsB.advanceWidth,
        Kirigami.Units.gridUnit * 4))
    TextMetrics {
        id: valueMetricsA
        font: Qt.application.font
        text: "1000 ms"
    }
    TextMetrics {
        id: valueMetricsB
        font: Qt.application.font
        text: i18n("Off")
    }

    // Mode des formulaires : deux colonnes (libellés à gauche, champs à
    // droite) si la zone est assez large, une seule colonne sinon. Kirigami
    // décide normalement tout seul d'après la largeur des contenus, et ce calcul
    // bascule d'un mode à l'autre au moindre changement (valeur d'un curseur,
    // barre de défilement, retour de la souris dans la fenêtre) : la page saute
    // alors sous le pointeur. Ici, seule la largeur de la zone compte, avec une
    // marge d'hystérésis.
    readonly property real formAreaWidth: tabStack.width
    property bool formWide: false
    function updateFormWide() {
        var wideAt = Kirigami.Units.gridUnit * 48;
        var narrowAt = Kirigami.Units.gridUnit * 45;
        if (formAreaWidth >= wideAt) {
            formWide = true;
        } else if (formAreaWidth <= narrowAt) {
            formWide = false;
        }
    }
    onFormAreaWidthChanged: updateFormWide()

    // Longueur des curseurs : elle suit la largeur de la fenêtre (de 12 unités
    // à 60 unités), en laissant la place aux libellés et à la valeur affichée.
    readonly property real sliderWidth: Math.max(Kirigami.Units.gridUnit * 12,
        Math.min(Kirigami.Units.gridUnit * 60,
            formAreaWidth - Kirigami.Units.gridUnit * 26))

    // Largeur d'un onglet : la largeur de la barre, répartie au prorata du
    // texte de chaque onglet.
    readonly property real tabsImplicitTotal: tabButton0.implicitWidth
        + tabButton1.implicitWidth + tabButton2.implicitWidth
        + tabButton3.implicitWidth + tabButton4.implicitWidth
        + tabButton5.implicitWidth + tabButton6.implicitWidth
    function tabButtonWidth(button) {
        return Math.floor(tabBar.width * button.implicitWidth
            / Math.max(1, tabsImplicitTotal));
    }

    // Plus bas (Component.onCompleted) la barre de défilement est rendue
    // permanente : qu'elle apparaisse ou disparaisse selon la hauteur de
    // l'onglet, et toute la page se décale de sa largeur.

    property alias cfg_dockPosition: dockPositionCombo.currentIndex
    property alias cfg_maxScale: maxScaleSlider.value
    property alias cfg_zoomRadius: zoomRadiusSlider.value
    property alias cfg_iconSize: iconSizeSlider.value
    property alias cfg_iconSpacing: iconSpacingSlider.value
    property alias cfg_dockMargin: dockMarginSlider.value
    property alias cfg_dockCrossMargin: dockCrossMarginSlider.value
    property alias cfg_screenEdgeMargin: screenEdgeMarginSlider.value
    property alias cfg_backgroundOpacity: backgroundOpacitySlider.value
    property alias cfg_useThemeBackground: useThemeBackgroundCheckBox.checked
    property alias cfg_customBackgroundColor: backgroundColorButton.color
    property alias cfg_cornerRadius: cornerRadiusSlider.value
    // L'ancienne opacité de bordure n'a plus de contrôle : la bordure est
    // désormais réglée par cfg_borderStrength (part éclairée du contour).
    property real cfg_borderOpacity: 0.22
    property real cfg_borderStrength: -1
    property alias cfg_borderWidth: borderWidthSlider.value
    // Onglet Glass (Liquid Glass dessiné par le Dock).
    property alias cfg_glassManage: glassManageCheckBox.checked
    property alias cfg_glassThickness: glassThicknessSlider.value
    property alias cfg_glassStrength: glassStrengthSlider.value
    property alias cfg_glassProfile: glassProfileSlider.value
    property alias cfg_glassDispersion: glassDispersionSlider.value
    property alias cfg_liveBackdrop: liveBackdropCheckBox.checked
    // Intensité du flou de l'arrière-plan : 0 = désactivé, 1 = maximum.
    property alias cfg_wallpaperBlur: wallpaperBlurSlider.value
    property alias cfg_borderColorFromWallpaper: borderColorCheckBox.checked
    property alias cfg_useThemeIndicatorColor: useThemeIndicatorCheckBox.checked
    property alias cfg_indicatorColor: indicatorColorButton.color
    property alias cfg_wallpaperBlurImage: wallpaperBlurImageField.text
    property alias cfg_folderIconImage: folderIconImageField.text
    // Le curseur d'ombre a été retiré de l'interface : la clé reste connue de
    // Plasma (popups) mais n'a plus de contrôle associé.
    property real cfg_shadowOpacity: 0.42
    property bool cfg_showHighlight: true
    property real cfg_highlightStrength: -1
    property bool cfg_perDesktopDock: true
    // Intensité de la lumière de la bordure (0..2). -1 = jamais réglé : on
    // reprend l'ancienne case cfg_borderFollowMouse, qui n'a plus de contrôle.
    property real cfg_borderLightIntensity: -1
    property bool cfg_borderFollowMouse: true
    property alias cfg_hideOnMaximized: hideOnMaximizedCheckBox.checked
    property alias cfg_windowsAvoidDock: windowsAvoidDockCheckBox.checked
    property alias cfg_maximizedRevealDelay: maximizedRevealDelaySlider.value
    property alias cfg_launchAnimation: launchAnimationCombo.currentIndex
    property alias cfg_magnificationSpring: magnificationSpringSlider.value
    property alias cfg_magnificationDamping: magnificationDampingSlider.value
    property alias cfg_clickBounceHeight: clickBounceHeightSlider.value
    property alias cfg_launchBounceHeight: launchBounceHeightSlider.value
    property alias cfg_dockRevealDuration: dockRevealDurationSlider.value
    property alias cfg_dockHideDuration: dockHideDurationSlider.value
    property alias cfg_appGroupPopupDuration:
        appGroupPopupDurationSlider.value
    property alias cfg_appGroupPopupOvershoot:
        appGroupPopupOvershootSlider.value
    property alias cfg_folderHoverScale: folderHoverScaleSlider.value
    property alias cfg_showFolderView: showFolderViewCheckBox.checked
    property alias cfg_autoOpenFolderWithOpenDocument:
        autoOpenFolderWithOpenDocumentCheckBox.checked
    property alias cfg_autoOpenAppGroupWithRunningApp:
        autoOpenAppGroupWithRunningAppCheckBox.checked
    property alias cfg_allowAppGroups: allowAppGroupsCheckBox.checked
    property alias cfg_appGroupViewMode: appGroupViewModeCombo.currentIndex
    property alias cfg_folderUrl: folderUrlField.text
    property var cfg_folderUrls: []
    property var cfg_userSeparators: []
    property alias cfg_showTrash: showTrashCheckBox.checked
    property alias cfg_showRemovableVolumes: showRemovableVolumesCheckBox.checked
    property alias cfg_openRemovableVolumesInNewTab:
        openRemovableVolumesInNewTabCheckBox.checked
    property alias cfg_showDesktopSwitcher:
        showDesktopSwitcherCheckBox.checked
    property alias cfg_desktopSwitcherPosition:
        desktopSwitcherPositionCombo.currentIndex
    property alias cfg_desktopSwitcherLabelMode:
        desktopSwitcherLabelModeCombo.currentIndex
    property alias cfg_showPowerButton:
        showPowerButtonCheckBox.checked
    property alias cfg_powerButtonPosition:
        powerButtonPositionCombo.currentIndex
    property alias cfg_showProgressIndicators:
        showProgressIndicatorsCheckBox.checked
    property alias cfg_showKdeConnectRecentShares:
        showKdeConnectRecentSharesCheckBox.checked
    // Spotlight, Siri IA et assistant IA. Les identifiants ne font jamais
    // partie du style copié (voir styleBooleanKeys) ni de la réinitialisation.
    property alias cfg_showSpotlightButton: showSpotlightButtonCheckBox.checked
    property alias cfg_showSiriButton: showSiriButtonCheckBox.checked
    property alias cfg_spotlightIconImage: spotlightIconImageField.text
    property alias cfg_spotlightLiveBackdrop: spotlightLiveBackdropCheck.checked
    property alias cfg_spotlightGlassTint: spotlightGlassTintSlider.value
    property alias cfg_spotlightGlassDarken: spotlightGlassDarkenSlider.value
    property alias cfg_spotlightBorderStrength: spotlightBorderStrengthSlider.value
    property alias cfg_spotlightBorderWidth: spotlightBorderWidthSlider.value
    property alias cfg_spotlightMenuBlur: spotlightMenuBlurSlider.value
    property alias cfg_spotlightMenuThickness: spotlightMenuThicknessSlider.value
    property alias cfg_spotlightMenuRefraction: spotlightMenuRefractionSlider.value
    property alias cfg_spotlightMenuIor: spotlightMenuIorSlider.value
    property alias cfg_spotlightMenuChroma: spotlightMenuChromaSlider.value
    property alias cfg_spotlightMenuSpec: spotlightMenuSpecSlider.value
    property alias cfg_spotlightMenuSpeed: spotlightMenuSpeedSlider.value
    property alias cfg_spotlightOpenSpeed: spotlightOpenSpeedSlider.value
    property alias cfg_menuCornerRadius: menuCornerRadiusSlider.value
    property alias cfg_menuItemRadiusSame: menuItemRadiusSameCheck.checked
    property alias cfg_menuItemCornerRadius: menuItemCornerRadiusSlider.value
    property alias cfg_siriIconImage: siriIconImageField.text
    property alias cfg_spotlightReplaceLauncher: replaceLauncherCheckBox.checked
    property var cfg_spotlightFavorites: []
    property alias cfg_aiProvider: aiProviderCombo.currentIndex
    property alias cfg_geminiApiKey: geminiKeyField.text
    property alias cfg_geminiModel: geminiModelField.text
    property alias cfg_geminiWebSearch: geminiWebSearchCheckBox.checked
    property alias cfg_glmBackend: glmBackendCombo.currentIndex
    property alias cfg_groqApiKey: groqKeyField.text
    property alias cfg_groqModel: groqModelField.text
    property alias cfg_siriTheme: siriThemeCombo.currentIndex
    property alias cfg_siriSidebarBlur: siriSidebarBlurCheck.checked
    property alias cfg_glmModel: glmModelField.text
    property alias cfg_glmApiKey: glmKeyField.text
    property alias cfg_glmBaseUrl: glmBaseUrlField.text
    property alias cfg_customAiName: customAiNameField.text
    property alias cfg_customAiUrl: customAiUrlField.text
    property alias cfg_customAiKey: customAiKeyField.text
    property alias cfg_customAiModel: customAiModelField.text
    // Onglet « Prompts » : chaque entrée est un JSON { icon, image, title, text }.
    property var cfg_aiPrompts: []
    property var cfg_launchers: []
    property var cfg_appGroups: []

    // Plasma setzt zu jedem Konfigurationsschluessel nicht nur cfg_<key>,
    // sondern auch cfg_<key>Default auf dieser Seite. Fehlen die Deklarationen,
    // meldet plasmashell beim Oeffnen der Seite fuer jeden Schluessel
    // "Setting initial properties failed" und der Knopf "Voreinstellungen"
    // kann nicht erkennen, welcher Wert der Standard ist. Die hier gesetzten
    // Werte spiegeln contents/config/main.xml; Plasma ueberschreibt sie beim
    // Laden ohnehin mit den echten Vorgaben.
    property int cfg_dockPositionDefault: 0
    property real cfg_maxScaleDefault: 1.45
    property int cfg_zoomRadiusDefault: 70
    property int cfg_iconSizeDefault: 44
    property int cfg_iconSpacingDefault: 4
    property int cfg_dockMarginDefault: 16
    property int cfg_dockCrossMarginDefault: 5
    property int cfg_screenEdgeMarginDefault: 8
    property real cfg_backgroundOpacityDefault: 0.55
    property bool cfg_useThemeBackgroundDefault: true
    property color cfg_customBackgroundColorDefault: "#20242b"
    property bool cfg_useThemeIndicatorColorDefault: true
    property color cfg_indicatorColorDefault: "#3daee9"
    property int cfg_cornerRadiusDefault: 12
    property real cfg_borderOpacityDefault: 0.22
    property real cfg_borderStrengthDefault: -1
    property real cfg_borderWidthDefault: 1.0
    property bool cfg_glassManageDefault: false
    property bool cfg_borderColorFromWallpaperDefault: true
    property int cfg_glassThicknessDefault: 16
    property real cfg_glassStrengthDefault: 1.0
    property real cfg_glassProfileDefault: 1.0
    property real cfg_glassDispersionDefault: 0.25
    property bool cfg_liveBackdropDefault: true
    property real cfg_wallpaperBlurDefault: 0
    property string cfg_wallpaperBlurImageDefault: ""
    property string cfg_folderIconImageDefault: ""
    property real cfg_shadowOpacityDefault: 0.42
    property bool cfg_showHighlightDefault: true
    property real cfg_highlightStrengthDefault: -1
    property bool cfg_perDesktopDockDefault: true
    property real cfg_borderLightIntensityDefault: -1
    property bool cfg_borderFollowMouseDefault: true
    property bool cfg_hideOnMaximizedDefault: true
    property bool cfg_windowsAvoidDockDefault: true
    property int cfg_maximizedRevealDelayDefault: 0
    property int cfg_launchAnimationDefault: 1
    property real cfg_magnificationSpringDefault: 50.0
    property real cfg_magnificationDampingDefault: 1.0
    property int cfg_clickBounceHeightDefault: 4
    property int cfg_launchBounceHeightDefault: 8
    property int cfg_dockRevealDurationDefault: 140
    property int cfg_dockHideDurationDefault: 160
    property int cfg_appGroupPopupDurationDefault: 180
    property real cfg_appGroupPopupOvershootDefault: 1.35
    property real cfg_folderHoverScaleDefault: 1.06
    property bool cfg_showFolderViewDefault: true
    property string cfg_folderUrlDefault: ""
    property bool cfg_autoOpenFolderWithOpenDocumentDefault: true
    property bool cfg_autoOpenAppGroupWithRunningAppDefault: true
    property bool cfg_allowAppGroupsDefault: true
    property int cfg_appGroupViewModeDefault: 1
    property var cfg_folderUrlsDefault: []
    property var cfg_userSeparatorsDefault: []
    property bool cfg_showTrashDefault: true
    property bool cfg_showRemovableVolumesDefault: true
    property bool cfg_openRemovableVolumesInNewTabDefault: false
    property bool cfg_showDesktopSwitcherDefault: true
    property int cfg_desktopSwitcherPositionDefault: 0
    property int cfg_desktopSwitcherLabelModeDefault: 0
    property bool cfg_showPowerButtonDefault: true
    property int cfg_powerButtonPositionDefault: 1
    property bool cfg_showProgressIndicatorsDefault: true
    property bool cfg_showKdeConnectRecentSharesDefault: true
    property bool cfg_showSpotlightButtonDefault: true
    property bool cfg_showSiriButtonDefault: true
    property string cfg_spotlightIconImageDefault: ""
    property bool cfg_spotlightLiveBackdropDefault: true
    property real cfg_spotlightGlassTintDefault: 0.3
    property real cfg_spotlightGlassDarkenDefault: 0
    property real cfg_spotlightBorderStrengthDefault: 0.8
    property real cfg_spotlightBorderWidthDefault: 1.5
    property int cfg_spotlightMenuBlurDefault: 10
    property int cfg_spotlightMenuThicknessDefault: 35
    property int cfg_spotlightMenuRefractionDefault: 65
    property real cfg_spotlightMenuIorDefault: 1.7
    property real cfg_spotlightMenuChromaDefault: 0.3
    property real cfg_spotlightMenuSpecDefault: 0.7
    property real cfg_spotlightMenuSpeedDefault: 1.0
    property real cfg_spotlightOpenSpeedDefault: 1.0
    property int cfg_menuCornerRadiusDefault: 14
    property bool cfg_menuItemRadiusSameDefault: false
    property int cfg_menuItemCornerRadiusDefault: 10
    property string cfg_siriIconImageDefault: ""
    property bool cfg_spotlightReplaceLauncherDefault: true
    property var cfg_spotlightFavoritesDefault: []
    property int cfg_aiProviderDefault: 0
    property string cfg_geminiApiKeyDefault: ""
    property string cfg_geminiModelDefault: "gemini-3.8-flash"
    property bool cfg_geminiWebSearchDefault: true
    property int cfg_glmBackendDefault: 0
    property string cfg_groqApiKeyDefault: ""
    property string cfg_groqModelDefault: "llama-3.3-70b-versatile"
    property int cfg_siriThemeDefault: 1
    property bool cfg_siriSidebarBlurDefault: true
    property string cfg_glmModelDefault: "glm-5.3-flash-free"
    property string cfg_glmApiKeyDefault: ""
    property string cfg_glmBaseUrlDefault: "https://opencode.ai/inference/openai/v1"
    property string cfg_customAiNameDefault: ""
    property string cfg_customAiUrlDefault: ""
    property string cfg_customAiKeyDefault: ""
    property string cfg_customAiModelDefault: ""
    property var cfg_aiPromptsDefault: []
    property var cfg_appGroupsDefault: []
    property var cfg_launchersDefault: []

    // Accepted for compatibility with the configuration page instance that
    // existed before 1.3 and with Plasma's standard applet page properties.
    property bool cfg_showDockBackground: false
    property bool cfg_expanding: false
    property int cfg_length: 0

    // ------------------------------------------------------------------
    // Copier / coller le style, réinitialiser
    // ------------------------------------------------------------------
    // Réglages numériques : clé -> [minimum, maximum]. Sert aussi à valider
    // un style collé (une valeur hors plage est ramenée dans la plage).
    readonly property var styleNumberRanges: ({
        "dockPosition": [0, 2], "maxScale": [1, 2], "zoomRadius": [30, 200],
        "iconSize": [24, 96], "iconSpacing": [0, 32], "dockMargin": [4, 40],
        "dockCrossMargin": [0, 20], "screenEdgeMargin": [0, 32],
        "backgroundOpacity": [0.15, 1], "cornerRadius": [0, 48],
        "borderStrength": [0, 1], "borderLightIntensity": [0, 2],
        "borderWidth": [0.5, 4],
        "glassThickness": [4, 60], "glassStrength": [0, 2],
        "glassProfile": [0.5, 3], "glassDispersion": [0, 1],
        "wallpaperBlur": [0, 1],
        "shadowOpacity": [0, 0.7],
        "highlightStrength": [0, 2],
        "launchAnimation": [0, 1], "magnificationSpring": [20, 60],
        "magnificationDamping": [0.2, 1], "clickBounceHeight": [0, 16],
        "launchBounceHeight": [0, 24], "dockRevealDuration": [60, 400],
        "dockHideDuration": [60, 400], "appGroupPopupDuration": [60, 400],
        "maximizedRevealDelay": [0, 2000],
        "appGroupPopupOvershoot": [0, 3], "folderHoverScale": [1, 1.2],
        "appGroupViewMode": [0, 1],
        "powerButtonPosition": [0, 1], "desktopSwitcherPosition": [0, 1],
        "desktopSwitcherLabelMode": [0, 1],
        // Onglet « Spotlight » : teinte, assombrissement et liseré.
        "spotlightGlassTint": [0, 1], "spotlightGlassDarken": [0, 1],
        "spotlightBorderStrength": [0, 1], "spotlightBorderWidth": [0.5, 4],
        // Liquid Glass du menu d'applications.
        "spotlightMenuBlur": [0, 64], "spotlightMenuThickness": [1, 80],
        "spotlightMenuRefraction": [0, 300], "spotlightMenuIor": [1, 4],
        "spotlightMenuChroma": [0, 1], "spotlightMenuSpec": [0, 1],
        "spotlightMenuSpeed": [0.25, 4],
        "spotlightOpenSpeed": [0.25, 4],
        // Angles des menus et du surlignage de l'entrée survolée.
        "menuCornerRadius": [4, 40], "menuItemCornerRadius": [0, 20]
    })
    // Réglages du verre du Spotlight (onglet « Spotlight ») : remis à zéro avec
    // « Réinitialiser ».
    readonly property var spotlightGlassKeys: [
        "spotlightLiveBackdrop", "spotlightGlassTint", "spotlightGlassDarken",
        "spotlightBorderStrength", "spotlightBorderWidth",
        "spotlightMenuBlur", "spotlightMenuThickness", "spotlightMenuRefraction",
        "spotlightMenuIor", "spotlightMenuChroma", "spotlightMenuSpec", "spotlightMenuSpeed",
        "spotlightOpenSpeed"
    ]
    readonly property var styleBooleanKeys: [
        "useThemeBackground", "hideOnMaximized", "windowsAvoidDock", "showFolderView",
        "autoOpenFolderWithOpenDocument", "autoOpenAppGroupWithRunningApp", "allowAppGroups",
        "showTrash", "showRemovableVolumes", "openRemovableVolumesInNewTab",
        "showDesktopSwitcher", "showPowerButton", "showProgressIndicators",
        "showKdeConnectRecentShares", "perDesktopDock",
        "showSpotlightButton", "showSiriButton",
        "useThemeIndicatorColor", "borderColorFromWallpaper",
        "liveBackdrop",
        // Case « Liquid Glass » du Dock, verre temps réel et lanceur du Spotlight.
        "glassManage", "spotlightLiveBackdrop", "spotlightReplaceLauncher",
        "menuItemRadiusSame"
    ]
    // Images choisies (chemins) : copiées avec le style.
    readonly property var styleStringKeys: [
        "customBackgroundColor", "indicatorColor", "wallpaperBlurImage",
        "folderIconImage", "spotlightIconImage", "siriIconImage"
    ]
    // Réglages de l'assistant IA copiés avec le style. Les clés d'API
    // (geminiApiKey, groqApiKey, glmApiKey, customAiKey) n'en font JAMAIS partie.
    readonly property var styleAiNumberKeys: ({
        "aiProvider": [0, 3], "glmBackend": [0, 1], "siriTheme": [0, 1]
    })
    readonly property var styleAiBooleanKeys: ["geminiWebSearch", "siriSidebarBlur"]
    readonly property var styleAiStringKeys: ["geminiModel", "groqModel", "glmModel",
        "glmBaseUrl", "customAiName", "customAiUrl", "customAiModel"]
    // Contenu du Dock (icônes épinglées, groupes, dossiers) : copié et collé
    // avec le style, mais jamais touché par la réinitialisation.
    // spotlightFavorites : les applications mises en favoris dans le menu
    // d'applications du Spotlight.
    readonly property var contentListKeys: ["launchers", "appGroups", "folderUrls",
        "userSeparators", "spotlightFavorites", "aiPrompts"]

    function effectiveStyleValue(key) {
        if (key === "borderStrength") {
            return cfg_borderStrength >= 0
                ? cfg_borderStrength : Math.min(1, cfg_borderOpacity / 0.5);
        }
        if (key === "borderLightIntensity") {
            return cfg_borderLightIntensity >= 0
                ? cfg_borderLightIntensity : (cfg_borderFollowMouse ? 1 : 0);
        }
        if (key === "highlightStrength") {
            return cfg_highlightStrength >= 0
                ? cfg_highlightStrength : (cfg_showHighlight ? 1 : 0);
        }
        return configPage["cfg_" + key];
    }

    function collectStyle() {
        var settings = {};
        for (var key in styleNumberRanges) {
            settings[key] = Number(effectiveStyleValue(key));
        }
        for (var b = 0; b < styleBooleanKeys.length; ++b) {
            settings[styleBooleanKeys[b]] =
                Boolean(configPage["cfg_" + styleBooleanKeys[b]]);
        }
        for (var t = 0; t < styleStringKeys.length; ++t) {
            settings[styleStringKeys[t]] = String(configPage["cfg_" + styleStringKeys[t]]);
        }
        for (var an in styleAiNumberKeys) {
            settings[an] = Number(configPage["cfg_" + an]);
        }
        for (var ab = 0; ab < styleAiBooleanKeys.length; ++ab) {
            settings[styleAiBooleanKeys[ab]] =
                Boolean(configPage["cfg_" + styleAiBooleanKeys[ab]]);
        }
        for (var as = 0; as < styleAiStringKeys.length; ++as) {
            settings[styleAiStringKeys[as]] =
                String(configPage["cfg_" + styleAiStringKeys[as]]);
        }
        var contents = {
            "folderUrl": String(cfg_folderUrl)
        };
        for (var l = 0; l < contentListKeys.length; ++l) {
            var list = configPage["cfg_" + contentListKeys[l]];
            contents[contentListKeys[l]] = list ? Array.from(list) : [];
        }
        return {
            "format": "macos-dock-style",
            "version": 2,
            "settings": settings,
            "contents": contents
        };
    }

    function showStyleMessage(kind, text) {
        styleMessage.type = kind;
        styleMessage.text = text;
        styleMessage.visible = true;
    }

    function copyStyle() {
        clipboardHelper.text = JSON.stringify(collectStyle());
        clipboardHelper.selectAll();
        clipboardHelper.copy();
        clipboardHelper.deselect();
        showStyleMessage(Kirigami.MessageType.Positive,
            i18n("Style copied: all settings and the Dock icons are in the clipboard."));
    }

    function applyStyle(style) {
        var settings = style.settings || {};
        var contents = style.contents || {};

        for (var key in styleNumberRanges) {
            if (settings[key] === undefined) {
                continue;
            }
            var number = Number(settings[key]);
            if (!Number.isFinite(number)) {
                continue;
            }
            var range = styleNumberRanges[key];
            number = Math.min(range[1], Math.max(range[0], number));
            configPage["cfg_" + key] = number;
        }
        for (var b = 0; b < styleBooleanKeys.length; ++b) {
            var boolKey = styleBooleanKeys[b];
            if (settings[boolKey] !== undefined) {
                configPage["cfg_" + boolKey] = Boolean(settings[boolKey]);
            }
        }
        if (typeof settings["customBackgroundColor"] === "string"
                && /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(
                    settings["customBackgroundColor"])) {
            cfg_customBackgroundColor = settings["customBackgroundColor"];
        }
        if (typeof settings["indicatorColor"] === "string"
                && /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(
                    settings["indicatorColor"])) {
            cfg_indicatorColor = settings["indicatorColor"];
        }
        for (var t = 0; t < styleStringKeys.length; ++t) {
            var stringKey = styleStringKeys[t];
            // Les deux couleurs sont déjà traitées (et validées) plus haut.
            if (stringKey !== "customBackgroundColor" && stringKey !== "indicatorColor"
                    && typeof settings[stringKey] === "string") {
                configPage["cfg_" + stringKey] = settings[stringKey];
            }
        }
        for (var an in styleAiNumberKeys) {
            var aiNumber = Number(settings[an]);
            if (settings[an] !== undefined && Number.isFinite(aiNumber)) {
                configPage["cfg_" + an] = Math.min(styleAiNumberKeys[an][1],
                    Math.max(styleAiNumberKeys[an][0], Math.round(aiNumber)));
            }
        }
        for (var ab = 0; ab < styleAiBooleanKeys.length; ++ab) {
            if (settings[styleAiBooleanKeys[ab]] !== undefined) {
                configPage["cfg_" + styleAiBooleanKeys[ab]] =
                    Boolean(settings[styleAiBooleanKeys[ab]]);
            }
        }
        for (var as = 0; as < styleAiStringKeys.length; ++as) {
            if (typeof settings[styleAiStringKeys[as]] === "string") {
                configPage["cfg_" + styleAiStringKeys[as]] = settings[styleAiStringKeys[as]];
            }
        }
        // Les anciennes cases restent cohérentes avec les curseurs.
        cfg_showHighlight = effectiveStyleValue("highlightStrength") > 0.001;
        cfg_borderFollowMouse =
            effectiveStyleValue("borderLightIntensity") > 0.001;

        if (typeof contents["folderUrl"] === "string") {
            cfg_folderUrl = contents["folderUrl"];
        }
        for (var l = 0; l < contentListKeys.length; ++l) {
            var listKey = contentListKeys[l];
            if (Array.isArray(contents[listKey])) {
                configPage["cfg_" + listKey] = contents[listKey].map(String);
            }
        }
    }

    function pasteStyle() {
        clipboardHelper.text = "";
        clipboardHelper.paste();
        var style = null;
        try {
            style = JSON.parse(clipboardHelper.text);
        } catch (error) {
            style = null;
        }
        clipboardHelper.text = "";
        if (!style || style.format !== "macos-dock-style"
                || typeof style.settings !== "object") {
            showStyleMessage(Kirigami.MessageType.Error,
                i18n("The clipboard does not contain a Dock style. Use “Copy style” first."));
            return;
        }
        applyStyle(style);
        showStyleMessage(Kirigami.MessageType.Positive,
            i18n("Style pasted. Click “Apply” to save it."));
    }

    function resetSettings() {
        var keys = Object.keys(styleNumberRanges).concat(
            styleBooleanKeys, ["customBackgroundColor", "indicatorColor",
                "wallpaperBlurImage", "folderIconImage",
                "spotlightIconImage", "siriIconImage"].concat(spotlightGlassKeys));
        for (var i = 0; i < keys.length; ++i) {
            var key = keys[i];
            var fallback = configPage["cfg_" + key + "Default"];
            if (fallback !== undefined) {
                configPage["cfg_" + key] = fallback;
            }
        }
        // Les curseurs ont -1 (« jamais réglé ») comme valeur par défaut
        // technique : on les remet explicitement à leur valeur d'origine.
        cfg_highlightStrength = 1.0;
        cfg_borderStrength = 0.5;
        cfg_borderLightIntensity = 1.0;
        cfg_borderFollowMouse = true;
        cfg_showHighlight = true;
        cfg_glassManage = false;
        showStyleMessage(Kirigami.MessageType.Information,
            i18n("Settings reset. Dock icons were kept. Click “Apply” to save."));
    }

    // Champ de mot de passe avec un bouton « afficher ».
    component SecretField: RowLayout {
        id: secretField

        property alias text: secretInput.text
        property alias placeholderText: secretInput.placeholderText

        QQC2.TextField {
            id: secretInput

            Layout.fillWidth: true
            echoMode: revealButton.checked ? TextInput.Normal : TextInput.Password
            selectByMouse: true
            // Aucune aide à la saisie : le texte est un secret.
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        }

        QQC2.Button {
            id: revealButton

            checkable: true
            icon.name: checked ? "password-show-off" : "password-show-on"

            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.text: checked ? i18n("Hide") : i18n("Show")
        }
    }

    // Vérifie la clé Gemini : liste les modèles qu'elle peut utiliser.
    // Modèles de conversation renvoyés par Groq pour la clé saisie (rempli par
    // « Tester la clé »).
    property var groqFetchedModels: []
    readonly property var groqSuggestedModels: ["llama-3.3-70b-versatile",
        "openai/gpt-oss-120b", "openai/gpt-oss-20b", "llama-3.1-8b-instant"]

    function testGroq() {
        var key = String(groqKeyField.text).trim();
        if (key.length === 0) {
            groqTestResult.text = i18n("Enter an API key first.");
            return;
        }
        groqTestResult.text = i18n("Testing…");
        var request = new XMLHttpRequest();
        request.open("GET", "https://api.groq.com/openai/v1/models");
        request.setRequestHeader("Authorization", "Bearer " + key);
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE) {
                return;
            }
            if (request.status === 0) {
                groqTestResult.text = i18n("Network error: Groq could not be reached.");
                return;
            }
            if (request.status !== 200) {
                groqTestResult.text = i18n("Key rejected (HTTP %1).", request.status);
                return;
            }
            var names = [];
            try {
                var models = JSON.parse(request.responseText).data || [];
                for (var i = 0; i < models.length; ++i) {
                    var id = String(models[i].id || "");
                    if (id.length > 0 && models[i].active !== false
                            && !/(whisper|orpheus|playai|tts|guard|embed|distil)/i.test(id)) {
                        names.push(id);
                    }
                }
            } catch (error) {
                names = [];
            }
            names.sort();
            configPage.groqFetchedModels = names;
            var wanted = String(groqModelField.text).trim();
            if (names.length === 0) {
                groqTestResult.text = i18n("Key accepted.");
            } else if (wanted.length === 0 || names.indexOf(wanted) >= 0) {
                groqTestResult.text = i18n("Key accepted, %1 models available. Use the list to choose one.",
                    names.length);
            } else {
                groqTestResult.text = i18n("Key accepted, but model “%1” was not found. Use the list to choose one.",
                    wanted);
            }
        };
        request.send();
    }

    function testGemini() {
        var key = String(geminiKeyField.text).trim();
        if (key.length === 0) {
            geminiTestResult.text = i18n("Enter an API key first.");
            return;
        }
        geminiTestResult.text = i18n("Testing…");
        var request = new XMLHttpRequest();
        request.open("GET", "https://generativelanguage.googleapis.com/v1beta/models?pageSize=200");
        request.setRequestHeader("x-goog-api-key", key);
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE) {
                return;
            }
            if (request.status === 0) {
                geminiTestResult.text = i18n("Network error: Google could not be reached.");
                return;
            }
            if (request.status !== 200) {
                geminiTestResult.text = i18n("Key rejected (HTTP %1).", request.status);
                return;
            }
            var names = [];
            try {
                var models = JSON.parse(request.responseText).models || [];
                for (var i = 0; i < models.length; ++i) {
                    var methods = models[i].supportedGenerationMethods || [];
                    if (methods.indexOf("generateContent") >= 0) {
                        names.push(String(models[i].name).replace(/^models\//, ""));
                    }
                }
            } catch (error) {
                names = [];
            }
            var wanted = String(geminiModelField.text).trim();
            if (names.indexOf(wanted) >= 0) {
                geminiTestResult.text = i18n("Key accepted, model “%1” is available.", wanted);
            } else {
                var flash = names.filter(function (name) {
                    return /flash/.test(name) && !/(image|tts|live|audio|preview)/.test(name);
                }).slice(0, 6);
                geminiTestResult.text = i18n("Key accepted, but model “%1” was not found. Try: %2",
                    wanted, flash.join(", "));
            }
        };
        request.send();
    }

    // --- Onglet « Prompts » -------------------------------------------------
    // Le modèle de la liste est chargé depuis cfg_aiPrompts, puis réécrit dans
    // cfg_aiPrompts à chaque modification (sans recharger le modèle : le champ
    // en cours de saisie garde le focus).
    property bool promptWriting: false

    ListModel {
        id: promptModel
    }

    function loadPrompts() {
        promptModel.clear();
        var raw = cfg_aiPrompts || [];
        for (var i = 0; i < raw.length; ++i) {
            try {
                var item = JSON.parse(String(raw[i]));
                promptModel.append({
                    "pIcon": String(item.icon || ""),
                    "pImage": String(item.image || ""),
                    "pTitle": String(item.title || ""),
                    "pText": String(item.text || "")
                });
            } catch (error) {
                continue;
            }
        }
    }

    function savePrompts() {
        var list = [];
        for (var i = 0; i < promptModel.count; ++i) {
            var row = promptModel.get(i);
            list.push(JSON.stringify({
                "icon": row.pIcon, "image": row.pImage,
                "title": row.pTitle, "text": row.pText
            }));
        }
        promptWriting = true;
        cfg_aiPrompts = list;
        promptWriting = false;
    }

    onCfg_aiPromptsChanged: {
        if (!promptWriting) {
            loadPrompts();
        }
    }

    Component.onCompleted: {
        loadPrompts();
        updateFormWide();
        // Barre de défilement toujours présente (voir plus haut) ; ignoré si la
        // version de Kirigami n'a pas cette propriété.
        try {
            configPage.verticalScrollBarPolicy = QQC2.ScrollBar.AlwaysOn;
        } catch (e) {
        }
    }

    FileDialog {
        id: promptImageDialog

        property int targetIndex: -1

        title: i18n("Choose the image for this prompt")
        nameFilters: [i18n("Images (*.png *.jpg *.jpeg *.webp *.bmp *.svg *.ico)")]
        onAccepted: {
            if (targetIndex >= 0 && targetIndex < promptModel.count) {
                promptModel.setProperty(targetIndex, "pImage", String(selectedFile));
                configPage.savePrompts();
            }
        }
    }

    // Presse-papiers : un TextEdit invisible est le moyen le plus simple
    // d'accéder au presse-papiers du système depuis QML.
    TextEdit {
        id: clipboardHelper

        visible: false
        width: 0
        height: 0
    }

    Kirigami.PromptDialog {
        id: resetDialog

        title: i18n("Reset settings")
        subtitle: i18n("All settings of every tab will return to their default values. The icons kept in the Dock are not affected.")
        standardButtons: Kirigami.Dialog.Ok | Kirigami.Dialog.Cancel
        onAccepted: configPage.resetSettings()
    }


    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Kirigami.Units.largeSpacing

        // La barre prend exactement la largeur disponible et répartit sa
        // largeur entre les onglets au prorata de leur texte : les sept onglets
        // restent tous visibles, même dans une fenêtre étroite (sinon la barre
        // défile et saute vers la droite pour montrer l'onglet courant).
        Item {
            id: tabBarHost

            Layout.fillWidth: true
            Layout.minimumWidth: 0
            implicitWidth: 0
            implicitHeight: tabBar.implicitHeight

            QQC2.TabBar {
                id: tabBar

                width: tabBarHost.width

                QQC2.TabButton {
                    id: tabButton0
                    text: i18n("Appearance")
                    width: configPage.tabButtonWidth(tabButton0)
                }

                QQC2.TabButton {
                    id: tabButton1
                    text: i18n("Glass")
                    width: configPage.tabButtonWidth(tabButton1)
                }

                QQC2.TabButton {
                    id: tabButton2
                    text: i18n("Animation")
                    width: configPage.tabButtonWidth(tabButton2)
                }

                QQC2.TabButton {
                    id: tabButton3
                    text: i18n("Dock items")
                    width: configPage.tabButtonWidth(tabButton3)
                }

                QQC2.TabButton {
                    id: tabButton4
                    text: i18n("Miscellaneous")
                    width: configPage.tabButtonWidth(tabButton4)
                }

                QQC2.TabButton {
                    id: tabButton5
                    text: i18n("Spotlight")
                    width: configPage.tabButtonWidth(tabButton5)
                }

                QQC2.TabButton {
                    id: tabButton6
                    text: i18n("Siri AI")
                    width: configPage.tabButtonWidth(tabButton6)
                }
            }
        }

        StackLayout {
            id: tabStack

            Layout.fillWidth: true
            // Chaque onglet a sa propre hauteur : on ne réserve pas celle du
            // plus haut.
            Layout.preferredHeight: tabStack.children[tabStack.currentIndex]
                ? tabStack.children[tabStack.currentIndex].implicitHeight : 0
            currentIndex: tabBar.currentIndex

            Kirigami.FormLayout {
                // Mode décidé par la page (largeur seule), pas par Kirigami :
                // son calcul dépend de la largeur des contenus et fait sauter
                // le formulaire d'une colonne à deux colonnes.
                wideMode: configPage.formWide

                QQC2.ComboBox {
                    id: dockPositionCombo

                    Kirigami.FormData.label: i18n("Dock position:")
                    model: [i18n("Bottom"), i18n("Left"), i18n("Right")]
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Icon size:")

                    QQC2.Slider {
                        id: iconSizeSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 24
                        to: 96
                        stepSize: 2
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(iconSizeSlider.value) + i18n(" px")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Icon spacing:")

                    QQC2.Slider {
                        id: iconSpacingSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 32
                        stepSize: 1
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(iconSpacingSlider.value) + i18n(" px")
                    }
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("The spacing stays exactly as set here. It is reduced only when the Dock is about to touch the edges of the screen, so the icons never leave it.")
                    opacity: 0.78
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Left/right margin:")

                    QQC2.Slider {
                        id: dockMarginSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 4
                        to: 40
                        stepSize: 1
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(dockMarginSlider.value) + i18n(" px")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Top/bottom margin:")

                    QQC2.Slider {
                        id: dockCrossMarginSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 20
                        stepSize: 1
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(dockCrossMarginSlider.value) + i18n(" px")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Distance from screen edge:")

                    QQC2.Slider {
                        id: screenEdgeMarginSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 32
                        stepSize: 1
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(screenEdgeMarginSlider.value) + i18n(" px")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Background opacity:")

                    QQC2.Slider {
                        id: backgroundOpacitySlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0.15
                        to: 1.0
                        stepSize: 0.05
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(backgroundOpacitySlider.value * 100) + "%"
                    }
                }

                QQC2.CheckBox {
                    id: useThemeBackgroundCheckBox

                    Kirigami.FormData.label: i18n("Background:")
                    text: i18n("Use color from the Plasma theme")
                }

                KQuickControls.ColorButton {
                    id: backgroundColorButton

                    Kirigami.FormData.label: i18n("Custom background color:")
                    enabled: !useThemeBackgroundCheckBox.checked
                    showAlphaChannel: false
                    dialogTitle: i18n("Choose Dock Background Color")
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Corner radius:")

                    QQC2.Slider {
                        id: cornerRadiusSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 48
                        stepSize: 1
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(cornerRadiusSlider.value) + i18n(" px")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Border intensity:")

                    QQC2.Slider {
                        id: borderStrengthSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 1
                        stepSize: 0.02
                        live: true
                        value: configPage.cfg_borderStrength >= 0
                            ? configPage.cfg_borderStrength
                            : Math.min(1, configPage.cfg_borderOpacity / 0.5)
                        onMoved: configPage.cfg_borderStrength = value
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(borderStrengthSlider.value * 100) + "%"
                    }
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Brightness of the border: 100 % is a solid outline, 0 % removes it.")
                    opacity: 0.78
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Border width:")

                    QQC2.Slider {
                        id: borderWidthSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0.5
                        to: 4
                        stepSize: 0.5
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: borderWidthSlider.value.toFixed(1) + i18n(" px")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Border light:")

                    QQC2.Slider {
                        id: borderLightSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 2
                        stepSize: 0.05
                        live: true
                        value: configPage.cfg_borderLightIntensity >= 0
                            ? configPage.cfg_borderLightIntensity
                            : (configPage.cfg_borderFollowMouse ? 1 : 0)
                        onMoved: {
                            configPage.cfg_borderLightIntensity = value;
                            configPage.cfg_borderFollowMouse = value > 0.001;
                        }
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(borderLightSlider.value * 100) + "%"
                    }
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Intensity of the light that follows the mouse along the border: 100 % is the original look, 0 % turns the light off.")
                    opacity: 0.78
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Background blur:")

                    QQC2.Slider {
                        id: wallpaperBlurSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 1
                        // Un cran = 1 px (la valeur enregistrée va de 0 à 1 pour 60 px).
                        stepSize: 1 / 60
                        snapMode: QQC2.Slider.SnapAlways
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(wallpaperBlurSlider.value * 60) > 0
                            ? Math.round(wallpaperBlurSlider.value * 60) + i18n(" px")
                            : i18n("Off")
                    }
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Blurs what is behind the Dock (the wallpaper and the windows); the higher the value, the blurrier. 0 px turns the blur off. To save memory and power, the blurred image stays still until a window moves. The Dock draws this itself: KWin is not used.")
                    opacity: 0.78
                }

                QQC2.CheckBox {
                    id: borderColorCheckBox

                    Kirigami.FormData.label: i18n("Border color:")
                    text: i18n("Each part of the border takes the color of the wallpaper behind it")
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("If the border stays white, check the detected wallpaper below or choose the image yourself.")
                    opacity: 0.78
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Wallpaper image:")

                    QQC2.TextField {
                        id: wallpaperBlurImageField
                        Layout.fillWidth: true
                        placeholderText: i18n("Automatic")
                    }

                    QQC2.Button {
                        text: i18n("Choose…")
                        icon.name: "document-open"
                        onClicked: wallpaperImageDialog.open()
                    }

                    QQC2.Button {
                        icon.name: "edit-clear"
                        enabled: wallpaperBlurImageField.text.length > 0
                        onClicked: wallpaperBlurImageField.text = ""

                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.text: i18n("Detect the wallpaper automatically")
                    }
                }

                FileDialog {
                    id: wallpaperImageDialog

                    title: i18n("Choose the wallpaper image")
                    nameFilters: [i18n("Images (*.png *.jpg *.jpeg *.webp *.bmp *.avif)")]
                    onAccepted: wallpaperBlurImageField.text =
                        String(selectedFile)
                }

                Loader {
                    Kirigami.FormData.label: i18n("Detected wallpaper:")
                    Layout.fillWidth: true
                    source: "WallpaperStatus.qml"
                    onLoaded: item.manualImage = Qt.binding(function() {
                        return wallpaperBlurImageField.text;
                    })
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Glass highlight:")

                    QQC2.Slider {
                        id: highlightStrengthSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 2
                        stepSize: 0.05
                        live: true
                        value: configPage.cfg_highlightStrength >= 0
                            ? configPage.cfg_highlightStrength
                            : (configPage.cfg_showHighlight ? 1 : 0)
                        onMoved: {
                            configPage.cfg_highlightStrength = value;
                            configPage.cfg_showHighlight = value > 0.001;
                        }
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(highlightStrengthSlider.value * 100) + "%"
                    }
                }

                Item {
                    Kirigami.FormData.label: i18n("Preview:")
                    Layout.fillWidth: true
                    implicitHeight: 64

                    DockBackground {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(parent.width, 280)
                        height: 52
                        surfaceOpacity: backgroundOpacitySlider.value
                        useThemeColor: useThemeBackgroundCheckBox.checked
                        customColor: backgroundColorButton.color
                        requestedRadius: cornerRadiusSlider.value
                        id: previewBackground
                        borderStrength: borderStrengthSlider.value
                        borderWidth: borderWidthSlider.value
                        showShadow: false
                        highlightStrength: highlightStrengthSlider.value
                        lightActive: previewHover.hovered
                        lightIntensity: borderLightSlider.value
                        lightX: previewHover.point.position.x
                            - previewBackground.x
                        lightY: previewHover.point.position.y
                            - previewBackground.y
                    }

                    HoverHandler {
                        id: previewHover
                    }
                }
            }

            // ---------------------------------------------------------------
            // Onglet Glass : Liquid Glass dessiné par le Dock
            // ---------------------------------------------------------------
            Kirigami.FormLayout {
                // Mode décidé par la page (largeur seule), pas par Kirigami :
                // son calcul dépend de la largeur des contenus et fait sauter
                // le formulaire d'une colonne à deux colonnes.
                wideMode: configPage.formWide

                QQC2.CheckBox {
                    id: glassManageCheckBox

                    Kirigami.FormData.label: i18n("Liquid Glass:")
                    text: i18n("Bend what is behind the Dock at its edges, like glass")
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("The Dock draws the glass itself, without KWin: it never changes the desktop effects. The blur is set in the Appearance tab (Background blur); the tint is the Background opacity.")
                    opacity: 0.78
                }

                QQC2.CheckBox {
                    id: liveBackdropCheckBox

                    Kirigami.FormData.label: i18n("Windows in the glass:")
                    text: i18n("Show the windows behind the Dock through the glass")
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Applies to the background blur and to Liquid Glass. The windows are captured through PipeWire, like the window previews (Wayland only). The image is taken again when a window moves; with blur on, a video behind the Dock stays still. Untick it to show only the wallpaper.")
                    opacity: 0.78
                }

                Kirigami.Separator {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Glass")
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Edge thickness:")
                    enabled: glassManageCheckBox.checked

                    QQC2.Slider {
                        id: glassThicknessSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 4
                        to: 60
                        stepSize: 1
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(glassThicknessSlider.value) + i18n(" px")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Lens strength:")
                    enabled: glassManageCheckBox.checked

                    QQC2.Slider {
                        id: glassStrengthSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 2
                        stepSize: 0.05
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(glassStrengthSlider.value * 100) + "%"
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Edge profile:")
                    enabled: glassManageCheckBox.checked

                    QQC2.Slider {
                        id: glassProfileSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0.5
                        to: 3
                        stepSize: 0.1
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: glassProfileSlider.value.toFixed(1)
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Colored fringes:")
                    enabled: glassManageCheckBox.checked

                    QQC2.Slider {
                        id: glassDispersionSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 1
                        stepSize: 0.05
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(glassDispersionSlider.value * 100) + "%"
                    }
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("The light that follows the mouse around the Dock border is set in the Appearance tab.")
                    opacity: 0.78
                }
            }

            Kirigami.FormLayout {
                // Mode décidé par la page (largeur seule), pas par Kirigami :
                // son calcul dépend de la largeur des contenus et fait sauter
                // le formulaire d'une colonne à deux colonnes.
                wideMode: configPage.formWide

                RowLayout {
                    Kirigami.FormData.label: i18n("Maximum magnification:")

                    QQC2.Slider {
                        id: maxScaleSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 1.0
                        to: 2.0
                        stepSize: 0.05
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: maxScaleSlider.value.toFixed(2) + "×"
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Magnification radius:")

                    QQC2.Slider {
                        id: zoomRadiusSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 30
                        to: 200
                        stepSize: 5
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(zoomRadiusSlider.value) + i18n(" px")
                    }
                }

                QQC2.ComboBox {
                    id: launchAnimationCombo

                    Kirigami.FormData.label: i18n("Launch animation:")
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 20
                    model: [i18n("None"), i18n("Bounce")]
                }

                QQC2.Label {
                    Kirigami.FormData.label: i18n("Magnification dynamics:")
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Response controls speed; damping controls how firmly the magnification settles without oscillating.")
                    opacity: 0.78
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Magnification response:")

                    QQC2.Slider {
                        id: magnificationSpringSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 20.0
                        to: 60.0
                        stepSize: 1.0
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: magnificationSpringSlider.value.toFixed(1)
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Magnification damping:")

                    QQC2.Slider {
                        id: magnificationDampingSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0.2
                        to: 1.0
                        stepSize: 0.05
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: magnificationDampingSlider.value.toFixed(2)
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Click bounce height:")

                    QQC2.Slider {
                        id: clickBounceHeightSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 16
                        stepSize: 1
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(clickBounceHeightSlider.value) + i18n(" px")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Launch bounce height:")

                    QQC2.Slider {
                        id: launchBounceHeightSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 24
                        stepSize: 1
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(launchBounceHeightSlider.value) + i18n(" px")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Show Dock duration:")

                    QQC2.Slider {
                        id: dockRevealDurationSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 60
                        to: 400
                        stepSize: 10
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(dockRevealDurationSlider.value) + i18n(" ms")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Hide Dock duration:")

                    QQC2.Slider {
                        id: dockHideDurationSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 60
                        to: 400
                        stepSize: 10
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(dockHideDurationSlider.value) + i18n(" ms")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Group popup duration:")

                    QQC2.Slider {
                        id: appGroupPopupDurationSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 60
                        to: 400
                        stepSize: 10
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(appGroupPopupDurationSlider.value)
                            + i18n(" ms")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Group popup bounce:")

                    QQC2.Slider {
                        id: appGroupPopupOvershootSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0.0
                        to: 3.0
                        stepSize: 0.05
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: appGroupPopupOvershootSlider.value.toFixed(2)
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Folder hover zoom:")

                    QQC2.Slider {
                        id: folderHoverScaleSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 1.0
                        to: 1.2
                        stepSize: 0.01
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round((folderHoverScaleSlider.value - 1) * 100)
                            + "%"
                    }
                }
            }

            Kirigami.FormLayout {
                // Mode décidé par la page (largeur seule), pas par Kirigami :
                // son calcul dépend de la largeur des contenus et fait sauter
                // le formulaire d'une colonne à deux colonnes.
                wideMode: configPage.formWide

                QQC2.CheckBox {
                    id: useThemeIndicatorCheckBox

                    Kirigami.FormData.label: i18n("Active app indicator:")
                    text: i18n("Use the highlight color of the Plasma theme")
                }

                KQuickControls.ColorButton {
                    id: indicatorColorButton

                    Kirigami.FormData.label: i18n("Indicator color:")
                    enabled: !useThemeIndicatorCheckBox.checked
                    showAlphaChannel: false
                    dialogTitle: i18n("Choose the Active App Indicator Color")
                }

                ColumnLayout {
                    Kirigami.FormData.label: i18n("Utilities:")

                    QQC2.CheckBox {
                        id: showFolderViewCheckBox
                        text: i18n("Show folder view")
                    }

                    QQC2.CheckBox {
                        id: autoOpenFolderWithOpenDocumentCheckBox
                        text: i18n("Open folder on hover when a document from it is open")
                        leftPadding: Kirigami.Units.largeSpacing + Kirigami.Units.smallSpacing
                        enabled: showFolderViewCheckBox.checked
                        visible: showFolderViewCheckBox.checked
                    }

                    QQC2.CheckBox {
                        id: allowAppGroupsCheckBox
                        text: i18n("Allow creating folders by dropping an icon onto another")

                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.text: i18n("When turned off, dragging an icon onto another only moves it: no folder is created and nothing is added to a folder. Existing folders stay as they are.")
                    }

                    QQC2.CheckBox {
                        id: autoOpenAppGroupWithRunningAppCheckBox
                        text: i18n("Open app group on hover when one of its apps is running")
                    }

                    QQC2.CheckBox {
                        id: showTrashCheckBox
                        text: i18n("Show Trash")
                    }

                    QQC2.CheckBox {
                        id: showRemovableVolumesCheckBox
                        text: i18n("Show removable drives")
                    }

                    QQC2.CheckBox {
                        id: openRemovableVolumesInNewTabCheckBox
                        text: i18n("Open removable drives in a new tab")
                        leftPadding: Kirigami.Units.largeSpacing + Kirigami.Units.smallSpacing
                        enabled: showRemovableVolumesCheckBox.checked
                        visible: showRemovableVolumesCheckBox.checked
                    }

                    QQC2.CheckBox {
                        id: showDesktopSwitcherCheckBox
                        text: i18n("Show desktop switcher")
                    }

                    QQC2.CheckBox {
                        id: showPowerButtonCheckBox
                        text: i18n("Show power button")
                    }
                }

                Item {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Spotlight and Siri AI")
                }

                ColumnLayout {
                    Kirigami.FormData.label: i18n("Dock icons:")

                    QQC2.CheckBox {
                        id: showSpotlightButtonCheckBox
                        text: i18n("Show Spotlight button")
                    }

                    QQC2.CheckBox {
                        id: showSiriButtonCheckBox
                        text: i18n("Show Siri AI app")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Spotlight app icon:")
                    Layout.fillWidth: true

                    Kirigami.Icon {
                        Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                        Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                        source: spotlightIconImageField.text.length > 0
                            ? spotlightIconImageField.text : "macosdock-spotlight"
                    }

                    QQC2.TextField {
                        id: spotlightIconImageField

                        Layout.fillWidth: true
                        placeholderText: i18n("Default icon")
                        selectByMouse: true
                    }

                    QQC2.Button {
                        text: i18n("Choose…")
                        icon.name: "document-open"
                        onClicked: spotlightIconDialog.open()
                    }

                    QQC2.Button {
                        icon.name: "edit-clear"
                        enabled: spotlightIconImageField.text.length > 0
                        onClicked: spotlightIconImageField.text = ""

                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.text: i18n("Use the default icon")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Siri AI app icon:")
                    Layout.fillWidth: true

                    Kirigami.Icon {
                        Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                        Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                        source: siriIconImageField.text.length > 0
                            ? siriIconImageField.text : "macosdock-siri"
                    }

                    QQC2.TextField {
                        id: siriIconImageField

                        Layout.fillWidth: true
                        placeholderText: i18n("Default icon")
                        selectByMouse: true
                    }

                    QQC2.Button {
                        text: i18n("Choose…")
                        icon.name: "document-open"
                        onClicked: siriIconDialog.open()
                    }

                    QQC2.Button {
                        icon.name: "edit-clear"
                        enabled: siriIconImageField.text.length > 0
                        onClicked: siriIconImageField.text = ""

                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.text: i18n("Use the default icon")
                    }
                }

                FileDialog {
                    id: spotlightIconDialog

                    title: i18n("Choose the icon image for Spotlight")
                    nameFilters: [i18n("Images (*.png *.jpg *.jpeg *.webp *.bmp *.svg *.ico)")]
                    onAccepted: spotlightIconImageField.text = String(selectedFile)
                }

                FileDialog {
                    id: siriIconDialog

                    title: i18n("Choose the icon image for Siri AI")
                    nameFilters: [i18n("Images (*.png *.jpg *.jpeg *.webp *.bmp *.svg *.ico)")]
                    onAccepted: siriIconImageField.text = String(selectedFile)
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Both are ordinary pinned icons: drag them anywhere in the Dock. Unticking a box removes the icon, ticking it again pins it back at the start.")
                    opacity: 0.78
                }

                QQC2.CheckBox {
                    id: replaceLauncherCheckBox

                    Kirigami.FormData.label: i18n("System launcher:")
                    text: i18n("Replace it with Spotlight (Windows key, Alt+Space, typing on the desktop)")
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("The Windows key and KRunner settings are changed by install.sh (script spotlight-integration.sh); this option only lets Spotlight answer KRunner's calls. Apps, files and clipboard modes are chosen with the button on the left of the search bar.")
                    opacity: 0.78
                }

                Item {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("View layouts")
                }

                QQC2.ComboBox {
                    id: appGroupViewModeCombo

                    Kirigami.FormData.label: i18n("App group layout:")
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 20
                    model: [i18n("List View"), i18n("Grid View")]
                }

                QQC2.ComboBox {
                    id: powerButtonPositionCombo

                    Kirigami.FormData.label: i18n("Power button position:")
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 20
                    enabled: showPowerButtonCheckBox.checked
                    model: [i18n("Left"), i18n("Right")]
                }

                QQC2.ComboBox {
                    id: desktopSwitcherPositionCombo

                    Kirigami.FormData.label: i18n("Desktop switcher position:")
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 20
                    enabled: showDesktopSwitcherCheckBox.checked
                    model: [i18n("Left"), i18n("Right")]
                }

                QQC2.ComboBox {
                    id: desktopSwitcherLabelModeCombo

                    Kirigami.FormData.label: i18n("Desktop labels:")
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 20
                    enabled: showDesktopSwitcherCheckBox.checked
                    model: [i18n("Numbers"), i18n("Desktop names")]
                }

                QQC2.Label {
                    Kirigami.FormData.label: i18n("Desktop names:")
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    visible: showDesktopSwitcherCheckBox.checked
                        && desktopSwitcherLabelModeCombo.currentIndex === 1
                    wrapMode: Text.WordWrap
                    text: i18n("The names configured in Plasma, including custom names, are shown.")
                    opacity: 0.78
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Default folder:")
                    Layout.fillWidth: true
                    enabled: showFolderViewCheckBox.checked

                    QQC2.TextField {
                        id: folderUrlField

                        Layout.fillWidth: true
                        placeholderText: StandardPaths.writableLocation(
                            StandardPaths.DownloadLocation).toString()
                        selectByMouse: true
                    }

                    QQC2.Button {
                        icon.name: "document-open-folder"
                        text: i18n("Choose…")
                        onClicked: folderDialog.open()

                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.text: i18n("Choose folder")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Downloads folder icon:")
                    Layout.fillWidth: true
                    enabled: showFolderViewCheckBox.checked

                    Kirigami.Icon {
                        Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                        Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                        source: folderIconImageField.text.length > 0
                            ? folderIconImageField.text : "folder-download"
                    }

                    QQC2.TextField {
                        id: folderIconImageField

                        Layout.fillWidth: true
                        placeholderText: i18n("Default icon")
                        selectByMouse: true
                    }

                    QQC2.Button {
                        text: i18n("Choose…")
                        icon.name: "document-open"
                        onClicked: folderIconDialog.open()
                    }

                    QQC2.Button {
                        icon.name: "edit-clear"
                        enabled: folderIconImageField.text.length > 0
                        onClicked: folderIconImageField.text = ""

                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.text: i18n("Use the default icon")
                    }
                }

                FileDialog {
                    id: folderIconDialog

                    title: i18n("Choose the icon image for the folder")
                    nameFilters: [i18n("Images (*.png *.jpg *.jpeg *.webp *.bmp *.svg *.ico)")]
                    onAccepted: folderIconImageField.text = String(selectedFile)
                }

                QQC2.Label {
                    Kirigami.FormData.label: i18n("Folder view:")
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    visible: showFolderViewCheckBox.checked
                    wrapMode: Text.WordWrap
                    text: i18n("If no folder is selected, the Downloads folder is used. Drag folders from the file manager onto the Dock to add more stacks.")
                    opacity: 0.78
                }

                FolderDialog {
                    id: folderDialog

                    title: i18n("Choose Folder for the Dock")
                    currentFolder: folderUrlField.text.length > 0
                        ? folderUrlField.text
                        : StandardPaths.writableLocation(StandardPaths.DownloadLocation)
                    onAccepted: folderUrlField.text = selectedFolder.toString()
                }

                QQC2.CheckBox {
                    id: perDesktopDockCheckBox

                    Kirigami.FormData.label: i18n("Virtual desktops:")
                    text: i18n("Each desktop has its own Dock (only show windows of the current desktop)")
                    checked: configPage.cfg_perDesktopDock
                    onToggled: configPage.cfg_perDesktopDock = checked
                }
            }

            Kirigami.FormLayout {
                // Mode décidé par la page (largeur seule), pas par Kirigami :
                // son calcul dépend de la largeur des contenus et fait sauter
                // le formulaire d'une colonne à deux colonnes.
                wideMode: configPage.formWide

                QQC2.CheckBox {
                    id: hideOnMaximizedCheckBox

                    Kirigami.FormData.label: i18n("Window behavior:")
                    text: i18n("Automatically hide when a window is maximized")
                }

                QQC2.CheckBox {
                    id: windowsAvoidDockCheckBox

                    text: i18n("Windows cannot go under the Dock")

                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.text: i18n("Like on macOS, a window that is neither maximized nor fullscreen is kept above the Dock. Maximized and fullscreen windows are never moved or resized. Needs the KWin script installed by install.sh.")
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Show delay:")
                    Layout.fillWidth: true
                    enabled: hideOnMaximizedCheckBox.checked

                    QQC2.Slider {
                        id: maximizedRevealDelaySlider

                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 2000
                        stepSize: 50
                        live: true

                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.text: i18n("Time the pointer must stay at the screen edge before the hidden Dock appears")
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(maximizedRevealDelaySlider.value) + i18n(" ms")
                    }
                }

                QQC2.CheckBox {
                    id: showProgressIndicatorsCheckBox

                    Kirigami.FormData.label: i18n("Integrations:")
                    text: i18n("Show download and job progress indicators")
                }

                QQC2.CheckBox {
                    id: showKdeConnectRecentSharesCheckBox

                    text: i18n("Show KDE Connect recent shares")
                }

                Item {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Applications")
                }

                QQC2.Label {
                    Kirigami.FormData.label: i18n("Dock content:")
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Running applications appear automatically. Right-click an icon to keep it in the Dock, unpin it, or move it. The widget does not include fixed launchers.")
                    opacity: 0.78
                }

                QQC2.Label {
                    Kirigami.FormData.label: i18n("Standalone placement:")
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Place this widget directly on the Plasma desktop, not inside a panel. The invisible desktop widget only stores settings; the Dock itself uses a separate transparent window anchored to the selected screen edge and centered along it. BetterBlur can blur that window directly.")
                    opacity: 0.78
                }
                Item {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Style")
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Style:")
                    Layout.fillWidth: true

                    QQC2.Button {
                        icon.name: "edit-copy"
                        text: i18n("Copy style")
                        onClicked: configPage.copyStyle()

                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.text: i18n("Copy all settings of every tab and the icons kept in the Dock")
                    }

                    QQC2.Button {
                        icon.name: "edit-paste"
                        text: i18n("Paste style")
                        onClicked: configPage.pasteStyle()

                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.text: i18n("Apply a style copied earlier, including the Dock icons")
                    }

                    QQC2.Button {
                        icon.name: "edit-reset"
                        text: i18n("Reset settings")
                        onClicked: resetDialog.open()

                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.text: i18n("Restore the default settings of every tab (Dock icons are kept)")
                    }
                }

                Kirigami.InlineMessage {
                    id: styleMessage

                    Layout.fillWidth: true
                    visible: false
                    showCloseButton: true
                }
            }

            // Onglet Spotlight : verre (Liquid Glass) propre au Spotlight.
            Kirigami.FormLayout {
                // Mode décidé par la page (largeur seule), pas par Kirigami :
                // son calcul dépend de la largeur des contenus et fait sauter
                // le formulaire d'une colonne à deux colonnes.
                wideMode: configPage.formWide

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("The Spotlight draws its own glass, like the Dock does, but with its own settings: it does not use KWin or the external Liquid Glass application, and it never changes the Dock glass.")
                    opacity: 0.78
                }

                QQC2.CheckBox {
                    id: spotlightLiveBackdropCheck

                    Kirigami.FormData.label: i18n("Windows in the glass:")
                    text: i18n("Show the windows behind the Spotlight through the glass and the border")
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Opening animation speed:")

                    QQC2.Slider {
                        id: spotlightOpenSpeedSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0.25
                        to: 3
                        stepSize: 0.05
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: "×" + spotlightOpenSpeedSlider.value.toFixed(2)
                    }
                }

                Kirigami.Separator {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Glass")
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Darken background:")

                    QQC2.Slider {
                        id: spotlightGlassDarkenSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 1
                        stepSize: 0.01
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(spotlightGlassDarkenSlider.value * 100) + "%"
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Tint:")

                    QQC2.Slider {
                        id: spotlightGlassTintSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 1
                        stepSize: 0.01
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(spotlightGlassTintSlider.value * 100) + "%"
                    }
                }

                Kirigami.Separator {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Application menu: Liquid Glass")
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Liquid Glass of the application menu, taken from the Liquid Glass widgets project: the edges bend what is behind them like a glass dome. These settings only change the application menu.")
                    opacity: 0.78
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Blur radius:")

                    QQC2.Slider {
                        id: spotlightMenuBlurSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 64
                        stepSize: 1
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(spotlightMenuBlurSlider.value) + i18n(" px")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Edge thickness:")

                    QQC2.Slider {
                        id: spotlightMenuThicknessSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 1
                        to: 80
                        stepSize: 1
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(spotlightMenuThicknessSlider.value) + i18n(" px")
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Refraction strength:")

                    QQC2.Slider {
                        id: spotlightMenuRefractionSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 300
                        stepSize: 5
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(spotlightMenuRefractionSlider.value) + "%"
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Refraction index:")

                    QQC2.Slider {
                        id: spotlightMenuIorSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 1
                        to: 4
                        stepSize: 0.05
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: spotlightMenuIorSlider.value.toFixed(2)
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Color fringing:")

                    QQC2.Slider {
                        id: spotlightMenuChromaSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 1
                        stepSize: 0.05
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(spotlightMenuChromaSlider.value * 100) + "%"
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Edge highlight:")

                    QQC2.Slider {
                        id: spotlightMenuSpecSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 1
                        stepSize: 0.05
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(spotlightMenuSpecSlider.value * 100) + "%"
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Menu expansion speed:")

                    QQC2.Slider {
                        id: spotlightMenuSpeedSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0.25
                        to: 3
                        stepSize: 0.05
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: "×" + spotlightMenuSpeedSlider.value.toFixed(2)
                    }
                }

                QQC2.Button {
                    Kirigami.FormData.label: ""
                    icon.name: "edit-reset"
                    text: i18n("Reset menu glass settings")
                    onClicked: {
                        spotlightMenuBlurSlider.value = configPage.cfg_spotlightMenuBlurDefault;
                        spotlightMenuThicknessSlider.value = configPage.cfg_spotlightMenuThicknessDefault;
                        spotlightMenuRefractionSlider.value = configPage.cfg_spotlightMenuRefractionDefault;
                        spotlightMenuIorSlider.value = configPage.cfg_spotlightMenuIorDefault;
                        spotlightMenuChromaSlider.value = configPage.cfg_spotlightMenuChromaDefault;
                        spotlightMenuSpecSlider.value = configPage.cfg_spotlightMenuSpecDefault;
                        spotlightMenuSpeedSlider.value = configPage.cfg_spotlightMenuSpeedDefault;
                    }
                }

                Kirigami.Separator {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Menu corners")
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("The same corners for all the menus: the “…” menus and right-click menus of Spotlight and Siri AI, and the menus of the Dock. Reopen a menu to see the change.")
                    opacity: 0.78
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Menu corners:")

                    QQC2.Slider {
                        id: menuCornerRadiusSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 4
                        to: 40
                        stepSize: 1
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(menuCornerRadiusSlider.value) + i18n(" px")
                    }
                }

                QQC2.CheckBox {
                    id: menuItemRadiusSameCheck

                    Kirigami.FormData.label: i18n("Hovered entry:")
                    text: i18n("Same corners as its menu")
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Hover corners:")
                    enabled: !menuItemRadiusSameCheck.checked

                    QQC2.Slider {
                        id: menuItemCornerRadiusSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 20
                        stepSize: 1
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(menuItemCornerRadiusSlider.value) + i18n(" px")
                    }
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("The highlight drawn on the menu entry under the pointer. Its corners cannot be rounder than half the height of an entry.")
                    opacity: 0.78
                }

                QQC2.Button {
                    Kirigami.FormData.label: ""
                    icon.name: "edit-reset"
                    text: i18n("Reset menu corners")
                    onClicked: {
                        menuCornerRadiusSlider.value = configPage.cfg_menuCornerRadiusDefault;
                        menuItemRadiusSameCheck.checked = configPage.cfg_menuItemRadiusSameDefault;
                        menuItemCornerRadiusSlider.value = configPage.cfg_menuItemCornerRadiusDefault;
                    }
                }

                Kirigami.Separator {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Border")
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Border intensity:")

                    QQC2.Slider {
                        id: spotlightBorderStrengthSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0
                        to: 1
                        stepSize: 0.05
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(spotlightBorderStrengthSlider.value * 100) + "%"
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Border width:")

                    QQC2.Slider {
                        id: spotlightBorderWidthSlider
                        Layout.fillWidth: true
                        Layout.preferredWidth: configPage.sliderWidth
                        from: 0.5
                        to: 4
                        stepSize: 0.5
                        live: true
                    }

                    QQC2.Label {
                        // Largeur fixe : une valeur qui change de longueur (9 → 10 px)
                        // ne doit pas faire bouger toute la page.
                        Layout.minimumWidth: configPage.valueLabelWidth
                        Layout.preferredWidth: configPage.valueLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: spotlightBorderWidthSlider.value.toFixed(1) + i18n(" px")
                    }
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Each part of the border takes the color of what is behind it: if half of the background is blue and the other half red, the border is half blue and half red. A window placed behind the Spotlight changes the border too.")
                    opacity: 0.78
                }

            }

            // Onglet Siri IA : apparence, assistants (clés) et prompts.
            Kirigami.FormLayout {
                // Mode décidé par la page (largeur seule), pas par Kirigami :
                // son calcul dépend de la largeur des contenus et fait sauter
                // le formulaire d'une colonne à deux colonnes.
                wideMode: configPage.formWide

                Kirigami.Separator {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Appearance")
                }

                QQC2.ComboBox {
                    id: siriThemeCombo

                    Kirigami.FormData.label: i18n("Mode:")
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 20
                    model: [i18n("Dark"), i18n("Light")]
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Colors of the Siri AI application window. The Spotlight keeps its own glass look.")
                    opacity: 0.78
                }

                QQC2.CheckBox {
                    id: siriSidebarBlurCheck

                    Kirigami.FormData.label: i18n("Sidebar:")
                    text: i18n("Blur what is behind the sidebar")
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Like the sidebar of the Settings application: only the sidebar of the Siri AI window is translucent and blurs the windows and the wallpaper behind it. The right pane stays opaque. The strength of the blur is the one of the KWin blur effect.")
                    opacity: 0.78
                }

                Kirigami.Separator {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Credentials")
                }

                QQC2.ComboBox {
                    id: aiProviderCombo

                    Kirigami.FormData.label: i18n("Default assistant:")
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 20
                    model: [i18n("Gemini"), i18n("GLM (OpenCode)"), i18n("Custom AI"), i18n("Groq")]
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Keys are stored only in your Plasma configuration (~/.config), never in the Git repository, and “Copy style” does not include them. You can switch assistant at any time from the “…” menu of Spotlight or from Siri AI.")
                    opacity: 0.78
                }

                Item {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Gemini")
                }

                SecretField {
                    id: geminiKeyField

                    Kirigami.FormData.label: i18n("API key:")
                    Layout.fillWidth: true
                    placeholderText: i18n("Google AI Studio key")
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Model:")
                    Layout.fillWidth: true

                    QQC2.TextField {
                        id: geminiModelField

                        Layout.fillWidth: true
                        placeholderText: "gemini-3.8-flash"
                        selectByMouse: true
                    }

                    QQC2.ComboBox {
                        id: geminiSuggestions

                        model: ["gemini-3.8-flash", "gemini-3.6-flash", "gemini-3.5-flash-lite",
                            "gemini-3.1-flash-lite", "gemini-2.5-flash", "gemini-2.5-flash-lite"]
                        currentIndex: -1
                        displayText: i18n("Suggestions")
                        onActivated: geminiModelField.text = currentText
                    }
                }

                RowLayout {
                    Layout.fillWidth: true

                    QQC2.Button {
                        icon.name: "dialog-ok-apply"
                        text: i18n("Test key")
                        onClicked: configPage.testGemini()
                    }

                    QQC2.Label {
                        id: geminiTestResult

                        Layout.fillWidth: true
                        Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                        wrapMode: Text.WordWrap
                        opacity: 0.85
                    }
                }

                QQC2.CheckBox {
                    id: geminiWebSearchCheckBox

                    Kirigami.FormData.label: i18n("Web search:")
                    text: i18n("Let Gemini search the web (Google Search)")
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Without web search, Gemini only knows what it learned during training and may wrongly claim that a recent model or product does not exist. With it, Gemini looks things up before answering and lists the pages it used. The free tier limits the number of searches per day.")
                    opacity: 0.78
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Create a free key at aistudio.google.com/apikey. The free tier has daily limits, and Google may use free-tier requests to improve its products.")
                    opacity: 0.78
                }

                Item {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Groq")
                }

                SecretField {
                    id: groqKeyField

                    Kirigami.FormData.label: i18n("API key:")
                    Layout.fillWidth: true
                    placeholderText: i18n("Key from console.groq.com/keys")
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Model:")
                    Layout.fillWidth: true

                    QQC2.TextField {
                        id: groqModelField

                        Layout.fillWidth: true
                        placeholderText: "llama-3.3-70b-versatile"
                        selectByMouse: true
                    }

                    QQC2.ComboBox {
                        id: groqSuggestions

                        model: configPage.groqFetchedModels.length > 0
                            ? configPage.groqFetchedModels : configPage.groqSuggestedModels
                        currentIndex: -1
                        displayText: configPage.groqFetchedModels.length > 0
                            ? i18n("Your models") : i18n("Suggestions")
                        onActivated: groqModelField.text = currentText
                    }
                }

                RowLayout {
                    Layout.fillWidth: true

                    QQC2.Button {
                        icon.name: "dialog-ok-apply"
                        text: i18n("Test key")
                        onClicked: configPage.testGroq()
                    }

                    QQC2.Label {
                        id: groqTestResult

                        Layout.fillWidth: true
                        Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                        wrapMode: Text.WordWrap
                        opacity: 0.85
                    }
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Groq runs open models (Llama, GPT-OSS…) very fast. The free plan has per-minute and per-day limits for each model, with no card required. Every model your key can use also appears in the “…” menu of Spotlight and in Siri AI. Groq does not search the web here.")
                    opacity: 0.78
                }

                Item {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("GLM (OpenCode)")
                }

                QQC2.ComboBox {
                    id: glmBackendCombo

                    Kirigami.FormData.label: i18n("Access:")
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 20
                    model: [i18n("OpenCode command (free models)"), i18n("API key")]
                }

                QQC2.TextField {
                    id: glmModelField

                    Kirigami.FormData.label: i18n("Model:")
                    Layout.fillWidth: true
                    placeholderText: "glm-5.3-flash-free"
                    selectByMouse: true
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    visible: glmBackendCombo.currentIndex === 0
                    text: i18n("OpenCode only lets its free models be used from OpenCode itself, so this mode runs the “opencode” command (install it from opencode.ai). No key is needed here.")
                    opacity: 0.78
                }

                SecretField {
                    id: glmKeyField

                    Kirigami.FormData.label: i18n("OpenCode API key:")
                    Layout.fillWidth: true
                    enabled: glmBackendCombo.currentIndex === 1
                    placeholderText: i18n("Key from opencode.ai/console")
                }

                QQC2.TextField {
                    id: glmBaseUrlField

                    Kirigami.FormData.label: i18n("Address:")
                    Layout.fillWidth: true
                    enabled: glmBackendCombo.currentIndex === 1
                    placeholderText: "https://opencode.ai/inference/openai/v1"
                    selectByMouse: true
                }

                Item {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Custom AI")
                }

                QQC2.TextField {
                    id: customAiNameField

                    Kirigami.FormData.label: i18n("Name:")
                    Layout.fillWidth: true
                    placeholderText: i18n("Shown in the menus")
                    selectByMouse: true
                }

                QQC2.TextField {
                    id: customAiUrlField

                    Kirigami.FormData.label: i18n("Address:")
                    Layout.fillWidth: true
                    placeholderText: "https://api.example.com/v1"
                    selectByMouse: true
                }

                SecretField {
                    id: customAiKeyField

                    Kirigami.FormData.label: i18n("API key:")
                    Layout.fillWidth: true
                    placeholderText: i18n("Optional for a local server")
                }

                QQC2.TextField {
                    id: customAiModelField

                    Kirigami.FormData.label: i18n("Model:")
                    Layout.fillWidth: true
                    selectByMouse: true
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Any service compatible with the OpenAI chat API works (OpenRouter, Groq, Mistral, a local Ollama at http://localhost:11434/v1…).")
                    opacity: 0.78
                }

                Kirigami.Separator {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Prompts")
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    text: i18n("Save the prompts you type often. Each one appears as a round button above the message bar, in Siri AI and when you talk to it from the Spotlight or a screenshot. A click puts its text in the message bar, ready to be sent or completed. Nothing is shown if the list is empty.")
                    opacity: 0.78
                }

                Repeater {
                    model: promptModel

                    delegate: QQC2.Frame {
                        id: promptCard

                        required property int index
                        required property string pIcon
                        required property string pImage
                        required property string pTitle
                        required property string pText

                        Layout.fillWidth: true

                        contentItem: ColumnLayout {
                            spacing: Kirigami.Units.smallSpacing

                            RowLayout {
                                Layout.fillWidth: true

                                // Aperçu du logo : l'image s'il y en a une, sinon le symbole.
                                Rectangle {
                                    Layout.preferredWidth: 40
                                    Layout.preferredHeight: 40
                                    radius: 20
                                    color: Kirigami.Theme.alternateBackgroundColor
                                    border.width: 1
                                    border.color: Kirigami.Theme.disabledTextColor

                                    Image {
                                        anchors.centerIn: parent
                                        width: 24
                                        height: 24
                                        visible: promptCard.pImage.length > 0
                                            && status !== Image.Error
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        sourceSize.width: 96
                                        sourceSize.height: 96
                                        source: promptCard.pImage.length === 0 ? ""
                                            : (promptCard.pImage.indexOf("://") >= 0
                                                ? promptCard.pImage : "file://" + promptCard.pImage)
                                    }

                                    QQC2.Label {
                                        anchors.centerIn: parent
                                        visible: promptCard.pImage.length === 0
                                        text: promptCard.pIcon.length > 0 ? promptCard.pIcon : "•"
                                        font.pixelSize: 20
                                    }
                                }

                                QQC2.TextField {
                                    Layout.preferredWidth: Kirigami.Units.gridUnit * 4
                                    text: promptCard.pIcon
                                    maximumLength: 8
                                    placeholderText: i18n("Symbol")
                                    selectByMouse: true
                                    horizontalAlignment: Text.AlignHCenter
                                    onTextEdited: {
                                        promptModel.setProperty(promptCard.index, "pIcon", text);
                                        configPage.savePrompts();
                                    }
                                }

                                QQC2.ComboBox {
                                    model: ["✍️", "📝", "🌐", "💡", "🧠", "📚", "🔍", "🛠️", "🐛",
                                        "🧾", "📧", "🎯", "⭐", "❓", "🔁", "✂️", "📊", "🗣️"]
                                    currentIndex: -1
                                    displayText: i18n("Symbols")
                                    onActivated: {
                                        promptModel.setProperty(promptCard.index, "pIcon", currentText);
                                        configPage.savePrompts();
                                    }
                                }

                                QQC2.Button {
                                    icon.name: "document-open"
                                    text: i18n("Image…")
                                    onClicked: {
                                        promptImageDialog.targetIndex = promptCard.index;
                                        promptImageDialog.open();
                                    }

                                    QQC2.ToolTip.visible: hovered
                                    QQC2.ToolTip.text: i18n("Use an image instead of the symbol")
                                }

                                QQC2.Button {
                                    icon.name: "edit-clear"
                                    enabled: promptCard.pImage.length > 0
                                    onClicked: {
                                        promptModel.setProperty(promptCard.index, "pImage", "");
                                        configPage.savePrompts();
                                    }

                                    QQC2.ToolTip.visible: hovered
                                    QQC2.ToolTip.text: i18n("Remove the image")
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true

                                QQC2.TextField {
                                    Layout.fillWidth: true
                                    text: promptCard.pTitle
                                    placeholderText: i18n("Name (shown when hovering the button)")
                                    selectByMouse: true
                                    onTextEdited: {
                                        promptModel.setProperty(promptCard.index, "pTitle", text);
                                        configPage.savePrompts();
                                    }
                                }

                                QQC2.Button {
                                    icon.name: "go-up"
                                    enabled: promptCard.index > 0
                                    onClicked: {
                                        promptModel.move(promptCard.index, promptCard.index - 1, 1);
                                        configPage.savePrompts();
                                    }

                                    QQC2.ToolTip.visible: hovered
                                    QQC2.ToolTip.text: i18n("Move left")
                                }

                                QQC2.Button {
                                    icon.name: "go-down"
                                    enabled: promptCard.index < promptModel.count - 1
                                    onClicked: {
                                        promptModel.move(promptCard.index, promptCard.index + 1, 1);
                                        configPage.savePrompts();
                                    }

                                    QQC2.ToolTip.visible: hovered
                                    QQC2.ToolTip.text: i18n("Move right")
                                }

                                QQC2.Button {
                                    icon.name: "edit-delete"
                                    onClicked: {
                                        promptModel.remove(promptCard.index);
                                        configPage.savePrompts();
                                    }

                                    QQC2.ToolTip.visible: hovered
                                    QQC2.ToolTip.text: i18n("Delete this prompt")
                                }
                            }

                            QQC2.TextArea {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Kirigami.Units.gridUnit * 5
                                text: promptCard.pText
                                wrapMode: TextEdit.Wrap
                                placeholderText: i18n("The prompt text…")
                                selectByMouse: true
                                onTextChanged: {
                                    if (text !== promptCard.pText) {
                                        promptModel.setProperty(promptCard.index, "pText", text);
                                        configPage.savePrompts();
                                    }
                                }
                            }
                        }
                    }
                }

                QQC2.Button {
                    icon.name: "list-add"
                    text: i18n("Add a prompt")
                    onClicked: {
                        promptModel.append({ "pIcon": "✨", "pImage": "",
                            "pTitle": "", "pText": "" });
                        configPage.savePrompts();
                    }
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 25
                    wrapMode: Text.WordWrap
                    visible: promptModel.count === 0
                    text: i18n("No prompt yet.")
                    opacity: 0.78
                }
            }
        }
    }
}
