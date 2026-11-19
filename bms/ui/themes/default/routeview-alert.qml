import QtQuick 2.9
import CrowbarCollective 1.0

// A route that is just a dialog (quit, save before quit, leave game). Being a route
// rather than an Alert inside the page, the page underneath animates out and back
// in like any other route change.
//
// The dialog opens with the page and always ends with a Cancel action that goes
// back; pages only list their own actions.
RouteView { id: alertRouteView
    property alias titleText: alert.titleText
    property alias messageText: alert.messageText
    property list<AlertAction> actions

    // Fade out while the previous page comes back, rather than vanishing when this
    // page is removed.
    function close() {
        alert.hide();
        alertRouteView.routeRequest(Routes.back.name);
    }

    AlertAction { id: cancelAction
        role: "cancel"
        text: L10n.strings.buttons.cancel
        onTriggered: alertRouteView.close()
    }

    Alert { id: alert
        actions: {
            var result = [];

            for (var i = 0; i < alertRouteView.actions.length; ++i) {
                result.push(alertRouteView.actions[i]);
            }

            result.push(cancelAction);
            return result;
        }

        Component.onCompleted: alert.show()
    }
}
