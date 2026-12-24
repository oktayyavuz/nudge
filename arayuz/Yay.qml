import QtQuick
import "mantik.js" as M

// Hızını koruyan yay: hedef yolda değişirse hareket kopmaz. Durunca hiç kare istemez.
QtObject {
    id: yay
    property real hedef: 0
    property real deger: 0
    property real hiz: 0
    property real sertlik: 260
    property real sonum: 24
    property bool hazir: false
    readonly property bool hareketli: kare.running

    onHedefChanged: {
        if (!hazir || Tema.duragan) { deger = hedef; hiz = 0; return }
        if (Math.abs(hedef - deger) > 0.01) kare.start()
    }
    Component.onCompleted: { deger = hedef; hazir = true }

    property FrameAnimation _kare: FrameAnimation {
        id: kare
        onTriggered: {
            const s = M.yay(yay.deger, yay.hiz, yay.hedef, yay.sertlik, yay.sonum, frameTime / Dokunma.yavaslat)
            if (s.durdu) { yay.hiz = 0; yay.deger = yay.hedef; stop() }
            else { yay.hiz = s.v; yay.deger = s.x }
        }
    }
}
