import QtQuick 2.9
import CrowbarCollective 1.0

// Subscribed Workshop items that aren't campaigns (those are on the Campaigns tab), in
// smaller rows than the other Add-ons tabs. Each says whether the engine mounted it; it
// only mounts VPKs, so an item of loose files is "Not Mounted". Selecting one opens its
// Workshop page (Details) in the Steam overlay.
// Row art is the Workshop preview the engine caches at startup; rows show the
// placeholder until it arrives.
RouteView { id: subscribedPage

    property int rowHeight: Math.ceil(96 * Theme.heightScale)

    // The footer's A / Enter hint (component-footer.qml).
    readonly property string selectActionLabel: workshopItems.count ? L10n.strings.menus.details : ""

    // A ListModel rather than an array, so arriving images update the rows in place
    // instead of rebuilding them under the navigation.
    ListModel { id: workshopItems }

    Component.onCompleted: {
        BlackMesaEngine.listWorkshopItems().forEach(function (item) { workshopItems.append(item) })

        for (var i = 0; i < workshopItems.count; ++i) {
            if (workshopItems.get(i).imageSource === "") {
                imagePollTimer.start();
                break;
            }
        }
    }

    // Asks again while previews are still downloading, then gives up.
    Timer { id: imagePollTimer
        property int attemptsLeft: 15

        interval: 1000
        repeat: true

        onTriggered: {
            var isWaiting = false;

            BlackMesaEngine.listWorkshopItems().forEach(function (item) {
                for (var i = 0; i < workshopItems.count; ++i) {
                    var entry = workshopItems.get(i);

                    if (entry.id !== item.id) {
                        continue;
                    }

                    if (item.imageSource !== "" && entry.imageSource !== item.imageSource) {
                        workshopItems.setProperty(i, "imageSource", item.imageSource);
                    }

                    isWaiting = isWaiting || item.imageSource === "";
                }
            });

            if (!isWaiting || --attemptsLeft <= 0) {
                stop();
            }
        }
    }

    Text {
        anchors.fill: parent
        anchors.margins: Math.ceil(8 * Theme.heightScale)
        text: L10n.strings.menus.subscribedEmpty
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.capitalization: Font.MixedCase
        font.pixelSize: Math.ceil(20 * Theme.heightScale)
        font.family: Theme.fonts.regular
        fontSizeMode: Text.Fit
        color: Theme.colors.buttonText
        visible: workshopItems.count === 0
    }

    AddonList { id: addonList
        model: workshopItems
        rowHeight: subscribedPage.rowHeight
        rowSpacing: Math.ceil(12 * Theme.heightScale)
        visibleRows: 5

        delegate: AddonRow { id: addonRow
            // Older UI libraries don't say; count those items as mounted.
            readonly property bool isMounted: model.isMounted !== false

            height: subscribedPage.rowHeight
            thumbnailWidth: Math.ceil(186 * Theme.heightScale)
            textPadding: Math.ceil(20 * Theme.heightScale)

            // Items the game didn't mount are greyed out, back to full while selected so
            // the orange panel stays readable.
            opacity: isMounted || selected ? 1.0 : 0.4

            title: model.title
            subtitle: isMounted ? L10n.strings.menus.mounted : L10n.strings.menus.notMounted
            subtitleColor: isMounted ? Theme.colors.highlight : Theme.colors.buttonText
            imageSource: model.imageSource

            onActivated: BlackMesaEngine.activateSteamOverlayToWebPage("https://steamcommunity.com/sharedfiles/filedetails/?id=" + model.id)

            onSelectedChanged: {
                if (selected) {
                    addonList.ensureVisible(addonRow);
                }
            }
        }
    }

    // The game mounts subscriptions at startup, so one dropped in the overlay stays
    // listed (and loaded) until the next start.
    Text {
        visible: workshopItems.count > 0
        anchors.left: addonList.left
        anchors.right: addonList.right
        anchors.top: addonList.bottom
        anchors.topMargin: Math.ceil(16 * Theme.heightScale)
        text: L10n.strings.menus.unsubscribeNotice
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        font.family: Theme.fonts.regular
        font.pixelSize: Math.ceil(18 * Theme.heightScale)
        color: Theme.colors.buttonText
        opacity: 0.6
    }

    // Page actions on the title's row, placed like the server list's (routeview-join.qml).
    Row { id: actions
        anchors.right: parent.right
        anchors.rightMargin: Math.ceil(134 * Theme.widthScale)
        y: Math.ceil(16 * Theme.heightScale)
        z: 1
        spacing: Math.ceil(30 * Theme.heightScale)

        FooterHint {
            objectName: "ui:btn:action[workshop]"
            anchors.verticalCenter: parent.verticalCenter
            gamepadButton: "X_BUTTON"
            key: "X"
            isControllerUsed: BlackMesaUtils.isControllerUsed
            label: L10n.strings.menus.workshop
            onClicked: BlackMesaEngine.activateSteamOverlayToWebPage("https://steamcommunity.com/app/362890/workshop")
        }
    }
}
