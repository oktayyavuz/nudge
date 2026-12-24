import QtQuick

// Kronometre.
Item {
    id: kok
    property bool var_: false
    property bool calisiyor: false
    property bool ince: false            // geniş görünürken salise de değişsin
    property double basladi: 0
    property double birikmis: 0          // ms
    property double gecen: 0             // ms
    function baslat() { var_ = true; if (calisiyor) return; basladi = Date.now(); calisiyor = true; say() }
    function duraklat() { if (!calisiyor) { baslat(); return } say(); birikmis = gecen; calisiyor = false }
    function sifirla() { birikmis = 0; gecen = 0; basladi = Date.now() }
    function kapat() { calisiyor = false; var_ = false; birikmis = 0; gecen = 0 }
    function say() { gecen = birikmis + (calisiyor ? Date.now() - basladi : 0) }
    // Sıradaki değişim tam saniyeye (geniş görünürken onda bire) denk gelsin
    function kur() { say(); saat.interval = ince ? 100 : Math.max(50, 1005 - gecen % 1000); saat.restart() }
    onInceChanged: if (calisiyor) kur()
    onCalisiyorChanged: if (calisiyor) kur(); else saat.stop()
    Timer { id: saat; onTriggered: kok.kur() }
}
