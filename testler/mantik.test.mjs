// node --test testler/mantik.test.mjs
import test from "node:test"
import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import vm from "node:vm"

const m = {}
vm.runInNewContext(readFileSync(new URL("../arayuz/mantik.js", import.meta.url), "utf8").replace(".pragma library", ""), m)
const duz = x => JSON.parse(JSON.stringify(x))
const bos = { surukleniyor: false, rafSayisi: 0, panel: "", sayacBitti: false, olay: "", uzerinde: false, isSayisi: 0, sayacVar: false, kronoVar: false, caliyor: false, tercih: "" }
const sec = d => duz(m.sec({ ...bos, ...d }))

test("boşta boş hal görünür", () => assert.deepEqual(sec({}), { ad: "bos", genis: false, ikinci: "" }))
test("iki etkinlikte öncelik: iş, sayaç, müzik", () => {
    assert.deepEqual(sec({ caliyor: true, isSayisi: 2 }), { ad: "is", genis: false, ikinci: "muzik" })
    assert.deepEqual(sec({ caliyor: true, sayacVar: true }), { ad: "sayac", genis: false, ikinci: "muzik" })
})
test("baloncuğa tıklanan öne geçer", () =>
    assert.deepEqual(sec({ caliyor: true, isSayisi: 1, tercih: "muzik" }), { ad: "muzik", genis: false, ikinci: "is" }))
test("bitmiş tercihe takılmaz", () => assert.equal(sec({ isSayisi: 1, tercih: "muzik" }).ad, "is"))
test("üzerine gelince genişler, baloncuk çekilir", () =>
    assert.deepEqual(sec({ caliyor: true, sayacVar: true, uzerinde: true }), { ad: "sayac", genis: true, ikinci: "" }))
test("bildirim etkinliklerin, panel bildirimin, biten sayaç hepsinin önünde", () => {
    assert.equal(sec({ olay: "bildirim", isSayisi: 1 }).ad, "bildirim")
    assert.equal(sec({ olay: "bildirim", panel: "menu" }).ad, "menu")
    assert.equal(sec({ olay: "bildirim", panel: "menu", sayacBitti: true }).ad, "bitti")
})
test("şarkı değişince başka iş varken bile şarkı görünür", () =>
    assert.deepEqual(sec({ olay: "sarki", caliyor: true, isSayisi: 1 }), { ad: "muzik", genis: false, kisa: true, ikinci: "is" }))
test("ses düzeyi bildirimi bölmez, şarkıyı böler", () => {
    assert.equal(m.olayAlabilir("bildirim", "olcum"), false)
    assert.equal(m.olayAlabilir("sarki", "olcum"), true)
    assert.equal(m.olayAlabilir("", "sarki"), true)
})
test("dosya sürüklenince raf her şeyin önünde açılır, dolu raf müzikten önce gelir", () => {
    assert.deepEqual(sec({ surukleniyor: true, sayacBitti: true, panel: "menu" }), { ad: "raf", genis: true, ikinci: "" })
    assert.deepEqual(sec({ rafSayisi: 2, caliyor: true }), { ad: "raf", genis: false, ikinci: "muzik" })
})
test("kullanım ve evre olayları", () => {
    assert.deepEqual(sec({ olay: "kullanim", caliyor: true }), { ad: "kullanim", genis: false, ikinci: "muzik" })
    assert.equal(sec({ olay: "evre", sayacVar: true }).ad, "evre")
    assert.equal(sec({ olay: "evre" }).ad, "bos", "döngü iptal edildiyse duyuru kalmaz")
})
test("tekerlek önce etkinlikler, sonra boş halin bilgileri arasında dolaşır", () => {
    const d = { ...bos, sayacVar: true, caliyor: true }, b = ["sistem", "saat"]
    const g = (...x) => duz(m.dolas(...x))
    assert.deepEqual(g(d, "sayac", "sistem", b, 1), { tercih: "muzik", bilgi: "sistem" })
    assert.deepEqual(g(d, "muzik", "sistem", b, 1), { tercih: "bos", bilgi: "sistem" })
    assert.deepEqual(g(d, "bos", "sistem", b, 1), { tercih: "bos", bilgi: "saat" })
    assert.deepEqual(g(d, "bos", "saat", b, 1), { tercih: "sayac", bilgi: "saat" })
    assert.deepEqual(g(d, "sayac", "sistem", b, -1), { tercih: "bos", bilgi: "saat" })
    assert.deepEqual(g(bos, "bos", "saat", b, 1), { tercih: "", bilgi: "sistem" })
    assert.equal(g(bos, "bos", "saat", ["saat"], 1), null)
    assert.deepEqual(sec({ ...d, tercih: "bos" }), { ad: "bos", genis: false, ikinci: "sayac" })
})
test("kronometre sayaçtan sonra gelir; tanıtım şarkıyı böler, bildirimi bölmez", () => {
    assert.deepEqual(sec({ kronoVar: true, sayacVar: true }), { ad: "sayac", genis: false, ikinci: "krono" })
    assert.equal(sec({ olay: "tanitim" }).ad, "tanitim")
    assert.equal(m.olayAlabilir("bildirim", "tanitim"), false)
})
test("çalışma döngüsü: evreler sırayla, uykuda geçenler atlanır, sonda biter", () => {
    const dk = 60000, b = { evre: "odak", tur: 1, turlar: 4, odak: 25, mola: 5, bitis: 25 * dk }
    assert.deepEqual(duz(m.donguIlerle(b, 10 * dk)), b)
    assert.deepEqual(duz(m.donguIlerle(b, 25 * dk)), { ...b, evre: "mola", bitis: 30 * dk })
    assert.deepEqual(duz(m.donguIlerle(b, 70 * dk)), { ...b, tur: 3, bitis: 85 * dk })
    assert.equal(m.donguIlerle(b, 114 * dk).tur, 4)
    assert.equal(m.donguIlerle(b, 115 * dk), null, "son çalışmadan sonra mola yok")
    assert.equal(m.donguGecerli(b), true)
    assert.equal(m.donguGecerli({ ...b, tur: 9 }), false)
    assert.equal(m.donguGecerli(null), false)
})
test("Plasma göstergesi kapalıyken çağrılar çözülür", () => {
    const g = (...c) => duz(m.gostergeCoz(c))
    assert.deepEqual(g("volumeChanged", 40), { simge: "ses", oran: 0.4, yazi: "%40" })
    assert.deepEqual(g("volumeChanged", 0, 150), { simge: "sessiz", oran: 0, yazi: "%0" })
    assert.equal(g("microphoneVolumeChanged", 0).yazi, "Mikrofon kapalı")
    assert.deepEqual(g("screenBrightnessChanged", 60, "eDP-1", "Ekran"), { simge: "isik", oran: 0.6, yazi: "%60" })
    assert.equal(g("wifiEnabledChanged", false).yazi, "Wi-Fi kapalı")
    assert.equal(g("powerProfileChanged", "balanced").yazi, "Dengeli güç")
    assert.equal(g("showText", "ikon", "Merhaba").yazi, "Merhaba")
    assert.equal(g("hide"), null)
})
test("mikrofon, kamera, ekran", () => {
    const a = { tur: "mikrofon", ad: "Discord" }, b = { tur: "ekran", ad: "Obs" }
    assert.equal(m.kullanimYazi(a), "Discord mikrofonu kullanıyor")
    assert.deepEqual(duz(m.kullanimTurleri([b, a, a])), ["mikrofon", "ekran"])
    assert.deepEqual(duz(m.yeniKullanan([a], [a, b])), b)
    assert.equal(m.yeniKullanan([a, b], [b]), null)
})
test("raf: yalnız yerel dosyalar, yinelenmez, adlar bozulmaz", () => {
    const l = duz(m.rafaEkle([], ["file:///ev/%C5%9Fark%C4%B1%20%231.mp3", "https://x.org/a.png", "file:///ev/foto/", "file:///ev/foto"], 40))
    assert.deepEqual(l.map(x => x.yol), ["/ev/şarkı #1.mp3", "/ev/foto"])
    assert.equal(l[0].url, "file:///ev/%C5%9Fark%C4%B1%20%231.mp3")
    assert.equal(m.rafaEkle(l, ["file:///ev/b"], 2).length, 2)
    assert.equal(m.dosyaSimgesi("/a/b.PDF", false), "application-pdf")
    assert.equal(m.dosyaSimgesi("/a/b.webp", false), "image-x-generic")
    assert.equal(m.dosyaSimgesi("/a/.gizli", false), "application-octet-stream")
    assert.equal(m.dosyaSimgesi("/a/b.zip", true), "folder")
})
test("ok tuşları görünen yerleşimi izler", () => {
    const k = (x, y, w = 40, h = 40) => ({ x, y, w, h })
    const l = [k(0, 0, 100, 80), k(110, 0, 100, 80), k(220, 0, 100, 80), k(0, 100), k(150, 100), k(200, 100, 120)]
    assert.equal(m.yonBul(l, 0, "sag"), 1)
    assert.equal(m.yonBul(l, 1, "asagi"), 4)
    assert.equal(m.yonBul(l, 5, "yukari"), 2)
    assert.equal(m.yonBul(l, 3, "sol"), -1)
    assert.equal(m.yonBul(l, 0, "yukari"), -1)
})
test("en önemli iş bitmesine en az kalandır", () => {
    const is = (id, islenen, durum = "suruyor", hiz = 10) => ({ id, islenen, toplam: 1000, hiz, durum })
    assert.equal(m.isSec([is(1, 100), is(2, 900), is(3, 1000, "bitti")]).id, 2)
    assert.equal(m.isSec([is(1, 100, "suruyor", 0), is(2, 100)]).id, 2)
    assert.equal(m.isSec([is(5, 1, "suruyor", 0), is(4, 1, "suruyor", 0)]).id, 4)
    assert.equal(m.isSec([]), null)
})
test("süre biçimi", () => {
    assert.equal(m.sureYaz(9), "9 sn")
    assert.equal(m.sureYaz(130), "2 dk 10 sn")
    assert.equal(m.sureYaz(1530), "25 dk")
    assert.equal(m.sureYaz(7500), "2 sa 5 dk")
    assert.equal(m.sureYaz(-1), "")
    assert.equal(m.saatYaz(187), "3:07")
    assert.equal(m.saatYaz(3729), "1:02:09")
    assert.equal(m.saatYaz(NaN), "0:00")
})
test("boyut ve iş metni", () => {
    assert.equal(m.boyutYaz(1234567), "1,2 MB")
    assert.equal(m.boyutYaz(0), "0 B")
    assert.equal(m.isAltYazi({ durum: "suruyor", islenen: 1e9, toplam: 3e9, hiz: 1e8 }), "20 sn kaldı · 1 / 3 GB")
    assert.equal(m.isAltYazi({ durum: "askida", islenen: 1e9, toplam: 3e9, hiz: 1e8 }), "Duraklatıldı · 1 / 3 GB")
    assert.equal(m.isAltYazi({ durum: "suruyor", islenen: 5e8, toplam: 3e9, hiz: 0 }), "500 MB / 3 GB")
    assert.equal(m.isAltYazi({ durum: "suruyor", islenen: 0, toplam: 0, hiz: 0, baslik: "" }), "Hazırlanıyor")
    assert.equal(m.isAdi({ toplam_dosya: 42, ad: "a.png" }), "42 dosya")
})
test("bildirim metni düz yazıya çevrilir", () => {
    assert.equal(m.duzYazi('<?xml version="1.0"?><html>Metin <b>kalın</b><br/>a &lt; b &amp;amp;</html>\n'), "Metin kalın\na < b &amp;")
    assert.equal(m.duzYazi("3 < 5"), "3 < 5")
})
test("rahatsız etme", () => {
    const r = { sessiz: true, acilGecsin: true, onemsizGecsin: true }
    assert.equal(m.bildirimGecer({ aciliyet: 2 }, r), false)
    assert.equal(m.bildirimGecer({ aciliyet: 4 }, r), true)
    assert.equal(m.bildirimGecer({ aciliyet: 4 }, { ...r, acilGecsin: false }), false)
    assert.equal(m.bildirimGecer({ aciliyet: 1 }, { sessiz: false, onemsizGecsin: false }), false)
    assert.equal(m.bildirimSuresi(-1, false), 6000)
    assert.equal(m.bildirimSuresi(500, false), 4000)
    assert.equal(m.bildirimSuresi(8000, true), 0)
})
test("tam ekranda gizlenir", () => {
    const e = { x: 0, y: 0, width: 1920, height: 1080 }
    const p = o => ({ x: 0, y: 0, w: 1920, h: 1080, tam: false, etkin: false, kucuk: false, ...o })
    assert.equal(m.gizlensin([p({ tam: true, etkin: true })], e), true)
    assert.equal(m.gizlensin([p({ tam: true }), p({ etkin: true, w: 600 })], e), false)
    assert.equal(m.gizlensin([p({ tam: true, kucuk: true })], e), false)
    assert.equal(m.gizlensin([p({ tam: true, x: 1920 })], e), false, "öbür ekrandaki tam ekran saymaz")
    assert.equal(m.gizlensin([p({ tam: true }), p({ etkin: true, x: 1920 })], e), true)
    assert.equal(m.gizlensin([p({ tam: true })], e), false, "hiçbir pencere etkin değilse masaüstündeyiz")
    assert.equal(m.gizlensin([p({ tam: true, etkin: true })], e, true), false, "masaüstü gösterilirken")
    assert.equal(m.gizlensin([], e), false)
})
test("konumu olmayan pencere satırı atlanır", () => {
    assert.equal(m.pencereSatiri({ IsFullScreen: true, IsActive: true }), null)
    assert.equal(m.pencereSatiri(undefined), null)
    assert.deepEqual(duz(m.pencereSatiri({ Geometry: { x: 1, y: 2, width: 3, height: 4 }, IsActive: true })),
        { x: 1, y: 2, w: 3, h: 4, tam: false, etkin: true, kucuk: false })
})
test("hap üst panelin içine ortalanıp sığar", () => {
    assert.deepEqual(duz(m.yerlesim(true, 32, -1)), { mini: 28, ust: 2 })
    assert.deepEqual(duz(m.yerlesim(true, 60, -1)), { mini: 36, ust: 12 })
    assert.deepEqual(duz(m.yerlesim(true, 0, -1)), { mini: 32, ust: 6 })
    assert.deepEqual(duz(m.yerlesim(false, 32, -1)), { mini: 32, ust: 8 })
    assert.equal(m.yerlesim(true, 32, 0).ust, 0, "kullanıcının verdiği pay geçer")
    for (let k = 24; k <= 60; ++k) { const y = m.yerlesim(true, k, -1); assert.ok(y.ust + y.mini <= k, "panel " + k) }
})
test("üst panelin kalınlığı yalnız bu ekrandan okunur", () => {
    const e = { x: 1920, y: 0 }, p = (konum, x, boy) => ({ konum, x, y: 0, boy })
    assert.equal(m.ustPanel([p("top", 0, 32), p("bottom", 1920, 44)], e), 0)
    assert.equal(m.ustPanel([p("top", 1920, 32), p("top", 1920, 40)], e), 40)
    assert.equal(m.ustPanel(null, e), 0)
})
test("bildirim geçmişi: yenisi önde, aynı kimlik yinelenmez, sınırı aşmaz", () => {
    let l = []
    for (let i = 1; i <= 5; ++i) l = m.gecmiseEkle(l, { kimlik: i, baslik: "b" + i }, i, 3)
    assert.deepEqual(duz(l.map(x => x.kimlik)), [5, 4, 3])
    l = m.gecmiseEkle(l, { kimlik: 4, baslik: "değişti" }, 9, 3)
    assert.deepEqual(duz(l.map(x => x.baslik)), ["değişti", "b5", "b3"])
    assert.deepEqual([30e3, 5 * 60e3, 3 * 3600e3, 50 * 3600e3].map(t => m.zamanOnce(0, t)), ["şimdi", "5 dk", "3 sa", "2 gün"])
})
test("bekleyen bildirimler birikmez: görünen ve aciller kalır, en eskiler taşar", () => {
    const b = (kimlik, aciliyet = 2) => ({ kimlik, aciliyet }), k = l => duz(l.map(x => x.kimlik))
    const t = m.kuyrukSinirla([b(1), b(2), b(3, 4), b(4), b(5), b(6), b(7)], 5)
    assert.deepEqual([k(t.kalan), k(t.tasan)], [[1, 3, 5, 6, 7], [2, 4]])
    assert.equal(m.kuyrukSinirla([b(1), b(2)], 5).tasan.length, 0)
})
test("ağ hızı", () => assert.deepEqual([0, 999, 1500, 45600, 2.34e6].map(b => m.hizYaz(b)), ["0 KB/s", "0 KB/s", "2 KB/s", "46 KB/s", "2,3 MB/s"]))
test("pil olayları", () => {
    const d = (yuzde, durum) => ({ var: true, yuzde, durum })
    assert.equal(m.pilOlayi(d(50, 2), d(50, 1)), "takildi")
    assert.equal(m.pilOlayi(d(21, 2), d(20, 2)), "az")
    assert.equal(m.pilOlayi(d(20, 2), d(19, 2)), "")
    assert.equal(m.pilOlayi(null, d(10, 2)), "")
    assert.equal(m.pilOlayi(d(21, 1), d(20, 1)), "")
})
test("kapak rengi canlı ve okunur seçilir", () => {
    const px = (r, g, b, n) => Array(n).fill([r, g, b, 255]).flat()
    const r = m.canliRenk([...px(20, 20, 20, 50), ...px(255, 92, 70, 20), ...px(245, 245, 245, 40)])
    assert.ok(r.h < 0.05 && r.l >= 0.62)
    assert.equal(m.canliRenk(px(128, 128, 128, 30)), null)
})
test("yay hedefe varır, taşması ölçülüdür, kare hızı sonucu bozmaz", () => {
    for (const fps of [30, 60, 144]) {
        let s = { x: 90, v: 0 }, en = 0, t = 0
        do { s = m.yay(s.x, s.v, 400, 260, 24, 1 / fps); en = Math.max(en, s.x); t += 1 / fps } while (!s.durdu && t < 3)
        assert.ok(t < 0.9, `${fps} fps: ${t}`)
        assert.ok(en > 402 && en < 420, `${fps} fps taşma: ${en}`)
    }
})
