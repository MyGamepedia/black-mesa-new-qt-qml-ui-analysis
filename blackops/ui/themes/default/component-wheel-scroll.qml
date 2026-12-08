import QtQuick 2.9
import CrowbarCollective 1.0

// Mouse wheel scrolling for a list: every notch moves the list a fixed distance, so a
// fast spin scrolls fast. Flickable's own wheel handling starts a short flick per notch
// that never speeds up, so the list crawled however fast the wheel turned.
//
//     WheelScroll { flickable: myList }
//
// It sits over the list but only takes the wheel: hover and clicks reach the rows.
MouseArea { id: control
    property Flickable flickable: null

    // Distance per notch, about what one notch flicked before.
    property real step: Math.ceil(120 * Theme.heightScale)

    readonly property alias scrolling: scrollAnimation.running

    parent: flickable
    anchors.fill: parent
    z: 1
    acceptedButtons: Qt.NoButton

    onScrollingChanged: BlackMesaUtils.wheelScrolling = scrolling

    onWheel: {
        var notches = wheel.angleDelta.y / 120;

        // High-resolution wheels report less than a notch per event.
        if (notches !== 0 && Math.abs(notches) < 1) {
            notches = notches > 0 ? 1 : -1;
        }

        // The same bounds as the scrollbar (component-scrollbar-vertical.qml).
        const extent = flickable.contentHeight + flickable.topMargin + flickable.bottomMargin;
        const top = flickable.originY - flickable.topMargin;
        const bottom = Math.max(top, top + extent - flickable.height);

        // Successive notches add to where the list is heading, not where it is now.
        const from = scrollAnimation.running ? scrollAnimation.to : flickable.contentY;
        const to = Math.max(top, Math.min(bottom, from - notches * step));

        if (to === from) {
            return;
        }

        flickable.cancelFlick();
        scrollAnimation.stop();
        scrollAnimation.from = flickable.contentY;
        scrollAnimation.to = to;
        scrollAnimation.start();
    }

    NumberAnimation { id: scrollAnimation
        target: control.flickable
        property: "contentY"
        duration: 180
        easing.type: Easing.OutCubic
    }
}
