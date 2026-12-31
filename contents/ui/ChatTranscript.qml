import QtQuick
import "MathText.js" as MathText

// Fil d'une conversation avec l'assistant : questions à droite (bulle bleue),
// réponses à gauche (texte libre, sélectionnable, en Markdown), erreurs en
// rouge. Comme dans ChatGPT : un point qui pulse pendant que l'assistant
// réfléchit, puis la réponse s'écrit progressivement (mot par mot) avec un point
// pulsant au bout du texte.
ListView {
    id: view

    property var messages: []
    property bool busy: false
    property bool compact: false
    // Marge au-dessus du premier message : permet de faire défiler le texte SOUS une
    // barre superposée (fenêtre de conversation compacte) au lieu de le couper net.
    property real topInset: 8
    // Marge sous le dernier message : permet de faire défiler le texte SOUS la
    // zone de saisie (verre transparent) au lieu de le couper au-dessus.
    property real bottomInset: 8
    property color accent: "#0A84FF"
    // Fond clair (app Siri IA) : textes foncés au lieu de textes clairs.
    property bool light: false
    readonly property color ink: light ? "#1D1D1F" : Qt.rgba(1, 1, 1, 0.95)
    readonly property color inkSoft: light ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(1, 1, 1, 0.42)
    readonly property color inkEmpty: light ? Qt.rgba(0, 0, 0, 0.4) : Qt.rgba(1, 1, 1, 0.5)
    readonly property color inkStrong: light ? "#000000" : "white"
    readonly property color linkColor: light ? "#0A64D8" : "#6CB6FF"
    readonly property color selectionFill: light ? Qt.rgba(0.04, 0.52, 1, 0.3) : Qt.rgba(1, 1, 1, 0.3)
    readonly property color dotColor: light ? Qt.rgba(0, 0, 0, 0.72) : Qt.rgba(1, 1, 1, 0.92)
    // Couleur de la bulle des questions (bleue par défaut ; grise dans le
    // Spotlight, comme la fenêtre de Siri).
    property color userColor: accent
    property string providerLabel: ""
    // Texte affiché quand la conversation est vide.
    property string emptyText: ""

    // Actions sur les messages (application Siri IA) : copier, modifier et
    // régénérer sous les questions ; continuer dans une branche sous les réponses.
    property bool messageActions: false
    // Faux pendant qu'une réponse est attendue : modifier et régénérer sont masqués.
    property bool canRewrite: true
    // Change avec la conversation (deux branches commencent par les mêmes messages).
    property string conversationKey: ""
    // Vrai le temps d'afficher une autre version d'un message : le fil ne doit
    // pas défiler, les flèches restent sous le pointeur.
    property bool holdPosition: false

    signal copyRequested(string text)
    signal editRequested(int index, string text)
    signal regenerateRequested(int index)
    signal branchRequested(int index)
    // Autre version d'une question (flèches ‹ 2/2 ›).
    signal versionRequested(int index, int version)
    // Clic sur une image envoyée : la fenêtre l'affiche en grand (ImageViewer).
    signal imageClicked(string path)

    readonly property real textSize: compact ? 14 : 15

    // Messages réellement affichés, dans un ListModel : la liste reçue
    // (messages) est une copie neuve à chaque enregistrement de la conversation.
    // L'utiliser telle quelle (tableau JavaScript) reconstruisait TOUTES les
    // bulles (texte Markdown, images) à chaque message et ramenait le fil au
    // premier. Ici on compare message par message : une nouvelle question ou
    // réponse n'ajoute qu'une ligne, les bulles déjà affichées ne bougent pas.
    ListModel {
        id: store
    }

    // Signature de chaque message affiché, et de la liste entière.
    property var shownParts: []
    property string shownSignature: ""
    property string shownFirstTime: ""

    function partSignature(message) {
        return String(message.time) + ":" + String(message.role) + ":"
            + String(message.text).length + ":" + (message.error === true ? 1 : 0) + ":"
            + (message.images ? message.images.length : 0) + ":"
            + (message.sources ? message.sources.length : 0) + ":"
            + (message.versions ? message.version + "/" + message.versions.length : "");
    }

    // Une ligne du modèle : le message sans ses autres versions (seul leur
    // nombre sert à l'affichage).
    function rowData(message) {
        if (!message.versions) {
            return JSON.stringify(message);
        }
        var shown = Object.assign({}, message);
        shown.versionCount = message.versions.length;
        delete shown.versions;
        return JSON.stringify(shown);
    }

    function syncMessages() {
        var list = messages || [];
        var parts = [];
        var chars = 0;
        for (var i = 0; i < list.length; ++i) {
            parts.push(partSignature(list[i]));
            chars += String(list[i].text).length;
        }
        var signature = conversationKey + "#" + parts.join("|");
        if (signature === shownSignature) {
            holdPosition = false;
            return;
        }
        // Sans clé (Spotlight), la conversation se reconnaît à son premier
        // message ; avec une clé, ce message peut changer de version.
        var first = conversationKey.length > 0 ? conversationKey
            : (list.length > 0 ? String(list[0].time) : "");
        var otherConversation = list.length === 0 || store.count === 0 || first !== shownFirstTime;
        var wasAtEnd = otherConversation || (!holdPosition
            && (stickToEnd || atYEnd || contentHeight <= height + 4));
        var savedY = contentY;
        shownSignature = signature;
        if (otherConversation) {
            // Autre conversation : on vide d'abord, puis on remplit.
            console.log("macOS Dock: transcript opens a conversation of " + list.length
                + " messages, " + chars + " characters");
            store.clear();
            shownFirstTime = first;
            stickToEnd = true;
        }
        if (store.count > list.length) {
            store.remove(list.length, store.count - list.length);
        }
        for (var j = 0; j < list.length; ++j) {
            if (j < store.count) {
                if (shownParts[j] !== parts[j]) {
                    store.set(j, { "json": rowData(list[j]) });
                }
            } else {
                store.append({ "json": rowData(list[j]) });
            }
        }
        shownParts = parts;
        if (wasAtEnd) {
            scrollTimer.restart();
        } else {
            Qt.callLater(function () {
                view.contentY = savedY;
                view.returnToBounds();
            });
        }
        if (holdPosition) {
            // La liste prend tout de suite en compte ses nouvelles lignes, tant
            // que le défilement automatique est suspendu (sinon elle le ferait
            // à l'image suivante, et sauterait en bas du fil).
            view.forceLayout();
            holdPosition = false;
        }
    }

    // Formules → symboles, sans jamais faire échouer l'affichage : une réponse
    // énorme est montrée telle quelle.
    function prettyText(raw) {
        var text = String(raw);
        if (text.length > 20000) {
            return text;
        }
        try {
            return MathText.prettify(text);
        } catch (error) {
            return text;
        }
    }

    // Différé : quand on change de conversation, la liste et sa clé sont alors
    // toutes les deux à jour.
    onMessagesChanged: Qt.callLater(view.syncMessages)
    onConversationKeyChanged: Qt.callLater(view.syncMessages)
    Component.onCompleted: syncMessages()

    model: store
    spacing: compact ? 10 : 14
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    leftMargin: compact ? 4 : 8
    rightMargin: compact ? 4 : 8
    topMargin: topInset
    bottomMargin: bottomInset

    // Réponses qui s'écrivent progressivement (mot par mot).
    property bool animateAnswers: true
    // Réponses déjà animées (clé : heure du message) : une réponse ne s'anime
    // qu'une fois, même si sa ligne est recréée.
    property var revealedKeys: ({})
    // Nombre de réponses en cours d'écriture ; pendant ce temps le fil suit le
    // bas du texte, sauf si l'utilisateur fait défiler lui-même.
    property int revealingRows: 0
    property bool stickToEnd: true

    onCountChanged: {
        if (!holdPosition) {
            scrollTimer.restart();
        }
    }
    onBusyChanged: scrollTimer.restart()
    // Pendant l'écriture d'une réponse, le fil suit le bas du texte. Le défilement
    // est demandé par un minuteur et non dans le gestionnaire de contentHeight :
    // positionViewAtEnd() fait varier contentHeight, ce qui relançait le
    // gestionnaire dans le gestionnaire (boucle de mise en page).
    onContentHeightChanged: {
        if (revealingRows > 0 && stickToEnd) {
            followTimer.restart();
        }
    }
    onMovementStarted: stickToEnd = false

    // Va tout en bas du fil. positionViewAtEnd() aligne le bas du dernier message
    // sur le bord de la vue et ignore la marge du bas : avec la zone de saisie
    // transparente, le message resterait caché dessous. On ajoute donc la marge.
    function scrollToEnd() {
        view.positionViewAtEnd();
        var last = view.originY + view.contentHeight + view.bottomMargin - view.height;
        var first = view.originY - view.topMargin;
        view.contentY = Math.max(first, last);
    }

    Timer {
        id: followTimer

        interval: 16
        repeat: false
        onTriggered: view.scrollToEnd()
    }

    Timer {
        id: scrollTimer

        interval: 30
        repeat: false
        onTriggered: view.scrollToEnd()
    }

    Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: (view.topInset - view.bottomInset) / 2
        visible: view.count === 0 && !view.busy
        width: parent.width - 48
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: view.emptyText
        font.pixelSize: view.textSize
        color: view.inkEmpty
    }

    delegate: Item {
        id: row

        required property string json
        required property int index
        // Le message, relu de son texte JSON (le modèle est un ListModel : une
        // nouvelle question n'ajoute qu'une ligne, les autres bulles ne sont pas
        // reconstruites).
        readonly property var msg: JSON.parse(json)

        readonly property bool isUser: msg.role === "user"
        readonly property bool isError: msg.error === true
        readonly property var sourceList: Array.isArray(msg.sources) ? msg.sources : []
        readonly property var queryList: Array.isArray(msg.queries) ? msg.queries : []
        readonly property var attachedList: Array.isArray(msg.attached) ? msg.attached : []
        // Images envoyées avec cette question : [{ path, name }].
        // (Lue élément par élément : accepte un vrai tableau comme une liste
        // venue du modèle, sans dépendre de Array.isArray.)
        readonly property var imageList: {
            var list = msg.images;
            var found = [];
            if (list && typeof list.length === "number") {
                for (var i = 0; i < list.length; ++i) {
                    if (list[i] && list[i].path) {
                        found.push(list[i]);
                    }
                }
            }
            return found;
        }
        readonly property bool hasText: String(msg.text).trim().length > 0
        // Versions d'une question modifiée ou régénérée.
        readonly property int versionCount: msg.versionCount || 0
        readonly property int versionIndex: msg.version || 0
        // Taille des images de la question : une seule est grande (en entier),
        // plusieurs sont des vignettes carrées.
        readonly property real imageWidth: imageList.length === 1 ? (view.compact ? 200 : 260) : 108
        readonly property real imageHeight: imageList.length === 1 ? (view.compact ? 150 : 190) : 108
        readonly property real imagesWidth: imageList.length === 0 ? 0
            : (imageList.length === 1 ? imageWidth
                : Math.min(row.width * 0.82, Math.min(imageList.length, 3) * (imageWidth + 6) - 6))

        width: view.width - view.leftMargin - view.rightMargin
        height: isUser ? userColumn.height : assistantColumn.height

        function showVersion(version) {
            view.holdPosition = true;
            view.stickToEnd = false;
            view.versionRequested(row.index, version);
        }

        // Écriture progressive d'une réponse qui vient d'arriver : nombre de
        // caractères déjà affichés (-1 : texte complet, pas d'animation).
        readonly property string rawText: isUser ? "" : String(msg.text)
        property int revealCount: -1
        readonly property bool revealing: revealCount >= 0
        property int revealStep: 1

        function startReveal() {
            var n = rawText.length;
            // Pas d'écriture progressive pour une très longue réponse : refaire la
            // mise en page du Markdown à chaque étape coûterait trop cher.
            if (n < 2 || n > 3500) {
                return;
            }
            // Environ 320 caractères par seconde, entre 0,45 s et 4,5 s au total ;
            // une étape toutes les 40 ms (la mise en page du texte est refaite à
            // chaque étape : plus espacée, elle ménage le processeur).
            var duration = Math.min(4500, Math.max(450, n * 3.1));
            revealStep = Math.max(1, Math.ceil(n * 40 / duration));
            revealCount = 0;
            view.stickToEnd = true;
            view.revealingRows += 1;
            fadeIn.start();
            revealTimer.start();
        }

        function advanceReveal() {
            var n = rawText.length;
            var next = revealCount + revealStep;
            // On ne coupe pas un mot en deux.
            while (next < n && next < revealCount + revealStep + 14
                    && !/\s/.test(rawText.charAt(next))) {
                ++next;
            }
            if (next >= n) {
                finishReveal();
            } else {
                revealCount = next;
            }
        }

        function finishReveal() {
            revealTimer.stop();
            if (revealCount >= 0) {
                revealCount = -1;
                view.revealingRows = Math.max(0, view.revealingRows - 1);
            }
        }

        Component.onCompleted: {
            if (isUser || isError || !view.animateAnswers) {
                return;
            }
            var key = String(msg.time);
            if (view.revealedKeys[key] === true) {
                return;
            }
            view.revealedKeys[key] = true;
            // Seule une réponse qui vient d'arriver s'écrit : pas celles d'une
            // conversation que l'on rouvre.
            var age = Date.now() - Number(msg.time);
            if (age >= 0 && age < 2500) {
                startReveal();
            }
        }

        Component.onDestruction: {
            if (revealCount >= 0) {
                view.revealingRows = Math.max(0, view.revealingRows - 1);
            }
        }

        Timer {
            id: revealTimer

            interval: 40
            repeat: true
            onTriggered: row.advanceReveal()
        }

        NumberAnimation {
            id: fadeIn

            target: assistantColumn
            property: "opacity"
            from: 0
            to: 1
            duration: 220
            easing.type: Easing.OutCubic
        }

        // Largeur naturelle (sur une ligne) du texte de la question.
        Text {
            id: userMeasure

            visible: false
            text: row.isUser ? row.msg.text : ""
            font.pixelSize: view.textSize
        }

        Column {
            id: userColumn

            visible: row.isUser
            anchors.right: parent.right
            width: Math.min(row.width * 0.82,
                Math.max(userMeasure.implicitWidth + 28, row.imagesWidth))
            spacing: 4

            // Images envoyées avec la question, au-dessus du texte, à droite.
            // Placées à la main (sans Flow) : la hauteur est connue dès la création.
            Item {
                id: imagesBox

                readonly property int perRow: row.imageList.length === 1 ? 1
                    : Math.max(1, Math.floor((width + 6) / (row.imageWidth + 6)))
                readonly property int rowCount: Math.ceil(row.imageList.length / Math.max(1, perRow))

                visible: row.imageList.length > 0
                width: parent.width
                height: row.imageList.length === 0 ? 0
                    : rowCount * (row.imageHeight + 6) - 6

                Repeater {
                    model: row.imageList

                    delegate: RoundedImage {
                        id: sentImage

                        required property var modelData
                        required property int index

                        width: row.imageWidth
                        height: row.imageHeight
                        x: imagesBox.width - ((index % imagesBox.perRow) + 1) * (width + 6) + 6
                        y: Math.floor(index / imagesBox.perRow) * (height + 6)
                        radius: 16
                        decodeSize: 640
                        fillMode: row.imageList.length === 1 ? Image.PreserveAspectFit
                            : Image.PreserveAspectCrop
                        source: "file://" + String(sentImage.modelData.path).split("/")
                            .map(encodeURIComponent).join("/")

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: view.imageClicked(String(sentImage.modelData.path))
                        }
                    }
                }
            }

            Rectangle {
                id: userBubble

                visible: row.hasText
                anchors.right: parent.right
                width: Math.min(parent.width, userMeasure.implicitWidth + 28)
                height: row.hasText ? userText.contentHeight + 20 : 0
                radius: 18
                color: view.userColor

                TextEdit {
                    id: userText

                    x: 14
                    y: 10
                    width: userBubble.width - 28
                    readOnly: true
                    selectByMouse: true
                    wrapMode: TextEdit.Wrap
                    text: row.isUser ? row.msg.text : ""
                    font.pixelSize: view.textSize
                    color: "white"
                    selectionColor: Qt.rgba(1, 1, 1, 0.35)
                    selectedTextColor: "white"
                }
            }

            // Dossiers et fichiers joints à cette question.
            Text {
                visible: row.attachedList.length > 0
                anchors.right: parent.right
                width: Math.min(implicitWidth, row.width * 0.82)
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideLeft
                text: i18n("Attached: %1", row.attachedList.join(", "))
                font.pixelSize: 12
                color: view.inkSoft
            }

            // Versions, copier, modifier, régénérer. Rien n'est créé là où les
            // actions sont coupées (Spotlight).
            Loader {
                active: view.messageActions && row.isUser
                visible: active
                anchors.right: parent.right

                sourceComponent: Row {
                    spacing: 2

                    // Nom de l'icône survolée.
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        rightPadding: 4
                        text: copyButton.hovered ? i18n("Copy")
                            : (editButton.hovered ? i18n("Edit")
                                : (regenerateButton.hovered ? i18n("Regenerate") : ""))
                        font.pixelSize: 12
                        color: view.inkSoft
                    }

                    // ‹ 2/2 ›
                    Row {
                        visible: row.versionCount > 1
                        rightPadding: 6

                        ActionIcon {
                            kind: "chevronLeft"
                            idleColor: view.inkSoft
                            hotColor: view.inkStrong
                            available: view.canRewrite && row.versionIndex > 0
                            onClicked: row.showVersion(row.versionIndex - 1)
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: (row.versionIndex + 1) + "/" + row.versionCount
                            font.pixelSize: 12
                            color: view.inkSoft
                        }

                        ActionIcon {
                            kind: "chevronRight"
                            idleColor: view.inkSoft
                            hotColor: view.inkStrong
                            available: view.canRewrite
                                && row.versionIndex < row.versionCount - 1
                            onClicked: row.showVersion(row.versionIndex + 1)
                        }
                    }

                    ActionIcon {
                        id: copyButton

                        visible: row.hasText
                        kind: "copy"
                        idleColor: view.inkSoft
                        hotColor: view.inkStrong
                        onClicked: view.copyRequested(row.msg.text)
                    }

                    ActionIcon {
                        id: editButton

                        visible: view.canRewrite
                        kind: "pencil"
                        idleColor: view.inkSoft
                        hotColor: view.inkStrong
                        onClicked: view.editRequested(row.index, row.msg.text)
                    }

                    ActionIcon {
                        id: regenerateButton

                        visible: view.canRewrite
                        kind: "refresh"
                        idleColor: view.inkSoft
                        hotColor: view.inkStrong
                        onClicked: view.regenerateRequested(row.index)
                    }
                }
            }
        }

        Column {
            id: assistantColumn

            visible: !row.isUser
            width: row.width
            spacing: 4

            TextEdit {
                id: answerText

                width: parent.width
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.Wrap
                textFormat: row.isError || row.rawText.length > 12000 ? TextEdit.PlainText : TextEdit.MarkdownText
                // Formules LaTeX → vrais symboles (½, x², √, ×, π…). Pendant
                // l'écriture progressive, seul le début de la réponse est affiché.
                text: row.isUser ? "" : (row.isError ? row.msg.text
                    : view.prettyText(row.revealing
                        ? row.rawText.substring(0, row.revealCount) : row.rawText))
                font.pixelSize: view.textSize
                color: row.isError ? "#FF6B6B" : view.ink
                selectionColor: view.selectionFill
                selectedTextColor: view.inkStrong

                // Place de la fin du texte déjà écrit.
                readonly property rect endRect: row.revealing ? positionToRectangle(length) : Qt.rect(0, 0, 0, 0)

                // Point pulsant au bout du texte pendant qu'il s'écrit.
                Rectangle {
                    id: writingDot

                    visible: row.revealing
                    x: answerText.endRect.x + 5
                    y: answerText.endRect.y + answerText.endRect.height / 2 - height / 2
                    width: 10
                    height: 10
                    radius: 5
                    color: view.dotColor
                    scale: 0.7

                    SequentialAnimation on scale {
                        running: row.revealing
                        loops: Animation.Infinite

                        NumberAnimation { to: 1.1; duration: 420; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0.7; duration: 420; easing.type: Easing.InOutSine }
                    }
                }
            }

            // Pages citées par la recherche web de Gemini : un clic ouvre la page.
            Flow {
                visible: !row.isError && row.sourceList.length > 0
                opacity: row.revealing ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 220 } }
                width: parent.width
                spacing: 8

                Text {
                    text: i18n("Sources:")
                    font.pixelSize: 12
                    color: view.inkSoft
                }

                Repeater {
                    model: row.sourceList

                    delegate: Text {
                        id: sourceLink

                        required property var modelData

                        text: sourceLink.modelData.title
                        font.pixelSize: 12
                        elide: Text.ElideRight
                        width: Math.min(implicitWidth, row.width - 60)
                        color: sourceArea.containsMouse ? view.inkStrong : view.linkColor

                        MouseArea {
                            id: sourceArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Qt.openUrlExternally(sourceLink.modelData.uri)
                        }
                    }
                }
            }

            // Recherches réellement faites par Gemini sur le web.
            Text {
                visible: !row.isError && row.queryList.length > 0
                opacity: row.revealing ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 220 } }
                width: parent.width
                wrapMode: Text.WordWrap
                text: i18n("Web search: %1", row.queryList.join(" · "))
                font.pixelSize: 12
                color: view.inkSoft
            }

            // Recherche forcée, mais Gemini a répondu sans chercher.
            Text {
                visible: !row.isError && row.msg.noSearch === true
                opacity: row.revealing ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 220 } }
                width: parent.width
                wrapMode: Text.WordWrap
                text: i18n("Gemini did not run a web search for this answer: it may come from memory and be out of date.")
                font.pixelSize: 12
                color: "#FFB454"
            }

            Row {
                spacing: 10
                visible: !row.isError
                opacity: row.revealing ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 220 } }

                Text {
                    text: row.msg.label ? String(row.msg.label)
                        : (row.msg.provider !== undefined ? view.providerNameFor(row.msg.provider) : "")
                    font.pixelSize: 12
                    color: view.inkSoft
                }

                Text {
                    text: i18n("Copy")
                    font.pixelSize: 12
                    color: copyArea.containsMouse ? view.inkStrong : view.inkSoft

                    MouseArea {
                        id: copyArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: view.copyRequested(row.msg.text)
                    }
                }

                Text {
                    visible: view.messageActions
                    text: i18n("Continue in a new branch")
                    font.pixelSize: 12
                    color: branchArea.containsMouse ? view.inkStrong : view.inkSoft

                    MouseArea {
                        id: branchArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: view.branchRequested(row.index)
                    }
                }
            }
        }
    }

    // Petit bouton à pictogramme sous une question.
    component ActionIcon: Item {
        id: button

        property string kind
        property color idleColor
        property color hotColor
        property bool available: true
        readonly property bool hovered: area.containsMouse

        signal clicked()

        width: 24
        height: 22
        opacity: available ? 1 : 0.35

        SpotlightGlyph {
            anchors.centerIn: parent
            kind: button.kind
            size: 16
            supersample: 2
            color: button.hovered && button.available ? button.hotColor : button.idleColor
        }

        MouseArea {
            id: area

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: button.available ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                if (button.available) {
                    button.clicked();
                }
            }
        }
    }

    // Nom du fournisseur d'un message (rempli par le parent si besoin).
    property var providerNames: ["Gemini", "GLM", i18n("Custom AI"), "Groq"]
    function providerNameFor(index) {
        return index >= 0 && index < providerNames.length ? providerNames[index] : "";
    }

    footer: Item {
        width: view.width
        height: view.busy ? 36 : 0
        visible: view.busy

        // Comme dans ChatGPT : un seul point qui pulse pendant que l'assistant
        // réfléchit.
        Rectangle {
            id: thinkingDot

            x: view.leftMargin + 3
            anchors.verticalCenter: parent.verticalCenter
            width: 12
            height: 12
            radius: 6
            color: view.dotColor
            scale: 0.6
            opacity: 0.5

            SequentialAnimation {
                running: view.busy
                loops: Animation.Infinite

                ParallelAnimation {
                    NumberAnimation {
                        target: thinkingDot; property: "scale"; to: 1.0
                        duration: 640; easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        target: thinkingDot; property: "opacity"; to: 1.0
                        duration: 640; easing.type: Easing.InOutSine
                    }
                }

                ParallelAnimation {
                    NumberAnimation {
                        target: thinkingDot; property: "scale"; to: 0.6
                        duration: 640; easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        target: thinkingDot; property: "opacity"; to: 0.5
                        duration: 640; easing.type: Easing.InOutSine
                    }
                }
            }
        }
    }
}
