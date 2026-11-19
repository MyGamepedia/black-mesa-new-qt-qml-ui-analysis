import QtQuick 2.9
import CrowbarCollective 1.0

// Promotional card shown in the top-right corner of the main menu.
// Clicking it (or pressing Y) opens the store page in the Steam overlay.
MouseArea { id: card
    objectName: "ui:btn:action[promo]"

    // ------------------------------------------------------------------
    // PLACEHOLDER CONTENT - replace with the final artwork, text and URL.
    // TODO: move the texts into the localization files once they are final.
    property string artworkSource: ""
    property string subtitle: ""
    property string tagline: ""
    property string purchaseLabel: ""
    property string storeUrl: ""
    // ------------------------------------------------------------------

    property int cardHeight: Math.ceil(147 * Theme.heightScale)
    property int artworkWidth: Math.ceil(225 * Theme.heightScale)
    property int infoWidth: Math.ceil(323 * Theme.heightScale)
    property int glyphSize: Math.ceil(30 * Theme.heightScale)

    width: artworkWidth + infoWidth
    height: cardHeight

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    onEntered: Sound.playEffect(Theme.sounds.buttonFocused)

    onClicked: {
        Sound.playEffect(Theme.sounds.buttonClicked);
        BlackMesaEngine.activateSteamOverlayToWebPage(storeUrl);
    }

    // Artwork with the "purchase" call to action.
    Item { id: artwork
        width: artworkWidth
        height: parent.height
        clip: true

        Image {
            anchors.fill: parent
            source: card.artworkSource
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            scale: card.containsMouse ? 1.06 : 1.0

            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.45; color: "transparent" }
                GradientStop { position: 1.0; color: "#c0000000" }
            }
        }

        Row {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: Math.ceil(10 * Theme.heightScale)
            spacing: Math.ceil(10 * Theme.heightScale)

            ButtonGlyph {
                anchors.verticalCenter: parent.verticalCenter
                size: glyphSize
                gamepadButton: "Y_BUTTON"
                key: "Y"
                isControllerUsed: BlackMesaUtils.isControllerUsed
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: card.purchaseLabel
                font.family: Theme.fonts.bold
                font.bold: true
                font.pixelSize: Math.ceil(19 * Theme.heightScale)
                font.capitalization: Font.AllUppercase
                color: Theme.colors.buttonText
            }
        }
    }

    // Title, subtitle and tagline.
    Rectangle { id: info
        anchors.left: artwork.right
        width: infoWidth
        height: parent.height
        color: card.containsMouse ? "#16304a" : "#0e2338"
        opacity: 0.94

        Behavior on color { ColorAnimation { duration: 150 } }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: padding
            anchors.rightMargin: padding
            spacing: Math.ceil(8 * Theme.heightScale)

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: ""
                width: parent.width
                height: Math.ceil(20 * Theme.heightScale)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }

            // "— SUBTITLE —"
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Math.ceil(8 * Theme.heightScale)

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.ceil(26 * Theme.heightScale)
                    height: Math.max(1, Math.ceil(2 * Theme.heightScale))
                    color: Theme.colors.buttonText
                }

                Text {
                    text: card.subtitle
                    font.family: Theme.fonts.light
                    font.pixelSize: Math.ceil(21 * Theme.heightScale)
                    font.capitalization: Font.AllUppercase
                    font.letterSpacing: Math.ceil(5 * Theme.heightScale)
                    color: Theme.colors.buttonText
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.ceil(26 * Theme.heightScale)
                    height: Math.max(1, Math.ceil(2 * Theme.heightScale))
                    color: Theme.colors.buttonText
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: card.tagline
                font.family: Theme.fonts.bold
                font.bold: true
                font.pixelSize: Math.ceil(17 * Theme.heightScale)
                font.capitalization: Font.AllUppercase
                color: Theme.colors.buttonText
            }
        }
    }
}
