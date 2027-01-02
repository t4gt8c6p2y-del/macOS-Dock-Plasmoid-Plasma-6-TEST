import QtQuick

// Assistant IA du Spotlight et de l'application « Siri IA » : historique des
// conversations (enregistré hors du dépôt, dans ~/.local/share/macosdock/) et
// envoi des questions au fournisseur choisi :
//   0 = Gemini (API Google AI Studio, clé gratuite),
//   1 = GLM (modèle gratuit d'OpenCode par le CLI « opencode », ou API),
//   2 = un fournisseur personnalisé compatible OpenAI (OpenRouter, Groq,
//       Mistral, Ollama local...).
// Les clés viennent des réglages du Dock (onglet « Identifiants ») ; elles ne
// sont jamais écrites dans l'historique ni dans le dépôt.
Item {
    id: chat

    visible: false
    width: 0
    height: 0

    // Services natifs (SpotlightBackend).
    property var backend: null

    // --- Réglages (liés aux réglages du Dock) -------------------------------
    property int defaultProvider: 0
    property string geminiKey: ""
    property string geminiModel: "gemini-3.8-flash"
    // Recherche web de Gemini (« Grounding with Google Search ») : sans elle, le
    // modèle répond de mémoire et peut affirmer à tort qu'un modèle ou un
    // produit récent « n'existe pas ».
    property bool geminiWebSearch: true
    // 0 = CLI OpenCode (modèles gratuits), 1 = API HTTP avec clé.
    property int glmBackend: 0
    property string glmModel: "glm-5.3-flash-free"
    property string glmKey: ""
    property string glmBaseUrl: "https://opencode.ai/inference/openai/v1"
    // Groq (API compatible OpenAI, modèles ouverts très rapides).
    property string groqKey: ""
    property string groqModel: "llama-3.3-70b-versatile"
    property string customName: ""
    property string customUrl: ""
    property string customKey: ""
    property string customModel: ""
    property string systemPrompt:
        "You are the assistant built into a desktop search bar, similar to Siri in macOS. "
        + "Answer concisely and accurately, in the same language as the user's last message. "
        + "Use Markdown only when it helps (lists, code)."

    // Fournisseur utilisé pour la prochaine question (choisi dans l'interface).
    property int activeProvider: defaultProvider
    onDefaultProviderChanged: activeProvider = defaultProvider
    signal providerChosen(int index)
    // Modèle Gemini choisi dans l'interface : main.qml l'écrit dans les réglages
    // (la propriété geminiModel y reste liée, d'où un signal plutôt qu'une
    // affectation directe).
    signal geminiModelChosen(string model)
    // Idem pour le modèle Groq.
    signal groqModelChosen(string model)
    signal answered(string conversationId)

    // Les IA utilisables dépendent des clés et du CLI : dès que l'un d'eux
    // change, on vérifie que l'IA active existe encore. Pas pendant le
    // chargement initial des réglages (ils arrivent un par un : l'IA choisie
    // par défaut paraîtrait à tort inutilisable et serait remplacée).
    property bool settled: false

    function providerSettingsChanged() {
        if (settled) {
            selectAvailableProvider();
        }
    }

    onGeminiKeyChanged: {
        geminiModels = [];
        geminiModelsKey = "";
        providerSettingsChanged();
    }
    onGroqKeyChanged: {
        groqModels = [];
        groqModelsKey = "";
        providerSettingsChanged();
        // La liste des modèles est lue tout de suite : le menu de choix de l'IA
        // est fabriqué à l'ouverture et ne peut pas attendre la réponse.
        Qt.callLater(function () {
            chat.refreshGroqModels(true);
        });
    }
    onGlmBackendChanged: providerSettingsChanged()
    onGlmKeyChanged: providerSettingsChanged()
    onCustomUrlChanged: providerSettingsChanged()
    onCustomModelChanged: providerSettingsChanged()

    Component.onCompleted: Qt.callLater(function () {
        chat.settled = true;
        chat.selectAvailableProvider();
        chat.refreshGroqModels(false);
    })

    // --- Modèles Gemini disponibles pour la clé ------------------------------------
    property var geminiModels: []
    property bool geminiModelsLoading: false
    // Clé pour laquelle la liste a été chargée, et heure du chargement.
    property string geminiModelsKey: ""
    property double geminiModelsTime: 0

    // --- Modèles Groq disponibles pour la clé ----------------------------------------
    property var groqModels: []
    property bool groqModelsLoading: false
    property string groqModelsKey: ""
    property double groqModelsTime: 0
    readonly property string groqBaseUrl: "https://api.groq.com/openai/v1"

    // --- État ------------------------------------------------------------------
    property var conversations: []
    property string currentId: ""
    // Bouton « recherche web » de Siri IA : tant qu'il est enfoncé, Gemini doit
    // chercher sur le web avant chaque réponse (sinon il décide lui-même, et
    // répond souvent de mémoire, donc avec des informations arrêtées à la date
    // de son entraînement).
    property bool forceSearch: false
    // Dossiers et fichiers joints à la conversation : [{ path, name, isDir }].
    // Leur contenu est relu à chaque question, jamais enregistré.
    property var attachments: []
    property bool busy: false
    property string busyConversationId: ""
    property int busyProvider: 0

    readonly property var current: conversationById(currentId)
    readonly property var currentMessages: {
        var conversation = conversationById(currentId);
        return conversation ? conversation.messages.slice() : [];
    }
    readonly property bool currentBusy: busy && busyConversationId === currentId
        && currentId.length > 0

    property int requestToken: 0
    property int processId: -1
    property var activeRequest: null

    readonly property int providerCount: 4

    function providerName(index) {
        if (index === 0) {
            return "Gemini";
        }
        if (index === 1) {
            return "GLM";
        }
        if (index === 3) {
            return "Groq";
        }
        return String(customName).trim().length > 0 ? String(customName).trim() : i18n("Custom AI");
    }

    function setActiveProvider(index) {
        activeProvider = index;
        providerChosen(index);
    }

    // Texte d'erreur si le fournisseur n'est pas utilisable, sinon "".
    function providerProblem(index) {
        if (index === 0) {
            if (String(geminiKey).trim().length === 0) {
                return i18n("No Gemini API key. Add it in the Dock settings, tab “Siri AI”.");
            }
            return "";
        }
        if (index === 1) {
            if (glmBackend === 0) {
                if (!backend || backend.findExecutable("opencode").length === 0) {
                    return i18n("The OpenCode command-line tool was not found. Install it from opencode.ai, or switch GLM to “API key” mode in the Dock settings, tab “Siri AI”.");
                }
                return "";
            }
            if (String(glmKey).trim().length === 0) {
                return i18n("No OpenCode API key. Add it in the Dock settings, tab “Siri AI”.");
            }
            return "";
        }
        if (index === 3) {
            if (String(groqKey).trim().length === 0) {
                return i18n("No Groq API key. Add it in the Dock settings, tab “Siri AI”.");
            }
            return "";
        }
        if (String(customUrl).trim().length === 0 || String(customModel).trim().length === 0) {
            return i18n("The custom AI is not configured. Fill in its address and model in the Dock settings, tab “Siri AI”.");
        }
        return "";
    }

    function providerReady(index) {
        return providerProblem(index).length === 0;
    }

    // Les IA utilisables : clé présente (Gemini, GLM par API), CLI trouvé (GLM
    // gratuit) ou fournisseur personnalisé renseigné.
    function availableProviders() {
        var list = [];
        for (var i = 0; i < providerCount; ++i) {
            if (providerReady(i)) {
                list.push(i);
            }
        }
        return list;
    }

    // Si l'IA active n'est pas utilisable mais qu'une autre l'est, on passe sur
    // celle-ci (sans toucher aux réglages : c'est un simple choix du moment).
    function selectAvailableProvider() {
        if (providerReady(activeProvider)) {
            return;
        }
        var list = availableProviders();
        if (list.length > 0) {
            activeProvider = list[0];
        }
    }

    // --- Modèles Gemini ----------------------------------------------------------------
    function currentGeminiModel() {
        var model = String(geminiModel).trim();
        return model.length > 0 ? model : "gemini-3.8-flash";
    }

    // « gemini-3.8-flash-lite » -> « Gemini 3.8 Flash Lite »
    function geminiLabel(id) {
        var parts = String(id).replace(/^models\//, "").split("-");
        return parts.map(function (part) {
            return /^\d/.test(part) ? part : part.charAt(0).toUpperCase() + part.substring(1);
        }).join(" ");
    }

    // Nom affiché pour un fournisseur : pour Gemini, avec le modèle utilisé.
    function providerLabel(index) {
        if (index === 3) {
            return groqLabel(currentGroqModel());
        }
        return index === 0 ? geminiLabel(currentGeminiModel()) : providerName(index);
    }

    // Entrées du menu de choix de l'IA (Spotlight, Siri IA) : un service par
    // ligne. Gemini et Groq ouvrent un sous-menu avec leurs modèles ; GLM et
    // l'IA personnalisée sont des entrées simples. Seules les IA utilisables
    // y figurent (clé renseignée, fournisseur configuré).
    function serviceMenuEntries() {
        var entries = [];
        var children = [];
        var i = 0;
        if (providerReady(0)) {
            var models = geminiModelChoices();
            var currentModel = currentGeminiModel();
            for (i = 0; i < models.length; ++i) {
                children.push({ "id": "gemini:" + models[i], "text": geminiLabel(models[i]),
                    "checked": activeProvider === 0 && models[i] === currentModel });
            }
            entries.push({ "text": providerName(0), "glyph": "sparkle", "children": children });
        }
        if (providerReady(3)) {
            var groqList = groqModelChoices();
            var currentGroq = currentGroqModel();
            children = [];
            for (i = 0; i < groqList.length; ++i) {
                children.push({ "id": "groq:" + groqList[i], "text": groqLabel(groqList[i]),
                    "checked": activeProvider === 3 && groqList[i] === currentGroq });
            }
            entries.push({ "text": providerName(3), "glyph": "sparkle", "children": children });
        }
        for (var index = 1; index < 3; ++index) {
            if (providerReady(index)) {
                entries.push({ "id": "provider" + index, "text": providerName(index),
                    "glyph": "sparkle", "checked": activeProvider === index });
            }
        }
        if (entries.length === 0) {
            entries.push({ "id": "none", "text": i18n("No AI available"), "glyph": "",
                "enabled": false });
        }
        entries.push({ "separator": true });
        entries.push({ "id": "settings", "text": i18n("Credentials…"), "glyph": "" });
        return entries;
    }

    // --- Modèles Groq ---------------------------------------------------------------
    function currentGroqModel() {
        var model = String(groqModel).trim();
        return model.length > 0 ? model : "llama-3.3-70b-versatile";
    }

    // « openai/gpt-oss-120b » -> « gpt-oss-120b »
    function groqLabel(id) {
        return String(id).replace(/^[^/]+\//, "");
    }

    // Modèles de conversation de la clé (le modèle réglé est toujours présent).
    function groqModelChoices() {
        // Tant que la liste de la clé n'est pas arrivée (ou si Groq est
        // injoignable), quelques modèles courants sont proposés.
        var list = groqModels.length > 0 ? groqModels.slice()
            : ["llama-3.3-70b-versatile", "openai/gpt-oss-120b", "openai/gpt-oss-20b",
                "llama-3.1-8b-instant"];
        var current = currentGroqModel();
        if (list.indexOf(current) < 0) {
            list.unshift(current);
        }
        return list;
    }

    // Garde les modèles de conversation : ni voix (whisper, orpheus, playai),
    // ni modèles de modération (guard, safeguard), ni modèles désactivés.
    function filterGroqModels(models) {
        var ids = [];
        for (var i = 0; i < models.length; ++i) {
            var id = String(models[i].id || "");
            if (id.length === 0 || models[i].active === false
                    || /(whisper|orpheus|playai|tts|guard|embed|distil)/i.test(id)) {
                continue;
            }
            if (ids.indexOf(id) < 0) {
                ids.push(id);
            }
        }
        ids.sort();
        return ids;
    }

    function refreshGroqModels(force) {
        var key = String(groqKey).trim();
        if (key.length === 0) {
            groqModels = [];
            groqModelsKey = "";
            return;
        }
        if (groqModelsLoading) {
            return;
        }
        if (!force && groqModelsKey === key && Date.now() - groqModelsTime < 600000) {
            return;
        }
        groqModelsLoading = true;
        var request = new XMLHttpRequest();
        request.open("GET", groqBaseUrl + "/models");
        request.setRequestHeader("Authorization", "Bearer " + key);
        request.timeout = 15000;
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE) {
                return;
            }
            chat.groqModelsLoading = false;
            if (String(chat.groqKey).trim() !== key || request.status !== 200) {
                return;
            }
            try {
                var payload = JSON.parse(request.responseText);
                chat.groqModels = chat.filterGroqModels(payload.data || []);
                chat.groqModelsKey = key;
                chat.groqModelsTime = Date.now();
            } catch (error) {
                console.warn("macOS Dock: unreadable Groq model list:", error);
            }
        };
        request.send();
    }

    // Choix d'un modèle Groq dans l'interface : il devient le modèle réglé et
    // Groq l'IA active.
    function setGroqModel(id) {
        groqModelChosen(String(id));
        setActiveProvider(3);
    }

    // Modèles de conversation que la clé peut utiliser (les plus récents
    // d'abord). Le modèle réglé est toujours présent, même si la liste n'a pas
    // (encore) pu être chargée.
    function geminiModelChoices() {
        var list = geminiModels.slice();
        var current = currentGeminiModel();
        if (list.indexOf(current) < 0) {
            list.unshift(current);
        }
        return list;
    }

    function filterGeminiModels(models) {
        var ids = [];
        for (var i = 0; i < models.length; ++i) {
            var methods = models[i].supportedGenerationMethods || [];
            if (methods.indexOf("generateContent") < 0) {
                continue;
            }
            var id = String(models[i].name).replace(/^models\//, "");
            if (!/^gemini-/.test(id)
                    || /(image|tts|audio|live|embedding|robotics|computer-use|veo|imagen|aqa|vision)/.test(id)
                    || /(-latest|-\d{3})$/.test(id)) {
                continue;
            }
            if (ids.indexOf(id) < 0) {
                ids.push(id);
            }
        }
        var version = function (id) {
            var match = /^gemini-(\d+(?:\.\d+)?)/.exec(id);
            return match ? parseFloat(match[1]) : 0;
        };
        ids.sort(function (a, b) {
            var difference = version(b) - version(a);
            if (difference !== 0) {
                return difference;
            }
            return a < b ? -1 : (a > b ? 1 : 0);
        });
        return ids.slice(0, 14);
    }

    // Charge la liste des modèles Gemini de la clé (une requête, mise en
    // mémoire dix minutes).
    function refreshGeminiModels(force) {
        var key = String(geminiKey).trim();
        if (key.length === 0) {
            geminiModels = [];
            geminiModelsKey = "";
            return;
        }
        if (geminiModelsLoading) {
            return;
        }
        if (!force && geminiModelsKey === key && Date.now() - geminiModelsTime < 600000) {
            return;
        }
        geminiModelsLoading = true;
        var request = new XMLHttpRequest();
        request.open("GET", "https://generativelanguage.googleapis.com/v1beta/models?pageSize=200");
        request.setRequestHeader("x-goog-api-key", key);
        request.timeout = 15000;
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE) {
                return;
            }
            chat.geminiModelsLoading = false;
            if (String(chat.geminiKey).trim() !== key || request.status !== 200) {
                return;
            }
            try {
                var payload = JSON.parse(request.responseText);
                chat.geminiModels = chat.filterGeminiModels(payload.models || []);
                chat.geminiModelsKey = key;
                chat.geminiModelsTime = Date.now();
            } catch (error) {
                console.warn("macOS Dock: unreadable Gemini model list:", error);
            }
        };
        request.send();
    }

    // Choix d'un modèle Gemini dans l'interface : il devient le modèle réglé
    // et Gemini l'IA active.
    function setGeminiModel(id) {
        geminiModelChosen(String(id));
        setActiveProvider(0);
    }

    // Consignes données au modèle. La date et le nom du modèle l'empêchent de
    // se croire dans le passé ; la dernière phrase vise l'erreur « Gemini 3.5
    // Flash Lite n'existe pas » (le modèle ne connaissait pas des versions
    // sorties après son entraînement, ou prétendait chercher sur internet).
    function fullSystemPrompt(modelId, canSearch, forced) {
        var today = Qt.formatDate(new Date(), "yyyy-MM-dd");
        var text = systemPrompt + " Today's date is " + today + ".";
        if (String(modelId).length > 0) {
            text += " You are running as the model \"" + modelId + "\".";
        }
        text += " Do not write LaTeX or $…$: write formulas as plain Unicode text "
            + "(x², 2³, √x, ×, ≤, π, ½, and a/b or (a+b)/(c+d) for fractions).";
        text += " Your training data stops before today: models, products, versions and events "
            + "released since then exist even if you have never heard of them. Never say that "
            + "something does not exist just because you do not know it.";
        if (canSearch) {
            text += " You can search the web: do so for recent or uncertain facts, and only say "
                + "you searched when you really did.";
            if (forced) {
                text += " The user turned on forced web search: search the web before every "
                    + "answer, even when you think you know it, and prefer the newest sources "
                    + "(from the last months before " + today + "). Never answer from memory alone.";
            }
        } else {
            text += " If you cannot verify something, say so, and never pretend to have searched "
                + "the web.";
        }
        return text;
    }

    // Consigne ajoutée à la dernière question quand la recherche est forcée.
    function searchDirective(retry) {
        var today = Qt.formatDate(new Date(), "yyyy-MM-dd");
        return retry
            ? "[You did not use Google Search. Call the Google Search tool now, then answer "
              + "from the results. Today is " + today + ": look for the most recent information.]"
            : "[Use Google Search now to answer this, even if you think you know the answer. "
              + "Today is " + today + ": look for the most recent information and sources, not "
              + "only older material. Answer in the language of the question.]";
    }

    // --- Conversations ---------------------------------------------------------
    function newId() {
        return Date.now().toString(36) + Math.floor(Math.random() * 46656).toString(36);
    }

    function shorten(text) {
        var line = String(text).split("\n")[0].trim();
        return line.length > 60 ? line.substring(0, 57) + "…" : line;
    }

    function conversationById(id) {
        if (!id) {
            return null;
        }
        for (var i = 0; i < conversations.length; ++i) {
            if (conversations[i].id === id) {
                return conversations[i];
            }
        }
        return null;
    }

    function startNew() {
        currentId = "";
        attachments = [];
        selectAvailableProvider();
    }

    // Changer de conversation change aussi les dossiers joints.
    onCurrentIdChanged: {
        var conversation = conversationById(currentId);
        attachments = conversation && Array.isArray(conversation.attachments)
            ? conversation.attachments.slice() : [];
    }

    // --- Dossiers et fichiers joints ---------------------------------------------
    readonly property int maxAttachments: 8
    // Texte maximal envoyé au modèle pour l'ensemble des pièces jointes.
    readonly property int attachmentBudget: 160000

    function attachmentName(path) {
        var parts = String(path).replace(/\/+$/, "").split("/");
        var name = parts[parts.length - 1];
        return name.length > 0 ? name : String(path);
    }

    // Images envoyées au modèle (et non lues comme du texte). Au plus
    // maxHistoryImages : les plus récentes de la conversation.
    readonly property int maxHistoryImages: 4
    // Plus grand côté d'une image envoyée (les plus grandes sont réduites).
    readonly property int imageMaxEdge: 1568
    // Question envoyée au modèle quand l'utilisateur n'a écrit aucun texte.
    readonly property string emptyQuestion: "The user sent this message without any text. "
        + "If the attachment contains a question or a task, answer it; otherwise "
        + "briefly describe what it is and offer to help."

    function isImagePath(path) {
        return /\.(png|jpe?g|gif|webp|bmp|tiff?)$/i.test(String(path));
    }

    function isImageAttachment(item) {
        return !!item && !item.isDir && isImagePath(item.path);
    }

    // Pièces jointes ajoutées depuis le dernier envoi : elles suffisent à
    // envoyer un message sans texte.
    readonly property bool hasFresh: attachments.some(function (item) {
        return item.fresh === true;
    })

    function canSend(text) {
        return !busy && (String(text).trim().length > 0 || hasFresh);
    }

    // Accepte un chemin ou une adresse file:// (celle des boîtes de dialogue).
    // « label » : nom affiché, si ce n'est pas celui du fichier.
    function addAttachment(location, isDir, label) {
        var path = String(location);
        if (path.indexOf("file://") === 0) {
            path = decodeURIComponent(path.substring(7));
        }
        path = path.length > 1 ? path.replace(/\/+$/, "") : path;
        if (path.length === 0 || attachments.length >= maxAttachments) {
            return false;
        }
        for (var i = 0; i < attachments.length; ++i) {
            if (attachments[i].path === path) {
                return false;
            }
        }
        attachments = attachments.concat([{
            "path": path,
            "name": label !== undefined && String(label).length > 0
                ? String(label) : attachmentName(path),
            "isDir": Boolean(isDir),
            "fresh": true
        }]);
        syncAttachments();
        return true;
    }

    // Ctrl+V : joint l'image ou les fichiers du presse-papiers. Renvoie
    // « none » s'il n'y a rien à joindre (le champ colle alors son texte),
    // « full » si la limite est atteinte, « added » sinon.
    // « prepare » (facultatif) est appelée juste avant d'ajouter quelque chose.
    function pasteFromClipboard(prepare) {
        if (!backend || typeof backend.clipboardAttachments !== "function") {
            return "none";
        }
        var data = backend.clipboardAttachments();
        if (!data || (data.kind !== "image" && data.kind !== "files")) {
            return "none";
        }
        var items = data.kind === "image"
            ? [{ "path": data.path, "isDir": false, "label": i18n("Pasted image") }]
            : (Array.isArray(data.items) ? data.items : []);
        if (items.length === 0) {
            return "none";
        }
        if (prepare) {
            prepare();
        }
        var full = false;
        for (var i = 0; i < items.length; ++i) {
            if (!addAttachment(items[i].path, items[i].isDir, items[i].label)
                    && attachments.length >= maxAttachments) {
                full = true;
            }
        }
        return full ? "full" : "added";
    }

    function removeAttachment(index) {
        if (index < 0 || index >= attachments.length) {
            return;
        }
        var list = attachments.slice();
        list.splice(index, 1);
        attachments = list;
        syncAttachments();
    }

    // La liste suit la conversation en cours (elle est enregistrée avec elle).
    function syncAttachments() {
        var conversation = conversationById(currentId);
        if (conversation) {
            conversation.attachments = attachments.slice();
            touch();
        }
    }

    // Script lu par « sh » : $1 = chemin, $2 = nombre maximal d'octets. Il
    // décrit un dossier (arborescence puis contenu des fichiers texte, sans
    // fichiers cachés, clés ni secrets) ou lit un fichier (texte, ou PDF si
    // pdftotext est installé). Le chemin est un argument : jamais interprété.
    readonly property string readScript: [
        'p="$1"; limit="$2"',
        'prune="-name .git -o -name node_modules -o -name __pycache__ -o -name .cache -o -name build -o -name dist -o -name target -o -name .venv"',
        'is_text() { case "$1" in *.pdf|*.PDF) command -v pdftotext >/dev/null 2>&1;; *) [ -s "$1" ] && grep -Iq . "$1" 2>/dev/null;; esac; }',
        'show() { case "$1" in *.pdf|*.PDF) pdftotext -l 40 -layout "$1" - 2>/dev/null | head -c 40000;; *) head -c 40000 "$1";; esac; }',
        'if [ -d "$p" ]; then',
        '  echo "[folder] $p"; echo "Structure:"',
        '  find "$p" -maxdepth 4 \\( $prune \\) -prune -o -type d -printf "%P/\\n" -o -type f -printf "%P\\n" 2>/dev/null | head -300',
        '  echo; echo "Files:"',
        '  find "$p" -maxdepth 4 \\( $prune \\) -prune -o -type f -size -400k -print 2>/dev/null | sort | head -120 | while IFS= read -r f; do',
        '    rel="${f#"$p"/}"',
        '    case "/$rel" in */.*|*.pem|*.key|*id_rsa*|*id_ed25519*|*.p12|*.pfx|*.kdbx|*secret*|*.env|*password*) continue;; esac',
        '    is_text "$f" || continue',
        '    printf "\\n--- %s ---\\n" "$rel"; show "$f"',
        '  done | head -c "$limit"',
        'elif [ -f "$p" ]; then',
        '  echo "[file] $p"',
        '  if is_text "$p"; then show "$p" | head -c "$limit"; else echo "(binary or empty file: content not readable)"; fi',
        'else',
        '  echo "(not found: $p)"',
        'fi'
    ].join("\n")

    property var readJobs: ({})
    property var readState: null

    // Lit les pièces jointes (un processus chacune) puis appelle done(texte).
    function loadAttachments(list, done) {
        if (!backend || list.length === 0) {
            done("");
            return;
        }
        var limit = Math.floor(attachmentBudget / list.length);
        var state = { "results": [], "pending": list.length, "done": done, "ids": [] };
        readState = state;
        for (var i = 0; i < list.length; ++i) {
            var id = backend.runProcess("sh", ["-c", readScript, "sh", list[i].path, String(limit)], 30000);
            readJobs[id] = { "state": state, "item": list[i], "limit": limit, "index": i };
            state.ids.push(id);
        }
    }

    function readFinished(job, standardOutput, timedOut) {
        var state = job.state;
        var text = String(standardOutput);
        if (timedOut) {
            text += "\n(reading stopped: too slow)";
        } else if (text.length >= job.limit - 100) {
            text += "\n[…truncated]";
        }
        state.results[job.index] = "<attachment path=\"" + job.item.path + "\" kind=\""
            + (job.item.isDir ? "folder" : "file") + "\">\n" + text.trim() + "\n</attachment>";
        if (--state.pending === 0 && readState === state) {
            readState = null;
            state.done("The user attached the following folders and files from their computer. "
                + "They were read just now (long ones are truncated). Use them when relevant.\n\n"
                + state.results.join("\n\n") + "\n\n---\nUser question:\n");
        }
    }

    function abortReads() {
        if (readState && backend) {
            for (var i = 0; i < readState.ids.length; ++i) {
                delete readJobs[readState.ids[i]];
                backend.abortProcess(readState.ids[i]);
            }
        }
        readState = null;
    }

    function select(id) {
        currentId = id;
    }

    // Conversations triées (épinglées d'abord, puis récentes), filtrées par texte.
    function sortedConversations(filter) {
        var needle = String(filter || "").trim().toLowerCase();
        var list = conversations.filter(function (conversation) {
            if (needle.length === 0) {
                return true;
            }
            if (String(conversation.title).toLowerCase().indexOf(needle) >= 0) {
                return true;
            }
            for (var i = 0; i < conversation.messages.length; ++i) {
                if (String(conversation.messages[i].text).toLowerCase().indexOf(needle) >= 0) {
                    return true;
                }
            }
            return false;
        });
        list.sort(function (a, b) {
            if (Boolean(a.pinned) !== Boolean(b.pinned)) {
                return a.pinned ? -1 : 1;
            }
            return b.updated - a.updated;
        });
        return list;
    }

    function deleteConversation(id) {
        if (busy && busyConversationId === id) {
            cancel();
        }
        conversations = conversations.filter(function (conversation) {
            return conversation.id !== id;
        });
        if (currentId === id) {
            currentId = "";
        }
        scheduleSave();
    }

    function togglePin(id) {
        var conversation = conversationById(id);
        if (conversation) {
            conversation.pinned = !conversation.pinned;
            touch();
        }
    }

    function renameConversation(id, title) {
        var conversation = conversationById(id);
        var name = String(title).trim();
        if (conversation && name.length > 0) {
            conversation.title = name;
            touch();
        }
    }

    function clearAll() {
        cancel();
        conversations = [];
        currentId = "";
        scheduleSave();
    }

    function touch() {
        conversations = conversations.slice();
        scheduleSave();
    }

    // --- Enregistrement ----------------------------------------------------------
    function load() {
        if (!backend) {
            return;
        }
        var raw = backend.loadText("siri-history.json");
        if (!raw) {
            return;
        }
        try {
            var data = JSON.parse(raw);
            if (data && Array.isArray(data.conversations)) {
                conversations = data.conversations.filter(function (conversation) {
                    return conversation && conversation.id && Array.isArray(conversation.messages);
                });
            }
        } catch (error) {
            console.warn("macOS Dock: unreadable Siri AI history:", error);
        }
    }

    function scheduleSave() {
        saveTimer.restart();
    }

    function saveNow() {
        if (!backend) {
            return;
        }
        var list = conversations;
        if (list.length > 300) {
            var dropped = list.filter(function (conversation) {
                return !conversation.pinned;
            }).sort(function (a, b) {
                return a.updated - b.updated;
            }).slice(0, list.length - 300);
            list = list.filter(function (conversation) {
                return dropped.indexOf(conversation) < 0;
            });
        }
        backend.saveText("siri-history.json",
            JSON.stringify({ "version": 1, "conversations": list }));
    }

    onBackendChanged: load()

    Timer {
        id: saveTimer

        interval: 500
        repeat: false
        onTriggered: chat.saveNow()
    }

    Component.onDestruction: saveNow()

    // --- Questions ----------------------------------------------------------------
    function ask(text, provider, options) {
        var question = String(text).trim();
        var forced = Boolean(options && options.forceSearch);
        // Un message peut n'avoir aucun texte s'il porte une pièce jointe
        // ajoutée depuis le dernier envoi (une image seule, par exemple).
        if ((question.length === 0 && !hasFresh) || busy) {
            return false;
        }
        var providerIndex = provider === undefined ? activeProvider : provider;
        // Les images sont envoyées une fois, avec ce message, et restent dans
        // le fil ; les dossiers et fichiers restent joints à la conversation.
        var sentImages = attachments.filter(isImageAttachment);
        var joined = attachments.filter(function (item) {
            return !isImageAttachment(item);
        }).map(function (item) {
            return Object.assign({}, item, { "fresh": false });
        });
        var conversation = conversationById(currentId);
        if (!conversation) {
            var title = question.length > 0 ? question
                : (sentImages.length > 0 ? i18n("Image") : joined[0].name);
            conversation = {
                "id": newId(),
                "title": shorten(title),
                "created": Date.now(),
                "updated": Date.now(),
                "pinned": false,
                "attachments": joined,
                "messages": []
            };
            conversations = [conversation].concat(conversations);
            currentId = conversation.id;
        }
        conversation.attachments = joined;
        attachments = joined.slice();
        conversation.messages.push({
            "role": "user",
            "text": question,
            "time": Date.now(),
            "provider": providerIndex,
            "attached": joined.map(function (item) {
                return item.name;
            }),
            "images": sentImages.map(function (item) {
                return { "path": item.path, "name": item.name };
            })
        });
        conversation.updated = Date.now();
        touch();
        requestAnswer(conversation, providerIndex, forced);
        return true;
    }

    // Envoie au fournisseur une conversation qui finit par une question.
    function requestAnswer(conversation, providerIndex, forced) {
        var conversationId = conversation.id;
        busy = true;
        busyConversationId = conversationId;
        busyProvider = providerIndex;

        var problem = providerProblem(providerIndex);
        if (problem.length > 0) {
            finishAnswer(conversationId, providerIndex, false, problem);
            return;
        }
        // Les images voyagent avec leur message : seuls les dossiers et fichiers
        // joints sont relus ici.
        var files = (Array.isArray(conversation.attachments) ? conversation.attachments : [])
            .filter(function (item) {
                return !isImageAttachment(item);
            });
        loadAttachments(files, function (context) {
            var messages = chat.requestMessages(chat.conversationById(conversationId) || conversation);
            chat.encodeImages(messages);
            if (context.length > 0 && messages.length > 0) {
                messages[messages.length - 1].text = context + messages[messages.length - 1].text;
            }
            chat.send(messages, providerIndex, function (ok, answer, sources, meta) {
                chat.finishAnswer(conversationId, providerIndex, ok, answer, sources, meta);
            }, { "forceSearch": forced });
        });
    }

    // --- Modifier, régénérer, continuer dans une branche -------------------------
    function messageAt(conversation, index) {
        return conversation && index >= 0 && index < conversation.messages.length
            ? conversation.messages[index] : null;
    }

    function branchTitle(title) {
        var suffix = " " + i18n("(branch)");
        var base = String(title);
        return base.slice(-suffix.length) === suffix ? base : base + suffix;
    }

    // Modifier ou régénérer ne détruit rien : la question et toute la suite
    // forment une « version ». La question affichée porte la liste des versions
    // (« versions », où la sienne vaut null) et son numéro (« version »).

    // Retire de la conversation la question « index » et ce qui la suit, les
    // range parmi les versions et renvoie cette liste.
    function stashVersion(conversation, index) {
        var message = conversation.messages[index];
        var known = Array.isArray(message.versions);
        var versions = known ? message.versions : [null];
        var current = known ? message.version : 0;
        delete message.versions;
        delete message.version;
        versions[current] = conversation.messages.slice(index);
        conversation.messages.length = index;
        return versions;
    }

    // Met « question » à la place de la question « index », comme nouvelle
    // version ; l'ancienne et sa suite restent consultables.
    function addVersion(conversation, index, question) {
        var versions = stashVersion(conversation, index);
        versions.push(null);
        question.versions = versions;
        question.version = versions.length - 1;
        conversation.messages.push(question);
    }

    // Affiche une autre version de la question « index », avec sa suite.
    function switchVersion(index, target) {
        var conversation = conversationById(currentId);
        var message = messageAt(conversation, index);
        if (!message || !Array.isArray(message.versions)
                || !Array.isArray(message.versions[target])
                || (busy && busyConversationId === conversation.id)) {
            return false;
        }
        var retitle = index === 0 && conversation.title === shorten(message.text);
        var versions = stashVersion(conversation, index);
        var tail = versions[target];
        versions[target] = null;
        tail[0].versions = versions;
        tail[0].version = target;
        for (var i = 0; i < tail.length; ++i) {
            conversation.messages.push(tail[i]);
        }
        if (retitle && tail[0].text.length > 0) {
            conversation.title = shorten(tail[0].text);
        }
        touch();
        return true;
    }

    // Nouvelle conversation faite des « count » premiers messages de « source »
    // (sans leurs autres versions). Elle devient la conversation en cours ;
    // « source » n'est pas modifiée.
    function copyConversation(source, count) {
        var conversation = {
            "id": newId(),
            "title": branchTitle(source.title),
            "created": Date.now(),
            "updated": Date.now(),
            "pinned": false,
            "attachments": JSON.parse(JSON.stringify(source.attachments || [])),
            "messages": JSON.parse(JSON.stringify(source.messages.slice(0, count),
                function (key, value) {
                    return key === "versions" || key === "version" ? undefined : value;
                }))
        };
        conversations = [conversation].concat(conversations);
        currentId = conversation.id;
        scheduleSave();
        return conversation;
    }

    function branchFrom(index) {
        var source = conversationById(currentId);
        if (!messageAt(source, index)) {
            return false;
        }
        copyConversation(source, index + 1);
        return true;
    }

    // Nouvelle réponse à une question, avec l'IA choisie en ce moment.
    function regenerate(index, options) {
        var conversation = conversationById(currentId);
        var message = messageAt(conversation, index);
        if (busy || !message || message.role !== "user") {
            return false;
        }
        // Après une simple erreur (ou sans réponse), on réessaie sur place ;
        // sinon la réponse actuelle est gardée comme version précédente.
        var worthKeeping = conversation.messages.slice(index + 1).some(function (later) {
            return later.role === "user" || !later.error;
        });
        if (worthKeeping) {
            var again = Object.assign({}, message, {
                "time": Date.now(),
                "provider": activeProvider
            });
            delete again.versions;
            delete again.version;
            addVersion(conversation, index, again);
        } else {
            conversation.messages.length = index + 1;
            message.provider = activeProvider;
        }
        conversation.updated = Date.now();
        touch();
        requestAnswer(conversation, activeProvider, Boolean(options && options.forceSearch));
        return true;
    }

    // Nouvelle version d'une question (son texte a été modifié) et nouvelle
    // réponse. Les images déjà envoyées avec elle sont gardées ; les pièces
    // jointes ajoutées depuis partent avec le nouveau texte.
    function editMessage(index, text, options) {
        var question = String(text).trim();
        var conversation = conversationById(currentId);
        var previous = messageAt(conversation, index);
        if (busy || !previous || previous.role !== "user") {
            return false;
        }
        var kept = Array.isArray(previous.images) ? previous.images : [];
        if (question.length === 0 && kept.length === 0 && !hasFresh) {
            return false;
        }
        var addedImages = attachments.filter(isImageAttachment).map(function (item) {
            return { "path": item.path, "name": item.name };
        });
        var joined = attachments.filter(function (item) {
            return !isImageAttachment(item);
        }).map(function (item) {
            return Object.assign({}, item, { "fresh": false });
        });
        // Le titre tiré de la première question suit sa nouvelle version.
        var retitle = index === 0 && question.length > 0
            && conversation.title === shorten(previous.text);

        addVersion(conversation, index, {
            "role": "user",
            "text": question,
            "time": Date.now(),
            "provider": activeProvider,
            "attached": joined.map(function (item) {
                return item.name;
            }),
            "images": kept.concat(addedImages)
        });
        conversation.attachments = joined;
        attachments = joined.slice();
        if (retitle) {
            conversation.title = shorten(question);
        }
        conversation.updated = Date.now();
        touch();
        requestAnswer(conversation, activeProvider, Boolean(options && options.forceSearch));
        return true;
    }

    function cancel() {
        ++requestToken;
        abortReads();
        if (activeRequest) {
            try {
                activeRequest.abort();
            } catch (error) {
                // La requête est déjà terminée.
            }
            activeRequest = null;
        }
        if (processId >= 0 && backend) {
            backend.abortProcess(processId);
        }
        processId = -1;
        httpTimeout.stop();
        busy = false;
        busyConversationId = "";
    }

    function finishAnswer(conversationId, providerIndex, ok, answer, sources, meta) {
        busy = false;
        busyConversationId = "";
        var conversation = conversationById(conversationId);
        if (!conversation) {
            return;
        }
        conversation.messages.push({
            "role": "assistant",
            "text": String(answer),
            "time": Date.now(),
            "provider": providerIndex,
            // Nom affiché sous la réponse (pour Gemini : avec le modèle).
            "label": providerLabel(providerIndex),
            // Pages citées par la recherche web : [{ title, uri }].
            "sources": Array.isArray(sources) ? sources : [],
            // Recherches faites par Gemini, et recherche forcée sans résultat.
            "queries": meta && Array.isArray(meta.queries) ? meta.queries : [],
            "noSearch": Boolean(meta && meta.forced && !meta.searched),
            "error": !ok
        });
        conversation.updated = Date.now();
        touch();
        answered(conversationId);
    }

    // Messages envoyés au modèle : les 30 derniers, sans les erreurs, et sans
    // deux messages consécutifs du même rôle (certaines API les refusent).
    function requestMessages(conversation) {
        var result = [];
        var source = conversation.messages.filter(function (message) {
            return !message.error;
        }).slice(-30);
        for (var i = 0; i < source.length; ++i) {
            var message = source[i];
            var paths = Array.isArray(message.images)
                ? message.images.map(function (item) {
                    return item.path;
                }) : [];
            if (result.length > 0 && result[result.length - 1].role === message.role) {
                result[result.length - 1].text += "\n\n" + message.text;
                result[result.length - 1].imagePaths = result[result.length - 1].imagePaths.concat(paths);
            } else {
                result.push({ "role": message.role, "text": message.text, "imagePaths": paths });
            }
        }
        while (result.length > 0 && result[0].role !== "user") {
            result.shift();
        }
        return result;
    }

    // Lit les images des messages (les maxHistoryImages plus récentes) et les
    // met en base64 dans « images » : [{ mime, data }]. Un message sans texte
    // reçoit une consigne : aucune API n'accepte un message vide. Rien de tout
    // cela n'est enregistré : l'historique ne garde que les chemins.
    function encodeImages(messages) {
        var budget = maxHistoryImages;
        for (var i = messages.length - 1; i >= 0; --i) {
            var message = messages[i];
            var encoded = [];
            for (var j = message.imagePaths.length - 1; j >= 0 && budget > 0; --j) {
                var data = backend && typeof backend.encodeImage === "function"
                    ? backend.encodeImage(message.imagePaths[j], imageMaxEdge) : null;
                if (data && data.data) {
                    encoded.unshift({ "mime": data.mime, "data": data.data });
                    --budget;
                }
            }
            message.images = encoded;
            if (message.role === "user" && message.text.trim().length === 0) {
                message.text = i === messages.length - 1 ? emptyQuestion : "(attachment)";
            }
        }
    }

    function hasImages(message) {
        return !!message && Array.isArray(message.images) && message.images.length > 0;
    }

    function send(messages, provider, done, options) {
        var token = ++requestToken;
        var finish = function (ok, text, sources, meta) {
            if (token !== chat.requestToken) {
                return;
            }
            chat.activeRequest = null;
            chat.processId = -1;
            httpTimeout.stop();
            done(ok, text, sources, meta);
        };
        if (provider === 0) {
            sendGemini(messages, finish, options);
        } else if (provider === 1 && glmBackend === 0) {
            sendOpenCode(messages, finish);
        } else if (provider === 1) {
            sendOpenAi(glmBaseUrl, glmKey, glmModel, "GLM", messages, finish);
        } else if (provider === 3) {
            sendOpenAi(groqBaseUrl, groqKey, currentGroqModel(), "Groq", messages, finish);
        } else {
            sendOpenAi(customUrl, customKey, customModel, providerName(2), messages, finish);
        }
    }

    function errorMessage(name, status, body) {
        var detail = "";
        try {
            var parsed = JSON.parse(body);
            if (parsed && parsed.error) {
                detail = String(parsed.error.message || parsed.error);
            }
        } catch (error) {
            detail = String(body).substring(0, 200);
        }
        if (status === 0) {
            return i18n("Network error: %1 could not be reached.", name);
        }
        var base;
        if (status === 400 || status === 401 || status === 403) {
            base = i18n("%1 refused the request (HTTP %2). Check the API key and the model name.", name, status);
        } else if (status === 404) {
            base = i18n("%1 did not find this model or address (HTTP 404). Check the model name.", name);
        } else if (status === 429) {
            base = i18n("%1 quota reached (HTTP 429). Wait a moment or pick another model.", name);
        } else {
            base = i18n("%1 returned an error (HTTP %2).", name, status);
        }
        return detail.length > 0 ? base + "\n\n" + detail : base;
    }

    function postJson(url, headers, body, name, callback) {
        var request = new XMLHttpRequest();
        activeRequest = request;
        request.open("POST", url);
        request.setRequestHeader("Content-Type", "application/json");
        for (var key in headers) {
            request.setRequestHeader(key, headers[key]);
        }
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE) {
                return;
            }
            if (request.status >= 200 && request.status < 300) {
                var parsed = null;
                try {
                    parsed = JSON.parse(request.responseText);
                } catch (error) {
                    callback(false, i18n("%1 returned an unreadable answer.", name), request.status);
                    return;
                }
                callback(true, parsed, request.status);
            } else {
                callback(false, chat.errorMessage(name, request.status, request.responseText),
                    request.status);
            }
        };
        httpTimeout.restart();
        request.send(JSON.stringify(body));
    }

    // Pages citées par la recherche web de Gemini : [{ title, uri }].
    function groundingSources(candidate) {
        var chunks = candidate && candidate.groundingMetadata
            && candidate.groundingMetadata.groundingChunks
            ? candidate.groundingMetadata.groundingChunks : [];
        var sources = [];
        var seen = {};
        for (var i = 0; i < chunks.length && sources.length < 6; ++i) {
            var web = chunks[i] ? chunks[i].web : null;
            if (!web || !web.uri || seen[web.uri]) {
                continue;
            }
            seen[web.uri] = true;
            sources.push({ "title": String(web.title || web.uri), "uri": String(web.uri) });
        }
        return sources;
    }

    // Requêtes que Gemini a réellement envoyées à Google Search.
    function groundingQueries(candidate) {
        var queries = candidate && candidate.groundingMetadata
            && Array.isArray(candidate.groundingMetadata.webSearchQueries)
            ? candidate.groundingMetadata.webSearchQueries : [];
        return queries.map(String).slice(0, 5);
    }

    // mode : 0 = sans recherche, 1 = recherche à la discrétion du modèle,
    // 2 = recherche imposée (bouton de Siri IA).
    function sendGemini(messages, finish, options) {
        var forced = Boolean(options && options.forceSearch);
        var model = currentGeminiModel();
        var url = "https://generativelanguage.googleapis.com/v1beta/models/"
            + encodeURIComponent(model) + ":generateContent";
        // Les images viennent avant le texte (l'ordre conseillé par Gemini).
        var contents = messages.map(function (message) {
            var parts = (Array.isArray(message.images) ? message.images : []).map(function (picture) {
                return { "inline_data": { "mime_type": picture.mime, "data": picture.data } };
            });
            parts.push({ "text": message.text });
            return {
                "role": message.role === "user" ? "user" : "model",
                "parts": parts
            };
        });
        var attempt = function (mode, retried) {
            var sent = contents;
            if (mode === 2 && sent.length > 0) {
                // Consigne de recherche ajoutée à la dernière question (son
                // texte est la dernière partie, après les images éventuelles).
                var lastParts = sent[sent.length - 1].parts;
                sent = sent.slice(0, sent.length - 1).concat([{
                    "role": "user",
                    "parts": lastParts.slice(0, lastParts.length - 1).concat([{
                        "text": lastParts[lastParts.length - 1].text + "\n\n"
                            + chat.searchDirective(retried) }])
                }]);
            }
            var body = {
                "systemInstruction": { "parts": [{ "text":
                    chat.fullSystemPrompt(model, mode > 0, mode === 2) }] },
                "contents": sent
            };
            if (mode > 0) {
                body["tools"] = [{ "google_search": {} }];
            }
            chat.postJson(url, { "x-goog-api-key": String(chat.geminiKey).trim() }, body,
                    "Gemini", function (ok, payload, status) {
                if (!ok) {
                    // Modèle sans recherche web, ou quota de recherche atteint :
                    // on réessaie une fois sans l'outil de recherche.
                    if (mode > 0 && (status === 400 || status === 403 || status === 429)) {
                        attempt(0, false);
                        return;
                    }
                    finish(false, payload);
                    return;
                }
                var text = "";
                var candidate = payload.candidates && payload.candidates.length > 0
                    ? payload.candidates[0] : null;
                if (candidate && candidate.content && candidate.content.parts) {
                    for (var i = 0; i < candidate.content.parts.length; ++i) {
                        var part = candidate.content.parts[i];
                        if (part.text && part.thought !== true) {
                            text += part.text;
                        }
                    }
                }
                if (text.trim().length === 0) {
                    var reason = payload.promptFeedback && payload.promptFeedback.blockReason
                        ? payload.promptFeedback.blockReason : "";
                    finish(false, reason.length > 0
                        ? i18n("Gemini blocked this request (%1).", reason)
                        : i18n("Gemini returned an empty answer."));
                    return;
                }
                var sources = mode > 0 ? chat.groundingSources(candidate) : [];
                var queries = mode > 0 ? chat.groundingQueries(candidate) : [];
                var searched = queries.length > 0 || sources.length > 0;
                // Recherche forcée mais Gemini n'a pas cherché : une seconde
                // tentative, avec une consigne plus ferme.
                if (mode === 2 && !searched && !retried) {
                    attempt(2, true);
                    return;
                }
                finish(true, text.trim(), sources, {
                    "queries": queries,
                    "searched": searched,
                    "forced": forced
                });
            });
        };
        attempt(forced ? 2 : (chat.geminiWebSearch ? 1 : 0), false);
    }

    function sendOpenAi(baseUrl, key, model, name, messages, finish) {
        var url = String(baseUrl).trim().replace(/\/+$/, "");
        if (!/\/chat\/completions$/.test(url)) {
            url += "/chat/completions";
        }
        var headers = {};
        if (String(key).trim().length > 0) {
            headers["Authorization"] = "Bearer " + String(key).trim();
        }
        var list = [{ "role": "system", "content": fullSystemPrompt(String(model).trim(), false) }];
        for (var i = 0; i < messages.length; ++i) {
            var content = messages[i].text;
            if (hasImages(messages[i])) {
                // Format « vision » de l'API Chat Completions.
                content = [{ "type": "text", "text": messages[i].text }].concat(
                    messages[i].images.map(function (picture) {
                        return { "type": "image_url", "image_url": {
                            "url": "data:" + picture.mime + ";base64," + picture.data } };
                    }));
            }
            list.push({ "role": messages[i].role, "content": content });
        }
        postJson(url, headers, {
            "model": String(model).trim(),
            "messages": list,
            "stream": false
        }, name, function (ok, payload) {
            if (!ok) {
                finish(false, payload);
                return;
            }
            var content = "";
            if (payload.choices && payload.choices.length > 0 && payload.choices[0].message) {
                content = payload.choices[0].message.content;
            }
            if (Array.isArray(content)) {
                content = content.map(function (part) {
                    return part.text || "";
                }).join("");
            }
            content = String(content || "").trim();
            if (content.length === 0) {
                finish(false, i18n("%1 returned an empty answer.", name));
                return;
            }
            finish(true, content);
        });
    }

    // GLM gratuit : OpenCode ne laisse ses modèles « free » à d'autres clients
    // que lui-même ; on passe donc par son CLI, en agent « plan » (lecture
    // seule) dans un dossier vide propre au Dock.
    function sendOpenCode(messages, finish) {
        var executable = backend ? backend.findExecutable("opencode") : "";
        if (executable.length === 0) {
            finish(false, providerProblem(1));
            return;
        }
        // Le CLI ne transmet que du texte : une image envoyée ici serait perdue.
        if (messages.length > 0 && hasImages(messages[messages.length - 1])) {
            finish(false, i18n("%1 cannot read images. Choose Gemini or another AI that accepts images.",
                providerName(1)));
            return;
        }
        var model = String(glmModel).trim().length > 0 ? String(glmModel).trim()
            : "glm-5.3-flash-free";
        if (model.indexOf("/") < 0) {
            model = "opencode/" + model;
        }
        var prompt = fullSystemPrompt(model, false) + "\n\n";
        if (messages.length === 1) {
            prompt += messages[0].text;
        } else {
            for (var i = 0; i < messages.length; ++i) {
                prompt += (messages[i].role === "user" ? "User: " : "Assistant: ")
                    + messages[i].text + "\n\n";
            }
            prompt += "Assistant:";
        }
        pendingCli = finish;
        processId = backend.runProcess(executable,
            ["run", "--agent", "plan", "--model", model, prompt], 120000);
    }

    property var pendingCli: null

    function cleanCliOutput(text) {
        var cleaned = String(text).replace(/\x1b\[[0-9;?]*[ -\/]*[@-~]/g, "").replace(/\r/g, "");
        var lines = cleaned.split("\n");
        while (lines.length > 0 && (lines[0].trim().length === 0
                || /^\s*[>▌]\s*(plan|build)\b/i.test(lines[0]))) {
            lines.shift();
        }
        return lines.join("\n").trim();
    }

    Connections {
        target: chat.backend

        function onProcessFinished(id, exitCode, standardOutput, standardError, timedOut) {
            var job = chat.readJobs[id];
            if (job) {
                delete chat.readJobs[id];
                chat.readFinished(job, standardOutput, timedOut);
                return;
            }
            if (id !== chat.processId || !chat.pendingCli) {
                return;
            }
            var finish = chat.pendingCli;
            chat.pendingCli = null;
            if (timedOut) {
                finish(false, i18n("OpenCode took too long to answer."));
                return;
            }
            var output = chat.cleanCliOutput(standardOutput);
            if (exitCode !== 0 && output.length === 0) {
                var detail = chat.cleanCliOutput(standardError);
                finish(false, i18n("OpenCode could not answer (exit code %1).", exitCode)
                    + (detail.length > 0 ? "\n\n" + detail.slice(-500) : ""));
                return;
            }
            if (output.length === 0) {
                finish(false, i18n("OpenCode returned an empty answer."));
                return;
            }
            finish(true, output);
        }
    }

    Timer {
        id: httpTimeout

        interval: 90000
        repeat: false
        onTriggered: {
            if (!chat.busy) {
                return;
            }
            var conversationId = chat.busyConversationId;
            var provider = chat.busyProvider;
            // cancel() interrompt la requête sans rappeler son gestionnaire.
            chat.cancel();
            chat.finishAnswer(conversationId, provider, false,
                i18n("The assistant took too long to answer."));
        }
    }
}
