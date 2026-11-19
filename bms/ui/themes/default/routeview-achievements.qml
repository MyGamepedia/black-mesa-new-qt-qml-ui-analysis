import QtQuick 2.9
import QtQuick.Controls 2.2
import CrowbarCollective 1.0

// Achievement list: overall progress above a two column grid of cards. Cards are built
// by a Repeater (not a view that recycles them) so every card stays known to the
// keyboard/gamepad navigation in utils.qml.
RouteView { id: achievementsPage
    property int total
    property int completed

    // Not named contentWidth: that clashes with Flickable.contentWidth inside the list.
    property int listWidth: Math.ceil(1244 * Theme.heightScale)
    property int columnSpacing: Math.ceil(24 * Theme.heightScale)
    property int cardWidth: Math.ceil((listWidth - columnSpacing) / 2)
    property int cardHeight: Math.ceil(124 * Theme.heightScale)
    property int cardSpacing: Math.ceil(18 * Theme.heightScale)
    property int cardPadding: Math.ceil(12 * Theme.heightScale)
    property int iconSize: Math.ceil(96 * Theme.heightScale)
    property int progressWidth: Math.ceil(116 * Theme.heightScale)

    property int headerY: Math.ceil(134 * Theme.heightScale)
    property int listTop: Math.ceil(192 * Theme.heightScale)
    property int listBottom: Math.ceil(756 * Theme.heightScale)

    // Whole rows only, so the list never ends on a half card.
    readonly property int rowPitch: cardHeight + cardSpacing
    readonly property int visibleRows: Math.max(1, Math.floor((listBottom - listTop + cardSpacing) / rowPitch))
    readonly property int listHeight: visibleRows * rowPitch - cardSpacing
    property int barHeight: Math.ceil(10 * Theme.heightScale)

    property int nameFontSize: Math.ceil(22 * Theme.heightScale)
    property int nameGlowRadius: Math.ceil(8 * Theme.heightScale)
    property int descriptionFontSize: Math.ceil(18 * Theme.heightScale)
    property int headerFontSize: Math.ceil(24 * Theme.heightScale)
    property int countFontSize: Math.ceil(24 * Theme.heightScale)

    // Keeps the mouse position current between the cards (utils.qml, selectElementOnHover).
    MouseArea {
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        acceptedButtons: Qt.NoButton

        onPositionChanged: BlackMesaUtils.noteMousePosition(mapToItem(null, mouse.x, mouse.y))
    }

    // Overall progress
    Item { id: overallProgress
        anchors.horizontalCenter: parent.horizontalCenter
        y: headerY
        width: listWidth
        height: headerFontSize

        Text { id: progressLabel
            anchors.verticalCenter: parent.verticalCenter
            text: BlackMesaEngine.getLocalizedString("#BlackMesaUI_Achievements_OverallProgress")
            font.family: Theme.fonts.bold
            font.bold: true
            font.pixelSize: headerFontSize
            font.capitalization: Font.AllUppercase
            color: Theme.colors.buttonText
        }

        Rectangle {
            anchors.left: progressLabel.right
            anchors.right: progressFraction.left
            anchors.leftMargin: Math.ceil(24 * Theme.heightScale)
            anchors.rightMargin: Math.ceil(24 * Theme.heightScale)
            anchors.verticalCenter: parent.verticalCenter
            height: barHeight
            color: "#33ffffff"

            Rectangle {
                anchors.left: parent.left
                width: total > 0 ? parent.width * (completed / total) : 0
                height: parent.height
                color: Theme.colors.highlight
            }
        }

        Row { id: progressFraction
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.ceil(6 * Theme.heightScale)

            Text {
                text: completed
                font.family: Theme.fonts.bold
                font.bold: true
                font.pixelSize: headerFontSize
                color: Theme.colors.highlight
            }

            Text {
                text: "/ " + total
                font.family: Theme.fonts.bold
                font.bold: true
                font.pixelSize: headerFontSize
                color: Theme.colors.buttonText
            }
        }
    }

    ListModel { id: achievementsModel
        Component.onCompleted: {
            var achievements = BlackMesaEngine.listAchievementEntries().map(function (entry) {
                return {
                    thumbnailPath: !entry.isAchieved ? entry.imageSourceLocked : entry.imageSourceUnlocked,
                    name: BlackMesaEngine.getLocalizedString(entry.name),
                    description: BlackMesaEngine.getLocalizedString(entry.description),
                    hidden: !entry.isAchieved && entry.shouldHideUntilAchieved,
                    count: entry.count,
                    total: entry.goal
                };
            });

            completed = 0;
            var hiddenCount = 0;
            total = achievements.length;

            achievements.forEach(function (a) {
                if (a.hidden && a.count !== a.total) {
                    hiddenCount++;
                }

                if (a.count === a.total) {
                    completed++;
                }

                if (!a.hidden || (a.hidden && a.count === a.total)) {
                    append(a);
                }
            });

            if (hiddenCount > 0) {
                append({
                    thumbnailPath: "",
                    name: BlackMesaEngine.getLocalizedString("#BlackMesaUI_Achievements_Hidden").arg(hiddenCount),
                    description: BlackMesaEngine.getLocalizedString("#BlackMesaUI_Achievements_HiddenDescription").arg(hiddenCount),
                    hidden: false,
                    count: 0,
                    total: 1
                });
            }
        }
    }

    Item { id: listArea
        anchors.horizontalCenter: parent.horizontalCenter
        y: listTop
        width: listWidth + Math.ceil(34 * Theme.heightScale)
        height: listHeight

        Flickable { id: listFlickable
            width: listWidth
            height: parent.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: cards.height

            Grid { id: cards
                columns: 2
                columnSpacing: achievementsPage.columnSpacing
                rowSpacing: cardSpacing

                Repeater {
                    model: achievementsModel

                    delegate: NavItem { id: card
                        type: "card"

                        readonly property bool isAchieved: count === total
                        readonly property int navigationStep: cards.columns // up / down moves a row

                        width: cardWidth
                        height: cardHeight

                        onSelectedChanged: {
                            if (selected) {
                                scroller.ensureVisible(card);
                            }
                        }

                        // The backing, with scanlines like the HUD's (and the main menu's
                        // highlight): every other screen pixel row at scanlineGap of its
                        // strength. The outline is drawn apart so the lines don't cut it.
                        // Drawn by the shader itself, so no offscreen layer per card.
                        ShaderEffect { id: background
                            anchors.fill: parent

                            property color color: card.isAchieved ? "#59000000" : "#40000000"
                            property real scanlineGap: 0.35

                            fragmentShader: "
                                uniform lowp vec4 color;
                                uniform lowp float qt_Opacity;
                                uniform highp float scanlineGap;

                                void main() {
                                    lowp vec4 result = color;

                                    if (mod(floor(gl_FragCoord.y), 2.0) >= 1.0) {
                                        result *= scanlineGap;
                                    }

                                    gl_FragColor = result * qt_Opacity;
                                }"
                        }

                        Rectangle {
                            visible: card.selected
                            anchors.fill: parent
                            color: "transparent"
                            border.width: Math.max(1, Math.ceil(2 * Theme.heightScale))
                            border.color: Theme.colors.highlight
                        }

                        // Rounded corners: an Image cannot clip itself, so a shader draws
                        // its texture with the corners cut. Cards without one (the hidden
                        // achievements summary) collapse it so the text moves left.
                        Item { id: icon
                            readonly property bool hasImage: thumbnailPath !== ""

                            anchors.left: parent.left
                            anchors.leftMargin: cardPadding
                            anchors.verticalCenter: parent.verticalCenter
                            width: hasImage ? iconSize : 0
                            height: iconSize
                            visible: hasImage

                            Image { id: iconImage
                                anchors.fill: parent
                                source: thumbnailPath
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                visible: false
                            }

                            // Samples the (square) icon's texture directly and fades the
                            // corners over one pixel, antialiased like a Rectangle's radius.
                            ShaderEffect {
                                anchors.fill: parent
                                visible: iconImage.status === Image.Ready

                                property variant source: iconImage
                                property real radius: Math.ceil(13 * Theme.heightScale)
                                property size pixelSize: Qt.size(width, height)

                                fragmentShader: "
                                    varying highp vec2 qt_TexCoord0;
                                    uniform sampler2D source;
                                    uniform lowp float qt_Opacity;
                                    uniform highp float radius;
                                    uniform highp vec2 pixelSize;

                                    void main() {
                                        highp vec2 halfSize = pixelSize * 0.5;
                                        highp vec2 corner = abs(qt_TexCoord0 * pixelSize - halfSize) - (halfSize - vec2(radius));
                                        highp float edgeDistance = length(max(corner, 0.0)) - radius;
                                        lowp float coverage = clamp(0.5 - edgeDistance, 0.0, 1.0);

                                        gl_FragColor = texture2D(source, qt_TexCoord0) * (coverage * qt_Opacity);
                                    }"
                            }
                        }

                        Item {
                            anchors.left: icon.right
                            anchors.leftMargin: icon.hasImage ? cardPadding : 0
                            anchors.right: progressColumn.left
                            anchors.rightMargin: cardPadding
                            anchors.verticalCenter: parent.verticalCenter
                            height: achievementName.height + achievementDescription.height + Math.ceil(8 * Theme.heightScale)

                            // A glow of the name in its colour, with the backing's scanlines
                            // through it: the HUD's look, solid text over a striped halo.
                            // Taken from a padded snapshot of the name so the blur has room.
                            ShaderEffectSource { id: nameGlowSource
                                readonly property int glowPadding: Math.ceil(nameGlowRadius * 1.5)

                                x: achievementName.x - glowPadding
                                y: achievementName.y - glowPadding
                                width: achievementName.width + glowPadding * 2
                                height: achievementName.height + glowPadding * 2
                                sourceItem: achievementName
                                sourceRect: Qt.rect(-glowPadding, -glowPadding, width, height)
                                visible: false
                            }

                            // Blur and scanlines in one pass, so each card needs only the one
                            // snapshot.
                            ShaderEffect {
                                anchors.fill: nameGlowSource
                                opacity: 0.6

                                property variant source: nameGlowSource
                                property real radius: nameGlowRadius
                                property size texelSize: Qt.size(1 / Math.max(1, width), 1 / Math.max(1, height))
                                property real scanlineGap: 0.35

                                fragmentShader: "
                                    varying highp vec2 qt_TexCoord0;
                                    uniform sampler2D source;
                                    uniform lowp float qt_Opacity;
                                    uniform highp float radius;
                                    uniform highp vec2 texelSize;
                                    uniform highp float scanlineGap;

                                    void main() {
                                        mediump vec4 color = texture2D(source, qt_TexCoord0) * 0.103;

                                        // 8 taps every 45 degrees
                                        highp vec2 inner = vec2(radius * 0.31, 0.0);
                                        const highp mat2 innerStep = mat2(0.7071, 0.7071, -0.7071, 0.7071);

                                        for (int i = 0; i < 8; ++i) {
                                            color += texture2D(source, qt_TexCoord0 + inner * texelSize) * 0.078;
                                            inner = innerStep * inner;
                                        }

                                        // 12 taps every 30 degrees, offset from the inner ring
                                        highp vec2 outer = radius * 0.69 * vec2(0.9659, 0.2588);
                                        const highp mat2 outerStep = mat2(0.8660, 0.5, -0.5, 0.8660);

                                        for (int i = 0; i < 12; ++i) {
                                            color += texture2D(source, qt_TexCoord0 + outer * texelSize) * 0.0229;
                                            outer = outerStep * outer;
                                        }

                                        if (mod(floor(gl_FragCoord.y), 2.0) >= 1.0) {
                                            color *= scanlineGap;
                                        }

                                        gl_FragColor = color * qt_Opacity;
                                    }"
                            }

                            Text { id: achievementName
                                width: parent.width
                                text: name
                                elide: Text.ElideRight
                                font.family: Theme.fonts.bold
                                font.bold: true
                                font.pixelSize: nameFontSize
                                font.capitalization: Font.AllUppercase
                                color: card.isAchieved ? Theme.colors.highlight : Theme.colors.buttonText
                            }

                            Text { id: achievementDescription
                                anchors.top: achievementName.bottom
                                anchors.topMargin: Math.ceil(8 * Theme.heightScale)
                                width: parent.width
                                text: description
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                font.family: Theme.fonts.regular
                                font.pixelSize: descriptionFontSize
                                color: card.isAchieved ? Theme.colors.buttonText : Theme.colors.dimmedText
                            }
                        }

                        // Progress of achievements that are counted, e.g. "4 / 10"
                        Column { id: progressColumn
                            visible: total > 1
                            anchors.right: parent.right
                            anchors.rightMargin: cardPadding
                            anchors.verticalCenter: parent.verticalCenter
                            width: total > 1 ? progressWidth : 0
                            spacing: Math.ceil(10 * Theme.heightScale)

                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: Math.ceil(6 * Theme.heightScale)

                                Text {
                                    text: count
                                    font.family: Theme.fonts.bold
                                    font.bold: true
                                    font.pixelSize: countFontSize
                                    color: card.isAchieved ? Theme.colors.highlight : Theme.colors.buttonText
                                }

                                Text {
                                    text: "/ " + total
                                    font.family: Theme.fonts.bold
                                    font.bold: true
                                    font.pixelSize: countFontSize
                                    color: card.isAchieved ? Theme.colors.highlight : Theme.colors.dimmedText
                                }
                            }

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width - cardPadding * 2
                                height: Math.ceil(6 * Theme.heightScale)
                                color: "#33ffffff"

                                Rectangle {
                                    anchors.left: parent.left
                                    width: total > 0 ? parent.width * (count / total) : 0
                                    height: parent.height
                                    color: Theme.colors.highlight
                                }
                            }
                        }
                    }
                }
            }
        }

        // Scrollbar beside the cards: track with an orange handle.
        ListScroller { id: scroller; flickable: listFlickable }

        VerticalScrollBar {
            flickable: listFlickable
            anchors.right: parent.right
            visible: listFlickable.contentHeight > listFlickable.height
        }
    }
}
