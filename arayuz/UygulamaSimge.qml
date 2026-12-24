import QtQuick
import org.kde.kirigami.primitives as KP
import org.kde.kirigami.platform as Kirigami

// Uygulamanın simgesi ya da bildirimin kendi resmi; ikisi de yoksa adının baş harfi.
Item {
    id: kok
    property var resim: null
    property var simgeler: []
    property string uygulama
    Kutu {
        anchors.fill: parent; radius: Tema.kose; visible: !simge.bulundu; color: Tema.yuzeyUst
        Yazi {
            anchors.centerIn: parent
            text: (kok.uygulama || "?").charAt(0).toLocaleUpperCase(Qt.locale("tr_TR"))
            font.pixelSize: Math.round(kok.height * 0.5); font.weight: Font.Bold
        }
    }
    KP.Icon {
        id: simge
        property int n: 0
        // Hazır resim verilince Kirigami durumu "yükleniyor"da bırakıyor; resimde geçerliliğe bak.
        readonly property bool bulundu: kok.resim ? valid : source !== "" && status === KP.Icon.Ready
        readonly property var kaynaklar: [kok.resim, kok.simgeler]
        onKaynaklarChanged: n = 0
        anchors.fill: parent
        source: kok.resim || (kok.simgeler[Math.min(n, kok.simgeler.length - 1)] ?? "")
        fallback: ""; placeholder: ""; roundToIconSize: false
        // Tek renkli (symbolic) simgeler koyu zeminde açık görünsün
        Kirigami.Theme.inherit: false; Kirigami.Theme.textColor: Tema.yazi
        // Tema bu adı bilmiyorsa sıradaki adı dene.
        onStatusChanged: if (status === KP.Icon.Error && !kok.resim && n < kok.simgeler.length - 1) Qt.callLater(() => ++n)
        opacity: bulundu ? 1 : 0
    }
    // Resmin köşelerini hapın rengiyle yuvarla
    Kutu {
        readonly property int k: 6
        anchors.fill: parent; anchors.margins: -k; radius: Tema.kose + k; color: "transparent"
        border.width: k; border.color: Tema.hap; visible: !!kok.resim && simge.bulundu
    }
}
