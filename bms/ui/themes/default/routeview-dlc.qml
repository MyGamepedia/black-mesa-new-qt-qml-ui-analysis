import QtQuick 2.9
import CrowbarCollective 1.0

// DLC the player owns, as Steam lists it, in rows like the Installed add-ons.
// Selecting one opens its store page. Row art is ui/campaign/images/dlc/<appId>.png
// when shipped, otherwise the store image the game downloads on first view; rows show
// the placeholder until it arrives.
RouteView { id: dlcPage

    // The footer's A / Enter hint (component-footer.qml).
    readonly property string selectActionLabel: dlcEntries.count ? L10n.strings.dlc.storePage : ""

    // A ListModel rather than an array, so arriving images update the rows in place
    // instead of rebuilding them under the navigation.
    ListModel { id: dlcEntries }

    Component.onCompleted: {
        BlackMesaEngine.listDlcEntries()
            .filter(function (dlc) { return dlc.isOwned })
            .sort(function (left, right) { return left.name.localeCompare(right.name) })
            .forEach(function (dlc) { dlcEntries.append(dlc) })

        for (var i = 0; i < dlcEntries.count; ++i) {
            if (dlcEntries.get(i).imageSource === "") {
                imagePollTimer.start();
                break;
            }
        }
    }

    // Asks again while images are still downloading, then gives up.
    Timer { id: imagePollTimer
        property int attemptsLeft: 15

        interval: 1000
        repeat: true

        onTriggered: {
            var isWaiting = false;

            BlackMesaEngine.listDlcEntries().forEach(function (dlc) {
                for (var i = 0; i < dlcEntries.count; ++i) {
                    var entry = dlcEntries.get(i);

                    if (entry.appId !== dlc.appId) {
                        continue;
                    }

                    if (dlc.imageSource !== "" && entry.imageSource !== dlc.imageSource) {
                        dlcEntries.setProperty(i, "imageSource", dlc.imageSource);
                    }

                    isWaiting = isWaiting || dlc.imageSource === "";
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
        text: L10n.strings.dlc.empty
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.capitalization: Font.MixedCase
        font.pixelSize: Math.ceil(20 * Theme.heightScale)
        font.family: Theme.fonts.regular
        fontSizeMode: Text.Fit
        color: Theme.colors.buttonText
        visible: dlcEntries.count === 0
    }

    AddonList { id: addonList
        model: dlcEntries

        delegate: AddonRow { id: addonRow
            title: model.name
            subtitle: model.isInstalled ? L10n.strings.dlc.installed : L10n.strings.dlc.notInstalled
            imageSource: model.imageSource

            onActivated: BlackMesaEngine.activateSteamOverlayToWebPage("https://store.steampowered.com/app/" + model.appId)

            onSelectedChanged: {
                if (selected) {
                    addonList.ensureVisible(addonRow);
                }
            }
        }
    }

    // Page actions on the title's row, placed like the server list's (routeview-join.qml).
    Row { id: actions
        anchors.right: parent.right
        anchors.rightMargin: Math.ceil(134 * Theme.widthScale)
        y: Math.ceil(16 * Theme.heightScale)
        z: 1
        spacing: Math.ceil(30 * Theme.heightScale)

        FooterHint {
            objectName: "ui:btn:action[dlcstore]"
            anchors.verticalCenter: parent.verticalCenter
            gamepadButton: "X_BUTTON"
            key: "X"
            isControllerUsed: BlackMesaUtils.isControllerUsed
            label: L10n.strings.dlc.browseDlc
            onClicked: BlackMesaEngine.activateSteamOverlayToWebPage("https://store.steampowered.com/dlc/362890/")
        }
    }
}
