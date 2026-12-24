import QtQuick
import QtTest
import "../arayuz"

Item {
    id: sahne
    width: 400; height: 100

    Dugme { id: kart; anchors.fill: parent; property int n: 0; onTiklandi: ++n }
    Dugme { id: kucuk; x: 10; y: 10; width: 40; height: 40; property int n: 0; property real sonX: -1; onTiklandi: x => { ++n; sonX = x } }
    Item { id: soluk; opacity: 0; Dugme { id: gizli; x: 100; y: 10; width: 40; height: 40 } }
    Sayac { id: sayac }
    // Klavye denemesi: üstte iki, altta bir düğme
    Item {
        id: tuslar; y: 200; width: 200; height: 100; visible: false
        Dugme { id: t1; width: 40; height: 40; property string simge: "carpi" }
        Dugme { id: t2; x: 60; width: 40; height: 40; property int n: 0; property int adim: 0; onTiklandi: ++n; onCevrildi: a => adim += a }
        Dugme { id: t3; x: 60; y: 50; width: 40; height: 40 }
        Dugme { id: t4; x: 120; width: 40; height: 40; klavye: false }
    }
    QtObject {
        id: sahteIsler
        property var yanit: "[]"
        property var son: []
        property int baloncukSonucu: 1
        function cagir(uye, args, tamam) {
            son = [uye].concat(args ?? [])
            if (tamam) tamam({ values: [uye === "Baloncuklar" ? baloncukSonucu : yanit] })
        }
    }
    Raf { id: raf; isler: sahteIsler }
    Krono { id: krono }
    Gecmis { id: gecmis }
    Kontrol { id: kontrol; isler: sahteIsler }
    Item {
        id: cubukKabi; y: 320; width: 214; height: 32; visible: false
        Kaydirici { id: cubuk; width: 214; property var son: -1; onAyarla: o => son = o }
    }
    QtObject { id: sahteBildirimler; property bool acilGecer: true; signal durumDegisti() }
    Susturucu { id: susturucu; isler: sahteIsler; bildirimler: sahteBildirimler }
    SignalSpy { id: evre; target: sayac; signalName: "evreDegisti" }
    SignalSpy { id: geriAcildi; target: susturucu; signalName: "geriAcildi" }
    SignalSpy { id: doldu; target: sayac; signalName: "doldu" }

    TestCase {
        name: "Nudge"
        when: windowShown
        function initTestCase() { Dokunma.sahne = sahne }
        function init() { kart.n = 0; kucuk.n = 0; sayac.iptal(); doldu.clear(); evre.clear(); raf.bosalt(); tuslar.visible = false; Dokunma.odakBirak() }

        function test_kucuk_dugme_karttan_once_gelir() {
            verify(Dokunma.bas(20, 20)); verify(kucuk.basili)
            verify(Dokunma.birak(25, 20))
            compare(kucuk.n, 1); compare(kart.n, 0); compare(kucuk.sonX, 15)
        }
        function test_kart_bos_yerden_tiklanir() { Dokunma.bas(300, 50); Dokunma.birak(300, 50); compare(kart.n, 1) }
        function test_disarida_birakinca_tiklanmaz() { Dokunma.bas(20, 20); Dokunma.birak(300, 50); compare(kucuk.n, 0); compare(kart.n, 0) }
        function test_gorunmeyen_dugme_yakalamaz() { compare(Dokunma.bul(120, 20), kart) }

        function test_sayac_baslar_uzar_duraklar() {
            sayac.baslat(5); compare(sayac.kalan, 300); verify(sayac.var_)
            sayac.ekle(1); verify(sayac.kalan >= 359 && sayac.kalan <= 360); compare(sayac.toplam, 360)
            sayac.duraklat(); const k = sayac.kalan; wait(1200); compare(sayac.kalan, k)
            sayac.duraklat(); wait(1100); verify(sayac.kalan < k)
        }
        function test_sayac_dolar_ve_bir_kez_haber_verir() {
            sayac.baslat(1); sayac.bitis = Date.now() + 300
            tryVerify(() => sayac.bitti, 2500)
            wait(1200); compare(doldu.count, 1); verify(!sayac.var_)
        }
        function test_dongu_evreleri_gecer_ve_biter() {
            sayac.donguBaslat(25, 5)
            verify(sayac.var_); compare(sayac.kalan, 1500); verify(!sayac.molada); verify(Ayar.sayacDongu !== "")
            sayac.atla(); verify(sayac.molada); compare(sayac.kalan, 300); compare(evre.count, 1)
            for (let i = 0; i < 6; ++i) sayac.atla()
            verify(!sayac.bitti && sayac.dongu.tur === 4 || sayac.bitti)
            while (!sayac.bitti) sayac.atla()
            verify(sayac.donguBitti); compare(doldu.count, 1); compare(Ayar.sayacDongu, "")
            sayac.iptal(); verify(!sayac.dongu); verify(!sayac.donguBitti)
        }
        function test_dongu_duraklar() {
            sayac.donguBaslat(1, 1); sayac.duraklat(); const k = sayac.kalan
            wait(1100); compare(sayac.kalan, k); sayac.duraklat(); verify(sayac.var_)
            sayac.baslat(3); verify(!sayac.dongu, "düz sayaç döngüyü bitirir")
        }
        function test_klavyeyle_dolasma() {
            tuslar.visible = true; kart.klavye = kucuk.klavye = false
            Dokunma.odakla(); compare(Dokunma.odak, t2, "çarpı ilk seçilmez")
            verify(Dokunma.git("asagi")); compare(Dokunma.odak, t3)
            verify(!Dokunma.git("asagi")); verify(Dokunma.git("yukari")); verify(!Dokunma.git("sag"), "klavyeye kapalı düğmeye gidilmez")
            verify(Dokunma.git("sol")); compare(Dokunma.odak, t1); verify(Dokunma.git("ileri")); Dokunma.bastir(); compare(t2.n, 1)
            kart.klavye = kucuk.klavye = true
        }
        function test_raf_ekler_yoklar_cikarir() {
            sahteIsler.yanit = "[[true,true],[false,false]]"
            verify(raf.ekle(["file:///a/klasor", "file:///a/yok.txt", "https://x.org/b"]))
            compare(raf.dosyalar.length, 2); verify(raf.dosyalar[0].klasor); verify(!raf.dosyalar[1].var_)
            verify(!raf.ekle(["file:///a/klasor"]), "aynı dosya iki kez girmez")
            raf.cikar(["/a/yok.txt"]); compare(raf.dosyalar.length, 1)
            raf.acik = false; compare(raf.gorunen.length, 0); raf.acik = true
        }
        function test_plasma_gizleme_istegi() {
            compare(Ayar.plasmaGizle, false, "varsayılan kapalı")
            Ayar.plasmaGizle = true; wait(150)
            compare(sahteIsler.son.join(), "Baloncuklar,true,true"); verify(susturucu.tutuluyor)
            sahteBildirimler.acilGecer = false; wait(150)
            compare(sahteIsler.son.join(), "Baloncuklar,false,true", "acil bildirim kaybolacaksa bildirimlere dokunulmaz")
            sahteBildirimler.acilGecer = true; sahteIsler.baloncukSonucu = 2; wait(150)
            compare(Ayar.plasmaGizle, false); compare(geriAcildi.count, 1)
            sahteIsler.baloncukSonucu = 0; wait(150)
            compare(sahteIsler.son.join(), "Baloncuklar,false,false")
        }
        function test_kaydirici_suruklenir_ve_tusla_degisir() {
            cubukKabi.visible = true; cubuk.oran = 0.5
            verify(Dokunma.bas(57, 336)); verify(Math.abs(cubuk.son - 0.25) < 0.01)
            verify(Dokunma.surukle(157, 336)); verify(Math.abs(cubuk.son - 0.75) < 0.01)
            Dokunma.surukle(900, 336); compare(cubuk.son, 1); compare(cubuk.gosterilen, 1, "sürüklerken eski değer geri çekmez")
            Dokunma.birak(900, 336); tryCompare(cubuk, "gosterilen", 0.5, 2000)
            cubuk.cevrildi(1); verify(Math.abs(cubuk.son - 0.55) < 0.001)
            cubukKabi.visible = false
        }
        function test_kronometre() {
            krono.baslat(); wait(1150); verify(krono.gecen >= 1000)
            krono.duraklat(); const g = krono.gecen; wait(200); compare(krono.gecen, g)
            krono.duraklat(); krono.ince = true; tryVerify(() => krono.gecen > g, 1000)
            krono.sifirla(); verify(krono.gecen < 200); krono.kapat(); verify(!krono.var_)
        }
        function test_bildirim_gecmisi() {
            for (let i = 1; i < 4; ++i) gecmis.ekle({ kimlik: i, uygulama: "Posta", baslik: "b" + i, metin: "" })
            compare(gecmis.yeni, 3); gecmis.gorundu(); compare(gecmis.yeni, 0); compare(gecmis.liste.length, 3)
            gecmis.cikar(2); compare(gecmis.liste.map(k => k.kimlik).join(), "3,1")
            gecmis.temizle(); compare(gecmis.liste.length, 0)
        }
        function test_kontrol_yalniz_panel_acikken_sorar() {
            sahteIsler.yanit = '{"wifi":{"acik":true,"ad":"Ev"},"bluetooth":null}'
            sahteIsler.son = []; wait(100); compare(sahteIsler.son.length, 0)
            kontrol.acik = true; compare(sahteIsler.son[0], "Kontrol"); compare(kontrol.durum.wifi.ad, "Ev")
            kontrol.acik = false; sahteIsler.son = []; wait(2700); compare(sahteIsler.son.length, 0)
        }
        function test_eski_ayar_dosyasi_yeni_konumu_engellemez() {
            compare(Ayar.panelUstunde, true); compare(Ayar.ustPay, -1)
            verify(Ayar.panelinAltinda === undefined); verify(Ayar.ustBosluk === undefined)
        }
        function test_sayac_iptal() { sayac.baslat(5); sayac.iptal(); verify(!sayac.var_); compare(Ayar.sayacToplam, 0) }
    }
}
