import QtQuick 2.9
import QtGraphicalEffects 1.0
import CrowbarCollective 1.0

// Circular progress indicator, e.g. while the server browser is searching.
// Drawn in the accent colour (Theme.colors.highlight), or in color when set (e.g. white
// over an accent fill). The tint is done inside: a RotationAnimator didn't turn an item with layer.enabled, so a
// layer.effect set on the spinner itself left it standing still.
Item { id: spinner
    property int size: Math.ceil(48 * Theme.heightScale)
    property color color: "transparent"

    readonly property color _tint: color.a > 0 ? color : Theme.colors.highlight

    width: size
    height: size

    Image { id: image
        anchors.fill: parent
        visible: false
        source: "image://game/ui/themes/default/images/rolling-1s-200px.png"
        sourceSize: Qt.size(spinner.size, spinner.size)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
    }

    ColorOverlay {
        anchors.fill: parent
        source: image
        color: spinner._tint
    }

    RotationAnimator {
        target: spinner
        running: spinner.visible
        from: 0
        to: 360
        duration: 1000
        loops: Animation.Infinite
    }
}
