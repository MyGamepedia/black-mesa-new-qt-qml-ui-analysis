import QtQuick 2.9
import CrowbarCollective 1.0

// Installed games other than the one running: Black Mesa itself, any other game folder
// next to bms, and games (total conversions) shipped in Workshop items, one row each. A game is a folder with
// a gameinfo.txt; its "game" and "developer" keys give the row's title and subtitle.
// Switching restarts the engine in the new game (changegame), after a confirmation.
// Row art is the Workshop preview for Workshop games and the menu art for Black Mesa;
// other local games show the placeholder.
RouteView { id: gamesPage

    // A ListModel rather than an array, so arriving previews update the rows in place.
    ListModel { id: gameEntries }

    // The selected game, for the footer's A / Enter hint (component-footer.qml).
    property var selectedGame: null
    property var pendingGame: null

    readonly property bool hasSelectAction: !!selectedGame
    readonly property string selectActionLabel: L10n.strings.menus.switchGame

    function folderName(path) {
        const parts = String(path).split(/[\\\/]/).filter(function (part) { return part.length > 0 });
        return parts.length ? parts[parts.length - 1] : "";
    }

    function workshopPreviews() {
        var previews = {};

        BlackMesaEngine.listWorkshopItems().forEach(function (item) {
            previews[String(item.id)] = item.imageSource;
        });

        return previews;
    }

    function imageSourceFor(game, previews) {
        if (!game.isLocal) {
            return previews[game.workshopId] || "";
        }

        return game.isBlackMesa ? "image://game/ui/themes/default/images/theme-thumbnail.jpg" : "";
    }

    function loadGames() {
        // Older UI libraries don't list games.
        if (typeof BlackMesaEngine.listModEntries !== "function") {
            return;
        }

        const previews = workshopPreviews();

        // The game running now isn't listed: there's nothing to switch to.
        const games = BlackMesaEngine.listModEntries().filter(function (game) {
            return !game.isActive;
        }).map(function (game) {
            console.log(JSON.stringify(game, null, 2));

            return {
                title: game.title || folderName(game.gameDirectory),
                developer: game.developer ? String(game.developer).trim() : "",
                gameDirectory: String(game.gameDirectory),
                workshopId: String(game.workshopId),
                isLocal: !!game.isLocal,
                isBlackMesa: BlackMesaUtils.isBlackMesaGame(game)
            };
        });

        // Black Mesa first, then by title.
        games.sort(function (left, right) {
            if (left.isBlackMesa !== right.isBlackMesa) {
                return left.isBlackMesa ? -1 : 1;
            }

            return left.title.localeCompare(right.title);
        });

        games.forEach(function (game) {
            game.imageSource = imageSourceFor(game, previews);
            gameEntries.append(game);
        });

        selectedGame = gameEntries.count ? gameEntries.get(0) : null;

        for (var i = 0; i < gameEntries.count; ++i) {
            var entry = gameEntries.get(i);

            if (!entry.isLocal && entry.imageSource === "") {
                imagePollTimer.start();
                break;
            }
        }
    }

    function requestSwitch(game) {
        pendingGame = game;
        switchAlert.messageText = L10n.strings.menus.switchGameMessage.arg(game.title);
        switchAlert.show();
    }

    function switchGame() {
        if (!pendingGame) {
            return;
        }

        // Forward slashes and quotes, so the path is one argument with nothing to unescape.
        const path = pendingGame.gameDirectory.replace(/\\/g, "/");
        BlackMesaEngine.executeClientCommandUnrestricted("changegame \"" + path + "\"");
    }

    Component.onCompleted: loadGames()

    // Asks again while Workshop previews are still downloading, then gives up.
    Timer { id: imagePollTimer
        property int attemptsLeft: 15

        interval: 1000
        repeat: true

        onTriggered: {
            const previews = gamesPage.workshopPreviews();
            var isWaiting = false;

            for (var i = 0; i < gameEntries.count; ++i) {
                var entry = gameEntries.get(i);

                if (entry.isLocal || entry.imageSource !== "") {
                    continue;
                }

                var imageSource = previews[entry.workshopId] || "";

                if (imageSource !== "") {
                    gameEntries.setProperty(i, "imageSource", imageSource);
                } else {
                    isWaiting = true;
                }
            }

            if (!isWaiting || --attemptsLeft <= 0) {
                stop();
            }
        }
    }

    AddonList { id: addonList
        model: gameEntries

        delegate: AddonRow { id: addonRow
            title: model.title
            subtitle: model.developer.length > 0 ? L10n.strings.menus.byAuthor.arg(model.developer) : ""
            imageSource: model.imageSource

            onActivated: gamesPage.requestSwitch(gameEntries.get(index))

            onSelectedChanged: {
                if (selected) {
                    gamesPage.selectedGame = gameEntries.get(index);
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

    Alert { id: switchAlert
        titleText: L10n.strings.menus.switchGame

        actions: [
            AlertAction {
                role: "accept"
                text: L10n.strings.menus.switchGame
                onTriggered: {
                    switchAlert.hide();
                    gamesPage.switchGame();
                }
            },
            AlertAction {
                role: "cancel"
                text: L10n.strings.buttons.cancel
                onTriggered: {
                    gamesPage.pendingGame = null;
                    switchAlert.hide();
                }
            }
        ]
    }
}
