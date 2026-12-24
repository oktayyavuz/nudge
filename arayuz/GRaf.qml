import QtQuick
import "mantik.js" as M

// Dosya rafı: mini halde sayfa simgesi + sayı, genişte dosyalar.
Item {
    id: kok
    required property var kaynak         // Raf
    property bool genis: false
    property bool surukleniyor: false
    readonly property var liste: kaynak.gorunen
    readonly property int adet: liste.length
    readonly property int sigan: 5
    // Az dosyada kutular genişler, adlar daha rahat okunur
    readonly property int kutuG: Math.min(124, Math.floor((384 + 4) / Math.max(1, Math.min(sigan, adet))) - 4)
    property int ilk: 0
    readonly property int enIlk: Math.max(0, adet - sigan)
    onEnIlkChanged: ilk = Math.min(ilk, enIlk)
    onGenisChanged: if (genis) kaynak.yokla()
    readonly property real t: M.sinirla((height - 60) / 70, 0, 1)
    readonly property bool bos: adet === 0

    implicitWidth: genis ? (bos ? 280 : 412) : sayi.implicitWidth + 48
    implicitHeight: genis ? (bos ? 84 : 164) : Tema.mini

    // Mini
    Item {
        anchors.fill: parent
        opacity: M.sinirla(1 - (kok.height - Tema.mini) / 20, 0, 1); visible: opacity > 0
        Simge { x: 10; anchors.verticalCenter: parent.verticalCenter; ad: "raf"; boy: 18; renk: Tema.vurgu }
        Yazi { id: sayi; x: 36; anchors.verticalCenter: parent.verticalCenter; text: kok.adet; sayi: true; font.weight: Font.Bold }
    }

    // Boş rafın üstüne dosya getirildi
    Row {
        anchors.centerIn: parent; spacing: 12
        visible: kok.genis && kok.bos
        Simge { ad: "raf"; boy: 32; renk: Tema.vurgu; anchors.verticalCenter: parent.verticalCenter }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Yazi { text: kok.surukleniyor ? "Buraya bırak" : "Raf boş"; font.pixelSize: 17; font.weight: Font.Bold }
            Yazi { text: kok.surukleniyor ? "Dosya burada beklesin" : "Bir dosyayı buraya sürükle"; font.pixelSize: 13; color: Tema.soluk }
        }
    }

    Item {
        anchors.fill: parent
        opacity: kok.bos ? 0 : kok.t; visible: opacity > 0
        Row {
            x: 14; y: 14; spacing: 4
            Repeater {
                model: kok.liste.slice(kok.ilk, kok.ilk + kok.sigan)
                Dugme {
                    id: d
                    required property var modelData
                    width: kok.kutuG; height: 92; kose: Tema.kose; halkaPay: 0
                    tasinir: modelData.var_ ? [modelData] : []
                    onCevrildi: a => kok.ilk = M.sinirla(kok.ilk - a, 0, kok.enIlk)
                    onTiklandi: if (modelData.var_) Qt.openUrlExternally(modelData.url)
                    Kutu { anchors.fill: parent; radius: Tema.kose; color: Tema.yuzey; opacity: d.uzerinde ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Tema.kisa } } }
                    DosyaSimge {
                        x: (parent.width - width) / 2; y: 6; width: 48; height: 54
                        dosya: d.modelData; opacity: d.modelData.var_ ? 1 : 0.35
                    }
                    Yazi {
                        x: 4; y: 66; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter
                        text: d.modelData.var_ ? d.modelData.ad : "Yok"; font.pixelSize: 13; elide: Text.ElideMiddle
                        color: d.modelData.var_ ? Tema.yazi : Tema.vurgu
                    }
                }
            }
        }
        Item {
            x: 14; width: parent.width - 28; y: 114; height: 36
            Yazi {
                visible: kok.surukleniyor
                anchors.verticalCenter: parent.verticalCenter; x: 6
                text: "Buraya bırak, rafa eklensin"; font.weight: Font.DemiBold; color: Tema.vurgu
            }
            YaziDugme {
                visible: !kok.surukleniyor
                height: 36; enFazla: 260
                readonly property var olan: kok.liste.filter(d => d.var_)
                tasinir: olan
                yazi: kok.adet === 1 ? "Buradan sürükle" : olan.length + " dosyayı birden sürükle"
                zemin: Tema.vurgu; zeminUst: Tema.vurguUst; renk: Tema.murekkep
                enabled: olan.length > 0
                klavye: false
            }
            Row {
                anchors.right: parent.right; spacing: 4; visible: !kok.surukleniyor
                Yuvarlak { width: 32; height: 36; simge: "sola"; zemin: Tema.hap; visible: kok.enIlk > 0; enabled: kok.ilk > 0; onTiklandi: kok.ilk = Math.max(0, kok.ilk - kok.sigan) }
                Yuvarlak { width: 32; height: 36; simge: "saga"; zemin: Tema.hap; visible: kok.enIlk > 0; enabled: kok.ilk < kok.enIlk; onTiklandi: kok.ilk = Math.min(kok.enIlk, kok.ilk + kok.sigan) }
                YaziDugme { height: 36; yazi: "Boşalt"; onTiklandi: kok.kaynak.bosalt() }
            }
        }
    }
}
