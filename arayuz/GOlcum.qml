import QtQuick

// Ses, parlaklık, pil: kısa gösterim.
Item {
    id: kok
    property string simge: "ses"
    property real oran: 0                // -1: çubuk yok
    property string yazi
    property color renk: Tema.yazi
    property string ornek: ""            // seçilen renk
    readonly property bool cubuklu: oran >= 0
    implicitWidth: cubuklu ? 250 : Math.min(360, yaziOge.implicitWidth + 62)
    implicitHeight: Math.max(36, Tema.mini)
    Kutu { visible: kok.ornek !== ""; x: 13; width: 20; height: 20; radius: 6; anchors.verticalCenter: parent.verticalCenter; color: kok.ornek || "transparent"; border { width: 1; color: Tema.soluk } }
    Simge { visible: kok.ornek === ""; x: 14; anchors.verticalCenter: parent.verticalCenter; ad: kok.simge; boy: 20; renk: kok.renk }
    Cubuk {
        visible: kok.cubuklu
        x: 46; width: parent.width - 46 - 62; anchors.verticalCenter: parent.verticalCenter
        oran: kok.oran; renk: kok.renk; sure: Tema.kisa
    }
    Yazi {
        id: yaziOge
        anchors.verticalCenter: parent.verticalCenter
        x: kok.cubuklu ? parent.width - width - 18 : 44
        text: kok.yazi; font.weight: Font.Bold
    }
}
