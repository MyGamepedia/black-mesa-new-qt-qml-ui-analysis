import QtQuick 2.9
import CrowbarCollective 1.0

Item { id: footer
    signal routeRequest(string routeName)

    property Route currentRoute
    property bool isLoading: false
    property bool showLoadingProgress: true
    property string levelName: ""
    property bool isInGame: false
    property real loadPercent: 0
    property string loadStatusText: ""
    property string downloadFile: ""
    property real downloadPercent: 0

    readonly property bool exitConfirmationOpen: !!currentRoute && (
        currentRoute.name === Routes.quit.name
        || currentRoute.name === Routes.savebeforequit.name
        || currentRoute.name === Routes.backtoblackmesa.name
        || currentRoute.name === Routes.savebeforeblackmesa.name)

    property int footerHeight: Math.ceil(72 * Theme.heightScale)
    property int footerMargin: Math.ceil(32 * Theme.widthScale)
    property int compassIconDimension: Math.ceil(40 * Theme.heightScale)
    property int discordLinkWidth: Math.ceil(180 * Theme.widthScale)
	property int discordLinkHeight: Math.ceil(40 * Theme.heightScale)

    property int progressBarHeight: Math.ceil(16 * Theme.heightScale)
    property int progressBarWidth: Math.ceil(1000 * Theme.widthScale)
    property int loadingLabelFontSize: Math.ceil(40 * Theme.widthScale)
    property int levelNameFontSize: Math.ceil(68 * Theme.widthScale)
    property int levelNameMarginBottom: Math.ceil(24 * Theme.heightScale)
    property int loadingQuoteFontSize: Math.ceil(24 * Theme.heightScale)

    // don't show the back button if we're on the empty route or the index route.
    // all other routes can be popped
    property bool _showBackButton: currentRoute.name !== Routes.index.name && currentRoute.name !== Routes.empty.name

    // only show the back to game button if we are in-game at at the index route or empty route
    property bool _showBackToGameButton: isInGame && (currentRoute.name === Routes.index.name || currentRoute.name === Routes.empty.name)

    width: parent.width
    height: isLoading ? Math.ceil(260 * Theme.heightScale) : footerHeight

    anchors.bottom: parent.bottom

    Rectangle { id: letterboxBackground
        visible: !footer.isLoading
        anchors.fill: parent
        color: Theme.colors.subNavBackground
        opacity: Theme.opacity.subNav
    }

    Component { id: menuFooter
        Item {
            anchors.fill: parent
            // A confirmation owns input until its Cancel/Save/Exit action is chosen.
            // Disabling the parent also prevents hover highlights behind the dialog.
            enabled: !footer.exitConfirmationOpen

            Item {
                anchors.fill: parent

                anchors.leftMargin: footerMargin
                anchors.rightMargin: footerMargin

                Item { id: iconDpad
                    width: footer.height
                    height: footer.height
                    anchors.verticalCenter: parent.verticalCenter

                    Image {
                        source: "image://game/ui/themes/default/images/compass.png"
                        asynchronous: true

                        height: compassIconDimension
                        width: compassIconDimension

                        fillMode: Image.Stretch
                        anchors.centerIn: parent
                    }
                }

                LetterboxButton {
                    id: id_btn_quit
                    objectName: "ui:btn:action[quit]"
                    text: L10n.strings.buttons.quit
                    height: footer.height
                    anchors.left: iconDpad.right
                    anchors.verticalCenter: parent.verticalCenter

                    selected: currentRoute.name === Routes.quit.name
                        || currentRoute.name === Routes.savebeforequit.name
                    onClicked: {
                        if (footer.exitConfirmationOpen) return;
                        if ( isInGame ) {
                            footer.routeRequest(Routes.savebeforequit.name)
                        } else {
                            footer.routeRequest(Routes.quit.name)
                        }
                    }
                }

                LetterboxButton {
                    id: id_btn_blackmesa
                    objectName: "ui:btn:action[basegame]"
                    text: L10n.strings.buttons.backToBlackMesa
                    height: footer.height
                    anchors.left: id_btn_quit.right
                    anchors.verticalCenter: parent.verticalCenter
                    selected: currentRoute.name === Routes.backtoblackmesa.name
                        || currentRoute.name === Routes.savebeforeblackmesa.name
                    onClicked: {
                        if (footer.exitConfirmationOpen) return;
                        footer.routeRequest(isInGame
                            ? Routes.savebeforeblackmesa.name : Routes.backtoblackmesa.name);
                    }
                }

                LetterboxButton {
                    id: id_btn_back
                    objectName: "ui:btn:action[back]"
                    visible: _showBackButton || _showBackToGameButton
                    text: _showBackButton ? L10n.strings.buttons.back : L10n.strings.buttons.backToGame
                    height: footer.height
                    anchors.left: id_btn_blackmesa.right
                    anchors.verticalCenter: parent.verticalCenter

                    onClicked: {
                        if (footer.exitConfirmationOpen) return;
                        if (_showBackButton) {
                            footer.routeRequest(Routes.back.name);
                        } else {
                            BlackMesaEngine.executeClientCommand('gameui_hide');
                        }
                    }
                }

                MenuNavGuide {
                    id: menuNavGuide
                    objectName: "ui:footer:navguide"
                    // Fit the hints into the space left by the three footer buttons.
                    readonly property real availableWidth: Math.max(0, parent.width
                        - (id_btn_back.visible ? id_btn_back.x + id_btn_back.width
                            : id_btn_blackmesa.x + id_btn_blackmesa.width)
                        - 16 * Theme.widthScale)
                    scale: Math.min(1, availableWidth / width)
                    transformOrigin: Item.Right

                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                }

                // Discord group link
                /*Item {
                    id: discordLinkItem
                    width: discordLinkWidth
                    height: discordLinkHeight

                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right

                    MouseArea {
                        id: discordLinkArea
                        hoverEnabled: true
                        anchors.fill: parent
                        onEntered: function() {
                            Sound.playEffect(Theme.sounds.buttonFocused);
                        }
                        onClicked: function() {
                            // Click sound before open discord link
                            Sound.playEffect(Theme.sounds.buttonClicked);
                            BlackMesaUtils.setTimeout(function() {
                                // Open discord link here
                                Qt.openUrlExternally(BlackMesaUtils.discordLink)
                            }, 500);
                        }
                    }

                    Image {
                        source: discordLinkArea.containsMouse ? "image://game/ui/themes/default/images/discord-purple.png" : "image://game/ui/themes/default/images/discord-white.png"
                        asynchronous: true

                        height: discordLinkHeight
                        width: discordLinkWidth

                        mipmap: false
                        smooth: true

                        fillMode: Image.PreserveAspectFit

                        anchors.verticalCenter: parent.verticalCenter
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                }*/
            }
        }
    }

    Component { id: loadingFooter
        LoadingPanel {
            anchors.fill: parent
            showDetails: footer.showLoadingProgress
            loadPercent: footer.loadPercent
            levelName: footer.levelName
            statusText: footer.loadStatusText
            downloadFile: footer.downloadFile
            downloadPercent: footer.downloadPercent
        }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: isLoading ? loadingFooter : menuFooter
    }
}
