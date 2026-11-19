import QtQuick 2.9
import CrowbarCollective 1.0

// Page title shown at the top of every page except the main menu: an orange title
// with a bar in front of it and, where the section has several pages, its tabs on
// the same row. Campaign pages (New / Load / Save Game) have no tabs; their title is
// the page name. Sections themselves are reached from the main menu
// (routeview-index.qml).
Item { id: header
    height: parent.height
    width: parent.width

    signal routeRequest(string routeName)

    property Route currentRoute
    property bool hide: true
    property bool suppressAnimations: false
    property bool isInGame: false

    property int titleFontSize: Math.ceil(44 * Theme.heightScale)
    property int titleBarWidth: Math.ceil(11 * Theme.heightScale)
    property int titleBarHeight: Math.ceil(85 * Theme.heightScale)
    property int titleSpacing: Math.ceil(34 * Theme.heightScale)
    property int headerMargin: Math.ceil(134 * Theme.widthScale)

    // Top of the title bar. The title reaches below the header strip into the page
    // area (which starts at 128), so pages keep their content below ~230.
    property int titleTop: Math.ceil(120 * Theme.heightScale)
    property int tabsSpacing: Math.ceil(26 * Theme.heightScale)
    property int tabsTopMargin: Math.ceil(10 * Theme.heightScale)

    readonly property string section: currentRoute ? currentRoute.path.split('.')[0] : ""
    readonly property bool hasTabs: tabsList.model !== null

    // New Custom Game names the add-on under its title.
    readonly property bool isCustomGamePage: !!currentRoute && currentRoute.name === Routes.customgame.name
    readonly property string subtitle: isCustomGamePage && BlackMesaUtils.customCampaign
        ? BlackMesaEngine.getLocalizedString(BlackMesaUtils.customCampaign.title)
        : ""

    function setState() {
        state = !hide && !!currentRoute && currentRoute.isSectionPage ? "visible" : "hidden";
    }

    onHideChanged: setState()

    onCurrentRouteChanged: setState()

    state: "hidden"

    states: [
        State {
            name: "visible"
            PropertyChanges { target: sectionBar; y: 0; opacity: 1.0 }
        },
        State {
            name: "hidden"
            PropertyChanges { target: sectionBar; y: -titleBarHeight; opacity: 0.0 }
        }
    ]

    transitions: [
        Transition {
            enabled: !suppressAnimations

            NumberAnimation {
                target: sectionBar
                properties: "y,opacity"
                duration: 250
                easing.type: Easing.OutQuint
            }
        }
    ]

    // --------------------------------
    // Section tab models
    // --------------------------------
    ListModel { id: optionsNavModel
        Component.onCompleted: {
            var labels = L10n.strings.menus;

            append({ label: labels.game, routeName: "game", isEnabled: true });
            append({ label: labels.input, routeName: "input", isEnabled: true });
            append({ label: labels.bindings, routeName: "bindings", isEnabled: true });
            append({ label: labels.video, routeName: "video", isEnabled: true });
            append({ label: labels.audio, routeName: "audio", isEnabled: true });
            append({ label: labels.privacy, routeName: "policy", isEnabled: true });
            append({ label: labels.credits, routeName: "credits", isEnabled: true })
        }
    }

    // The server lists; the host and character pages of the section have no tabs.
    ListModel { id: multiplayerNavModel
        Component.onCompleted: {
            var labels = L10n.strings.multiplayer;
            // this one is needed for correct host settings load
            BlackMesaEngine.executeClientCommandUnrestricted("exec server.cfg;");

            append({ label: labels.tabServers, routeName: "join", isEnabled: true });
            append({ label: labels.tabFavorites, routeName: "favorites", isEnabled: true });
            append({ label: labels.tabRecent, routeName: "recent", isEnabled: true });
        }
    }

    readonly property bool isServerListPage: !!currentRoute
        && (currentRoute.name === Routes.join.name || currentRoute.name === Routes.favorites.name
            || currentRoute.name === Routes.recent.name)

    // Games only shows when a game besides Black Mesa is installed.
    ListModel { id: workshopNavModel
        Component.onCompleted: header.rebuildWorkshopTabs()
    }

    function rebuildWorkshopTabs() {
        var labels = L10n.strings.menus;

        workshopNavModel.clear();

        workshopNavModel.append({ label: labels.campaigns, routeName: "addons", isEnabled: true });

        if (BlackMesaUtils.hasCustomGames) {
            workshopNavModel.append({ label: labels.games, routeName: "games", isEnabled: true });
        }

        workshopNavModel.append({ label: labels.themes, routeName: "themes", isEnabled: true });
        workshopNavModel.append({ label: labels.dlc, routeName: "dlc", isEnabled: true });
        workshopNavModel.append({ label: labels.subscribed, routeName: "subscribed", isEnabled: true });
    }

    Connections {
        target: BlackMesaUtils
        onHasCustomGamesChanged: header.rebuildWorkshopTabs()
    }

    // --------------------------------
    Item { id: sectionBar
        width: parent.width
        height: parent.height
        y: -titleBarHeight
        opacity: 0.0

        Rectangle { id: titleBar
            x: headerMargin
            y: titleTop
            width: titleBarWidth
            height: titleBarHeight
            color: Theme.colors.highlight
        }

        Column {
            anchors.left: titleBar.right
            anchors.leftMargin: titleSpacing
            anchors.verticalCenter: titleBar.verticalCenter
            // The title's line box has room for descenders the capitals don't use, which
            // leaves the subtitle (add-on New Game) looking detached.
            spacing: -Math.ceil(8 * Theme.heightScale)

            Text { id: titleText
                text: {
                    var labels = L10n.strings.menus;

                    switch (header.section) {
                        // Campaign pages are titled by the page itself.
                        case "campaign": return currentRoute && labels[currentRoute.name] ? labels[currentRoute.name] : labels.campaign;
                        // The host and character pages have their own titles.
                        case "multiplayer":
                            if (currentRoute && currentRoute.name === Routes.host.name) {
                                return BlackMesaEngine.getLocalizedString("#QTUI_Multiplayer_HostGame");
                            }
                            return currentRoute && currentRoute.name === Routes.character.name
                                ? L10n.strings.multiplayer.character
                                : labels.multiplayer;
                        // The team page is titled by the game mode.
                        case "team": return BlackMesaUtils.isTeamplay()
                            ? L10n.strings.multiplayer.modeTeamDeathmatch
                            : L10n.strings.multiplayer.modeDeathmatch;
                        case "options": return labels.options;
                        case "achievements": return labels.achievements;
                        case "steamworkshop": return header.isCustomGamePage ? labels.newgame : labels.addons;
                        default: return "";
                    }
                }
                font.family: Theme.fonts.bold
                font.bold: true
                font.pixelSize: titleFontSize
                font.capitalization: Font.AllUppercase
                color: Theme.colors.highlight
            }

            Text {
                visible: header.subtitle !== ""
                text: header.subtitle
                textFormat: Text.PlainText
                font.family: Theme.fonts.bold
                font.bold: true
                font.pixelSize: Math.ceil(24 * Theme.heightScale)
                font.capitalization: Font.AllUppercase
                color: Theme.colors.buttonText
            }
        }

        // Section tabs, centred below the title. LB / RB (A / D on a keyboard) step
        // through them; the glyphs either side say so.
        Row { id: tabsList
            property var model: {
                switch (header.section) {
                    case "options": return optionsNavModel;
                    case "steamworkshop": return header.isCustomGamePage ? null : workshopNavModel;
                    case "multiplayer": return header.isServerListPage ? multiplayerNavModel : null;
                    default: return null;
                }
            }

            visible: header.hasTabs
            anchors.horizontalCenter: parent.horizontalCenter
            y: titleBar.y + titleBar.height + tabsTopMargin
            spacing: tabsSpacing

            ButtonGlyph {
                anchors.verticalCenter: parent.verticalCenter
                size: Math.ceil(40 * Theme.heightScale)
                isControllerUsed: BlackMesaUtils.isControllerUsed
                gamepadButton: "L_SHOULDER"
                key: "A"
            }

            Repeater {
                model: tabsList.model

                delegate: NavTab {
                    readonly property string type: "sub"
                    readonly property string actionRoute: routeName
                    objectName: "ui:tab"
                    anchors.verticalCenter: parent.verticalCenter
                    disabled: !isEnabled
                    text: label
                    selected: currentRoute && currentRoute.path.split('.')[1] === routeName
                    onClicked: header.routeRequest(routeName)
                }
            }

            ButtonGlyph {
                anchors.verticalCenter: parent.verticalCenter
                size: Math.ceil(40 * Theme.heightScale)
                isControllerUsed: BlackMesaUtils.isControllerUsed
                gamepadButton: "R_SHOULDER"
                key: "D"
            }
        }
    }
}
