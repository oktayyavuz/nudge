import QtQuick
import org.kde.plasma.workspace.dbus as DBus
import "mantik.js" as M

// Ses ve parlaklık (plasmashell'in osdService sinyalleri) ile pil (UPower).
Item {
    id: kok
    property var _once: null
    property var pil: ({ var: false, yuzde: 0, durum: 0 })
    signal olcum(string simge, real oran, string yazi)
    signal pilDegisti(string olay, int yuzde)

    onPilChanged: {
        if (!pil.var) return
        const o = M.pilOlayi(_once, pil)
        _once = pil
        if (o) pilDegisti(o, pil.yuzde)
    }
    function pilOku() {
        const o = p.properties
        pil = { var: !!o.IsPresent && Number(o.Type) === 2, yuzde: Math.round(Number(o.Percentage ?? 0)), durum: Number(o.State ?? 0) }
    }
    // Plasma'nın göstergesini susturduğumuzda sinyal gelmez; yardımcı ona giden çağrıyı iletir.
    function gosterge(cagri) {
        const g = M.gostergeCoz(cagri)
        if (g) olcum(g.simge, g.oran, g.yazi)
    }
    function simgeSec(ad) {
        if (/muted|sessiz/.test(ad)) return ad.includes("microphone") ? "mikrofon" : "sessiz"
        if (ad.includes("microphone")) return "mikrofon"
        if (ad.includes("brightness")) return "isik"
        return ad.includes("volume") ? "ses" : ""
    }

    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: "org.kde.plasmashell"; path: "/org/kde/osdService"; iface: "org.kde.osdService"
        function dbusosdProgress(simge, deger, enCok, yazi) {
            const s = kok.simgeSec(String(simge)), n = Number(deger)
            if (s) kok.olcum(s, Number(enCok) > 0 ? n / Number(enCok) : 0, "%" + n)
        }
        function dbusosdText(simge, yazi) {
            const s = kok.simgeSec(String(simge))
            if (s) kok.olcum(s, -1, String(yazi))
        }
    }
    DBus.Properties {
        id: p
        busType: DBus.BusType.System
        service: "org.freedesktop.UPower"; path: "/org/freedesktop/UPower/devices/DisplayDevice"; iface: "org.freedesktop.UPower.Device"
        onRefreshed: Qt.callLater(kok.pilOku)
        onPropertiesChanged: Qt.callLater(kok.pilOku)
    }
}
