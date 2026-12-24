import QtQuick
import "mantik.js" as M

// Basılı tutup sürüklenen, tekerlek ve +/- ile de değişen çubuk.
Dugme {
    id: kok
    property real oran: 0
    property color renk: Tema.vurgu
    property real adim: 0.05
    property real kalinlik: 6
    signal ayarla(real oran)
    // Sürüklerken gelen eski değer çubuğu geri çekmesin
    property real tutulan: -1
    readonly property real gosterilen: tutulan >= 0 ? tutulan : M.sinirla(oran, 0, 1)
    kaydirilir: true
    implicitHeight: 32; kose: 8; halkaPay: 0
    function yaz(o) { tutulan = M.sinirla(o, 0, 1); birakma.restart(); ayarla(tutulan) }
    onKaydi: x => yaz((x - 7) / (width - 14))
    onCevrildi: a => yaz(gosterilen + a * adim)
    Timer { id: birakma; interval: 700; onTriggered: if (kok.basili) restart(); else kok.tutulan = -1 }
    Kutu { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: kok.kalinlik; radius: height / 2; color: Tema.iz }
    Kutu {
        anchors.verticalCenter: parent.verticalCenter
        width: topuz.x + 7; height: kok.kalinlik; radius: height / 2; color: kok.enabled ? kok.renk : Tema.soluk
    }
    Kutu {
        id: topuz
        x: Math.round(kok.gosterilen * (kok.width - 14)); anchors.verticalCenter: parent.verticalCenter
        width: 14; height: 14; radius: 7; color: Tema.yazi
        scale: kok.uzerinde || kok.basili ? 1.15 : 1
        Behavior on scale { NumberAnimation { duration: Tema.kisa } }
    }
}
