import QtQuick 2.9
import CrowbarCollective 1.0

// Horizontally paged row of CarouselItem cards with arrow buttons.
//
// Keyboard/gamepad navigation (utils.qml) finds the carousel as the nearest ancestor
// of a card with ensureVisible() and calls it to page along with the selection.
//
// The cards are laid out by a Repeater rather than a ListView: a ListView destroys and
// recreates delegates that scroll far out of view, and recreated cards are unknown to
// the navigation (no hover selection, stale keyboard selection).
Item { id: carousel
    anchors.fill: parent

    property ListModel levels
    property Component itemComponent

    // Cards and arrows shrink below the height scale when the screen is too narrow for
    // minVisibleCount cards (e.g. 16:10 on the Steam Deck fits only two at full size).
    property int minVisibleCount: 3
    readonly property int sideMargin: 24
    readonly property real sizeScale: width > 0
        ? Math.min(Theme.heightScale,
                   width / (minVisibleCount * (508 + 39) - 39 + (100 + sideMargin) * 2))
        : Theme.heightScale

    property int itemWidth: Math.ceil(508 * sizeScale)
    property int itemHeight: Math.ceil(328 * sizeScale)
    property int itemSpacing: Math.ceil(39 * sizeScale)
    property int itemTop: Math.ceil(249 * Theme.heightScale)
    property int arrowWidth: Math.ceil(100 * sizeScale)
    property int arrowHeight: Math.ceil(280 * sizeScale)

    readonly property int itemStep: itemWidth + itemSpacing

    // How many whole cards fit between the arrows (at least one).
    property int visibleCount: Math.max(1, Math.floor((width - arrowWidth * 2 + itemSpacing) / itemStep))

    property bool showRight: false
    property bool showLeft: false

    // Index of the first visible card; contentX animates towards it.
    property int leftIndex: 0

    // Cards don't take hover selection while sliding: a card passing under the mouse
    // would be selected and page the carousel back to it.
    readonly property bool isPaging: paginateAnimSeq.running

    function updateArrows() {
        showLeft = leftIndex > 0;
        showRight = leftIndex + visibleCount < itemsRepeater.count;
    }

    function scrollTo(newLeftIndex) {
        var lastLeftIndex = Math.max(0, itemsRepeater.count - visibleCount);

        newLeftIndex = Math.max(0, Math.min(lastLeftIndex, newLeftIndex));

        if (newLeftIndex === leftIndex) {
            return;
        }

        leftIndex = newLeftIndex;

        paginateAnimSeq.stop();
        paginateAnim.from = itemsList.contentX;
        paginateAnim.to = leftIndex * itemStep;
        paginateAnimSeq.start();

        updateArrows();
    }

    // Back to the first page, e.g. after the model was replaced.
    function reset() {
        paginateAnimSeq.stop();
        leftIndex = 0;
        itemsList.contentX = 0;
        updateArrows();
    }

    /**
    *   Scrolls one page left (-1) or right (1).
    */
    function changePagination(type) {
        scrollTo(leftIndex + type * visibleCount);
    }

    /**
    *   Scrolls by pages until the card at `index` is visible.
    */
    function ensureVisible(index) {
        if (index < leftIndex) {
            scrollTo(index - visibleCount + 1);
        } else if (index >= leftIndex + visibleCount) {
            scrollTo(index);
        }
    }

    onVisibleCountChanged: {
        scrollTo(leftIndex);
        updateArrows();
    }

    // Keeps the mouse position current while the mouse is between or around the
    // cards, so a card scrolling under a resting cursor isn't mistaken for the mouse
    // moving onto it (utils.qml, selectElementOnHover).
    MouseArea {
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        acceptedButtons: Qt.NoButton

        onPositionChanged: BlackMesaUtils.noteMousePosition(mapToItem(null, mouse.x, mouse.y))
    }

    // Mouse wheel: one card per notch, down / right moving forward. It sits over the
    // cards but only takes the wheel: hover and clicks reach them.
    MouseArea {
        anchors.fill: parent
        z: 1
        acceptedButtons: Qt.NoButton

        onWheel: {
            var delta = wheel.angleDelta.y !== 0 ? -wheel.angleDelta.y : wheel.angleDelta.x;
            var notches = delta / 120;

            // High-resolution wheels report less than a notch per event.
            if (notches !== 0 && Math.abs(notches) < 1) {
                notches = notches > 0 ? 1 : -1;
            }

            scrollTo(leftIndex + Math.round(notches));
        }
    }

    CarouselButton {
        enabled: showLeft
        opacity: showLeft ? 1.0 : 0.0
        direction: "left"

        width: arrowWidth
        height: arrowHeight
        anchors.right: mask.left
        anchors.top: mask.top

        onClicked: changePagination(-1)

        Behavior on opacity {
            NumberAnimation { duration: 150 }
        }
    }

    Item { id: mask
        anchors.horizontalCenter: parent.horizontalCenter
        y: itemTop
        width: visibleCount * itemStep - itemSpacing
        height: itemHeight

        Flickable { id: itemsList
            anchors.fill: parent

            clip: true
            interactive: false

            contentWidth: itemsRow.width
            contentHeight: height

            Row { id: itemsRow
                spacing: itemSpacing

                Repeater { id: itemsRepeater
                    model: carousel.levels
                    delegate: itemComponent

                    onItemAdded: {
                        item.sizeScale = Qt.binding(function () { return carousel.sizeScale; });
                        item.carousel = carousel;
                    }

                    onCountChanged: {
                        carousel.scrollTo(carousel.leftIndex);
                        carousel.updateArrows();
                    }
                }
            }

            Component.onCompleted: carousel.updateArrows()
        }

        SequentialAnimation { id: paginateAnimSeq
            NumberAnimation { id: paginateAnim
                target: itemsList
                property: "contentX"
                duration: 150  // the lower is this number, the faster will be the carousel translation animation
                easing.type: Easing.InOutQuint
            }
        }
    }

    CarouselButton {
        enabled: showRight
        opacity: showRight ? 1.0 : 0.0
        direction: "right"

        width: arrowWidth
        height: arrowHeight
        anchors.left: mask.right
        anchors.top: mask.top

        onClicked: changePagination(1)

        Behavior on opacity {
            NumberAnimation { duration: 150 }
        }
    }
}
