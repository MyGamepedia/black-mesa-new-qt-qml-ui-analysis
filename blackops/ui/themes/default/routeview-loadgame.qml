import QtQuick 2.9
import CrowbarCollective 1.0

RouteView { id: loadGame
    property var selectedModel

    // The footer shows its Delete hint only while there is a save to delete.
    readonly property bool hasDeletableSaves: loadGameCarousel.levels.count > 0

    Carousel { id: loadGameCarousel
        itemComponent: CarouselLoadGameItem {
            buttonText: model.buttonText
            thumbnailUrl: model.thumbnailUrl
            chapterName: model.chapterName
            date: Theme.getDateTimeString(model.date).replace(/:\d{2}$/, "")
            saveType: model.saveType
            onSelected:                loadGame.loadGameRequest(model)
            onSelectedWithDoubleClick: loadGame.loadGameRequest(model)

            secondaryButtonVisible: true
            secondaryIconSource: "image://game/ui/themes/default/images/trash-icon.png"

            onSelectedSecondary: {
                loadGame.selectedModel = model
                confirmDeleteAlert.show()
            }
        }

        levels: ListModel {
            Component.onCompleted: {
                BlackMesaUtils.getSaveGames().forEach(function (save) {
                    append({
                        savename: save.savename,
                        // The loading screen shows this map's chapter (main.qml, onLoadGameRequest).
                        map: save.map,
                        chapter: save.chapter,
                        chapterName: save.chapterName,
                        date: save.dateCreated,
                        thumbnailUrl: save.thumbnail,
                        saveType: save.type,
                        buttonText: L10n.strings.buttons.resume
                    });
                });
            }
        }
    }

    Alert { id: confirmDeleteAlert
        titleText: L10n.strings.headers.deleteSaveConfirmation
        messageText: L10n.strings.modalMessages.deleteSaveConfirmation
        actions: [
            AlertAction {
                role: "accept"
                text: L10n.strings.buttons.deleteSave
                destructive: true
                onTriggered: {
                    if (BlackMesaEngine.removeSaveEntry(selectedModel.savename)) {
                        loadGameCarousel.levels.clear()
                        loadGameCarousel.levels.Component.completed()
                    }

                    selectedModel = null;
                    confirmDeleteAlert.hide()

                    // Nothing left to load: back to the menu, where Load Game is now disabled.
                    if (loadGameCarousel.levels.count === 0) {
                        loadGame.routeRequest(Routes.back.name)
                    }
                }
            },
            AlertAction {
                role: "cancel"
                text: L10n.strings.buttons.cancel
                onTriggered: confirmDeleteAlert.hide()
            }
        ]
    }
}
