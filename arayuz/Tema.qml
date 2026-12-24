pragma Singleton
import QtQuick
import org.kde.kirigami.platform as Platform

// Renk, ölçü ve yazı değerleri tek yerde. Tek vurgu rengi var: KDE'de seçili olan renk.
QtObject {
    id: kok
    readonly property color hap: "#101113"
    readonly property color kenar: "#2f3136"      // hapın 1 piksellik dış çizgisi
    readonly property color cizgi: "#26282c"      // bölümler arası ayrım
    readonly property color yuzey: "#1e2023"
    readonly property color yuzeyUst: "#2b2e32"
    readonly property color iz: "#33363b"
    readonly property color yazi: "#f2f3f5"
    readonly property color soluk: "#a3a7ae"
    readonly property color murekkep: "#0c0d0f"
    readonly property color kirmizi: "#ff5d52"    // yalnız hata ve kayıt (mikrofon, kamera, ekran)

    property SystemPalette _kde: SystemPalette {}
    // Koyu zeminde okunsun diye yalnız parlaklığı düzeltilir, tonu KDE'ninkidir.
    readonly property color vurgu: {
        const r = _kde.accent
        return Qt.hsla(Math.max(0, r.hslHue), r.hslSaturation, Math.min(0.74, Math.max(0.56, r.hslLightness)), 1)
    }
    readonly property color vurguUst: Qt.lighter(vurgu, 1.12)

    // Boş haldeki yükseklik; üstteki panelin içine sığacak kadar (main.qml ayarlar).
    property int mini: 32
    readonly property int kose: 10

    // Kendi ayarımız ya da KDE'deki "animasyon hızı: anında"
    readonly property bool duragan: Ayar.azHareket || Platform.Units.longDuration <= 1
    readonly property int kisa: kok.duragan ? 0 : 130
    readonly property int orta: kok.duragan ? 0 : 240

    property list<FontLoader> _yazilar: [
        FontLoader { source: Qt.resolvedUrl("yazi/Onest_500Medium.ttf") },
        FontLoader { source: Qt.resolvedUrl("yazi/Onest_600SemiBold.ttf") },
        FontLoader { source: Qt.resolvedUrl("yazi/Onest_700Bold.ttf") },
        FontLoader { source: Qt.resolvedUrl("yazi/Onest_800ExtraBold.ttf") }
    ]
    readonly property string aile: "Onest"
}
