import QtQuick
import "mantik.js" as M

// Mikrofonu, kamerayı, ekranı kim kullanıyor?
Item {
    id: kok
    required property var liste
    signal kapat()
    implicitWidth: 340
    implicitHeight: Math.max(1, satirlar.implicitHeight) + 28
    Column {
        id: satirlar
        x: 16; y: 14; width: parent.implicitWidth - 32; spacing: 4
        Repeater {
            model: kok.liste.slice(0, 6)
            Item {
                id: s
                required property var modelData
                width: satirlar.width; height: 40
                Kutu {
                    width: 36; height: 36; radius: Tema.kose; anchors.verticalCenter: parent.verticalCenter; color: Tema.kirmizi
                    Simge { anchors.centerIn: parent; ad: s.modelData.tur; boy: 20; renk: Tema.murekkep }
                }
                Yazi { x: 48; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - turu.width - 12; text: s.modelData.ad; font.pixelSize: 15; font.weight: Font.Bold }
                Yazi { id: turu; anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } text: M.KULLANIM[s.modelData.tur].ad; color: Tema.soluk }
            }
        }
    }
    Dugme { anchors.fill: parent; klavye: false; onTiklandi: kok.kapat() }
}
