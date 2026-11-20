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
    property bool isLoadingLevel: true
    property bool isStartingLoad: false
    readonly property bool showsLoadingScreen: isLoadingLevel || isStartingLoad
    property bool didLoadLevel: false
    property bool isInGame: false
    property bool isInMultiplayerMode: false
    property bool isSaving: false
    readonly property bool waitingForSaveExit: saveExitTimer.command !== ""
    property bool _isInitialLoad: true
    property bool isBackgroundLoad: true
    property string activeLoadingMap: ""
    property bool hasReceivedLoadEvent: false
    property bool loadingErrorFlag: false
    property string levelLoadingFinished_FailureReason: ""
    property real loadPercent: 0
    property string loadStatusText: ""
    property string downloadFile: ""
    property real downloadPercent: 0
    property string requestedLoadMap: ""
    property string loadingSaveMap: ""
    property string pendingLoadKind: ""
    property string pendingLoadName: ""
    property bool isLensFlareEditorOpen: false
    property bool isMenuBlocked: false

    Binding { target: Theme; property: "widthScale"; value: appRoot.width / 1920 }
    Binding { target: Theme; property: "heightScale"; value: appRoot.height / 1080 }
    onWidthChanged: { Theme.rootWidth = width; wallpaper.updateBackgroundImage(); }
    onHeightChanged: { Theme.rootHeight = height; wallpaper.updateBackgroundImage(); }

    opacity: waitingForSaveExit ? 0 : 1
    enabled: !waitingForSaveExit
    focus: true
    visible: true
    onVisibleChanged: BlackMesaEngine.rootPanelVisibility = visible
    // Blur the rendered game in the engine; Qt has no access to the game frame.
    // HCADR's lens flare editor needs an unobscured view of the level.
    readonly property bool blursGame: isInGame && visible && !showsLoadingScreen && !isLensFlareEditorOpen && !waitingForSaveExit
    onBlursGameChanged: BlackMesaUtils.sendMessage({ id: "setBackgroundBlur", isEnabled: blursGame })

    Component.onCompleted: {
        forceActiveFocus();
        BlackMesaUtils.sendMessage({ id: "setBackgroundBlur", isEnabled: blursGame });
    }
    Component.onDestruction: BlackMesaUtils.sendMessage({ id: "setBackgroundBlur", isEnabled: false })

    Keys.onPressed: {
        if (BlackMesaUtils.disableUINavigation || showsLoadingScreen)
            return;
        // Text fields handle letters and editing keys before menu shortcuts.
        var item = Window.activeFocusItem;
        if (item && item.cursorPosition !== undefined && item.readOnly === false
                && event.key >= Qt.Key_Space && event.key <= Qt.Key_ydiaeresis)
            return;
        BlackMesaUtils.navigationUIHandle(event);
    }

    function focusMenuOrConsole() {
        if (devConsole.state === "opened") devConsole.refocus();
        else appRoot.forceActiveFocus();
    }

    function saveBeforeExit(command) {
        if (waitingForSaveExit) return;
        // Keep a transparent root rendering so Qt's animation-based timer keeps ticking
        // after gameui_hide. The save thumbnail sees neither the menu nor its blur.
        saveExitTimer.command = command;
        appRoot.isSaving = true;
        appRoot.visible = true;
        BlackMesaUtils.saveGame(null, function () { saveExitTimer.start(); });
    }

    Timer {
        id: saveExitTimer
        property string command: ""
        interval: 1500
        repeat: false
        onTriggered: {
            // Keep the root transparent until the queued exit/changegame takes effect.
            BlackMesaEngine.executeClientCommandUnrestricted(command);
        }
    }

    function clearLoadingScreen() {
        wallpaper.loadingImageSource = "";
        requestedLoadMap = "";
        activeLoadingMap = "";
        loadingSaveMap = "";
        pendingLoadKind = "";
        pendingLoadName = "";
        loadPercent = 0;
        loadStatusText = "";
        downloadFile = "";
        downloadPercent = 0;
        footer.levelName = "";
    }

    // Keep the selected artwork up across disconnect and the later loading events.
    function prepareSelectedLoad(filename, title, imageSource, kind, mapName) {
        if (!filename || isStartingLoad || (isLoadingLevel && !_isInitialLoad)) return;
        _isInitialLoad = false;
        isBackgroundLoad = BlackMesaUtils.isBackgroundMap(mapName);
        isLoadingLevel = false;
        isStartingLoad = true;
        requestedLoadMap = mapName || "";
        activeLoadingMap = requestedLoadMap;
        loadingSaveMap = kind === "save" ? requestedLoadMap : "";
        pendingLoadKind = kind;
        pendingLoadName = filename;
        wallpaper.loadingImageSource = imageSource || "";
        wallpaper.showImage = true;
        wallpaper.showExtras = false;
        footer.levelName = isBackgroundLoad ? "" : title || "";
        loadPercent = 0;
        loadStatusText = "";
        downloadFile = "";
        appRoot.visible = true;
        header.hide = true;
        router.setRoute(emptyRoute.name, true);
        autoBackgroundMusicTimer.stop();
        BlackMesaEngine.executeClientCommandUnrestricted("gameui_preventescape");
        // Draw the loading screen before asking the engine to leave the current level.
        startSelectedLoad.restart();
    }

    Timer {
        id: startSelectedLoad
        interval: 50
        onTriggered: {
            BlackMesaEngine.executeClientCommandUnrestricted("gameui_allowescape");
            startLoadTimeout.restart();
            if (pendingLoadKind === "save") BlackMesaUtils.loadGame(pendingLoadName);
            else BlackMesaUtils.loadMap(pendingLoadName);
        }
    }

    Timer {
        id: startLoadTimeout
        interval: 10000
        onTriggered: {
            if (!isStartingLoad) return;
            isStartingLoad = false;
            clearLoadingScreen();
            wallpaper.showExtras = true;
            header.hide = false;
            router.setRoute(mainMenuIndexRoute.name);
            focusMenuOrConsole();
        }
    }

    Wallpaper {
        id: wallpaper
        anchors.fill: parent
        visible: !appRoot.isLensFlareEditorOpen
        showSkrim: !appRoot.isLensFlareEditorOpen && !showsLoadingScreen
            && (isInGame || router.currentRoute !== Routes.index)
        darkenSkrim: isInGame
        suppressAnimations: showsLoadingScreen || appRoot.isLensFlareEditorOpen
    }

    GridLayout {
        visible: !appRoot.isLensFlareEditorOpen && !showsLoadingScreen
        width: parent.width
        height: parent.height - footer.footerHeight
        flow: GridLayout.TopToBottom
        rows: 2
        rowSpacing: 0
        columnSpacing: 0

        Header {
            id: header
            hide: true
            z: 10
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

            onLoadGameRequest: prepareSelectedLoad(savegame.savename, savegame.mapTitle ||
                BlackMesaUtils.getChapterTitleFromMapName(savegame.map || "") || savegame.chapterName,
                savegame.thumbnailUrl || savegame.thumbnail || "", "save", savegame.map || "")
            onLoadMapRequest: prepareSelectedLoad(filename, mapname, imageSource, "map", filename)
            onSaveGameRequest: {
                appRoot.isSaving = true;
                appRoot.visible = false;
                BlackMesaUtils.saveGame(filename, function () { appRoot.isSaving = false; });
            }
        }
    }

    Footer {
        id: footer
        visible: !appRoot.isLensFlareEditorOpen
        z: 10
        isLoading: appRoot.showsLoadingScreen
        currentRoute: router.currentRoute
        isInGame: appRoot.isInGame
        loadPercent: appRoot.loadPercent
        loadStatusText: appRoot.loadStatusText
        downloadFile: appRoot.downloadFile
        downloadPercent: appRoot.downloadPercent
        showLoadingProgress: !appRoot.isBackgroundLoad
        onRouteRequest: router.setRoute(routeName)
    }

    MouseArea {
        enabled: InputBindingsManager.isBinding
        anchors.fill: parent
        hoverEnabled: InputBindingsManager.isBinding
        acceptedButtons: Qt.AllButtons
        z: 2000
        onWheel: InputBindingsManager.handleBindingResponse({
            key: InputBindingsManager.mouseMap[wheel.angleDelta.y > 0 ? 'wheelUp' : 'wheelDown']
        })
        onClicked: InputBindingsManager.handleBindingResponse({
            key: InputBindingsManager.mouseMap[mouse.button], code: mouse.button
        })
    }

    Connections {
        target: BlackMesaEngine
        ignoreUnknownSignals: true

        onKeyCaptured: {
            if (InputBindingsManager.isBinding) {
                InputBindingsManager.handleBindingResponse({
                    key: BlackMesaEngine.keyButtonCodeToString(keyButtonCode), code: keyButtonCode
                });
            } else if (InputBindingsManager.isSelected && keyButtonCode === BlackMesaEngine.KEY_ESCAPE) {
                InputBindingsManager.clearSelection();
            }
        }

        onGameUIActived: {
            if (waitingForSaveExit) {
                BlackMesaEngine.releaseInputFromGameUI();
                return;
            }
            BlackMesaEngine.grabInputForGameUI();
            isInGame = BlackMesaEngine.isInGame && !BlackMesaEngine.isLevelMainMenuBackground && !showsLoadingScreen;
            isInMultiplayerMode = isInGame && BlackMesaEngine.isInMultiplayerMode;
            if (!showsLoadingScreen && (!appRoot.visible || loadingErrorFlag)) {
                loadingErrorFlag = false;
                header.hide = false;
                router.setRoute(mainMenuIndexRoute.name);
            }
            appRoot.visible = true;
            focusMenuOrConsole();
            if (BlackMesaEngine.maxClients < 2 && isInGame)
                BlackMesaEngine.executeClientCommandUnrestricted("setpause nomsg");
        }

        onGameUIHidden: {
            if (waitingForSaveExit) {
                BlackMesaEngine.rootPanelVisibility = true;
                BlackMesaEngine.releaseInputFromGameUI();
                BlackMesaEngine.executeClientCommandUnrestricted("unpause nomsg");
                return;
            }
            // Disconnecting for a selected load may hide the menu before loading starts.
            if (showsLoadingScreen) return;
            didLoadLevel = false;
            lensFlareEditor.resetEditorData();
            lensFlareEditor.state = "closed";
            lensFlareEditor.ownedUI = false;
            lensFlareEditor._savedShowExtras = false;
            appRoot.isLensFlareEditorOpen = false;
            appRoot.visible = false;
            header.hide = true;
            router.setRoute(emptyRoute.name, true);
            BlackMesaEngine.releaseInputFromGameUI();
            if (BlackMesaEngine.maxClients < 2 && !BlackMesaEngine.isLevelMainMenuBackground && BlackMesaEngine.isInGame)
                BlackMesaEngine.executeClientCommandUnrestricted("unpause nomsg");
        }

        onLevelLoadingStarted: {
            // The engine can repeat this event with an empty name or a transient false
            // background flag. Keep the known destination until a real map replaces it.
            var incomingMap = levelName || requestedLoadMap || activeLoadingMap;
            if (isBackgroundLevel || BlackMesaUtils.isBackgroundMap(incomingMap)) {
                isBackgroundLoad = true;
            } else if (incomingMap || pendingLoadKind) {
                isBackgroundLoad = false;
            }
            activeLoadingMap = incomingMap;
            if (isBackgroundLoad) footer.levelName = "";
            hasReceivedLoadEvent = true;
            autoBackgroundMusicTimer.stop();
            startLoadTimeout.stop();
            BlackMesaEngine.executeClientCommandUnrestricted("unpause nomsg");
            var showProgress = showProgressDialog || isBackgroundLevel || appRoot.visible || isStartingLoad
                || BlackMesaEngine.levelNameShort.length === 0;
            BlackMesaEngine.shouldUpdateProgressBar = showProgress;
            if (showProgress) appRoot.visible = true;

            // The explicit selection wins over the engine's sometimes late map name.
            var loadingMap = requestedLoadMap || levelName;
            if (!requestedLoadMap && !pendingLoadKind && !isBackgroundLoad && loadingMap) {
                var chapter = BlackMesaUtils.chapterOfMap(loadingMap);
                wallpaper.loadingImageSource = chapter ? BlackMesaUtils.chapterImageSource(chapter) : "";
                if (!footer.levelName) footer.levelName = BlackMesaUtils.getChapterTitleFromMapName(loadingMap);
            }
            if (isBackgroundLoad && !requestedLoadMap && !pendingLoadKind) wallpaper.loadingImageSource = "";
            wallpaper.updateBackgroundImage(loadingMap);
            isInGame = false;
            isLoadingLevel = true;
            isStartingLoad = false;
            loadPercent = 0;
            loadStatusText = "";
            downloadFile = "";
            wallpaper.showImage = true;
            wallpaper.showExtras = false;
            router.setRoute(emptyRoute.name, true);
            header.hide = true;
            // Advice is clickable while the visible loading screen owns mouse input.
            if (showProgress && !_isInitialLoad) BlackMesaEngine.grabInputForGameUI();
            else BlackMesaEngine.releaseInputFromGameUI();
        }

        onLevelLoadingFinished: {
            BlackMesaEngine.shouldUpdateProgressBar = false;
            isLoadingLevel = false;
            isStartingLoad = false;
            _isInitialLoad = false;
            didLoadLevel = true;
            clearLoadingScreen();
            isInMultiplayerMode = BlackMesaEngine.isInGame && BlackMesaEngine.isInMultiplayerMode;
            isInGame = BlackMesaEngine.isInGame && !BlackMesaEngine.isLevelMainMenuBackground;
            wallpaper.showImage = false;
            wallpaper.showExtras = true;
            wallpaper.updateBackgroundImage(BlackMesaEngine.mainMenuBackgroundName);
            if (isError) {
                levelLoadingFinished_FailureReason = failureReason.charAt(0) === "#"
                    ? BlackMesaEngine.getLocalizedString(failureReason) : failureReason;
                loadingErrorFlag = true;
                didLoadLevel = false;
                isInGame = false;
                wallpaper.showImage = true;
                header.hide = false;
                router.setRoute(mainMenuIndexRoute.name);
                alertLoadFailed.show();
            } else if (BlackMesaEngine.isLevelMainMenuBackground) {
                BlackMesaEngine.executeClientCommandUnrestricted("unpause nomsg");
                Sound.startMusic();
                header.hide = false;
                router.setRoute(mainMenuIndexRoute.name);
                BlackMesaEngine.grabInputForGameUI();
                focusMenuOrConsole();
            } else {
                Sound.stopMusic();
                // The engine hides the UI after a successful load; Esc rebuilds the pause page.
                header.hide = true;
                router.setRoute(emptyRoute.name, true);
            }
        }

        onDisconnectedFromServer: {
            isInGame = false;
            isInMultiplayerMode = false;
            if (!showsLoadingScreen && !requestedLoadMap) {
                wallpaper.updateBackgroundImage(BlackMesaEngine.mainMenuBackgroundName);
                wallpaper.showImage = true;
                wallpaper.showExtras = true;
            }
        }

        onUpdateProgressValue: {
            if (!pendingLoadKind && (!activeLoadingMap || BlackMesaUtils.isBackgroundMap(activeLoadingMap))
                    && BlackMesaUtils.isBackgroundMap(BlackMesaEngine.levelNameShort)) {
                isBackgroundLoad = true;
            }
            if (isBackgroundLoad) footer.levelName = "";
            // Saves/console loads may reveal their map only halfway through loading.
            // Explicit chapter selections retain the campaign title supplied by the card.
            if (!isBackgroundLoad && pendingLoadKind !== "map") {
                var loadedMap = requestedLoadMap || BlackMesaEngine.levelNameShort;
                if (loadedMap && !/^background/i.test(loadedMap))
                    footer.levelName = BlackMesaUtils.getChapterTitleFromMapName(loadedMap);
            }
            var download = /^Downloading (.+)$/.exec(statusText || "");
            if (download) {
                downloadFile = download[1];
                downloadPercent = Math.max(0, Math.min(1, progressValue));
            } else {
                downloadFile = "";
                loadPercent = Math.max(0, Math.min(1, progressValue));
                if (statusText && statusText.length)
                    loadStatusText = statusText.charAt(0) === "#"
                        ? BlackMesaEngine.getLocalizedString(statusText) : statusText;
            }
        }
    }

    // When a theme is loaded after the background level, its load signals have passed.
    Timer {
        id: autoBackgroundMusicTimer
        interval: 1250
        running: true
        onTriggered: {
            if (hasReceivedLoadEvent || isStartingLoad) return;
            isLoadingLevel = false;
            _isInitialLoad = false;
            isInGame = BlackMesaEngine.isInGame && !BlackMesaEngine.isLevelMainMenuBackground;
            wallpaper.showImage = !BlackMesaEngine.isInGame;
            wallpaper.showExtras = true;
            wallpaper.updateBackgroundImage(BlackMesaEngine.mainMenuBackgroundName);
            header.hide = false;
            router.setRoute(mainMenuIndexRoute.name);
            if (!isInGame) Sound.startMusic();
        }
    }

    DevConsole { id: devConsole; z: 1500 }
    LensFlareEditor { id: lensFlareEditor }

    Alert {
        id: alertLoadFailed
        titleText: BlackMesaEngine.getLocalizedString("#BlackMesaUI_Error")
        messageText: levelLoadingFinished_FailureReason
        buttons: VisualItemModel {
            DefaultButton {
                objectName: "ui:btn:action[apply]"
                text: BlackMesaEngine.getLocalizedString("#GameUI_OK")
                onClicked: { levelLoadingFinished_FailureReason = ""; alertLoadFailed.hide(); }
            }
        }
    }
}
