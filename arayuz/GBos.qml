import QtQuick
import "mantik.js" as M

// Süren bir iş yokken: seçilen bilgi. Üzerine gelince tarih de görünür, tıklayınca panel açılır.
Item {
    id: kok
    property bool genis: false
    property string bilgi: "sistem"
    property string saat
    property string tarih
    property var olcum: ({})
    property var pil: ({ var: false })
    property int kacan: 0
    readonly property var parcalar: {
        const o = olcum
        if (bilgi === "sistem") return [
            { simge: "islemci", yazi: "%" + (o.islemci ?? 0), en: "%00" },
            { simge: "bellek", yazi: "%" + (o.bellek ?? 0), en: "%00" }
        ].concat(o.isi > 0 ? [{ simge: "isi", yazi: o.isi + "°", en: "00°" }] : [])
        if (bilgi === "ag") return [{ simge: "inen", yazi: M.hizYaz(o.inen ?? 0), en: "00,0 MB/s" }, { simge: "cikan", yazi: M.hizYaz(o.cikan ?? 0), en: "00,0 MB/s" }]
        if (bilgi === "pil" && pil.var) return [{ simge: pil.durum === 1 ? "simsek" : "pil", yazi: "%" + pil.yuzde, en: "%00" }]
        if (bilgi === "hic") return []
        return [{ simge: "", yazi: saat, en: "" }]
    }
    implicitWidth: Math.max(64, satir.implicitWidth + 26)
    implicitHeight: Tema.mini
    Row {
        id: satir
        anchors.centerIn: parent
        spacing: 12
        Yazi { visible: kok.genis; text: kok.tarih; color: Tema.soluk; anchors.verticalCenter: parent.verticalCenter }
        Repeater {
            model: kok.parcalar.length
            Row {
                id: parca
                required property int index
                readonly property var p: kok.parcalar[index] ?? { simge: "", yazi: "", en: "" }
                spacing: 5; anchors.verticalCenter: parent.verticalCenter
                TextMetrics { id: olcu; font: yazi.font; text: parca.p.en }
                Simge { ad: parca.p.simge; visible: ad !== ""; boy: 16; renk: Tema.vurgu; anchors.verticalCenter: parent.verticalCenter }
                Yazi { id: yazi; sayi: true; text: parca.p.yazi; font.weight: Font.DemiBold; width: Math.max(implicitWidth, Math.ceil(olcu.advanceWidth)); elide: Text.ElideNone; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        // Bakılmamış bildirim sayısı
        Kutu {
            visible: kok.kacan > 0
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(18, sayi.implicitWidth + 10); height: 18; radius: 9; color: Tema.vurgu
            Yazi { id: sayi; anchors.centerIn: parent; text: kok.kacan; font.pixelSize: 13; font.weight: Font.Bold; color: Tema.murekkep }
        }
        Simge { visible: kok.genis || kok.bilgi === "hic" && !kok.kacan; ad: "asagi"; boy: 14; renk: Tema.soluk; anchors.verticalCenter: parent.verticalCenter }
    }
}
