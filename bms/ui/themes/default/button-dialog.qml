import QtQuick 2.9
import CrowbarCollective 1.0

// A button of a dialog (component-alert.qml): a glyph and a label in a box. The role
// picks the glyph and, unless primary says otherwise, whether the box is filled:
// accept = A / Enter, cancel = B / Backspace, alt = X / Delete, extra = Y.
//
//     DialogButton {
//         text: L10n.strings.buttons.quit
//         role: "accept"
//         onClicked: ...
//     }
//
MouseArea { id: button
    property string text: ""
    property string role: "accept"

    // Red instead of orange, for actions that lose something (delete, discard...).
    property bool destructive: false

    // The one filled button of the row; the others are translucent strips.
    property bool primary: role === "accept"

    property int buttonHeight: Math.ceil(52 * Theme.heightScale)
    property int buttonPadding: Math.ceil(18 * Theme.heightScale)
    property int fontSize: Math.ceil(19 * Theme.heightScale)
    property int glyphSize: Math.ceil(30 * Theme.heightScale)
    property int contentSpacing: Math.ceil(10 * Theme.heightScale)

    readonly property color accent: destructive ? Theme.colors.warning : Theme.colors.highlight

    width: content.width + buttonPadding * 2
    height: buttonHeight

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    onEntered: Sound.playEffect(Theme.sounds.buttonFocused)

    Rectangle {
        anchors.fill: parent
        color: button.primary
            ? button.accent
            : (button.containsMouse ? "#40ffffff" : "#1affffff")
        border.width: button.primary ? 0 : Math.max(1, Math.ceil(2 * Theme.heightScale))
        border.color: button.destructive ? Theme.colors.warning : "#40ffffff"
        opacity: button.primary && button.containsMouse ? 0.85 : 1.0
    }

    Row { id: content
        anchors.centerIn: parent
        spacing: button.contentSpacing

        ButtonGlyph {
            anchors.verticalCenter: parent.verticalCenter
            size: button.glyphSize
            isControllerUsed: BlackMesaUtils.isControllerUsed
            gamepadButton: ({ accept: "A_BUTTON", cancel: "B_BUTTON", alt: "X_BUTTON", extra: "Y_BUTTON" })[button.role] || "A_BUTTON"
            key: ({ accept: "ENTER", cancel: "BACKSPACE", alt: "DEL", extra: "Y" })[button.role] || ""
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            font.family: Theme.fonts.bold
            font.bold: true
            font.pixelSize: button.fontSize
            font.capitalization: Font.AllUppercase
            color: Theme.colors.buttonText
        }
    }
}
