import QtQuick
import "mantik.js" as M

// Kaçan bildirimler. Tekerlekle kayar; tıklayınca uygulaması açılır, o yoksa metnin tamamı görünür.
Item {
    id: kok
    required property var kaynak         // Gecmis
    property date simdi
    signal geri()
    property int ilk: 0
    property int acik: -1
    readonly property int sigan: 5
    readonly property int adet: kaynak.liste.length
    readonly property int enIlk: Math.max(0, adet - sigan)
    onEnIlkChanged: ilk = Math.min(ilk, enIlk)
    function kay(a) { ilk = M.sinirla(ilk - a, 0, enIlk) }
    implicitWidth: 400
    implicitHeight: 12 + 32 + 8 + (adet ? liste.implicitHeight : 44) + 12

    Baslik {
        x: 16; y: 12; width: parent.implicitWidth - 32; yazi: "Kaçan bildirimler"
        onGeri: kok.geri()
        YaziDugme { height: 32; yazi: "Temizle"; visible: kok.adet > 0; onTiklandi: { kok.kaynak.temizle(); kok.geri() } }
    }
    Yazi { visible: !kok.adet; x: 16; y: 60; text: "Hepsine baktın."; color: Tema.soluk }
    Column {
        id: liste
        x: 10; y: 52; width: parent.implicitWidth - 20
        Repeater {
            model: kok.kaynak.liste.slice(kok.ilk, kok.ilk + kok.sigan)
            Dugme {
                id: s
                required property var modelData
                required property int index
                readonly property bool uzun: kok.acik === modelData.kimlik
                width: liste.width; height: Math.max(54, yazilar.implicitHeight + 14); kose: Tema.kose; halkaPay: 0
                onCevrildi: a => kok.kay(a)
                onTiklandi: if (modelData.varsayilan) kok.kaynak.ac(modelData); else kok.acik = uzun ? -1 : modelData.kimlik
                Kutu { anchors.fill: parent; radius: Tema.kose; color: Tema.yuzey; visible: s.uzerinde || sil.uzerinde }
                Cizgi { x: 52; width: parent.width - 58; visible: s.index > 0 && !s.uzerinde }
                UygulamaSimge { x: 6; y: 10; width: 34; height: 34; simgeler: s.modelData.simgeler; uygulama: s.modelData.uygulama || s.modelData.baslik }
                Column {
                    id: yazilar
                    x: 52; y: 7; width: parent.width - x - 40
                    Item {
                        width: parent.width; height: 20
                        Yazi { width: parent.width - zaman.width - 8; text: s.modelData.baslik || s.modelData.uygulama; font.weight: Font.DemiBold }
                        Yazi { id: zaman; anchors.right: parent.right; text: M.zamanOnce(s.modelData.zaman, +kok.simdi); font.pixelSize: 13; color: Tema.soluk }
                    }
                    Yazi {
                        width: parent.width; text: s.modelData.metin || s.modelData.uygulama; font.pixelSize: 13; color: Tema.soluk
                        wrapMode: s.uzun ? Text.Wrap : Text.NoWrap; maximumLineCount: s.uzun ? 6 : 1
                    }
                }
                Yuvarlak {
                    id: sil
                    anchors { right: parent.right; rightMargin: 4; top: parent.top; topMargin: 4 }
                    width: 32; height: 32; simge: "carpi"; simgeBoy: 14; zemin: "transparent"
                    renk: uzerinde ? Tema.yazi : Tema.soluk
                    onCevrildi: a => kok.kay(a)
                    onTiklandi: kok.kaynak.cikar(s.modelData.kimlik)
                }
            }
        }
    }
}
