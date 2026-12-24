import QtQuick

// İlerleme halkası.
Canvas {
    id: kok
    property real oran: 0
    property color renk: Tema.vurgu
    property color iz: Tema.iz
    property real kalinlik: 3
    property real cizilen: oran
    Behavior on cizilen { NumberAnimation { duration: Tema.orta; easing.type: Easing.OutCubic } }
    implicitWidth: 20; implicitHeight: 20
    onCizilenChanged: requestPaint()
    onRenkChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"), o = width / 2, r = o - kalinlik / 2 - 0.5
        c.reset()
        c.lineWidth = kalinlik
        c.strokeStyle = iz
        c.beginPath(); c.arc(o, o, r, 0, 2 * Math.PI); c.stroke()
        if (cizilen <= 0.005) return
        c.lineCap = "round"
        c.strokeStyle = renk
        c.beginPath(); c.arc(o, o, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.min(1, cizilen)); c.stroke()
    }
}
