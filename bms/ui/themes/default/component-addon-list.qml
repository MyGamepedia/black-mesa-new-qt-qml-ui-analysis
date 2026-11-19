import QtQuick 2.9
import CrowbarCollective 1.0

// The Add-ons section's scrolling list of AddonRow rows, centred on the page, with a
// scrollbar beside it when the rows don't all fit. Rows are built eagerly (a Column,
// not a ListView) so the navigation knows every one of them.
//
//     AddonList { id: addonList
//         model: ...
//         delegate: AddonRow { id: addonRow; ...; onSelectedChanged: if (selected) addonList.ensureVisible(addonRow) }
//     }
Item { id: addonList
    property alias model: repeater.model
    property alias delegate: repeater.delegate
    readonly property alias count: repeater.count

    property int listTop: Math.ceil(217 * Theme.heightScale)
    property int rowHeight: Math.ceil(178 * Theme.heightScale)
    property int rowSpacing: Math.ceil(23 * Theme.heightScale)
    property int visibleRows: 3
    property int scrollBarSpacing: Math.ceil(19 * Theme.heightScale)

    anchors.horizontalCenter: parent.horizontalCenter
    y: listTop
    width: Math.ceil(945 * Theme.heightScale)
    height: rowHeight * visibleRows + rowSpacing * (visibleRows - 1)

    // Scrolls just far enough to show the row.
    function ensureVisible(row) {
        scroller.ensureVisible(row);
    }

    // Keeps the mouse position current between the rows (utils.qml, selectElementOnHover).
    MouseArea {
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        acceptedButtons: Qt.NoButton

        onPositionChanged: BlackMesaUtils.noteMousePosition(mapToItem(null, mouse.x, mouse.y))
    }

    Flickable { id: list
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: rows.height

        Column { id: rows
            width: parent.width
            spacing: rowSpacing

            Repeater { id: repeater }
        }
    }

    ListScroller { id: scroller; flickable: list }

    VerticalScrollBar {
        flickable: list
        visible: list.contentHeight > list.height
        x: list.width + scrollBarSpacing
    }
}
