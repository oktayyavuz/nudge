import QtQuick
import org.kde.plasma.private.mpris as Mpris
import "mantik.js" as M

// Çalan şarkı. Oynatıcıları KDE'nin kendi modeli bulur ve etkin olanı seçer.
Item {
    id: kok
    width: 1; height: 1; clip: true      // renk için kullanılan tuval hapın arkasında tek nokta kalsın
    readonly property var oynatici: model.currentPlayer
    readonly property bool caliyor: !!oynatici && oynatici.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property string ad: oynatici?.track ?? ""
    readonly property string sanatci: oynatici?.artist ?? ""
    readonly property string kapak: oynatici?.artUrl ?? ""
    readonly property string uygulama: oynatici?.identity ?? ""
    readonly property real sure: (oynatici?.length ?? 0) / 1e6
    readonly property real konum: (oynatici?.position ?? 0) / 1e6
    readonly property bool sarilir: !!oynatici && oynatici.canSeek && sure > 0
    property color renk: Tema.vurgu
    // Duraklatılınca hap hemen küçülmesin; devam etmek için biraz bekler.
    property bool bekliyor: false
    readonly property bool gorunur: !!oynatici && ad !== "" && (caliyor || bekliyor)
    property bool izle: false            // ilerleme görünürken konumu tazele
    property string _son: ""
    signal degisti()

    function sar(oran) { if (sarilir) oynatici.position = Math.round(oran * sure * 1e6) }

    onCaliyorChanged: {
        bekliyor = !caliyor && !!oynatici
        if (caliyor) haber.restart()
    }
    onAdChanged: haber.restart()
    onSanatciChanged: haber.restart()
    onIzleChanged: if (izle) oynatici?.updatePosition()

    // Oynatıcılar ad, sanatçı ve kapağı parça parça yollar; durulunca bir kez haber ver.
    Timer {
        id: haber; interval: 250
        onTriggered: {
            const anahtar = kok.ad + "\n" + kok.sanatci
            if (!kok.caliyor || !kok.ad || anahtar === kok._son) return
            kok._son = anahtar
            kok.degisti()
        }
    }
    Timer { interval: 20000; running: kok.bekliyor; onTriggered: kok.bekliyor = false }
    Timer { interval: 1000; repeat: true; running: kok.izle && kok.caliyor; triggeredOnStart: true; onTriggered: kok.oynatici?.updatePosition() }

    Mpris.Mpris2Model { id: model }

    // Birden çok oynatıcı varsa sıradakine geç. İlk satır KDE'nin "kendiliğinden seç" satırıdır.
    readonly property int adet: Math.max(0, satirlar.count - 1)
    function sonrakiOynatici() {
        if (adet < 2) return
        let i = model.currentIndex
        if (i === 0) for (let j = 1; j <= adet; ++j) if (satirlar.objectAt(j)?.model.identity === uygulama) { i = j; break }
        model.currentIndex = i % adet + 1
        bekliyor = true
    }
    Instantiator { id: satirlar; model: model; delegate: QtObject { required property var model } }

    readonly property bool karisir: !!oynatici && oynatici.canControl && oynatici.shuffle !== Mpris.ShuffleStatus.Unknown
    readonly property bool karisik: karisir && oynatici.shuffle === Mpris.ShuffleStatus.On
    function karistir() { oynatici.shuffle = karisik ? Mpris.ShuffleStatus.Off : Mpris.ShuffleStatus.On }
    readonly property bool yinelenir: !!oynatici && oynatici.canControl && oynatici.loopStatus !== Mpris.LoopStatus.Unknown
    // "", "liste", "bir"
    readonly property string yineleme: !yinelenir ? "" : oynatici.loopStatus === Mpris.LoopStatus.Track ? "bir" : oynatici.loopStatus === Mpris.LoopStatus.Playlist ? "liste" : ""
    function yinele() { oynatici.loopStatus = yineleme === "" ? Mpris.LoopStatus.Playlist : yineleme === "liste" ? Mpris.LoopStatus.Track : Mpris.LoopStatus.None }
    readonly property real sesi: oynatici?.volume ?? 0
    readonly property bool sesiVar: !!oynatici && oynatici.canControl
    function sesAyarla(o) { oynatici.volume = o }

    // Kapağın 24x24 küçüğünden canlı bir renk seçilir.
    Canvas {
        id: tuval
        width: 24; height: 24
        property string yuklenen: ""
        function yenile() {
            if (yuklenen) unloadImage(yuklenen)
            yuklenen = kok.kapak
            if (!yuklenen) kok.renk = Tema.vurgu
            else if (isImageLoaded(yuklenen)) requestPaint()
            else loadImage(yuklenen)
        }
        Connections { target: kok; function onKapakChanged() { tuval.yenile() } }
        onAvailableChanged: if (available) yenile()
        onImageLoaded: requestPaint()
        onPaint: {
            if (!yuklenen || !isImageLoaded(yuklenen)) return
            const c = getContext("2d")
            c.clearRect(0, 0, 24, 24)
            c.drawImage(yuklenen, 0, 0, 24, 24)
            const r = M.canliRenk(c.getImageData(0, 0, 24, 24).data)
            kok.renk = r ? Qt.hsla(r.h, r.s, r.l, 1) : Tema.vurgu
        }
    }
}
