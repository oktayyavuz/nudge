import QtQuick
import org.kde.plasma.workspace.dbus as DBus
import "mantik.js" as M

// Üstteki panelin kalınlığı (plasmashell'e sorulur, yalnız okunur).
Item {
    id: kok
    property var ekran
    property var paneller: []
    readonly property int kalinlik: ekran ? M.ustPanel(paneller, { x: ekran.virtualX, y: ekran.virtualY }) : 0
    signal kabukGeldi()                  // plasmashell açıldı ya da yeniden başladı
    readonly property string betik: "var l=[];panels().forEach(function(p){var g=screenGeometry(p.screen);l.push({konum:p.location,boy:p.height,x:g.x,y:g.y,gizlenir:p.hiding})});print(JSON.stringify(l))"
    function oku() {
        DBus.SessionBus.asyncCall({ service: "org.kde.plasmashell", path: "/PlasmaShell", iface: "org.kde.PlasmaShell", member: "evaluateScript", arguments: [betik] },
            r => { try { kok.paneller = JSON.parse(String(r.values[0])) } catch (e) {} }, () => {})
    }
    DBus.DBusServiceWatcher {
        id: izle
        busType: DBus.BusType.Session
        watchedService: "org.kde.plasmashell"
        onRegisteredChanged: if (registered) { acilis.restart(); kabuk.restart() }
    }
    Component.onCompleted: { oku(); acilis.restart() }
    onEkranChanged: acilis.restart()
    Timer { id: acilis; interval: 4000; onTriggered: kok.oku() }
    Timer { id: kabuk; interval: 4500; onTriggered: kok.kabukGeldi() }
}
