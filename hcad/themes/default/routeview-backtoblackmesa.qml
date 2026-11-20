import QtQuick 2.9
import CrowbarCollective 1.0

RouteView { id: blackMesaView
    Alert { id: alert
        skrim: false
        wrapMessage: true
        titleText: L10n.strings.headers.backToBlackMesa
        messageText: L10n.strings.modalMessages.backToBlackMesa
        buttons: VisualItemModel { id: buttons
            CTAButton {
                objectName: "ui:btn:action[apply]"
                text: BlackMesaEngine.getLocalizedString("#BlackMesaUI_GenericMenu_Yes")
                onClicked: {
                    BlackMesaUtils.returnToBlackMesa();
                }
            }

            DefaultButton {
                objectName: "ui:btn:action[cancel]"
                text: L10n.strings.buttons.cancel
                onClicked: {
                    blackMesaView.routeRequest(Routes.back.name);
                }
            }
        }

        Component.onCompleted: {
            alert.show();
        }
    }
}
