import QtQuick

// Süre doldu ya da döngüde sıra değişti: hap renklenir, zil birkaç kez sallanır, sonra sakince bekler.
Item {
    id: kok
    required property var kaynak
    property bool evre: false            // döngünün ara duyurusu
    signal kapat()
    readonly property var dongu: kaynak.dongu
    readonly property bool mola: evre && kaynak.molada
    readonly property color dugme: Qt.darker(Tema.vurgu, 1.16)
    implicitWidth: 372; implicitHeight: 64
    Simge {
        id: zil
        x: 20; anchors.verticalCenter: parent.verticalCenter
        ad: "zil"; boy: 28; renk: Tema.murekkep
        transformOrigin: Item.Top
        SequentialAnimation on rotation {
            running: !Tema.duragan; loops: kok.evre ? 2 : 5
            NumberAnimation { to: 16; duration: 110; easing.type: Easing.OutSine }
            NumberAnimation { to: -14; duration: 200; easing.type: Easing.InOutSine }
            NumberAnimation { to: 9; duration: 180; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0; duration: 160; easing.type: Easing.InOutSine }
            PauseAnimation { duration: 650 }
        }
    }
    Column {
        x: 60; anchors.verticalCenter: parent.verticalCenter; spacing: 1
        Yazi {
            text: kok.evre ? (kok.mola ? "Mola zamanı" : "Çalışma zamanı") : kok.kaynak.donguBitti ? "Döngü tamam" : "Süre doldu"
            font.pixelSize: 16; font.weight: Font.Bold; color: Tema.murekkep
        }
        Yazi {
            color: Tema.murekkep
            text: kok.evre ? (kok.mola ? kok.dongu.mola + " dakika dinlen" : "Tur " + (kok.dongu?.tur ?? 1) + ", " + (kok.dongu?.odak ?? 0) + " dakika")
                : kok.kaynak.donguBitti ? kok.dongu.turlar + " turu bitirdin"
                : Math.round(kok.kaynak.toplam / 60) + " dakika bitti"
        }
    }
    Row {
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 8
        YaziDugme {
            height: 36; width: 74; visible: !kok.kaynak.donguBitti; halkaRengi: Tema.murekkep; halkaPay: 3
            yazi: kok.evre ? "Atla" : "+2 dk"; zemin: kok.dugme; zeminUst: Qt.darker(kok.dugme, 1.12); renk: Tema.murekkep
            onTiklandi: if (kok.evre) kok.kaynak.atla(); else kok.kaynak.baslat(2)
        }
        YaziDugme {
            height: 36; width: 84; yazi: "Tamam"; zemin: Tema.murekkep; zeminUst: Tema.yuzeyUst; renk: Tema.yazi; halkaRengi: Tema.murekkep; halkaPay: 3
            onTiklandi: if (kok.evre) kok.kapat(); else kok.kaynak.iptal()
        }
    }
}
