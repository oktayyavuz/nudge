pragma Singleton
import QtQuick
import "mantik.js" as M

// Hapı çizen pencere fareyi hiç yakalamaz; fareyi, hap boyundaki görünmez ikinci pencere dinler.
// Düğmeler buraya kaydolur, gelen konum hangisinin üstündeyse olay ona iletilir.
QtObject {
    id: kok
    property Item sahne: null
    property real yavaslat: 1   // geliştirirken geçişleri yavaş izlemek için
    property var dugmeler: []
    property Item uzerindeki: null
    property Item basilan: null
    property Item odak: null    // klavyeyle seçili düğme

    function ekle(d) { dugmeler.push(d) }
    function cikar(d) {
        dugmeler = dugmeler.filter(x => x !== d)
        if (uzerindeki === d) uzerindeki = null
        if (basilan === d) basilan = null
        if (odak === d) odak = null
    }
    function gorunur(d) {
        for (let o = d; o && o !== sahne; o = o.parent)
            if (!o.visible || !o.enabled || o.opacity < 0.5) return false
        return true
    }
    // Üst üste binenlerden en küçüğü kazanır (karttaki düğme, kartın kendisinden önce gelir).
    function bul(x, y) {
        let en = null
        for (const d of dugmeler) {
            const p = d.mapFromItem(sahne, x, y)
            if (p.x >= 0 && p.y >= 0 && p.x <= d.width && p.y <= d.height && gorunur(d)
                    && (!en || d.width * d.height < en.width * en.height)) en = d
        }
        return en
    }
    function gezin(x, y) { uzerindeki = bul(x, y) }
    function ayril() { uzerindeki = null; basilan = null }
    function bas(x, y) { basilan = uzerindeki = bul(x, y); surukle(x, y); return basilan !== null }
    // Kaydırıcı basılıyken fare nereye giderse gitsin o izler
    function surukle(x, y) { if (!basilan?.kaydirilir) return false; basilan.kaydi(basilan.mapFromItem(sahne, x, y).x); return true }
    // Düğmeye denk geldiyse true
    function birak(x, y) {
        const d = basilan
        basilan = null
        if (!d) return false
        if (!d.kaydirilir && bul(x, y) === d) {
            const p = d.mapFromItem(sahne, x, y)
            d.tiklandi(p.x, p.y)
        }
        return true
    }
    function cevir(x, y, adim) {
        const d = bul(x, y)
        if (d) d.cevrildi(adim)
        return d !== null
    }

    // --- Klavye ---
    function secilebilir() {
        return dugmeler.filter(d => d.klavye && gorunur(d)).map(d => {
            const p = sahne.mapFromItem(d, 0, 0)
            return { d: d, x: p.x, y: p.y, w: d.width, h: d.height }
        }).sort((a, b) => Math.abs(a.y + a.h / 2 - b.y - b.h / 2) > 12 ? a.y + a.h / 2 - b.y - b.h / 2 : a.x - b.x)
    }
    // Ekran değişince seçim kaybolduysa ilk düğmeye geç (kapat ve geri ilk seçilmesin).
    function odakla() {
        if (odak && odak.klavye && gorunur(odak)) return
        const l = secilebilir()
        odak = (l.find(k => k.d.ilkSecim) ?? l.find(k => !["carpi", "sola"].includes(k.d.simge)) ?? l[0])?.d ?? null
    }
    function odakBirak() { odak = null }
    // yon: sol, sag, yukari, asagi, ileri, geri. Gidecek yer yoksa false
    function git(yon) {
        if (odak?.kaydirilir && gorunur(odak) && (yon === "sol" || yon === "sag")) { odak.cevrildi(yon === "sag" ? 1 : -1); return true }
        const l = secilebilir(), i = l.findIndex(k => k.d === odak)
        if (!l.length) return false
        if (i < 0) { odakla(); return true }
        const j = yon === "ileri" ? (i + 1) % l.length : yon === "geri" ? (i + l.length - 1) % l.length : M.yonBul(l, i, yon)
        if (j < 0) return false
        odak = l[j].d
        return true
    }
    function bastir() {
        if (!odak || !gorunur(odak)) { odakla(); return }
        odak.tiklandi(odak.width / 2, odak.height / 2)
    }
}
