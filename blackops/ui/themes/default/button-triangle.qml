import QtQuick 2.9
import CrowbarCollective 1.0

MouseArea { id: container
    readonly property QtObject directions: QtObject {
        readonly property int left: -45
        readonly property int right: 135
    }

    property color focusedColor: Theme.colors.highlight
    property color blurredColor: Theme.colors.buttonText
    property int triangleHeight: 20
    property int triangleWidth: 20

    property int direction: directions.left

    hoverEnabled: true
    height: parent.height
    width: 30

    onEnabledChanged: {
        if (!enabled) {
            state = "blurred"
        }
    }

    onEntered: {
        Sound.playEffect(Theme.sounds.buttonFocused);
        state = "focused"
    }

    onExited: {
        state = "blurred"
    }

    state: "blurred"
    states: [
        State {
            name: "blurred"
            PropertyChanges { target: triangle; color: blurredColor }
        },
        State {
            name: "focused"
            PropertyChanges { target: triangle; color: focusedColor }
        }
    ]

    // Chevron, matching the arrows of the redesigned pages.
    Image { id: triangle
        property color color: blurredColor

        anchors.centerIn: parent
        width: Math.ceil(triangleWidth * 0.8)
        height: Math.ceil(triangleHeight * 1.5)
        source: "image://game/ui/themes/default/images/chevron-" + (direction === directions.left ? "left" : "right") + ".png"
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        opacity: container.state === "focused" ? 1.0 : 0.75
    }

    transitions: [
        Transition {
            from: "blurred"
            to: "focused"

            ColorAnimation { target: triangle; duration: 75 }
        },
        Transition {
            from: "focused"
            to: "blurred"

            ColorAnimation { target: triangle; duration: 75 }
        }
    ]
}
