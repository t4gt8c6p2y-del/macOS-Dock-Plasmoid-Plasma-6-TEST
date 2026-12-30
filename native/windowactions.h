#pragma once

#include <QObject>
#include <QRectF>
#include <QString>
#include <QUrl>

class QDBusServiceWatcher;

class WindowActions : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool interactiveForceQuitAvailable READ interactiveForceQuitAvailable NOTIFY interactiveForceQuitAvailableChanged)

public:
    explicit WindowActions(QObject *parent = nullptr);

    bool interactiveForceQuitAvailable() const;

    /**
     * Starts KWin's native interactive window killer. KWin changes the cursor
     * to a target; the user then selects the unresponsive window or presses
     * Escape to cancel. This deliberately avoids killing TaskManager::AppPid,
     * which is documented as unsafe for destructive actions on Wayland.
     */
    Q_INVOKABLE bool startInteractiveForceQuit();

    /** Requests activation of a KWin virtual desktop by one-based position. */
    Q_INVOKABLE void requestVirtualDesktopActivation(int desktopNumber);

    /** Queues creation at a zero-based position; false means no request began. */
    Q_INVOKABLE bool createVirtualDesktop(int position);

    /** Returns a canonical file URL for a local directory, or an empty string. */
    Q_INVOKABLE QString canonicalDirectoryUrl(const QUrl &url) const;

    /**
     * Shows the launcher file (.desktop) of an application in the file
     * manager, like "Show in Finder". Accepts the launcher URLs of the task
     * manager (file:///..., applications:foo.desktop, application://foo.desktop).
     * Returns false when no launcher file could be found.
     */
    Q_INVOKABLE bool showLauncherLocation(const QString &launcherUrl);

    /**
     * Closes menus that other parts of this process (plasmashell) have open,
     * such as the desktop context menu. While such a menu holds the pointer
     * grab, the Dock no longer receives pointer motion. Returns how many menus
     * were asked to close. The Dock's own windows are never touched.
     */
    Q_INVOKABLE int closeForeignPopups();

    /**
     * Device pixel ratio actually used by a window (1, 1.25, 1.5…), including
     * fractional scaling. Returns 1 when the object is not a window.
     */
    Q_INVOKABLE qreal devicePixelRatio(QObject *window) const;

    // Limite la souris à une zone de la fenêtre (région d'entrée Wayland) ;
    // rectangle vide : toute la fenêtre.
    Q_INVOKABLE void setInputRegion(QObject *window, const QRectF &rect) const;

    // Rend la mémoire graphique d'une fenêtre (images, textures) dès qu'elle
    // est cachée ; tout est recréé à l'affichage suivant.
    Q_INVOKABLE void releaseGraphicsWhenHidden(QObject *window) const;

    // Durée réglée pour l'effet « Lampe magique » de KWin (kwinrc), en ms ;
    // 0 : durée par défaut de l'effet.
    Q_INVOKABLE int magicLampDuration() const;

Q_SIGNALS:
    void interactiveForceQuitAvailableChanged();
    void virtualDesktopCreationFinished(bool succeeded);

private:
    void setKWinAvailable(bool available);

    QDBusServiceWatcher *m_serviceWatcher = nullptr;
    bool m_kwinAvailable = false;
    bool m_desktopCreationPending = false;
};
