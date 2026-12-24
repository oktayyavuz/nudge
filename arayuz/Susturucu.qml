import QtQuick

// "Plasma'nın baloncuklarını gizle" ayarını yardımcıya uygulatır. Geri alma işi yardımcıdadır.
Item {
    id: kok
    required property var isler
    required property var bildirimler
    readonly property bool bildirim: Ayar.plasmaGizle && Ayar.bildirimler && bildirimler.acilGecer
    readonly property bool gosterge: Ayar.plasmaGizle && Ayar.sesIsik
    property bool tutuluyor: false      // Plasma'nın bildirim baloncukları şu an bizim isteğimizle susuyor
    property bool _dokunuldu: false
    signal geriAcildi()

    onBildirimChanged: t.restart()
    onGostergeChanged: t.restart()
    // Susma durumu değişti ya da plasmashell yeniden başladı: isteğimiz duruyor mu?
    Connections {
        target: kok.bildirimler
        function onDurumDegisti() { if (kok.bildirim) sonra.restart() }
    }
    Timer { id: sonra; interval: 700; onTriggered: kok.uygula() }
    Timer { id: t; interval: 60; onTriggered: kok.uygula() }
    function uygula() {
        if (!bildirim && !gosterge && !_dokunuldu) return
        _dokunuldu = true
        isler.cagir("Baloncuklar", [bildirim, gosterge], r => {
            const n = Number(r.values[0])
            tutuluyor = n === 1
            // Kullanıcı Plasma'nın bildirim menüsünden "Rahatsız etme"yi kapattı: ona uy.
            if (n === 2 && bildirim) { Ayar.plasmaGizle = false; geriAcildi() }
        })
    }
    Component.onCompleted: t.restart()
}
