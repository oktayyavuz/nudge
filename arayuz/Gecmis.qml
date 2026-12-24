import QtQuick
import org.kde.plasma.workspace.dbus as DBus
import "mantik.js" as M

// Kaçan bildirimler: hapta ilgilenilmeden kapananlar ve "Rahatsız etme" sırasında gelenler.
// Yalnız yazıları bellekte durur; Nudge kapanınca unutulur.
Item {
    property bool acik: true
    property var liste: []
    readonly property int yeni: acik ? liste.filter(k => k.yeni).length : 0
    onAcikChanged: if (!acik) liste = []
    function ekle(b) { if (acik) liste = M.gecmiseEkle(liste, b, Date.now(), 30) }
    function cikar(kimlik) { if (liste.some(k => k.kimlik === kimlik)) liste = liste.filter(k => k.kimlik !== kimlik) }
    function temizle() { liste = [] }
    function gorundu() { if (yeni) liste = liste.map(k => k.yeni ? Object.assign({}, k, { yeni: false }) : k) }
    // Bildirimi gönderen uygulama hâlâ açıksa ilgili yeri açar
    function ac(k) {
        DBus.SessionBus.asyncCall({ service: "org.freedesktop.Notifications", path: "/org/freedesktop/Notifications", iface: "org.kde.NotificationManager",
            member: "InvokeAction", arguments: [new DBus.uint32(k.kimlik), "default"] }, () => {}, () => {})
        cikar(k.kimlik)
    }
}
