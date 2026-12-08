import QtQuick 2.9
import CrowbarCollective 1.0

// Tab of the section tab row (component-header.qml): plain label with an orange
// underline on the current page.
MouseArea { id: tab
    property alias text: label.text
    property bool selected: false
    property bool disabled: false

    property int fontSize: Math.ceil(24 * Theme.heightScale)
    property int underlineHeight: Math.ceil(4 * Theme.heightScale)
    property int labelPadding: Math.ceil(6 * Theme.heightScale)

    width: label.implicitWidth + labelPadding * 2
    height: Math.ceil(44 * Theme.heightScale)

    hoverEnabled: !disabled
    cursorShape: disabled ? Qt.ArrowCursor : Qt.PointingHandCursor

    onEntered: Sound.playEffect(Theme.sounds.buttonFocused)

    // Mouse clicks and LB / RB (utils.qml clicks the tab). The current tab stays
    // silent: navigation clicks it again at times, and it doesn't change the page.
    onClicked: {
        if (!selected && !disabled) {
            Sound.playEffect(Theme.sounds.buttonClicked);
        }
    }

    Text { id: label
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top

        font.family: Theme.fonts.bold
        font.bold: true
        font.pixelSize: fontSize
        font.capitalization: Font.AllUppercase

        color: {
            if (tab.disabled) {
                return Theme.colors.dimmedText;
            }

            if (tab.selected || tab.containsMouse) {
                return Theme.colors.highlight;
            }

            return Theme.colors.buttonText;
        }
    }

    Rectangle {
        anchors.top: label.bottom
        anchors.topMargin: Math.ceil(8 * Theme.heightScale)
        anchors.horizontalCenter: parent.horizontalCenter
        width: tab.selected ? label.implicitWidth : 0
        height: underlineHeight
        color: Theme.colors.highlight

        Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
    }
}
