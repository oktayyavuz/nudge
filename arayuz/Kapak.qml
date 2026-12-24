import QtQuick

// Şarkı kapağı. Yüklenemezse sade bir nota gösterir. Köşeler, hapın rengindeki çerçeveyle yuvarlanır.
Item {
    id: kok
    property url kaynak
    property real yaricap: 8
    Kutu {
        anchors.fill: parent; radius: kok.yaricap; color: Tema.yuzeyUst
        visible: resim.status !== Image.Ready
        Simge { anchors.centerIn: parent; ad: "nota"; boy: Math.round(parent.width * 0.55); renk: Tema.yazi }
    }
    Item {
        anchors.fill: parent; clip: true
        visible: resim.status === Image.Ready
        Image {
            id: resim
            anchors.fill: parent
            source: kok.kaynak
            sourceSize: Qt.size(192, 192)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true; mipmap: true; smooth: true
        }
        Kutu {
            readonly property real k: Math.ceil(kok.yaricap * 0.5) + 1
            anchors.fill: parent; anchors.margins: -k
            radius: kok.yaricap + k
            color: "transparent"; border.width: k; border.color: Tema.hap
        }
    }
}
