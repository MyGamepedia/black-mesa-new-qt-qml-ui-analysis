import QtQuick 2.9
import QtGraphicalEffects 1.0
import CrowbarCollective 1.0


FocusScope { id: optionRow
    property var model

    property int labelFontSize: Math.ceil(24 * Theme.heightScale)
    property int labelPaddingRight: Math.ceil(48 * Theme.widthScale)

    readonly property QtObject inputComponents: QtObject {
        readonly property string select: "component-optionslist-input-select.qml"
        readonly property string slider: "component-optionslist-input-slider.qml"
        readonly property string separator: "component-optionslist-input-separator.qml"
        readonly property string binding: "component-optionslist-input-binding.qml"
        readonly property string text: "component-optionslist-input-text.qml"
        readonly property string checkbox: "component-optionslist-input-checkbox.qml"
        readonly property string map: "component-optionslist-input-map.qml"
    }

    signal requestSettingsChange(var model, var value)

    // Tells the list which option the mouse or the navigation is on.
    signal rowFocused(var model)

    readonly property bool isSeparator: model && model.type === "separator"

    onStateChanged: {
        if (state === "focused") {
            // Selected by the mouse or by keyboard / gamepad navigation.
            Sound.playEffect(Theme.sounds.buttonFocused);
            rowFocused(model);
        }
    }

    Binding {
        target: loader.item
        property: "state"
        value: state
        when: loader.item
    }


    anchors.fill: parent
    state: activeFocus ? "focused" : "blurred"

    Rectangle {
        anchors.fill: parent
        visible: !optionRow.isSeparator
        color: "#10000000"
        border.width: optionRow.state === "focused" ? Math.max(1, Math.ceil(2 * Theme.heightScale)) : Math.max(1, Math.floor(Theme.heightScale))
        border.color: optionRow.state === "focused" ? Theme.colors.highlight : "#10ffffff"
    }

    MouseArea { id: optionRowArea
        enabled: optionRow.model && !optionRow.model.disabled
        hoverEnabled: true
        anchors.fill: parent

        // Hover moves the one shared selection (utils.qml), so the mouse and the
        // keyboard / gamepad never highlight two rows at once. Only when the mouse
        // itself moved: rows scrolling under a resting cursor must not take the
        // selection back from the controller.
        function hoverSelect(mouse) {
            if (optionRow.model.type === "separator" || !loader.item) { // a separator is not affected by mouse event
                return;
            }

            var previous = BlackMesaUtils.currentElement;
            BlackMesaUtils.selectElementOnHover(loader.item, mapToItem(null, mouse.x, mouse.y));

            if (BlackMesaUtils.currentElement === loader.item && previous !== loader.item) {
                if ( typeof(onSelectionChanged) !== "undefined" ) { // if the entry has a 'onSelectionChanged' event
                    onSelectionChanged(optionRow.model);
                }
            }
        }

        onEntered: hoverSelect(Qt.point(mouseX, mouseY))
        onPositionChanged: hoverSelect(mouse)

        // The row stays highlighted after the mouse leaves: it is still the selection.
        onEnabledChanged: {
            if (!enabled) {
                optionRow.state = "disabled";
            } else {
                optionRow.state = BlackMesaUtils.currentElement === loader.item ? "focused" : "blurred";
            }
        }
    }

    Text { id: labelText
        width: parent.width * 0.45
        height: parent.height

        anchors.left: parent.left
        anchors.leftMargin: Math.ceil(22 * Theme.heightScale)
        // Leaves room for the warning sign so a long label elides before it.
        rightPadding: Math.ceil(16 * Theme.heightScale) + (optionRow.showsWarning ? warningSign.width + warningSign.gap : 0)

        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignLeft
        elide: Text.ElideRight

        // A long label wraps to a second line, then shrinks until it fits the row.
        // No maximumLineCount: with it Qt 5.9 elides instead of shrinking. The minimum
        // size is what keeps a third line from fitting in the row's height.
        wrapMode: Text.WordWrap
        fontSizeMode: Text.Fit
        minimumPixelSize: Math.ceil(15 * Theme.heightScale)
        // Keeps two lines clear of the row's border. The fit ignores lineHeight, so the
        // tighter leading of a wrapped label adds to that room instead of growing the font.
        topPadding: Math.ceil(8 * Theme.heightScale)
        bottomPadding: topPadding
        lineHeight: lineCount > 1 ? 0.85 : 1.0

        font.capitalization: Font.AllUppercase
        font.family: Theme.fonts.bold
        font.bold: true
        font.pixelSize: labelFontSize

        text: model && L10n.getString(model.label)

        Component.onCompleted: {
            // separator is a special Text having a different formatting.
            if ( model.type === "separator" ) {
                labelText.font.family = Theme.fonts.bold;
                labelText.color = Theme.colors.highlight;
                labelText.anchors.verticalCenter = parent.verticalCenter;
                labelText.font.pixelSize = headerFontSize;
                labelText.font.capitalization = Font.AllUppercase;
                horizontalAlignment = Text.AlignLeft;
            }
        }


    }

    // The selected value carries a performance warning (select inputs, Video Options).
    readonly property bool showsWarning: !!(loader.item && loader.item.showsWarning)

    Image { id: warningSign
        readonly property int gap: Math.ceil(10 * Theme.heightScale)

        visible: optionRow.showsWarning
        source: "image://game/ui/themes/default/images/warning.png"
        width: Math.ceil(26 * Theme.heightScale)
        height: width
        fillMode: Image.Stretch
        // Right after the label's text, which may be elided.
        x: labelText.x + labelText.leftPadding
           + Math.min(labelText.contentWidth, labelText.width - labelText.leftPadding - labelText.rightPadding)
           + gap
        anchors.verticalCenter: labelText.verticalCenter

        // In the accent colour.
        layer.enabled: true
        layer.effect: ColorOverlay { color: Theme.colors.highlight }
    }

    Loader { id: loader
        height: parent.height
        
        // Hubicorn made this TEMPORARY - This was "true". 
        // I've set it to false to see if this stops the options screen from crashing.
        // I have a feeling there is a race condition issue with ListView recycling this row's delegate
        // If it does, we should find a better solution than this.
        asynchronous: false
        
        anchors.left: labelText.right
        anchors.right: parent.right
        anchors.rightMargin: Math.ceil(16 * Theme.heightScale)

        Component.onCompleted: {
            var properties = {
                    model: model,
                    state: optionRow.state
                },
                url = inputComponents[model.type];

            if (!model) {
                console.error("OptionRow Component does not have a model to give to", url);
            } else {
                loader.setSource(url, properties);
            }
        }

        onLoaded: {
            var item = loader.item

            if (item) {
                item.requestSettingsChange && item.requestSettingsChange.connect(requestSettingsChange);
            }
        }
    }

    states: [
        State {
            name: "focused"
            PropertyChanges { target: labelText; color: Theme.colors.highlight }
        },
        State {
            name: "blurred"
            PropertyChanges { target: labelText; color: model.fake ? Theme.colors.warning : Theme.colors.buttonText }
        },
        State {
            name: "disabled"
            PropertyChanges { target: labelText; color: Theme.colors.dimmedText }
        }
    ]
    transitions: [
        Transition {
            from: "blurred"
            to: "focused"

            ColorAnimation { target: labelText; duration: 75 }
        },
        Transition {
            from: "focused"
            to: "blurred"

            ColorAnimation { target: labelText; duration: 75 }
        },
        Transition {
            from: "blurred"
            to: "disabled"

            ColorAnimation { target: labelText; duration: 350 }
        },
        Transition {
            from: "disabled"
            to: "blurred"

            ColorAnimation { target: labelText; duration: 350 }
        }
    ]
}
