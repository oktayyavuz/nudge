import QtQuick
import "mantik.js" as M

// Hap, yanındaki baloncuk ve içlerindeki görünümler.
Item {
    id: ada
    required property var gorunum
    required property real solKenar
    required property var sayac
    required property var isler
    required property var olcum
    property alias muzik: muzik
    property string saat
    property date simdi
    property bool uzerinde
    property var bildirim
    property int bekleyen
    required property var krono
    required property var kontrol
    required property var gecmis
    property var sistemOlcum: ({})
    property var pil: ({ var: false })
    property bool sessiz: false
    property bool notKaydedildi: true
    readonly property string tarih: simdi.toLocaleDateString(Qt.locale("tr_TR"), "d MMMM dddd")
    readonly property rect notAlani: kNot.item?.alan ?? Qt.rect(0, 0, 0, 0)
    signal panelIstendi(string ad)
    signal arac(string ad)
    signal ayarlarIstendi()
    signal sessizYaz(bool ac)
    signal geceKur()
    signal notKopyala()
    signal tanitimBitti(bool ac)
    signal panelKapat()
    required property var raf
    property bool surukleniyor
    readonly property var kullananlar: isler.kullananlar
    signal sayacBaslat(int dk)
    signal donguBaslat(int odak, int mola)
    signal olayKapat()
    signal bildirimEylem(string ad)
    signal bildirimKapat()
    signal bildirimGizle()

    readonly property Kat etkin: ({ bos: kBos, merkez: kMerkez, gecmis: kGecmis, not: kNot, krono: kKrono, tanitim: kTanitim, haber: kOlcum, muzik: kMuzik, is: kIs, sayac: kSayac, menu: kMenu, bitti: kBitti, bildirim: kBildirim, olcum: kOlcum, pil: kOlcum, kullanim: kOlcum, evre: kEvre, raf: kRaf, kullananlar: kKullanan })[gorunum.ad]
    // Çift sayılar: ortalı hap yarım piksele düşüp titremesin
    readonly property int hedefG: 2 * Math.ceil((etkin?.item?.implicitWidth ?? 64) / 2)
    readonly property int hedefY: Math.ceil(etkin?.item?.implicitHeight ?? Tema.mini)
    Component.onCompleted: Dokunma.sahne = ada

    Oynatici { id: muzik; x: ada.width / 2 - 12; y: 5; izle: ada.gorunum.ad === "muzik" && ada.gorunum.genis }

    component Kat: Loader {
        required property string ad
        readonly property bool acik: ada.etkin === this
        anchors.fill: parent
        active: acik || opacity > 0
        opacity: acik ? 1 : 0
        visible: opacity > 0
        // Gelen içerik şekille birlikte açılır, giden hemen çekilir.
        scale: acik && item && ada.uyum ? Math.max(0.82, Math.min(1, govde.width / Math.max(1, item.implicitWidth))) : 1
        Behavior on opacity {
            enabled: !Tema.duragan
            NumberAnimation { duration: (acik ? 220 : 90) * Dokunma.yavaslat; easing.type: Easing.OutCubic }
        }
    }
    readonly property bool uyum: gorunum.genis && !["muzik", "is", "sayac", "krono", "bos", "raf"].includes(gorunum.ad)

    Yay { id: yG; hedef: ada.hedefG }
    Yay { id: yY; hedef: ada.hedefY; sertlik: 300; sonum: 27 }
    Yay { id: yX; hedef: ada.solKenar + ada.solGenislik + ada.hedefG / 2 }

    // Solda: mikrofon, kamera ya da ekran kullanımdaysa renkli simgeler
    readonly property var turler: M.kullanimTurleri(kullananlar)
    readonly property int kullanimG: turler.length ? 12 + 22 * turler.length : 0
    readonly property int solGenislik: turler.length ? kullanimG + 8 : 0
    Kutu {
        id: kullanim
        property var gosterilen: []
        readonly property var istenen: ada.turler
        onIstenenChanged: if (istenen.length) gosterilen = istenen
        Yay { id: yK; hedef: kullanim.istenen.length ? 1 : 0; sertlik: 230; sonum: 21 }
        width: 12 + 22 * Math.max(1, gosterilen.length); height: Tema.mini; radius: height / 2
        color: Tema.hap; border { width: 1; color: Tema.kenar }
        x: Math.round(govde.x - yK.deger * (width + 8)); y: 0
        scale: yK.hareketli ? 0.6 + 0.4 * yK.deger : 1
        visible: yK.deger > 0.02
        Row {
            anchors.centerIn: parent; spacing: 4
            Repeater {
                model: kullanim.gosterilen
                Simge { required property string modelData; ad: modelData; boy: 18; renk: Tema.kirmizi }
            }
        }
    }

    // Baloncuk hapın içinden çıkar, ona geri döner.
    Kutu {
        id: baloncuk
        property string icerik: ""
        readonly property string istenen: ada.gorunum.ikinci
        onIstenenChanged: if (istenen) icerik = istenen
        Yay { id: yB; hedef: baloncuk.istenen ? 1 : 0; sertlik: 230; sonum: 21 }
        width: Tema.mini; height: width; radius: width / 2
        color: Tema.hap; border { width: 1; color: Tema.kenar }
        x: Math.round(govde.x + govde.width - width + yB.deger * (width + 8))
        y: 0
        scale: yB.hareketli ? 0.6 + 0.4 * yB.deger : 1
        visible: yB.deger > 0.02
        onVisibleChanged: if (!visible && !istenen) icerik = ""
        Loader {
            anchors.centerIn: parent
            sourceComponent: baloncuk.icerik === "muzik" ? bMuzik : baloncuk.icerik === "is" ? bIs : baloncuk.icerik === "sayac" ? bSayac : baloncuk.icerik === "raf" ? bRaf : baloncuk.icerik === "krono" ? bKrono : null
        }
        Component { id: bMuzik; Kapak { width: 20; height: 20; yaricap: 10; kaynak: muzik.kapak } }
        Component { id: bIs; Halka { width: 18; height: 18; oran: (ada.isler.onemli?.yuzde ?? 0) / 100 } }
        Component { id: bSayac; Halka { width: 18; height: 18; oran: ada.sayac.toplam ? ada.sayac.kalan / ada.sayac.toplam : 0; renk: ada.sayac.molada ? Tema.yazi : Tema.vurgu } }
        Component { id: bRaf; Simge { ad: "raf"; boy: 18; renk: Tema.vurgu } }
        Component { id: bKrono; Simge { ad: "krono"; boy: 18; renk: Tema.vurgu } }
    }

    Kutu {
        id: govde
        x: Math.round(yX.deger) - width / 2
        width: Math.max(Tema.mini, 2 * Math.round(yG.deger / 2)); height: Math.max(Tema.mini, Math.round(yY.deger))
        radius: Math.min(height / 2, 22)
        readonly property bool dolu: ada.gorunum.ad === "bitti" || ada.gorunum.ad === "evre"
        color: dolu ? Tema.vurgu : Tema.hap
        border { width: 1; color: dolu ? Tema.vurgu : Tema.kenar }
        Behavior on color { enabled: !Tema.duragan; ColorAnimation { duration: 180 } }
        clip: true

        Kat { id: kBos; ad: "bos"; sourceComponent: GBos { genis: ada.gorunum.genis; bilgi: Ayar.bosBilgi; saat: ada.saat; tarih: ada.tarih; olcum: ada.sistemOlcum; pil: ada.pil; kacan: ada.gecmis.yeni } }
        Kat { id: kMerkez; ad: "merkez"; sourceComponent: GMerkez { kontrol: ada.kontrol; muzik: ada.muzik; gecmis: ada.gecmis; saat: ada.saat; tarih: ada.tarih; pil: ada.pil; sessiz: ada.sessiz; onAyarlar: ada.ayarlarIstendi(); onPanel: a => ada.panelIstendi(a); onArac: a => ada.arac(a); onSessizYaz: a => ada.sessizYaz(a); onGeceKur: ada.geceKur() } }
        Kat { id: kGecmis; ad: "gecmis"; sourceComponent: GGecmis { kaynak: ada.gecmis; simdi: ada.simdi; onGeri: ada.panelIstendi("merkez") } }
        Kat { id: kNot; ad: "not"; sourceComponent: GNot { kaydedildi: ada.notKaydedildi; onGeri: ada.panelIstendi("merkez"); onKopyala: ada.notKopyala() } }
        Kat { id: kKrono; ad: "krono"; sourceComponent: GKrono { kaynak: ada.krono; genis: ada.gorunum.genis } }
        Kat { id: kTanitim; ad: "tanitim"; sourceComponent: GTanitim { onAc: ada.tanitimBitti(true); onTamam: ada.tanitimBitti(false) } }
        Kat { id: kMuzik; ad: "muzik"; sourceComponent: GMuzik { kaynak: muzik; saat: ada.saat; genis: ada.gorunum.genis; kisa: !!ada.gorunum.kisa } }
        Kat { id: kIs; ad: "is"; sourceComponent: GIs { kaynak: ada.isler; genis: ada.gorunum.genis } }
        Kat { id: kSayac; ad: "sayac"; sourceComponent: GSayac { kaynak: ada.sayac; genis: ada.gorunum.genis } }
        Kat { id: kMenu; ad: "menu"; sourceComponent: GMenu { onBaslat: dk => ada.sayacBaslat(dk); onDongu: (o, m) => ada.donguBaslat(o, m); onKrono: ada.arac("kronometre"); onGeri: ada.panelIstendi("merkez") } }
        Kat { id: kEvre; ad: "evre"; sourceComponent: GBitti { evre: true; kaynak: ada.sayac; onKapat: ada.olayKapat() } }
        Kat { id: kRaf; ad: "raf"; sourceComponent: GRaf { kaynak: ada.raf; genis: ada.gorunum.genis; surukleniyor: ada.surukleniyor } }
        Kat { id: kKullanan; ad: "kullananlar"; sourceComponent: GKullanim { liste: ada.kullananlar; onKapat: ada.panelKapat() } }
        Kat { id: kBitti; ad: "bitti"; sourceComponent: GBitti { kaynak: ada.sayac } }
        Kat { id: kBildirim; ad: "bildirim"; sourceComponent: GBildirim { b: ada.bildirim; bekleyen: ada.bekleyen; uzerinde: ada.uzerinde; onEylem: a => ada.bildirimEylem(a); onKapat: ada.bildirimKapat(); onGizle: ada.bildirimGizle() } }
        Kat { id: kOlcum; ad: "olcum"; sourceComponent: GOlcum { simge: ada.olcum.simge; oran: ada.olcum.oran; yazi: ada.olcum.yazi; renk: ada.olcum.renk; ornek: ada.olcum.ornek } }
    }
}
