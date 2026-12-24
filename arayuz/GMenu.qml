import QtQuick
import "mantik.js" as M

// Sayaç, kronometre ve çalışma döngüsü.
Item {
    id: kok
    signal baslat(int dakika)
    signal dongu(int odak, int mola)
    signal krono()
    signal geri()
    property int dakika: Ayar.sonSure
    function degis(n) { dakika = M.sinirla(dakika + n, 1, 180) }
    implicitWidth: 372; implicitHeight: 226

    Baslik {
        x: 16; y: 12; width: parent.implicitWidth - 32; yazi: "Sayaç"; onGeri: kok.geri()
        YaziDugme { height: 32; yazi: "Kronometre"; onTiklandi: kok.krono() }
    }
    // Süreyi seç: hazır süreler ya da -/+
    Row {
        x: 16; y: 56; spacing: 8
        Repeater {
            model: [5, 10, 15, 25, 45]
            YaziDugme {
                required property int modelData
                width: (kok.implicitWidth - 32 - 32) / 5; height: 34; yazi: modelData + " dk"; ilkSecim: modelData === 5
                onTiklandi: kok.baslat(modelData)
            }
        }
    }
    Item {
        x: 16; y: 104; width: parent.implicitWidth - 32; height: 40
        Yuvarlak { id: az; width: 36; height: 36; anchors.verticalCenter: parent.verticalCenter; simge: "eksi"; simgeBoy: 16; enabled: kok.dakika > 1; onTiklandi: kok.degis(-1); onCevrildi: a => kok.degis(a) }
        Dugme {
            id: orta
            anchors { left: az.right; verticalCenter: parent.verticalCenter }
            width: 92; height: 40; kose: Tema.kose; halkaPay: 0
            onCevrildi: a => kok.degis(a)
            Yazi { anchors.centerIn: parent; text: kok.dakika + " dk"; sayi: true; font.pixelSize: 20; font.weight: Font.Bold }
        }
        Yuvarlak { width: 36; height: 36; anchors { left: orta.right; verticalCenter: parent.verticalCenter } simge: "arti"; simgeBoy: 16; enabled: kok.dakika < 180; onTiklandi: kok.degis(kok.dakika >= 30 ? 5 : 1); onCevrildi: a => kok.degis(a) }
        YaziDugme {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 112; height: 36
            yazi: "Başlat"; zemin: Tema.vurgu; zeminUst: Tema.vurguUst; renk: Tema.murekkep
            onTiklandi: { Ayar.sonSure = kok.dakika; kok.baslat(kok.dakika) }
        }
    }
    Cizgi { x: 16; y: 158; width: parent.implicitWidth - 32 }
    // Çalışma döngüsü: 4 tur çalışma, aralarda mola
    Item {
        x: 16; y: 170; width: parent.implicitWidth - 32; height: 40
        Yazi { anchors.verticalCenter: parent.verticalCenter; text: "Çalışma ve mola, 4 tur"; color: Tema.soluk }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8
            YaziDugme { yazi: "25 / 5"; onTiklandi: kok.dongu(25, 5) }
            YaziDugme { yazi: "50 / 10"; onTiklandi: kok.dongu(50, 10) }
        }
    }
}
