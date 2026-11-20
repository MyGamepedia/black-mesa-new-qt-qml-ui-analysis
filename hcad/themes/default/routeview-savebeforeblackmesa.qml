import QtQuick 2.9
import CrowbarCollective 1.0

RouteView { id: saveBeforeBlackMesaView

    Alert { id: alert
        skrim: false
        wrapMessage: true
        titleText: L10n.strings.headers.saveBeforeBlackMesa
        messageText: L10n.strings.modalMessages.saveBeforeBlackMesa
        buttons: VisualItemModel { id: buttons

            CTAButton {
                objectName: "ui:btn:action[cancel]"
                text: L10n.strings.buttons.cancel
                onClicked: {
                    saveBeforeBlackMesaView.routeRequest(Routes.back.name);
                }
            }

            CTAButton {
                objectName: "ui:btn:action[discard]"
                text: L10n.strings.buttons.dontSave
                onClicked: {
                    BlackMesaUtils.returnToBlackMesa();
                }
            }

            DefaultButton  {
                objectName: "ui:btn:action[apply]"
                text: L10n.strings.buttons.save
                onClicked: {
                    appRoot.saveBeforeExit("changegame bms");
                }
            }

        }

        Component.onCompleted: {
            alert.show();
        }
    }
}
