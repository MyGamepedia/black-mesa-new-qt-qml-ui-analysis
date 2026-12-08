import QtQuick 2.9
import CrowbarCollective 1.0

// A row or card that the mouse, keyboard and gamepad all select: the half that every
// selectable item has in common. Give it the type the navigation knows it by
// (isSelfManagedType in utils.qml) and put the item's own visuals inside it.
//
//     NavItem { id: row
//         type: "host-row"
//         width: parent.width
//         height: rowHeight
//
//         function activate() { ... }   // click, Enter, gamepad A
//         onSelectedChanged: if (selected) scroller.ensureVisible(row)   // the list's ListScroller
//
//         Rectangle { ... }
//     }
//
// An instance that declares onClicked or onStateChanged replaces the handler below
// rather than adding to it, so follow the selection with onSelectedChanged.
MouseArea { id: control
    objectName: "ui:option-item"

    // What the navigation keys off: see isSelfManagedType in utils.qml.
    property string type: ""

    // Cards in a grid move under the selection silently; rows announce themselves.
    property bool focusSound: true

    readonly property bool selected: state === "focused"

    hoverEnabled: true
    state: "blurred"

    states: [
        State { name: "blurred" },
        State { name: "focused" }
    ]

    // Hover selects only when the mouse moved, not when the list scrolled under it.
    function selectOnHover() {
        BlackMesaUtils.selectElementOnHover(control, mapToItem(null, mouseX, mouseY));
    }

    onStateChanged: {
        if (state === "focused" && focusSound) {
            Sound.playEffect(Theme.sounds.buttonFocused);
        }
    }

    onEntered: selectOnHover()
    onPositionChanged: selectOnHover()

    // activate() belongs to the item; the navigation calls it for Enter and A.
    onClicked: {
        BlackMesaUtils.selectElement(control);

        if (control.activate) {
            control.activate();
        }
    }
}
