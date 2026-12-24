import QtQuick
import org.kde.notificationmanager as N
import org.kde.plasma.workspace.dbus as DBus
import "mantik.js" as M

// Bildirimleri plasmashell'den yalnız izler (RegisterWatcher). Bildirim hizmetini asla üstlenmez.
Item {
    id: kok
    property bool acik: true
    property bool plasmaSessiz: false    // Plasma "Rahatsız etme" durumunda mı
    // Plasma'yı biz susturduysak bu durum bizden gelir; o zaman yalnız başkalarının isteğine bakılır.
    property bool bizSusturduk: false
    property bool baskasiSessiz: false
    property bool ekranPaylasiliyor: false
    readonly property bool sessiz: bizSusturduk ? baskasiSessiz || (ekranPaylasiliyor && ayar.inhibitNotificationsWhenScreenSharing) : plasmaSessiz
    // Kullanıcı "Rahatsız etme"de acil bildirimleri de kapatmışsa Plasma'yı susturmak onları kaybettirir.
    readonly property bool acilGecer: ayar.criticalPopupsInDoNotDisturbMode
    signal durumDegisti()
    onPlasmaSessizChanged: durumDegisti()
    signal geldi(var b)
    signal gitti(int kimlik)
    signal sessizGeldi(var b)            // "Rahatsız etme" yüzünden gösterilmedi

    // Kullanıcının kendi "Rahatsız etme"si; Plasma'nın bildirim menüsündekiyle aynı ayar.
    readonly property bool sessizMi: sessiz || +ayar.notificationsInhibitedUntil > Date.now()
    function sessizYap(ac) {
        if (ac) { const d = new Date(); d.setFullYear(d.getFullYear() + 1); ayar.notificationsInhibitedUntil = d }
        else { ayar.notificationsInhibitedUntil = undefined; ayar.revokeApplicationInhibitions() }
        ayar.save()
    }

    function oku() { plasmaSessiz = String(durum.properties.Inhibited) === "true" }
    function eylem(b, ad) { if (ad) izleyici.invokeAction(b.kimlik, ad); else izleyici.invokeDefaultAction(b.kimlik) }
    // Modelin close() işlevi yalnız kendi kopyasını siliyor; Plasma'dakini standart çağrı kapatır.
    function kapat(b) {
        DBus.SessionBus.asyncCall({ service: "org.freedesktop.Notifications", path: "/org/freedesktop/Notifications", iface: "org.freedesktop.Notifications",
            member: "CloseNotification", arguments: [new DBus.uint32(b.kimlik)] }, () => {}, () => {})
    }

    // Haptaki işi bitince kendi kopyamızı bırak; yoksa model geçmişteki bütün resimleri bellekte tutuyor.
    // Plasma'nın geçmişine dokunmaz.
    // Resim JS nesnesi olarak tutulduğu için çöp toplayıcı boyutunu bilmez; durulunca bir kez elle çağrılır.
    function birak(k) { Qt.callLater(() => izleyici.close(k)); cop.restart() }
    Timer { id: cop; interval: 3000; onTriggered: gc() }

    N.WatchedNotificationsModel { id: izleyici }
    N.Settings { id: ayar }
    DBus.Properties {
        id: durum
        busType: DBus.BusType.Session
        onRefreshed: Qt.callLater(kok.oku)
        onPropertiesChanged: Qt.callLater(kok.oku)
        service: "org.freedesktop.Notifications"; path: "/org/freedesktop/Notifications"; iface: "org.freedesktop.Notifications"
    }
    // plasmashell sonradan açılır ya da yeniden başlarsa durumu tekrar oku
    DBus.DBusServiceWatcher {
        busType: DBus.BusType.Session
        watchedService: "org.freedesktop.Notifications"
        onRegisteredChanged: { if (registered) durum.updateAll(); kok.baskasiSessiz = false; kok.durumDegisti() }
    }

    Instantiator {
        model: izleyici
        delegate: QtObject {
            id: satir
            required property var model
            readonly property var degisen: [model.summary, model.body, model.updated]
            property int kimlik: model.notificationId
            onDegisenChanged: if (tamam) topla.restart()
            property bool tamam: false
            property Timer topla: Timer { interval: 40; onTriggered: satir.yolla() }
            Component.onCompleted: { tamam = true; topla.restart() }
            function yolla() {
                if (!kok.acik || model.expired || model.dismissed) { kok.birak(kimlik); return }
                const adlar = model.actionNames ?? [], etiketler = model.actionLabels ?? []
                const b = {
                    kimlik: kimlik,
                    baslik: M.duzYazi(model.summary),
                    metin: M.duzYazi(model.body),
                    uygulama: model.applicationName ?? "",
                    resim: model.image ?? null,
                    simgeler: [model.iconName, model.applicationIconName, model.desktopEntry].filter(s => !!s),
                    aciliyet: model.urgency ?? 2,
                    zamanAsimi: model.timeout ?? -1,
                    varsayilan: !!model.hasDefaultAction,
                    eylemler: Array.from(adlar).map((a, i) => ({ ad: a, etiket: etiketler[i] ?? a })).filter(e => e.etiket).slice(0, 3)
                }
                if (M.bildirimGecer(b, { sessiz: kok.sessizMi, acilGecsin: ayar.criticalPopupsInDoNotDisturbMode, onemsizGecsin: ayar.lowPriorityPopups }))
                    kok.geldi(b)
                else { if (b.aciliyet !== 1) kok.sessizGeldi(b); kok.birak(kimlik) }
            }
        }
        onObjectRemoved: (i, o) => kok.gitti(o.kimlik)
    }
}
