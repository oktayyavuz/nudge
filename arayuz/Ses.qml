import QtQuick
import org.kde.plasma.private.volume as V

// Ses çıkışı ve düzeyi (Plasma'nın ses modülü). Yalnız panel açıkken yüklenir.
Item {
    id: kok
    readonly property var cikis: V.PreferredDevice.sink
    readonly property bool var_: !!cikis && cikis.name !== "auto_null"
    readonly property real tam: 65536    // PulseAudio'da %100
    readonly property real oran: var_ ? cikis.volume / tam : 0
    readonly property bool sessiz: var_ && cikis.muted
    readonly property alias cikislar: satirlar.liste
    function ayarla(o) { if (!var_) return; cikis.volume = Math.round(o * tam); if (o > 0 && cikis.muted) cikis.muted = false }
    function sustur() { if (var_) cikis.muted = !cikis.muted }
    Instantiator {
        id: satirlar
        property var liste: []
        function topla() { const l = []; for (let i = 0; i < count; ++i) { const s = objectAt(i)?.aygit; if (s && s.name !== "auto_null") l.push(s) } liste = l }
        model: V.SinkModel {}
        delegate: QtObject { required property var model; readonly property var aygit: model.PulseObject }
        onObjectAdded: Qt.callLater(topla)
        onObjectRemoved: Qt.callLater(topla)
    }
}
