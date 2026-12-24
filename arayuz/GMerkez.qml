import QtQuick
import "mantik.js" as M

// Tıklayınca açılan panel: hızlı düğmeler, ses ve parlaklık, çalan şarkı, araçlar, kaçan bildirimler.
Item {
    id: kok
    required property var kontrol        // Kontrol
    required property var muzik          // Oynatici
    required property var gecmis         // Gecmis
    property string saat
    property string tarih
    property var pil: ({ var: false })
    property bool sessiz: false          // rahatsız etme
    property bool cikislarAcik: false
    signal ayarlar()
    signal panel(string ad)
    signal arac(string ad)
    signal sessizYaz(bool ac)
    signal geceKur()
    readonly property var d: kontrol.durum
    readonly property var ses: sesYukle.item

    implicitWidth: 372
    implicitHeight: icerik.implicitHeight + 28
    Loader { id: sesYukle; active: Ayar.merkezKaydirici; source: "Ses.qml" }

    readonly property var dugmeler: {
        const l = []
        if (d.wifi) l.push({ ad: "wifi", simge: "wifi", yazi: d.wifi.acik && d.wifi.ad || "Wi-Fi", acik: d.wifi.acik, etiket: "Wi-Fi" })
        if (d.bluetooth) l.push({ ad: "bluetooth", simge: "bluetooth", yazi: d.bluetooth.acik && d.bluetooth.ad || "Bluetooth", acik: d.bluetooth.acik, etiket: "Bluetooth" })
        l.push({ ad: "sessiz", simge: sessiz ? "zilsiz" : "zil", yazi: "Sessiz", acik: sessiz, etiket: "Rahatsız etme" })
        if (d.gece) l.push({ ad: "gece", simge: "gece", yazi: "Gece", acik: d.gece.acik, etiket: "Gece ışığı" })
        if (d.ucak) l.push({ ad: "ucak", simge: "ucak", yazi: "Uçak", acik: d.ucak.acik, etiket: "Uçak kipi" })
        return l
    }
    function bas(b) {
        if (b.ad === "sessiz") sessizYaz(!sessiz)
        else if (b.ad === "gece" && !d.gece.kurulu) geceKur()
        else kontrol.yaz(b.ad, b.acik ? 0 : 1, b.etiket)
    }

    component Izgara: Row {
        property int adet: 5
        readonly property int en: Math.floor(width / Math.max(1, adet))
        width: icerik.width
    }

    Column {
        id: icerik
        x: 16; y: 12; width: kok.implicitWidth - 32; spacing: 10
        Item {
            width: parent.width; height: 34
            Yazi { id: saatOge; anchors.verticalCenter: parent.verticalCenter; text: kok.saat; sayi: true; font.pixelSize: 26; font.weight: Font.Bold }
            Yazi {
                anchors { left: saatOge.right; leftMargin: 12; right: sagda.left; rightMargin: 8; baseline: saatOge.baseline }
                text: kok.kontrol.hata || kok.tarih; color: kok.kontrol.hata ? Tema.kirmizi : Tema.soluk
            }
            Row {
                id: sagda
                anchors { right: parent.right; rightMargin: -6; verticalCenter: parent.verticalCenter }
                spacing: 8
                Row {
                    visible: !!kok.pil.var; spacing: 4; anchors.verticalCenter: parent.verticalCenter
                    Simge { ad: kok.pil.durum === 1 ? "simsek" : "pil"; boy: 18; renk: Tema.soluk; anchors.verticalCenter: parent.verticalCenter }
                    Yazi { text: "%" + (kok.pil.yuzde ?? 0); color: Tema.soluk; sayi: true; anchors.verticalCenter: parent.verticalCenter }
                }
                Yuvarlak { width: 32; height: 32; simge: "disli"; simgeBoy: 20; zemin: Tema.hap; renk: uzerinde ? Tema.yazi : Tema.soluk; onTiklandi: kok.ayarlar() }
            }
        }

        Izgara {
            visible: Ayar.merkezDugme
            Repeater {
                // Durum her okunduğunda düğmeler yeniden kurulmasın
                model: kok.dugmeler.length
                Hucre {
                    required property int index
                    readonly property var b: kok.dugmeler[index] ?? {}
                    width: parent.en; simge: b.simge ?? ""; yazi: b.yazi ?? ""; acik: !!b.acik; ilkSecim: index === 0
                    onTiklandi: kok.bas(b)
                }
            }
        }

        Column {
            visible: Ayar.merkezKaydirici && (!!kok.ses?.var_ || !!kok.d.isik?.length)
            width: parent.width; spacing: 2
            component Satir: Item {
                id: s
                property alias simge: dugme.simge
                property alias basilir: dugme.enabled
                property alias oran: cubuk.oran
                property alias aktif: cubuk.enabled
                property real sagPay: 0
                signal ayarla(real oran)
                signal simgeBasildi()
                width: icerik.width; height: 34
                Yuvarlak { id: dugme; x: -6; width: 32; height: 32; anchors.verticalCenter: parent.verticalCenter; simgeBoy: 20; zemin: Tema.hap; zeminUst: enabled ? Tema.yuzeyUst : Tema.hap; opacity: 1; klavye: enabled; onTiklandi: s.simgeBasildi() }
                Kaydirici { id: cubuk; x: 36; width: s.width - 36 - 50 - s.sagPay; anchors.verticalCenter: parent.verticalCenter; onAyarla: o => s.ayarla(o) }
                Yazi { x: cubuk.x + cubuk.width + 6; width: 44; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; sayi: true; color: Tema.soluk; text: "%" + Math.round(cubuk.gosterilen * 100) }
            }
            Satir {
                visible: !!kok.ses?.var_
                simge: kok.ses?.sessiz ? "sessiz" : "ses"; oran: kok.ses?.oran ?? 0; aktif: !kok.ses?.sessiz
                sagPay: cikisDugme.visible ? 34 : 0
                onAyarla: o => kok.ses.ayarla(o)
                onSimgeBasildi: kok.ses.sustur()
                Yuvarlak {
                    id: cikisDugme
                    visible: (kok.ses?.cikislar.length ?? 0) > 1
                    anchors { right: parent.right; rightMargin: -6; verticalCenter: parent.verticalCenter }
                    width: 32; height: 32; simge: kok.cikislarAcik ? "yukari" : "asagi"; simgeBoy: 16; zemin: Tema.hap; renk: Tema.soluk
                    onTiklandi: kok.cikislarAcik = !kok.cikislarAcik
                }
            }
            Repeater {
                model: kok.cikislarAcik && cikisDugme.visible ? kok.ses.cikislar.slice(0, 5) : []
                Dugme {
                    id: c
                    required property var modelData
                    readonly property bool secili: kok.ses?.cikis === modelData
                    x: 30; width: icerik.width - 30; height: 32; kose: 8; halkaPay: 0
                    onTiklandi: { modelData.default = true; kok.cikislarAcik = false }
                    Kutu { anchors.fill: parent; radius: 8; color: Tema.yuzey; visible: c.uzerinde }
                    Yazi { x: 8; width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter; text: c.modelData.description; color: c.secili ? Tema.yazi : Tema.soluk }
                    Simge { visible: c.secili; ad: "tamam"; boy: 16; renk: Tema.vurgu; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } }
                }
            }
            Repeater {
                model: kok.d.isik?.length ?? 0
                Satir {
                    required property int index
                    readonly property var e: kok.d.isik?.[index] ?? { ad: "", deger: 0, enCok: 1 }
                    simge: "isik"; basilir: false; oran: e.deger / e.enCok
                    // Ekran tamamen kararmasın
                    onAyarla: o => kok.kontrol.yaz("isik:" + e.ad, Math.round(Math.max(0.01, o) * e.enCok), "Parlaklık")
                }
            }
        }

        Cizgi { width: parent.width; visible: medya.visible }
        Item {
            id: medya
            visible: Ayar.merkezMedya && !!kok.muzik.oynatici && kok.muzik.ad !== ""
            width: parent.width; height: 48
            Kapak { id: kapak; width: 44; height: 44; anchors.verticalCenter: parent.verticalCenter; yaricap: 8; kaynak: kok.muzik.kapak }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                x: 56; width: parent.width - x - 112; spacing: 1
                Yazi { width: parent.width; text: kok.muzik.ad; font.weight: Font.DemiBold }
                Yazi { width: parent.width; text: kok.muzik.sanatci || kok.muzik.uygulama; font.pixelSize: 13; color: Tema.soluk }
            }
            Row {
                anchors { right: parent.right; rightMargin: -6; verticalCenter: parent.verticalCenter }
                spacing: 2
                Yuvarlak { width: 34; height: 34; zemin: Tema.hap; simgeBoy: 18; simge: "onceki"; enabled: !!kok.muzik.oynatici?.canGoPrevious; onTiklandi: kok.muzik.oynatici.Previous() }
                Yuvarlak { width: 34; height: 34; zemin: Tema.hap; simgeBoy: 20; simge: kok.muzik.caliyor ? "duraklat" : "oynat"; onTiklandi: kok.muzik.oynatici.PlayPause() }
                Yuvarlak { width: 34; height: 34; zemin: Tema.hap; simgeBoy: 18; simge: "sonraki"; enabled: !!kok.muzik.oynatici?.canGoNext; onTiklandi: kok.muzik.oynatici.Next() }
            }
        }

        Cizgi { width: parent.width; visible: Ayar.merkezArac }
        Izgara {
            visible: Ayar.merkezArac
            Repeater {
                model: [{ ad: "goruntu-alan", simge: "alan", yazi: "Alan çek" }, { ad: "goruntu-tam", simge: "tamEkran", yazi: "Ekranı çek" }, { ad: "renk", simge: "damlalik", yazi: "Renk al" },
                    { ad: "not", simge: "not", yazi: "Not" }, { ad: "menu", simge: "krono", yazi: "Sayaç" }]
                Hucre {
                    required property var modelData
                    width: parent.en; simge: modelData.simge; yazi: modelData.yazi
                    onTiklandi: kok.arac(modelData.ad)
                }
            }
        }

        Cizgi { width: parent.width; visible: Ayar.gecmis }
        Dugme {
            visible: Ayar.gecmis
            x: -6; width: parent.width + 12; height: 36; kose: Tema.kose; halkaPay: 0
            readonly property int n: kok.gecmis.liste.length
            onTiklandi: if (n) kok.panel("gecmis")
            klavye: n > 0
            Kutu { anchors.fill: parent; radius: Tema.kose; color: Tema.yuzey; visible: parent.uzerinde && parent.n > 0 }
            Yazi {
                x: 6; anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 44
                text: parent.n ? parent.n + " kaçan bildirim, son: " + (kok.gecmis.liste[0].baslik || kok.gecmis.liste[0].uygulama) : "Kaçan bildirim yok"
                color: kok.gecmis.yeni ? Tema.yazi : Tema.soluk
            }
            Simge { visible: parent.n > 0; ad: "saga"; boy: 16; renk: Tema.soluk; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } }
        }
    }
}
