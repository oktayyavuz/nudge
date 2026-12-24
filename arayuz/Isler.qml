import QtQuick
import org.kde.plasma.workspace.dbus as DBus
import "mantik.js" as M

// Yardımcıdan (nudge) gelen dosya işleri ve komutlar.
Item {
    id: kok
    readonly property string hizmet: "io.github.oktayyavuz.nudge"
    property bool acik: true
    property var liste: []
    readonly property var gorunen: acik ? liste : []
    property int odak: -1               // yeni biten ya da başlayan iş kısa süre öne geçer
    readonly property var onemli: gorunen.find(i => i.id === odak) ?? M.isSec(gorunen)
    readonly property int suren: gorunen.filter(i => i.durum === "suruyor" || i.durum === "askida").length
    property bool kopru: false
    property var _gorulen: ({})
    signal basladi(var is)
    signal bitti(var is)
    signal sayacIstendi(int dakika)
    signal ayarDegisti(string ad, var deger)
    signal goruntuAlindi(string yol, string hata)
    signal renkSecildi(string renk, bool panoda)
    signal donguIstendi(int odak, int mola)
    signal panelIstendi(string ad)
    signal gosterge(var cagri)
    signal sessizDegisti(bool sessiz)
    // Mikrofonu, kamerayı, ekranı kullananlar: [{ tur, ad }]
    property bool kullanimAcik: false
    property var kullananlar: []
    signal kullanmayaBasladi(var k)
    onKullanimAcikChanged: { cagir("Kullanim", [kullanimAcik]); if (!kullanimAcik) kullananlar = [] }
    function kullanimYaz(json) {
        if (!kullanimAcik) return
        const once = kullananlar
        kullananlar = JSON.parse(json)
        const y = M.yeniKullanan(once, kullananlar)
        if (y) kullanmayaBasladi(y)
    }

    function cagir(uye, args, tamam, hata) {
        DBus.SessionBus.asyncCall({ service: hizmet, path: "/io/github/oktayyavuz/nudge", iface: hizmet, member: uye, arguments: args ?? [] },
            r => { if (tamam) tamam(r) }, e => { if (hata) hata() })
    }
    function durdur(is) { cagir("IsDurdur", [new DBus.uint32(is.id)]) }

    function yaz(json) {
        let yeni
        try { yeni = JSON.parse(json) } catch (e) { return }
        const once = _gorulen, simdi = {}
        for (const i of yeni) simdi[i.id] = i.durum
        _gorulen = simdi
        liste = yeni
        if (!acik) return
        for (const i of yeni) {
            if (!(i.id in once) && i.durum === "suruyor") basladi(i)
            else if (once[i.id] !== i.durum && (i.durum === "bitti" || i.durum === "hata")) bitti(i)
        }
    }

    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: kok.hizmet; path: "/io/github/oktayyavuz/nudge"; iface: kok.hizmet
        function dbusIslerDegisti(j) { kok.yaz(String(j)) }
        function dbusSayacIstendi(d) { kok.sayacIstendi(Number(d)) }
        function dbusAyarDegisti(ad, j) { kok.ayarDegisti(String(ad), JSON.parse(String(j))) }
        function dbusGoruntuAlindi(yol, hata) { kok.goruntuAlindi(String(yol), String(hata)) }
        function dbusRenkSecildi(renk, p) { kok.renkSecildi(String(renk), String(p) === "true") }
        function dbusDonguIstendi(o, m) { kok.donguIstendi(Number(o), Number(m)) }
        function dbusPanelIstendi(ad) { kok.panelIstendi(String(ad)) }
        function dbusKullanimDegisti(j) { kok.kullanimYaz(String(j)) }
        function dbusGosterge(j) { kok.gosterge(JSON.parse(String(j))) }
        function dbusSessizDegisti(v) { kok.sessizDegisti(String(v) === "true") }
        function dbusIsDurdurIstendi(id) {}   // köprü içindir
        function dbusKopruDegisti(v) { kok.kopru = String(v) === "true" }
    }
    Component.onCompleted: cagir("Isler", [], r => {
        kok.kopru = String(r.values[1]) === "true"
        kok.yaz(String(r.values[0]))
    })
}
