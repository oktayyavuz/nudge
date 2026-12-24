import QtQuick
import "mantik.js" as M

// Kronometre: mini halde süre, genişte düğmeler.
Item {
    id: kok
    required property var kaynak         // Krono
    property bool genis: false
    readonly property real t: M.sinirla((height - Tema.mini) / (64 - Tema.mini), 0, 1)
    readonly property string yazi: M.saatYaz(kaynak.gecen / 1000)
    implicitWidth: genis ? 350 : Math.ceil(olcu.advanceWidth) + 46
    implicitHeight: genis ? 64 : Tema.mini
    onGenisChanged: kaynak.ince = genis
    Component.onCompleted: kaynak.ince = genis
    Component.onDestruction: kaynak.ince = false
    TextMetrics { id: olcu; font.family: Tema.aile; font.features: ({ "tnum": 1 }); font.pixelSize: 14; font.weight: Font.Bold; text: kok.yazi.replace(/\d/g, "0") }
    Simge { x: 10 + 8 * kok.t; anchors.verticalCenter: parent.verticalCenter; ad: "krono"; boy: 18 + 6 * kok.t; renk: Tema.vurgu }
    Yazi {
        x: 34 + 22 * kok.t; anchors.verticalCenter: parent.verticalCenter; sayi: true; elide: Text.ElideNone
        text: kok.yazi + (kok.genis ? "," + Math.floor(kok.kaynak.gecen / 100) % 10 : "")
        font.pixelSize: 14 + 10 * kok.t; font.weight: Font.Bold; color: kok.kaynak.calisiyor ? Tema.yazi : Tema.soluk
    }
    Row {
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } spacing: 6
        opacity: M.sinirla(kok.t * 2 - 1, 0, 1); visible: opacity > 0
        YaziDugme { height: 36; yazi: "Sıfırla"; onTiklandi: kok.kaynak.sifirla() }
        Yuvarlak { simge: kok.kaynak.calisiyor ? "duraklat" : "oynat"; ilkSecim: true; onTiklandi: kok.kaynak.duraklat() }
        Yuvarlak { simge: "carpi"; onTiklandi: kok.kaynak.kapat() }
    }
}
