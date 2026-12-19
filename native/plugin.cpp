#include "borderlight.h"
#include "dockmenu.h"
#include "dockzone.h"
#include "glassblur.h"
#include "glasspane.h"
#include "windowactions.h"
#include "launcherprogressmonitor.h"
#include "kdeconnectsharemonitor.h"
#include "opendocumentlocator.h"
#include "removablevolumesmodel.h"
#include "spotlightbackend.h"
#include "wallpaperlocator.h"

#include <QQmlEngine>
#include <QQmlExtensionPlugin>

class MacOSDockEffectsPlugin : public QQmlExtensionPlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)

public:
    void registerTypes(const char *uri) override
    {
        qmlRegisterType<WindowActions>(uri, 1, 0, "WindowActions");
        qmlRegisterType<LauncherProgressMonitor>(uri, 1, 0, "LauncherProgressMonitor");
        qmlRegisterType<KdeConnectShareMonitor>(uri, 1, 0, "KdeConnectShareMonitor");
        qmlRegisterType<RemovableVolumesModel>(uri, 1, 0, "RemovableVolumesModel");
        qmlRegisterType<OpenDocumentLocator>(uri, 1, 0, "OpenDocumentLocator");
        qmlRegisterType<WallpaperLocator>(uri, 1, 0, "WallpaperLocator");
        qmlRegisterType<GlassPane>(uri, 1, 0, "GlassPane");
        qmlRegisterType<BorderLight>(uri, 1, 0, "BorderLight");
        qmlRegisterType<DockMenu>(uri, 1, 0, "DockMenu");
        qmlRegisterType<DockZoneService>(uri, 1, 0, "DockZoneService");
        qmlRegisterType<GlassBlur>(uri, 1, 0, "GlassBlur");
        qmlRegisterType<SpotlightBackend>(uri, 1, 0, "SpotlightBackend");
    }
};

#include "plugin.moc"
