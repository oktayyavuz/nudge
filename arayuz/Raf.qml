import QtQuick
import "mantik.js" as M

// Dosya rafı. Dosyalara dokunmaz; yalnız yollarını bellekte tutar, Nudge kapanınca unutur.
Item {
    id: kok
    required property var isler         // yardımcıya sormak için
    property bool acik: true
    property var dosyalar: []
    readonly property var gorunen: acik ? dosyalar : []
    readonly property int enCok: 60

    function ekle(urller) {
        const y = M.rafaEkle(dosyalar, Array.from(urller), enCok)
        const eklendi = y.length > dosyalar.length
        dosyalar = y
        yokla()
        return eklendi
    }
    function cikar(yollar) { dosyalar = dosyalar.filter(d => !yollar.includes(d.yol)) }
    function bosalt() { dosyalar = [] }
    // Bu arada silinen ya da taşınan dosya soluk görünsün
    function yokla() {
        const yollar = dosyalar.map(d => d.yol)
        if (!yollar.length) return
        isler.cagir("Dosyalar", [JSON.stringify(yollar)], r => {
            const b = JSON.parse(String(r.values[0])), h = {}
            yollar.forEach((y, i) => h[y] = b[i])
            let degisti = false
            const yeni = dosyalar.map(d => {
                const s = h[d.yol]
                if (!s || (s[0] === d.var_ && s[1] === d.klasor)) return d
                degisti = true
                return Object.assign({}, d, { var_: s[0], klasor: s[1] })
            })
            if (degisti) dosyalar = yeni
        })
    }
}
