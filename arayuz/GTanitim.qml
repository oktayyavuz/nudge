import QtQuick

// İlk açılışta bir kez: nerede durduğunu ve ne yaptığını gösterir.
Item {
    id: kok
    signal ac()
    signal tamam()
    implicitWidth: 360
    implicitHeight: icerik.implicitHeight + 30
    Column {
        id: icerik
        x: 18; y: 14; width: parent.implicitWidth - 36; spacing: 4
        Yazi { text: "Nudge burada"; font.pixelSize: 18; font.weight: Font.Bold; bottomPadding: 4 }
        Repeater {
            model: [{ s: "disli", a: "Tıkla", b: "ses, Wi-Fi, araçlar" }, { s: "islemci", a: "Tekerleği çevir", b: "başka bilgi göster" }, { s: "raf", a: "Dosya bırak", b: "rafta beklesin" }]
            Item {
                required property var modelData
                width: icerik.width; height: 28
                Simge { anchors.verticalCenter: parent.verticalCenter; ad: modelData.s; boy: 20; renk: Tema.vurgu }
                Yazi { id: a; x: 32; anchors.verticalCenter: parent.verticalCenter; text: modelData.a; font.weight: Font.DemiBold }
                Yazi { anchors { left: a.right; leftMargin: 8; verticalCenter: parent.verticalCenter } text: modelData.b; color: Tema.soluk }
            }
        }
        Item {
            width: parent.width; height: 44
            Row {
                anchors { right: parent.right; bottom: parent.bottom } spacing: 8
                YaziDugme { yazi: "Tamam"; onTiklandi: kok.tamam() }
                YaziDugme { yazi: "Paneli aç"; zemin: Tema.vurgu; zeminUst: Tema.vurguUst; renk: Tema.murekkep; onTiklandi: kok.ac() }
            }
        }
    }
}
