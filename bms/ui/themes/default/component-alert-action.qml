import QtQuick 2.9

// One button of an Alert (component-alert.qml). The role decides which input
// triggers it and which glyph it shows:
//   accept - A / Enter          alt   - X / Delete
//   cancel - B / Backspace      extra - Y
QtObject {
    property string role: "accept"
    property string text: ""

    // Red instead of orange, for actions that lose something (delete, discard...).
    property bool destructive: false
    property bool visible: true

    signal triggered()
}
