import QtQuick

// Yalnız çalarken ve görünürken kare ister.
Item {
    id: kok
    property bool calisiyor: false
    property color renk: Tema.vurgu
    property int adet: 4
    property real kalinlik: 3
    property real zaman: 0
    readonly property bool canli: calisiyor && visible && !Tema.duragan
    implicitWidth: adet * kalinlik + (adet - 1) * 2.5
    implicitHeight: 16
    // Saniyede 30 kare bu boyda akıcı duruyor, 60'ın yarısı kadar iş yapıyor.
    Timer { interval: 33; repeat: true; running: kok.canli; onTriggered: kok.zaman += 0.033 }
    Repeater {
        model: kok.adet
        Rectangle {
            required property int index
            readonly property real dalga: 0.5 + 0.28 * Math.sin(kok.zaman * (7.1 + index * 1.9) + index * 2.1) + 0.22 * Math.sin(kok.zaman * (4.3 + index * 1.3) + index * 4.4)
            x: index * (kok.kalinlik + 2.5)
            width: kok.kalinlik; radius: width / 2
            height: kok.calisiyor ? Math.max(kok.kalinlik, kok.height * (kok.canli ? 0.18 + 0.82 * dalga : [0.5, 0.9, 0.65, 0.4, 0.7][index % 5])) : kok.kalinlik
            anchors.verticalCenter: parent.verticalCenter
            color: kok.renk
        }
    }
}
