.pragma library
// Arayüzden bağımsız kararlar ve biçimler. Testi: testler/mantik.test.mjs

// Geçici olayların önceliği: yüksek olan düşüğün yerini alır.
var OLAY = { bildirim: 6, evre: 5, olcum: 4, haber: 4, pil: 3, kullanim: 3, is: 2, tanitim: 2, sarki: 1 }

function olayAlabilir(simdiki, yeni) {
    return !simdiki || OLAY[yeni] >= OLAY[simdiki]
}

// Süregelen etkinlikler, önemliden önemsize.
function etkinlikler(d) {
    var l = []
    if (d.isSayisi > 0) l.push("is")
    if (d.sayacVar) l.push("sayac")
    if (d.kronoVar) l.push("krono")
    if (d.rafSayisi > 0) l.push("raf")
    if (d.caliyor) l.push("muzik")
    if (d.tercih && l.indexOf(d.tercih) > 0) {
        l.splice(l.indexOf(d.tercih), 1)
        l.unshift(d.tercih)
    }
    return l
}

/* Hapta ne görünecek?
   d: { surukleniyor, panel, sayacBitti, olay, uzerinde, isSayisi, sayacVar, kronoVar, rafSayisi, caliyor, tercih }
   tercih "bos": süren bir iş olsa da kullanıcı boş hali istedi.
   dönen: { ad, genis, ikinci } */
function sec(d) {
    var l = etkinlikler(d)
    if (d.surukleniyor) return { ad: "raf", genis: true, ikinci: "" }
    if (d.sayacBitti) return { ad: "bitti", genis: true, ikinci: "" }
    if (d.panel) return { ad: d.panel, genis: true, ikinci: "" }
    if (d.olay === "bildirim") return { ad: "bildirim", genis: true, ikinci: "" }
    if (d.olay === "evre" && d.sayacVar) return { ad: "evre", genis: true, ikinci: "" }
    if (d.olay === "tanitim") return { ad: "tanitim", genis: true, ikinci: "" }
    if (d.olay === "olcum" || d.olay === "haber" || d.olay === "pil" || d.olay === "kullanim") return { ad: d.olay, genis: false, ikinci: l[0] || "" }
    if (d.olay === "is" && d.isSayisi > 0) return { ad: "is", genis: true, ikinci: "" }
    if (d.olay === "sarki" && d.caliyor)
        return { ad: "muzik", genis: !!d.uzerinde, kisa: true, ikinci: d.uzerinde ? "" : digeri(l, "muzik") }
    if (d.tercih === "bos") return { ad: "bos", genis: !!d.uzerinde, ikinci: l[0] || "" }
    var ana = l[0] || "bos"
    return { ad: ana, genis: !!d.uzerinde, ikinci: d.uzerinde ? "" : (l[1] || "") }
}
function digeri(l, ad) {
    for (var i = 0; i < l.length; ++i) if (l[i] !== ad) return l[i]
    return ""
}

/* Tekerlek ya da sağ/sol ok: önce süregelen etkinlikler, sonra boş halin bilgileri arasında dolaş.
   simdiki: haptaki görünüm, bilgi: boş halde seçili bilgi. Dönen { tercih, bilgi } ya da null. */
function dolas(d, simdiki, bilgi, bilgiler, adim) {
    var l = etkinlikler({ isSayisi: d.isSayisi, sayacVar: d.sayacVar, kronoVar: d.kronoVar, rafSayisi: d.rafSayisi, caliyor: d.caliyor })
    var n = l.length + bilgiler.length
    if (n < 2) return null
    var i = simdiki === "bos" ? l.length + Math.max(0, bilgiler.indexOf(bilgi)) : Math.max(0, l.indexOf(simdiki))
    i = (i + adim + n) % n
    return i < l.length ? { tercih: l[i], bilgi: bilgi } : { tercih: l.length ? "bos" : "", bilgi: bilgiler[i - l.length] }
}
var BILGILER = [
    { ad: "sistem", yazi: "İşlemci, bellek, sıcaklık" }, { ad: "ag", yazi: "Ağ hızı" }, { ad: "pil", yazi: "Pil" },
    { ad: "saat", yazi: "Saat" }, { ad: "hic", yazi: "Hiçbir şey" }
]
function hizYaz(b) { return b < 1000 ? "0 KB/s" : boyutYaz(b < 1e6 ? Math.round(b / 1000) * 1000 : b) + "/s" }

// En önemli iş: önce süren, sonra bitmesine en az kalan; bitenler en sonda.
function isSec(isler) {
    var sira = { suruyor: 0, hata: 1, askida: 2, bitti: 3, iptal: 4 }
    return (isler || []).slice().sort(function (a, b) {
        if (sira[a.durum] !== sira[b.durum]) return sira[a.durum] - sira[b.durum]
        var ka = kalanSaniye(a), kb = kalanSaniye(b)
        if (ka !== kb) return (ka < 0 ? Infinity : ka) - (kb < 0 ? Infinity : kb) || a.id - b.id
        return a.id - b.id
    })[0] || null
}
function kalanSaniye(is) {
    if (!is || !is.hiz || !is.toplam || is.islenen > is.toplam) return -1
    return Math.ceil((is.toplam - is.islenen) / is.hiz)
}

function sureYaz(sn) {
    if (!(sn >= 0) || !isFinite(sn)) return ""
    sn = Math.round(sn)
    if (sn < 60) return sn + " sn"
    if (sn < 3600) {
        var s = sn % 60
        return Math.floor(sn / 60) + " dk" + (sn < 600 && s ? " " + s + " sn" : "")
    }
    if (sn >= 86400) return "1 günden uzun"
    var dk = Math.floor((sn % 3600) / 60)
    return Math.floor(sn / 3600) + " sa" + (dk ? " " + dk + " dk" : "")
}
// 3:07, 1:02:09
function saatYaz(sn) {
    if (!(sn >= 0) || !isFinite(sn)) sn = 0
    sn = Math.floor(sn)
    var sa = Math.floor(sn / 3600), dk = Math.floor((sn % 3600) / 60), s = sn % 60
    var ss = (s < 10 ? "0" : "") + s
    return sa ? sa + ":" + (dk < 10 ? "0" : "") + dk + ":" + ss : dk + ":" + ss
}
function boyutYaz(b) {
    if (!(b > 0)) return "0 B"
    var birim = ["B", "KB", "MB", "GB", "TB"], i = 0
    while (b >= 1000 && i < 4) { b /= 1000; ++i }
    var n = b >= 100 || i === 0 ? Math.round(b).toString() : (Math.round(b * 10) / 10).toString()
    return n.replace(".", ",") + " " + birim[i]
}
function isAltYazi(is) {
    if (!is) return ""
    if (is.durum === "bitti") return "Tamamlandı"
    if (is.durum === "iptal") return "Durduruldu"
    if (is.durum === "hata") return is.hata || "Yarıda kaldı"
    var p = []
    if (is.durum === "askida") p.push("Duraklatıldı")
    else {
        var k = kalanSaniye(is)
        if (k >= 0) p.push(sureYaz(k) + " kaldı")
    }
    if (is.toplam > 0) {
        var a = boyutYaz(is.islenen).split(" "), b = boyutYaz(is.toplam).split(" ")
        p.push(a[0] + (a[1] === b[1] ? "" : " " + a[1]) + " / " + b.join(" "))
    }
    return p.join(" · ") || (is.baslik || "Hazırlanıyor")
}
function isAdi(is) {
    if (!is) return ""
    if (is.toplam_dosya > 1) return is.toplam_dosya + " dosya"
    return is.ad || is.baslik || "Dosya işlemi"
}

// Bildirim metni HTML gelebilir; düz yazıya çevirir.
function duzYazi(s) {
    return String(s || "")
        .replace(/<\?xml[^>]*\?>/g, "").replace(/<br\s*\/?>/gi, "\n").replace(/<\/p>/gi, "\n")
        .replace(/<[a-z\/!][^>]*>/gi, "")
        .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'")
        .replace(/&nbsp;/g, " ").replace(/&amp;/g, "&")
        .replace(/[ \t]+/g, " ").replace(/\s*\n\s*/g, "\n").trim()
}

// Bildirim kaç ms dursun? 0: kendiliğinden kapanmaz.
function bildirimSuresi(zamanAsimi, acil) {
    if (acil || zamanAsimi === 0) return 0
    if (zamanAsimi > 0) return Math.min(15000, Math.max(4000, zamanAsimi))
    return 6000
}
// Rahatsız etme açıkken yalnız izin verilen acil bildirim geçer.
function bildirimGecer(b, r) {
    var acil = b.aciliyet === 4
    if (r.sessiz && !(acil && r.acilGecsin)) return false
    if (b.aciliyet === 1 && !r.onemsizGecsin) return false
    return true
}

/* Görev listesindeki satırdan pencere bilgisi. Açılmakta olan uygulamanın satırında konum yoktur: null. */
function pencereSatiri(m) {
    var g = m && m.Geometry
    if (!g) return null
    return { x: g.x, y: g.y, w: g.width, h: g.height, tam: !!m.IsFullScreen, etkin: !!m.IsActive, kucuk: !!m.IsMinimized }
}

/* Bu ekranda tam ekran bir pencere öndeyse hap gizlenir. Görünür kalır:
   - masaüstü gösteriliyorsa (Meta+D),
   - bu ekranda başka bir pencere etkinse (tam ekranın üstüne açılmışsa),
   - hiçbir pencere etkin değilse (masaüstüne ya da panele geçilmişse). */
function gizlensin(pencereler, ekran, masaustu) {
    if (masaustu) return false
    var burada = pencereler.filter(function (p) {
        return !p.kucuk && p.x < ekran.x + ekran.width && p.x + p.w > ekran.x
            && p.y < ekran.y + ekran.height && p.y + p.h > ekran.y
    })
    var tam = burada.some(function (p) { return p.tam })
    var etkin = burada.filter(function (p) { return p.etkin })[0]
    if (etkin) return etkin.tam
    // Etkin pencere öbür ekrandaysa buradaki tam ekran video yine öndedir
    return tam && pencereler.some(function (p) { return p.etkin })
}

/* Hapın boş haldeki boyu ve üstten payı. kalinlik: üstteki panelin kalınlığı (yoksa 0),
   pay: kullanıcının verdiği boşluk (-1: kendiliğinden). Hap panelin içine ortalanıp sığar. */
function yerlesim(ustte, kalinlik, pay) {
    var icinde = ustte && kalinlik >= 24
    var mini = icinde ? 2 * Math.round(sinirla(kalinlik - 4, 24, 36) / 2) : 32
    return { mini: mini, ust: pay >= 0 ? pay : icinde ? Math.max(0, Math.round((kalinlik - mini) / 2)) : ustte ? 6 : 8 }
}
// plasmashell'den gelen panel listesi: [{ x, y, w, h, konum, boy }]. Bu ekranın üst panelinin kalınlığı.
function ustPanel(paneller, ekran) {
    var p = (paneller || []).filter(function (p) { return p.konum === "top" && p.x === ekran.x && p.y === ekran.y })
    return p.reduce(function (en, p) { return Math.max(en, p.boy) }, 0)
}

// --- Bildirim geçmişi: yeniden eskiye, en çok enCok kayıt; aynı kimlik yenilenir ---
function gecmiseEkle(liste, b, zaman, enCok) {
    var k = { kimlik: b.kimlik, uygulama: b.uygulama, baslik: b.baslik, metin: b.metin, simgeler: b.simgeler, varsayilan: b.varsayilan, zaman: zaman, yeni: true }
    return [k].concat(liste.filter(function (x) { return x.kimlik !== b.kimlik })).slice(0, enCok)
}
// Bekleyen bildirim sırası: görünen (ilk) ve acil olanlar kalır, sığmayan en eskiler taşar.
function kuyrukSinirla(kuyruk, enCok) {
    var kalan = kuyruk.slice(), tasan = []
    for (var i = 1; i < kalan.length && kalan.length > enCok;) {
        if (kalan[i].aciliyet === 4) ++i
        else tasan.push(kalan.splice(i, 1)[0])
    }
    return { kalan: kalan, tasan: tasan }
}
function zamanOnce(zaman, simdi) {
    var dk = Math.floor((simdi - zaman) / 60000)
    if (dk < 1) return "şimdi"
    if (dk < 60) return dk + " dk"
    if (dk < 1440) return Math.floor(dk / 60) + " sa"
    return Math.floor(dk / 1440) + " gün"
}

// Pil olayı: "az", "takildi" ya da "" (durum kodları UPower: 1 şarj, 2 boşalıyor, 4 dolu)
function pilOlayi(once, simdi) {
    if (!once || !simdi || !simdi.var) return ""
    if (once.durum === 2 && (simdi.durum === 1 || simdi.durum === 4 || simdi.durum === 5)) return "takildi"
    if (simdi.durum !== 2) return ""
    var esik = [20, 10, 5]
    for (var i = 0; i < esik.length; ++i)
        if (once.yuzde > esik[i] && simdi.yuzde <= esik[i]) return "az"
    return ""
}

// Kapaktan canlı ve koyu zeminde okunur bir renk seçer. veri: RGBA dizisi
function canliRenk(veri) {
    var kova = {}
    for (var i = 0; i + 3 < veri.length; i += 4) {
        if (veri[i + 3] < 128) continue
        var h = hsl(veri[i], veri[i + 1], veri[i + 2])
        if (h[1] < 0.25 || h[2] < 0.12 || h[2] > 0.93) continue
        var k = Math.floor(h[0] * 18)
        var t = kova[k] || (kova[k] = { p: 0, h: 0, s: 0, l: 0 })
        var agirlik = h[1] * (1 - Math.abs(h[2] - 0.55))
        t.p += agirlik; t.h += h[0] * agirlik; t.s += h[1] * agirlik; t.l += h[2] * agirlik
    }
    var en = null
    for (var a in kova) if (!en || kova[a].p > en.p) en = kova[a]
    if (!en) return null
    return { h: en.h / en.p, s: Math.min(1, Math.max(0.55, en.s / en.p)), l: Math.min(0.78, Math.max(0.62, en.l / en.p)) }
}
function hsl(r, g, b) {
    r /= 255; g /= 255; b /= 255
    var mx = Math.max(r, g, b), mn = Math.min(r, g, b), l = (mx + mn) / 2, d = mx - mn
    if (!d) return [0, 0, l]
    var s = d / (1 - Math.abs(2 * l - 1))
    var h = mx === r ? ((g - b) / d + 6) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4
    return [h / 6, s, l]
}

// Yay: konum ve hızı dt saniye ilerletir. Kare hızından bağımsız olsun diye küçük adımlarla.
function yay(x, v, hedef, sertlik, sonum, dt) {
    dt = Math.min(dt, 0.064)
    while (dt > 0) {
        var h = Math.min(dt, 0.004)
        v += (sertlik * (hedef - x) - sonum * v) * h
        x += v * h
        dt -= h
    }
    return { x: x, v: v, durdu: Math.abs(hedef - x) < 0.15 && Math.abs(v) < 4 }
}

/* Çalışma ve mola döngüsü. d: { evre: "odak"|"mola", tur, turlar, odak, mola, bitis }
   Şimdiki ana kadar geçen evreleri atlar (uyku ya da kapalıyken de doğru kalsın); döngü bittiyse null. */
function donguIlerle(d, simdi) {
    var y = { evre: d.evre, tur: d.tur, turlar: d.turlar, odak: d.odak, mola: d.mola, bitis: d.bitis }
    while (y.bitis <= simdi) {
        if (y.evre === "odak") {
            if (y.tur >= y.turlar) return null
            y.evre = "mola"; y.bitis += y.mola * 60000
        } else {
            y.evre = "odak"; ++y.tur; y.bitis += y.odak * 60000
        }
    }
    return y
}
function donguGecerli(d) {
    return !!d && (d.evre === "odak" || d.evre === "mola") && d.tur >= 1 && d.tur <= d.turlar && d.turlar <= 12
        && d.odak >= 1 && d.odak <= 180 && d.mola >= 1 && d.mola <= 60 && d.bitis > 0
}

/* Plasma'nın göstergesi kapalıyken ona giden çağrı: [üye, değerler...]
   dönen { simge, oran, yazi } ya da null. oran -1: yalnız yazı. */
function gostergeCoz(c) {
    var a = c[1]
    function olc(simge, n) { return { simge: simge, oran: Math.max(0, n) / 100, yazi: "%" + Math.max(0, n) } }
    function yaz(simge, y) { return y ? { simge: simge, oran: -1, yazi: y } : null }
    function acik(ad) { return yaz("bilgi", ad + (a ? " açık" : " kapalı")) }
    switch (c[0]) {
    case "volumeChanged": return olc(a > 0 ? "ses" : "sessiz", a)
    case "mediaPlayerVolumeChanged": return olc(a > 0 ? "ses" : "sessiz", a)
    case "microphoneVolumeChanged": return a > 0 ? olc("mikrofon", a) : yaz("mikrofon", "Mikrofon kapalı")
    case "brightnessChanged": case "screenBrightnessChanged": case "keyboardBrightnessChanged": return olc("isik", a)
    case "kbdLayoutChanged": return yaz("bilgi", a && "Klavye: " + a)
    case "virtualDesktopChanged": return yaz("bilgi", a)
    case "touchpadEnabledChanged": return acik("Dokunmatik yüzey")
    case "wifiEnabledChanged": return acik("Wi-Fi")
    case "bluetoothEnabledChanged": return acik("Bluetooth")
    case "wwanEnabledChanged": return acik("Mobil internet")
    case "virtualKeyboardEnabledChanged": return acik("Ekran klavyesi")
    case "powerManagementInhibitedChanged": return yaz("bilgi", a ? "Uyku ve ekran kapanması engelli" : "Uyku ve ekran kapanması serbest")
    case "powerProfileChanged": return yaz("simsek", { "power-saver": "Güç tasarrufu", balanced: "Dengeli güç", performance: "Yüksek performans" }[a] || a)
    case "showText": return yaz("bilgi", c[2])
    }
    return null
}

// "Discord mikrofonu kullanıyor"
var KULLANIM = {
    mikrofon: { ad: "Mikrofon", fiil: "mikrofonu kullanıyor" },
    kamera: { ad: "Kamera", fiil: "kamerayı kullanıyor" },
    ekran: { ad: "Ekran", fiil: "ekranı görüyor" }
}
function kullanimYazi(k) { return k.ad + " " + KULLANIM[k.tur].fiil }
function kullanimTurleri(liste) {
    return ["mikrofon", "kamera", "ekran"].filter(function (t) { return liste.some(function (k) { return k.tur === t }) })
}
function yeniKullanan(once, simdi) {
    return simdi.filter(function (k) { return !once.some(function (o) { return o.tur === k.tur && o.ad === k.ad }) })[0] || null
}

// --- Dosya rafı: yalnız yerel dosyaların yolu tutulur ---
function yerelYol(url) {
    var m = /^file:\/\/(?:localhost)?(\/.*)$/.exec(String(url))
    if (!m) return ""
    var y
    try { y = decodeURIComponent(m[1]) } catch (e) { y = m[1] }
    return y.length > 1 ? y.replace(/\/+$/, "") : y
}
function yolUrl(yol) { return "file://" + yol.split("/").map(encodeURIComponent).join("/") }
function dosyaAdi(yol) { return yol.split("/").pop() || "/" }
var TURLER = [
    ["image-x-generic", /^(png|jpe?g|webp|gif|bmp|svgz?|avif|heic|tiff?|ico)$/], ["video-x-generic", /^(mp4|mkv|webm|mov|avi|m4v)$/],
    ["audio-x-generic", /^(mp3|flac|ogg|opus|wav|m4a|aac)$/], ["package-x-generic", /^(zip|rar|7z|tar|gz|xz|zst|bz2|tgz|deb|rpm|iso)$/],
    ["x-office-spreadsheet", /^(xlsx?|ods|csv)$/], ["x-office-document", /^(docx?|odt|rtf|epub)$/], ["x-office-presentation", /^(pptx?|odp)$/], ["text-x-generic", /^(txt|md|log)$/]
]
// Sistem temasındaki dosya simgesinin adı
function dosyaSimgesi(yol, klasor) {
    if (klasor) return "folder"
    var ad = dosyaAdi(yol), i = ad.lastIndexOf("."), u = i > 0 ? ad.slice(i + 1).toLowerCase() : ""
    if (u === "pdf") return "application-pdf"
    var t = TURLER.filter(function (t) { return t[1].test(u) })[0]
    return t ? t[0] : "application-octet-stream"
}
function rafaEkle(liste, urller, enCok) {
    var y = liste.slice()
    for (var i = 0; i < urller.length; ++i) {
        var yol = yerelYol(urller[i])
        if (yol && !y.some(function (d) { return d.yol === yol })) y.push({ yol: yol, ad: dosyaAdi(yol), url: yolUrl(yol), var_: true, klasor: false })
    }
    return y.slice(0, enCok)
}

/* Ok tuşlarıyla dolaşma: kutular [{ x, y, w, h }], i şu anki. Yöndeki en yakın kutunun sırası, yoksa -1. */
function yonBul(kutular, i, yon) {
    var a = kutular[i], en = -1, enAz = Infinity
    if (!a) return -1
    var yatay = yon === "sol" || yon === "sag", isaret = yon === "sag" || yon === "asagi" ? 1 : -1
    for (var j = 0; j < kutular.length; ++j) {
        var b = kutular[j]
        if (j === i) continue
        var dx = b.x + b.w / 2 - a.x - a.w / 2, dy = b.y + b.h / 2 - a.y - a.h / 2
        var ileri = (yatay ? dx : dy) * isaret
        if (ileri < 4) continue
        // Aynı satır/sütunda sayılması için kenarları örtüşmeli
        var ortus = yatay ? Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y) : Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x)
        if (yatay && ortus <= 0) continue
        var bedel = ileri + (ortus > 0 ? 0 : 60) + Math.abs(yatay ? dy : dx) * 0.6
        if (bedel < enAz) { enAz = bedel; en = j }
    }
    return en
}

function sinirla(n, a, b) { return Math.max(a, Math.min(b, n)) }
