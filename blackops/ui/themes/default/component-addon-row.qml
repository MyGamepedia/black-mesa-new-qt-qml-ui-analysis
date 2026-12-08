import QtQuick 2.9
import QtGraphicalEffects 1.0
import CrowbarCollective 1.0

// A row of the Add-ons section's lists (Campaigns, Subscribed, Themes, DLC): artwork beside a
// panel with a title and a subtitle. The selected row's panel turns orange and its art
// zooms in a little; mouse hover selects, so it follows the mouse too. Lists of smaller
// rows set the sizes below.
//
//     AddonRow { id: addonRow
//         title: ...; subtitle: ...; imageSource: ...
//         onActivated: ...   // click, Enter, gamepad A
//         onSelectedChanged: if (selected) addonList.ensureVisible(addonRow)
//     }
NavItem { id: row
    property string title: ""
    property string subtitle: ""
    // The subtitle's colour while not selected (selected rows have white text).
    property color subtitleColor: Theme.colors.highlight
    property string imageSource: ""
    // A white icon after the title, e.g. the enabled mark on the theme in use.
    property string titleIconSource: ""

    property int thumbnailWidth: Math.ceil(343 * Theme.heightScale)
    property int textPadding: Math.ceil(38 * Theme.heightScale)
    property int titleFontSize: Math.ceil(26 * Theme.heightScale)
    property int subtitleFontSize: Math.ceil(21 * Theme.heightScale)

    signal activated()

    type: "addon-row"
    width: parent ? parent.width : 0
    height: Math.ceil(178 * Theme.heightScale)

    function activate() {
        Sound.playEffect(Theme.sounds.buttonClicked);
        activated();
    }

    // Artwork, cropped to the row; banner-shaped art is shown whole.
    Item { id: thumbnailFrame
        width: thumbnailWidth
        height: parent.height
        clip: true

        Rectangle {
            anchors.fill: parent
            color: Theme.colors.modalBackground
        }

        Image { id: thumbnail
            // The implicit size, not sourceSize: with only a width requested, Qt reports
            // the source height as 0.
            readonly property bool isBanner: implicitHeight > 0
                && (implicitWidth / implicitHeight) / (parent.width / parent.height) > 1.5

            anchors.fill: parent
            source: row.imageSource
            // Decoded at the width shown (zoomed when selected), keeping the aspect ratio:
            // full-size Workshop art (up to 1920x1080) stalled the page's first frame.
            sourceSize: Qt.size(Math.ceil(thumbnailWidth * 1.06), 0)
            fillMode: isBanner ? Image.PreserveAspectFit : Image.PreserveAspectCrop
            cache: true
            asynchronous: true
            opacity: status === Image.Ready ? 1.0 : 0.0
            scale: row.selected ? 1.06 : 1.0
            smooth: true

            Behavior on opacity { OpacityAnimator { duration: 250 } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }
        }

        Image {
            visible: thumbnail.status === Image.Error || thumbnail.status === Image.Null
                || (thumbnail.status === Image.Ready && thumbnail.implicitWidth === 0)
            anchors.centerIn: parent
            width: Math.ceil(64 * Theme.heightScale)
            height: width
            source: "image://game/ui/themes/default/images/no-image.png"
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            opacity: 0.75
        }
    }

    Rectangle {
        anchors.left: thumbnailFrame.right
        anchors.right: parent.right
        height: parent.height
        color: row.selected ? Theme.colors.highlight : Theme.colors.subNavBackground
        opacity: row.selected ? 1.0 : 0.3

        Behavior on color { ColorAnimation { duration: 150 } }
    }

    Column {
        anchors.left: thumbnailFrame.right
        anchors.right: parent.right
        anchors.leftMargin: textPadding
        anchors.rightMargin: textPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.ceil(2 * Theme.heightScale)

        Row { id: titleRow
            width: parent.width
            spacing: Math.ceil(12 * Theme.heightScale)

            // Measured apart from titleText: its own implicitWidth changes when an elided
            // title is laid out at a new width, a binding loop.
            TextMetrics { id: titleMetrics
                font: titleText.font
                text: row.title.toUpperCase()
            }

            Text { id: titleText
                // Leaves room for the icon when the title is elided.
                width: titleIcon.visible
                    ? Math.min(Math.ceil(titleMetrics.advanceWidth), parent.width - titleIcon.width - parent.spacing)
                    : parent.width
                text: row.title
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: Theme.fonts.bold
                font.bold: true
                font.pixelSize: titleFontSize
                font.capitalization: Font.AllUppercase
                color: Theme.colors.buttonText
            }

            // As tall as the title's capitals (about 0.72 of the font size) and sitting on its
            // baseline, so it lines up with the letters rather than the line box.
            Item { id: titleIcon
                visible: row.titleIconSource.length > 0
                y: Math.round(titleText.y + titleText.baselineOffset - height)
                height: Math.round(titleFontSize * 0.72)
                width: Math.round(height * 99 / 56)

                Image { id: titleIconImage
                    anchors.fill: parent
                    source: row.titleIconSource
                    // Scaled down smoothly at load: the GPU's linear filter makes a
                    // 99x56 image drawn at ~30x17 jagged.
                    sourceSize: Qt.size(titleIcon.width, titleIcon.height)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    visible: false
                }

                // The accent colour, or white on the selected row's accent fill.
                ColorOverlay {
                    anchors.fill: titleIconImage
                    source: titleIconImage
                    color: row.selected ? Theme.colors.buttonText : Theme.colors.highlight
                }
            }
        }

        Text {
            visible: text.length > 0
            width: parent.width
            text: row.subtitle
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.family: Theme.fonts.bold
            font.bold: true
            font.pixelSize: subtitleFontSize
            font.capitalization: Font.AllUppercase
            color: row.selected ? Theme.colors.buttonText : row.subtitleColor
        }
    }
}
