#include "spotlightbackend.h"

#include <QBuffer>
#include <QCollator>
#include <QDateTime>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusMessage>
#include <QDBusPendingCall>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDesktopServices>
#include <QDir>
#include <QDirIterator>
#include <QElapsedTimer>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QClipboard>
#include <QImage>
#include <QImageReader>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocale>
#include <QMetaObject>
#include <QMimeData>
#include <QMimeDatabase>
#include <QMimeType>
#include <QPainter>
#include <QPointer>
#include <QProcess>
#include <QProcessEnvironment>
#include <QRegularExpression>
#include <QSaveFile>
#include <QSet>
#include <QSettings>
#include <QStandardPaths>
#include <QUrl>
#include <QXmlStreamReader>
#include <QtConcurrent/QtConcurrentRun>

#include <algorithm>
#include <cstddef>
#include <memory>
#ifdef __GLIBC__
#include <malloc.h>
#endif
#include <vector>

#include <KApplicationTrader>
#include <KIO/ApplicationLauncherJob>
#include <KService>

// Index des noms de fichiers du dossier personnel : la recherche de fichiers le
// parcourt en mémoire au lieu de relire tout le disque à chaque frappe. Il est
// construit en arrière-plan (buildFileIndex) puis ne change plus.
struct FileIndexEntry
{
    QString name;
    // Nom en minuscules et sans accents : c'est lui qui est comparé à la saisie.
    QString folded;
    // Dossier qui contient l'élément : indice dans FileIndexData::dirs.
    qint32 dir = 0;
    qint32 depth = 0;
    bool isDirectory = false;
};

struct FileIndexData
{
    // Chemins absolus des dossiers parcourus (le dossier personnel en premier).
    QStringList dirs;
    std::vector<FileIndexEntry> entries;
    qint64 builtAt = 0;
};

namespace
{
const QString ownServiceName = QStringLiteral("org.macosdock.Spotlight");
const QString krunnerServiceName = QStringLiteral("org.kde.krunner");

// Catégories du Spotlight (identifiants stables, traduits côté QML).
QString spotlightCategory(const QStringList &categories)
{
    const auto has = [&categories](const char *name) {
        return categories.contains(QLatin1String(name), Qt::CaseInsensitive);
    };

    if (has("InstantMessaging") || has("Chat") || has("IRCClient") || has("Email")
        || has("Telephony") || has("TelephonyTools") || has("VideoConference")) {
        return QStringLiteral("social");
    }
    if (has("Photography") || (has("Video") && !has("Player") && !has("TV"))) {
        return QStringLiteral("photovideo");
    }
    if (has("Graphics") || has("2DGraphics") || has("3DGraphics") || has("VectorGraphics")
        || has("RasterGraphics") || has("Publishing") || has("AudioVideoEditing")
        || has("Midi") || has("Sequencer")) {
        return QStringLiteral("creativity");
    }
    if (has("Game") || has("Audio") || has("Music") || has("Player") || has("TV")
        || has("Radio") || has("Amusement") || has("Emulator") || has("Video")) {
        return QStringLiteral("entertainment");
    }
    if (has("Education") || has("Science") || has("Reference") || has("Dictionary")
        || has("Documentation") || has("WebBrowser") || has("Literature") || has("Languages")
        || has("Math") || has("Astronomy") || has("Geography")) {
        return QStringLiteral("information");
    }
    if (has("Office") || has("WordProcessor") || has("Spreadsheet") || has("Presentation")
        || has("Calendar") || has("ProjectManagement") || has("Finance") || has("Database")
        || has("Development") || has("IDE") || has("TextEditor") || has("ContactManagement")) {
        return QStringLiteral("productivity");
    }
    if (has("System") || has("Settings") || has("DesktopSettings") || has("Utility")
        || has("Core") || has("TerminalEmulator") || has("FileManager") || has("Monitor")
        || has("Archiving") || has("Compression") || has("Security") || has("PackageManager")
        || has("HardwareSettings") || has("FileTools") || has("Accessibility")
        || has("Network")) {
        return QStringLiteral("utilities");
    }
    return QStringLiteral("other");
}

QString dataDirectory()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)
        + QStringLiteral("/macosdock");
}

QString safeStorageName(const QString &name)
{
    static const QRegularExpression allowed(QStringLiteral("^[A-Za-z0-9._-]{1,64}$"));
    return allowed.match(name).hasMatch() && !name.startsWith(QLatin1Char('.'))
        ? name : QString();
}

QString withTilde(const QString &path)
{
    const QString home = QDir::homePath();
    if (path == home) {
        return QStringLiteral("~");
    }
    if (path.startsWith(home + QLatin1Char('/'))) {
        return QStringLiteral("~") + path.mid(home.size());
    }
    return path;
}

QVariantMap fileEntry(const QString &path, bool isDirectory, qint64 modifiedMs)
{
    static thread_local QMimeDatabase mimeDatabase;
    const QFileInfo info(path);
    QString icon = QStringLiteral("unknown");
    QString kind;
    if (isDirectory) {
        icon = QStringLiteral("inode-directory");
        kind = QStringLiteral("inode/directory");
    } else {
        const QMimeType mime = mimeDatabase.mimeTypeForFile(path, QMimeDatabase::MatchExtension);
        if (mime.isValid()) {
            icon = mime.iconName();
            kind = mime.comment();
        }
    }
    QVariantMap entry;
    entry.insert(QStringLiteral("name"), info.fileName());
    entry.insert(QStringLiteral("path"), path);
    entry.insert(QStringLiteral("directory"), withTilde(info.absolutePath()));
    entry.insert(QStringLiteral("isDir"), isDirectory);
    entry.insert(QStringLiteral("icon"), icon);
    entry.insert(QStringLiteral("kind"), kind);
    entry.insert(QStringLiteral("modified"), modifiedMs);
    return entry;
}

// Minuscules sans accents : « Été » et « ete » se trouvent l'un l'autre.
QString foldName(const QString &name)
{
    bool plain = true;
    for (const QChar character : name) {
        if (character.unicode() >= 0x80) {
            plain = false;
            break;
        }
    }
    if (plain) {
        return name.toLower();
    }
    const QString decomposed = name.normalized(QString::NormalizationForm_D);
    QString folded;
    folded.reserve(decomposed.size());
    for (const QChar character : decomposed) {
        if (!character.isMark()) {
            folded.append(character.toLower());
        }
    }
    return folded;
}

// Parcours du dossier personnel, en largeur (les dossiers proches de la racine
// d'abord) : garde le nom de chaque fichier ou dossier non caché. Limité en
// profondeur, en nombre d'entrées et en temps. Tourne en arrière-plan.
std::shared_ptr<const FileIndexData> buildFileIndex(const QString &root)
{
    static const QSet<QString> skipped = {
        QStringLiteral("node_modules"), QStringLiteral("__pycache__"),
        QStringLiteral("venv"), QStringLiteral("target"), QStringLiteral("snap"),
        QStringLiteral("Steam"), QStringLiteral("proc"),
        QStringLiteral("site-packages"), QStringLiteral("dist-packages"),
    };
    constexpr int maxDepth = 9;
    constexpr std::size_t maxEntries = 300000;
    constexpr qint64 maxMilliseconds = 20000;

    auto data = std::make_shared<FileIndexData>();
    data->dirs.append(root);

    QElapsedTimer timer;
    timer.start();
    // File d'attente des dossiers à lire : (indice dans dirs, profondeur).
    QList<QPair<int, int>> queue;
    queue.append(QPair<int, int>(0, 0));
    bool full = false;
    for (int head = 0; head < queue.size() && !full; ++head) {
        const int directoryIndex = queue.at(head).first;
        const int depth = queue.at(head).second;
        const QString directory = data->dirs.at(directoryIndex);
        QDirIterator iterator(directory,
                              QDir::AllEntries | QDir::NoDotAndDotDot | QDir::NoSymLinks);
        while (iterator.hasNext()) {
            iterator.next();
            if (data->entries.size() >= maxEntries
                || ((data->entries.size() & 1023) == 0 && timer.elapsed() > maxMilliseconds)) {
                full = true;
                break;
            }
            const QFileInfo info = iterator.fileInfo();
            const QString name = info.fileName();
            const bool isDirectory = info.isDir();

            FileIndexEntry entry;
            entry.name = name;
            const QString folded = foldName(name);
            // Nom déjà en minuscules sans accents : une seule copie en mémoire.
            entry.folded = folded == name ? name : folded;
            entry.dir = directoryIndex;
            entry.depth = depth;
            entry.isDirectory = isDirectory;
            data->entries.push_back(std::move(entry));

            if (isDirectory && depth < maxDepth && !skipped.contains(name)) {
                data->dirs.append(info.absoluteFilePath());
                queue.append(QPair<int, int>(static_cast<int>(data->dirs.size()) - 1, depth + 1));
            }
        }
    }
    data->entries.shrink_to_fit();
    data->builtAt = QDateTime::currentMSecsSinceEpoch();
    return data;
}

// Recherche dans l'index : éléments dont le nom contient tous les mots saisis
// (sans tenir compte des majuscules ni des accents), les meilleurs d'abord :
// nom qui commence par le premier mot, puis mot entier, puis le reste ; à
// égalité, le plus proche de la racine, le plus court, l'ordre alphabétique.
// S'arrête dès que la recherche est remplacée par une plus récente.
QVariantList searchFileIndex(const FileIndexData &index, const QStringList &tokens,
                             const std::shared_ptr<std::atomic<int>> &generation, int myGeneration)
{
    struct Hit
    {
        int entry;
        int rank;
    };

    const QString first = tokens.first();
    const QString afterSpace = QLatin1Char(' ') + first;
    const QString afterUnderscore = QLatin1Char('_') + first;
    const QString afterDash = QLatin1Char('-') + first;
    const QString afterDot = QLatin1Char('.') + first;

    std::vector<Hit> hits;
    const std::size_t count = index.entries.size();
    for (std::size_t i = 0; i < count; ++i) {
        if ((i & 4095) == 0 && generation->load() != myGeneration) {
            return {};
        }
        const FileIndexEntry &entry = index.entries[i];
        bool matches = true;
        for (const QString &token : tokens) {
            if (!entry.folded.contains(token)) {
                matches = false;
                break;
            }
        }
        if (!matches) {
            continue;
        }
        int rank = 2;
        if (entry.folded.startsWith(first)) {
            rank = 0;
        } else if (entry.folded.contains(afterSpace) || entry.folded.contains(afterUnderscore)
                   || entry.folded.contains(afterDash) || entry.folded.contains(afterDot)) {
            rank = 1;
        }
        hits.push_back({static_cast<int>(i), rank});
    }

    const auto better = [&index](const Hit &a, const Hit &b) {
        if (a.rank != b.rank) {
            return a.rank < b.rank;
        }
        const FileIndexEntry &x = index.entries[static_cast<std::size_t>(a.entry)];
        const FileIndexEntry &y = index.entries[static_cast<std::size_t>(b.entry)];
        if (x.depth != y.depth) {
            return x.depth < y.depth;
        }
        if (x.folded.size() != y.folded.size()) {
            return x.folded.size() < y.folded.size();
        }
        if (x.folded != y.folded) {
            return x.folded < y.folded;
        }
        return a.entry < b.entry;
    };
    // Quelques candidats de plus que les 40 affichés : certains ont pu être
    // supprimés depuis la construction de l'index.
    const std::size_t keep = std::min<std::size_t>(hits.size(), 80);
    std::partial_sort(hits.begin(), hits.begin() + static_cast<std::ptrdiff_t>(keep), hits.end(),
                      better);

    QVariantList results;
    for (std::size_t i = 0; i < keep && results.size() < 40; ++i) {
        const FileIndexEntry &entry = index.entries[static_cast<std::size_t>(hits[i].entry)];
        const QString path = index.dirs.at(entry.dir) + QLatin1Char('/') + entry.name;
        const QFileInfo info(path);
        if (!info.exists()) {
            continue;
        }
        results.append(fileEntry(path, info.isDir(), info.lastModified().toMSecsSinceEpoch()));
    }
    return results;
}

// Dossier des captures d'écran : celui que Spectacle a enregistré dans ses
// réglages (le nom de la clé change selon les versions), sinon le dossier
// « Screenshots » des images (ou sa traduction, s'il existe déjà), créé au besoin.
QString screenshotsFolder()
{
    const QString home = QDir::homePath();
    const QString configPath =
        QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
        + QStringLiteral("/spectaclerc");
    if (QFileInfo::exists(configPath)) {
        QSettings settings(configPath, QSettings::IniFormat);
        const QStringList keys = {
            QStringLiteral("ImageSave/imageSaveLocation"),
            QStringLiteral("Save/defaultSaveLocation"),
            QStringLiteral("General/defaultSaveLocation"),
            QStringLiteral("General/imageSaveLocation"),
        };
        for (const QString &key : keys) {
            QString value = settings.value(key).toStringList().join(QLatin1Char(',')).trimmed();
            if (value.startsWith(QLatin1String("file:"))) {
                value = QUrl(value).toLocalFile();
            } else if (value.startsWith(QLatin1String("~/"))) {
                value = home + value.mid(1);
            }
            if (value.isEmpty()) {
                continue;
            }
            if (QFileInfo(value).isDir()) {
                return value;
            }
            // Dossier choisi mais pas encore créé (jamais d'un modèle de nom de fichier).
            if (!value.contains(QLatin1Char('%')) && QDir().mkpath(value)) {
                return value;
            }
        }
    }

    const QString pictures = QStandardPaths::writableLocation(QStandardPaths::PicturesLocation);
    if (pictures.isEmpty()) {
        return QString();
    }
    const QStringList names = {
        QStringLiteral("Screenshots"),
        QStringLiteral("Captures d’écran"),
        QStringLiteral("Captures d'écran"),
        QStringLiteral("Capturas de pantalla"),
        QStringLiteral("Bildschirmfotos"),
    };
    for (const QString &name : names) {
        const QString candidate = pictures + QLatin1Char('/') + name;
        if (QFileInfo(candidate).isDir()) {
            return candidate;
        }
    }
    const QString created = pictures + QStringLiteral("/Screenshots");
    return QDir().mkpath(created) ? created : QString();
}

// Copie une capture dans le dossier des captures d'écran, avec un nom du même
// style que celui de Spectacle (Screenshot_20261203_004512.png).
void copyToScreenshotsFolder(const QString &imagePath)
{
    const QString folder = screenshotsFolder();
    if (folder.isEmpty()) {
        return;
    }
    const QString base = QStringLiteral("Screenshot_")
        + QDateTime::currentDateTime().toString(QStringLiteral("yyyyMMdd_HHmmss"));
    QString target = folder + QLatin1Char('/') + base + QStringLiteral(".png");
    for (int n = 1; QFileInfo::exists(target) && n < 100; ++n) {
        target = folder + QLatin1Char('/') + base + QLatin1Char('_') + QString::number(n)
            + QStringLiteral(".png");
    }
    QFile::copy(imagePath, target);
}
}

// --- Services D-Bus ---------------------------------------------------------

SpotlightDBusService::SpotlightDBusService(SpotlightBackend *backend)
    : QObject(backend)
    , m_backend(backend)
{
}

void SpotlightDBusService::toggle()
{
    m_backend->emitToggle();
}

void SpotlightDBusService::show()
{
    m_backend->emitShow();
}

void SpotlightDBusService::hide()
{
    m_backend->emitHide();
}

void SpotlightDBusService::query(const QString &text)
{
    m_backend->emitQuery(text);
}

void SpotlightDBusService::openAssistant()
{
    m_backend->emitOpenAssistant();
}

void SpotlightDBusService::screenshot()
{
    m_backend->emitScreenshot();
}

KRunnerCompatService::KRunnerCompatService(SpotlightBackend *backend)
    : QObject(backend)
    , m_backend(backend)
{
}

void KRunnerCompatService::display()
{
    m_backend->emitShow();
}

void KRunnerCompatService::toggleDisplay()
{
    m_backend->emitToggle();
}

void KRunnerCompatService::displayWithClipboardContents()
{
    if (QGuiApplication::clipboard()) {
        m_backend->emitQuery(QGuiApplication::clipboard()->text());
    } else {
        m_backend->emitShow();
    }
}

void KRunnerCompatService::query(const QString &term)
{
    m_backend->emitQuery(term);
}

void KRunnerCompatService::queryClipboard()
{
    displayWithClipboardContents();
}

void KRunnerCompatService::querySingleRunner(const QString &runnerId, const QString &term)
{
    Q_UNUSED(runnerId)
    m_backend->emitQuery(term);
}

void KRunnerCompatService::displaySingleRunner(const QString &runnerId)
{
    Q_UNUSED(runnerId)
    m_backend->emitShow();
}

void KRunnerCompatService::showTaskManager()
{
    QProcess::startDetached(QStringLiteral("plasma-systemmonitor"), {});
}

void KRunnerCompatService::showSystemActivity()
{
    QProcess::startDetached(QStringLiteral("plasma-systemmonitor"), {});
}

void KRunnerCompatService::clearHistory()
{
}

KRunnerApplicationService::KRunnerApplicationService(SpotlightBackend *backend)
    : QObject(backend)
    , m_backend(backend)
{
}

void KRunnerApplicationService::Activate(const QVariantMap &platformData)
{
    Q_UNUSED(platformData)
    m_backend->emitToggle();
}

void KRunnerApplicationService::Open(const QStringList &uris, const QVariantMap &platformData)
{
    Q_UNUSED(uris)
    Q_UNUSED(platformData)
    m_backend->emitShow();
}

void KRunnerApplicationService::ActivateAction(const QString &actionName,
                                               const QVariantList &parameter,
                                               const QVariantMap &platformData)
{
    Q_UNUSED(actionName)
    Q_UNUSED(parameter)
    Q_UNUSED(platformData)
    m_backend->emitShow();
}

// --- SpotlightBackend -------------------------------------------------------

SpotlightBackend::SpotlightBackend(QObject *parent)
    : QObject(parent)
    , m_fileGeneration(std::make_shared<std::atomic<int>>(0))
{
    m_ownService = new SpotlightDBusService(this);
    m_krunnerService = new KRunnerCompatService(this);
    m_applicationService = new KRunnerApplicationService(this);

    // Si un autre exemplaire du Dock (autre écran) possède déjà les noms, on
    // réessaie de temps en temps : il prend le relais quand l'autre disparaît.
    m_retryTimer.setInterval(4000);
    connect(&m_retryTimer, &QTimer::timeout, this, &SpotlightBackend::updateDBusRegistration);
    m_retryTimer.start();
    QTimer::singleShot(0, this, &SpotlightBackend::updateDBusRegistration);

    // Réglages « Liquid Glass » de l'application Réglages : lus au démarrage, puis
    // relus à la demande (tant que le Spotlight ou Siri IA est à l'écran).
    reloadAppearanceSettings(true);

    // L'index des fichiers est libéré après 5 minutes sans recherche.
    m_fileIndexIdleTimer.setSingleShot(true);
    m_fileIndexIdleTimer.setInterval(5 * 60 * 1000);
    connect(&m_fileIndexIdleTimer, &QTimer::timeout, this, [this]() {
        if (!m_fileIndexBuilding) {
            m_fileIndex.reset();
#ifdef __GLIBC__
            // Rend au système la mémoire des centaines de milliers de noms.
            malloc_trim(0);
#endif
        }
    });
}

SpotlightBackend::~SpotlightBackend()
{
    m_fileGeneration->fetch_add(1);
    QDBusConnection bus = QDBusConnection::sessionBus();
    if (m_krunnerRegistered) {
        bus.unregisterObject(QStringLiteral("/App"));
        bus.unregisterObject(QStringLiteral("/org/kde/krunner"));
        bus.unregisterService(krunnerServiceName);
    }
    if (m_ownRegistered) {
        bus.unregisterObject(QStringLiteral("/Spotlight"));
        bus.unregisterService(ownServiceName);
    }
}

bool SpotlightBackend::dbusActive() const
{
    return m_ownRegistered;
}

bool SpotlightBackend::replaceLauncher() const
{
    return m_replaceLauncher;
}

QVariantMap SpotlightBackend::appearanceSettings() const
{
    return m_appearance;
}

void SpotlightBackend::refreshAppearanceSettings()
{
    reloadAppearanceSettings(false);
}

void SpotlightBackend::reloadAppearanceSettings(bool force)
{
    const QString path = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
        + QStringLiteral("/macsettings/dock/settings.json");
    const QFileInfo info(path);
    const QDateTime stamp = info.exists() ? info.lastModified() : QDateTime();
    const qint64 size = info.exists() ? info.size() : -1;
    if (!force && stamp == m_appearanceStamp && size == m_appearanceSize) {
        return;
    }
    m_appearanceStamp = stamp;
    m_appearanceSize = size;

    QVariantMap values;
    QFile file(path);
    if (file.open(QIODevice::ReadOnly)) {
        QJsonParseError error;
        const QJsonDocument document = QJsonDocument::fromJson(file.readAll(), &error);
        if (error.error == QJsonParseError::NoError && document.isObject()) {
            const QJsonObject object = document.object();
            const QStringList keys = {QStringLiteral("glassUi"), QStringLiteral("glassBlur")};
            for (const QString &key : keys) {
                const QJsonValue value = object.value(key);
                if (value.isDouble()) {
                    values.insert(key, value.toDouble());
                }
            }
        }
    }
    if (values != m_appearance) {
        m_appearance = values;
        Q_EMIT appearanceSettingsChanged();
    }
}

void SpotlightBackend::setReplaceLauncher(bool replace)
{
    if (m_replaceLauncher == replace) {
        return;
    }
    m_replaceLauncher = replace;
    updateDBusRegistration();
    Q_EMIT replaceLauncherChanged();
}

void SpotlightBackend::registerOwnService()
{
    QDBusConnection bus = QDBusConnection::sessionBus();
    if (!bus.isConnected()) {
        return;
    }
    if (bus.registerService(ownServiceName)) {
        bus.registerObject(QStringLiteral("/Spotlight"), m_ownService,
                           QDBusConnection::ExportScriptableSlots);
        m_ownRegistered = true;
        Q_EMIT dbusActiveChanged();
    }
}

void SpotlightBackend::registerKRunnerService()
{
    QDBusConnection bus = QDBusConnection::sessionBus();
    if (!bus.isConnected()) {
        return;
    }
    if (bus.registerService(krunnerServiceName)) {
        bus.registerObject(QStringLiteral("/App"), m_krunnerService,
                           QDBusConnection::ExportScriptableSlots);
        bus.registerObject(QStringLiteral("/org/kde/krunner"), m_applicationService,
                           QDBusConnection::ExportScriptableSlots);
        m_krunnerRegistered = true;
    }
}

void SpotlightBackend::releaseKRunnerService()
{
    if (!m_krunnerRegistered) {
        return;
    }
    QDBusConnection bus = QDBusConnection::sessionBus();
    bus.unregisterObject(QStringLiteral("/App"));
    bus.unregisterObject(QStringLiteral("/org/kde/krunner"));
    bus.unregisterService(krunnerServiceName);
    m_krunnerRegistered = false;
}

void SpotlightBackend::updateDBusRegistration()
{
    if (!m_ownRegistered) {
        registerOwnService();
    }
    if (m_replaceLauncher) {
        if (m_ownRegistered && !m_krunnerRegistered) {
            registerKRunnerService();
        }
    } else {
        releaseKRunnerService();
    }
    // Tout ce qui est voulu est obtenu : plus rien à réessayer, la minuterie ne
    // réveille plus plasmashell toutes les 4 s.
    if (m_ownRegistered && (!m_replaceLauncher || m_krunnerRegistered)) {
        m_retryTimer.stop();
    } else if (!m_retryTimer.isActive()) {
        m_retryTimer.start();
    }
}

void SpotlightBackend::emitToggle()
{
    Q_EMIT toggleRequested();
}

void SpotlightBackend::emitShow()
{
    Q_EMIT showRequested();
}

void SpotlightBackend::emitHide()
{
    Q_EMIT hideRequested();
}

void SpotlightBackend::emitQuery(const QString &text)
{
    Q_EMIT queryRequested(text);
}

void SpotlightBackend::emitOpenAssistant()
{
    Q_EMIT assistantRequested();
}

void SpotlightBackend::emitScreenshot()
{
    Q_EMIT screenshotRequested();
}

// --- Applications -----------------------------------------------------------

QVariantList SpotlightBackend::applications() const
{
    const KService::List services = KApplicationTrader::query([](const KService::Ptr &service) {
        return service->isApplication() && !service->noDisplay() && !service->exec().isEmpty();
    });

    QSet<QString> seen;
    QVariantList result;
    for (const KService::Ptr &service : services) {
        const QString id = service->storageId();
        // Le lanceur « Spotlight » du Dock n'a rien à faire dans sa propre
        // grille ; « Siri IA », lui, y figure comme les autres applications.
        if (id.isEmpty() || id == QLatin1String("macosdock-spotlight.desktop")
            || seen.contains(id)) {
            continue;
        }
        seen.insert(id);
        QVariantMap entry;
        entry.insert(QStringLiteral("name"), service->name());
        entry.insert(QStringLiteral("genericName"), service->genericName());
        entry.insert(QStringLiteral("comment"), service->comment());
        entry.insert(QStringLiteral("icon"), service->icon());
        entry.insert(QStringLiteral("desktopId"), id);
        entry.insert(QStringLiteral("category"), spotlightCategory(service->categories()));
        entry.insert(QStringLiteral("keywords"), service->keywords().join(QLatin1Char(' ')));
        result.append(entry);
    }

    QCollator collator(QLocale::system());
    collator.setCaseSensitivity(Qt::CaseInsensitive);
    std::sort(result.begin(), result.end(), [&collator](const QVariant &a, const QVariant &b) {
        return collator.compare(a.toMap().value(QStringLiteral("name")).toString(),
                                b.toMap().value(QStringLiteral("name")).toString()) < 0;
    });
    return result;
}

bool SpotlightBackend::launchApplication(const QString &desktopId)
{
    const KService::Ptr service = KService::serviceByStorageId(desktopId);
    if (!service) {
        return false;
    }
    auto *job = new KIO::ApplicationLauncherJob(service);
    job->start();
    return true;
}

bool SpotlightBackend::showApplicationLocation(const QString &desktopId)
{
    const KService::Ptr service = KService::serviceByStorageId(desktopId);
    if (!service || service->entryPath().isEmpty()) {
        return false;
    }
    revealPath(service->entryPath());
    return true;
}

// --- Fichiers ---------------------------------------------------------------

void SpotlightBackend::trimMemory()
{
#ifdef __GLIBC__
    malloc_trim(0);
#endif
}

void SpotlightBackend::prepareFileIndex(int maxAgeSeconds)
{
    // L'index reste en mémoire tant que le Spotlight sert ; il est libéré après
    // un long moment sans utilisation.
    m_fileIndexIdleTimer.start();
    if (m_fileIndexBuilding) {
        return;
    }
    if (m_fileIndex
        && QDateTime::currentMSecsSinceEpoch() - m_fileIndex->builtAt
            < static_cast<qint64>(maxAgeSeconds) * 1000) {
        return;
    }
    m_fileIndexBuilding = true;
    const QPointer<SpotlightBackend> self(this);
    const QString home = QDir::homePath();
    auto future = QtConcurrent::run([self, home]() {
        const std::shared_ptr<const FileIndexData> built = buildFileIndex(home);
        // L'application sert de contexte : « self » n'est testé que sur le fil
        // principal, même si le Dock a été retiré pendant l'indexation.
        QMetaObject::invokeMethod(
            QCoreApplication::instance(),
            [self, built]() {
                if (!self) {
                    return;
                }
                self->m_fileIndex = built;
                self->m_fileIndexBuilding = false;
                // Une recherche attendait la première construction : elle part maintenant.
                if (!self->m_pendingFileQuery.isEmpty()) {
                    const QString waiting = self->m_pendingFileQuery;
                    self->m_pendingFileQuery.clear();
                    self->searchFiles(waiting);
                }
            },
            Qt::QueuedConnection);
    });
    Q_UNUSED(future)
}

void SpotlightBackend::searchFiles(const QString &query)
{
    const QString shown = query.trimmed();
    const int generation = m_fileGeneration->fetch_add(1) + 1;
    m_pendingFileQuery.clear();
    if (shown.size() < 2) {
        Q_EMIT filesFound(shown, QVariantList());
        return;
    }
    QStringList tokens;
    const QStringList words = shown.split(QRegularExpression(QStringLiteral("\\s+")),
                                          Qt::SkipEmptyParts);
    for (const QString &word : words) {
        tokens.append(foldName(word));
    }
    if (tokens.isEmpty()) {
        Q_EMIT filesFound(shown, QVariantList());
        return;
    }

    // L'index sert tout de suite ; s'il a plus de 5 minutes, il est refait en
    // arrière-plan pour la recherche suivante.
    prepareFileIndex(300);
    const std::shared_ptr<const FileIndexData> index = m_fileIndex;
    if (!index) {
        // Première construction en cours : la recherche part dès qu'elle est finie.
        m_pendingFileQuery = shown;
        return;
    }

    const QPointer<SpotlightBackend> self(this);
    const std::shared_ptr<std::atomic<int>> counter = m_fileGeneration;
    auto future = QtConcurrent::run([self, counter, generation, tokens, index, shown]() {
        const QVariantList results = searchFileIndex(*index, tokens, counter, generation);
        if (counter->load() != generation) {
            return;
        }
        QMetaObject::invokeMethod(
            QCoreApplication::instance(),
            [self, counter, generation, shown, results]() {
                if (self && counter->load() == generation) {
                    Q_EMIT self->filesFound(shown, results);
                }
            },
            Qt::QueuedConnection);
    });
    Q_UNUSED(future)
}

void SpotlightBackend::cancelFileSearch()
{
    m_fileGeneration->fetch_add(1);
    m_pendingFileQuery.clear();
}

QVariantList SpotlightBackend::recentFiles(int limit) const
{
    const QString path = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)
        + QStringLiteral("/recently-used.xbel");
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        return {};
    }

    struct Recent
    {
        QString path;
        qint64 modified;
    };
    QList<Recent> recents;
    QXmlStreamReader reader(&file);
    while (!reader.atEnd()) {
        reader.readNext();
        if (!reader.isStartElement() || reader.name() != QLatin1String("bookmark")) {
            continue;
        }
        const QUrl url(reader.attributes().value(QStringLiteral("href")).toString());
        if (!url.isLocalFile()) {
            continue;
        }
        const QString local = url.toLocalFile();
        const QFileInfo info(local);
        if (!info.exists()) {
            continue;
        }
        QDateTime stamp = QDateTime::fromString(
            reader.attributes().value(QStringLiteral("modified")).toString(), Qt::ISODate);
        if (!stamp.isValid()) {
            stamp = info.lastModified();
        }
        recents.append({local, stamp.toMSecsSinceEpoch()});
    }
    std::sort(recents.begin(), recents.end(),
              [](const Recent &a, const Recent &b) { return a.modified > b.modified; });

    QVariantList result;
    QSet<QString> seen;
    for (const Recent &recent : std::as_const(recents)) {
        if (result.size() >= qMax(1, limit)) {
            break;
        }
        if (seen.contains(recent.path)) {
            continue;
        }
        seen.insert(recent.path);
        result.append(fileEntry(recent.path, QFileInfo(recent.path).isDir(), recent.modified));
    }
    return result;
}

bool SpotlightBackend::openPath(const QString &path)
{
    return QDesktopServices::openUrl(QUrl::fromLocalFile(path));
}

void SpotlightBackend::revealPath(const QString &path)
{
    // « Afficher dans le dossier » : le gestionnaire de fichiers sélectionne
    // l'élément (org.freedesktop.FileManager1), sinon on ouvre son dossier.
    QDBusMessage message = QDBusMessage::createMethodCall(
        QStringLiteral("org.freedesktop.FileManager1"), QStringLiteral("/org/freedesktop/FileManager1"),
        QStringLiteral("org.freedesktop.FileManager1"), QStringLiteral("ShowItems"));
    message << QStringList{QUrl::fromLocalFile(path).toString()} << QString();
    auto *watcher = new QDBusPendingCallWatcher(
        QDBusConnection::sessionBus().asyncCall(message, 2000), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [path](QDBusPendingCallWatcher *call) {
        const QDBusPendingReply<> reply = *call;
        if (reply.isError()) {
            QDesktopServices::openUrl(QUrl::fromLocalFile(QFileInfo(path).absolutePath()));
        }
        call->deleteLater();
    });
}

QString SpotlightBackend::homePath() const
{
    return QDir::homePath();
}

// --- Presse-papiers ---------------------------------------------------------

void SpotlightBackend::requestClipboardHistory()
{
    // Ce que contient le presse-papiers à l'instant fait partie de l'historique
    // de secours (utilisé seulement si Klipper reste introuvable).
    rememberClipboardText();
    queryClipboardHistory(0);
}

void SpotlightBackend::rememberClipboardText()
{
    QClipboard *clipboard = QGuiApplication::clipboard();
    const QMimeData *mime = clipboard ? clipboard->mimeData() : nullptr;
    if (!mime || !mime->hasText()) {
        return;
    }
    const QString text = mime->text();
    if (text.trimmed().isEmpty() || text.size() > 20000) {
        return;
    }
    m_localClipboard.removeAll(text);
    m_localClipboard.prepend(text);
    while (m_localClipboard.size() > 40) {
        m_localClipboard.removeLast();
    }
}

void SpotlightBackend::queryClipboardHistory(int attempt)
{
    // Klipper (org.kde.klipper) tient l'historique. S'il ne tourne pas, on le
    // démarre (au plus une fois par demi-minute) et on réessaie pendant
    // quelques secondes avant de se rabattre sur l'historique de secours.
    QDBusConnectionInterface *busInterface = QDBusConnection::sessionBus().interface();
    const bool running = busInterface
        && busInterface->isServiceRegistered(QStringLiteral("org.kde.klipper")).value();
    if (!running) {
        const qint64 now = QDateTime::currentMSecsSinceEpoch();
        if (attempt == 0 && now - m_klipperLaunchedAt > 30000) {
            m_klipperLaunchedAt = now;
            QProcess::startDetached(QStringLiteral("klipper"), {});
        }
        if (attempt < 14) {
            QTimer::singleShot(250, this, [this, attempt]() { queryClipboardHistory(attempt + 1); });
            return;
        }
        Q_EMIT clipboardHistoryReady(m_localClipboard, !m_localClipboard.isEmpty());
        return;
    }

    const QDBusMessage message = QDBusMessage::createMethodCall(
        QStringLiteral("org.kde.klipper"), QStringLiteral("/klipper"),
        QStringLiteral("org.kde.klipper.klipper"), QStringLiteral("getClipboardHistoryMenu"));
    auto *watcher = new QDBusPendingCallWatcher(
        QDBusConnection::sessionBus().asyncCall(message, 2500), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this,
            [this, attempt](QDBusPendingCallWatcher *call) {
                const QDBusPendingReply<QStringList> reply = *call;
                if (!reply.isError()) {
                    Q_EMIT clipboardHistoryReady(reply.value(), true);
                } else if (attempt < 2) {
                    // Klipper vient de démarrer ou est occupé : un deuxième essai.
                    QTimer::singleShot(400, this,
                                       [this, attempt]() { queryClipboardHistory(attempt + 1); });
                } else {
                    Q_EMIT clipboardHistoryReady(m_localClipboard, !m_localClipboard.isEmpty());
                }
                call->deleteLater();
            });
}

void SpotlightBackend::setClipboardText(const QString &text)
{
    m_localClipboard.removeAll(text);
    m_localClipboard.prepend(text);
    while (m_localClipboard.size() > 40) {
        m_localClipboard.removeLast();
    }
    QDBusMessage message = QDBusMessage::createMethodCall(
        QStringLiteral("org.kde.klipper"), QStringLiteral("/klipper"),
        QStringLiteral("org.kde.klipper.klipper"), QStringLiteral("setClipboardContents"));
    message << text;
    auto *watcher = new QDBusPendingCallWatcher(
        QDBusConnection::sessionBus().asyncCall(message, 1500), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this,
            [text](QDBusPendingCallWatcher *call) {
                const QDBusPendingReply<> reply = *call;
                if (reply.isError() && QGuiApplication::clipboard()) {
                    QGuiApplication::clipboard()->setText(text);
                }
                call->deleteLater();
            });
}

// --- Pièces jointes collées (Ctrl+V) -----------------------------------------

QVariantMap SpotlightBackend::clipboardAttachments()
{
    QVariantMap result;
    result.insert(QStringLiteral("kind"), QStringLiteral("none"));

    QClipboard *clipboard = QGuiApplication::clipboard();
    const QMimeData *mime = clipboard ? clipboard->mimeData() : nullptr;
    if (!mime) {
        return result;
    }

    // Fichiers ou dossiers copiés dans un gestionnaire de fichiers.
    if (mime->hasUrls()) {
        QVariantList items;
        const QList<QUrl> urls = mime->urls();
        for (const QUrl &url : urls) {
            if (!url.isLocalFile()) {
                continue;
            }
            const QFileInfo info(url.toLocalFile());
            if (!info.exists()) {
                continue;
            }
            QVariantMap item;
            item.insert(QStringLiteral("path"), info.absoluteFilePath());
            item.insert(QStringLiteral("isDir"), info.isDir());
            items.append(item);
            if (items.size() >= 16) {
                break;
            }
        }
        if (!items.isEmpty()) {
            result.insert(QStringLiteral("kind"), QStringLiteral("files"));
            result.insert(QStringLiteral("items"), items);
            return result;
        }
    }

    // Image (capture d'écran, « copier l'image » d'un navigateur…). Quand du
    // texte accompagne l'image (cellules d'un tableur, par exemple), c'est le
    // texte que l'utilisateur veut coller : sauf si ce texte n'est qu'une adresse
    // web, ce qui est le cas d'un « copier l'image » de navigateur.
    if (mime->hasImage()) {
        const QString text = mime->hasText() ? mime->text().trimmed() : QString();
        const bool onlyAddress = !text.contains(QLatin1Char('\n'))
            && (text.startsWith(QLatin1String("http://")) || text.startsWith(QLatin1String("https://")));
        if (text.isEmpty() || onlyAddress) {
            const QImage image = qvariant_cast<QImage>(mime->imageData());
            const QString folder = dataDirectory() + QStringLiteral("/pasted");
            if (!image.isNull() && QDir().mkpath(folder)) {
                // Les images collées de plus de 60 jours sont supprimées.
                const QFileInfoList old = QDir(folder).entryInfoList(QDir::Files);
                const QDateTime limit = QDateTime::currentDateTime().addDays(-60);
                for (const QFileInfo &file : old) {
                    if (file.lastModified() < limit) {
                        QFile::remove(file.absoluteFilePath());
                    }
                }
                const QString path = folder + QStringLiteral("/image-")
                    + QDateTime::currentDateTime().toString(QStringLiteral("yyyyMMdd-HHmmss-zzz"))
                    + QStringLiteral(".png");
                if (image.save(path, "PNG")) {
                    result.insert(QStringLiteral("kind"), QStringLiteral("image"));
                    result.insert(QStringLiteral("path"), path);
                    return result;
                }
            }
        }
    }

    // Du texte seul : le champ de saisie le colle lui-même.
    if (mime->hasText()) {
        result.insert(QStringLiteral("kind"), QStringLiteral("text"));
    }
    return result;
}

QVariantMap SpotlightBackend::encodeImage(const QString &path, int maxEdge) const
{
    QVariantMap result;
    maxEdge = qBound(256, maxEdge, 4096);

    QImageReader reader(path);
    reader.setAutoTransform(true);
    const QSize original = reader.size();
    if (original.isValid() && qMax(original.width(), original.height()) > maxEdge) {
        QSize scaled = original;
        scaled.scale(maxEdge, maxEdge, Qt::KeepAspectRatio);
        reader.setScaledSize(scaled);
    }
    QImage image = reader.read();
    if (image.isNull()) {
        return result;
    }
    if (qMax(image.width(), image.height()) > maxEdge) {
        image = image.scaled(maxEdge, maxEdge, Qt::KeepAspectRatio, Qt::SmoothTransformation);
    }
    // JPEG n'a pas de transparence : une image transparente est posée sur du blanc.
    if (image.hasAlphaChannel()) {
        QImage flat(image.size(), QImage::Format_RGB32);
        flat.fill(Qt::white);
        QPainter painter(&flat);
        painter.drawImage(0, 0, image);
        painter.end();
        image = flat;
    }

    // Les API refusent les images trop lourdes : on réduit jusqu'à tenir dans 3,5 Mo.
    const qsizetype limit = 3500 * 1024;
    QByteArray bytes;
    QString format = QStringLiteral("image/jpeg");
    for (int attempt = 0; attempt < 4; ++attempt) {
        bytes.clear();
        QBuffer buffer(&bytes);
        buffer.open(QIODevice::WriteOnly);
        bool saved = image.save(&buffer, "JPEG", 86);
        if (!saved) {
            // Pas de greffon JPEG : PNG.
            bytes.clear();
            QBuffer pngBuffer(&bytes);
            pngBuffer.open(QIODevice::WriteOnly);
            saved = image.save(&pngBuffer, "PNG");
            format = QStringLiteral("image/png");
        }
        if (!saved) {
            return result;
        }
        if (bytes.size() <= limit) {
            break;
        }
        image = image.scaled(image.width() * 3 / 4, image.height() * 3 / 4, Qt::KeepAspectRatio,
                             Qt::SmoothTransformation);
    }
    if (bytes.size() > limit) {
        return result;
    }

    result.insert(QStringLiteral("mime"), format);
    result.insert(QStringLiteral("data"), QString::fromLatin1(bytes.toBase64()));
    result.insert(QStringLiteral("width"), image.width());
    result.insert(QStringLiteral("height"), image.height());
    return result;
}

// --- Capture d'écran « Demander à Siri » --------------------------------------

QString SpotlightBackend::newCapturePath()
{
    discardCapture();
    const QString folder = dataDirectory() + QStringLiteral("/capture");
    QDir().mkpath(folder);
    // Un nom neuf à chaque capture : l'image affichée n'est jamais celle d'une
    // capture précédente restée dans le cache de QML.
    m_capturePath = folder + QStringLiteral("/capture-")
        + QDateTime::currentDateTime().toString(QStringLiteral("yyyyMMdd-HHmmss-zzz"))
        + QStringLiteral(".png");
    return m_capturePath;
}

QString SpotlightBackend::cropCapture(double x, double y, double w, double h)
{
    if (m_capturePath.isEmpty()) {
        return QString();
    }
    const QImage source(m_capturePath);
    if (source.isNull()) {
        discardCapture();
        return QString();
    }
    const double fx = qBound(0.0, x, 1.0);
    const double fy = qBound(0.0, y, 1.0);
    const double fw = qBound(0.0, w, 1.0 - fx);
    const double fh = qBound(0.0, h, 1.0 - fy);
    QRect rect(qRound(fx * source.width()), qRound(fy * source.height()),
               qRound(fw * source.width()), qRound(fh * source.height()));
    rect = rect.intersected(source.rect());
    if (rect.width() < 4 || rect.height() < 4) {
        discardCapture();
        return QString();
    }

    const QString folder = dataDirectory() + QStringLiteral("/pasted");
    QString result;
    if (QDir().mkpath(folder)) {
        const QString path = folder + QStringLiteral("/screenshot-")
            + QDateTime::currentDateTime().toString(QStringLiteral("yyyyMMdd-HHmmss-zzz"))
            + QStringLiteral(".png");
        if (source.copy(rect).save(path, "PNG")) {
            result = path;
            // La zone envoyée à l'assistant est aussi rangée dans le dossier des
            // captures d'écran, comme une capture ordinaire.
            copyToScreenshotsFolder(path);
        }
    }
    discardCapture();
    return result;
}

void SpotlightBackend::discardCapture()
{
    if (!m_capturePath.isEmpty()) {
        QFile::remove(m_capturePath);
        m_capturePath.clear();
    }
}

// --- Commandes --------------------------------------------------------------

QString SpotlightBackend::findExecutable(const QString &name) const
{
    QString found = QStandardPaths::findExecutable(name);
    if (!found.isEmpty()) {
        return found;
    }
    const QString home = QDir::homePath();
    const QStringList extra = {
        home + QStringLiteral("/.opencode/bin"),
        home + QStringLiteral("/.local/bin"),
        home + QStringLiteral("/.bun/bin"),
        home + QStringLiteral("/.npm-global/bin"),
        home + QStringLiteral("/.cargo/bin"),
        QStringLiteral("/usr/local/bin"),
        QStringLiteral("/home/linuxbrew/.linuxbrew/bin"),
        QStringLiteral("/opt/homebrew/bin"),
    };
    return QStandardPaths::findExecutable(name, extra);
}

int SpotlightBackend::runProcess(const QString &program, const QStringList &arguments,
                                 int timeoutMs)
{
    const int id = ++m_nextProcessId;
    auto *process = new QProcess(this);
    m_processes.insert(id, process);

    QProcessEnvironment environment = QProcessEnvironment::systemEnvironment();
    environment.insert(QStringLiteral("NO_COLOR"), QStringLiteral("1"));
    environment.insert(QStringLiteral("TERM"), QStringLiteral("dumb"));
    environment.insert(QStringLiteral("CI"), QStringLiteral("1"));
    // Le CLI se trouve parfois dans un dossier absent du PATH de plasmashell.
    const QString home = QDir::homePath();
    environment.insert(QStringLiteral("PATH"),
                       environment.value(QStringLiteral("PATH")) + QStringLiteral(":") + home
                           + QStringLiteral("/.opencode/bin:") + home
                           + QStringLiteral("/.local/bin:/usr/local/bin"));
    process->setProcessEnvironment(environment);
    // Dossier de travail vide et propre au Dock : l'assistant n'y voit rien.
    QDir().mkpath(dataDirectory() + QStringLiteral("/sandbox"));
    process->setWorkingDirectory(dataDirectory() + QStringLiteral("/sandbox"));
    process->setStandardInputFile(QProcess::nullDevice());

    auto timedOut = std::make_shared<bool>(false);
    auto *timer = new QTimer(process);
    timer->setSingleShot(true);
    connect(timer, &QTimer::timeout, process, [process, timedOut]() {
        *timedOut = true;
        process->kill();
    });

    auto finish = [this, id, process, timedOut](int exitCode, const QString &errorOverride) {
        if (!m_processes.contains(id)) {
            return;
        }
        m_processes.remove(id);
        const QString out = QString::fromUtf8(process->readAllStandardOutput());
        QString err = QString::fromUtf8(process->readAllStandardError());
        if (!errorOverride.isEmpty()) {
            err = errorOverride;
        }
        const bool wasTimeout = *timedOut;
        process->deleteLater();
        Q_EMIT processFinished(id, exitCode, out, err, wasTimeout);
    };

    connect(process, &QProcess::finished, this,
            [finish](int exitCode, QProcess::ExitStatus status) {
                finish(status == QProcess::NormalExit ? exitCode : -1, QString());
            });
    connect(process, &QProcess::errorOccurred, this,
            [finish, process](QProcess::ProcessError error) {
                if (error == QProcess::FailedToStart) {
                    finish(-1, process->errorString());
                }
            });

    process->start(program, arguments);
    timer->start(qMax(1000, timeoutMs));
    return id;
}

void SpotlightBackend::abortProcess(int id)
{
    QProcess *process = m_processes.value(id, nullptr);
    if (process) {
        process->kill();
    }
}

// --- Stockage ---------------------------------------------------------------

QString SpotlightBackend::loadText(const QString &name) const
{
    const QString safe = safeStorageName(name);
    if (safe.isEmpty()) {
        return QString();
    }
    QFile file(dataDirectory() + QLatin1Char('/') + safe);
    if (!file.open(QIODevice::ReadOnly)) {
        return QString();
    }
    return QString::fromUtf8(file.readAll());
}

bool SpotlightBackend::saveText(const QString &name, const QString &text)
{
    const QString safe = safeStorageName(name);
    if (safe.isEmpty() || !QDir().mkpath(dataDirectory())) {
        return false;
    }
    QSaveFile file(dataDirectory() + QLatin1Char('/') + safe);
    if (!file.open(QIODevice::WriteOnly)) {
        return false;
    }
    file.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner);
    file.write(text.toUtf8());
    return file.commit();
}

bool SpotlightBackend::applyToolIcon(const QString &tool, const QString &source)
{
    if (tool != QLatin1String("spotlight") && tool != QLatin1String("siri")) {
        return false;
    }
    const QString desktopPath = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)
        + QStringLiteral("/applications/macosdock-") + tool + QStringLiteral(".desktop");
    if (!QFileInfo::exists(desktopPath)) {
        return false;
    }

    // Anciennes copies d'icône personnalisée.
    const QString iconDir = dataDirectory() + QStringLiteral("/icons");
    QDir().mkpath(iconDir);
    const QStringList old = QDir(iconDir).entryList({tool + QStringLiteral(".*")}, QDir::Files);

    QString wanted = QStringLiteral("macosdock-") + tool;
    QString local = source.trimmed();
    if (local.startsWith(QLatin1String("file:"))) {
        local = QUrl(local).toLocalFile();
    }
    QString copied;
    if (!local.isEmpty()) {
        static const QSet<QString> allowed{QStringLiteral("png"), QStringLiteral("svg"),
            QStringLiteral("svgz"), QStringLiteral("jpg"), QStringLiteral("jpeg"),
            QStringLiteral("webp"), QStringLiteral("bmp"), QStringLiteral("ico"),
            QStringLiteral("xpm")};
        const QFileInfo info(local);
        const QString suffix = info.suffix().toLower();
        if (!info.isFile() || !allowed.contains(suffix)) {
            return false;
        }
        // Même image qu'une copie existante : on la réutilise (rien à recharger).
        QFile sourceFile(info.absoluteFilePath());
        if (!sourceFile.open(QIODevice::ReadOnly)) {
            return false;
        }
        const QByteArray sourceData = sourceFile.readAll();
        sourceFile.close();
        for (const QString &name : old) {
            QFile existing(iconDir + QLatin1Char('/') + name);
            if (existing.open(QIODevice::ReadOnly) && existing.readAll() == sourceData) {
                copied = existing.fileName();
                break;
            }
        }
        if (copied.isEmpty()) {
            // Nom différent à chaque changement : le Dock recharge ainsi l'image.
            copied = iconDir + QLatin1Char('/') + tool + QLatin1Char('.')
                + QString::number(QDateTime::currentSecsSinceEpoch()) + QLatin1Char('.') + suffix;
            if (!QFile::copy(info.absoluteFilePath(), copied)) {
                return false;
            }
        }
        wanted = copied;
    }
    for (const QString &name : old) {
        const QString path = iconDir + QLatin1Char('/') + name;
        if (path != copied) {
            QFile::remove(path);
        }
    }

    QFile in(desktopPath);
    if (!in.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return false;
    }
    const QStringList lines = QString::fromUtf8(in.readAll()).split(QLatin1Char('\n'));
    in.close();
    QStringList out;
    bool changed = false;
    bool replaced = false;
    for (const QString &line : lines) {
        if (!replaced && line.startsWith(QLatin1String("Icon="))) {
            const QString next = QStringLiteral("Icon=") + wanted;
            changed = changed || next != line;
            out << next;
            replaced = true;
        } else {
            out << line;
        }
    }
    if (!replaced || !changed) {
        return replaced;
    }
    QSaveFile file(desktopPath);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text)) {
        return false;
    }
    file.write(out.join(QLatin1Char('\n')).toUtf8());
    if (!file.commit()) {
        return false;
    }
    QProcess::startDetached(QStringLiteral("kbuildsycoca6"), {});
    return true;
}

void SpotlightBackend::applyLauncherIntegration(bool enabled)
{
    const QString script = dataDirectory() + QStringLiteral("/spotlight-integration.sh");
    if (!QFileInfo::exists(script)) {
        return;
    }
    runProcess(QStringLiteral("/bin/bash"),
               {script, enabled ? QStringLiteral("enable") : QStringLiteral("disable")}, 30000);
}
