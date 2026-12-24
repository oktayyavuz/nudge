import QtQuick

Dugme {
    id: kok
    property string yazi
    property color zemin: Tema.yuzey
    property color zeminUst: Tema.yuzeyUst
    property color renk: Tema.yazi
    property real enFazla: 180
    property real koseR: Tema.kose
    kose: koseR
    implicitWidth: Math.min(enFazla, Math.ceil(m.advanceWidth) + 30)
    implicitHeight: 34
    TextMetrics { id: m; font: yaziOge.font; text: kok.yazi }
    Kutu {
        anchors.fill: parent
        radius: kok.koseR
        color: kok.uzerinde ? kok.zeminUst : kok.zemin
        scale: kok.basili ? 0.95 : 1
        Behavior on color { ColorAnimation { duration: Tema.kisa } }
        Behavior on scale { NumberAnimation { duration: Tema.kisa; easing.type: Easing.OutCubic } }
        Yazi {
            id: yaziOge
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width - 14)
            text: kok.yazi; color: kok.renk; font.weight: Font.DemiBold
        }
    }
}
