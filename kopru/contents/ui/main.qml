import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.notificationmanager as N
import org.kde.plasma.workspace.dbus as DBus

// Bir işi durdurma isteğini uygulamaya yalnız plasmashell iletebilir. Bu görünmez eklenti
// plasmashell'in içinde çalışır, Nudge'dan "durdur" gelince ilgili işi durdurur. Başka iş yapmaz.
PlasmoidItem {
    id: kok
    readonly property string hizmet: "io.github.oktayyavuz.nudge"
    readonly property string yol: "/io/github/oktayyavuz/nudge"
    Plasmoid.status: PlasmaCore.Types.HiddenStatus
    preferredRepresentation: compactRepresentation
    compactRepresentation: Item {}
    fullRepresentation: Item {}

    N.Notifications { id: isler; showJobs: true; showNotifications: false; showExpired: true; showDismissed: true }

    function durdur(kimlik) {
        for (let i = 0; i < isler.count; ++i) {
            const sira = isler.index(i, 0)
            if (isler.data(sira, N.Notifications.TypeRole) === N.Notifications.JobType
                    && Number(isler.data(sira, N.Notifications.IdRole)) === kimlik) {
                isler.killJob(sira)
                return
            }
        }
    }
    function selam() {
        DBus.SessionBus.asyncCall({ service: hizmet, path: yol, iface: hizmet, member: "KopruHazir", arguments: [] }, r => {}, e => {})
    }
    DBus.DBusServiceWatcher {
        busType: DBus.BusType.Session
        watchedService: kok.hizmet
        onRegisteredChanged: if (registered) kok.selam()
    }
    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: kok.hizmet; path: kok.yol; iface: kok.hizmet
        function dbusIsDurdurIstendi(id) { kok.durdur(Number(id)) }
    }
}
