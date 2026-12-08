import QtQuick 2.9
import QtQuick.Controls 2.2
import CrowbarCollective 1.0

// Multiplayer character: the model and skin the player spawns with, next to a
// preview of them. Both are chosen like the select options (chevrons with a segment
// per choice), so the page fits any number of models. Up / down move between them,
// left / right change them, LB / RB (A / D) turn the preview; nothing is saved until
// the footer's APPLY (Enter / A).
//
// The UI cannot draw a model, so the engine draws the preview over the UI in the
// rectangle of previewArea (BlackMesaEngine.showCharacterPreview).
RouteView { id: characterPage
    // Models of scripts/playermodel_manifest.txt: { name (label token), model ("mp_marine"), skins }
    property var models: []

    // What the player spawns with, and what the page shows.
    property string savedModel: ""
    property int savedSkin: 0
    property string model: ""
    property int skin: 0
    property int skinCount: 1

    // Degrees the preview's camera is turned around the model; 180 is in front of it.
    property real yaw: 180

    // -1 or 1 while a turn button or key is held, and how fast it turns the model.
    property int turnDirection: 0
    readonly property real turnSpeed: 180 // degrees per second

    // The footer applies and discards through these (component-footer.qml).
    readonly property bool hasPendingChanges: model !== savedModel || skin !== savedSkin

    // The preview would cover whatever the UI shows over the page, so it is not up
    // under a dialog or the console. It follows the page in and out of its transitions
    // (position and opacity), so it never leaves an empty backdrop behind.
    readonly property bool showsPreview: StackView.status !== StackView.Inactive
        && model !== ""
        && BlackMesaUtils.dialogCount === 0
        && !BlackMesaUtils.disableUINavigation

    property int previewWidth: Math.ceil(482 * Theme.heightScale)
    property int columnWidth: Math.ceil(640 * Theme.heightScale)
    property int columnGap: Math.ceil(40 * Theme.heightScale)
    property int contentTop: Math.ceil(158 * Theme.heightScale)
    property int contentHeight: Math.ceil(642 * Theme.heightScale)

    property int rowHeight: Math.ceil(64 * Theme.heightScale)
    property int rowGap: Math.ceil(8 * Theme.heightScale)
    property int sectionGap: Math.ceil(16 * Theme.heightScale)
    property int panelPadding: Math.ceil(22 * Theme.heightScale)
    property int arrowWidth: Math.ceil(40 * Theme.heightScale)
    property int segmentHeight: Math.ceil(3 * Theme.heightScale)
    property int segmentSpacing: Math.ceil(5 * Theme.heightScale)
    property int turnRowHeight: Math.ceil(40 * Theme.heightScale)

    readonly property color rowColor: "#10000000"
    readonly property color rowBorderColor: "#10ffffff"
    readonly property int rowBorder: Math.max(1, Math.floor(Theme.heightScale))
    readonly property int selectedBorder: Math.max(1, Math.ceil(2 * Theme.heightScale))

    property int labelFontSize: Math.ceil(24 * Theme.heightScale)
    property int valueFontSize: Math.ceil(22 * Theme.heightScale)
    property int noteFontSize: Math.ceil(19 * Theme.heightScale)

    readonly property string skinLabel: {
        if (model === "") {
            return "";
        }

        const label = L10n.getString("#" + model + "_Skin" + skin);

        // A model without names for its skins: number them.
        return label === "" || label.charAt(0) === "#"
            ? L10n.strings.multiplayer.characterSkin + " " + (skin + 1)
            : label;
    }

    function indexOfModel(type) {
        for (var i = 0; i < models.length; ++i) {
            if (models[i].model === type) {
                return i;
            }
        }

        return -1;
    }

    function chooseModel(type) {
        if (type === model) {
            return;
        }

        // Counted once, with the list: asking the engine per change reloads the model.
        const index = indexOfModel(type);

        skinCount = index !== -1 ? Math.max(1, models[index].skins) : 1;

        // Going back to the saved model brings its skin back too.
        skin = type === savedModel ? Math.min(savedSkin, skinCount - 1) : 0;
        model = type;
    }

    // Like the select options, the choices stop at either end.
    function stepModel(direction) {
        const index = indexOfModel(model) + direction;

        if (index < 0 || index >= models.length) {
            return;
        }

        Sound.playEffect(Theme.sounds.buttonClicked);
        chooseModel(models[index].model);
    }

    function stepSkin(direction) {
        const index = skin + direction;

        if (index < 0 || index >= skinCount) {
            return;
        }

        Sound.playEffect(Theme.sounds.buttonClicked);
        skin = index;
    }

    // Turns the model while a turn button or key is held; towards the right for a
    // positive direction. A held key reports a release before each of its repeats,
    // so a release only stops the turn if no press follows straight after.
    function startTurn(direction) {
        stopTurnTimer.stop();
        turnDirection = direction;
    }

    function stopTurn() {
        stopTurnTimer.restart();
    }

    function applyChanges() {
        BlackMesaEngine.setCurrentMultiplayerModel(model, skin);

        savedModel = model;
        savedSkin = skin;
    }

    function discardChanges() {
        chooseModel(savedModel);
        skin = Math.min(savedSkin, skinCount - 1);
    }

    // Changing the model also changes the skin, and each change used to reach the
    // engine; this sends one update per event loop pass, with both.
    function requestPreviewSync() {
        Qt.callLater(syncPreview);
    }

    function syncPreview() {
        // Runs later (requestPreviewSync): the page may have been destroyed by then,
        // and must not show its preview again.
        if (typeof previewArea === "undefined") {
            return;
        }

        // BlackMesaUI builds from before this page cannot draw the preview.
        if (typeof BlackMesaEngine.showCharacterPreview !== "function") {
            return;
        }

        if (!showsPreview) {
            BlackMesaEngine.hideCharacterPreview();
            return;
        }

        const topLeft = previewArea.mapToItem(null, 0, 0);

        BlackMesaUtils.sendMessage({ id: "setCharacterPreviewOpacity", opacity: characterPage.opacity });
        BlackMesaEngine.showCharacterPreview(model, skin, yaw,
            Qt.rect(Math.round(topLeft.x), Math.round(topLeft.y), previewArea.width, previewArea.height));
    }

    onShowsPreviewChanged: syncPreview()
    onModelChanged: requestPreviewSync()
    onSkinChanged: requestPreviewSync()
    onYawChanged: requestPreviewSync()

    // The page's transitions slide and fade it.
    onXChanged: requestPreviewSync()
    onYChanged: requestPreviewSync()
    onOpacityChanged: requestPreviewSync()

    Component.onCompleted: {
        const current = BlackMesaEngine.getCurrentMultiplayerModel();

        models = BlackMesaEngine.getAvailableMultiplayerModels();
        savedModel = current.model;
        savedSkin = current.skin || 0;

        // A preset can name a model the manifest no longer lists.
        if (indexOfModel(savedModel) !== -1) {
            chooseModel(savedModel);
        } else if (models.length > 0) {
            chooseModel(models[0].model);
        }
    }

    Component.onDestruction: {
        if (typeof BlackMesaEngine.hideCharacterPreview === "function") {
            BlackMesaEngine.hideCharacterPreview();
        }
    }

    // Longer than the gap between a held key's release and its next press.
    Timer { id: stopTurnTimer
        interval: 60
        onTriggered: turnDirection = 0
    }

    Timer {
        property real lastTime: 0

        interval: 16
        repeat: true
        running: turnDirection !== 0

        onRunningChanged: lastTime = Date.now()

        onTriggered: {
            const now = Date.now();

            yaw -= turnDirection * turnSpeed * (now - lastTime) / 1000;
            lastTime = now;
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

    Item { id: content
        anchors.horizontalCenter: parent.horizontalCenter
        y: contentTop
        width: previewWidth + columnGap + columnWidth
        height: contentHeight

        // The preview follows its backdrop, e.g. when the resolution changes.
        onXChanged: requestPreviewSync()
        onYChanged: requestPreviewSync()

        // Backdrop of the preview; the engine draws the model over it.
        Rectangle { id: previewArea
            width: previewWidth
            height: parent.height - turnRowHeight
            color: "#111111"

            onWidthChanged: requestPreviewSync()
            onHeightChanged: requestPreviewSync()

            // Dragging turns the model: the engine's panel takes no input of its own.
            MouseArea {
                property real lastX: 0

                anchors.fill: parent

                onPressed: lastX = mouse.x

                onPositionChanged: {
                    characterPage.yaw -= (mouse.x - lastX) * 0.5;
                    lastX = mouse.x;
                }
            }
        }

        // Turn the preview while held: LB / RB, A / D on a keyboard, or these hints.
        Item {
            anchors.top: previewArea.bottom
            width: previewArea.width
            height: turnRowHeight

            FooterHint {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                gamepadButton: "L_SHOULDER"
                key: "A"
                isControllerUsed: BlackMesaUtils.isControllerUsed
                onPressed: characterPage.startTurn(-1)
                onReleased: characterPage.stopTurn()
                onCanceled: characterPage.stopTurn()
            }

            FooterHint {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                gamepadButton: "R_SHOULDER"
                key: "D"
                isControllerUsed: BlackMesaUtils.isControllerUsed
                onPressed: characterPage.startTurn(1)
                onReleased: characterPage.stopTurn()
                onCanceled: characterPage.stopTurn()
            }
        }

        Item { id: column
            anchors.right: parent.right
            width: columnWidth
            height: parent.height

            Column { id: rows
                width: parent.width
                spacing: rowGap

                // Model and skin, drawn like the select rows of the options
                // (component-optionslist-row.qml, -input-select.qml).
                Repeater {
                    model: ["model", "skin"]

                    delegate: NavItem { id: selectorRow
                        type: "character"

                        readonly property bool isModelRow: modelData === "model"
                        readonly property int choiceCount: isModelRow ? characterPage.models.length : characterPage.skinCount
                        readonly property int choice: isModelRow ? characterPage.indexOfModel(characterPage.model) : characterPage.skin

                        readonly property string label: isModelRow
                            ? L10n.strings.multiplayer.characterModel
                            : L10n.strings.multiplayer.characterSkin

                        readonly property string valueText: {
                            if (!isModelRow) {
                                return characterPage.skinLabel;
                            }

                            return choice !== -1 ? L10n.getString(characterPage.models[choice].name) : "";
                        }

                        width: rows.width
                        height: rowHeight

                        // Left / right change the value, LB / RB turn the preview.
                        function adjust(direction) {
                            if (isModelRow) {
                                characterPage.stepModel(direction);
                            } else {
                                characterPage.stepSkin(direction);
                            }
                        }

                        function turn(direction) {
                            characterPage.startTurn(direction);
                        }

                        function stopTurn() {
                            characterPage.stopTurn();
                        }

                        Rectangle {
                            anchors.fill: parent
                            color: rowColor
                            border.width: selectorRow.selected ? selectedBorder : rowBorder
                            border.color: selectorRow.selected ? Theme.colors.highlight : rowBorderColor
                        }

                        Text { id: rowLabel
                            anchors.left: parent.left
                            anchors.leftMargin: panelPadding
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width * 0.45 - panelPadding
                            elide: Text.ElideRight
                            text: selectorRow.label
                            font.family: Theme.fonts.bold
                            font.bold: true
                            font.pixelSize: labelFontSize
                            font.capitalization: Font.AllUppercase
                            color: selectorRow.selected ? Theme.colors.highlight : Theme.colors.buttonText

                            Behavior on color {
                                ColorAnimation { duration: 75 }
                            }
                        }

                        Item {
                            anchors.left: rowLabel.right
                            anchors.right: parent.right
                            anchors.rightMargin: Math.ceil(16 * Theme.heightScale)
                            height: parent.height

                            TriangleButton { id: previousChoice
                                anchors.left: parent.left
                                width: arrowWidth
                                height: parent.height
                                triangleWidth: Math.ceil(20 * Theme.heightScale)
                                triangleHeight: Math.ceil(20 * Theme.heightScale)
                                direction: previousChoice.directions.left

                                enabled: selectorRow.choice > 0
                                opacity: enabled ? 1.0 : 0.25

                                onClicked: {
                                    BlackMesaUtils.selectElement(selectorRow);
                                    selectorRow.adjust(-1);
                                }

                                Behavior on opacity {
                                    NumberAnimation { duration: 350 }
                                }
                            }

                            Text { id: valueLabel
                                anchors.left: previousChoice.right
                                anchors.right: nextChoice.left
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.verticalCenterOffset: segments.visible ? -2 : 0
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: selectorRow.valueText
                                font.family: Theme.fonts.bold
                                font.pixelSize: valueFontSize
                                font.capitalization: Font.AllUppercase
                                color: selectorRow.selected ? Theme.colors.highlight : Theme.colors.buttonText

                                Behavior on color {
                                    ColorAnimation { duration: 75 }
                                }
                            }

                            // One segment per choice, the current one lit.
                            Row { id: segments
                                visible: selectorRow.choiceCount > 2
                                anchors.left: previousChoice.right
                                anchors.right: nextChoice.left
                                anchors.top: valueLabel.bottom
                                anchors.topMargin: 2
                                height: segmentHeight
                                spacing: segmentSpacing

                                Repeater { id: segmentRepeater
                                    model: selectorRow.choiceCount

                                    delegate: Rectangle {
                                        width: (segments.width - segments.spacing * (segmentRepeater.count - 1)) / segmentRepeater.count
                                        height: segments.height
                                        opacity: 0.75
                                        color: index !== selectorRow.choice
                                            ? Theme.colors.dimmedText
                                            : selectorRow.selected ? Theme.colors.highlight : Theme.colors.buttonText

                                        Behavior on color {
                                            ColorAnimation { duration: 75 }
                                        }
                                    }
                                }
                            }

                            TriangleButton { id: nextChoice
                                anchors.right: parent.right
                                width: arrowWidth
                                height: parent.height
                                triangleWidth: Math.ceil(20 * Theme.heightScale)
                                triangleHeight: Math.ceil(20 * Theme.heightScale)
                                direction: nextChoice.directions.right

                                enabled: selectorRow.choice !== -1 && selectorRow.choice < selectorRow.choiceCount - 1
                                opacity: enabled ? 1.0 : 0.25

                                onClicked: {
                                    BlackMesaUtils.selectElement(selectorRow);
                                    selectorRow.adjust(1);
                                }

                                Behavior on opacity {
                                    NumberAnimation { duration: 350 }
                                }
                            }
                        }
                    }
                }
            }

            Text {
                anchors.top: rows.bottom
                anchors.topMargin: sectionGap
                width: parent.width
                elide: Text.ElideRight
                text: L10n.strings.multiplayer.characterRespawn
                font.family: Theme.fonts.regular
                font.pixelSize: noteFontSize
                color: Theme.colors.dimmedText
            }
        }
    }
}
