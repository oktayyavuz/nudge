import QtQuick
import org.kde.taskmanager as TM
import org.kde.plasma.workspace.dbus as DBus
import "mantik.js" as M

// Tam ekran pencere önde mi?
Item {
    id: kok
    property rect ekran
    property bool tamEkran: false
    property bool masaustu: false        // "Masaüstünü göster" açık
    function hesapla() {
        const l = []
        for (let i = 0; i < satirlar.count; ++i) {
            const p = M.pencereSatiri(satirlar.objectAt(i)?.model)
            if (p) l.push(p)
        }
        tamEkran = M.gizlensin(l, ekran, masaustu)
    }
    onEkranChanged: gecikme.restart()
    onMasaustuChanged: hesapla()
    Timer { id: gecikme; interval: 60; onTriggered: kok.hesapla() }
    // KWin bu özellik için PropertiesChanged göndermiyor, yalnız kendi sinyalini gönderiyor
    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: "org.kde.KWin"; path: "/KWin"; iface: "org.kde.KWin"
        function dbusshowingDesktopChanged(a) { kok.masaustu = a === true || String(a) === "true" }
    }
    Component.onCompleted: DBus.SessionBus.asyncCall({ service: "org.kde.KWin", path: "/KWin", iface: "org.freedesktop.DBus.Properties", member: "Get",
        arguments: ["org.kde.KWin", "showingDesktop"] }, r => kok.masaustu = String(r.values[0]) === "true", () => {})
    TM.VirtualDesktopInfo { id: masaustleri }
    TM.ActivityInfo { id: etkinlik }
    Instantiator {
        id: satirlar
        model: TM.TasksModel {
            groupMode: TM.TasksModel.GroupDisabled
            sortMode: TM.TasksModel.SortDisabled
            filterByVirtualDesktop: true; virtualDesktop: masaustleri.currentDesktop
            filterByActivity: true; activity: etkinlik.currentActivity
        }
        delegate: QtObject {
            required property var model
            readonly property var degisen: [model.IsFullScreen, model.IsActive, model.IsMinimized, model.Geometry]
            onDegisenChanged: gecikme.restart()
        }
        onObjectAdded: gecikme.restart()
        onObjectRemoved: gecikme.restart()
    }
}
