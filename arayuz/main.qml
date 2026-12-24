import QtQuick
import QtQuick.Window
import org.kde.layershell as Layer
import "mantik.js" as M
import "."

/* İki pencere var:
   - cizim: hapı çizer. Boyu sabittir, bu yüzden hap büyürken titremez. Fareyi hiç almaz.
   - dokunma: görünmezdir, tam hap kadardır, fareyi dinler. Dışında kalan her yer alttaki pencerenindir. */
Kok {
    id: kok

    readonly property var ekran: {
        const l = Application.screens
        for (const e of l) if (e.name === Ayar.ekran) return e
        return l[0] ?? null
    }
    readonly property int ekranG: ekran?.width ?? 1920
    // Plasma'nın göstergesini biz kapattıysak tam ekranda da ses ve parlaklık kısaca görünür.
    readonly property bool gizli: cekiliyor || pencereler.tamEkran && !(susturucu.gosterge && olay === "olcum")
    readonly property bool acilsin: !gizli && !tasiniyor
    property bool cekiliyor: false       // ekran görüntüsü alınırken kendimiz çıkmayalım
    // Ekran değişince pencereler kapanıp yeni ekranda açılır.
    readonly property string ekranAdi: ekran?.name ?? ""
    property bool tasiniyor: false
    onEkranAdiChanged: if (hazir) tazele()
    // Pencereleri kapatıp yeniden açar: yeni ekrana geçer, panelin önüne çıkar.
    function tazele() { tasiniyor = true; tasima.restart() }
    // Ekran kapanıp açılınca KWin pencereyi kapatabilir; görünmesi gerekiyorsa geri getir.
    Connections { target: cizim; function onVisibleChanged() { if (!cizim.visible && kok.acilsin) bekci.restart() } }
    Connections { target: dokunma; function onVisibleChanged() { if (!dokunma.visible && kok.acilsin) bekci.restart() } }
    Timer { id: bekci; interval: 800; onTriggered: if (kok.acilsin && !(cizim.visible && dokunma.visible)) { kok.tazele(); restart() } }
    // KWin, "Masaüstünü göster"de (Meta+D) yalnız bu türdeki katman pencerelerini saklamaz.
    // Yer ayırmayız (exclusionZone), pencerelerin yerleşimi değişmez.
    readonly property string kapsam: "dock"
    property bool hazir: false
    Component.onCompleted: hazir = true
    Timer { id: tasima; interval: 120; onTriggered: kok.tasiniyor = false }

    // --- Kaynaklar -------------------------------------------------------------------------
    Sayac {
        id: sayac
        onDoldu: { kok.panelBirak(); if (Ayar.sayacSesi) isler.cagir("Cal") }
        onEvreDegisti: { if (Ayar.sayacSesi) isler.cagir("Cal"); if (!kok.olayAc("evre", 8000)) return; if (kok.panel === "menu") kok.panel = "" }
    }
    Isler {
        id: isler
        acik: Ayar.isler
        onBasladi: is => kok.isOlayi(is, 4000)
        onBitti: is => kok.isOlayi(is, 3500)
        onSayacIstendi: dk => { sayac.baslat(dk); kok.panel = "" }
        onPanelIstendi: ad => { if (["kronometre", "renk", "goruntu-alan", "goruntu-tam"].includes(ad)) kok.arac(ad); else kok.klavyeAc(ad === "ac" ? "" : ad) }
        onAyarDegisti: (ad, deger) => { if (typeof Ayar[ad] === typeof deger) Ayar[ad] = deger }
        onGoruntuAlindi: (yol, hata) => {
            kok.cekiliyor = false
            if (hata) kok.haber("carpi", hata, Tema.kirmizi)
            else if (yol && Ayar.raf) { raf.ekle([M.yolUrl(yol)]); kok.tercih = "raf"; kok.haber("raf", "Ekran görüntüsü rafta", Tema.vurgu) }
            else if (yol) kok.haber("tamam", "Ekran görüntüsü kaydedildi", Tema.vurgu)
        }
        onRenkSecildi: (renk, panoda) => { if (renk) kok.haber("damlalik", renk + (panoda ? " panoda" : ""), Tema.yazi, renk) }
        onDonguIstendi: (o, m) => { sayac.donguBaslat(o, m); kok.panel = "" }
        kullanimAcik: Ayar.kullanim
        onKullanmayaBasladi: k => {
            if (!kok.panel) kok.goster("kullanim", 3500, k.tur, -1, M.kullanimYazi(k), Tema.kirmizi)
        }
        onKullananlarChanged: if (!kullananlar.length && kok.panel === "kullananlar") kok.panel = ""
        onGosterge: c => sistem.gosterge(c)
        onSessizDegisti: s => bildirimler.baskasiSessiz = s
    }
    Raf { id: raf; isler: isler; acik: Ayar.raf }
    Susturucu {
        id: susturucu
        isler: isler; bildirimler: bildirimler
        onGeriAcildi: {
            kok.haber("bilgi", "Plasma baloncukları geri açıldı", Tema.yazi)
        }
    }
    Bildirimler {
        id: bildirimler
        acik: Ayar.bildirimler
        bizSusturduk: susturucu.tutuluyor
        ekranPaylasiliyor: isler.kullananlar.some(k => k.tur === "ekran")
        onGeldi: b => kok.bildirimEkle(b)
        onGitti: k => kok.bildirimSil(k)
        onSessizGeldi: b => gecmis.ekle(b)
    }
    Gecmis { id: gecmis; acik: Ayar.gecmis && Ayar.bildirimler }
    Kontrol { id: kontrol; isler: isler; acik: kok.panel === "merkez" }
    Krono { id: krono }
    Panel { id: ustPanel; ekran: kok.ekran; onKabukGeldi: if (Ayar.panelUstunde) kok.tazele() }
    // İşlemci, bellek, ağ: yalnız hapta görünürken ve üç saniyede bir okunur.
    property var sistemOlcum: ({})
    property string _sonOlcum: ""
    Timer {
        interval: 3000; repeat: true; triggeredOnStart: true
        running: !kok.gizli && kok.gorunum.ad === "bos" && (Ayar.bosBilgi === "sistem" || Ayar.bosBilgi === "ag")
        onTriggered: isler.cagir("Olcum", [], r => {
            const j = String(r.values[0])
            if (j !== kok._sonOlcum) { kok._sonOlcum = j; kok.sistemOlcum = JSON.parse(j) }
        })
    }
    readonly property var bilgiler: M.BILGILER.map(b => b.ad).filter(a => a !== "pil" || sistem.pil.var)
    Sistem {
        id: sistem
        onOlcum: (simge, oran, yazi) => {
            if (!Ayar.sesIsik || kok.panel) return
            kok.goster("olcum", 1600, simge, oran, yazi, simge === "sessiz" ? Tema.soluk : oran >= 0 ? Tema.vurgu : Tema.yazi)
        }
        onPilDegisti: (olay, yuzde) => {
            if (!Ayar.pil || kok.panel) return
            const az = olay === "az"
            kok.goster("pil", az ? 6000 : 3000, az ? "pil" : "simsek", -1, az ? "Pil azaldı, %" + yuzde + " kaldı" : "Şarj oluyor, %" + yuzde, az ? Tema.kirmizi : Tema.vurgu)
        }
    }
    Pencereler { id: pencereler; ekran: Qt.rect(kok.ekran?.virtualX ?? 0, kok.ekran?.virtualY ?? 0, kok.ekranG, kok.ekran?.height ?? 0) }
    QtObject { id: olcum; property string simge: "ses"; property real oran: 0; property string yazi; property string ornek; property color renk: Tema.yazi }
    function goster(tur, sure, simge, oran, yazi, renk, ornek) {
        if (!olayAc(tur, sure)) return
        olcum.simge = simge; olcum.oran = oran; olcum.yazi = yazi; olcum.renk = renk; olcum.ornek = ornek ?? ""
    }
    function haber(simge, yazi, renk, ornek) { goster("haber", 3000, simge, -1, yazi, renk, ornek) }

    // Saat: boşta dakikada birkaç kez uyanmak yeter (uykudan dönünce de çabuk düzelir).
    property date simdi: new Date()
    readonly property string saat: Qt.formatTime(simdi, "HH:mm")
    Timer {
        running: !kok.gizli; repeat: true; triggeredOnStart: true; interval: 1000
        onTriggered: { kok.simdi = new Date(); interval = Math.min(15000, 60050 - Date.now() % 60000) }
    }

    // --- Durum -----------------------------------------------------------------------------
    property string panel: ""            // "", merkez, menu, gecmis, not, kullananlar
    property string olay: ""             // geçici, bkz. mantik.js OLAY
    property string tercih: ""
    property bool fare: false            // fare hapın üzerinde
    property bool icerde: false          // fare hapta ya da yanındaki baloncuklarda
    property bool klavye: false          // komutla açıldı, ok tuşlarıyla kullanılıyor
    readonly property bool uzerinde: fare || klavye
    property bool surukleniyor: false    // üzerine dışarıdan dosya getirildi
    property bool tasiyor: false         // raftan dışarı dosya sürükleniyor
    property var kuyruk: []
    readonly property var bildirim: kuyruk[0] ?? null
    readonly property var durum: ({
        panel: panel, sayacBitti: sayac.bitti, olay: olay, uzerinde: uzerinde || tasiyor, tercih: tercih,
        surukleniyor: surukleniyor || tasiyor, rafSayisi: raf.gorunen.length,
        isSayisi: isler.gorunen.length, sayacVar: sayac.var_, kronoVar: krono.var_, caliyor: Ayar.sarki && cizimIci.muzik.gorunur
    })
    readonly property var gorunum: M.sec(durum)
    onGorunumChanged: if (klavye) odakZamani.restart()
    function dolas(adim) {
        if (panel || olay === "bildirim" || olay === "tanitim" || sayac.bitti) return
        const s = M.dolas(durum, gorunum.ad, Ayar.bosBilgi, bilgiler, adim)
        if (s) { if (olay) olay = ""; tercih = s.tercih; Ayar.bosBilgi = s.bilgi }
    }

    function olayAc(tur, sure) {
        // Plasma'nın göstergesi kapalıyken ses ve parlaklık yalnız burada görünür; bildirim kısa süre
        // yerini verir, sonra geri gelir.
        if (!M.olayAlabilir(olay, tur) && !(susturucu.gosterge && tur === "olcum")) return false
        olay = tur
        olayZamani.interval = Math.max(1, sure); olayZamani.kalici = sure === 0
        if (!olayZamani.dursun) olayZamani.restart()
        return true
    }
    function isOlayi(is, sure) { if (olayAc("is", sure)) isler.odak = is.id }
    onOlayChanged: if (olay !== "is") isler.odak = -1
    function olayKapat() { if (olay === "tanitim") Ayar.tanitildi = true; olay = ""; if (kuyruk.length) siradaki() }
    Timer {
        id: olayZamani
        property bool kalici: false
        // Üzerine gelince kapanmaz; ayrılınca süre baştan başlar. Panel açıkken bildirim bekler.
        readonly property bool dursun: kok.olay === "" || kalici || kok.gizli || kok.panel !== "" || sayac.bitti || (kok.uzerinde && !["olcum", "haber", "pil", "kullanim"].includes(kok.olay))
        onDursunChanged: if (dursun) stop(); else restart()
        onTriggered: {
            if (kok.olay === "bildirim" && kok.bildirim) {
                gecmis.ekle(kok.bildirim)
                bildirimler.birak(kok.bildirim.kimlik)
                kok.kuyruk = kok.kuyruk.slice(1)
            }
            kok.olayKapat()
        }
    }
    function bildirimEkle(b) {
        const i = kuyruk.findIndex(x => x.kimlik === b.kimlik)
        if (i >= 0) kuyruk = kuyruk.map(x => x.kimlik === b.kimlik ? b : x)
        else if (b.aciliyet === 4 && kuyruk.length) kuyruk = [b].concat(kuyruk)
        else kuyruk = kuyruk.concat([b])
        // Panel uzun süre açık kalırsa sıra (ve resimleri) birikmesin; en eskiler kaçanlara geçer
        const t = M.kuyrukSinirla(kuyruk, 5)
        if (t.tasan.length) { kuyruk = t.kalan; for (const x of t.tasan) { gecmis.ekle(x); bildirimler.birak(x.kimlik) } }
        if (i <= 0) siradaki()
    }
    function siradaki() { if (bildirim) olayAc("bildirim", M.bildirimSuresi(bildirim.zamanAsimi, bildirim.aciliyet === 4)) }
    function bildirimSil(k) {
        if (!kuyruk.some(x => x.kimlik === k)) return
        const ilkti = bildirim.kimlik === k
        bildirimler.birak(k)
        kuyruk = kuyruk.filter(x => x.kimlik !== k)
        if (ilkti) { olay = ""; siradaki() }
    }
    function panelAc(ad) {
        if (olay === "tanitim") tanitimBitir()
        if (panel === "not" && ad !== "not") notKutusu.kaydet()
        if (ad === "not") { notKutusu.yukle(); klavye = true }
        if (ad === "gecmis") gecmis.gorundu()
        panel = ad
        panelZamani.interval = icerde ? 1500 : 12000; panelZamani.restart()
    }
    function panelBirak() { if (panel === "not") notKutusu.kaydet(); panel = "" }
    function arac(ad) {
        if (ad === "menu" || ad === "not") { panelAc(ad); return }
        if (gizli) return
        kapan()
        if (ad === "kronometre") { krono.baslat(); tercih = "krono" }
        else if (ad === "renk") isler.cagir("RenkSec")
        else { cekiliyor = true; cekim.alan = ad === "goruntu-alan"; cekim.restart(); cekimBekcisi.restart() }
    }
    Timer { id: cekim; property bool alan; interval: 300; onTriggered: isler.cagir("GoruntuAl", [alan], null, () => kok.cekiliyor = false) }
    Timer { id: cekimBekcisi; interval: 180000; onTriggered: kok.cekiliyor = false }

    // İlk açılışta bir kez kendini tanıt
    Timer { id: tanitim; interval: 1800; running: !Ayar.tanitildi && !kok.gizli; onTriggered: if (!kok.panel && !kok.olay) kok.olayAc("tanitim", 14000); else restart() }
    function tanitimBitir() { Ayar.tanitildi = true; if (olay === "tanitim") olayKapat() }

    Timer {
        id: panelZamani
        running: false
        onTriggered: {
            if (kok.panel === "not") return          // not yazarken kendiliğinden kapanmaz
            if (!kok.icerde) { kok.kapan(); return }
            // Fare hapın üstünde unutulmuşsa açık kalsın ama klavyeyi tutmasın
            kok.klavye = false; Dokunma.odakBirak()
            restart()
        }
    }
    function kapan() { panelBirak(); klavye = false; Dokunma.odakBirak() }

    // --- Klavye ----------------------------------------------------------------------------
    // Komutla açılınca hap klavyeyi alır; Esc, bir seçim ya da 12 sn hareketsizlik geri verir.
    function klavyeAc(ad) {
        if (gizli) return
        klavye = true
        const a = ad || (gorunum.ad === "bos" || gorunum.ad === "tanitim" ? "merkez" : "")
        if (a && !sayac.bitti) panelAc(a)
        panelZamani.interval = 12000; panelZamani.restart()
        odakZamani.restart()
    }
    Timer { id: odakZamani; interval: 180; onTriggered: if (kok.klavye && kok.panel !== "not") Dokunma.odakla() }
    function tus(e) {
        panelZamani.interval = 12000; panelZamani.restart()
        const yon = ({ [Qt.Key_Left]: "sol", [Qt.Key_Right]: "sag", [Qt.Key_Up]: "yukari", [Qt.Key_Down]: "asagi", [Qt.Key_Tab]: "ileri", [Qt.Key_Backtab]: "geri" })[e.key]
        if (yon) { if (!Dokunma.git(yon) && (yon === "sol" || yon === "sag")) dolas(yon === "sag" ? 1 : -1) }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
            Dokunma.bastir()
            // Yapılacak bir şey kalmadıysa klavyeyi hemen geri ver
            if (gorunum.ad === "bos" && !panel) kapan()
        }
        else if (e.key === Qt.Key_Escape) kapan()
        else if (e.key === Qt.Key_Plus || e.key === Qt.Key_Minus) Dokunma.odak?.cevrildi(e.key === Qt.Key_Plus ? 1 : -1)
        else return
        e.accepted = true
    }
    onIcerdeChanged: if (!icerde && panel && !klavye) { panelZamani.interval = 1500; panelZamani.restart() }

    // Ayrılınca biraz bekle: hap büyürken fare kısa süre dışarıda kalabilir.
    Timer { id: ayrilma; interval: 260; function sonra(ms) { interval = ms; restart() } onTriggered: { kok.fare = false; kok.icerde = false; Dokunma.ayril() } }

    // --- Ölçüler ---------------------------------------------------------------------------
    // Ayarlarda art arda basarken düğme farenin altından kaçmasın diye konum biraz sonra uygulanır.
    property int kayma: Ayar.yatayKayma
    readonly property var yer: M.yerlesim(Ayar.panelUstunde, ustPanel.kalinlik, Ayar.ustPay)
    property int bosluk: yer.ust
    Binding { target: Tema; property: "mini"; value: kok.yer.mini }
    // Küçük pay pencerenin içinde kalır: fare ekranın en üst kenarına dayanınca da hapa basılır.
    readonly property int ustIc: bosluk <= 12 ? bosluk : 0
    readonly property int ustDis: bosluk - ustIc
    property bool kaydiriliyor: false    // hap fareyle yana taşınıyor
    readonly property var istenenKonum: [Ayar.yatayKayma, yer.ust]
    onIstenenKonumChanged: konumZamani.restart()
    Timer { id: konumZamani; interval: 700; onTriggered: { kok.kayma = Ayar.yatayKayma; kok.bosluk = kok.yer.ust } }
    readonly property int baloncukBoy: Tema.mini
    readonly property int aralik: 8
    readonly property bool baloncukVar: gorunum.ikinci !== ""
    readonly property real hapG: cizimIci.hedefG
    readonly property real hapY: cizimIci.hedefY
    readonly property int solG: cizimIci.solGenislik
    readonly property real toplamG: solG + hapG + (baloncukVar ? aralik + baloncukBoy : 0)
    readonly property int merkez: Math.round(ekranG / 2) + kayma
    function solX(g) { return M.sinirla(Math.round(merkez - g / 2), 0, Math.max(0, ekranG - g)) }

    Window {
        id: cizim
        readonly property int x0: kok.solX(width)
        width: 560; height: 640
        visible: kok.acilsin
        color: "transparent"
        title: "Nudge"
        flags: Qt.FramelessWindowHint | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus
        screen: kok.ekran
        // Katman penceresinin hangi ekrana düşeceğini x, y belirliyor
        x: (kok.ekran?.virtualX ?? 0) + 40; y: (kok.ekran?.virtualY ?? 0) + 40
        Layer.Window.scope: kok.kapsam
        Layer.Window.layer: Layer.Window.LayerOverlay
        Layer.Window.anchors: Layer.Window.AnchorTop | Layer.Window.AnchorLeft
        Layer.Window.margins.left: x0
        Layer.Window.margins.top: kok.ustDis
        Layer.Window.exclusionZone: Ayar.panelUstunde ? -1 : 0
        Layer.Window.keyboardInteractivity: Layer.Window.KeyboardInteractivityNone

        Ada {
            id: cizimIci
            anchors.fill: parent; anchors.topMargin: kok.ustIc
            gorunum: kok.gorunum
            // Hap + baloncuk birlikte ortalanır
            solKenar: kok.solX(kok.toplamG) - cizim.x0
            saat: kok.saat
            simdi: kok.simdi
            uzerinde: kok.uzerinde
            sayac: sayac; isler: isler; olcum: olcum; raf: raf
            surukleniyor: kok.surukleniyor
            krono: krono; kontrol: kontrol; gecmis: gecmis
            sistemOlcum: kok.sistemOlcum; pil: sistem.pil; sessiz: bildirimler.sessizMi; notKaydedildi: notKutusu.kaydedildi
            onPanelIstendi: ad => kok.panelAc(ad)
            onArac: ad => kok.arac(ad)
            onAyarlarIstendi: { kok.kapan(); isler.cagir("Ayarlar") }
            onSessizYaz: ac => bildirimler.sessizYap(ac)
            onGeceKur: { kok.kapan(); isler.cagir("GeceKur") }
            onNotKopyala: notKutusu.kopyala()
            onTanitimBitti: ac => { kok.tanitimBitir(); if (ac) kok.panelAc("merkez") }
            onDonguBaslat: (o, m) => { sayac.donguBaslat(o, m); kok.kapan() }
            onOlayKapat: kok.olayKapat()
            bildirim: kok.bildirim; bekleyen: Math.max(0, kok.kuyruk.length - 1)
            muzik.onDegisti: if (Ayar.sarki) kok.olayAc("sarki", 3200)
            onPanelKapat: kok.kapan()
            onSayacBaslat: dk => { sayac.baslat(dk); kok.kapan() }
            onBildirimEylem: ad => { const b = kok.bildirim; bildirimler.eylem(b, ad); kok.bildirimSil(b.kimlik) }
            onBildirimGizle: kok.bildirimSil(kok.bildirim.kimlik)
            onBildirimKapat: { const b = kok.bildirim; bildirimler.kapat(b); kok.bildirimSil(b.kimlik) }
        }
    }

    // Klavyeyi yalnız gerektiğinde açılan bu pencere alır; normalde tek noktalıktır, not açıkken
    // yazı alanı kadardır. Kapanınca odak, önceki pencereye kendiliğinden döner.
    Window {
        id: yazma
        readonly property bool not_: kok.panel === "not"
        readonly property rect alan: cizimIci.notAlani
        width: not_ ? Math.max(1, alan.width) : 1; height: not_ ? Math.max(1, alan.height) : 1
        visible: kok.klavye && kok.acilsin
        color: "transparent"
        title: "Nudge"
        flags: Qt.FramelessWindowHint
        screen: kok.ekran
        x: (kok.ekran?.virtualX ?? 0) + 40; y: (kok.ekran?.virtualY ?? 0) + 40
        Layer.Window.scope: kok.kapsam
        Layer.Window.layer: Layer.Window.LayerOverlay
        Layer.Window.anchors: Layer.Window.AnchorTop | Layer.Window.AnchorLeft
        Layer.Window.margins.left: not_ ? kok.solX(kok.toplamG) + kok.solG + alan.x : 0
        Layer.Window.margins.top: not_ ? kok.bosluk + alan.y : 0
        Layer.Window.exclusionZone: Ayar.panelUstunde || !not_ ? -1 : 0
        // Not yazarken başka pencereye geçilebilsin (oradan bir şey kopyalamak için)
        Layer.Window.keyboardInteractivity: not_ ? Layer.Window.KeyboardInteractivityOnDemand : Layer.Window.KeyboardInteractivityExclusive
        Item { focus: !yazma.not_; Keys.onPressed: e => kok.tus(e) }
        Flickable {
            id: notKutusu
            property bool kaydedildi: true
            property bool yuklendi: false
            function yukle() { yuklendi = false; isler.cagir("NotOku", [], r => { not.text = String(r.values[0]); not.cursorPosition = not.length; kaydedildi = true; yuklendi = true }) }
            function kaydet() { kayit.stop(); if (!yuklendi || kaydedildi) return; isler.cagir("NotYaz", [not.text], () => kaydedildi = true) }
            function kopyala() { const i = not.cursorPosition; not.selectAll(); not.copy(); not.deselect(); not.cursorPosition = i; }
            anchors.fill: parent; anchors.margins: 10
            visible: yazma.not_
            contentHeight: not.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            function izle(r) { if (r.y < contentY) contentY = r.y; else if (r.y + r.height > contentY + height) contentY = r.y + r.height - height }
            TextEdit {
                id: not
                width: notKutusu.width; height: Math.max(implicitHeight, notKutusu.height)
                focus: yazma.not_; enabled: notKutusu.yuklendi
                wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; selectByMouse: true
                font.family: Tema.aile; font.pixelSize: 15; color: Tema.yazi
                selectionColor: Tema.vurgu; selectedTextColor: Tema.murekkep
                onCursorRectangleChanged: notKutusu.izle(cursorRectangle)
                onTextChanged: if (notKutusu.yuklendi) { notKutusu.kaydedildi = false; kayit.restart() }
                Keys.onEscapePressed: kok.kapan()
                Yazi { visible: !not.text && notKutusu.yuklendi; text: "Aklındakini yaz"; font.pixelSize: 15; color: Tema.soluk }
            }
            Timer { id: kayit; interval: 700; onTriggered: notKutusu.kaydet() }
        }
    }

    Window {
        id: dokunma
        width: kok.kaydiriliyor ? kok.ekranG : Math.max(1, Math.round(kok.toplamG)); height: Math.max(1, Math.round(kok.hapY)) + kok.ustIc
        visible: kok.acilsin
        color: "transparent"
        title: "Nudge"
        flags: Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus
        screen: kok.ekran
        // Katman penceresinin hangi ekrana düşeceğini x, y belirliyor
        x: (kok.ekran?.virtualX ?? 0) + 40; y: (kok.ekran?.virtualY ?? 0) + 40
        Layer.Window.scope: kok.kapsam
        Layer.Window.layer: Layer.Window.LayerOverlay
        Layer.Window.anchors: Layer.Window.AnchorTop | Layer.Window.AnchorLeft
        Layer.Window.margins.left: kok.kaydiriliyor ? 0 : kok.solX(kok.toplamG)
        Layer.Window.margins.top: kok.ustDis
        Layer.Window.exclusionZone: Ayar.panelUstunde ? -1 : 0
        Layer.Window.keyboardInteractivity: Layer.Window.KeyboardInteractivityNone

        // Raftan dışarı sürükleme bu görünmez pencereden başlar.
        Item {
            id: tasiyici
            property var yollar: []
            property var resim: null     // sürüklenen görüntü bellekte kalsın
            Drag.dragType: Drag.Automatic
            Drag.supportedActions: Qt.CopyAction | Qt.MoveAction | Qt.LinkAction
            Drag.proposedAction: Qt.CopyAction
            Drag.onDragFinished: eylem => {
                // Bırakılan dosya raftan iner; boşa bırakılan kalır.
                if (eylem !== Qt.IgnoreAction) raf.cikar(yollar)
                kok.tasiyor = false
                ayrilma.sonra(260)
            }
            function basla(dosyalar) {
                if (kok.tasiyor || !dosyalar.length) return
                yollar = dosyalar.map(d => d.yol)
                Drag.mimeData = { "text/uri-list": dosyalar.map(d => d.url).join("\r\n") + "\r\n" }
                Drag.hotSpot = Qt.point(20, 20)
                kok.tasiyor = true
                Drag.active = true
            }
        }
        DropArea {
            anchors.fill: parent
            enabled: Ayar.raf
            function uygun(o) { return !kok.tasiyor && o.hasUrls && Array.from(o.urls).some(u => M.yerelYol(u)) }
            onEntered: o => { if (uygun(o)) { kok.surukleniyor = true; o.accept(Qt.CopyAction) } else o.accepted = false }
            onPositionChanged: o => { if (kok.surukleniyor) o.accept(Qt.CopyAction) }
            onExited: kok.surukleniyor = false
            onDropped: o => {
                if (!uygun(o)) { o.accepted = false; return }
                raf.ekle(o.urls)
                o.accept(Qt.CopyAction)
                kok.surukleniyor = false
                // Bırakınca raf kısa süre açık kalsın
                kok.tercih = "raf"; kok.fare = kok.icerde = true; ayrilma.sonra(1600)
            }
        }

        MouseArea {
            property point basildi
            property var tasinacak: []
            property bool bosta: false       // düğme olmayan yere basıldı
            property double kaydirmaBasi: 0
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            function sx(x) { return x + kok.solX(kok.toplamG) - cizim.x0 }
            function haptaMi(x) { return x >= kok.solG && x <= kok.solG + kok.hapG }
            function sy(y) { return y - kok.ustIc }
            function gir(x, y) { ayrilma.stop(); kok.icerde = true; if (haptaMi(x)) { kok.fare = true; Dokunma.odakBirak() } Dokunma.gezin(sx(x), sy(y)) }
            onEntered: gir(mouseX, mouseY)
            onExited: ayrilma.sonra(260)
            onPositionChanged: m => {
                if (kok.kaydiriliyor) {
                    // Pencere tam ekran genişliğine geçene kadar gelen konumlar eski yere göredir
                    if (Date.now() - kaydirmaBasi < 120) return
                    const n = Math.round(m.x - kok.ekranG / 2)
                    kok.kayma = Math.abs(n) < 24 ? 0 : n
                    return
                }
                if (pressed && Dokunma.surukle(sx(m.x), sy(m.y))) return
                if (pressed && bosta && !kok.panel) {
                    if (Math.abs(m.x - basildi.x) < 16) return
                    kaydirmaBasi = Date.now(); kok.kaydiriliyor = true
                    return
                }
                if (pressed && tasinacak.length) {
                    if (Math.hypot(m.x - basildi.x, m.y - basildi.y) < 8) return
                    const t = tasinacak
                    tasinacak = []; Dokunma.basilan = null
                    tasiyici.basla(t)
                    return
                }
                gir(m.x, m.y)
            }
            onPressed: m => {
                tasinacak = []; bosta = false
                if (m.button !== Qt.LeftButton) return
                if (kok.panel !== "not") kok.klavye = false     // fareye geçildi
                basildi = Qt.point(m.x, m.y)
                bosta = !Dokunma.bas(sx(m.x), sy(m.y)) && haptaMi(m.x)
                const d = Dokunma.basilan
                if (!d?.tasinir.length) return
                tasinacak = Array.from(d.tasinir)
                d.grabToImage(r => { tasiyici.resim = r; tasiyici.Drag.imageSource = r.url })
            }
            onReleased: m => {
                if (m.button === Qt.RightButton) {
                    kok.kapan(); isler.cagir("Ayarlar")
                    return
                }
                if (kok.kaydiriliyor) { Ayar.yatayKayma = kok.kayma; kok.kaydiriliyor = false; return }
                if (Dokunma.birak(sx(m.x), sy(m.y))) return
                if (kok.solG && m.x < kok.solG - kok.aralik / 2) {
                    if (kok.panel === "kullananlar") kok.panel = ""
                    else kok.panelAc("kullananlar")
                } else if (kok.baloncukVar && m.x > kok.solG + kok.hapG + kok.aralik / 2) {
                    // Baloncuk öne geçsin
                    if (kok.olay && kok.olay !== "bildirim") kok.olay = ""
                    kok.tercih = kok.gorunum.ikinci
                } else if (kok.panel === "merkez") { if (m.y < 46) kok.kapan() }
                else if (!kok.panel && !["bildirim", "bitti", "evre", "tanitim"].includes(kok.gorunum.ad)) kok.panelAc("merkez")
            }
            onWheel: w => { const y = w.angleDelta.y > 0 ? 1 : -1; if (!Dokunma.cevir(sx(w.x), sy(w.y), y)) kok.dolas(-y) }
        }
    }
}
