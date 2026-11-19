import QtQuick 2.9
import "../default"

// The default theme with the classic main menu (routeview-index.qml here) on a still
// background. Its overrides (menu page, background, gold accent, sounds) are in
// ../classic.json, which ../default/main.qml loads as it starts; every other page is the
// default theme's.
Item { id: classicRoot
    Loader { id: app
        anchors.fill: parent
        focus: true
    }

    Component.onCompleted: {
        // Starts loading the DIN fonts now, so the menu has them when it first shows.
        ClassicTheme.fonts.ready;

        app.source = Qt.resolvedUrl("../default/main.qml");
    }
}
