import QtQuick 2.9
import QtQuick.Controls 2.2
import CrowbarCollective 1.0

// The vertical scrollbar for the whole UI: an orange handle on a translucent track.
//
//     VerticalScrollBar { flickable: myList; anchors.right: parent.right }
//     ScrollBar.vertical: VerticalScrollBar {}
//
ScrollBar { id: control
    // Set this for a bar beside a list. An attached bar leaves it null, because the
    // attached property does the syncing itself.
    property Flickable flickable: null

    property int barWidth: Math.ceil(8 * Theme.heightScale)
    property color trackColor: "#33ffffff"

    orientation: Qt.Vertical
    policy: ScrollBar.AlwaysOn
    stepSize: 0.02
    width: barWidth

    // The handle fills the track; the style insets it by default.
    padding: 0

    // A bar over a list owns the wheel; one beside a list leaves it to the list.
    wheelEnabled: !flickable

    // Bindings rather than assignments: with "when" false nothing is ever written, so
    // an attached bar is left entirely to the attached property.
    Binding {
        target: control
        property: "y"
        value: control.flickable ? control.flickable.y : 0
        when: !!control.flickable
    }

    Binding {
        target: control
        property: "height"
        value: control.flickable ? control.flickable.height : 0
        when: !!control.flickable
    }

    Binding {
        target: control
        property: "size"
        value: control.flickable ? control.flickable.visibleArea.heightRatio : 0
        when: !!control.flickable
    }

    // A dragged handle owns the position and drives the list one way only. Binding it
    // both ways is a loop: writing contentY makes a ListView re-estimate contentHeight
    // and originY, landing a new yPosition inside this binding's own evaluation.
    Binding {
        target: control
        property: "position"
        value: control.flickable ? control.flickable.visibleArea.yPosition : 0
        when: !!control.flickable && !control.pressed
    }

    onPositionChanged: {
        if (!flickable || !pressed)
            return;
        // The inverse of yPosition, which measures contentY against the margins and the
        // content origin. Clamped, so an overshooting estimate can't leave the bounds.
        const extent = flickable.contentHeight + flickable.topMargin + flickable.bottomMargin;
        const top = flickable.originY - flickable.topMargin;
        const bottom = Math.max(top, top + extent - flickable.height);
        flickable.contentY = Math.max(top, Math.min(bottom, top + position * extent));
    }

    background: Rectangle {
        color: control.trackColor
    }

    contentItem: Rectangle {
        implicitWidth: control.barWidth
        implicitHeight: control.barWidth
        color: Theme.colors.highlight
    }
}
