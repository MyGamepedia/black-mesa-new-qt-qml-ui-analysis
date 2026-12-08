import QtQuick 2.9
import CrowbarCollective 1.0

AlertRouteView { id: saveBeforeQuitView
    titleText: L10n.strings.headers.saveBeforeQuit
    messageText: L10n.strings.modalMessages.saveBeforeQuit
    actions: [
        AlertAction {
            role: "accept"
            text: L10n.strings.buttons.save
            onTriggered: {
                saveBeforeQuitView.saveGameRequest(null);
                // The save thumbnail is captured while rendering the frame after the
                // save (see CViewRender::Render), so let a few frames draw before quitting.
                BlackMesaEngine.executeClientCommandUnrestricted("wait;wait;wait;wait;quit");
            }
        },
        AlertAction {
            role: "alt"
            text: L10n.strings.buttons.dontSave
            destructive: true
            onTriggered: BlackMesaEngine.executeClientCommandUnrestricted("quit")
        }
    ]
}
