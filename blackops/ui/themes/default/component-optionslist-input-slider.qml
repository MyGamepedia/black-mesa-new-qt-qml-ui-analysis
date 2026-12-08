import QtQuick 2.9
import CrowbarCollective 1.0

Item { id: sliderInput
    objectName: "ui:option-item"
    readonly property string type: "slider"

    property var model
    property real selectedValue
    property real sliderValue

    signal requestSettingsChange(var model, var value)

    anchors.fill: parent

    Binding {
        target: sliderInput
        property: "selectedValue"
        value: model.value
        when: model
    }

    onSelectedValueChanged: {
        setSliderValue(model.value);
    }

    readonly property QtObject formatters: QtObject {

        function percent(value) {
            return Number(value * 100).toFixed(0);
        }


        function decimal(value) {

            // the mode "replaceMinByOff" means we replace the value=min by OFF.  ( used in autoaim slider )
            if ( model.replaceMinByOff === "1" && Number(value) === Number(model.minValue) ) {
                return L10n.strings.options.values.off;
            }

            return Number(value).toFixed(model.precision);
        }


        function whole(value) {
            return Number(value).toFixed(0);
        }
    }

    function setSliderCoords(coords) {
        sliderValue = coordsToValue(coords);
        sliderHighlight.width = coords;
        sliderHandle.x = coords;
    }

    function setSliderValue(value) {
        var clampedValue = Math.min(Math.max(value, model.minValue), model.maxValue),
            coords = valueToCoords(clampedValue);

        sliderValue = clampedValue;
        sliderHighlight.width = coords;
        sliderHandle.x = coords;
    }

    function valueToCoords(value) {
        return (value - model.minValue) / (model.maxValue - model.minValue) * (sliderContainer.width - sliderHandle.width);
    }

    function coordsToValue(x) {
        var outval = model.minValue + (x / (sliderContainer.width - sliderHandle.width) * (model.maxValue - model.minValue));
        return Math.floor(outval/model.stepValue)*model.stepValue;
    }

    state: "blurred"
    states: [
        State {
            name: "focused"
            when: sliderInput.activeFocus
            PropertyChanges { target: sliderHighlight; color: Theme.colors.highlight }
            PropertyChanges { target: sliderHandle; color: Theme.colors.highlight; opacity: 1 }
            PropertyChanges { target: valueText; color: Theme.colors.highlight }
        },
        State {
            name: "blurred"
            when: !sliderInput.activeFocus
            PropertyChanges { target: sliderHighlight; color: Theme.colors.buttonText }
            PropertyChanges { target: sliderHandle; color: Theme.colors.buttonText; opacity: 1 }
            PropertyChanges { target: valueText; color: Theme.colors.buttonText }
        },
        State {
            name: "disabled"
            PropertyChanges { target: sliderHighlight; color: Theme.colors.dimmedSlider }
            PropertyChanges { target: sliderHandle; color: Theme.colors.dimmedText; opacity: 0 }
            PropertyChanges { target: valueText; color: Theme.colors.dimmedText }
        }
    ]

    property int sliderWidthPadding: Math.ceil(60 * Theme.widthScale)
    property int sliderMargin: Math.ceil(40 * Theme.widthScale)
    property int sliderHeight: Math.ceil(10 * Theme.heightScale)
    property int handleHeight: Math.ceil(30 * Theme.heightScale)
    property int handleWidth: Math.ceil(15 * Theme.heightScale)
    property int valueTextFontSize: Math.ceil(22 * Theme.heightScale)
    property int valueTextWidth: Math.ceil(50 * Theme.widthScale)

    // Value, then the bar between two chevrons (as on the other redesigned pages).
    Text { id: leadingValueText
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Math.ceil(70 * Theme.heightScale)
        horizontalAlignment: Text.AlignRight

        text: valueText.text
        font.family: Theme.fonts.bold
        font.bold: true
        font.pixelSize: valueTextFontSize
        color: sliderInput.state === "focused" ? Theme.colors.highlight : Theme.colors.buttonText
    }

    TriangleButton { id: decreaseArrow
        width: Math.ceil(40 * Theme.heightScale)
        height: parent.height
        triangleWidth: Math.ceil(20 * Theme.heightScale)
        triangleHeight: Math.ceil(20 * Theme.heightScale)
        direction: decreaseArrow.directions.left

        anchors.left: leadingValueText.right
        anchors.leftMargin: Math.ceil(8 * Theme.heightScale)
        enabled: !model.disabled && sliderValue > model.minValue
        opacity: enabled ? 1.0 : 0.25

        onClicked: {
            Sound.playEffect(Theme.sounds.buttonClicked);
            sliderInput.requestSettingsChange(model, Math.max(model.minValue, sliderValue - model.stepValue));
        }
    }

    TriangleButton { id: increaseArrow
        width: Math.ceil(40 * Theme.heightScale)
        height: parent.height
        triangleWidth: Math.ceil(20 * Theme.heightScale)
        triangleHeight: Math.ceil(20 * Theme.heightScale)
        direction: increaseArrow.directions.right

        anchors.right: parent.right
        enabled: !model.disabled && sliderValue < model.maxValue
        opacity: enabled ? 1.0 : 0.25

        onClicked: {
            Sound.playEffect(Theme.sounds.buttonClicked);
            sliderInput.requestSettingsChange(model, Math.min(model.maxValue, sliderValue + model.stepValue));
        }
    }

    Item { id: sliderContainer
        property bool didDrag: false

        anchors.left: decreaseArrow.right
        anchors.right: increaseArrow.left
        anchors.leftMargin: Math.ceil(10 * Theme.heightScale)
        anchors.rightMargin: Math.ceil(10 * Theme.heightScale)
        height: parent.height
        anchors.verticalCenter: parent.verticalCenter

        Rectangle { id: sliderBackground
            color: "#33ffffff"
            opacity: 1.0
            height: sliderHeight
            width: parent.width
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter

            Rectangle { id: sliderHighlight
                height: parent.height
                anchors.left: parent.left

                Behavior on color {
                    ColorAnimation { duration: 75 }
                }

                Behavior on width {
                    enabled: !mouseArea.drag.active
                    NumberAnimation { duration: 350; easing.type: Easing.OutQuint }
                }
            }
        }

        Rectangle { id: sliderHandle
            width: handleWidth
            height: handleHeight
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 0
            // A faint dark edge, just enough to set it off the bar.
            border.color: "#4d000000"
            border.width: Math.max(1, Math.floor(Theme.heightScale))

            Behavior on color {
                ColorAnimation { duration: 75 }
            }

            Behavior on x {
                enabled: !mouseArea.drag.active
                NumberAnimation { duration: 350; easing.type: Easing.OutQuint }
            }

            Behavior on opacity {
                NumberAnimation { duration: 350; easing.type: Easing.OutQuint }
            }
        }

        MouseArea { id: mouseArea
            anchors.fill: parent
            enabled: !model.disabled

            drag.threshold: 0
            drag.target: sliderHandle
            drag.axis: Drag.XAxis
            drag.minimumX: 0
            drag.maximumX: parent.width - handleWidth

            onPositionChanged: {
                !sliderContainer.didDrag && Sound.playEffect(Theme.sounds.buttonClicked);
                sliderContainer.didDrag = true;
                setSliderCoords(sliderHandle.x);
            }

            onClicked: {
                sliderInput.forceActiveFocus();
                sliderInput.state = "focused";
            }

            onReleased: {
                var didDrag = sliderContainer.didDrag,
                    coords = didDrag ? sliderHandle.x : mouseX,
                    value = coordsToValue(coords).toFixed(model.precision);

                !didDrag && Sound.playEffect(Theme.sounds.buttonClicked);
                sliderInput.requestSettingsChange(model, value.toString());
                sliderContainer.didDrag = false;
            }
        }
    }

    // The value is shown by leadingValueText, left of the bar; this one only
    // formats it (kept so the states below still have a target).
    Text { id: valueText
        visible: false
        width: valueTextWidth
        anchors.left: sliderContainer.right
        anchors.leftMargin: 8
        height: parent.height
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignLeft
        font.family: Theme.fonts.bold
        font.pixelSize: valueTextFontSize
        text: formatters[model.formatter](sliderValue)

        Behavior on color {
            ColorAnimation { duration: 75 }
        }
    }
}
