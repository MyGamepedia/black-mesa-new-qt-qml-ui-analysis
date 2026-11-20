import QtQuick 2.9
import CrowbarCollective 1.0

RouteView {
    id: subscribedPage

    function refreshItems() {
        var items = BlackMesaEngine.listWorkshopItems() || [];
        var waiting = false;
        items.forEach(function (item) {
            var entryIndex = -1;
            for (var i = 0; i < workshopItems.count; ++i) {
                if (workshopItems.get(i).workshopId === String(item.id)) {
                    entryIndex = i;
                    break;
                }
            }
            var entry = {
                workshopId: String(item.id),
                title: item.title || "",
                imageSource: item.imageSource || "image://game/ui/themes/default/images/newsavethumbnail.png",
                isMounted: item.isMounted !== false
            };
            if (entryIndex < 0) workshopItems.append(entry);
            else workshopItems.set(entryIndex, entry);
            waiting = waiting || !item.imageSource;
        });
        return waiting;
    }

    Component.onCompleted: if (refreshItems()) imagePollTimer.start()

    Timer {
        id: imagePollTimer
        interval: 1000
        repeat: true
        property int attemptsLeft: 15
        onTriggered: if (!subscribedPage.refreshItems() || --attemptsLeft <= 0) stop()
    }

    Text {
        anchors.centerIn: parent
        visible: workshopItems.count === 0
        text: L10n.strings.menus.subscribedEmpty
        font.family: Theme.fonts.regular
        font.pixelSize: Math.ceil(24 * Theme.heightScale)
        color: Theme.colors.buttonText
    }

    Carousel {
        id: subscriptions
        objectName: "ui:workshop:carousel"
        levels: ListModel { id: workshopItems }
        itemComponent: CarouselItem {
            thumbnailUrl: model.imageSource
            buttonText: L10n.strings.menus.details
            opacity: model.isMounted ? 1 : 0.55
            onSelected: BlackMesaEngine.activateSteamOverlayToWebPage(
                "https://steamcommunity.com/sharedfiles/filedetails/?id=" + model.workshopId)
            onSelectedWithDoubleClick: selected()

            textComponent: Column {
                width: Math.ceil(380 * Theme.widthScale)
                spacing: Math.ceil(6 * Theme.heightScale)
                Text {
                    width: parent.width
                    text: model.title
                    textFormat: Text.PlainText
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap
                    elide: Text.ElideRight
                    font.family: Theme.fonts.regular
                    font.pixelSize: Math.ceil(24 * Theme.widthScale)
                    color: Theme.colors.headerText
                }
                Text {
                    text: model.isMounted ? L10n.strings.menus.mounted : L10n.strings.menus.notMounted
                    font.family: Theme.fonts.light
                    font.pixelSize: Math.ceil(18 * Theme.heightScale)
                    color: model.isMounted ? Theme.colors.highlight : Theme.colors.dimmedText
                }
            }
        }
    }

    Text {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Math.ceil(24 * Theme.heightScale)
        visible: workshopItems.count > 0
        text: L10n.strings.menus.unsubscribeNotice
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignHCenter
        font.family: Theme.fonts.light
        font.pixelSize: Math.ceil(18 * Theme.heightScale)
        color: Theme.colors.dimmedText
    }
}
