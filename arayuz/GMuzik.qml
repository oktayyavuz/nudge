import QtQuick
import "mantik.js" as M

// Tek görünüm, üç boy: mini, kısa (60), geniş (206). Yerleşim hapın o anki yüksekliğinden
// hesaplanır; kapak ve yazılar şekille birlikte büyür.
Item {
    id: kok
    required property var kaynak
    property string saat
    property bool genis: false
    property bool kisa: false
    readonly property bool ikiSatir: kaynak.sanatci !== ""

    implicitWidth: genis ? 380 : kisa ? Math.max(230, Math.min(360, Math.max(adOge.implicitWidth, sanatciOge.implicitWidth) + 128)) : saatOge.implicitWidth + 76
    implicitHeight: genis ? (kaynak.sesiVar ? 206 : 172) : kisa ? 60 : Tema.mini

    function ara(a, b, c) {
        const h = height, k = 60, m = Tema.mini
        return Math.round(h <= k ? a + (b - a) * Math.max(-0.1, (h - m) / (k - m)) : b + (c - b) * M.sinirla((h - k) / 112, 0, 1))
    }
    readonly property real metin: M.sinirla((height - 44) / 14, 0, 1)
    readonly property real alt: M.sinirla((height - 126) / 40, 0, 1)

    Kapak {
        id: kapak
        x: kok.ara((Tema.mini - 20) / 2, 9, 16); y: x
        width: kok.ara(20, 42, 72); height: width
        yaricap: kok.ara(6, 9, 10)
        kaynak: kok.kaynak.kapak
    }
    Yazi {
        id: saatOge
        anchors.verticalCenter: parent.verticalCenter
        x: (kok.width - width) / 2 + 1
        text: kok.saat; font.weight: Font.Bold
        opacity: M.sinirla((Tema.mini + 10 - kok.height) / 8, 0, 1)
    }
    Dugme {
        anchors.fill: yazilar
        klavye: false
        enabled: kok.genis && !!kok.kaynak.oynatici?.canRaise
        onTiklandi: kok.kaynak.oynatici.Raise()
    }
    Column {
        id: yazilar
        x: kapak.x + kapak.width + kok.ara(8, 12, 16)
        y: Math.round(kapak.y + (kapak.height - height) / 2)
        width: kok.implicitWidth - x - kok.ara(20, 46, 56)
        spacing: 2
        opacity: kok.metin; visible: opacity > 0
        Yazi { id: adOge; width: parent.width; text: kok.kaynak.ad; font.pixelSize: kok.genis ? 16 : 15; font.weight: Font.Bold }
        Yazi { id: sanatciOge; width: parent.width; text: kok.kaynak.sanatci; color: Tema.soluk; visible: kok.ikiSatir }
        Item { width: 1; height: 22; visible: kok.genis }
    }
    // Hangi oynatıcı? Birden çoksa tıklayınca sıradakine geçer.
    Dugme {
        readonly property bool cok: kok.kaynak.adet > 1
        x: yazilar.x - 6; y: kapak.y + kapak.height - 26; height: 28; width: Math.min(220, uygulama.implicitWidth + (cok ? 34 : 12)); kose: 8; halkaPay: 0
        opacity: kok.alt; visible: opacity > 0; enabled: cok
        onTiklandi: kok.kaynak.sonrakiOynatici()
        Kutu { anchors.fill: parent; radius: 8; color: parent.uzerinde ? Tema.yuzeyUst : Tema.yuzey; visible: parent.cok }
        Yazi { id: uygulama; x: 6; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, parent.width - (parent.cok ? 32 : 8)); text: kok.kaynak.uygulama; font.pixelSize: 13; color: Tema.soluk }
        Simge { visible: parent.cok; ad: "asagi"; boy: 12; renk: Tema.soluk; anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter } }
    }
    Ekolayzer {
        x: kok.width - width - kok.ara(11, 18, 22)
        y: kapak.y + (kapak.height - height) / 2
        height: kok.ara(14, 22, 26)
        kalinlik: 3
        renk: kok.kaynak.renk
        calisiyor: kok.kaynak.caliyor
    }

    Item {
        id: altOge
        anchors { left: parent.left; right: parent.right; leftMargin: 16; rightMargin: 16 }
        y: 94; height: 70
        opacity: kok.alt; visible: opacity > 0
        Yazi {
            id: gecen; anchors.verticalCenter: cubuk.verticalCenter
            sayi: true; font.pixelSize: 13; color: Tema.soluk; width: 46
            text: M.saatYaz(kok.kaynak.konum); visible: kok.kaynak.sure > 0
        }
        Yazi {
            anchors { right: parent.right; verticalCenter: cubuk.verticalCenter }
            horizontalAlignment: Text.AlignRight
            sayi: true; font.pixelSize: 13; color: Tema.soluk; width: 46
            text: M.saatYaz(kok.kaynak.sure); visible: kok.kaynak.sure > 0
        }
        Kaydirici {
            id: cubuk
            anchors { left: parent.left; right: parent.right; leftMargin: 48; rightMargin: 48 }
            y: -7; klavye: false
            oran: kok.kaynak.sure > 0 ? kok.kaynak.konum / kok.kaynak.sure : 0
            adim: kok.kaynak.sure > 0 ? 5 / kok.kaynak.sure : 0
            renk: kok.kaynak.renk
            visible: kok.kaynak.sure > 0; enabled: kok.kaynak.sarilir
            onAyarla: o => { istenen = o; sarma.restart() }
            property real istenen: 0
            // Sürüklerken her piksel için değil, durunca sar
            Timer { id: sarma; interval: 120; onTriggered: kok.kaynak.sar(cubuk.istenen) }
        }
        component Kucuk: Yuvarlak { width: 36; height: 36; anchors.verticalCenter: parent.verticalCenter; zemin: Tema.hap; simgeBoy: 18 }
        Row {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            spacing: 10
            Kucuk { simge: "karistir"; visible: kok.kaynak.karisir; renk: kok.kaynak.karisik ? kok.kaynak.renk : Tema.soluk; onTiklandi: kok.kaynak.karistir() }
            Kucuk { simge: "onceki"; enabled: !!kok.kaynak.oynatici?.canGoPrevious; onTiklandi: kok.kaynak.oynatici.Previous() }
            Yuvarlak {
                width: 40; height: 40; simgeBoy: 20; ilkSecim: true
                zemin: kok.kaynak.renk; zeminUst: Qt.lighter(kok.kaynak.renk, 1.1); renk: Tema.murekkep
                simge: kok.kaynak.caliyor ? "duraklat" : "oynat"
                onTiklandi: kok.kaynak.oynatici.PlayPause()
            }
            Kucuk { simge: "sonraki"; enabled: !!kok.kaynak.oynatici?.canGoNext; onTiklandi: kok.kaynak.oynatici.Next() }
            Kucuk { simge: kok.kaynak.yineleme === "bir" ? "tekrarBir" : "tekrar"; visible: kok.kaynak.yinelenir; renk: kok.kaynak.yineleme ? kok.kaynak.renk : Tema.soluk; onTiklandi: kok.kaynak.yinele() }
        }
    }
    // Oynatıcının kendi sesi
    Item {
        x: 16; y: 168; width: kok.implicitWidth - 32; height: 32
        opacity: M.sinirla((kok.height - 180) / 20, 0, 1); visible: kok.kaynak.sesiVar && opacity > 0
        Simge { anchors.verticalCenter: parent.verticalCenter; x: 14; ad: kok.kaynak.sesi > 0 ? "ses" : "sessiz"; boy: 18; renk: Tema.soluk }
        Kaydirici { x: 48; width: parent.width - 96; oran: kok.kaynak.sesi; renk: Tema.soluk; kalinlik: 4; onAyarla: o => kok.kaynak.sesAyarla(o) }
    }
}
