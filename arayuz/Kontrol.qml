import QtQuick
import org.kde.plasma.workspace.dbus as DBus

// Hızlı düğmelerin durumu. Yalnız panel açıkken sorulur; boştayken hiçbir iş yapmaz.
Item {
    id: kok
    required property var isler
    property bool acik: false
    property var durum: ({})
    property string hata: ""
    function oku() { isler.cagir("Kontrol", [], r => { try { durum = JSON.parse(String(r.values[0])) } catch (e) {} }) }
    function yaz(ad, deger, etiket) {
        isler.cagir("KontrolYaz", [ad, new DBus.int32(deger)], () => sonra.restart(), () => {
            hata = etiket + " değişmedi"
            unut.restart(); oku()
        })
    }
    onAcikChanged: { hata = ""; if (acik) oku() }
    Timer { interval: 2500; repeat: true; running: kok.acik; onTriggered: kok.oku() }
    Timer { id: sonra; interval: 350; onTriggered: kok.oku() }
    Timer { id: unut; interval: 4000; onTriggered: kok.hata = "" }
}
