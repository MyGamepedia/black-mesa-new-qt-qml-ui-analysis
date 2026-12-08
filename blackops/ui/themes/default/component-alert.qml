import QtQuick 2.9
import CrowbarCollective 1.0

// Modal dialog: an orange title with a bar in front of it (like the page titles),
// a message, optional content and a row of actions (AlertAction).
//
// While it is open it owns all keyboard / gamepad input: utils.qml hands every key
// to the top-most open dialog, so nothing behind it can react. Each action is bound
// to a button by its role and shows that button's glyph: accept = A / Enter,
// cancel = B / Backspace, alt = X / Delete, extra = Y. An alert with a single
// action (e.g. OK) also closes with B.
MouseArea { id: alert
    property bool skrim: true
    property alias titleText: headerText.text
    property alias messageText: bodyText.text
    property list<AlertAction> actions

    // Optional content between the message and the buttons, e.g. a password field.
    property Component contentComponent
    readonly property alias contentItem: contentLoader.item

    // Input is ignored until the panel is on screen, and briefly after an action,
    // so the press that opened the dialog, or a double press, can't also answer it.
    property bool inputReady: false

    property int modalWidth: Math.ceil(780 * Theme.heightScale)
    property int padding: Math.ceil(40 * Theme.heightScale)
    property int spacing: Math.ceil(28 * Theme.heightScale)
    property int titleFontSize: Math.ceil(34 * Theme.heightScale)
    property int titleBarWidth: Math.ceil(8 * Theme.heightScale)
    property int titleBarHeight: Math.ceil(52 * Theme.heightScale)
    property int titleSpacing: Math.ceil(24 * Theme.heightScale)
    property int messageFontSize: Math.ceil(22 * Theme.heightScale)
    property int buttonSpacing: Math.ceil(12 * Theme.heightScale)

    // Buttons from left to right, in the footer's order: select ... back.
    readonly property var orderedActions: {
        var roles = ["accept", "alt", "extra", "cancel"];
        var result = [];

        for (var r = 0; r < roles.length; ++r) {
            for (var i = 0; i < actions.length; ++i) {
                if (actions[i].role === roles[r]) {
                    result.push(actions[i]);
                }
            }
        }

        return result;
    }

    // Alerts declared inside a page would only cover that page, leaving the header
    // and the footer visible through the skrim; cover the whole screen instead.
    parent: appRoot
    z: 1000

    anchors.fill: parent
    hoverEnabled: true
    visible: false

    function show() {
        BlackMesaUtils.openDialog(alert);

        if (state === "visible") {
            inputReady = true;
            return;
        }

        inputReady = false;
        inputDelay.restart();
        state = "visible";
    }

    function hide() {
        inputDelay.stop();
        inputReady = false;
        BlackMesaUtils.closeDialog(alert);
        state = "hidden";
    }

    // Alerts of alert routes (quit) are destroyed with their page instead of hidden.
    Component.onDestruction: BlackMesaUtils.closeDialog(alert)

    function actionFor(role) {
        var only = null;
        var count = 0;

        for (var i = 0; i < actions.length; ++i) {
            if (!actions[i].visible) {
                continue;
            }

            if (actions[i].role === role) {
                return actions[i];
            }

            only = actions[i];
            ++count;
        }

        return role === "cancel" && count === 1 ? only : null;
    }

    function trigger(action) {
        if (!action || !inputReady) {
            return false;
        }

        inputReady = false;

        // Actions that keep the dialog open take input again after a moment.
        if (state === "visible") {
            inputDelay.restart();
        }

        Sound.playEffect(Theme.sounds.buttonClicked);
        action.triggered();
        return true;
    }

    function triggerRole(role) {
        return trigger(actionFor(role));
    }

    // Called by utils.qml for every key while this is the top-most dialog.
    function handleKey(event) {
        if (event.isAutoRepeat) {
            return;
        }

        switch (event.key) {
            case Qt.Key_Enter:
            case Qt.Key_Return:
                triggerRole("accept");
                break;
            case Qt.Key_Backspace:
            case Qt.Key_Escape:
                triggerRole("cancel");
                break;
            case Qt.Key_Delete:
            case Qt.Key_X:
                triggerRole("alt");
                break;
            case Qt.Key_Y:
                triggerRole("extra");
                break;
        }
    }

    Timer { id: inputDelay
        interval: 250
        onTriggered: alert.inputReady = true
    }

    onClicked: {
        mouse.accepted = true;
    }

    onEntered: { /* do nothing but intercept and halt event propagation */ }
    onExited: { /* do nothing but intercept and halt event propagation */ }

    state: "hidden"
    states: [
        State {
            name: "hidden"
            PropertyChanges { target: skrimRect; opacity: 0 }
            PropertyChanges { target: modal; opacity: 0; anchors.verticalCenterOffset: modalSlide }
            PropertyChanges { target: alert; enabled: false; visible: false; hoverEnabled: false }
        },
        State {
            name: "visible"
            PropertyChanges { target: skrimRect; opacity: Theme.opacity.modalSkrim }
            PropertyChanges { target: modal; opacity: 1; anchors.verticalCenterOffset: 0 }
            PropertyChanges { target: alert; enabled: true; visible: true; hoverEnabled: true }
        }
    ]

    readonly property int modalSlide: Math.ceil(40 * Theme.heightScale)

    Rectangle { id: skrimRect
        visible: skrim
        anchors.fill: parent
        color: Theme.colors.skrim
    }

    Item { id: modal
        anchors.centerIn: parent

        width: modalWidth
        height: column.height + alert.padding * 2

        Rectangle {
            anchors.fill: parent
            color: Theme.colors.modalBackground
            opacity: Theme.opacity.modal
        }

        Column { id: column
            x: alert.padding
            y: alert.padding
            width: parent.width - alert.padding * 2
            spacing: alert.spacing

            // Title: orange bar + orange title, like the page titles.
            Item {
                width: parent.width
                height: Math.max(titleBar.height, headerText.height)

                Rectangle { id: titleBar
                    anchors.verticalCenter: parent.verticalCenter
                    width: alert.titleBarWidth
                    height: alert.titleBarHeight
                    color: Theme.colors.highlight
                }

                Text { id: headerText
                    anchors.left: titleBar.right
                    anchors.leftMargin: alert.titleSpacing
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    wrapMode: Text.WordWrap
                    font.family: Theme.fonts.bold
                    font.bold: true
                    font.pixelSize: alert.titleFontSize
                    font.capitalization: Font.AllUppercase
                    color: Theme.colors.highlight
                }
            }

            Text { id: bodyText
                visible: text !== ""
                width: parent.width
                wrapMode: Text.Wrap
                textFormat: Text.RichText
                font.family: Theme.fonts.light
                font.pixelSize: alert.messageFontSize
                lineHeight: 1.15
                color: Theme.colors.text
            }

            Loader { id: contentLoader
                active: alert.contentComponent !== null
                visible: active
                width: parent.width
                sourceComponent: alert.contentComponent
            }

            Item {
                width: parent.width
                height: buttonRow.height

                Row { id: buttonRow
                    anchors.right: parent.right
                    spacing: alert.buttonSpacing

                    Repeater {
                        model: alert.orderedActions

                        delegate: DialogButton {
                            readonly property var action: modelData

                            visible: action.visible
                            text: action.text
                            role: action.role
                            destructive: action.destructive

                            onClicked: alert.trigger(action)
                        }
                    }
                }
            }
        }
    }

    transitions: [
        Transition {
            from: "hidden"
            to: "visible"

            ParallelAnimation {
                NumberAnimation {
                    target: skrimRect
                    property: "opacity"
                    duration: 250
                }

                NumberAnimation {
                    target: modal
                    properties: "opacity,anchors.verticalCenterOffset"
                    duration: 250
                    easing.type: Easing.OutQuint
                }
            }
        },
        Transition {
            SequentialAnimation {
                ScriptAction { script: BlackMesaUtils.clearUIElementsData(); }
                ParallelAnimation {
                    NumberAnimation {
                        target: skrimRect
                        property: "opacity"
                        duration: 200
                    }
                    NumberAnimation {
                        target: modal
                        properties: "opacity,anchors.verticalCenterOffset"
                        duration: 200
                        easing.type: Easing.InQuint
                    }
                }
                // Stay visible until faded out.
                PropertyAction { target: alert; properties: "visible,enabled,hoverEnabled" }
                // The page may have changed behind the dialog (e.g. a deleted save).
                ScriptAction {
                    script: {
                        BlackMesaUtils.traverseUIElements(appRoot);
                        BlackMesaUtils.afterTraverseCallback();
                        appRoot.forceActiveFocus();
                    }
                }
            }
        }
    ]
}
