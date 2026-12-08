import QtQuick 2.9
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.1
import QtQuick.Window 2.2
import CrowbarCollective 1.0

Item {
    id: appRoot
    objectName: "ui:root"

    readonly property Route emptyRoute: Routes.empty
    readonly property Route mainMenuIndexRoute: Routes.index
    // is the engine is currently loading a level
    property bool isLoadingLevel: false
    // hack bool used so onGameUIHidden can tell if the UI is being hidden because a level finished loading
    // or because the user hit "Esc" to close the menu. onGameUIHidden gives Qml no context as to why the UI
    // is hiding. If it is hiding because a level loaded, we don't want it to animate out. If it is hiding
    // because the user is "Esc"ing out of it, we want to animate it out.
    property bool didLoadLevel: false
    // can't trust the BlackMesaEngine.isInGame response, because it considers the main menu level
    // to be "in game". make our own based on what we know of the Qml state and the engine events
    property bool isInGame: false
    // Tells us that player in multiplayer mode or not
    property bool isInMultiplayerMode: false
    // It's responce for proper ui transition disable when saving game
    property bool isSaving: false
    // this bool tells us whether or not a loading event is the loading event for the
    // main menu map, or if this is a load event for a legitimate game/multiplayer session
    property bool _isInitialLoad: true
    // becomes true when the first real page (not the empty route) is shown, and stays true.
    // The footer hints wait for it so they appear with the menu.
    property bool hasShownMenu: false
    // if TRUE, it means last map loading failed ( in most of cases, it's related to not being able to connect to server )
    property bool loadingErrorFlag: false
    // if loadingErrorFlag is TRUE, this string is the error message.
    property string levelLoadingFinished_FailureReason: ""
    // how much of the level has been loaded. used by footer.
    property real loadPercent: 0.0
    // What the load is doing now, e.g. "Connecting to server...".
    property string loadStatusText: ""
    // The level a save or chapter load from the menu asked for, until that load is
    // over: leaving the game first may reset the wallpaper to the menu's.
    property string requestedLoadMap: ""
    // The map of the save whose thumbnail the loading screen shows ("" for none).
    property string loadingSaveMap: ""

    // The tip shown at the top of the loading screen while a multiplayer map loads
    // ({ title, text }), picked once the map is known.
    property var loadingTip: null
    // The file being downloaded from the server ("" when none) and its progress.
    property string downloadFile: ""
    property real downloadPercent: 0.0
    // A page the game asked for (e.g. "team") that opens with the UI instead of the menu.
    property string pendingRouteName: ""

    // Used to properly handle fast ESC and ~ keys pressing
    //while animation of menu is still running, i.e. menu open/close state.
    property bool isMenuBlocked: false;

    // A finished load keeps the loading screen up over the game and fades it out
    // (loadFadeOut) instead of cutting to the game. The engine counts the UI as open
    // until it is hidden at the end.
    property bool isFadingOutLoad: false
    // A save or chapter was picked here, and the game is being left before it loads.
    // The level behind the page goes first (black, or the menu's still background), so
    // the loading screen comes up at once instead.
    property bool isStartingLoad: false
    // The loading screen fading in for it (loadFadeIn), over the level still running.
    property bool isFadingInLoad: false
    // The loading screen is up: from a load picked here, while loading, and while it
    // fades out.
    readonly property bool showsLoadingScreen: isLoadingLevel || isFadingOutLoad || isStartingLoad
    // Whether the engine has hidden the UI, i.e. the fade has been asked for.
    property bool _hasLoadFadeStarted: false
    property bool _isEndingLoadFade: false
    // When this load's loading screen came up (0: not yet). One that came up only at the
    // end of the load is cut, not faded: the fade would just flash it.
    property real _loadingScreenShownTime: 0
    readonly property int minimumFadedLoadTime: 500 // ms

    Binding {
        target: Theme
        property: "widthScale"
        value: appRoot.width / 1920;
    }

    Binding {
        target: Theme
        property: "heightScale"
        value: appRoot.height / 1080;
    }

    onWidthChanged: {
        Theme.rootWidth = appRoot.width;
        wallpaper.updateBackgroundImage();
    }

    onHeightChanged: {
        Theme.rootHeight = appRoot.height;
        wallpaper.updateBackgroundImage();
    }

    focus: true
    visible: true;
    onVisibleChanged: BlackMesaEngine.rootPanelVisibility = visible

    // The engine blurs the game behind the in-game menu: Qt never sees the game frame.
    // Kept while the loading screen fades in over the game.
    readonly property bool blursGame: isInGame && visible && (!showsLoadingScreen || isFadingInLoad)
    onBlursGameChanged: BlackMesaUtils.sendMessage({ id: "setBackgroundBlur", isEnabled: blursGame })

    // Runs whenever a theme starts. At game start there is nothing to undo, but after a
    // theme switch (ui_theme) the shared singletons still hold the old theme's state, and
    // nothing else would give this root the keys: the engine only does that when it
    // opens the menu.
    Component.onCompleted: {
        // First: what follows, and the bindings that read Theme.overrides, use them.
        Theme.overrides.load(BlackMesaEngine.currentSceneName);
        BlackMesaUtils.resetForNewTheme();
        forceActiveFocus();

        // The background level as this theme wants it (Theme.overrides.noBackgroundLevel):
        // unloaded if it is up, or loaded again if an earlier theme unloaded it. While
        // it is still loading, the stop is refused and onLevelLoadingFinished asks again.
        if (Theme.overrides.noBackgroundLevel) {
            if (BlackMesaEngine.isLevelMainMenuBackground) {
                BlackMesaUtils.stopBackgroundLevel();
            }
        } else if (BlackMesaUtils.hasStoppedBackgroundLevel && !BlackMesaEngine.isInGame) {
            BlackMesaUtils.hasStoppedBackgroundLevel = false;
            BlackMesaEngine.executeClientCommandUnrestricted("startupmenu");
        }
    }

    Keys.onPressed: {
        if (BlackMesaUtils.disableUINavigation)
            return;

        // Letters, digits and symbols typed into a text field must not also fire page
        // shortcuts (X hosts the game). Controller buttons share these keys, so they
        // wait until the field is left.
        if (isEditableText(focusedItem) && event.key >= Qt.Key_Space && event.key <= Qt.Key_ydiaeresis) {
            event.accepted = true;
            return;
        }

        BlackMesaUtils.navigationUIHandle(event);
    }

    // Only for what goes on while a key is held (turning the character preview).
    Keys.onReleased: {
        if (BlackMesaUtils.disableUINavigation)
            return;

        BlackMesaUtils.navigationUIRelease(event);
    }

    Behavior on opacity {
        enabled: !didLoadLevel && !appRoot.isSaving && !isFadingOutLoad // do not animate appRoot opacity if opacity is changing due to a level load
        SequentialAnimation {
            ScriptAction { script: { isMenuBlocked = true; } }
            NumberAnimation { target: appRoot; property: "opacity"; duration: 625  }
            ScriptAction { script: { isMenuBlocked = false; } }
        }
    }

    SequentialAnimation { id: loadFadeOut
        NumberAnimation { target: appRoot; property: "opacity"; to: 0.0; duration: 600; easing.type: Easing.InOutQuad }
        ScriptAction { script: endLoadFadeOut(true) }
    }

    // What the loading screen showed, for the next one.
    function clearLoadingScreen() {
        wallpaper.saveThumbnailSource = "";
        appRoot.loadingSaveMap = "";
        wallpaper.showImage = false;
        wallpaper.showExtras = true;
        appRoot.loadPercent = 0;
        appRoot.loadingTip = null;
        appRoot.loadStatusText = "";
        appRoot.downloadFile = "";
        footer.levelName = "";
    }

    // Puts the loading screen up for a load picked here (isStartingLoad): it fades in over
    // the level, which is left (startLoad) once it is up. onLevelLoadingStarted takes
    // over; if the load never starts, the menu is back after startLoadTimeout.
    function startLoadingScreen(startLoad) {
        isStartingLoad = true;
        isFadingInLoad = true;
        loadPercent = 0;
        loadStatusText = "";
        downloadFile = "";
        wallpaper.showImage = true;
        wallpaper.showExtras = false;
        router.setRoute(emptyRoute.name, true);
        header.hide = true;
        // Esc would hide the UI mid-fade, and Qt stops while it is hidden.
        BlackMesaEngine.executeClientCommandUnrestricted("gameui_preventescape");
        loadFadeIn.startLoad = startLoad;
        loadFadeIn.restart();
    }

    function endLoadFadeIn() {
        const startLoad = loadFadeIn.startLoad;

        loadFadeIn.startLoad = null;
        isFadingInLoad = false;
        wallpaper.imageFadeIn = 1.0;
        footer.opacity = 1.0;
        BlackMesaEngine.executeClientCommandUnrestricted("gameui_allowescape");
        startLoadTimeout.restart();
        startLoad();
    }

    SequentialAnimation { id: loadFadeIn
        property var startLoad: null

        ParallelAnimation {
            NumberAnimation { target: wallpaper; property: "imageFadeIn"; from: 0.0; to: 1.0; duration: 300; easing.type: Easing.InOutQuad }
            NumberAnimation { target: footer; property: "opacity"; from: 0.0; to: 1.0; duration: 300; easing.type: Easing.InOutQuad }
        }
        ScriptAction { script: endLoadFadeIn() }
    }

    Timer { id: startLoadTimeout
        interval: 10000

        onTriggered: {
            if (!isStartingLoad) {
                return;
            }

            isStartingLoad = false;
            requestedLoadMap = "";
            clearLoadingScreen();
            header.hide = false;
            router.setRoute(mainMenuIndexRoute.name);
            wallpaper.updateBackgroundImage(BlackMesaEngine.mainMenuBackgroundName);
        }
    }

    // Ends the loading screen's fade-out (at its end, or cut short): the UI is hidden as
    // it would have been when the load ended.
    function endLoadFadeOut(isFromAnimation) {
        if (!isFadingOutLoad || _isEndingLoadFade) {
            return;
        }

        _isEndingLoadFade = true;
        introGate.cancel();

        if (!isFromAnimation) {
            loadFadeOut.stop();
        }

        appRoot.visible = false;
        header.hide = true;
        router.setRoute(emptyRoute.name, true);
        clearLoadingScreen();
        wallpaper.updateBackgroundImage(BlackMesaEngine.mainMenuBackgroundName);
        // Back at once (the opacity Behavior is off while fading).
        appRoot.opacity = 1.0;

        isFadingOutLoad = false;
        _hasLoadFadeStarted = false;
        _isEndingLoadFade = false;
    }

    Wallpaper {
        id: wallpaper
        anchors.fill: parent
        showSkrim: isInGame || router.currentRoute !== Routes.index
        // Not from a load picked in game on: the loading screen's skrim fades in with it.
        isOverGame: isInGame && !isStartingLoad
        fadesInOverGame: isInGame && isFadingInLoad
        // Also while the UI is hidden: Qt only runs while it is drawn, so a fade started
        // then (the end of a load the engine showed only its plaque for, e.g. the reload
        // after dying) would play the next time the menu opens.
        suppressAnimations: showsLoadingScreen || !appRoot.visible
        // On the pages past the main menu (not over a game), and on loading screens with an
        // image behind them, except the startup one and those going back to the menu (its
        // background level).
        showMark: !appRoot._isInitialLoad && ((appRoot.showsLoadingScreen && !isMenuBackgroundLevel && hasLoadingImage)
            || (!isInGame && !!router.currentRoute && router.currentRoute.isSectionPage))
        // Out of a game, also while the background level loads, but not over a chapter's or a map's loading image.
        menuBackgroundSource: Theme.overrides.menuBackground
        showMenuBackground: !isInGame && (!showsLoadingScreen || isMenuBackgroundLevel || isFadingInLoad)
        isMainMenu: router.currentRoute === Routes.index
    }

    GridLayout {
        width: parent.width
        height: parent.height
        flow: GridLayout.TopToBottom

        rows: 3
        rowSpacing: 0
        columns: 0
        columnSpacing: 0

        Header {
            id: header
            hide: true

            // The title and the tabs reach below the header strip, over the page, so the
            // header has to sit above it or the page swallows their hover events.
            z: 10
            visible: !appRoot.showsLoadingScreen
            currentRoute: router.currentRoute
            isInGame: appRoot.isInGame
            onRouteRequest: router.setRoute(routeName)

            Layout.preferredHeight: 128 * Theme.heightScale
            Layout.preferredWidth: parent.width
        }

        Router {
            id: router
            Layout.fillHeight: true
            Layout.preferredWidth: parent.width
            isInGame: appRoot.isInGame

            width: parent.width
            height: parent.height
            // the engine is bad at telling you what level it is loading. you can call `getChapterName`
            // throughout the entire load, but it won't actually give you the correct level until it's
            // halfway through the load. use signals from the router to handle loading maps and savegames
            // so that we can tell the loading screen what map is loading because the engine can't.
            // The loading screen shows the level's chapter; the engine doesn't name the
            // level when it loads a save, so name it here.
            onLoadGameRequest: {
                footer.levelName = savegame.chapterName;
                requestedLoadMap = savegame.map || "";
                BlackMesaUtils.connectingServerMap = "";
                wallpaper.updateBackgroundImage(requestedLoadMap);
                // Its own thumbnail over the chapter's image. The Load Game page names
                // it thumbnailUrl, getSaveGames() thumbnail.
                wallpaper.saveThumbnailSource = savegame.thumbnailUrl || savegame.thumbnail || "";
                loadingSaveMap = requestedLoadMap;
                const savename = savegame.savename;

                startLoadingScreen(function () {
                    BlackMesaUtils.loadGame(savename);
                });
            }

            onLoadMapRequest: {
                footer.levelName = mapname;
                requestedLoadMap = filename;
                BlackMesaUtils.connectingServerMap = "";
                wallpaper.updateBackgroundImage(requestedLoadMap);
                wallpaper.saveThumbnailSource = "";
                loadingSaveMap = "";
                const mapFile = filename;

                startLoadingScreen(function () {
                    BlackMesaUtils.loadMap(mapFile);
                });
            }

            onSaveGameRequest: {
                // TODO: A little hack, but this one is related to proper state management,
                // so it should be refactored and implemented carefully. ( e.g. Because of UI
                // transition is not very fast we have a bug with game save screenshot, the main
                // menu overlay is saved on save game thumbnail...
                appRoot.isSaving = true
                appRoot.visible = false;
                BlackMesaUtils.saveGame(filename, function() {
                    appRoot.isSaving = false
                });
            }
        }

        Footer {
            id: footer

            currentPage: router.currentItem

            onPlayCreditsRequest: {
                if (router.currentItem && router.currentItem.playCredits) {
                    router.currentItem.playCredits();
                }
            }

            onRestoreDefaultsRequest: {
                if (router.currentItem && router.currentItem.restoreDefaults) {
                    router.currentItem.restoreDefaults();
                }
            }
            isLoading: appRoot.showsLoadingScreen
            currentRoute: router.currentRoute
            isInGame: appRoot.isInGame
            loadPercent: appRoot.loadPercent
            loadStatusText: appRoot.loadStatusText
            downloadFile: appRoot.downloadFile
            downloadPercent: appRoot.downloadPercent
            showLoadingProgress: !appRoot._isInitialLoad
            showHints: appRoot.hasShownMenu

            onRouteRequest: router.setRoute(routeName)

            Layout.preferredHeight: 72 * Theme.heightScale
            Layout.preferredWidth: parent.width
        }
    }

    // Game tip, centred at the top of the loading screen (multiplayer maps).
    LoadingTip {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.ceil(64 * Theme.heightScale)
        tip: appRoot.showsLoadingScreen && !appRoot._isInitialLoad ? appRoot.loadingTip : null
    }

    MouseArea {
       enabled: InputBindingsManager.isBinding
       anchors.fill: parent
       hoverEnabled: InputBindingsManager.isBinding
       acceptedButtons: Qt.AllButtons

       z: 2000

       onWheel: {
           InputBindingsManager.handleBindingResponse({
               key: InputBindingsManager.mouseMap[wheel.angleDelta.y > 0 ? 'wheelUp' : 'wheelDown']
           });
       }

       onClicked: {
           InputBindingsManager.handleBindingResponse({
               key: InputBindingsManager.mouseMap[mouse.button],
               code: mouse.button
           });
       }
    }

    // Steam's on-screen keyboard opens when a text field takes focus, or is tapped
    // while it has it (the keyboard may have been closed since). The game decides
    // whether it is needed: on a Steam Deck, or in Big Picture with a controller.
    readonly property Item focusedItem: Window.activeFocusItem
    onFocusedItemChanged: requestOnScreenKeyboard(focusedItem)

    function isEditableText(item) {
        return !!item && item.cursorPosition !== undefined && item.readOnly === false;
    }

    function requestOnScreenKeyboard(item) {
        if (!isEditableText(item)) {
            return;
        }

        const position = item.mapToItem(null, 0, 0);
        const hints = item.inputMethodHints || 0;
        var mode = "singleLine";

        if (item.echoMode === undefined) { // TextEdit
            mode = "multipleLines";
        } else if (hints & (Qt.ImhDigitsOnly | Qt.ImhFormattedNumbersOnly)) {
            mode = "numeric";
        } else if (hints & Qt.ImhEmailCharactersOnly) {
            mode = "email";
        }

        BlackMesaUtils.sendMessage({
            id: "onScreenKeyboardRequested",
            x: Math.round(position.x),
            y: Math.round(position.y),
            width: Math.round(item.width),
            height: Math.round(item.height),
            mode: mode,
            isControllerUsed: BlackMesaUtils.isControllerUsed
        });
    }

    // Sees every press and lets it through to what is under it.
    MouseArea {
        anchors.fill: parent
        z: 3000

        onPressed: {
            mouse.accepted = false;

            const item = appRoot.focusedItem;

            if (isEditableText(item)) {
                const point = mapToItem(item, mouse.x, mouse.y);

                if (item.contains(point)) {
                    requestOnScreenKeyboard(item);
                }
            }
        }
    }

    // A page the game asked for, e.g. the team page when the server asks the player to
    // pick a team. Unless the UI is up already, the game brings it up right after.
    function showRequestedPage(routeName) {
        if (appRoot.visible && !isLoadingLevel && !_isInitialLoad) {
            pendingRouteName = "";

            // Already on it (e.g. the team page after the picked team was full):
            // the page decides what asking again means.
            if (router.currentRoute && router.currentRoute.name === routeName) {
                if (router.currentItem && typeof router.currentItem.onRouteRequestedAgain === "function") {
                    router.currentItem.onRouteRequestedAgain();
                }

                return;
            }

            header.hide = false;
            router.setRoute(routeName);
        } else {
            pendingRouteName = routeName;
        }
    }

    // TODO: Refactor to use state. too much bitfucking
    Connections {
        enabled: !isMenuBlocked
        target: BlackMesaEngine
        ignoreUnknownSignals: true;

        onKeyCaptured: {
           var buttonCodeString = BlackMesaEngine.keyButtonCodeToString(keyButtonCode);

           if (InputBindingsManager.isBinding) {
               InputBindingsManager.handleBindingResponse({
                   key: buttonCodeString,
                   code: keyButtonCode
               });
           } else if (InputBindingsManager.isSelected && event.key === Qt.Key_Escape) {
               InputBindingsManager.clearSelection();
           }
        }

        onGameUIActived: {
            // Opened during the fade: the loading screen goes, and the menu opens as
            // it would from the game.
            endLoadFadeOut();

            BlackMesaEngine.grabInputForGameUI();

            isInGame = BlackMesaEngine.isInGame && !_isInitialLoad && !BlackMesaEngine.isLevelMainMenuBackground && !isLoadingLevel

            if (_isInitialLoad) {
                wallpaper.updateBackgroundImage(BlackMesaEngine.mainMenuBackgroundName);
            }

            // if UI activated after an error flag raised, this means the loading failed - so we go back to the server list.
            if ( loadingErrorFlag ) {
                loadingErrorFlag = false; // reset the flag
                header.hide = false;
                router.setRoute(Routes.multiplayer.name);
            }

            else if (
            !isLoadingLevel // <-- we don't want to route to main menu if we are currently loading - this is happening in MP when map is changing: UI is suddenly activated to show progress bar.
            && (_isInitialLoad || !appRoot.visible) ) {
                // TODO: This is terrible. Fix this awful mess of cross-invokation

                // GameUIActived is fired by onLevelLoadingStarted, breaking the contract of this handler.
                // because of this, we need to know the difference between a valid invocation of this
                // handler by the engine, or the fake invocation in the loading handler below.

                // If it's an invokation from below, then the UI is already active. In this case,
                // we don't want to do anything here, otherwise the
                // router will try to transtition to the index route with an animation just before
                // it is told to transition again to the empty route without a transition by onLevelLoadingStarted.
                // the fact that the router is already transitioning to index with a transition delays
                // the real immediate transition to empty for the loading screen that we actually want
                // and produces visual artifacts.

                // only unhide the header and route to index if this is either the initial load of the ui,
                // or if the UI is not already active
                if (_isInitialLoad) {
                    introGate.runWhenSmooth(function () {
                        header.hide = false;
                        router.setRoute(mainMenuIndexRoute.name);
                    });
                } else {
                    header.hide = false;
                    router.setRoute(pendingRouteName || mainMenuIndexRoute.name);
                }
            }

            pendingRouteName = "";

            // The engine may bring the UI up partway through a load. Unless the loading
            // screen is repainted during it, it is only seen as the load ends.
            if (isLoadingLevel && !_loadingScreenShownTime && BlackMesaEngine.shouldUpdateProgressBar) {
                _loadingScreenShownTime = Date.now();
            }

            appRoot.visible = true;

            // The console stays open while the menu is hidden, as the VGUI one did.
            if (devConsole.state === "opened") {
                devConsole.refocus();
            } else {
                appRoot.forceActiveFocus();
            }

            if (BlackMesaEngine.maxClients < 2 && !BlackMesaEngine.isLevelMainMenuBackground && BlackMesaEngine.isInGame) {
                BlackMesaEngine.executeClientCommandUnrestricted("setpause nomsg");
            }
        }

        onGameUIHidden: {
            introGate.cancel();
            didLoadLevel = false;

            // The end of a load: the loading screen stays up and fades out once the
            // frames are smooth (the first ones after a load hitch). Hidden again
            // meanwhile, it goes at once.
            if (isFadingOutLoad) {
                if (_hasLoadFadeStarted) {
                    endLoadFadeOut();
                    return;
                }

                _hasLoadFadeStarted = true;
                BlackMesaEngine.releaseInputFromGameUI();

                if (BlackMesaEngine.maxClients < 2 && !BlackMesaEngine.isLevelMainMenuBackground && BlackMesaEngine.isInGame) {
                    BlackMesaEngine.executeClientCommandUnrestricted("unpause nomsg");
                }

                introGate.runWhenSmooth(function () {
                    loadFadeOut.start();
                });
                return;
            }

            appRoot.visible = false;
            // hide the header because the header will transition in and out when hidden, as well
            // as fade with appRoot
            // don't hide the footer because the footer never transitions. it will fade with appRoot.
            header.hide = true;
            // appRoot is already invisible, so switch to empty immediately. An animated
            // switch would still be running if the menu is reopened right away: the menu
            // would be seen sliding out, and only then drop back in.
            router.setRoute(emptyRoute.name, true);
            BlackMesaEngine.releaseInputFromGameUI();

            if (BlackMesaEngine.maxClients < 2 && !BlackMesaEngine.isLevelMainMenuBackground && BlackMesaEngine.isInGame) {
                BlackMesaEngine.executeClientCommandUnrestricted("unpause nomsg");
            }
        }

        // Messages from the game (proxyui_message.h in the game lists them). The ones
        // that ask for something to be shown pick the page here; the team state is
        // kept in BlackMesaUtils. Unknown ones are left alone.
        onMessageReceived: {
            switch (message.id) {
            case "teamSelectionRequested":
                showRequestedPage(Routes.team.name);
                break;
            }
        }

        onLevelLoadingStarted: {
            // A load while the last one's loading screen fades out: as if it had gone.
            endLoadFadeOut();

            pendingRouteName = "";
            loadStatusText = "";
            downloadFile = "";
            BlackMesaEngine.executeClientCommandUnrestricted("unpause nomsg");
            // Whether this load gets the Qt loading screen, or defers to the in-game HUD.
            // It has to include appRoot.visible: shouldUpdateProgressBar makes the engine
            // repaint the screen while loading, and repainting with the UI hidden leaves a
            // black screen (the engine's own loading plaque is wiped by the first repaint).
            var showLoadingScreen = (showProgressDialog || BlackMesaEngine.isLevelMainMenuBackground || BlackMesaEngine.levelNameShort.length === 0)
                && appRoot.visible;

            //TODO: this is not good. don't cross event handlers...
            //      this is the reason that nasty if/else in the actived handler is there.
            if (showLoadingScreen) {
                BlackMesaEngine.gameUIActived();

                if (!_loadingScreenShownTime) {
                    _loadingScreenShownTime = Date.now();
                }
            }

            // A save loads without a level name; use the one asked for. A connection
            // names its map later, in a second call once the server info arrived, or
            // never if it fails: one joined from a server list uses the list's map until
            // then (BlackMesaUtils.connectingServerMap).
            const connectingMap = BlackMesaUtils.connectingServerMap;

            if (levelName && connectingMap && levelName.toLowerCase() !== connectingMap.toLowerCase()) {
                // The server changed its map since the list was read.
                footer.levelName = "";
                loadingTip = null;
                BlackMesaUtils.connectingServerMap = levelName;
            }

            const namedMap = levelName || BlackMesaUtils.connectingServerMap;
            var loadingMap = namedMap || requestedLoadMap;

            if (!levelName && connectingMap && !loadStatusText) {
                loadStatusText = BlackMesaEngine.getLocalizedString("#LoadingProgress_Connecting");
            }

            // A save the engine loads by itself (quickload, the reload after dying,
            // "load" in the console) names no level until late in the load, and the
            // last level's image would show until then. Mostly it is the latest save,
            // so its thumbnail and chapter show; with none, no image rather than a
            // wrong one. The real map corrects the chapter image.
            if (!loadingMap && showProgressDialog && !isBackgroundLevel) {
                const saves = BlackMesaUtils.getSaveGames();

                loadingMap = saves.length ? saves[0].map : "";
                wallpaper.saveThumbnailSource = saves.length ? saves[0].thumbnail || "" : "";
                loadingSaveMap = loadingMap;

                if (!loadingMap) {
                    wallpaper.clearBackgroundImage();
                }
            }

            // A guessed save that wasn't the one loading: its thumbnail goes, and the
            // chapter image of the map named shows.
            if (levelName && loadingSaveMap && levelName.toLowerCase() !== loadingSaveMap.toLowerCase()) {
                wallpaper.saveThumbnailSource = "";
                loadingSaveMap = "";
            }

            wallpaper.updateBackgroundImage(loadingMap);

            // A multiplayer map's own name (maps/<map>.txt); a server's map without one goes
            // by its file name. The menu's background level has none, and the pages that
            // start a chapter or a save name it themselves.
            if (namedMap && !footer.levelName && !isBackgroundLevel) {
                footer.levelName = BlackMesaUtils.readMapInfo(namedMap).name
                    || (namedMap === BlackMesaUtils.connectingServerMap ? namedMap : "");
            }

            // Multiplayer maps (those with a maps/<map>.txt) get a game tip, as with
            // the old loading dialog. A connection not joined from a list names its map
            // only in its second call; the first one starts without a tip.
            if (!namedMap) {
                loadingTip = null;
            } else if (!loadingTip && BlackMesaUtils.readMapInfo(namedMap).images.length) {
                loadingTip = BlackMesaUtils.randomLoadingTip();

                // The fade-in after the load shows the same tip (bm_loadfadepanel.cpp).
                if (loadingTip) {
                    BlackMesaEngine.setConsoleVariableAsString("bm_loading_screen_hint_title", loadingTip.title);
                    BlackMesaEngine.setConsoleVariableAsString("bm_loading_screen_hint_body", loadingTip.text);
                }
            }

            BlackMesaEngine.shouldUpdateProgressBar = showLoadingScreen;
            BlackMesaEngine.releaseInputFromGameUI();

            isInGame = false
            isLoadingLevel = true
            isStartingLoad = false
            startLoadTimeout.stop();
            wallpaper.showImage = true
            wallpaper.showExtras = false
            autoBackgroundMusicTimer.stop();
            introGate.cancel();
            router.setRoute(emptyRoute.name, true);
            header.hide = true
        }

        onLevelLoadingFinished: {
            var isLevelMainMenuBackground, currentLevelName;

            // A load into a game that showed the loading screen fades it out over the
            // game (onGameUIHidden), so it is left as it is until then.
            const fadesOut = isError !== true && appRoot.visible && BlackMesaEngine.isInGame
                && !BlackMesaEngine.isLevelMainMenuBackground && !pendingRouteName
                && _loadingScreenShownTime > 0 && Date.now() - _loadingScreenShownTime >= minimumFadedLoadTime;

            _loadingScreenShownTime = 0;

            // isLoadingLevel first: the other way round, the mark's condition (showMark)
            // was briefly true, still "loading" but no longer the first load, and the
            // mark flashed up and faded out as the menu appeared.
            wallpaper.forceMarkFadeOut = appRoot.visible
            isLoadingLevel = false
            _isInitialLoad = false
            wallpaper.forceMarkFadeOut = false
            didLoadLevel = true
            isInGame = !_isInitialLoad && !BlackMesaEngine.isLevelMainMenuBackground
            appRoot.requestedLoadMap = "";
            BlackMesaUtils.connectingServerMap = "";

            if (!fadesOut) {
                clearLoadingScreen();
            }

            footer.isInGame = BlackMesaEngine.isInGame && !BlackMesaEngine.isLevelMainMenuBackground;

            isLevelMainMenuBackground = BlackMesaEngine.isLevelMainMenuBackground;
            currentLevelName = BlackMesaEngine.levelName;
            isInMultiplayerMode = BlackMesaEngine.isInGame && BlackMesaEngine.isInMultiplayerMode;

            // if there was an error, raise the error flag.
            // note that the "isError" variable name comes from BlackMesaUIInstance.cpp
            if ( isError === true ) {
                // fill the error string.  note that the "failureReason" variable name comes from BlackMesaUIInstance.cpp
                // The engine reports some reasons as localization tokens.
                levelLoadingFinished_FailureReason = failureReason.charAt(0) === "#"
                    ? BlackMesaEngine.getLocalizedString(failureReason)
                    : failureReason;
                // show the error message in an Alert box.
                alertLoadFailed.show();
                loadingErrorFlag = true;
                didLoadLevel = false;
                isInGame = false;
            } else if (isLevelMainMenuBackground) {
                BlackMesaEngine.grabInputForGameUI();

                if (Theme.overrides.noBackgroundLevel) {
                    BlackMesaUtils.stopBackgroundLevel();
                }

                introGate.runWhenSmooth(function () {
                    // Already started if the level was unloaded in the meantime.
                    Sound.ensureMusic();
                    header.hide = false;
                    router.setRoute(mainMenuIndexRoute.name);
                    wallpaper.updateBackgroundImage(BlackMesaEngine.mainMenuBackgroundName);
                });
            } else if (pendingRouteName) {
                // The game keeps the UI up to show a page right after the load (the team
                // page, see ProxyGameUI::OnLevelLoadingFinished), so go from the loading
                // screen straight to it. The engine won't hide and reactivate the UI, so
                // this does what onGameUIActived would.
                didLoadLevel = false;
                isInGame = true;
                header.hide = false;
                Sound.stopMusic();
                BlackMesaEngine.grabInputForGameUI();

                if (devConsole.state === "opened") {
                    devConsole.refocus();
                } else {
                    appRoot.forceActiveFocus();
                }

                router.setRoute(pendingRouteName);
                pendingRouteName = "";
            } else if (fadesOut) {
                didLoadLevel = false;
                isInGame = false;
                Sound.stopMusic();
                isFadingOutLoad = true;
                _hasLoadFadeStarted = false;
            } else {
                didLoadLevel = false;
                isInGame = false;
                header.hide = false;
                Sound.stopMusic();
                router.setRoute(mainMenuIndexRoute.name);
                wallpaper.updateBackgroundImage(BlackMesaEngine.mainMenuBackgroundName);
            }
        }

        onDisconnectedFromServer: {
            endLoadFadeOut();

            footer.isInGame = appRoot.isInGame = BlackMesaEngine.isInGame && !BlackMesaEngine.isLevelMainMenuBackground
            isInMultiplayerMode = false
            pendingRouteName = ""

            // Back at a menu with no level (Theme.overrides.noBackgroundLevel): nothing
            // will load and start the music, and the disconnect may have stopped it.
            if (BlackMesaUtils.isLeavingForMenuWithoutLevel) {
                BlackMesaUtils.isLeavingForMenuWithoutLevel = false;
                Sound.ensureMusic();
            }

            // Without a level running there is nothing behind the menu. Show the menu
            // background image until "startupmenu" (if the engine runs it, e.g. not in
            // developer mode) has loaded the background level, which hides it again.
            // Loading a map or save also disconnects, before the load starts when it was
            // asked for here (ui_leaveserver) and maybe after it otherwise: keep the
            // loading screen's chapter image then.
            if (!isLoadingLevel && !requestedLoadMap) {
                wallpaper.updateBackgroundImage(BlackMesaEngine.mainMenuBackgroundName);
                wallpaper.showImage = true;
                wallpaper.showExtras = true;

                // The team page only makes sense on a server, and its Cancel hides the
                // UI, which the engine refuses without a game: dropped while it was up
                // (e.g. kicked, or the server shut down), the player would be stuck.
                if (router.currentRoute && router.currentRoute.name === Routes.team.name) {
                    header.hide = false;
                    router.setRoute(mainMenuIndexRoute.name);
                }
            }
        }

        // The engine reports each step of a load or connection with a localization token
        // ("#LoadingProgress_Connecting"), and each file it downloads from a server as
        // "Downloading <path>" with that download's progress, which would otherwise send
        // the load's bar backwards.
        onUpdateProgressValue: {
            const download = /^Downloading (.+)$/.exec(statusText);

            if (download) {
                appRoot.downloadFile = download[1];
                appRoot.downloadPercent = progressValue;
                return;
            }

            appRoot.downloadFile = "";
            appRoot.loadPercent = progressValue;

            // Some updates only move the bar; keep the last step's text then.
            if (statusText.length > 0) {
                appRoot.loadStatusText = statusText.charAt(0) === "#"
                    ? BlackMesaEngine.getLocalizedString(statusText)
                    : statusText;
            }
        }
    }

    Timer {
        id: autoBackgroundMusicTimer
        interval: 1250
        repeat: false
        running: true
        triggeredOnStart: false

        // TODO: again, ...bitfucking
        onTriggered: {
            // In this order, as at the end of a load (onLevelLoadingFinished).
            isLoadingLevel = false;
            _isInitialLoad = false;
            introGate.runWhenSmooth(function () {
                header.hide = false;
                wallpaper.showExtras = true;
                router.setRoute(mainMenuIndexRoute.name);
                wallpaper.updateBackgroundImage(BlackMesaEngine.mainMenuBackgroundName);
                // Not restarted: after a theme switch the music may already be playing.
                Sound.ensureMusic();
            });
        }
    }

    // Starts the menu intro once the engine is presenting frames steadily.
    // Qt only runs between engine frames, but its animations follow the clock: while the
    // engine is still busy (loading the background level, its first frames), an intro
    // started right away would finish before a single frame of it is shown. This timer
    // only ticks when Qt gets to run, so steady ticks mean the menu is actually on screen.
    Timer {
        id: introGate

        readonly property int maximumTickGap: 50        // ms; a longer gap is a hitch
        readonly property int requiredSteadyTicks: 8    // ~130 ms of steady frames
        readonly property int maximumWait: 5000         // ms; start anyway after this

        property var pendingIntro: null
        property real lastTickTime: 0
        property real waitStartTime: 0
        property int steadyTicks: 0

        function runWhenSmooth(intro) {
            pendingIntro = intro;
            steadyTicks = 0;
            lastTickTime = waitStartTime = Date.now();
            restart();
        }

        function cancel() {
            stop();
            pendingIntro = null;
        }

        interval: 16
        repeat: true

        onTriggered: {
            var now = Date.now();

            steadyTicks = now - lastTickTime <= maximumTickGap ? steadyTicks + 1 : 0;
            lastTickTime = now;

            if (steadyTicks >= requiredSteadyTicks || now - waitStartTime >= maximumWait) {
                var intro = pendingIntro;
                cancel();

                if (intro) {
                    intro();
                }
            }
        }
    }

    Connections {
        target: router

        onCurrentRouteChanged: {
            if (router.currentRoute && router.currentRoute.name !== emptyRoute.name) {
                appRoot.hasShownMenu = true;
            }
        }
    }

    DevConsole {
        id: devConsole

        z: 1500 // above the alerts
    }
    // Alert reporting loading error failed
    Alert { id: alertLoadFailed
        titleText: BlackMesaEngine.getLocalizedString("#BlackMesaUI_Error")
        messageText: levelLoadingFinished_FailureReason

        // B closes it too, as its only action.
        actions: [
            AlertAction {
                role: "accept"
                text: BlackMesaEngine.getLocalizedString("#GameUI_OK")
                onTriggered: {
                    levelLoadingFinished_FailureReason = ""; // reset variable
                    alertLoadFailed.hide();
                }
            }
        ]
    }
}
