import QtQuick 2.9
import CrowbarCollective 1.0

Item {
    id: loadingPanel
    property bool showDetails: true
    property real loadPercent: 0
    property string levelName: ""
    property string statusText: ""
    property string downloadFile: ""
    property real downloadPercent: 0
    property int quoteIndex: -1
    readonly property real margin: Math.ceil(32 * Theme.widthScale)
    readonly property var quotes: L10n.loadingTips()

    function nextTip() {
        if (!quotes.length) return;
        quoteIndex = quoteIndex < 0 ? Math.floor(Math.random() * quotes.length)
            : quotes.length === 1 ? 0
            : (quoteIndex + 1 + Math.floor(Math.random() * (quotes.length - 1))) % quotes.length;
    }

    Timer {
        id: tipTimer
        interval: 2590
        repeat: true
        running: loadingPanel.showDetails && loadingPanel.visible && loadingPanel.quotes.length > 0
        triggeredOnStart: true
        onTriggered: loadingPanel.nextTip()
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: "#d0000000" }
        }
    }

    Text {
        id: quoteText
        objectName: "ui:loading:tip"
        visible: showDetails && quotes.length > 0
        anchors.left: parent.left
        anchors.leftMargin: loadingPanel.margin
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.ceil(28 * Theme.heightScale)
        width: Math.max(0, parent.width * 0.43 - loadingPanel.margin * 2)
        text: quoteIndex >= 0 ? quotes[quoteIndex] : ""
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        font.family: Theme.fonts.light
        font.pixelSize: Math.ceil(22 * Theme.heightScale)
        color: Theme.colors.buttonText

        MouseArea {
            objectName: "ui:loading:next-tip"
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: { loadingPanel.nextTip(); tipTimer.restart(); }
        }
    }

    Text {
        id: chapterText
        visible: showDetails && levelName !== ""
        anchors.left: progressBar.left
        anchors.right: progressBar.right
        anchors.bottom: progressBar.top
        anchors.bottomMargin: Math.ceil(20 * Theme.heightScale)
        text: levelName
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignRight
        font.family: Theme.fonts.regular
        font.pixelSize: Math.ceil(38 * Theme.heightScale)
        color: Theme.colors.buttonText
    }

    // The old HCADR bar, including its grey track, is also present during startup.
    Item {
        id: progressBar
        objectName: "ui:loading:progress"
        anchors.right: parent.right
        anchors.rightMargin: loadingPanel.margin
        anchors.bottom: statusRow.top
        anchors.bottomMargin: Math.ceil(18 * Theme.heightScale)
        width: Math.min(Math.ceil(1000 * Theme.widthScale), parent.width * 0.55 - loadingPanel.margin)
        height: Math.ceil(16 * Theme.heightScale)
        Rectangle { anchors.fill: parent; color: Theme.colors.dimmedText }
        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, loadPercent))
            height: parent.height
            color: Theme.colors.highlight
        }
        Rectangle {
            visible: downloadFile !== ""
            anchors.bottom: parent.top
            anchors.bottomMargin: Math.max(2, Math.ceil(3 * Theme.heightScale))
            width: parent.width * downloadPercent
            height: Math.max(2, Math.ceil(4 * Theme.heightScale))
            color: Theme.colors.buttonText
        }
    }

    Row {
        id: statusRow
        anchors.right: parent.right
        anchors.rightMargin: loadingPanel.margin
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.ceil(25 * Theme.heightScale)
        spacing: Math.ceil(14 * Theme.heightScale)

        Text {
            objectName: "ui:loading:status"
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, progressBar.width - percentText.width - spinner.width - statusRow.spacing * 2)
            elide: Text.ElideMiddle
            text: (showDetails && downloadFile !== "" ? downloadFile
                : showDetails && statusText !== "" ? statusText : L10n.strings.loading.loadingLevel).replace(/[.…]+$/, "")
            textFormat: Text.PlainText
            font.family: Theme.fonts.bold
            font.pixelSize: Math.ceil(24 * Theme.heightScale)
            font.capitalization: Font.AllUppercase
            color: Theme.colors.buttonText
        }

        Text {
            id: percentText
            objectName: "ui:loading:percent"
            anchors.verticalCenter: parent.verticalCenter
            visible: showDetails
            text: Math.floor((downloadFile !== "" ? downloadPercent : loadPercent) * 100) + "%"
            font.family: Theme.fonts.regular
            font.pixelSize: Math.ceil(24 * Theme.heightScale)
            color: Theme.colors.buttonText
        }

        Spinner {
            id: spinner
            anchors.verticalCenter: parent.verticalCenter
            size: Math.ceil(44 * Theme.heightScale)
            color: Theme.colors.buttonText
        }
    }
}
