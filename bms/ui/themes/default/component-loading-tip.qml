import QtQuick 2.9
import CrowbarCollective 1.0

// A game tip, centred at the top of the loading screen while a multiplayer map
// loads (main.qml picks it; the tips are BlackMesaUtils.loadingTips()): one line of
// plain text, wrapping only when it is long. Static, as the engine is too busy
// loading for animations to run smoothly.
Text { id: loadingTip
    // { title, text }, or null for none. Only the text is shown.
    property var tip: null

    property int maxTextWidth: Math.ceil(1400 * Theme.heightScale)

    visible: !!tip
    width: Math.min(implicitWidth, maxTextWidth)
    text: tip ? tip.text : ""
    wrapMode: Text.WordWrap
    horizontalAlignment: Text.AlignHCenter

    font.family: Theme.fonts.regular
    font.pixelSize: Math.ceil(22 * Theme.heightScale)
    color: Theme.colors.buttonText

    // Readable over light parts of the background image.
    style: Text.Raised
    styleColor: "#99000000"
}
