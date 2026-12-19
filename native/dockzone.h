#pragma once

#include <QDBusConnection>
#include <QObject>
#include <QString>

/**
 * Zone que le Dock réserve au bord de l'écran, lisible par le script KWin
 * « macosdock-avoid-dock » (data/kwin/macosdock-avoid-dock) :
 *   dbus-send --session --print-reply --dest=org.macosdock.Dock \
 *       /Dock org.macosdock.Dock.dockZone
 * Le texte est du JSON : {"edge":"bottom","thickness":96,"screen":"DP-1"}
 * (edge : bottom, top, left ou right ; thickness en pixels logiques). Il est
 * vide quand l'option « Les fenêtres ne passent pas sous le Dock » est
 * désactivée : le script ne fait alors rien.
 *
 * Le Dock n'agrandit ni ne déplace jamais les fenêtres lui-même : c'est le
 * script qui rabat seulement les fenêtres NI maximisées NI en plein écran.
 * (Une « zone exclusive » de la couche layer-shell redimensionnait aussi les
 * fenêtres maximisées au changement de bureau.)
 */
class DockZoneService : public QObject
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.macosdock.Dock")
    Q_PROPERTY(QString zone READ zone WRITE setZone NOTIFY zoneChanged)

public:
    explicit DockZoneService(QObject *parent = nullptr)
        : QObject(parent)
    {
        QDBusConnection bus = QDBusConnection::sessionBus();
        // Une seule instance du plasmoïde répond ; les suivantes échouent sans
        // conséquence (le nom est déjà pris).
        if (bus.isConnected() && bus.registerService(serviceName())) {
            m_registered = bus.registerObject(QStringLiteral("/Dock"), this,
                                              QDBusConnection::ExportScriptableSlots);
        }
    }

    ~DockZoneService() override
    {
        if (m_registered) {
            QDBusConnection bus = QDBusConnection::sessionBus();
            bus.unregisterObject(QStringLiteral("/Dock"));
            bus.unregisterService(serviceName());
        }
    }

    QString zone() const { return m_zone; }

    void setZone(const QString &zone)
    {
        if (m_zone != zone) {
            m_zone = zone;
            Q_EMIT zoneChanged();
        }
    }

public Q_SLOTS:
    Q_SCRIPTABLE QString dockZone() { return m_zone; }

Q_SIGNALS:
    void zoneChanged();

private:
    static QString serviceName() { return QStringLiteral("org.macosdock.Dock"); }

    QString m_zone;
    bool m_registered = false;
};
