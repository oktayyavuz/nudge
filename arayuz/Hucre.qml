import QtQuick

// Simge ve altında adı: açılıp kapanan düğme ya da araç.
Dugme {
    id: kok
    property string simge
    property string yazi
    property bool acik: false
    implicitWidth: 64; implicitHeight: 62
    kose: Tema.kose; halkaPay: 0
    Kutu {
        id: kutu
        anchors { top: parent.top; topMargin: 2; horizontalCenter: parent.horizontalCenter }
        width: 48; height: 36; radius: Tema.kose
        color: kok.acik ? (kok.uzerinde ? Tema.vurguUst : Tema.vurgu) : kok.uzerinde ? Tema.yuzeyUst : Tema.yuzey
        scale: kok.basili ? 0.94 : 1
        Behavior on color { ColorAnimation { duration: Tema.kisa } }
        Behavior on scale { NumberAnimation { duration: Tema.kisa; easing.type: Easing.OutCubic } }
        Simge { anchors.centerIn: parent; ad: kok.simge; boy: 20; renk: kok.acik ? Tema.murekkep : Tema.yazi }
    }
    Yazi {
        anchors { top: kutu.bottom; topMargin: 4; horizontalCenter: parent.horizontalCenter }
        width: Math.min(implicitWidth, parent.width - 2)
        text: kok.yazi; font.pixelSize: 13; color: kok.acik ? Tema.yazi : Tema.soluk
    }
}
