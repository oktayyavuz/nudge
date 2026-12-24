import QtQuick

// Alt ekranların üst satırı: geri, ad, sağda isteğe bağlı düğmeler.
Item {
    id: kok
    property string yazi
    default property alias sag: sagda.data
    signal geri()
    height: 32
    Yuvarlak { x: -6; width: 32; height: 32; simge: "sola"; simgeBoy: 18; zemin: Tema.hap; onTiklandi: kok.geri() }
    Yazi { x: 34; anchors.verticalCenter: parent.verticalCenter; text: kok.yazi; font.pixelSize: 16; font.weight: Font.Bold }
    Row { id: sagda; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6 }
}
