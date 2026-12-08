import QtQuick 2.9
import CrowbarCollective 1.0

Item { id: selectInput
    objectName: "ui:option-item"
    readonly property string type: "select"

    property var model

    signal requestSettingsChange(var model, var value)

    anchors.fill: parent

    Binding {
        target: selectInput
        property: "selectedValue"
        value: model.value
        when: model
    }

    onSelectedValueChanged: {
        if (model.options) {
            var found = 0;
            for (var i = 0; i < model.options.count; i++) {
                if (model.value === model.options.get(i).value) {
                    selectedIndex = i;
                    found = 1;
                }
            }
            if ( found === 0 ) {
                console.warn(model.label, ": No select for value: ", model.value);
            }
        }
    }

    property int selectedIndex: 0
    property var selectedValue

    state: "blurred"
    states: [
        State {
            name: "focused"
            when: selectInput.activeFocus
            PropertyChanges { target: selectedValueText; color: Theme.colors.highlight }
        },
        State {
            name: "blurred"
            when: !selectInput.activeFocus
            PropertyChanges { target: selectedValueText; color: Theme.colors.buttonText }
        },
        State {
            name: "disabled"
            PropertyChanges { target: selectedValueText; color: Theme.colors.dimmedText }
        }
    ]

    property int valueTextFontSize: Math.ceil(22 * Theme.heightScale)
    property int triangleButtonWidth: Math.ceil(40 * Theme.widthScale)
    property int tabHeight: Math.ceil(3 * Theme.heightScale)
    property int tabSpacing: Math.ceil(5 * Theme.widthScale)
    property int triangleHeight: Math.ceil(20 * Theme.heightScale)

    TriangleButton { id: leftArrow
        width: triangleButtonWidth
        height: parent.height
        triangleWidth: triangleHeight
        triangleHeight: triangleHeight
        direction: leftArrow.directions.left

        enabled: !model.disabled && selectedIndex !== 0
        opacity: enabled ? 1.0 : 0.25

        anchors.left: parent.left

        onClicked: {
            Sound.playEffect(Theme.sounds.buttonClicked);
            selectInput.requestSettingsChange(model, model.options.get(selectedIndex - 1).value);
        }

        Behavior on opacity {
            NumberAnimation { duration: 350 }
        }
    }

    Row { id: tabsContainer
        visible: model.options.count > 2
        width: parent.width - leftArrow.width * 2
        height: tabHeight

        anchors.left: leftArrow.right
        anchors.top: selectedValueText.bottom
        anchors.topMargin: 2
        anchors.rightMargin: triangleButtonWidth/2
        spacing: tabSpacing

        Repeater { id: tabRepeater
            model: selectInput.model.options
            delegate: Rectangle {
                width: (tabsContainer.width - (tabsContainer.spacing * (tabRepeater.count - 1))) / tabRepeater.count
                height: tabsContainer.height
                opacity: 0.75

                color: {
                    var color = Theme.colors.dimmedText;

                    if (index === selectedIndex) {
                        color = selectInput.state === "focused" ? Theme.colors.highlight : Theme.colors.buttonText;
                    }

                    return color;
                }

                Behavior on color {
                    ColorAnimation { duration: 75 }
                }
            }
        }
    }

    Text { id: selectedValueText
        anchors.centerIn: parent
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        anchors.verticalCenterOffset: model.options.count ? -2 : 0

        // Long values shrink to fit between the arrows.
        width: parent.width - triangleButtonWidth * 2
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: Math.ceil(valueTextFontSize * 0.7)
        elide: Text.ElideRight

        font.family: Theme.fonts.bold
        font.pixelSize: valueTextFontSize
        font.capitalization: Font.AllUppercase
        text: L10n.getString(model.options.get(selectedIndex).label)
    }

    TriangleButton { id: rightArrow
        width: triangleButtonWidth
        height: parent.height
        triangleWidth: triangleHeight
        triangleHeight: triangleHeight
        direction: rightArrow.directions.right

        enabled: !model.disabled && selectedIndex !== model.options.count - 1
        opacity: enabled ? 1.0 : 0.25
        anchors.right: parent.right
        anchors.leftMargin: triangleButtonWidth/2

        onClicked: {
            Sound.playEffect(Theme.sounds.buttonClicked);
            selectInput.requestSettingsChange(model, model.options.get(selectedIndex + 1).value);
        }

        Behavior on opacity {
            NumberAnimation { duration: 350 }
        }
    }

    // The selected option carries a performance warning ( used for Video Options ).
    // The row shows the warning sign next to its label (component-optionslist-row.qml).
    readonly property bool showsWarning: !!(model.options.get(selectedIndex) && model.options.get(selectedIndex).warning)

    function notifyWarningChanged() {
        if ( typeof(updateHeaderWarningVisibility) !== "undefined" ) { // if this option has a 'updateHeaderWarningVisibility' event
            updateHeaderWarningVisibility();
        }
    }

    onShowsWarningChanged: notifyWarningChanged()
    Component.onCompleted: notifyWarningChanged()


    transitions: [
        Transition {
            from: "blurred"
            to: "focused"
            reversible: true

            ColorAnimation { target: selectedValueText; duration: 75 }
        },
        Transition {
            from: "blurred"
            to: "disabled"
            reversible: true

            ColorAnimation { target: selectedValueText; duration: 350 }
        }
    ]
}
