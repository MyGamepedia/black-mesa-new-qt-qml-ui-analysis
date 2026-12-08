import QtQuick 2.9
import QtGraphicalEffects 1.0
import CrowbarCollective 1.0

// Card of the chapter / save carousels (New Game, Load Game, Save Game).
//
// Unselected: thumbnail with the title below it. Selected: a shorter thumbnail with an
// orange caption holding the title, a subtitle and an optional secondary action.
//
// Navigation (utils.qml) relies on this layout: the item is registered through its
// objectName, and children[2] is the MouseArea whose state is set to
// "focused" / "blurred" to show the selection.
Item { id: carouselItem
    objectName: "ui:carousel-item"

    property bool isLocked: false

    // Set by the carousel, which may shrink its cards to fit more of them.
    property real sizeScale: Theme.heightScale
    property Item carousel: null

    property string chapterName: ""
    property string captionLabel: ""
    property string captionLabelIconSource: ""
    property int captionLabelIconSize: Math.ceil(16 * sizeScale)
    property int captionGlowRadius: Math.ceil(6 * sizeScale)
    property string subtitle: ""
    property string thumbnailUrl: ""
    property bool cacheThumbnail: true
    // Width to decode the thumbnail at, keeping its aspect ratio; 0 keeps its own size.
    // For art of unknown size, such as add-on chapters.
    property int thumbnailSourceWidth: 0

    // Secondary action (e.g. delete a save), shown on the selected card.
    property bool secondaryButtonVisible: false
    property string secondaryIconSource: ""
    property int secondaryIconSize: Math.ceil(30 * sizeScale)
    property color secondaryStripColor: "#1a000000"
    property color secondaryHoverColor: "#40000000"

    // Kept for pages written against the previous card layout; no longer shown.
    property string buttonText: ""
    property string buttonType: "cta"

    readonly property bool isSelected: stateArea.state === "focused"

    property string focusedSoundPath: Theme.sounds.buttonFocused

    signal selected()
    signal selectedWithDoubleClick()
    signal selectedSecondary()

    property int itemWidth: Math.ceil(508 * sizeScale)
    property int itemHeight: Math.ceil(328 * sizeScale)
    property int thumbnailHeight: Math.ceil(280 * sizeScale)
    property int thumbnailHeightSelected: Math.ceil(234 * sizeScale)
    property int captionPadding: Math.ceil(22 * sizeScale)
    property int titleFontSize: Math.ceil(26 * sizeScale)
    property int subtitleFontSize: Math.ceil(18 * sizeScale)
    property bool centerUnselectedTitle: true
    property int unselectedTitleTopMargin: Math.ceil(5 * sizeScale)

    width: itemWidth
    height: itemHeight

    // Both a click and the keyboard/gamepad confirm (utils.qml) come through here.
    onSelected: Sound.playEffect(Theme.sounds.buttonClicked)

    // children[0]: thumbnail
    Item { id: thumbnailFrame
        width: parent.width
        height: carouselItem.isSelected ? thumbnailHeightSelected : thumbnailHeight
        clip: true

        Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }

        Rectangle {
            anchors.fill: parent
            color: Theme.colors.modalBackground
        }

        Image { id: thumbnail
            // Banner-shaped art (e.g. a mod's wide text logo) would lose most of itself
            // to the crop, so it is shown whole instead.
            // The implicit size, not sourceSize: with only a width requested, Qt reports
            // the source height as 0.
            readonly property bool isBanner: implicitHeight > 0 && thumbnailHeight > 0
                && (implicitWidth / implicitHeight) / (parent.width / thumbnailHeight) > 1.5

            anchors.fill: parent
            source: carouselItem.thumbnailUrl
            sourceSize: Qt.size(carouselItem.thumbnailSourceWidth, 0)
            fillMode: isBanner ? Image.PreserveAspectFit : Image.PreserveAspectCrop
            cache: carouselItem.cacheThumbnail
            asynchronous: true
            opacity: status === Image.Ready ? (carouselItem.isLocked ? 0.35 : 1.0) : 0.0

            Behavior on opacity { OpacityAnimator { duration: 250 } }
        }

        // Stand-in for items without artwork, as on the server list (routeview-join.qml).
        // Not while the image is still loading, so a card with artwork never flashes it.
        Image {
            visible: thumbnail.status === Image.Error || thumbnail.status === Image.Null
                || (thumbnail.status === Image.Ready && thumbnail.implicitWidth === 0)
            anchors.centerIn: parent
            width: Math.ceil(64 * sizeScale)
            height: width
            source: "image://game/ui/themes/default/images/no-image.png"
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            opacity: carouselItem.isLocked ? 0.35 : 0.75
        }

        // Save type pill (Load / Save Game only). Built only when there is a label: New
        // Game's chapter cards would otherwise each create a blur they never show.
        Loader {
            active: carouselItem.captionLabel.length > 0
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: Math.ceil(12 * sizeScale)
            anchors.rightMargin: Math.ceil(12 * sizeScale)

            sourceComponent: Component {
                Item {
                    width: captionLabelContent.width + Math.ceil(12 * sizeScale)
                    height: captionLabelContent.height + Math.ceil(4 * sizeScale)

                    // The backing, with scanlines like the HUD's (and the main menu's highlight):
                    // every other screen pixel row at scanlineGap of its strength. Lighter than
                    // the menu's (0.35): the small text sits over the save's screenshot. Only the
                    // backing: the label and icon stay solid.
                    Rectangle {
                        anchors.fill: parent
                        color: "#B3000000"
                        radius: Math.ceil(4 * sizeScale)

                        layer.enabled: true
                        layer.effect: ShaderEffect {
                            property real scanlineGap: 0.5

                            fragmentShader: "
                                varying highp vec2 qt_TexCoord0;
                                uniform sampler2D source;
                                uniform lowp float qt_Opacity;
                                uniform highp float scanlineGap;

                                void main() {
                                    lowp vec4 color = texture2D(source, qt_TexCoord0);

                                    if (mod(floor(gl_FragCoord.y), 2.0) >= 1.0) {
                                        color *= scanlineGap;
                                    }

                                    gl_FragColor = color * qt_Opacity;
                                }"
                        }
                    }

                    // A glow of the label and icon, in their colour, with the backing's scanlines
                    // through it: the HUD's look, solid content over a striped halo. Taken from
                    // a padded snapshot of the row so the blur has room around it.
                    ShaderEffectSource { id: captionGlowSource
                        readonly property int padding: Math.ceil(captionGlowRadius * 1.5)

                        x: captionLabelContent.x - padding
                        y: captionLabelContent.y - padding
                        width: captionLabelContent.width + padding * 2
                        height: captionLabelContent.height + padding * 2
                        sourceItem: captionLabelContent
                        sourceRect: Qt.rect(-padding, -padding, width, height)
                        visible: false
                    }

                    GaussianBlur {
                        anchors.fill: captionGlowSource
                        source: captionGlowSource
                        radius: captionGlowRadius
                        samples: 1 + captionGlowRadius * 2
                        opacity: 0.6

                        layer.enabled: true
                        layer.effect: ShaderEffect {
                            property real scanlineGap: 0.35

                            fragmentShader: "
                                varying highp vec2 qt_TexCoord0;
                                uniform sampler2D source;
                                uniform lowp float qt_Opacity;
                                uniform highp float scanlineGap;

                                void main() {
                                    lowp vec4 color = texture2D(source, qt_TexCoord0);

                                    if (mod(floor(gl_FragCoord.y), 2.0) >= 1.0) {
                                        color *= scanlineGap;
                                    }

                                    gl_FragColor = color * qt_Opacity;
                                }"
                        }
                    }

                    Row { id: captionLabelContent
                        anchors.centerIn: parent
                        spacing: Math.ceil(6 * sizeScale)
                        opacity: 0.9

                        // A Row leaves out children that are not visible, so a card without
                        // an icon gets no gap in front of its label.
                        Image {
                            visible: carouselItem.captionLabelIconSource !== ""
                            anchors.verticalCenter: parent.verticalCenter
                            source: carouselItem.captionLabelIconSource
                            width: carouselItem.captionLabelIconSize
                            height: width
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                        }

                        Text { id: captionLabelText
                            anchors.verticalCenter: parent.verticalCenter
                            text: carouselItem.captionLabel
                            font.family: Theme.fonts.bold
                            font.bold: true
                            font.pixelSize: Math.ceil(14 * sizeScale)
                            font.capitalization: Font.AllUppercase
                            color: Theme.colors.buttonText
                        }
                    }
                }
            }
        }
    }

    // children[1]: title / caption
    Item { id: captionArea
        anchors.top: thumbnailFrame.bottom
        anchors.bottom: parent.bottom
        width: parent.width

        // Unselected: title below the thumbnail.
        Text {
            visible: !carouselItem.isSelected
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: carouselItem.centerUnselectedTitle ? undefined : parent.top
            anchors.topMargin: carouselItem.unselectedTitleTopMargin
            anchors.verticalCenter: carouselItem.centerUnselectedTitle ? parent.verticalCenter : undefined
            text: carouselItem.chapterName
            elide: Text.ElideRight
            font.family: Theme.fonts.bold
            font.bold: true
            font.pixelSize: titleFontSize
            font.capitalization: Font.AllUppercase
            color: carouselItem.isLocked ? Theme.colors.dimmedText : Theme.colors.buttonText
            style: Text.Raised
            styleColor: "#60000000"
        }

        // Selected: orange caption.
        Rectangle {
            visible: carouselItem.isSelected
            anchors.fill: parent
            color: Theme.colors.highlight

            Column {
                anchors.left: parent.left
                anchors.right: secondaryAction.visible ? secondaryAction.left : parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: captionPadding
                anchors.rightMargin: captionPadding
                spacing: Math.ceil(2 * sizeScale)

                Text {
                    width: parent.width
                    text: carouselItem.chapterName
                    elide: Text.ElideRight
                    font.family: Theme.fonts.regular
                    font.pixelSize: titleFontSize
                    font.capitalization: Font.AllUppercase
                    color: Theme.colors.buttonText
                }

                Text {
                    visible: text.length > 0
                    width: parent.width
                    text: carouselItem.subtitle
                    elide: Text.ElideRight
                    font.family: Theme.fonts.regular
                    font.pixelSize: subtitleFontSize
                    font.capitalization: Font.AllUppercase
                    color: Theme.colors.buttonText
                }
            }

            // Secondary action for mouse users; keyboard/gamepad use the footer hint.
            MouseArea { id: secondaryAction
                visible: carouselItem.secondaryButtonVisible
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: carouselItem.secondaryIconSize + captionPadding * 2
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onEntered: Sound.playEffect(Theme.sounds.buttonFocused)
                onClicked: {
                    Sound.playEffect(Theme.sounds.buttonClicked);
                    carouselItem.selectedSecondary();
                }

                // A strip at the end of the caption, faint enough to sit under the
                // text beside it and still say "this is a button", darker under the
                // pointer. The icon alone is too small to carry either job.
                Rectangle {
                    anchors.fill: parent
                    color: secondaryAction.containsMouse
                        ? carouselItem.secondaryHoverColor
                        : carouselItem.secondaryStripColor
                }

                Image {
                    anchors.centerIn: parent
                    width: carouselItem.secondaryIconSize
                    height: width
                    source: carouselItem.secondaryIconSource
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }
            }
        }
    }

    // children[2]: selection state and card clicks. z: -1 keeps it below captionArea so
    // the secondary action there receives its own clicks.
    MouseArea { id: stateArea
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        enabled: !carouselItem.isLocked
        cursorShape: Qt.PointingHandCursor
        state: "blurred"

        states: [
            State { name: "blurred" },
            State {
                name: "focused"
                StateChangeScript {
                    script: Sound.playEffect(carouselItem.focusedSoundPath)
                }
            }
        ]

        // Hover selects only when the mouse moves, not when the card scrolls under it.
        function selectOnHover() {
            var scenePosition = mapToItem(null, mouseX, mouseY);

            // Only note the position while the carousel slides (see isPaging there).
            if (carouselItem.carousel && carouselItem.carousel.isPaging) {
                BlackMesaUtils.noteMousePosition(scenePosition);
            } else {
                BlackMesaUtils.selectElementOnHover(carouselItem, scenePosition);
            }
        }

        onEntered: selectOnHover()
        onPositionChanged: selectOnHover()

        // A single click activates the card (so double clicks must not trigger it again).
        onClicked: carouselItem.selected()
    }
}
