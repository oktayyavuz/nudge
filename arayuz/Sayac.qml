import QtQuick
import "mantik.js" as M

// Geri sayım. Bitiş anı saklandığı için Nudge yeniden açılınca kaldığı yerden sürer.
Item {
    id: kok
    property int toplam: 0               // sn
    property int kalan: 0
    property double bitis: 0             // ms, epoch
    property bool durdu: false
    readonly property bool var_: toplam > 0 && !bitti
    property bool bitti: false
    property var dongu: null             // çalışma/mola döngüsü, bkz. mantik.js donguIlerle
    property bool donguBitti: false
    readonly property bool molada: dongu?.evre === "mola"
    signal doldu()
    signal evreDegisti()

    function baslat(dk) {
        if (dk <= 0) { iptal(); return }
        dongu = null; donguBitti = false
        toplam = dk * 60; bitti = false; durdu = false
        bitis = Date.now() + toplam * 1000
        say(); sakla()
    }
    function donguBaslat(odak, mola) {
        donguBitti = false; bitti = false; durdu = false
        donguYaz({ evre: "odak", tur: 1, turlar: 4, odak: odak, mola: mola, bitis: Date.now() + odak * 60000 })
        say(); sakla()
    }
    function donguYaz(d) {
        dongu = d
        toplam = (d.evre === "odak" ? d.odak : d.mola) * 60
        bitis = d.bitis
    }
    // Sıradaki evreye geç
    function atla() {
        if (!dongu) return
        durdu = false
        bitis = Date.now()
        say()
    }
    function iptal() { dongu = null; donguBitti = false; toplam = 0; kalan = 0; bitis = 0; bitti = false; durdu = false; sakla() }
    function duraklat() {
        if (durdu) bitis = Date.now() + kalan * 1000
        durdu = !durdu
        sakla()
    }
    function ekle(dk) {
        toplam += dk * 60
        if (durdu) kalan += dk * 60
        else { bitis += dk * 60000; say() }
        sakla()
    }
    function say() {
        kalan = Math.max(0, Math.ceil((bitis - Date.now()) / 1000))
        if (kalan > 0 || toplam <= 0) return
        if (dongu) {
            const y = M.donguIlerle(Object.assign({}, dongu, { bitis: bitis }), Date.now())
            if (y) {
                donguYaz(y)
                kalan = Math.max(0, Math.ceil((bitis - Date.now()) / 1000))
                sakla(); evreDegisti()
                return
            }
            donguBitti = true
        }
        bitti = true; sakla(); doldu()
    }
    function sakla() {
        Ayar.sayacBitis = var_ && !durdu ? bitis : 0
        Ayar.sayacToplam = var_ && !durdu ? toplam : 0
        Ayar.sayacDongu = var_ && !durdu && dongu ? JSON.stringify(Object.assign({}, dongu, { bitis: bitis })) : ""
    }
    Component.onCompleted: {
        let d = null
        try { d = JSON.parse(Ayar.sayacDongu || "null") } catch (e) {}
        if (M.donguGecerli(d)) {
            // Kapalıyken geçen süreyi atla; döngü bu arada bittiyse sessizce unut.
            const y = M.donguIlerle(d, Date.now())
            if (y) { donguYaz(y); say() }
            sakla()
            return
        }
        if (Ayar.sayacToplam > 0 && Ayar.sayacBitis > Date.now()) {
            toplam = Ayar.sayacToplam; bitis = Ayar.sayacBitis; say()
        } else if (Ayar.sayacToplam > 0) sakla()
    }
    Timer {
        // Bir sonraki tam saniyeye kurulur; kayma birikmez.
        id: t
        running: kok.var_ && !kok.durdu; repeat: true
        interval: 1000
        onTriggered: { kok.say(); interval = Math.max(50, (kok.bitis - Date.now()) - (kok.kalan - 1) * 1000 + 5) }
    }
}
