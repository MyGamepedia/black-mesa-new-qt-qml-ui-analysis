import QtQuick 2.9
import QtQuick.Controls 2.2
import CrowbarCollective 1.0

// Key bindings, all categories in one list. Every cell (primary and secondary) is an
// option item, so the navigation moves a row at a time with up / down and between the
// two columns with left / right. Editing and clearing are footer actions.
RouteView { id: bindingsView
    property int listWidth: Math.ceil(900 * Theme.heightScale)
    property int rowHeight: Math.ceil(56 * Theme.heightScale)
    property int rowSpacing: Math.ceil(6 * Theme.heightScale)
    property int categoryHeight: Math.ceil(64 * Theme.heightScale)
    property int labelWidth: Math.ceil(360 * Theme.heightScale)
    property int columnHeaderHeight: Math.ceil(34 * Theme.heightScale)

    property int listTop: Math.ceil(200 * Theme.heightScale)
    property int listBottom: Math.ceil(760 * Theme.heightScale)

    property int labelFontSize: Math.ceil(21 * Theme.heightScale)
    property int sublabelFontSize: Math.ceil(21 * Theme.heightScale)
    property int keyFontSize: Math.ceil(21 * Theme.heightScale)
    property int categoryFontSize: Math.ceil(22 * Theme.heightScale)

    readonly property color rowColor: "#10000000"
    readonly property color rowBorderColor: "#10ffffff"
    readonly property int rowBorder: Math.max(1, Math.floor(Theme.heightScale))
    readonly property int selectedBorder: Math.max(1, Math.ceil(2 * Theme.heightScale))

    // While a controller is in use the rows show its Steam Input buttons, in one
    // column, instead of the keys. Those are bound in Steam's binding panel.
    readonly property bool showController: BlackMesaUtils.isControllerUsed

    // The game's controllerBindingsChanged: { glyph, description } by command, for
    // the commands on a button.
    property var controllerBindings: ({})

    function onRouteWillChange(newRouteName) {
        InputBindingsManager.clearSelection();
    }

    // Categories in the order they are listed, with the commands they bind.
    readonly property var categories: [
        {
            label: L10n.strings.options.labels.binding_movement,
            commands: ["+forward", "+back", "+moveleft", "+moveright", "+jump", "+duck", "+speed", "+walk"]
        },
        {
            label: L10n.strings.options.labels.binding_combat,
            commands: ["+use", "+attack", "+attack2", "+reload", "impulse 100", "+zoom", "invnext",
                       "invprev", "lastinv", "+quickfrag", "+quicktripmine",
                       "slot1", "slot2", "slot3", "slot4", "slot5", "slot6"]
        },
        {
            label: L10n.strings.options.labels.binding_weapons,
            commands: ["use weapon_crowbar", "use weapon_glock", "use weapon_357", "use weapon_mp5",
                       "use weapon_shotgun", "use weapon_crossbow", "use weapon_rpg", "use weapon_tau",
                       "use weapon_gluon", "use weapon_hivehand", "use weapon_frag", "use weapon_tripmine",
                       "use weapon_satchel", "use weapon_snark"]
        },
        {
            label: L10n.strings.options.labels.binding_misc,
            commands: ["save quick", "load quick", "jpeg", "pause", "toggleconsole",
                       "incrementvar closecaption 0 1 1",
                       "+moveup", "+movedown", "+lookup", "+lookdown", "+left", "+right"]
        },
        {
            label: L10n.strings.options.labels.binding_multiplayer,
            commands: ["+showscores", "messagemode", "messagemode2", "chooseteam", "+voicerecord"]
        }
    ]

    function rowCommands() {
        var commands = [];

        for (var i = 0; i < rowsModel.count; ++i) {
            if (rowsModel.get(i).command) {
                commands.push(rowsModel.get(i).command);
            }
        }

        return commands;
    }

    function refreshBindings() {
        InputBindingsManager.getBindings(rowCommands(), applyBindings);
    }

    // The game sends the buttons now, and again whenever the layout changes.
    function requestControllerBindings() {
        BlackMesaUtils.sendMessage({ id: "controllerBindingsRequested", commands: rowCommands() });
    }

    Component.onDestruction: BlackMesaUtils.sendMessage({ id: "controllerBindingsRequested", commands: [] })

    Connections {
        target: BlackMesaEngine
        ignoreUnknownSignals: true

        onMessageReceived: {
            if (message.id === "controllerBindingsChanged") {
                controllerBindings = message.bindings || {};
            }
        }
    }

    // 'keysByCommand' maps each command to its keys.
    function applyBindings(keysByCommand) {
        for (var i = 0; i < rowsModel.count; ++i) {
            var row = rowsModel.get(i);

            if (!row.command) {
                continue;
            }

            // Pass "" rather than undefined: setProperty ignores undefined and the
            // cell would keep the key that was just cleared.
            const keys = keysByCommand[row.command] || [];

            rowsModel.setProperty(i, "key1", keys[0] || "");
            rowsModel.setProperty(i, "key2", keys[1] || "");
        }
    }

    // Selects a cell so the footer actions (edit, clear) apply to it.
    function selectBinding(command, label, ordinal, key, beginBinding, endBinding) {
        InputBindingsManager.selectBinding({
            command: command,
            label: label,
            ordinal: ordinal,
            current: key,
            begin: beginBinding,
            end: endBinding
        });
    }

    function startBinding() {
        if (InputBindingsManager.isSelected) {
            InputBindingsManager.startBindingRequest();
        }
    }

    function clearBinding() {
        if (InputBindingsManager.isSelected) {
            InputBindingsManager.clearSelectedBinding();
        }
    }

    function restoreDefaults() {
        restoreDefaultsAlert.show();
    }

    // The rows are appended in the model's own Component.onCompleted, which can run
    // after this one; refresh once everything exists.
    Timer { id: refreshTimer
        interval: 1
        repeat: false
        running: true

        onTriggered: {
            refreshBindings();
            requestControllerBindings();
        }
    }

    Connections {
        target: InputBindingsManager

        // config.cfg is only rewritten on the engine's next frame; the manager
        // already holds the changed bindings.
        onBindingSet: applyBindings(InputBindingsManager.bindingsFor(rowCommands()))
        onBindingClear: applyBindings(InputBindingsManager.bindingsFor(rowCommands()))
        onDefaultsRestored: applyBindings(InputBindingsManager.bindingsFor(rowCommands()))
    }

    ListModel { id: rowsModel
        Component.onCompleted: {
            categories.forEach(function (category) {
                append({ isCategory: true, label: category.label, command: "", key1: "", key2: "" });

                category.commands.forEach(function (command) {
                    var config = InputBindingsManager.getBindingComponentConfig(command);

                    append({
                        isCategory: false,
                        label: config.label,
                        command: config.command,
                        key1: "",
                        key2: ""
                    });
                });
            });

            refreshTimer.restart();
        }
    }

    // Keeps the mouse position current between the rows (utils.qml, selectElementOnHover).
    MouseArea {
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        acceptedButtons: Qt.NoButton

        onPositionChanged: BlackMesaUtils.noteMousePosition(mapToItem(null, mouse.x, mouse.y))
    }

    // Column headings
    Item { id: columnHeaders
        anchors.horizontalCenter: parent.horizontalCenter
        y: listTop - columnHeaderHeight

        width: listWidth
        height: columnHeaderHeight

        Text {
            visible: showController
            x: labelWidth + ((listWidth - labelWidth) - width) / 2.2
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: L10n.strings.options.labels.binding_controller
            font.family: Theme.fonts.regular
            font.pixelSize: sublabelFontSize
            font.capitalization: Font.AllUppercase
            color: Theme.colors.dimmedText
        }

        Text {
            visible: !showController
            x: labelWidth + (listWidth - labelWidth) / 7
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: L10n.strings.options.labels.binding_primary
            font.family: Theme.fonts.regular
            font.pixelSize: sublabelFontSize
            font.capitalization: Font.AllUppercase
            color: Theme.colors.dimmedText
        }

        Text {
            visible: !showController
            x: labelWidth + (listWidth - labelWidth) * 2.4 / 4
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: L10n.strings.options.labels.binding_secondary
            font.family: Theme.fonts.regular
            font.pixelSize: sublabelFontSize
            font.capitalization: Font.AllUppercase
            color: Theme.colors.dimmedText
        }
    }

    Item { id: listArea
        anchors.horizontalCenter: parent.horizontalCenter
        y: listTop
        width: listWidth + Math.ceil(34 * Theme.heightScale)
        height: listBottom - listTop

        Flickable { id: listFlickable
            width: listWidth
            height: parent.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: rows.height

            Column { id: rows
                width: listWidth
                spacing: rowSpacing

                Repeater {
                    model: rowsModel

                    delegate: Loader {
                        width: listWidth
                        height: isCategory ? categoryHeight : rowHeight
                        sourceComponent: isCategory ? categoryRow : bindingRow

                        onLoaded: {
                            item.label = label;

                            if (!isCategory) {
                                item.command = Qt.binding(function () { return command; });
                                item.key1 = Qt.binding(function () { return key1; });
                                item.key2 = Qt.binding(function () { return key2; });
                            }
                        }
                    }
                }
            }
        }

        // Scrollbar beside the rows: track with an orange handle.
        ListScroller { id: scroller; flickable: listFlickable }

        VerticalScrollBar {
            flickable: listFlickable
            anchors.right: parent.right
        }
    }

    Component { id: categoryRow
        Item {
            property string label: ""

            Text {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Math.ceil(8 * Theme.heightScale)
                anchors.leftMargin: Math.ceil(20 * Theme.heightScale)
                text: parent.label
                font.family: Theme.fonts.bold
                font.bold: true
                font.pixelSize: categoryFontSize
                font.capitalization: Font.AllUppercase
                color: Theme.colors.highlight
            }
        }
    }

    Component { id: bindingRow
        Item { id: row
            property string label: ""
            property string command: ""
            property string key1: ""
            property string key2: ""

            Rectangle {
                anchors.fill: parent
                color: rowColor
                border.width: rowBorder
                border.color: rowBorderColor
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: Math.ceil(20 * Theme.heightScale)
                anchors.verticalCenter: parent.verticalCenter
                width: labelWidth
                elide: Text.ElideRight
                text: L10n.getString(row.label)
                font.family: Theme.fonts.bold
                font.bold: true
                font.pixelSize: labelFontSize
                font.capitalization: Font.AllUppercase
                color: Theme.colors.buttonText
            }

            Row {
                anchors.left: parent.left
                anchors.leftMargin: labelWidth
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom

                BindingKeyCell { id: primaryCell
                    width: showController ? row.width - labelWidth : (row.width - labelWidth) / 2
                    height: row.height
                    command: row.command
                    label: row.label
                    ordinal: "key1"
                    key1: row.key1
                    key2: row.key2
                    showController: bindingsView.showController
                    controllerBinding: bindingsView.controllerBindings[row.command] || null
                    onScrollIntoView: scroller.ensureVisible(cell)
                }

                BindingKeyCell { id: secondaryCell
                    width: (row.width - labelWidth) / 2
                    height: row.height
                    command: row.command
                    label: row.label
                    ordinal: "key2"
                    key1: row.key1
                    key2: row.key2
                    showController: bindingsView.showController
                    onScrollIntoView: scroller.ensureVisible(cell)

                    // Hidden while the controller column shows: keep the selection on the row.
                    onNavigationSkippedChanged: {
                        if (navigationSkipped && BlackMesaUtils.currentElement === secondaryCell) {
                            BlackMesaUtils.selectElement(primaryCell);
                        }
                    }
                }
            }
        }
    }

    // While a key is being captured: "press any key to bind - press esc to cancel".
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: -Math.ceil(17 * Theme.heightScale)
        y: listBottom + Math.ceil(18 * Theme.heightScale)
        width: listWidth
        horizontalAlignment: Text.AlignHCenter

        visible: InputBindingsManager.isBinding
        text: L10n.strings.modalMessages.bindingInstructions

        font.family: Theme.fonts.bold
        font.bold: true
        font.pixelSize: Math.ceil(22 * Theme.heightScale)
        font.capitalization: Font.AllUppercase
        color: Theme.colors.highlight
    }

    // Binding a key that another command already uses asks first.
    Alert { id: confirmBindingOverwriteAlert
        titleText: L10n.strings.headers.confirmBindingOverwrite

        actions: [
            AlertAction {
                role: "accept"
                text: L10n.strings.buttons.confirm
                onTriggered: InputBindingsManager.conflictCfg.confirm()
            },
            AlertAction {
                role: "cancel"
                text: L10n.strings.buttons.cancel
                onTriggered: InputBindingsManager.conflictCfg.cancel()
            }
        ]
    }

    Connections {
        target: InputBindingsManager

        onConflictsChanged: {
            const conflicts = InputBindingsManager.conflicts;

            if (!conflicts) {
                confirmBindingOverwriteAlert.hide();
                return;
            }

            const cfg = InputBindingsManager.conflictCfg;
            var message = L10n.strings.modalMessages.confirmBindingOverwrite;

            message = message.replace("{0}",
                ["<span style=\"color: ", Theme.colors.highlight, "\">", cfg.key.toUpperCase(), "</span>"].join(""));
            message = message.replace("{1}",
                ["<span style=\"color: ", Theme.colors.highlight, "\">", conflicts, "</span>"].join(""));

            confirmBindingOverwriteAlert.messageText = message;
            confirmBindingOverwriteAlert.show();
        }
    }

    Alert { id: restoreDefaultsAlert
        titleText: L10n.strings.headers.resetAllDefaultsWarning
        messageText: L10n.strings.modalMessages.resetAllDefaultsWarning

        actions: [
            AlertAction {
                role: "accept"
                text: L10n.strings.buttons.resetAllDefaults
                destructive: true
                onTriggered: {
                    InputBindingsManager.restoreDefaultBindings();
                    restoreDefaultsAlert.hide();
                }
            },
            AlertAction {
                role: "cancel"
                text: L10n.strings.buttons.cancel
                onTriggered: restoreDefaultsAlert.hide()
            }
        ]
    }
}
