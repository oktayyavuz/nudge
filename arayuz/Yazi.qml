import QtQuick

Text {
    property bool sayi: false            // değişen rakamlar: hepsi aynı genişlikte olsun
    font.family: Tema.aile
    font.pixelSize: 14
    font.weight: Font.Medium
    font.features: sayi ? ({ "tnum": 1 }) : ({})
    color: Tema.yazi
    elide: Text.ElideRight
    textFormat: Text.PlainText
    renderType: Text.QtRendering
}
