import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.workspace.dbus as DBus
import "mantik.js" as M

Kirigami.ApplicationWindow {
    id: kok
    title: "Nudge Ayarları"
    width: Kirigami.Units.gridUnit * 40; height: Kirigami.Units.gridUnit * 25
    minimumWidth: Kirigami.Units.gridUnit * 32; minimumHeight: Kirigami.Units.gridUnit * 20
    visible: true
    readonly property string hizmet: "io.github.oktayyavuz.nudge"
    // Dosyaya yazar ve açık olan hapa hemen iletir
    function yaz(ad, deger) {
        Ayar[ad] = deger
        cagir("AyarYaz", [ad, JSON.stringify(deger)])
    }
    function cagir(uye, args) {
        DBus.SessionBus.asyncCall({ service: hizmet, path: "/io/github/oktayyavuz/nudge", iface: hizmet, member: uye, arguments: args ?? [] }, () => {}, () => {})
    }
    Shortcut { sequences: ["Escape", StandardKey.Close]; onActivated: kok.close() }
    pageStack.globalToolBar.style: Kirigami.ApplicationHeaderStyle.None
    readonly property var bolumler: [
        { ad: "Konum", simge: "transform-move" }, { ad: "Boş hal", simge: "clock" }, { ad: "Hapta görünenler", simge: "view-visible" },
        { ad: "Hızlı panel", simge: "configure" }, { ad: "Davranış", simge: "preferences-other" }]

    component Secenek: QQC2.CheckBox {
        required property string ad
        checked: Ayar[ad]
        onToggled: kok.yaz(ad, checked)
    }
    component Aciklama: QQC2.Label {
        Layout.fillWidth: true; Layout.maximumWidth: Kirigami.Units.gridUnit * 22
        wrapMode: Text.Wrap; opacity: 0.75
    }
    component Sayfa: QQC2.ScrollView {
        default property alias icerik: form.data
        contentWidth: availableWidth
        Kirigami.FormLayout { id: form; width: parent.width }
    }

    pageStack.initialPage: Kirigami.Page {
        padding: 0
        RowLayout {
            anchors.fill: parent; spacing: 0
            QQC2.ScrollView {
                Layout.fillHeight: true; Layout.preferredWidth: Kirigami.Units.gridUnit * 11
                Kirigami.Theme.colorSet: Kirigami.Theme.View; Kirigami.Theme.inherit: false
                background: Rectangle { color: Kirigami.Theme.backgroundColor }
                ListView {
                    id: liste
                    model: kok.bolumler; keyNavigationEnabled: true
                    Component.onCompleted: forceActiveFocus()
                    topMargin: Kirigami.Units.smallSpacing
                    delegate: QQC2.ItemDelegate {
                        required property var modelData
                        required property int index
                        width: ListView.view.width
                        text: modelData.ad; icon.name: modelData.simge
                        highlighted: ListView.isCurrentItem
                        onClicked: liste.currentIndex = index
                    }
                }
            }
            Kirigami.Separator { Layout.fillHeight: true }
            StackLayout {
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.margins: Kirigami.Units.largeSpacing
                currentIndex: liste.currentIndex

                Sayfa {
                    QQC2.ButtonGroup { id: konum }
                    QQC2.RadioButton {
                        Kirigami.FormData.label: "Yeri:"
                        text: "Ekranın en üstünde, panelin önünde"; QQC2.ButtonGroup.group: konum
                        checked: Ayar.panelUstunde; onToggled: if (checked) kok.yaz("panelUstunde", true)
                    }
                    QQC2.RadioButton {
                        text: "Üstteki panelin altında"; QQC2.ButtonGroup.group: konum
                        checked: !Ayar.panelUstunde; onToggled: if (checked) kok.yaz("panelUstunde", false)
                    }
                    QQC2.CheckBox {
                        id: kendi
                        Kirigami.FormData.label: "Üstten boşluk:"
                        text: "Kendiliğinden"; checked: Ayar.ustPay < 0
                        onToggled: kok.yaz("ustPay", checked ? -1 : 4)
                    }
                    QQC2.SpinBox {
                        visible: !kendi.checked
                        from: 0; to: 300; value: Math.max(0, Ayar.ustPay); textFromValue: v => v + " px"; valueFromText: s => parseInt(s) || 0
                        onValueModified: kok.yaz("ustPay", value)
                    }
                    RowLayout {
                        Kirigami.FormData.label: "Ortadan kayma:"
                        QQC2.SpinBox {
                            from: -3000; to: 3000; stepSize: 10; value: Ayar.yatayKayma; textFromValue: v => v + " px"; valueFromText: s => parseInt(s) || 0
                            onValueModified: kok.yaz("yatayKayma", value)
                        }
                        QQC2.Button { text: "Ortala"; enabled: Ayar.yatayKayma !== 0; onClicked: kok.yaz("yatayKayma", 0) }
                    }
                    Aciklama { text: "Hapı basılı tutup yana sürükleyerek de taşıyabilirsin." }
                    QQC2.ComboBox {
                        Kirigami.FormData.label: "Ekran:"
                        visible: Application.screens.length > 1
                        readonly property var adlar: [""].concat(Array.from(Application.screens).map(e => e.name))
                        model: adlar.map(a => a || "Birincil"); currentIndex: Math.max(0, adlar.indexOf(Ayar.ekran))
                        onActivated: i => kok.yaz("ekran", adlar[i])
                    }
                }
                Sayfa {
                    QQC2.ButtonGroup { id: bilgi }
                    Repeater {
                        model: M.BILGILER
                        QQC2.RadioButton {
                            required property var modelData
                            required property int index
                            Kirigami.FormData.label: index === 0 ? "Boştayken göster:" : ""
                            text: modelData.yazi; QQC2.ButtonGroup.group: bilgi
                            checked: Ayar.bosBilgi === modelData.ad; onToggled: if (checked) kok.yaz("bosBilgi", modelData.ad)
                        }
                    }
                    Aciklama { text: "Hapın üstünde tekerleği çevirerek de değiştirebilirsin." }
                }
                Sayfa {
                    Secenek { Kirigami.FormData.label: "Göster:"; ad: "sarki"; text: "Çalan şarkı" }
                    Secenek { ad: "isler"; text: "Kopyalama, indirme ve arşiv işleri" }
                    Secenek { ad: "bildirimler"; text: "Bildirimler" }
                    Secenek { ad: "gecmis"; text: "Kaçan bildirimlerin listesi"; enabled: Ayar.bildirimler }
                    Secenek { ad: "sesIsik"; text: "Ses ve parlaklık değişince gösterge" }
                    Secenek { ad: "pil"; text: "Pil azalınca ve şarja takılınca uyarı" }
                    Secenek { ad: "kullanim"; text: "Mikrofonu, kamerayı, ekranı kullanan uygulama" }
                    Secenek { ad: "raf"; text: "Dosya rafı" }
                }
                Sayfa {
                    Secenek { Kirigami.FormData.label: "Panelde olsun:"; ad: "merkezDugme"; text: "Wi-Fi, Bluetooth, sessiz, gece ışığı, uçak kipi" }
                    Secenek { ad: "merkezKaydirici"; text: "Ses ve parlaklık" }
                    Secenek { ad: "merkezMedya"; text: "Çalan şarkı" }
                    Secenek { ad: "merkezArac"; text: "Ekran görüntüsü, renk, not, sayaç" }
                    Aciklama { text: "Panel, hapa tıklayınca açılır. Bu bilgisayarda olmayan donanımın düğmesi hiç görünmez." }
                }
                Sayfa {
                    Secenek { Kirigami.FormData.label: "Sayaç:"; ad: "sayacSesi"; text: "Süre dolunca ses çal" }
                    Secenek { Kirigami.FormData.label: "Hareket:"; ad: "azHareket"; text: "Hareketi azalt" }
                    Secenek { Kirigami.FormData.label: "Plasma:"; ad: "plasmaGizle"; text: "Plasma'nın kendi baloncuklarını gizle" }
                    Aciklama { text: "Nudge açıkken Plasma'yı \"Rahatsız etme\"ye alır, ses ve parlaklık göstergesini kapatır; Nudge kapanınca ikisi de eski haline döner. Acil bildirimler Plasma'da da görünmeye devam eder." }
                    RowLayout {
                        Kirigami.FormData.label: "Nudge:"
                        QQC2.Button { text: "Tanıtımı yeniden göster"; onClicked: kok.yaz("tanitildi", false) }
                        QQC2.Button { text: "Nudge'ı kapat"; icon.name: "application-exit"; onClicked: { kok.cagir("Kapat"); kok.close() } }
                    }
                }
            }
        }
    }
}
