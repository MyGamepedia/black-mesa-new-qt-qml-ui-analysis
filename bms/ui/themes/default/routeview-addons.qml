import QtQuick 2.9
import CrowbarCollective 1.0

// Installed add-ons: one row per add-on campaign, its artwork beside its title and
// author. An add-on with several chapters opens them on the add-on New Game page
// (routeview-customgame.qml); one with a single chapter starts it right away.
RouteView {
    id: addonsPage

    // Set once when the page is complete, not bound: the list's model read a binding
    // here during creation, which made Qt run the (slow) listing twice.
    property var campaignEntries: []

    Component.onCompleted: {
        campaignEntries = BlackMesaEngine.listCampaignEntries().filter(function (campaign) {
            return !campaign.isOfficial;
        });
    }

    // The selected add-on, for the footer's A / Enter hint (component-footer.qml).
    property var selectedCampaign: campaignEntries.length ? campaignEntries[0] : null

    readonly property string selectActionLabel: selectedCampaign && chaptersOf(selectedCampaign).length > 1
        ? L10n.strings.navigation.select
        : L10n.strings.buttons.startGame

    function chaptersOf(campaign) {
        return campaign.chapters || [];
    }

    function openCampaign(campaign) {
        const chapters = chaptersOf(campaign);

        if (chapters.length > 1) {
            BlackMesaUtils.customCampaign = campaign;
            addonsPage.routeRequest(Routes.customgame.name);
            return;
        }

        // A single chapter starts at once; an add-on without a chapter list may
        // name its map itself.
        const level = chapters.length === 1 ? chapters[0] : campaign;

        if (level.levelName) {
            addonsPage.loadMapRequest(level.levelName, BlackMesaEngine.getLocalizedString(level.title || campaign.title));
        }
    }

    Text {
        anchors.fill: parent
        anchors.margins: Math.ceil(8 * Theme.heightScale)
        text: BlackMesaEngine.getLocalizedString("#BlackMesaUI_WorkshopList_Empty")
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.capitalization: Font.MixedCase
        font.pixelSize: Math.ceil(20 * Theme.heightScale)
        font.family: Theme.fonts.regular
        fontSizeMode: Text.Fit
        color: Theme.colors.buttonText
        visible: campaignEntries.length === 0
    }

    AddonList { id: addonList
        model: addonsPage.campaignEntries

        delegate: AddonRow { id: addonRow
            readonly property var campaign: modelData
            readonly property string author: campaign.author ? String(campaign.author).trim() : ""

            title: BlackMesaEngine.getLocalizedString(campaign.title)
            subtitle: author.length > 0 ? L10n.strings.menus.byAuthor.arg(author) : ""
            imageSource: campaign.imageSource || ""

            onActivated: addonsPage.openCampaign(campaign)

            onSelectedChanged: {
                if (selected) {
                    addonsPage.selectedCampaign = campaign;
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
