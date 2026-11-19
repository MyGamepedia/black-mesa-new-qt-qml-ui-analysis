import QtQuick 2.9
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.2
import CrowbarCollective 1.0

RouteView {
    readonly property string policyFile: "ui/themes/default/policy.json"

    // One entry per block from policy.json: heading ("h"), paragraph ("p") or bullet
    // ("li"). Separate blocks rather than one rich-text string, so the gaps between
    // them can be set in pixels (styled text only knows whole blank lines).
    property var policy: []

    Component.onCompleted: {
        try {
            policy = JSON.parse(BlackMesaEngine.readAllText(policyFile, "GAME") || "{}").blocks || [];
        } catch (error) {
            console.warn("Policy: can't read " + policyFile + ": " + error);
        }
    }

    property int fontSize: Math.ceil(19 * Theme.heightScale)
    property int headingFontSize: Math.ceil(25 * Theme.heightScale)

    // Gaps between blocks, and the extra space above a heading.
    property int blockSpacing: Math.ceil(10 * Theme.heightScale)
    property int headingSpacing: Math.ceil(14 * Theme.heightScale)
    property int bulletIndent: Math.ceil(26 * Theme.heightScale)

    property int textWidth: Math.ceil(956 * Theme.heightScale)
    property int scrollBarWidth: Math.ceil(8 * Theme.heightScale)
    property int scrollBarGap: Math.ceil(40 * Theme.heightScale)
    property int keyScrollStep: Math.ceil(66 * Theme.heightScale)

    // Clear of the page title and the tab row: the text with the scrollbar beside it.
    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.ceil(158 * Theme.heightScale)
        width: textWidth + scrollBarGap + scrollBarWidth
        height: Math.ceil(620 * Theme.heightScale)

        ListView { id: grid
            clip: true
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: textWidth

            interactive: true
            boundsBehavior: Flickable.StopAtBounds
            spacing: blockSpacing
            topMargin: Math.ceil(16 * Theme.heightScale)
            bottomMargin: Math.ceil(16 * Theme.heightScale)

            Component.onCompleted: {
                grid.forceActiveFocus();
            }

            // Up / Down (keyboard, d-pad) scroll the text.
            Keys.onUpPressed: scroller.scrollBy(-keyScrollStep)
            Keys.onDownPressed: scroller.scrollBy(keyScrollStep)

            model: policy

            delegate: Item {
                readonly property string kind: modelData[0]
                readonly property bool isHeading: kind === "h"
                readonly property bool isBullet: kind === "li"

                width: ListView.view.width
                height: blockText.height + (isHeading && index > 0 ? headingSpacing : 0)

                Text {
                    visible: isBullet
                    x: Math.ceil(16 * Theme.widthScale)
                    y: blockText.y
                    text: "•"
                    font: blockText.font
                    color: blockText.color
                }

                Text { id: blockText
                    anchors.bottom: parent.bottom
                    x: Math.ceil(16 * Theme.widthScale) + (isBullet ? bulletIndent : 0)
                    width: parent.width - x

                    font.family: isHeading ? Theme.fonts.bold : Theme.fonts.regular
                    font.bold: isHeading
                    font.pixelSize: isHeading ? headingFontSize : fontSize

                    color: "#EEEEEE"

                    text: modelData[1]
                    textFormat: Text.StyledText
                    wrapMode: Text.WordWrap
                    lineHeight: 1.1
                }
            }
        }

        ListScroller { id: scroller; flickable: grid }

        // Scrollbar beside the text: track with an orange handle, like the other pages.
        VerticalScrollBar {
            flickable: grid
            anchors.right: parent.right
            barWidth: scrollBarWidth
        }
    }
}
