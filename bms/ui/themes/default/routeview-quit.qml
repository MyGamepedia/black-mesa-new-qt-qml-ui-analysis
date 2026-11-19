import QtQuick 2.9
import CrowbarCollective 1.0

AlertRouteView { id: quitView
    property var quotes: (function () {
        return Object.keys(L10n.strings.quit).map(function (key) {
            return L10n.strings.quit[key];
        });
    }())

    titleText: L10n.strings.headers.quit
    messageText: quotes[Math.floor(Math.random() * quotes.length)]
    actions: [
        AlertAction {
            role: "accept"
            text: L10n.strings.buttons.quit
            onTriggered: BlackMesaEngine.executeClientCommandUnrestricted("quit")
        }
    ]
}
