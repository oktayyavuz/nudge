import QtQuick
import org.kde.kirigami.primitives as KP
import "mantik.js" as M

// Resimde kendi küçük görüntüsü, diğerlerinde sistemin dosya simgesi.
Item {
    id: kok
    required property var dosya
    KP.Icon {
        anchors.centerIn: parent; width: 48; height: 48
        visible: resim.status !== Image.Ready
        source: M.dosyaSimgesi(kok.dosya.yol, kok.dosya.klasor); fallback: "unknown"
    }
    Image {
        id: resim
        anchors.fill: parent
        source: M.dosyaSimgesi(kok.dosya.yol, kok.dosya.klasor) === "image-x-generic" && kok.dosya.var_ ? kok.dosya.url : ""
        sourceSize: Qt.size(128, 128)
        fillMode: Image.PreserveAspectFit
        asynchronous: true; smooth: true; autoTransform: true
    }
}
