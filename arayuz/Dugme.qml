import QtQuick

// Görünmez dokunma alanı. Çocukları neyse o görünür.
Item {
    id: dugme
    readonly property bool uzerinde: Dokunma.uzerindeki === dugme
    readonly property bool basili: Dokunma.basilan === dugme && uzerinde
    property bool klavye: true           // ok tuşlarıyla gelinebilir mi
    property bool ilkSecim: false        // klavyeyle açılınca önce burası seçilsin
    property var tasinir: []             // sürüklenince taşınacak raf dosyaları
    property real kose: height / 2       // odak halkası için
    property real halkaPay: 4
    property color halkaRengi: Tema.yazi
    property bool kaydirilir: false      // basılı tutup sürüklenince kaydi gelir
    signal kaydi(real x)
    signal tiklandi(real x, real y)
    signal cevrildi(int adim)
    Component.onCompleted: Dokunma.ekle(dugme)
    Component.onDestruction: Dokunma.cikar(dugme)
    Kutu {
        z: 10; visible: Dokunma.odak === dugme
        anchors.fill: parent; anchors.margins: -dugme.halkaPay
        radius: dugme.kose + dugme.halkaPay
        color: "transparent"; border { width: 2; color: dugme.halkaRengi }
    }
}
