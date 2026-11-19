import QtQuick 2.9
import CrowbarCollective 1.0

// Everything that moves a list, so one animation drives it: the mouse wheel, scrolling
// the selection into view and key scrolling. One per list:
//
//     ListScroller { id: scroller; flickable: myList }
//
//     onSelectedChanged: if (selected) scroller.ensureVisible(row)
//
// It sits over the list but only takes the wheel: hover and clicks reach the rows.
// Flickable's own wheel handling starts a short flick per notch that never speeds up,
// so a fast spin crawled; here every notch moves a fixed step and they add up.
MouseArea { id: control
    property Flickable flickable: null

    // Distance per wheel notch, about what one notch flicked before.
    property real step: Math.ceil(120 * Theme.heightScale)

    readonly property alias scrolling: scrollAnimation.running

    // The contentY range the list can scroll through.
    readonly property real minContentY: flickable ? flickable.originY - flickable.topMargin : 0
    readonly property real maxContentY: flickable
        ? Math.max(minContentY, flickable.originY + flickable.contentHeight + flickable.bottomMargin - flickable.height)
        : 0

    parent: flickable
    anchors.fill: parent
    z: 1
    acceptedButtons: Qt.NoButton

    // Where the list is heading: successive scrolls add to this, not to where the
    // list happens to be mid-animation. A function: NumberAnimation.to has no change
    // signal to bind to.
    function destination() {
        return scrollAnimation.running ? scrollAnimation.to : flickable.contentY;
    }

    function scrollTo(y) {
        const to = Math.max(minContentY, Math.min(maxContentY, y));

        if (to === destination()) {
            return;
        }

        flickable.cancelFlick();
        scrollAnimation.stop();
        scrollAnimation.from = flickable.contentY;
        scrollAnimation.to = to;
        scrollAnimation.start();
    }

    function scrollBy(delta) {
        scrollTo(destination() + delta);
    }

    // Hover selection doesn't scroll a list that is already moving: that would stop
    // a wheel spin dead whenever the cursor twitched onto a row.
    function followsSelection() {
        return !(BlackMesaUtils.isHoverSelection && (scrolling || flickable.moving));
    }

    // Scrolls just far enough to show an item inside the list.
    function ensureVisible(item) {
        if (!followsSelection()) {
            return;
        }

        const itemTop = item.mapToItem(flickable.contentItem, 0, 0).y;
        const itemBottom = itemTop + item.height;
        const viewTop = destination();

        if (itemTop < viewTop) {
            scrollTo(itemTop);
        } else if (itemBottom > viewTop + flickable.height) {
            scrollTo(itemBottom - flickable.height);
        }
    }

    // ListView row by index, including rows it has not built yet: it only estimates
    // where those are, so positionViewAtIndex finds the target first.
    function ensureIndexVisible(index, mode) {
        if (!followsSelection()) {
            return;
        }

        scrollAnimation.stop();

        const from = flickable.contentY;
        flickable.positionViewAtIndex(index, mode === undefined ? ListView.Contain : mode);
        const to = flickable.contentY;

        flickable.contentY = from;
        scrollTo(to);
    }

    onWheel: {
        var notches = wheel.angleDelta.y / 120;

        // High-resolution wheels report less than a notch per event.
        if (notches !== 0 && Math.abs(notches) < 1) {
            notches = notches > 0 ? 1 : -1;
        }

        scrollBy(-notches * step);
    }

    NumberAnimation { id: scrollAnimation
        target: control.flickable
        property: "contentY"
        duration: 180
        easing.type: Easing.OutCubic
    }
}
