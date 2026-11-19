import QtQuick 2.9
import QtGraphicalEffects 1.0
import CrowbarCollective 1.0

// Entry of the main menu's vertical list (routeview-index.qml).
// Highlighted by mouse hover or by keyboard/gamepad navigation (utils.qml
// registers every visible "ui:menu-item" and drives `highlighted`).
MouseArea { id: button
    objectName: "ui:menu-item"

    property alias text: label.text
    property bool disabled: false
    property bool highlighted: false

    property string focusedSoundPath: Theme.sounds.buttonFocused
    property string clickedSoundPath: Theme.sounds.buttonClicked

    property int fontSize: Math.ceil(30 * Theme.heightScale)
    property int barWidth: Math.ceil(9 * Theme.heightScale)
    property int barHeight: Math.ceil(55 * Theme.heightScale)
    property int textIndent: Math.ceil(12 * Theme.heightScale)
    property int textIndentHighlighted: Math.ceil(35 * Theme.heightScale)
    property int backdropFade: Math.ceil(60 * Theme.heightScale)   // past the text
    property int glowRadius: Math.ceil(10 * Theme.heightScale)

    height: Math.ceil(57 * Theme.heightScale)
    width: textIndentHighlighted + label.implicitWidth + barWidth

    hoverEnabled: true
    cursorShape: disabled ? Qt.ArrowCursor : Qt.PointingHandCursor

    onEntered: {
        if (!disabled) {
            BlackMesaUtils.selectElement(button);
        }
    }

    onHighlightedChanged: {
        if (highlighted) {
            Sound.playEffect(focusedSoundPath);
        }
    }

    // Swallow clicks on disabled entries; enabled clicks reach the user's onClicked.
    onPressed: mouse.accepted = !disabled
    onClicked: Sound.playEffect(clickedSoundPath)

    // Highlighted, a dark band from the bar to just past the text, fading out to the right
    // (55%, 35% at 0.6 of the way, then clear), with scanlines like the HUD's: every other
    // screen pixel row (the HUD's dev/hud_scanline texture is 1 px on, 1 px off at any
    // resolution) is lighter, at scanlineGap of the band's strength.
    ShaderEffect { id: backdrop
        x: bar.x + bar.width
        anchors.verticalCenter: parent.verticalCenter
        width: textIndentHighlighted + label.implicitWidth + backdropFade - x
        height: barHeight
        opacity: bar.opacity
        visible: opacity > 0

        property real scanlineGap: 0.35

        // Rows counted on the screen (gl_FragCoord), so they stay one pixel each wherever
        // the item sits, half pixels and sliding included.
        fragmentShader: "
            varying highp vec2 qt_TexCoord0;
            uniform lowp float qt_Opacity;
            uniform highp float scanlineGap;

            void main() {
                highp float x = qt_TexCoord0.x;
                highp float strength = x < 0.6
                    ? mix(0.55, 0.35, x / 0.6)
                    : mix(0.35, 0.0, (x - 0.6) / 0.4);

                if (mod(floor(gl_FragCoord.y), 2.0) >= 1.0) {
                    strength *= scanlineGap;
                }

                gl_FragColor = vec4(0.0, 0.0, 0.0, strength) * qt_Opacity;
            }"
    }

    Rectangle { id: bar
        x: Math.ceil(3 * Theme.heightScale)
        anchors.verticalCenter: parent.verticalCenter
        width: barWidth
        height: barHeight
        color: Theme.colors.highlight
        opacity: button.highlighted && !button.disabled ? 1 : 0

        Behavior on opacity { NumberAnimation { duration: 120 } }
    }

    // Centres the capitals (all the labels are upper case) on the bar, not the text's
    // box: the box has room for descenders, so centred, the capitals sit low.
    FontMetrics { id: labelMetrics
        font: label.font
    }

    // Highlighted, an orange glow behind the label with the band's scanlines through it,
    // as the HUD does it: the text stays solid, the lines show in the halo. The glow's
    // copy of the label is padded so the blur has room inside its own box.
    Text { id: glowSource
        x: label.x - glowPadding
        y: label.y - glowPadding
        padding: glowPadding
        visible: false

        readonly property int glowPadding: Math.ceil(glowRadius * 1.5)

        text: label.text
        font: label.font
        color: Theme.colors.highlight
    }

    GaussianBlur { id: glow
        anchors.fill: glowSource
        source: glowSource
        radius: glowRadius
        samples: 1 + glowRadius * 2
        opacity: bar.opacity * 0.7
        visible: opacity > 0

        // Every other screen pixel row dimmed, in step with the band's rows.
        layer.enabled: visible
        layer.effect: ShaderEffect {
            property real scanlineGap: backdrop.scanlineGap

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

    Text { id: label
        x: button.highlighted && !button.disabled ? textIndentHighlighted : textIndent
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: Math.round(height / 2 - (labelMetrics.ascent + labelMetrics.tightBoundingRect("H").y / 2))

        font.family: Theme.fonts.bold
        font.bold: true
        font.pixelSize: fontSize
        font.capitalization: Font.AllUppercase
        color: {
            if (button.disabled) {
                return Theme.colors.dimmedText;
            }

            return button.highlighted ? Theme.colors.highlight : Theme.colors.buttonText;
        }

        style: Text.Raised
        styleColor: "#60000000"

        Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
    }
}
