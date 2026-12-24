import QtQuick

Item {
    id: kok
    required property var b
    property int bekleyen: 0
    property bool uzerinde: false
    signal eylem(string ad)
    signal kapat()                       // çarpı: Plasma'da da kapanır
    signal gizle()                       // yalnız haptan çekilir, geçmişte durur
    readonly property var eylemler: b?.eylemler ?? []
    readonly property var simgeler: b?.simgeler ?? []
    readonly property real yaziX: 74

    implicitWidth: 400
    implicitHeight: Math.max(76, yazilar.implicitHeight + 28) + (eylemler.length ? 46 : 0)

    // Bildirimin kendisine tıklamak uygulamayı açar.
    Dugme {
        anchors.fill: parent
        klavye: !!kok.b?.varsayilan; kose: 21; halkaPay: -3
        onTiklandi: kok.b?.varsayilan ? kok.eylem("") : kok.gizle()
    }
    UygulamaSimge { x: 16; y: 16; width: 42; height: 42; resim: kok.b?.resim ?? null; simgeler: kok.simgeler; uygulama: kok.b?.uygulama || kok.b?.baslik || "" }
    Column {
        id: yazilar
        x: kok.yaziX; y: 14; width: kok.implicitWidth - x - 48; spacing: 2
        Yazi {
            width: parent.width; font.pixelSize: 13; color: Tema.soluk
            text: (kok.b?.uygulama || "Bildirim") + (kok.bekleyen ? " · " + kok.bekleyen + " bildirim daha" : "")
        }
        Yazi { width: parent.width; text: kok.b?.baslik ?? ""; font.pixelSize: 15; font.weight: Font.Bold; visible: text !== "" }
        Yazi {
            width: parent.width; text: kok.b?.metin ?? ""; visible: text !== ""
            wrapMode: Text.Wrap; maximumLineCount: kok.uzerinde ? 7 : 2; lineHeight: 1.08; color: Tema.soluk
        }
    }
    Yuvarlak {
        anchors { right: parent.right; rightMargin: 10; top: parent.top; topMargin: 10 }
        width: 32; height: 32; simgeBoy: 18; simge: "carpi"; zemin: Tema.hap
        renk: uzerinde || kok.uzerinde ? Tema.yazi : Tema.soluk
        onTiklandi: kok.kapat()
    }
    Row {
        x: kok.yaziX; anchors { bottom: parent.bottom; bottomMargin: 14 }
        spacing: 8
        readonly property real pay_: (kok.implicitWidth - kok.yaziX - 16 - (kok.eylemler.length - 1) * 8) / Math.max(1, kok.eylemler.length)
        Repeater {
            model: kok.eylemler
            YaziDugme {
                required property var modelData
                required property int index
                enFazla: parent.pay_
                yazi: modelData.etiket
                zemin: index === 0 ? Tema.yazi : Tema.yuzey
                zeminUst: index === 0 ? "#ffffff" : Tema.yuzeyUst
                renk: index === 0 ? Tema.murekkep : Tema.yazi
                onTiklandi: kok.eylem(modelData.ad)
            }
        }
    }
}
