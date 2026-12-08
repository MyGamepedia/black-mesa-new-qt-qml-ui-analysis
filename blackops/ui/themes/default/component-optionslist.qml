import QtQuick 2.9
import QtQuick.Controls 2.2
import QtGraphicalEffects 1.0
import CrowbarCollective 1.0

Rectangle { id: optionsView
    signal requestSettingsChange(var model, var value)
    signal settingsReset()
    signal applied(var changes)

    property string title: "<unbound title>"
    property ListModel model
    property var models

    property int visibleRows: 3
    property int listHeight: visibleRows * (optionHeight + rowSpacing)
    property bool alwaysShowScrollbar: false
    property bool batchUpdates: false
    property bool hasPendingChanges: false

    property var _groupDebounce
    property var _pendingSettings
    property var _originalSettings

    // Model of the row the mouse or the navigation is on; drives the description.
    property var activeModel

    property int optionHeight: Math.ceil(64 * Theme.heightScale)
    property int rowSpacing: Math.ceil(8 * Theme.heightScale)
    property int headerHeight: Math.ceil(72 * Theme.heightScale)
    property int buttonMargin: Math.ceil(17 * Theme.widthScale)
    property int headerMargin: Math.ceil(22 * Theme.heightScale)
    property int headerFontSize: Math.ceil(22 * Theme.heightScale)
    property int descriptionHeight: Math.ceil(92 * Theme.heightScale)
    property int descriptionFontSize: Math.ceil(18 * Theme.heightScale)

    // Warning line shown on top of the description (video options: costly settings).
    property string notice: ""
    property int noticeHeight: notice ? Math.ceil(40 * Theme.heightScale) : 0

    // Pages that batch their changes (video, audio) apply / discard them from the
    // footer hints (component-footer.qml), not from a bar of their own.
    height: listHeight + noticeHeight + descriptionHeight
    width: Math.ceil(900 * Theme.heightScale)
    color: "transparent"

    // Settings are written shortly after the last change, so dragging a slider writes
    // once. config.cfg is otherwise only written on a clean quit; a crash or a forced
    // close (Steam, Steam Deck) lost every change.
    property bool _saveQueued: false

    function _saveSettings() {
        _saveQueued = true;
        saveTimer.restart();
    }

    function _writeSettings() {
        if (!_saveQueued) {
            return;
        }

        _saveQueued = false;
        BlackMesaEngine.executeClientCommandUnrestricted('mat_savechanges; host_writeconfig');
    }

    Timer { id: saveTimer
        interval: 500
        repeat: false
        onTriggered: _writeSettings()
    }

    // Leaving the page before the timer fires still saves.
    Component.onDestruction: _writeSettings()

    function _applySettings(key, value) {
        if (!setEngineSetting(key, value)) {
            return false;
        }

        models[key].value = value;
        _originalSettings[key] = value;
        delete _pendingSettings[key];
        return true;
    }

    function _setValueImmediate(key, value) {
        _groupDebounce = {};

        if (_applySettings(key, value)) {
            _saveSettings();
        }
    }

    function getEngineSetting(key) {
        var model = models[key];

        if (model.cvar) {
            var result = BlackMesaEngine.getConsoleVariableAsString(model.cvar);
            return result;
        } else {
            // getComplex / setComplex / groups are only declared by some option pages;
            // typeof avoids a ReferenceError on the pages that don't declare them.
            if (typeof getComplex !== "undefined" && getComplex && getComplex[key]) {
                return getComplex[key]();
            }

            if ( model.type !== "separator" ) { // don't display Warning message for "separator" : they are expected to not have getter
                console.warn("no complex getter defined for", key, "( type =", model.type, ")");
            }
        }
    }

    function setEngineSetting(key, value) {
        var model = models[key];

        if (model.cvar) {
            BlackMesaEngine.setConsoleVariableAsString(model.cvar, value)
        } else if (model.group) {
            if (typeof groups === "undefined" || !groups || !groups[model.group]) {
                console.warn("no group setter defined for", key, model.group);
                return false;
            }

            if (!_groupDebounce[model.group]) {
                groups[model.group]();
                _groupDebounce[model.group] = true; // mark this as processed, so when the other group
                                                    // members are processed, they don't reprocesses it
            }
        } else {
            if (typeof setComplex !== "undefined" && setComplex && setComplex[key]) {
                setComplex[key](value);
            } else {
                console.warn("no complex setter defined for", key);
                return false;
            }
        }

        return true;
    }

    function _queueChange(model, value) {
        var key = model.key;

        if (value === _originalSettings[key]) {
            delete _pendingSettings[key];
            hasPendingChanges = Object.keys(_pendingSettings).length !== 0
        } else {
            _pendingSettings[key] = value;
            hasPendingChanges = true;
        }

        model.value = value;
    }

    function setValue(model, value) {
        if (batchUpdates) {
            _queueChange(model, value);
        } else {
            _setValueImmediate(model.key, value);
        }
    }

    function flushPendingChanges() {
        if (!hasPendingChanges) {
            return;
        }

        var changes = {};
        var keys = Object.keys(_pendingSettings);
        keys.forEach(function(key) {
            changes[key] = _pendingSettings[key];
        })

        _groupDebounce = {};
        keys.forEach(function(key) {
            _applySettings(key, _pendingSettings[key]);
        })

        hasPendingChanges = false;

        applied(changes);   // handlers may trigger route changes; state must be clean first
        _saveSettings();
    }

    function clearPendingChanges() {
        var keys = Object.keys(_pendingSettings);

        for (var i = 0; i < keys.length; i++) {
            models[keys[i]].value = _originalSettings[keys[i]];
        }

        _pendingSettings = {};

        hasPendingChanges = false;
        settingsReset();
    }

    function refreshModelValues() {
        Object.keys(models).forEach(function(key) {
            var model = models[key];

            model.value = getEngineSetting(key);
            _originalSettings[key] = model.value;
        });
    }

    Component.onCompleted: {
        _originalSettings = {};
        _pendingSettings = {};
        models = {};

        for (var i = 0; i < model.count; i++) {
            var item = model.get(i);
            models[item.key] = item;
        }

        refreshModelValues();
    }

    onRequestSettingsChange: {
        setValue(model, value);
    }

    // Keeps the mouse position current between the rows (utils.qml, selectElementOnHover).
    MouseArea {
        anchors.fill: listArea
        z: -1
        hoverEnabled: true
        acceptedButtons: Qt.NoButton

        onPositionChanged: BlackMesaUtils.noteMousePosition(mapToItem(null, mouse.x, mouse.y))
    }

    Item { id: listArea
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.bottom: noticeBar.top
        width: parent.width + Math.ceil(34 * Theme.heightScale)

        ListView { id: optionsList
            clip: true
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: optionsView.width
            spacing: rowSpacing
            model: optionsView.model
            // TODO: interactive should be true for supporting mouse scroll,
            // when it set to false mouse wheel will not work
            interactive: true
            boundsBehavior: Flickable.StopAtBounds
            cacheBuffer: 5000
            keyNavigationEnabled: false
            keyNavigationWraps: false

            delegate: Loader { id: loader
                width: optionsList.width
                height: optionHeight

                // The navigation needs this to scroll the right row into view: the
                // separator rows are not navigable, so a row's index here is not its
                // index among the navigable items (utils.qml).
                readonly property int rowIndex: index

                Component.onCompleted: {
                    loader.setSource('component-optionslist-row.qml', { model: model, inputWidth: parent.width / 2 - (Theme.widthScale * 300) });
                    loader.item.requestSettingsChange.connect(requestSettingsChange);
                    loader.item.rowFocused.connect(function (rowModel) { optionsView.activeModel = rowModel; });
                }
            }
        }

        // The navigation scrolls the selected row into view through this (utils.qml).
        ListScroller { flickable: optionsList }

        VerticalScrollBar {
            flickable: optionsList
            anchors.right: parent.right
            visible: optionsView.alwaysShowScrollbar || optionsList.contentHeight > optionsList.height
        }
    }

    Item { id: noticeBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: description.top
        height: noticeHeight
        visible: !!notice

        Row {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            spacing: Math.ceil(10 * Theme.heightScale)

            Image {
                source: "image://game/ui/themes/default/images/warning.png"
                width: Math.ceil(26 * Theme.heightScale)
                height: width
                fillMode: Image.Stretch
                anchors.verticalCenter: parent.verticalCenter

                // In the accent color.
                layer.enabled: true
                layer.effect: ColorOverlay { color: Theme.colors.highlight }
            }
            Text {
                text: notice
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.colors.buttonText
                font.family: Theme.fonts.bold
                font.pixelSize: Math.ceil(16 * Theme.heightScale)
                opacity: 0.5
            }
        }
    }

    // What the highlighted option does, and what it costs (video options).
    Item { id: description
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: descriptionHeight

        readonly property var costs: {
            const labels = L10n.strings.options.labels;
            const model = optionsView.activeModel;

            if (!model) {
                return [];
            }

            return [
                { label: labels.video_desc_usage_gpu, value: model.usage_gpu },
                { label: labels.video_desc_usage_cpu, value: model.usage_cpu },
                { label: labels.video_desc_usage_ram, value: model.usage_ram }
            ].filter(function (cost) { return !!cost.value; });
        }

        Text { id: descriptionText
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: Math.ceil(12 * Theme.heightScale)

            text: optionsView.activeModel && optionsView.activeModel.description_main
                ? optionsView.activeModel.description_main
                : ""
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight

            font.family: Theme.fonts.regular
            font.pixelSize: descriptionFontSize
            color: Theme.colors.buttonText
        }

        Row {
            anchors.left: parent.left
            anchors.top: descriptionText.bottom
            anchors.topMargin: Math.ceil(10 * Theme.heightScale)
            spacing: Math.ceil(28 * Theme.heightScale)

            Repeater {
                model: description.costs

                delegate: Row {
                    spacing: Math.ceil(6 * Theme.heightScale)

                    Text {
                        text: modelData.label
                        font.family: Theme.fonts.bold
                        font.bold: true
                        font.pixelSize: descriptionFontSize
                        font.capitalization: Font.AllUppercase
                        color: Theme.colors.buttonText
                    }

                    Text {
                        readonly property var costColors: {
                            const labels = L10n.strings.options.labels;
                            var colors = {};

                            colors[labels.video_desc_usage_major] = "#ff4d2d";
                            colors[labels.video_desc_usage_moderate] = "#ffd53e";
                            colors[labels.video_desc_usage_minor] = "#55e835";
                            colors[labels.video_desc_usage_none] = Theme.colors.buttonText;

                            return colors;
                        }

                        text: modelData.value
                        font.family: Theme.fonts.bold
                        font.bold: true
                        font.pixelSize: descriptionFontSize
                        font.capitalization: Font.AllUppercase
                        color: costColors[modelData.value] || Theme.colors.buttonText
                    }
                }
            }
        }
    }
}
