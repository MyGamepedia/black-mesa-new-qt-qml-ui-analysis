import QtQuick 2.9
import CrowbarCollective 1.0

// Column heading of a list that sorts by its column when clicked. An arrow beside
// the heading of the column the list is sorted by shows which way.
MouseArea { id: heading
    property alias text: label.text

    // The column this heading sorts by, and the one the list is sorted by now.
    property string field
    property string sortField
    property bool sortDescending: false

    readonly property bool isSorted: field === sortField

    signal sortRequested()

    width: row.width
    height: row.height
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    onEntered: Sound.playEffect(Theme.sounds.buttonFocused)
    onClicked: {
        Sound.playEffect(Theme.sounds.buttonClicked);
        heading.sortRequested();
    }

    Row { id: row
        spacing: Math.ceil(8 * Theme.heightScale)

        // The column the list is sorted (and searched) by is bold.
        Text { id: label
            font.family: heading.isSorted ? Theme.fonts.bold : Theme.fonts.regular
            font.bold: heading.isSorted
            font.pixelSize: Math.ceil(24 * Theme.heightScale)
            font.capitalization: Font.AllUppercase
            color: heading.isSorted ? Theme.colors.highlight : Theme.colors.buttonText
            opacity: heading.containsMouse ? 0.75 : 1.0
        }

        Image {
            visible: heading.isSorted
            anchors.verticalCenter: label.verticalCenter
            width: Math.ceil(14 * Theme.heightScale)
            height: width
            source: "image://game/ui/themes/default/images/chevron-right.png"
            fillMode: Image.PreserveAspectFit
            rotation: heading.sortDescending ? 90 : -90
        }
    }
}
