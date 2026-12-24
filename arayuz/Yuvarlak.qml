import QtQuick

// Tek simgeli yuvarlak düğme.
Dugme {
    id: kok
    property string simge
    property color zemin: Tema.yuzey
    property color zeminUst: Tema.yuzeyUst
    property color renk: Tema.yazi
    property real simgeBoy: Math.round(width * 0.5)
    implicitWidth: 36; implicitHeight: 36
    opacity: enabled ? 1 : 0.4
    Kutu {
        anchors.fill: parent
        radius: height / 2
        color: kok.uzerinde ? kok.zeminUst : kok.zemin
        scale: kok.basili ? 0.92 : 1
        Behavior on color { ColorAnimation { duration: Tema.kisa } }
        Behavior on scale { NumberAnimation { duration: Tema.kisa; easing.type: Easing.OutCubic } }
        Simge { anchors.centerIn: parent; ad: kok.simge; boy: kok.simgeBoy; renk: kok.renk }
    }
}
