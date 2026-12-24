import QtQuick

// Yatay ilerleme çubuğu.
Item {
    id: kok
    property real oran: 0
    property color renk: Tema.vurgu
    property real kalinlik: 6
    property int sure: Tema.orta
    property real cizilen: oran
    Behavior on cizilen { NumberAnimation { duration: kok.sure; easing.type: Easing.OutCubic } }
    implicitHeight: kalinlik
    Kutu { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: kok.kalinlik; radius: height / 2; color: Tema.iz }
    Kutu {
        anchors.verticalCenter: parent.verticalCenter
        height: kok.kalinlik; radius: height / 2; color: kok.renk
        width: kok.cizilen <= 0 ? 0 : Math.max(height, parent.width * Math.min(1, kok.cizilen))
        Behavior on color { ColorAnimation { duration: Tema.orta } }
    }
}
