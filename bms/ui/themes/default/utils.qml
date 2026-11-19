pragma Singleton

import QtQuick 2.9
import CrowbarCollective 1.0

QtObject {
    property var globalTimer: Timer {}

    // Used when user open console
    property bool disableUINavigation: false;

    // true while the player navigates with a controller; drives the button glyphs.
    // Kept here so components created later (e.g. a new page) show the right glyphs.
    property bool isControllerUsed: false
    property var navigationSourceWatcher: Connections {
        target: BlackMesaEngine
        onNavigationSourceChanged: function(type) {
            if (type === 1) {
                updateControllerType();
            }

            isControllerUsed = type === 1;
        }

        // The engine signals the input source before it refreshes controllerType,
        // so the handler above sees the previous pad; pick up the new one here.
        onControllerTypeChanged: updateControllerType()
    }

    // Which controller's glyphs to show (Steam Input); checked on every controller
    // input, so switching pads updates the hints. Older BlackMesaUI builds lack the call.
    function updateControllerType() {
        Prompts.controllerType = BlackMesaEngine.controllerType;
    }

    // On a Steam Deck the built-in controls are the likely input, so start with
    // controller hints; the first keyboard key switches back.
    Component.onCompleted: {
        updateControllerType();

        if (Prompts.controllerType === "steamdeck") {
            isControllerUsed = true;
        }

        // The game sends the team state when it changes; ask for it now, as the UI
        // has just started (or reloaded) and missed the last one.
        sendMessage({ id: "teamStateRequested" });
        sendMessage({ id: "favoriteServersRequested" });
    }

    // Delay function implementation ( Qt does not have own setTimeout func like in Javascript )
    function setTimeout(cb, delay) {
        globalTimer.interval = delay;
        globalTimer.repeat = false;
        globalTimer.triggered.connect(cb);
        globalTimer.triggered.connect(function release () {
            globalTimer.triggered.disconnect(cb); // This is important
            globalTimer.triggered.disconnect(release); // This is important as well
        });
        globalTimer.start();
    }
    // ----------------------------
    // Saved games
    // ----------------------------
    function getSaveGames() {
        var data = (BlackMesaEngine.listSaveEntries() || []).sort(function (a, b) {
                return new Date(b.dateCreated) - new Date(a.dateCreated);
            }).map(function (save) {
                var type = "manual",
                    match = save.name.match(/^(autosave|quick)\d*$/);

                if (match) {
                    type = match[1];
                }

                return {
                    savename: save.name,
                    map: save.map,
                    chapter: Number((save.chapter.match(/Chapter(\d+)?/m) || [])[1] || "-1"),
                    chapterName: _saveChapterName(save),
                    type: type,
                    dateCreated: new Date(save.dateCreated),
                    thumbnail: save.thumbnailUrl
                };
            });

        return data;
    }

    // Black Mesa's chapters have menu names of their own; other games' saves take the
    // title of the campaign chapter their map is in (campaigns/*.json).
    function _saveChapterName(save) {
        if (save.chapter.indexOf("#bms_") === 0) {
            return L10n.getString(save.chapter.replace("#bms_", "#QTUI_Maps_"));
        }

        const chapter = chapterOfMap(save.map);

        return L10n.getString(chapter && chapter.title ? chapter.title : save.chapter);
    }

    function saveGame(filename, callback) {
        var lastManualSave,
            saveNumber,
            padding = "";

        if (typeof filename !== "string" || !filename.length) {
            lastManualSave = getSaveGames().find(function (save) {
                return save.savename.indexOf("bms-") === 0;
            });

            saveNumber = 0;
            if (lastManualSave) {
                saveNumber = Number((lastManualSave.savename.match(/bms-(\d+)?/m) || [])[1] || "-1");
                saveNumber++;
            }

            switch (saveNumber.toString().length) {
                case 1: padding = "00"; break;
                case 2: padding = "0"; break;
            }

            filename = "bms-" + padding + saveNumber.toString();
        }

        BlackMesaEngine.executeClientCommandUnrestricted("gameui_hide;save " + filename);
        // Game saved, restore state of ui
        callback();
    }

    // Leaves the current game or server and resets to a single-player server. Without
    // resetting maxplayers the next level keeps running as a multiplayer game (the game
    // rules decide that from maxplayers). maxplayers can only change once the server has
    // shut down, a frame after "disconnect"; "wait" is not a frame (it runs out within
    // one frame at low frame rates, e.g. on the Steam Deck), so client.dll's
    // "ui_leaveserver" waits for the frames, resets maxplayers and then runs the
    // commands given to it (one quoted argument, so they may contain ";").
    function _leaveServer(commandsAfterwards) {
        BlackMesaEngine.executeClientCommandUnrestricted("ui_leaveserver \"" + commandsAfterwards + "\"");
    }

    function loadGame(filename) {
        _leaveServer("sv_cheats 0; load " + filename);
    }

    function loadMap(filename) {
        // Unlike "load", "map" does not ask for the loading screen by itself, so the
        // engine would report showProgressDialog = false for a chapter started here.
        _leaveServer("sv_cheats 0; progress_enable; map " + filename);
    }

    // "disconnect" alone leaves the menu without a background level; "startupmenu"
    // loads it the same way as at game start. A theme may want none
    // (Theme.overrides.noBackgroundLevel).
    function returnToMainMenu() {
        if (Theme.overrides.noBackgroundLevel) {
            leaveForMenuWithoutLevel();
        } else {
            _leaveServer("startupmenu");
        }
    }

    // Set while leaving a game or the background level for a menu without a level, so
    // the menu's music starts once it is gone (main.qml, onDisconnectedFromServer).
    property bool isLeavingForMenuWithoutLevel: false

    // Whether the background level was unloaded for the theme. A theme that wants one
    // loads it again when it starts. Kept across theme switches, unlike the rest.
    property bool hasStoppedBackgroundLevel: false

    // Ignored by ui_leaveserver while a level is loading; main.qml asks again once the
    // background level has loaded.
    function stopBackgroundLevel() {
        hasStoppedBackgroundLevel = true;
        leaveForMenuWithoutLevel();
    }

    function leaveForMenuWithoutLevel() {
        isLeavingForMenuWithoutLevel = true;
        _leaveServer("");
    }

    // ----------------------------
    // Map loading info
    // ----------------------------
    // maps/<map>.txt, the multiplayer loading screen info: 
    // a name, the recommended players, and Images / Descriptions keyed by info_observer_menu id.
    // Image paths are relative to materials/vgui, without the aspect ratio suffix.
    // Returns { name, players, images: [{ key, path }], descriptions: [{ key, text }] }.
    // Loading screen tips for multiplayer games (resource/gameui_loading_screen.txt,
    // which the old VGUI loading dialog read): [{ title, text }], read once.
    property var _loadingTips: null

    function loadingTips() {
        if (_loadingTips === null) {
            const text = BlackMesaEngine.readAllText("resource/gameui_loading_screen.txt", "GAME").replace(/\/\/[^\n]*/g, "");
            const tipsBlock = /"Tips"\s*\{([\s\S]*)\}\s*\}/i.exec(text);
            const tip = /"([^"]+)"\s*\{\s*"description"\s+"([^"]*)"\s*\}/gi;
            const localized = function(value) {
                return value.charAt(0) === "#" ? BlackMesaEngine.getLocalizedString(value) : value;
            };
            var tips = [];
            var match;

            while (tipsBlock && (match = tip.exec(tipsBlock[1])) !== null) {
                tips.push({ title: localized(match[1]), text: localized(match[2]) });
            }

            _loadingTips = tips;
        }

        return _loadingTips;
    }

    // A random tip, or null when there are none.
    function randomLoadingTip() {
        const tips = loadingTips();

        return tips.length ? tips[Math.floor(Math.random() * tips.length)] : null;
    }

    function readMapInfo(mapName) {
        var info = { name: "", players: "", images: [], descriptions: [] };

        if (!mapName) {
            return info;
        }

        // A KeyValues file; only a few flat keys and two lists are needed.
        const text = BlackMesaEngine.readAllText("maps/" + mapName + ".txt", "GAME").replace(/\/\/[^\n]*/g, "");

        const valueOf = function(key) {
            const match = new RegExp("\"" + key + "\"\\s+\"([^\"]*)\"", "i").exec(text);
            return match ? match[1] : "";
        };

        const listOf = function(key) {
            const block = new RegExp('"' + key + '"\\s*\\{([^}]*)\\}', "i").exec(text);
            const entry = /"([^"]*)"\s+"([^"]*)"/g;
            var entries = [];
            var match;

            while (block && (match = entry.exec(block[1])) !== null) {
                entries.push({ key: match[1], value: match[2] });
            }

            return entries;
        };

        info.name = valueOf("name");
        info.players = valueOf("players");
        info.images = listOf("Images").map(function(entry) { return { key: entry.key, path: entry.value }; });
        info.descriptions = listOf("Descriptions").map(function(entry) { return { key: entry.key, text: entry.value }; });

        return info;
    }

    // A map image of readMapInfo, with an aspect ratio suffix ("", "_widescreen",
    // "_widescreen_16_10"). The 16:9 / 16:10 ones are stored as squares: stretch them.
    function mapImageUrl(path, suffix) {
        return "image://game/materials/vgui/" + path + (suffix || "") + ".vtf";
    }

    // The suffix of the map images made for a screen of this shape, as the old VGUI
    // loading screen chose it (BM_GetAspectRatioSuffix).
    function mapImageSuffix(width, height) {
        const ratio = width / height;

        if (ratio >= 1.70 && ratio <= 1.90) {
            return "_widescreen";
        }

        if (ratio >= 1.5 && ratio < 1.7) {
            return "_widescreen_16_10";
        }

        return "";
    }

    // The chapter a campaign map belongs to, from campaigns/*.json: the chapter it
    // starts, or else the last chapter whose first map sorts before it (maps are
    // named in campaign order, bm_c2a4f after bm_c2a4e). Returns the chapter, or null.
    property var _campaignChapters: null

    function chapterOfMap(mapName) {
        if (!mapName) {
            return null;
        }

        if (_campaignChapters === null) {
            var chapters = [];

            BlackMesaEngine.listCampaignEntries().forEach(function(campaign) {
                (campaign.chapters || []).forEach(function(chapter) {
                    if (chapter.levelName) {
                        chapters.push(chapter);
                    }
                });
            });

            _campaignChapters = chapters;
        }

        // Only maps of the same series compare: "bm_c..." with "bm_c...".
        const series = mapName.substring(0, 4);
        var best = null;

        for (var i = 0; i < _campaignChapters.length; ++i) {
            const chapter = _campaignChapters[i];

            if (chapter.levelName === mapName) {
                return chapter;
            }

            if (chapter.levelName.substring(0, 4) === series && chapter.levelName < mapName
                    && (!best || chapter.levelName > best.levelName)) {
                best = chapter;
            }
        }

        return best;
    }

    // ----------------------------
    // Multiplayer teams
    // ----------------------------
    // Team numbers of the game: playing (deathmatch has no teams), spectators,
    // marines, scientists, and "whichever team has fewer players".
    readonly property var teams: ({
        UNASSIGNED: 0,
        SPECTATOR: 1,
        MARINES: 2,
        SCIENTISTS: 3,
        ANY: -2
    })

    // The game's last "teamStateChanged" message: { isTeamplay, allowSpectators,
    // localTeam, isLocalPlayerPlaying, teamPlayerCounts }, or null until it has sent
    // one (or from BlackMesaUI builds without messages).
    property var teamState: null

    // ----------------------------
    // Messages with the game
    // ----------------------------
    // Both ways they are objects with an "id"; proxyui_message.h in the game lists
    // them. Either side ignores the ones it does not know.
    function sendMessage(message) {
        if (typeof BlackMesaEngine.sendMessage === "function") {
            BlackMesaEngine.sendMessage(message);
        }
    }

    // State kept here for every page; requests that open pages are main.qml's.
    property var gameMessageWatcher: Connections {
        target: BlackMesaEngine
        ignoreUnknownSignals: true
        onMessageReceived: {
            if (message.id === "teamStateChanged") {
                teamState = message;
            } else if (message.id === "favoriteServersChanged") {
                noteFavoriteServers(message);
            }
        }
    }

    // ----------------------------
    // Favorite and recently played servers
    // ----------------------------
    // Steam keeps both lists (the game's favoriteServersChanged message). By address
    // ("ip:port"): { isFavorite, isHistory, queryPort, lastPlayed }.
    property var favoriteServers: ({})

    // The server the game is on ({ address, queryPort }), unless it runs locally.
    property var currentServer: null

    // The map of a server joined from a server list, until its load ends: the engine names
    // the map only once the server answers, and the loading screen shows it before that.
    property string connectingServerMap: ""

    // The server list tab last shown, which the host and character pages go back to.
    property string lastServerListRoute: "join"

    // The add-on campaign whose chapters the New Custom Game page lists (its
    // campaigns/*.json entry), picked on the Installed add-ons page.
    property var customCampaign: null

    // Whether any game besides Black Mesa is installed (BlackMesaEngine.listModEntries),
    // which is when Add-ons shows the Games tab.
    property bool hasCustomGames: false

    function isBlackMesaGame(game) {
        const parts = String(game.gameDirectory).split(/[\\\/]/).filter(function (part) { return part.length > 0 });
        return !!game.isLocal && parts.length > 0 && parts[parts.length - 1].toLowerCase() === "bms";
    }

    function refreshCustomGames() {
        // Older UI libraries don't list games.
        if (typeof BlackMesaEngine.listModEntries !== "function") {
            hasCustomGames = false;
            return;
        }

        hasCustomGames = BlackMesaEngine.listModEntries().some(function (game) {
            return !isBlackMesaGame(game);
        });
    }

    // Results of the last Internet query, so coming back to the Servers tab does not
    // search again: { servers, time }.
    property var internetServersCache: null

    function noteFavoriteServers(message) {
        var servers = {};

        // A server in both lists comes as two entries.
        (message.servers || []).forEach(function (entry) {
            var server = servers[entry.address] || { isFavorite: false, isHistory: false, queryPort: entry.queryPort, lastPlayed: 0 };

            server.isFavorite = server.isFavorite || entry.isFavorite;
            server.isHistory = server.isHistory || entry.isHistory;
            server.lastPlayed = Math.max(server.lastPlayed, entry.lastPlayed || 0);
            servers[entry.address] = server;
        });

        favoriteServers = servers;

        // Only a change of server notifies (the pause menu rebuilds on it).
        const server = message.currentServer || null;

        if ((server ? server.address : "") !== (currentServer ? currentServer.address : "")) {
            currentServer = server;
        }
    }

    function isFavoriteServer(address) {
        return !!favoriteServers[address] && favoriteServers[address].isFavorite;
    }

    // Changes one server's entry. A new object, so bindings on favoriteServers update.
    function _changeFavoriteServer(address, changes) {
        var servers = {};

        for (var key in favoriteServers) {
            servers[key] = favoriteServers[key];
        }

        var server = { isFavorite: false, isHistory: false, queryPort: 0, lastPlayed: 0 };
        var previous = servers[address] || {};

        for (key in previous) {
            server[key] = previous[key];
        }

        for (key in changes) {
            server[key] = changes[key];
        }

        servers[address] = server;
        favoriteServers = servers;
    }

    // The game confirms with favoriteServersChanged; show the change right away.
    function setServerFavorite(address, queryPort, isFavorite) {
        _changeFavoriteServer(address, { isFavorite: isFavorite, queryPort: queryPort || 0 });
        sendMessage({ id: "setServerFavorite", address: address, queryPort: queryPort || 0, isFavorite: isFavorite });
    }

    function removeServerHistory(address) {
        _changeFavoriteServer(address, { isHistory: false });
        sendMessage({ id: "removeServerHistory", address: address });
    }

    function isTeamplay() {
        return !!teamState && teamState.isTeamplay;
    }


    /**
     * UI Navigation handling:
     *
     *  The code below works is:
     *
     *      1. Clicks on a new tab (or sub tab) that changes the elements on screen.
     *
     *      2. clearUIElementsData() is called to clean out state that exists here.
     *
     *      3. traverseUIElements() is called from the root which runs a bunch of
     *         regular expressions to parse navigation relevant UI elements.
     */
    property var uiStackViewRegex: new RegExp(/^QQuickStackView.*$/);
    property var stackViewReference: null;

    property var currentElement: null;
    property var previousElement: null;
    property var isTraversalBlocked: false;

    // Tabs: section tabs of the header ("sub") and tabs inside a page ("sub-nav")
    property var tabs: [];

    // Action buttons, found by their objectName "ui:btn:action[<type>]"
    property var uiBtnRegex: new RegExp(/^ui:btn:action\[(.*)\]$/);
    property var actionButtons: ({
        APPLY: null,
        CANCEL: null,
        DISCARD: null,
        QUIT: null,
        BACK: null,
        PROMO: null,
        DELETE: null,
        REFRESH: null,
        HOST: null,
        FILTER: null,
        FAVORITE: null,
        CHARACTER: null,
        WORKSHOP: null,
        DLCSTORE: null,
        START: null,
        CLEAR: null,
        DEFAULTS: null,
        PAGEACTION: null,
        DISCARDCHANGES: null
    });

    // Open dialogs (component-alert.qml), top-most last. While one is open it gets
    // every key (navigationUIHandle), so nothing behind it can react.
    property var dialogs: [];

    // How many are open, for bindings: changing the list itself notifies nobody.
    property int dialogCount: 0

    function openDialog(dialog) {
        closeDialog(dialog);
        dialogs.push(dialog);
        dialogCount = dialogs.length;
    }

    function closeDialog(dialog) {
        const index = dialogs.indexOf(dialog);

        if (index !== -1) {
            dialogs.splice(index, 1);
        }

        dialogCount = dialogs.length;
    }

    // Option list items properties
    property var optionItems: [];
    property int optionItemIndex: 0;

    // Forgets everything about the previous theme's UI when a theme starts. This object
    // outlives a theme switch, and a switch made from the console destroys the console
    // while it is open, so its close never turned navigation back on.
    function resetForNewTheme() {
        disableUINavigation = false;
        dialogs = [];
        dialogCount = 0;
        stackViewReference = null;
        currentElement = null;
        previousElement = null;
        tabs = [];
        optionItems = [];
        optionItemIndex = 0;
        isTraversalBlocked = false;
    }

    // Clears ui elements state
    function clearUIElementsData() {
        isTraversalBlocked = true;
        stackViewReference = null;
        tabs = [];

        optionItems = [];
        optionItemIndex = -1;

        actionButtons.CANCEL = null;
        actionButtons.APPLY = null;
        actionButtons.DISCARD = null;
        actionButtons.QUIT = null;
        actionButtons.BACK = null;
        actionButtons.PROMO = null;
        actionButtons.DELETE = null;
        actionButtons.REFRESH = null;
        actionButtons.HOST = null;
        actionButtons.FILTER = null;
        actionButtons.FAVORITE = null;
        actionButtons.CHARACTER = null;
        actionButtons.WORKSHOP = null;
        actionButtons.DLCSTORE = null;
        actionButtons.START = null;
        actionButtons.CLEAR = null;
        actionButtons.DEFAULTS = null;
        actionButtons.PAGEACTION = null;
        actionButtons.DISCARDCHANGES = null;
    }

    /**
     * Uses a bunch of regular expressions to parse the current screen
     * for navigation relevant items.
     */
    function traverseUIElements(root) {
        var items = root.children;

        // This one critical, because StackView is holding
        // more than one screen in children elements ( ui routes )
        // this cause parsing of elements that not exist on current 
        // selected route. So we use currentItem instead, that holds only
        // current selected route in stack, so ui items match only that route.
        if (uiStackViewRegex.exec(root)) {
            items = root.currentItem.children;
            stackViewReference = root;
        }

        const tabItem = root.objectName && root.objectName === "ui:tab";
        const buttonItem = root.objectName && uiBtnRegex.exec(root.objectName);
        const optionItem = root.objectName && root.objectName === "ui:option-item";
        const carouselItem = root.objectName && root.objectName === "ui:carousel-item";
        const menuItem = root.objectName && root.objectName === "ui:menu-item";

        // Process tab ( menu tabs ) items
        if (tabItem && !root.disabled) {
            tabs.push(root);
        } else if (buttonItem && buttonItem[1] === "discardchanges") {
            actionButtons.DISCARDCHANGES = root;
        } else if (buttonItem && buttonItem[1] === "favorite") {
            // Shown only while a server is selected, which may happen after the scan.
            actionButtons.FAVORITE = root;
        } else if (buttonItem && root.visible) {
            // Process button items
            const type = buttonItem[1];

            if ( type === "cancel" ) {
                actionButtons.CANCEL = root;
            }

            if ( type === "apply" ) {
                actionButtons.APPLY = root;
            }

            if ( type === "discard" ) {
                actionButtons.DISCARD = root;
            }

            if( type === "quit" ) {
                actionButtons.QUIT = root;
            }

            if( type === "back" ) {
                actionButtons.BACK = root;
            }

            if( type === "promo" ) {
                actionButtons.PROMO = root;
            }

            if( type === "delete" ) {
                actionButtons.DELETE = root;
            }

            // Server list page actions
            if( type === "refresh" ) {
                actionButtons.REFRESH = root;
            }

            if( type === "host" ) {
                actionButtons.HOST = root;
            }

            if( type === "filter" ) {
                actionButtons.FILTER = root;
            }

            if( type === "character" ) {
                actionButtons.CHARACTER = root;
            }

            // Add-ons page: open the Steam Workshop
            if( type === "workshop" ) {
                actionButtons.WORKSHOP = root;
            }

            // DLC page: open the game's DLC store page
            if( type === "dlcstore" ) {
                actionButtons.DLCSTORE = root;
            }

            if( type === "start" ) {
                actionButtons.START = root;
            }

            // Key bindings page
            if( type === "clear" ) {
                actionButtons.CLEAR = root;
            }

            if( type === "defaults" ) {
                actionButtons.DEFAULTS = root;
            }

            // A page's own Y action, e.g. "play credits"
            if( type === "pageaction" ) {
                actionButtons.PAGEACTION = root;
            }
        } else if (menuItem && root.visible) {
            // Process main menu entries
            optionItems.push(root);
        } else if (optionItem) {
            // Process option list items
            optionItems.push(root);
        } else if (carouselItem) {
            // Process carousel items of new game, load game,
            // save game menus and workshop menu items
            optionItems.push(root);
        }

        if (items && items.length) {
            for (var i = 0; i < items.length; ++i) {
                traverseUIElements(items[i]);
            }
        }
    }

    /**
     * Called after the current screen is parsed for navigation relevant items.
     */
    function afterTraverseCallback() {
        try {
            if (optionItems.length) {
                const firstItemName = optionItems[0].objectName;

                if (firstItemName === "ui:carousel-item" || firstItemName === "ui:option-item" || firstItemName === "ui:menu-item") {
                    // Keep the selection when the same page is scanned again (e.g. after
                    // closing a dialog); otherwise start at the first entry that isn't
                    // disabled.
                    const keptIndex = optionItems.indexOf(currentElement);

                    if (keptIndex !== -1)
                        optionItemIndex = keptIndex;
                    else if (optionItemIndex == -1 || optionItems[optionItemIndex]) {
                        var firstEnabled = 0;

                        while (firstEnabled < optionItems.length - 1 && optionItems[firstEnabled].disabled)
                            ++firstEnabled;

                        optionItemIndex = optionItems[firstEnabled].disabled ? 0 : firstEnabled;
                    }

                    currentElement = optionItems[optionItemIndex];
                    updateCurrentUISelection();
                }
            }
        } catch (error) {
            // TODO: Handle errors here
        }
        
        isTraversalBlocked = false;
    }

    function isSelectable(item) {
        if (!item || item.state === "disabled") {
            return false;
        }

        if (item.objectName === "ui:carousel-item" && item.isLocked) {
            return false;
        }

        // Items a page leaves out for now, e.g. the secondary key column of the
        // bindings page while it shows the controller's buttons.
        if (item.navigationSkipped === true) {
            return false;
        }

        return !(item.objectName === "ui:menu-item" && item.disabled);
    }

    function processOptionSelection(sign) {
        if (!optionItems.length)
            return;

        // Items laid out in a grid (achievement cards) move a whole row at a time and
        // stop at the ends instead of wrapping.
        const step = currentElement && currentElement.navigationStep ? currentElement.navigationStep : 1;

        const previousIndex = optionItemIndex;

        // Step over disabled entries; give up after a full lap (everything disabled).
        for (var attempt = 0; attempt < optionItems.length; ++attempt) {
            optionItemIndex += sign ? step : -step;

            if (optionItemIndex < 0) {
                optionItemIndex = step > 1 ? 0 : optionItems.length - 1;
            }

            if (optionItemIndex > optionItems.length - 1) {
                optionItemIndex = step > 1 ? optionItems.length - 1 : 0;
            }

            if (isSelectable(optionItems[optionItemIndex])) {
                break;
            }
        }

        // Nothing to move to (e.g. a grid's clamped last step landed on a skipped item).
        if (!isSelectable(optionItems[optionItemIndex]) && previousIndex >= 0 && previousIndex < optionItems.length) {
            optionItemIndex = previousIndex;
        }

        currentElement = optionItems[optionItemIndex];
    }

    // Last known mouse position in window coordinates (see selectElementOnHover).
    property point lastMouseScenePosition: Qt.point(-1, -1)

    // true while the mouse makes the selection: lists then only scroll a row that is
    // partly out of view instead of centering it.
    property bool isHoverSelection: false

    function noteMousePosition(scenePosition) {
        lastMouseScenePosition = scenePosition;
    }

    /**
     * Hover selection for items that can move under the mouse (carousel cards).
     * Qt also reports hover when content scrolls under a resting cursor, e.g. when a
     * controller pages the carousel; selecting then would steal the selection back
     * and scroll the carousel back to the card under the mouse. Only select when
     * the mouse itself moved.
     */
    function selectElementOnHover(element, scenePosition) {
        const hasMouseMoved = Math.abs(scenePosition.x - lastMouseScenePosition.x) >= 1
            || Math.abs(scenePosition.y - lastMouseScenePosition.y) >= 1;

        lastMouseScenePosition = scenePosition;

        if (hasMouseMoved) {
            // Keep the list still under the mouse (updateCurrentUISelection).
            isHoverSelection = true;
            selectElement(element);
            isHoverSelection = false;
        }

        return hasMouseMoved;
    }

    /**
     * Makes the given navigable item the current selection, e.g. when the mouse
     * hovers a main menu entry, so mouse and keyboard/gamepad share one highlight.
     */
    function selectElement(element) {
        const elementIndex = optionItems.indexOf(element);

        if (elementIndex === -1 || element === currentElement) {
            return;
        }

        optionItemIndex = elementIndex;
        currentElement = element;
        updateCurrentUISelection();
    }

    // Carousel that holds a card: the nearest ancestor that can page (component-carousel.qml).
    function carouselOf(card) {
        for (var item = card ? card.parent : null; item; item = item.parent) {
            if (typeof item.ensureVisible === "function") {
                return item;
            }
        }

        return null;
    }

    // Options row that holds an input: the nearest ancestor with the row's rowFocused
    // signal (component-optionslist-row.qml). The input itself sits in the row's Loader.
    function optionRowOf(input) {
        for (var item = input ? input.parent : null; item; item = item.parent) {
            if (typeof item.rowFocused === "function") {
                return item;
            }
        }

        return null;
    }

    // The nearest ListView holding an item, and the item's delegate in it, however
    // deeply the item sits inside the delegate. Both null outside a ListView.
    function listRowOf(element) {
        for (var item = element; item && item.parent; item = item.parent) {
            const view = item.parent.parent;

            if (view && view.contentItem === item.parent && typeof view.positionViewAtIndex === "function") {
                return { list: view, row: item };
            }
        }

        return { list: null, row: null };
    }

    // Scrolls the ListView holding an element to the element's row, through the
    // list's ListScroller (component-list-scroller.qml), which sits inside the list.
    function scrollToListRow(element, mode) {
        const found = listRowOf(element);

        if (!found.list) {
            return;
        }

        for (var i = 0; i < found.list.children.length; i++) {
            const scroller = found.list.children[i];

            if (typeof scroller.ensureIndexVisible === "function") {
                scroller.ensureIndexVisible(rowIndexOf(found.row), mode);
                return;
            }
        }

        // A list without one just jumps there.
        found.list.positionViewAtIndex(rowIndexOf(found.row), mode);
    }

    // The row's own index in its list, not its index among the navigable items: a
    // list can hold rows that are not navigable (a separator heading), and then the
    // two stop lining up.
    function rowIndexOf(row) {
        return row.rowIndex === undefined ? optionItemIndex : row.rowIndex;
    }

    // Model index of a card, from its position in the ListView.
    function carouselIndexOf(card) {
        const carousel = carouselOf(card);

        if (!carousel || !carousel.itemStep) {
            return -1;
        }

        return Math.round(card.x / carousel.itemStep);
    }

    /**
     * Left / right on a carousel: moves to the neighbouring unlocked card; the
     * carousel pages along in updateCurrentUISelection. Cards are ordered by
     * position, because the ListView does not keep its delegates in model order.
     */
    function processCarouselItemSelection(sign) {
        if (!isActiveCarouselItem(currentElement)) {
            return;
        }

        const cards = optionItems.filter(function(item) {
            return item.objectName === "ui:carousel-item" && item.parent === currentElement.parent;
        }).sort(function(a, b) {
            return a.x - b.x;
        });

        var position = cards.indexOf(currentElement);

        do {
            position += sign ? 1 : -1;
        } while (position >= 0 && position < cards.length && cards[position].isLocked);

        if (position < 0 || position >= cards.length) {
            return;
        }

        currentElement = cards[position];
        optionItemIndex = optionItems.indexOf(currentElement);
    }

    // Left / right between the columns of a grid of option items.
    function processGridColumnSelection(sign) {
        const nextIndex = optionItemIndex + (sign ? 1 : -1);

        if (nextIndex < 0 || nextIndex > optionItems.length - 1 || !isSelectable(optionItems[nextIndex])) {
            return;
        }

        optionItemIndex = nextIndex;
        currentElement = optionItems[optionItemIndex];
    }

    // Option items that set their own "focused" state and scroll themselves into
    // view: server list rows ("join"), achievement cards ("card"), add-on rows
    // ("addon-row") and whole grids that keep their own selection ("grid", the credits).
    function isSelfManagedType(item) {
        return !!item && (item.type === "join" || item.type === "card" || item.type === "host-row"
            || item.type === "binding-cell" || item.type === "grid" || item.type === "character"
            || item.type === "addon-row");
    }

    // LB / RB (A / D) on an item that turns something while they are held, e.g. the
    // model of the character page, instead of changing tabs. Items expose
    // turn(direction) for the press and stopTurn() for the release.
    function turnDirectionOfKey(key) {
        return key === Qt.Key_A ? -1 : key === Qt.Key_D ? 1 : 0;
    }

    function canTurn() {
        return !dialogs.length && !isTraversalBlocked
            && isSelfManagedItem(currentElement) && typeof currentElement.turn === "function";
    }

    function processTurn(key) {
        const direction = turnDirectionOfKey(key);

        if (direction === 0 || !canTurn()) {
            return false;
        }

        currentElement.turn(direction);
        return true;
    }

    /**
     * Called by Keys.onReleased in main.qml. A held key also reports a release
     * before each of its repeats, so whatever stops here must allow for the press
     * that follows right after.
     */
    function navigationUIRelease(event) {
        if (turnDirectionOfKey(event.key) !== 0 && canTurn() && typeof currentElement.stopTurn === "function") {
            currentElement.stopTurn();
        }
    }

    // Arrow keys inside an item that moves its own selection, e.g. the credits grid,
    // which only builds the cards on screen and so can't list them as option items.
    function processSelfManagedNavigation(dx, dy) {
        if (isSelfManagedItem(currentElement) && typeof currentElement.navigate === "function") {
            currentElement.navigate(dx, dy);
            return true;
        }

        return false;
    }

    // Only while the item is on the current page (not one left over from the page
    // before), so Enter never edits a row that is no longer on screen.
    function isSelfManagedItem(item) {
        return isSelfManagedType(item) && optionItems.indexOf(item) !== -1;
    }

    // A carousel card of the current page.
    function isActiveCarouselItem(item) {
        return !!item && item.objectName === "ui:carousel-item" && optionItems.indexOf(item) !== -1;
    }

    // CLEAR BINDING hint / Delete key / gamepad X on the key bindings page.
    function processClearAction() {
        if (currentElement && typeof currentElement.clearBinding === "function") {
            currentElement.clearBinding();
            return true;
        }

        return false;
    }

    // DELETE hint / Delete key / gamepad X: secondary action of the selected card.
    function processDeleteAction() {
        if (isActiveCarouselItem(currentElement) && currentElement.secondaryButtonVisible) {
            currentElement.selectedSecondary();
        }
    }

    /**
     * A/D (LB/RB) tab navigation: steps through the tabs inside the page first
     * (e.g. binding categories), then through the section tabs in the header.
     * Stops at the first / last tab.
     */
    function processTabsNavigation(sign) {
        try {
            const step = sign ? 1 : -1;

            const pageTabs = tabs.filter(function(tab) { return tab.type === "sub-nav"; });
            const pageIndex = indexOfSelectedTab(pageTabs);

            if (pageIndex !== -1 && pageTabs[pageIndex + step]) {
                currentElement = pageTabs[pageIndex + step];
                return;
            }

            const sectionTabs = tabs.filter(function(tab) { return tab.type === "sub"; });
            var sectionIndex = indexOfSelectedTab(sectionTabs);

            if (sectionIndex === -1)
                return;

            for (sectionIndex += step; sectionIndex >= 0 && sectionIndex < sectionTabs.length; sectionIndex += step) {
                if (!sectionTabs[sectionIndex].disabled) {
                    currentElement = sectionTabs[sectionIndex];
                    return;
                }
            }
        } catch (error) {
            // TODO: Handle tabs navigation error
        }
    }

    function indexOfSelectedTab(tabList) {
        for (var i = 0; i < tabList.length; ++i) {
            if (tabList[i].selected)
                return i;
        }

        return -1;
    }

    // A thumbstick pushed sideways is never exactly horizontal, and the engine turns
    // whatever vertical component it has into up / down keys of its own. So once a
    // direction is in use, the other axis is ignored for a moment: holding right to
    // change a value cannot also walk the selection down a row, and running down a
    // list cannot change the value of a row on the way past. A key on a keyboard is
    // deliberate, so this only applies while a controller is driving.
    readonly property int axisLockDuration: 200
    property string navigationAxis: ""
    property real navigationAxisTime: 0

    function axisOfKey(key) {
        if (key === Qt.Key_Up || key === Qt.Key_Down) {
            return "vertical";
        }

        if (key === Qt.Key_Left || key === Qt.Key_Right) {
            return "horizontal";
        }

        return "";
    }

    function isCrossAxisNoise(key) {
        const axis = axisOfKey(key);

        if (axis === "" || !isControllerUsed) {
            return false;
        }

        const now = Date.now();

        if (navigationAxis !== "" && navigationAxis !== axis
                && now - navigationAxisTime < axisLockDuration) {
            return true;
        }

        // Only a key that gets through holds the lock. Stray ones must not keep
        // refreshing it, or the axis they are blocked from would never open up.
        navigationAxis = axis;
        navigationAxisTime = now;

        return false;
    }

    // The engine repeats a held key for us: it starts a timer on the key down and
    // only stops it on the key up. Anything that takes the input away from the
    // game swallows that key up - the Steam overlay does - and the repeat is then
    // never stopped, which used to leave an action running on a loop, e.g. the
    // promo card re-opening the store page over and over. Note we cannot read
    // isAutoRepeat here, the engine does not set it on the events it synthesizes.
    readonly property int actionRepeatDuration: 350
    property int latchedActionKey: 0
    property real latchedActionKeyTime: 0

    function isRepeatedAction(key) {
        // The directions are the only thing worth repeating while held.
        if (axisOfKey(key) !== "") {
            return false;
        }

        const now = Date.now();
        const isRepeat = key === latchedActionKey
                && now - latchedActionKeyTime < actionRepeatDuration;

        /* Unlike the axis lock above, a blocked key does refresh the latch: the
         * repeats arrive far faster than the duration we guard for, so holding
         * the key - or never being told it was let go - keeps the latch shut
         * instead of letting every 350ms of repeats through.
         */
        latchedActionKey = key;
        latchedActionKeyTime = now;

        return isRepeat;
    }

    /**
     * Called by Keys.onPressed in main.qml.
     */
    function navigationUIHandle(event) {
        // Turning goes on while the key is held, so its repeats must get through.
        if (processTurn(event.key))
            return;

        // An action must not fire again just because the key is still down.
        if (isRepeatedAction(event.key))
            return;

        // An open dialog takes every key, including B while in a game.
        if (dialogs.length) {
            dialogs[dialogs.length - 1].handleKey(event);
            return;
        }

        if (isTraversalBlocked)
            return;

        // Diagonal thumbstick input: ignore the axis the player is not using.
        if (isCrossAxisNoise(event.key))
            return;

        /**
         * Handle navigation input here. Note: the ordering we check things
         * in matters! This function centralizes all navigation logic. So
         * higher priority items recieve input first. Priority is in descending
         * order.
         */
        switch (event.key) {
            /* TODO: Because source engine don't fire ESC key event
             * we can not see it in QT so need to figure out how to make it work.
             */
            case Qt.Key_Escape: {
                break;
            }

            case Qt.Key_Enter: {
                if (isSelfManagedItem(currentElement)) {
                    // Rows that do something on their own, e.g. edit a name or toggle a value.
                    if (typeof currentElement.activate === "function") {
                        currentElement.activate();
                        return;
                    }

                    if (currentElement.type === "join") {
                        currentElement.doubleClicked(null);
                        currentElement = null;
                        return;
                    }
                }

                // Main menu entry -> activate it
                if (currentElement && currentElement.objectName === "ui:menu-item") {
                    if (!currentElement.disabled) {
                        currentElement.clicked(null);
                    }
                    return;
                }

                // If we on carousel item -> process apply button
                if (isActiveCarouselItem(currentElement)) {
                    currentElement.selected();
                    currentElement = null;
                    return;
                }

                // If we on binding cell -> process binding logic.
                if (currentElement && currentElement.type === "binding") {
                    currentElement.children[1].clicked(event);
                    return;
                }

                // Otherwise: consider this a generic 'apply' button press.
                if (actionButtons.APPLY) {
                    actionButtons.APPLY.clicked(null);
                    return;
                }

                break;
            }
            case Qt.Key_Backspace: {
                const bIsInGame = BlackMesaEngine.isInGame &&
                                !BlackMesaEngine.isLevelMainMenuBackground;

                /* Priority 0: If we are running around in game and someone hits backspace
                 * (or 'b' on the controller), close the game ui. If we don't handle this
                 * here, we will instead, disconnect which is probably not what players
                 * want when they want to go 'back' to the game.
                 */
                if(bIsInGame) {
                    BlackMesaEngine.executeClientCommand('gameui_hide');
                    return;
                }

                /* Priority 1: If we have an active 'DISCARD' button on the screen,
                 * then pass navigation off to that.
                 */
                if (actionButtons.DISCARD && !actionButtons.DISCARD.disabled) {
                    actionButtons.DISCARD.clicked(null);
                    return;
                }

                /* Priority 2: If we have an active 'CANCEL' button on the screen,
                 * then pass navigation off to that.
                 */
                if (actionButtons.CANCEL && !actionButtons.CANCEL.disabled) {
                    actionButtons.CANCEL.clicked(null);
                    return;
                }

                /* Priority 3: If we have an active 'BACK' button on the screen,
                 * then pass navigation off to that.
                 */
                if (actionButtons.BACK && !actionButtons.BACK.disabled) {
                    actionButtons.BACK.clicked(null);
                    return;
                }

                /* Priority 4: On the main menu, 'back' asks whether to quit.
                 */
                if (actionButtons.QUIT && !actionButtons.QUIT.disabled) {
                    actionButtons.QUIT.clicked(null);
                    return;
                }

                break;
            }
            // ----------------------------------
            // Promo card on the main menu
            // (Y also cycles the server list filter)
            case Qt.Key_Y: {
                if (actionButtons.PROMO && actionButtons.PROMO.visible) {
                    actionButtons.PROMO.clicked(null);
                    return;
                }

                if (actionButtons.FILTER && actionButtons.FILTER.visible) {
                    actionButtons.FILTER.clicked(null);
                    return;
                }

                if (actionButtons.DEFAULTS && actionButtons.DEFAULTS.visible) {
                    actionButtons.DEFAULTS.clicked(null);
                    return;
                }

                if (actionButtons.PAGEACTION && actionButtons.PAGEACTION.visible) {
                    actionButtons.PAGEACTION.clicked(null);
                    return;
                }

                break;
            }
            // ----------------------------------
            // Gamepad X (and the X key): host a game from the server list, open
            // the Workshop / DLC store from the add-ons pages, otherwise delete the
            // selected save.
            case Qt.Key_X: {
                if (actionButtons.WORKSHOP && actionButtons.WORKSHOP.visible) {
                    actionButtons.WORKSHOP.clicked(null);
                    return;
                }

                if (actionButtons.DLCSTORE && actionButtons.DLCSTORE.visible) {
                    actionButtons.DLCSTORE.clicked(null);
                    return;
                }

                if (actionButtons.HOST && actionButtons.HOST.visible) {
                    actionButtons.HOST.clicked(null);
                    return;
                }

                if (actionButtons.START && actionButtons.START.visible) {
                    actionButtons.START.clicked(null);
                    return;
                }

                // Video / audio: discard the changes not applied yet.
                if (actionButtons.DISCARDCHANGES && actionButtons.DISCARDCHANGES.visible) {
                    actionButtons.DISCARDCHANGES.clicked(null);
                    return;
                }

                if (processClearAction()) {
                    return;
                }

                processDeleteAction();
                return;
            }
            // ----------------------------------
            // Delete the selected save ( Delete key / gamepad X )
            case Qt.Key_Delete: {
                if (processClearAction()) {
                    return;
                }

                processDeleteAction();
                return;
            }
            // ----------------------------------
            // Navigate tabs ( left / right )
            case Qt.Key_A: {
                processTabsNavigation(0);
                break;
            }
            case Qt.Key_D: {
                processTabsNavigation(1);
                break;
            }
            // ----------------------------------
            // Server lists: refresh (R / gamepad View), the character page
            // (C / right stick click) and favorite the selected server
            // (F / left stick click)
            case Qt.Key_R: {
                if (actionButtons.REFRESH && actionButtons.REFRESH.visible) {
                    actionButtons.REFRESH.clicked(null);
                    return;
                }

                break;
            }
            case Qt.Key_C: {
                if (actionButtons.CHARACTER && actionButtons.CHARACTER.visible) {
                    actionButtons.CHARACTER.clicked(null);
                    return;
                }

                break;
            }
            case Qt.Key_F: {
                if (actionButtons.FAVORITE && actionButtons.FAVORITE.visible) {
                    actionButtons.FAVORITE.clicked(null);
                    return;
                }

                break;
            }
            // ----------------------------------
            // Navigate option lists ( up / down )
            case Qt.Key_Up: {
                if (processSelfManagedNavigation(0, -1)) {
                    return;
                }

                processOptionSelection(0)
                break;
            }
            case Qt.Key_Down: {
                if (processSelfManagedNavigation(0, 1)) {
                    return;
                }

                processOptionSelection(1)
                break;
            }
            // ----------------------------------
            // Change options in option lists
            case Qt.Key_Left: {
                if (!currentElement || currentElement.objectName === "ui:menu-item") {
                    break;
                }

                if (processSelfManagedNavigation(-1, 0)) {
                    return;
                }

                // In a grid, left and right move between the columns.
                if (currentElement.navigationStep > 1) {
                    processGridColumnSelection(0);
                    break;
                }

                if (isSelfManagedItem(currentElement)) {
                    if (typeof currentElement.adjust === "function") {
                        currentElement.adjust(-1);
                    }

                    return;
                }

                if (currentElement.type && currentElement.type === "select") {
                    currentElement.children[0].visible && currentElement.children[0].clicked(null);
                    break;
                }

                if (currentElement.type && currentElement.type === "slider") {
                    var currentValue = parseFloat(currentElement.model.value);
                    var minValue = parseFloat(currentElement.model.minValue);

                    if (currentValue > minValue) {
                        var valueDiff = currentValue - currentElement.model.stepValue;
                        currentElement.requestSettingsChange(currentElement.model, valueDiff.toString());
                    }
                    break;
                }

                if (currentElement.type && currentElement.type === "map") {
                    currentElement.children[0].children[0].clicked(null);
                    break;
                }

                if (currentElement.type && currentElement.type === "checkbox") {
                    currentElement.children[0].children[0].clicked(null);
                    break;
                }

                processCarouselItemSelection(0);

                break;
            }
            case Qt.Key_Right: {
                if (!currentElement || currentElement.objectName === "ui:menu-item") {
                    break;
                }

                if (processSelfManagedNavigation(1, 0)) {
                    return;
                }

                if (currentElement.navigationStep > 1) {
                    processGridColumnSelection(1);
                    break;
                }

                if (isSelfManagedItem(currentElement)) {
                    if (typeof currentElement.adjust === "function") {
                        currentElement.adjust(1);
                    }

                    return;
                }

                if (currentElement.type && currentElement.type === "select") {
                    currentElement.children[3].visible && currentElement.children[3].clicked(null);
                    break;
                }

                if (currentElement.type && currentElement.type === "slider") {
                    var currentValue = parseFloat(currentElement.model.value);
                    var maxValue = parseFloat(currentElement.model.maxValue);

                    if (currentValue < maxValue) {
                        var valueDiff = currentValue + currentElement.model.stepValue;
                        currentElement.requestSettingsChange(currentElement.model, valueDiff.toString());
                    }
                    break;
                }

                if (currentElement.type && currentElement.type === "map") {
                    currentElement.children[2].children[0].clicked(null);
                    break;
                }

                if (currentElement.type && currentElement.type === "checkbox") {
                    currentElement.children[0].children[0].clicked(null);
                    break;
                }

                processCarouselItemSelection(1);

                break;
            }
            // ----------------------------------
        }

        updateCurrentUISelection();
    }

    function updateCurrentUISelection() {
        try {
            if (disableUINavigation)
                return;

            // The previous selection only needs clearing while it is on the page on
            // screen. One from a page that is gone may still exist without its QML
            // context, and setting its state then crashed in Qt (2026-10-04 dump:
            // a deferred rescanNavigation of the pause menu).
            if (previousElement && optionItems.indexOf(previousElement) === -1) {
                previousElement = null;
            }

            if (previousElement && previousElement.objectName === "ui:option-item") {
                if (previousElement.type === "binding") {
                    previousElement.children[1].state = "blurred"; 
                } else if (isSelfManagedType(previousElement)) {
                    previousElement.state = "blurred";
                } else {
                    const previousRow = optionRowOf(previousElement);

                    if (previousRow) {
                        previousRow.state = "blurred";
                    }
                }
            }

            if (previousElement && previousElement.objectName === "ui:carousel-item") {
                previousElement.children[2].state = "blurred";
            }

            if (previousElement && previousElement !== currentElement && previousElement.objectName === "ui:menu-item") {
                previousElement.highlighted = false;
            }

            if (currentElement && currentElement.objectName === "ui:menu-item") {
                // Exactly one highlighted entry, also when returning to a reused menu page.
                optionItems.forEach(function(item) {
                    if (item.objectName === "ui:menu-item") {
                        item.highlighted = item === currentElement;
                    }
                });
            }

            if (currentElement && currentElement.objectName === "ui:option-item") {
                if (currentElement.type === "binding") {
                    currentElement.children[1].state = "focused";

                    scrollToListRow(currentElement, ListView.Visible);
                } else if (isSelfManagedType(currentElement)) {
                    // These pages scroll the focused item into view themselves.
                    currentElement.state = "focused";
                } else {
                    const currentRow = optionRowOf(currentElement);

                    if (currentRow) {
                        currentRow.state = "focused";
                    }

                    scrollToListRow(currentElement, isHoverSelection ? ListView.Contain : ListView.Center);
                }
            }

            if (currentElement.objectName && currentElement.objectName === "ui:tab") {
                currentElement.clicked(null);
            }

            if (currentElement.objectName && currentElement.objectName === "ui:carousel-item") {
                currentElement.children[2].state = "focused";

                const carousel = carouselOf(currentElement);
                if (carousel && carousel.ensureVisible) {
                    carousel.ensureVisible(carouselIndexOf(currentElement));
                }
            }

            previousElement = currentElement;
        } catch (error) {
            // TODO: Handle errors here
        }
    }
}
