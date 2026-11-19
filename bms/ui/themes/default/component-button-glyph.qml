import QtQuick 2.9
import CrowbarCollective 1.0

// Input hint glyph from PromptFont (prompts.qml): the controller button while a
// controller is in use, otherwise the keyboard key. Both are Source engine button
// names ("A_BUTTON", "L_SHOULDER", "ENTER", "DEL", "Y"...). A key PromptFont has no
// glyph for is drawn as a key cap with its name.
Item { id: glyph
    property bool isControllerUsed: false
    property int size: Math.ceil(34 * Theme.heightScale)

    property string gamepadButton: "A_BUTTON"
    property string key: ""

    // Colour of glyphs without their own (everything but the face buttons).
    property color color: Theme.colors.buttonText

    readonly property string button: isControllerUsed ? gamepadButton : key
    readonly property string character: Prompts.glyph(button)

    width: character !== "" ? promptText.implicitWidth : keyCap.width
    height: size

    // Face buttons: PromptFont cuts the letter out of the disc, so fill it in white
    // (the disc spans 0.12 - 0.88 em across and 0.67 em above to 0.09 em below the baseline).
    Rectangle {
        visible: promptText.visible && Prompts.hasFill(glyph.button)
        width: Math.ceil(promptText.font.pixelSize * 0.64)
        height: width
        radius: width / 2
        x: promptText.x + promptText.font.pixelSize * 0.5 - width / 2
        y: promptText.y + promptText.baselineOffset - promptText.font.pixelSize * 0.29 - height / 2
        color: "white"
    }

    Text { id: promptText
        visible: glyph.character !== ""
        anchors.centerIn: parent
        text: glyph.character
        font.family: Prompts.family
        // PromptFont's glyphs are a bit smaller than the em square.
        font.pixelSize: Math.ceil(glyph.size * 1.15)
        color: Prompts.color(glyph.button, glyph.color)
    }

    Rectangle { id: keyCap
        visible: glyph.character === ""
        width: Math.max(glyph.size, keyCapLabel.implicitWidth + Math.ceil(glyph.size * 0.4))
        height: glyph.size
        radius: Math.ceil(glyph.size * 0.15)
        color: "#dfe3e6"
        border.color: "#9aa3a8"
        border.width: Math.max(1, Math.ceil(glyph.size / 16))

        Text { id: keyCapLabel
            anchors.centerIn: parent
            text: glyph.button
            font.family: Theme.fonts.bold
            font.bold: true
            font.pixelSize: Math.ceil(glyph.size * 0.5)
            color: "#4a5358"
        }
    }
}
