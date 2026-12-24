pragma Singleton
import QtQuick
import QtCore

// ~/.config/nudgerc
Settings {
    location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/nudgerc"

    // Konum. 1.1'deki panelinAltinda ve ustBosluk artık okunmuyor; böylece eski dosyayla da yeni konum geçerli.
    property bool panelUstunde: true     // ekranın en üstünde, panelin önünde
    property int ustPay: -1              // -1: panele göre kendiliğinden
    property int yatayKayma: 0
    property string ekran: ""            // boş: birincil ekran

    // Boş hal
    property string bosBilgi: "sistem"   // bkz. mantik.js BILGILER
    property bool tanitildi: false

    // Hapta neler gösterilsin
    property bool sarki: true
    property bool isler: true
    property bool bildirimler: true
    property bool sesIsik: true
    property bool pil: true
    property bool kullanim: true         // mikrofon, kamera, ekran paylaşımı
    property bool raf: true
    property bool gecmis: true

    // Tıklayınca açılan panelin bölümleri
    property bool merkezDugme: true
    property bool merkezKaydirici: true
    property bool merkezMedya: true
    property bool merkezArac: true

    // Davranış
    property bool sayacSesi: true
    property bool azHareket: false
    property bool plasmaGizle: false     // Plasma'nın kendi baloncuklarını sustur
    property int sonSure: 10             // elle seçilen son sayaç süresi (dk)

    // Yeniden açılınca sürsün diye saklanan sayaç (ms, epoch)
    property double sayacBitis: 0
    property int sayacToplam: 0
    property string sayacDongu: ""
}
