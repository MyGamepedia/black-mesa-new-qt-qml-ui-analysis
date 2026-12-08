import QtQuick 2.9
import CrowbarCollective 1.0

Item { id: footer
    signal routeRequest(string routeName)

    // The key bindings page restores its defaults when the footer asks for it.
    signal restoreDefaultsRequest()

    // The credits page plays the credits level.
    signal playCreditsRequest()

    property Route currentRoute

    // The page on screen; pages that batch their changes (video, audio) expose
    // hasPendingChanges / applyChanges() / discardChanges().
    property var currentPage

    readonly property bool _isBatchPage: !!currentPage && currentPage.hasPendingChanges !== undefined
    readonly property bool _hasPendingChanges: _isBatchPage && currentPage.hasPendingChanges
    property bool isLoading: false
    property bool showLoadingProgress: true
    // The hint bar fades in with the main menu at startup instead of appearing on its
    // own before it (with blank glyphs while PromptFont is still loading).
    property bool showHints: true
    property string levelName: ""
    property bool isInGame: false
    property real loadPercent: 0
    // What the load is doing, and the file being downloaded from the server ("" when
    // none) with its own progress (main.qml, onUpdateProgressValue).
    property string loadStatusText: ""
    property string downloadFile: ""
    property real downloadPercent: 0

    property int footerHeight: Math.ceil(72 * Theme.heightScale)

    property int hintBarHeight: Math.ceil(61 * Theme.heightScale)
    property int hintBarBottomMargin: Math.ceil(29 * Theme.heightScale)
    property int hintBarPadding: Math.ceil(24 * Theme.heightScale)
    property int hintSpacing: Math.ceil(28 * Theme.heightScale)
    // Transparent-to-orange run in front of the hints.
    property int hintBarFadeWidth: Math.ceil(100 * Theme.heightScale)

    property int levelNameFontSize: Math.ceil(72 * Theme.heightScale)

    // don't show the back button if we're on the empty route or the index route.
    // all other routes can be popped
    property bool _showBackButton: currentRoute.name !== Routes.index.name && currentRoute.name !== Routes.empty.name

    // only show the back to game button if we are in-game at at the index route or empty route
    property bool _showBackToGameButton: isInGame && (currentRoute.name === Routes.index.name || currentRoute.name === Routes.empty.name)

    // Label of the A / Enter hint: what selecting does on the current page.
    property string _selectLabel: {
        // Pages whose A / Enter depends on the selection, e.g. the add-ons list.
        if (currentPage && currentPage.selectActionLabel) {
            return currentPage.selectActionLabel;
        }

        switch (currentRoute.name) {
        case Routes.newgame.name: return BlackMesaEngine.getLocalizedString("#GameUI_Start");
        case Routes.customgame.name: return L10n.strings.buttons.startGame;
        case Routes.loadgame.name: return L10n.strings.buttons.resume;
        case Routes.savegame.name: return L10n.strings.buttons.save;
        case Routes.join.name:
        case Routes.favorites.name:
        case Routes.recent.name:
        case Routes.team.name: return L10n.strings.menus.join;
        default: return L10n.strings.navigation.select;
        }
    }

    // The key bindings page edits and clears bindings from the footer.
    property bool _showBindingButtons: currentRoute.name === Routes.bindings.name

    // The credits page plays the credits level from the footer, when its credits.json
    // names one.
    property bool _showCreditsButton: currentRoute.name === Routes.credits.name
        && !!currentPage && !!currentPage.creditsLevel

    // Saves can be deleted from the load / save pages, while they list any.
    property bool _showDeleteButton: (currentRoute.name === Routes.loadgame.name || currentRoute.name === Routes.savegame.name)
        && !!currentPage && !!currentPage.hasDeletableSaves

    // Server lists (component-server-browser.qml) refresh from the footer.
    readonly property bool _isServerListPage: !!currentPage && typeof currentPage.refreshServers === "function"

    // Favorite: the selected server on the server lists (on the Recent tab, take it
    // off the list), or the server the game is on in the pause menu. Pages set
    // favoriteActionLabel while there is one, and do it in processFavoriteAction().
    readonly property string _favoriteLabel: !!currentPage && currentPage.favoriteActionLabel ? currentPage.favoriteActionLabel : ""

    // The team page goes back to the game, leaving the team as it is.
    property bool _isTeamPage: currentRoute.name === Routes.team.name

    // The main menu's hints without the bar behind them (Theme.overrides).
    readonly property bool _plainHints: Theme.overrides.plainMenuHints && currentRoute.name === Routes.index.name

    width: parent.width
    height: footerHeight

    anchors.bottom: parent.bottom

    // Input hints in an orange bar at the bottom right: select, delete, and quit / back.
    Component { id: menuFooter
        Item {
            anchors.fill: parent

            // The bar's background is one gradient: transparent on the left, building
            // up to full orange under the hints on the right.
            Item { id: hintBar
                opacity: showHints ? 1.0 : 0.0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 250 } }

                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.bottomMargin: hintBarBottomMargin
                width: hints.width + hintBarPadding * 2 + hintBarFadeWidth
                height: hintBarHeight
                clip: true

                // Rectangle gradients are vertical; rotated by -90 degrees its top
                // (transparent) end is on the left. It is a few pixels taller than the
                // bar and clipped by it: rotating around a half-pixel center would
                // otherwise leave a 1px gap along the top.
                Rectangle {
                    visible: !_plainHints
                    anchors.centerIn: parent
                    width: parent.height + 4
                    height: parent.width
                    rotation: -90
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(Theme.colors.highlight.r, Theme.colors.highlight.g, Theme.colors.highlight.b, 0.0) }
                        GradientStop { position: 0.77; color: Qt.rgba(Theme.colors.highlight.r, Theme.colors.highlight.g, Theme.colors.highlight.b, 0.8) }
                        GradientStop { position: 1.0; color: Theme.colors.highlight }
                    }
                }

                Row { id: hints
                    anchors.right: parent.right
                    anchors.rightMargin: hintBarPadding
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: hintSpacing

                    // On pages that batch their changes, Enter / A applies them (utils.qml
                    // falls back to the "apply" action), so this hint says so.
                    FooterHint {
                        objectName: _isBatchPage ? "ui:btn:action[apply]" : ""
                        // Nothing to select while the team page waits on the server, or
                        // when the page says so (hasSelectAction: the theme in use).
                        visible: !(_isTeamPage && currentPage && currentPage.isWaitingOnChoice)
                            && !(currentPage && currentPage.hasSelectAction === false)
                        clickable: _hasPendingChanges
                        gamepadButton: "A_BUTTON"
                        key: "ENTER"
                        isControllerUsed: BlackMesaUtils.isControllerUsed
                        label: {
                            if (_hasPendingChanges) {
                                return L10n.strings.buttons.applyChanges;
                            }

                            if (_showBindingButtons) {
                                // With a controller: its buttons, in Steam's binding panel.
                                return BlackMesaUtils.isControllerUsed
                                    ? L10n.strings.options.labels.binding_edit_controller
                                    : L10n.strings.options.labels.binding_edit;
                            }

                            return _selectLabel;
                        }
                        onClicked: {
                            if (_hasPendingChanges) {
                                currentPage.applyChanges();
                            }
                        }
                    }

                    // Video / audio: throw away the changes not applied yet (X).
                    FooterHint {
                        objectName: "ui:btn:action[discardchanges]"
                        visible: _hasPendingChanges
                        gamepadButton: "X_BUTTON"
                        key: "X"
                        isControllerUsed: BlackMesaUtils.isControllerUsed
                        label: L10n.strings.buttons.discardChanges
                        onClicked: currentPage.discardChanges()
                    }

                    FooterHint {
                        objectName: "ui:btn:action[clear]"
                        // Keys only: Steam keeps the controller's buttons.
                        visible: _showBindingButtons && !BlackMesaUtils.isControllerUsed
                        gamepadButton: "X_BUTTON"
                        key: "DEL"
                        isControllerUsed: BlackMesaUtils.isControllerUsed
                        label: L10n.strings.options.labels.binding_clear
                        onClicked: BlackMesaUtils.processClearAction()
                    }

                    FooterHint {
                        objectName: "ui:btn:action[pageaction]"
                        visible: _showCreditsButton
                        gamepadButton: "Y_BUTTON"
                        key: "Y"
                        isControllerUsed: BlackMesaUtils.isControllerUsed
                        label: L10n.strings.credits.playCredits
                        onClicked: footer.playCreditsRequest()
                    }

                    FooterHint {
                        objectName: "ui:btn:action[defaults]"
                        visible: _showBindingButtons && !BlackMesaUtils.isControllerUsed
                        gamepadButton: "Y_BUTTON"
                        key: "Y"
                        isControllerUsed: BlackMesaUtils.isControllerUsed
                        label: L10n.strings.options.labels.binding_defaults
                        onClicked: footer.restoreDefaultsRequest()
                    }

                    FooterHint {
                        objectName: "ui:btn:action[favorite]"
                        visible: _favoriteLabel !== ""
                        gamepadButton: "STICK1"
                        key: "F"
                        isControllerUsed: BlackMesaUtils.isControllerUsed
                        label: _favoriteLabel
                        onClicked: currentPage.processFavoriteAction()
                    }

                    FooterHint {
                        objectName: "ui:btn:action[refresh]"
                        visible: _isServerListPage
                        gamepadButton: "BACK"
                        key: "R"
                        isControllerUsed: BlackMesaUtils.isControllerUsed
                        label: L10n.strings.menus.refresh
                        onClicked: currentPage.refreshServers()
                    }

                    FooterHint {
                        objectName: "ui:btn:action[delete]"
                        visible: _showDeleteButton
                        gamepadButton: "X_BUTTON"
                        key: "DEL"
                        isControllerUsed: BlackMesaUtils.isControllerUsed
                        label: BlackMesaEngine.getLocalizedString("#GameUI_Delete")
                        onClicked: BlackMesaUtils.processDeleteAction()
                    }

                    // Main menu outside of a game: B / Backspace opens the quit dialog.
                    FooterHint {
                        objectName: "ui:btn:action[quit]"
                        visible: !_showBackButton && !_showBackToGameButton
                        gamepadButton: "B_BUTTON"
                        key: "BACKSPACE"
                        isControllerUsed: BlackMesaUtils.isControllerUsed
                        label: L10n.strings.buttons.quit
                        onClicked: footer.routeRequest(Routes.quit.name)
                    }

                    // Everywhere else: back to the previous page, or back to the game.
                    FooterHint {
                        objectName: "ui:btn:action[back]"
                        visible: _showBackButton || _showBackToGameButton
                        gamepadButton: "B_BUTTON"
                        key: "BACKSPACE"
                        isControllerUsed: BlackMesaUtils.isControllerUsed
                        label: {
                            if (_isTeamPage) {
                                return L10n.strings.buttons.cancel;
                            }

                            return _showBackButton ? L10n.strings.buttons.back : L10n.strings.buttons.backToGame;
                        }
                        onClicked: {
                            if (_isTeamPage && !BlackMesaEngine.isInGame) {
                                // No game to go back to (dropped from the server): the
                                // engine would not hide the UI.
                                footer.routeRequest(Routes.index.name);
                            } else if (_isTeamPage) {
                                BlackMesaEngine.executeClientCommand('gameui_hide');
                            } else if (currentRoute.name === Routes.host.name
                                    || (currentRoute.name === Routes.character.name && !isInGame)) {
                                // Opened from a server list tab; go back there. In a game
                                // the character page comes from the pause menu instead.
                                footer.routeRequest(BlackMesaUtils.lastServerListRoute);
                            } else if (currentRoute.name === Routes.customgame.name) {
                                // Opened from the Installed add-ons tab, which it replaced.
                                footer.routeRequest(Routes.addons.name);                            } else if (_showBackButton) {
                                footer.routeRequest(Routes.back.name);
                            } else {
                                BlackMesaEngine.executeClientCommand('gameui_hide');
                            }
                        }
                    }
                }
            }
        }
    }

    // no animations in loading footer. the engine uses too many resources
    // and animations become jittery or are passed over all together
    //
    // The loading screen: the chapter or map name large at the bottom right, under it
    // the menu's orange hint bar with what the load is doing and a spinner, and a thin
    // bar along the bottom edge of the screen for the load, with a thinner white one
    // above it for a file being downloaded from the server. The game's first load (the
    // menu's background level) shows only "Loading" and the bar.
    Component { id: loadingFooter
        Item {
            anchors.fill: parent

            Item { id: loadingStatusBar
                // What the load is doing ("Connecting to server") or which file it is
                // downloading, with how far along it is. Without either, "Loading".
                readonly property bool isDownloading: showLoadingProgress && downloadFile !== ""
                readonly property bool hasStatus: isDownloading || (showLoadingProgress && loadStatusText !== "")

                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.bottomMargin: hintBarBottomMargin
                width: loadingStatus.width + hintBarPadding * 2 + hintBarFadeWidth
                height: hintBarHeight
                clip: true

                // As the menu's hint bar (see there).
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.height + 4
                    height: parent.width
                    rotation: -90
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(Theme.colors.highlight.r, Theme.colors.highlight.g, Theme.colors.highlight.b, 0.0) }
                        GradientStop { position: 0.77; color: Qt.rgba(Theme.colors.highlight.r, Theme.colors.highlight.g, Theme.colors.highlight.b, 0.8) }
                        GradientStop { position: 1.0; color: Theme.colors.highlight }
                    }
                }

                Row { id: loadingStatus
                    anchors.right: parent.right
                    anchors.rightMargin: hintBarPadding
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Math.ceil(12 * Theme.heightScale)

                    // Without the trailing dots: the spinner says it is working.
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, Math.ceil(900 * Theme.heightScale))
                        elide: Text.ElideMiddle
                        text: (loadingStatusBar.isDownloading
                                ? L10n.strings.loading.downloading.arg(downloadFile)
                                : loadingStatusBar.hasStatus ? loadStatusText : L10n.strings.loading.loadingLevel)
                            .replace(/[.…]+$/, "")
                        font.family: Theme.fonts.bold
                        font.bold: true
                        font.pixelSize: Math.ceil(21 * Theme.heightScale)
                        font.capitalization: Font.AllUppercase
                        color: Theme.colors.buttonText
                    }

                    Text {
                        visible: loadingStatusBar.hasStatus
                        anchors.verticalCenter: parent.verticalCenter
                        text: Math.floor((loadingStatusBar.isDownloading ? downloadPercent : loadPercent) * 100) + "%"
                        font.family: Theme.fonts.bold
                        font.bold: true
                        font.pixelSize: Math.ceil(21 * Theme.heightScale)
                        color: Theme.colors.buttonText
                        opacity: 0.8
                    }

                    Spinner {
                        anchors.verticalCenter: parent.verticalCenter
                        size: Math.ceil(44 * Theme.heightScale)

                        // The spinner image is orange, like the bar behind it.
                        color: Theme.colors.buttonText
                    }
                }
            }

            // The chapter or map being loaded.
            Text {
                visible: showLoadingProgress && levelName !== ""
                anchors.right: parent.right
                anchors.rightMargin: hintBarPadding
                anchors.bottom: loadingStatusBar.top
                anchors.bottomMargin: Math.ceil(8 * Theme.heightScale)
                width: Math.min(implicitWidth, parent.width - hintBarPadding * 2)
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignRight
                text: levelName
                font.family: Theme.fonts.bold
                font.bold: true
                font.pixelSize: levelNameFontSize
                font.capitalization: Font.AllUppercase
                color: Theme.colors.buttonText
            }

            // The load, along the bottom edge of the screen.
            Rectangle { id: loadProgressBar
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                width: parent.width * loadPercent
                height: Math.ceil(14 * Theme.heightScale)
                color: Theme.colors.highlight
            }

            // A file being downloaded from the server, just above the load's bar.
            Rectangle {
                visible: loadingStatusBar.isDownloading
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.bottomMargin: loadProgressBar.height + Math.max(2, Math.ceil(3 * Theme.heightScale))
                width: parent.width * downloadPercent
                height: Math.max(2, Math.ceil(5 * Theme.heightScale))
                color: Theme.colors.buttonText
                opacity: 0.8
            }
        }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: isLoading ? loadingFooter : menuFooter
    }
}
