import QtQuick
import "mantik.js" as M

// Dosya işi: mini halka + yüzde; geniş halinde ad, kalan süre, durdur.
Item {
    id: kok
    required property var kaynak
    property bool genis: false
    readonly property var is: kaynak.onemli
    readonly property string durum: is?.durum ?? "suruyor"
    readonly property color renk: durum === "hata" ? Tema.kirmizi : durum === "iptal" || durum === "askida" ? Tema.soluk : Tema.vurgu
    readonly property bool durdurulur: kaynak.kopru && !!is?.durdurulabilir && (durum === "suruyor" || durum === "askida")
    readonly property real t: M.sinirla((height - Tema.mini) / (76 - Tema.mini), 0, 1.1)
    readonly property bool hedefVar: durum === "bitti" && !!is?.hedef
    property bool klasor: false          // hedefi klasör mü
    onHedefVarChanged: if (hedefVar) kaynak.cagir("Dosyalar", [JSON.stringify([M.yerelYol(is.hedef)])], r => { klasor = !!JSON.parse(String(r.values[0]))[0]?.[1] })
    readonly property int digerleri: Math.max(0, kaynak.gorunen.length - 1)

    implicitWidth: genis ? (hedefVar ? 440 : 400) : yuzde.implicitWidth + 48
    implicitHeight: genis ? 76 : Tema.mini

    Halka {
        id: halka
        width: 18 + 26 * kok.t; height: width
        x: 7 + 9 * kok.t; anchors.verticalCenter: parent.verticalCenter
        kalinlik: 3 + 1.5 * kok.t
        oran: (kok.is?.yuzde ?? 0) / 100
        renk: kok.renk
        Simge {
            anchors.centerIn: parent
            opacity: M.sinirla(kok.t * 2 - 1, 0, 1)
            ad: kok.durum === "bitti" ? "tamam" : kok.durum === "hata" || kok.durum === "iptal" ? "carpi" : kok.durum === "askida" ? "duraklat" : "indir"
            boy: 22; renk: kok.renk
        }
    }
    // Aynı anda başka işler de sürüyorsa kaç tane olduğu
    Kutu {
        x: halka.x + halka.width - 15; y: halka.y - 5
        width: Math.max(22, rozet.implicitWidth + 10); height: 22; radius: 11
        color: Tema.yazi; border { width: 2; color: Tema.hap }
        opacity: M.sinirla(kok.t * 2 - 1, 0, 1); visible: kok.digerleri > 0 && opacity > 0
        Yazi { id: rozet; anchors.centerIn: parent; text: "+" + kok.digerleri; font.pixelSize: 13; font.weight: Font.Bold; color: Tema.murekkep }
    }
    Yazi {
        id: yuzde; sayi: true
        text: kok.durum === "bitti" ? "Tamam" : kok.durum === "hata" ? "Hata" : "%" + (kok.is?.yuzde ?? 0)
        font.weight: Font.Bold
        anchors.verticalCenter: parent.verticalCenter
        x: halka.x + halka.width + 8
        opacity: M.sinirla(1 - kok.t * 2.5, 0, 1)
    }
    Column {
        x: 74; anchors.verticalCenter: parent.verticalCenter
        width: kok.implicitWidth - x - (kok.hedefVar ? dugmeler.width + 28 : kok.durdurulur ? 118 : 72)
        spacing: 3
        opacity: M.sinirla(kok.t * 2 - 1, 0, 1); visible: opacity > 0
        Yazi { width: parent.width; text: M.isAdi(kok.is); font.pixelSize: 15; font.weight: Font.Bold; elide: Text.ElideMiddle }
        Yazi {
            width: parent.width; font.pixelSize: 13; color: kok.durum === "hata" ? Tema.kirmizi : Tema.soluk
            text: M.isAltYazi(kok.is)
        }
    }
    Yazi {
        anchors { right: parent.right; rightMargin: kok.durdurulur ? 64 : 20; verticalCenter: parent.verticalCenter }
        text: "%" + (kok.is?.yuzde ?? 0); font.pixelSize: 17; font.weight: Font.Bold; color: kok.renk
        opacity: kok.durum === "bitti" || kok.durum === "hata" || kok.durum === "iptal" ? 0 : M.sinirla(kok.t * 2 - 1, 0, 1); visible: opacity > 0
    }
    Row {
        id: dugmeler
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 6
        opacity: M.sinirla(kok.t * 2 - 1, 0, 1); visible: kok.hedefVar && opacity > 0
        YaziDugme { yazi: "Klasörü göster"; visible: !kok.klasor; onTiklandi: kok.kaynak.cagir("KlasordeGoster", [kok.is.hedef]) }
        YaziDugme {
            yazi: kok.klasor ? "Klasörü aç" : "Aç"; zemin: Tema.vurgu; zeminUst: Tema.vurguUst; renk: Tema.murekkep; ilkSecim: true
            onTiklandi: Qt.openUrlExternally(kok.is.hedef)
        }
    }
    Yuvarlak {
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        simge: "dur"
        opacity: M.sinirla(kok.t * 2 - 1, 0, 1); visible: kok.durdurulur && opacity > 0
        onTiklandi: kok.kaynak.durdur(kok.is)
    }
}
