import QtQuick
import "mantik.js" as M

Item {
    id: kok
    required property var kaynak         // Sayac
    property bool genis: false
    readonly property real t: M.sinirla((height - Tema.mini) / (76 - Tema.mini), 0, 1.1)
    readonly property var dongu: kaynak.dongu
    readonly property color renk: kaynak.molada ? Tema.yazi : Tema.vurgu
    // Döngüde altta tur çizgisi var; diğer içerik biraz yukarı kayar.
    readonly property real pay: dongu ? 9 * M.sinirla(t, 0, 1) : 0
    implicitWidth: genis ? 372 : Math.ceil(olcu.advanceWidth) + 50
    implicitHeight: genis ? (dongu ? 96 : 76) : Tema.mini
    TextMetrics { id: olcu; font.family: Tema.aile; font.features: ({ "tnum": 1 }); font.pixelSize: 14; font.weight: Font.Bold; text: M.saatYaz(kok.kaynak.kalan).replace(/\d/g, "0") }

    Halka {
        id: halka
        width: 18 + 26 * kok.t; height: width
        x: 7 + 9 * kok.t; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: -kok.pay }
        kalinlik: 3 + 1.5 * kok.t
        oran: kok.kaynak.toplam > 0 ? kok.kaynak.kalan / kok.kaynak.toplam : 0
        renk: kok.renk
        Simge { anchors.centerIn: parent; ad: kok.kaynak.durdu ? "duraklat" : "zil"; boy: 22; renk: kok.renk; opacity: M.sinirla(kok.t * 2 - 1, 0, 1) }
    }
    Yazi {
        x: halka.x + halka.width + 8 + 6 * kok.t
        y: (kok.height - height) / 2 - 9 * M.sinirla(kok.t, 0, 1) - kok.pay
        sayi: true; text: M.saatYaz(kok.kaynak.kalan)
        font.pixelSize: 14 + 12 * Math.min(1, kok.t); font.weight: Font.Bold
        color: kok.kaynak.durdu ? Tema.soluk : Tema.yazi
        elide: Text.ElideNone
    }
    Yazi {
        x: 74; y: 46; font.pixelSize: 13; color: Tema.soluk
        text: kok.kaynak.durdu ? "Duraklatıldı" : kok.dongu ? (kok.kaynak.molada ? "Mola" : "Çalışma") + ", tur " + kok.dongu.tur + " / " + kok.dongu.turlar : Math.round(kok.kaynak.toplam / 60) + " dakikadan geriye"
        opacity: M.sinirla(kok.t * 2 - 1, 0, 1); visible: opacity > 0
    }
    Row {
        x: 16; y: 77; spacing: 6
        opacity: M.sinirla(kok.t * 2 - 1, 0, 1); visible: !!kok.dongu && opacity > 0
        Repeater {
            model: kok.dongu?.turlar ?? 0
            Cubuk {
                required property int index
                readonly property int tur: kok.dongu?.tur ?? 0
                width: (kok.implicitWidth - 32 - 6 * ((kok.dongu?.turlar ?? 1) - 1)) / (kok.dongu?.turlar ?? 1)
                height: 6; renk: Tema.vurgu
                oran: index + 1 < tur || (index + 1 === tur && kok.kaynak.molada) ? 1 : index + 1 > tur ? 0 : 1 - kok.kaynak.kalan / Math.max(1, kok.kaynak.toplam)
            }
        }
    }
    Row {
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter; verticalCenterOffset: -kok.pay }
        spacing: 8
        opacity: M.sinirla(kok.t * 2 - 1, 0, 1); visible: opacity > 0
        YaziDugme { width: 50; height: 36; yazi: "+1"; visible: !kok.dongu; onTiklandi: kok.kaynak.ekle(1) }
        Yuvarlak { simge: "sonraki"; visible: !!kok.dongu; onTiklandi: kok.kaynak.atla() }
        Yuvarlak { simge: kok.kaynak.durdu ? "oynat" : "duraklat"; onTiklandi: kok.kaynak.duraklat() }
        Yuvarlak { simge: "carpi"; onTiklandi: kok.kaynak.iptal() }
    }
}
