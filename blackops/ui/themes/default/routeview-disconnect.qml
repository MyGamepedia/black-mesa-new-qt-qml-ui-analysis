import QtQuick 2.9
import CrowbarCollective 1.0

// Confirms leaving the current game (single player) or server (multiplayer) for the
// main menu.
AlertRouteView { id: disconnectView
    // Fixed when the dialog opens, so its text doesn't change while it fades out.
    property bool isMultiplayer: false

    Component.onCompleted: isMultiplayer = appRoot.isInMultiplayerMode

    titleText: L10n.strings.headers.returnToMainMenu
    messageText: isMultiplayer
        ? L10n.strings.modalMessages.disconnectFromServer
        : L10n.strings.modalMessages.returnToMainMenu
    actions: [
        AlertAction {
            role: "accept"
            text: L10n.leaveGameLabel(disconnectView.isMultiplayer)
            destructive: true
            onTriggered: {
                disconnectView.close();
                BlackMesaUtils.returnToMainMenu();

                // The engine reports the disconnect later (onDisconnectedFromServer);
                // switch the menu to its main entries right away instead of showing
                // the pause menu.
                appRoot.isInMultiplayerMode = false;
                appRoot.isInGame = false;
            }
        }
    ]
}
