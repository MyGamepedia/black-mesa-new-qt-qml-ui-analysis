pragma Singleton

import QtQuick 2.9
import CrowbarCollective 1.0

Item {
    // special back route that tells the route handler to pop a view
    readonly property Route back: Route {
        name: "back"
        isSectionPage: false
    }

    // empty route that displays nothing
    readonly property Route empty: Route {
        name: "empty"
        path: "empty"
        qmlFile: "routeview-empty.qml"
        isSectionPage: false
    }

    // index route
    readonly property Route index: Route {
        name: "index"
        path: "index"
        qmlFile: "routeview-index.qml"
        isSectionPage: false
    }

    // quit alert
    readonly property Route quit: Route {
        name: "quit"
        path: "quit"
        alert: true
        qmlFile: "routeview-quit.qml"
    }

    // save before quit alert
    readonly property Route savebeforequit: Route {
        name: "savebeforequit"
        path: "savebeforequit"
        alert: true
        qmlFile: "routeview-savebeforequit.qml"
    }

    // leave game / disconnect alert
    readonly property Route disconnect: Route {
        name: "disconnect"
        path: "disconnect"
        alert: true
        qmlFile: "routeview-disconnect.qml"
    }

    // campaign routes
    readonly property Route campaign: Route {
        name: "campaign"
        path: "campaign"
        passthrough: true
        destination: "newgame"
        rank: 1.0
    }

    readonly property Route newgame: Route {
        name: "newgame"
        path: "campaign.newgame"
        qmlFile: "routeview-newgame.qml"
        rank: 1.1
    }

    readonly property Route loadgame: Route {
        name: "loadgame"
        path: "campaign.loadgame"
        qmlFile: "routeview-loadgame.qml"
        rank: 1.2
    }

    readonly property Route savegame: Route {
        name: "savegame"
        path: "campaign.savegame"
        qmlFile: "routeview-savegame.qml"
        rank: 1.3
    }

    // multiplayer routes
    readonly property Route multiplayer: Route {
        name: "multiplayer"
        path: "multiplayer"
        passthrough: true
        destination: "join"
        rank: 2.0
    }

    // Server list tabs: Servers (join), Favorites and Recent.
    readonly property Route join: Route {
        name: "join"
        path: "multiplayer.join"
        qmlFile: "routeview-join.qml"
        rank: 2.1
    }

    readonly property Route favorites: Route {
        name: "favorites"
        path: "multiplayer.favorites"
        qmlFile: "routeview-favorites.qml"
        rank: 2.11
    }

    readonly property Route recent: Route {
        name: "recent"
        path: "multiplayer.recent"
        qmlFile: "routeview-recent.qml"
        rank: 2.12
    }

    readonly property Route host: Route {
        name: "host"
        path: "multiplayer.host"
        qmlFile: "routeview-host.qml"
        rank: 2.2
    }

    readonly property Route character: Route {
        name: "character"
        path: "multiplayer.character"
        qmlFile: "routeview-character.qml"
        rank: 2.3
    }

    // Team choice in a match (or spawn / spectate in deathmatch). The game opens it
    // when the server asks the player to pick a team; the pause menu lists it too.
    readonly property Route team: Route {
        name: "team"
        path: "team"
        qmlFile: "routeview-team.qml"
        rank: 2.4
    }

    // options routes
    readonly property Route options: Route {
        name: "options"
        path: "options"
        passthrough: true
        destination: "game"
        rank: 3.0
    }

    readonly property Route game: Route {
        name: "game"
        path: "options.game"
        qmlFile: "routeview-game.qml"
        rank: 3.1
    }

    readonly property Route input: Route {
        name: "input"
        path: "options.input"
        qmlFile: "routeview-input.qml"
        rank: 3.2
    }

    readonly property Route bindings: Route {
        name: "bindings"
        path: "options.bindings"
        qmlFile: "routeview-bindings.qml"
        rank: 3.3
    }

    readonly property Route video: Route {
        name: "video"
        path: "options.video"
        qmlFile: "routeview-video.qml"
        rank: 3.4
    }

    readonly property Route audio: Route {
        name: "audio"
        path: "options.audio"
        qmlFile: "routeview-audio.qml"
        rank: 3.5
    }

    readonly property Route policy: Route {
        name: "policy"
        path: "options.policy"
        qmlFile: "routeview-policy.qml"
        rank: 3.6
    }

    readonly property Route credits: Route {
        name: "credits"
        path: "options.credits"
        qmlFile: "routeview-credits.qml"
        rank: 3.7
    }

    // achievements routes
    readonly property Route achievements: Route {
        name: "achievements"
        path: "achievements"
        qmlFile: "routeview-achievements.qml"
        rank: 4.0
    }

    // steam workshop routes
    readonly property Route steamworkshop: Route {
        name: "steamworkshop"
        path: "steamworkshop"
        passthrough: true
        destination: "addons"
        rank: 5.0
    }

    readonly property Route addons: Route {
        name: "addons"
        path: "steamworkshop.addons"
        qmlFile: "routeview-addons.qml"
        rank: 5.1
    }

    // Subscribed Workshop items that aren't campaigns.
    readonly property Route subscribed: Route {
        name: "subscribed"
        path: "steamworkshop.subscribed"
        qmlFile: "routeview-subscribed.qml"
        // After DLC: it's the last Add-ons tab.
        rank: 5.25
    }

    // UI themes listed by ui/themes/*.json.
    readonly property Route themes: Route {
        name: "themes"
        path: "steamworkshop.themes"
        qmlFile: "routeview-themes.qml"
        rank: 5.17
    }

    // Installed games (total conversions): folders with a gameinfo.txt next to bms or
    // in Workshop items.
    readonly property Route games: Route {
        name: "games"
        path: "steamworkshop.games"
        qmlFile: "routeview-games.qml"
        // Between Campaigns and Themes, like its tab.
        rank: 5.12
    }

    readonly property Route dlc: Route {
        name: "dlc"
        path: "steamworkshop.dlc"
        qmlFile: "routeview-dlc.qml"
        rank: 5.2
    }

    // Chapters of the add-on picked on the Installed page (BlackMesaUtils.customCampaign).
    readonly property Route customgame: Route {
        name: "customgame"
        path: "steamworkshop.customgame"
        qmlFile: "routeview-customgame.qml"
        rank: 5.3
    }
}
