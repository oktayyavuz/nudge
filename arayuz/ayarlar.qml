import QtQml

// Ayarlar penceresinin girişi: `nudge ayarlar` ayrı bir süreçte açar, kapanınca belleği geri gider.
QtObject {
    property var pencere
    Component.onCompleted: {
        Qt.application.name = "Nudge"
        // Pencerenin kimliği io.github.oktayyavuz.nudge.qml olur; görev çubuğu simgeyi oradan bulur
        Qt.application.domain = "nudge.oktayyavuz.github.io"
        const c = Qt.createComponent("AyarPenceresi.qml")
        pencere = c.createObject()
        if (!pencere) { console.warn(c.errorString()); Qt.exit(1) }
    }
}
