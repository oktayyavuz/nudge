import QtQuick

// Hızlı not: tek sayfa, kendiliğinden kaydolur. Yazı alanı klavyeyi alan pencerededir (main.qml);
// burası yalnız çerçevesini çizer.
Item {
    id: kok
    property bool kaydedildi: true
    signal geri()
    signal kopyala()
    readonly property rect alan: Qt.rect(16, 52, implicitWidth - 32, implicitHeight - 68)
    implicitWidth: 372; implicitHeight: 260
    Baslik {
        x: 16; y: 12; width: parent.implicitWidth - 32; yazi: "Not"
        onGeri: kok.geri()
        Yazi { text: kok.kaydedildi ? "Kaydedildi" : "Yazılıyor"; font.pixelSize: 13; color: Tema.soluk; anchors.verticalCenter: parent.verticalCenter }
        YaziDugme { height: 32; yazi: "Kopyala"; onTiklandi: kok.kopyala() }
    }
    Kutu { x: kok.alan.x; y: kok.alan.y; width: kok.alan.width; height: kok.alan.height; radius: Tema.kose; color: Tema.yuzey }
}
