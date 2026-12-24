import QtQuick
import QtQuick.Window

// Yuvarlak köşeli kutu. Kesirli ekran ölçeğinde (1,25 gibi) Rectangle'ın köşeleri işlemciyle
// çizimde bir piksel kayıyor; o zaman aynı şekli Canvas çizer.
Item {
    id: kok
    component Kenar: QtObject { property int width: 0; property color color: "transparent" }
    property color color: "transparent"
    property real radius: 0
    readonly property Kenar border: Kenar {}
    // Screen.devicePixelRatio tam sayıya yuvarlanıyor; gerçek oran pencerede (Qt 6.11+).
    readonly property bool kesirli: (Window.window?.devicePixelRatio ?? 1) % 1 !== 0
    Loader { anchors.fill: parent; sourceComponent: kok.kesirli ? cizilen : duz }
    Component { id: duz; Rectangle { color: kok.color; radius: kok.radius; border { width: kok.border.width; color: kok.border.color } } }
    Component {
        id: cizilen
        Canvas {
            readonly property var iz: [kok.color, kok.radius, kok.border.width, kok.border.color]
            onIzChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"), k = kok.border.width, r = Math.min(kok.radius, width / 2, height / 2)
                c.reset()
                function yol(p) { c.beginPath(); c.roundedRect(p, p, width - 2 * p, height - 2 * p, Math.max(0, r - p), Math.max(0, r - p)) }
                if (kok.color.a > 0) { yol(0); c.fillStyle = kok.color; c.fill() }
                if (k > 0) { yol(k / 2); c.lineWidth = k; c.strokeStyle = kok.border.color; c.stroke() }
            }
        }
    }
}
