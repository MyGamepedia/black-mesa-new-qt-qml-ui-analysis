import QtQuick 2.9
import CrowbarCollective 1.0

// One input hint of the footer bar: button glyph + label, e.g. "(A) SELECT".
// Clickable hints act like buttons for mouse users.
MouseArea { id: hint
    property alias label: labelText.text
    property alias gamepadButton: glyph.gamepadButton
    property alias key: glyph.key
    property alias isControllerUsed: glyph.isControllerUsed
    property bool clickable: true

    // Optional value after the label in regular weight, e.g. "FILTER: NAME".
    property string detail: ""

    // Checked by the navigation code (utils.qml) before triggering the hint.
    readonly property bool disabled: !clickable

    width: row.width
    height: row.height

    enabled: clickable
    hoverEnabled: clickable
    cursorShape: clickable ? Qt.PointingHandCursor : Qt.ArrowCursor

    onEntered: Sound.playEffect(Theme.sounds.buttonFocused)
    onClicked: Sound.playEffect(Theme.sounds.buttonClicked)

    Row { id: row
        spacing: Math.ceil(10 * Theme.heightScale)

        ButtonGlyph { id: glyph
            anchors.verticalCenter: parent.verticalCenter
            size: Math.ceil(34 * Theme.heightScale)
        }

        Text { id: labelText
            anchors.verticalCenter: parent.verticalCenter
            font.family: Theme.fonts.bold
            font.bold: true
            font.pixelSize: Math.ceil(21 * Theme.heightScale)
            font.capitalization: Font.AllUppercase
            color: Theme.colors.buttonText
            opacity: hint.containsMouse ? 0.75 : 1.0
        }

        Text {
            visible: hint.detail !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: hint.detail
            font.family: Theme.fonts.regular
            font.pixelSize: labelText.font.pixelSize
            font.capitalization: Font.AllUppercase
            color: Theme.colors.buttonText
            opacity: labelText.opacity
        }
    }
}
