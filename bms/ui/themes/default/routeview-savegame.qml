import QtQuick 2.9
import CrowbarCollective 1.0

RouteView { id: saveGame
    property var selectedModel

    // The footer shows its Delete hint only while there is a save to delete
    // (the first card creates a new save).
    readonly property bool hasDeletableSaves: saveGameCarousel.levels.count > 1

    Carousel { id: saveGameCarousel
        itemComponent: CarouselLoadGameItem {
            buttonText: model.buttonText
            thumbnailUrl: model.thumbnailUrl
            chapterName: model.chapterName
            date: Theme.getDateTimeString(model.date)
            saveType: model.saveType
            buttonType: model.buttonType
            onSelected: {
                if (model.savename) {
                    selectedModel = model;
                    confirmOverwriteAlert.show(model);
                } else {
                    saveGame.saveGameRequest(null);
                }
            }

            // same action than onSelected
            onSelectedWithDoubleClick: {
                if (model.savename) {
                    selectedModel = model;
                    confirmOverwriteAlert.show(model);
                } else {
                    saveGame.saveGameRequest(null);
                }
            }

            secondaryButtonVisible: !!model.savename
            secondaryIconSource: "image://game/ui/themes/default/images/trash-icon.png"

            onSelectedSecondary: {
                saveGame.selectedModel = model
                confirmDeleteAlert.show()
            }
        }

        levels: ListModel {
            Component.onCompleted: {
                var data = BlackMesaUtils.getSaveGames(),
                    overwriteButtonText = L10n.strings.buttons.overwriteSave,
                    createSaveButtonText = L10n.strings.buttons.createSave,
                    newSaveText = L10n.strings.labels.newSave

                append({
                    date: null,
                    saveType: "",
                    savename: "",
                    chapterName: newSaveText,
                    thumbnailUrl: "image://game/ui/themes/default/images/newSaveThumbnail.png",
                    buttonText: createSaveButtonText,
                    buttonType: "cta"
                });

                data.forEach(function (save) {
                    if (!save.savename.match(/^(autosave|quick)\d*$/)) {
                        append({
                            savename: save.savename,
                            chapterName: save.chapterName,
                            date: save.dateCreated,
                            thumbnailUrl: save.thumbnail,
                            saveType: save.type,
                            buttonText: overwriteButtonText,
                            buttonType: "warning"
                        });
                    }
                });
            }
        }
    }

    Alert { id: confirmOverwriteAlert
        titleText: L10n.strings.headers.overwriteSaveConfirmation
        messageText: L10n.strings.modalMessages.overwriteSaveConfirmation
        actions: [
            AlertAction {
                role: "accept"
                text: L10n.strings.buttons.overwriteSave
                destructive: true
                onTriggered: {
                    confirmOverwriteAlert.hide();
                    saveGame.saveGameRequest(selectedModel.savename);
                    selectedModel = null;
                }
            },
            AlertAction {
                role: "cancel"
                text: L10n.strings.buttons.cancel
                onTriggered: confirmOverwriteAlert.hide()
            }
        ]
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
                        saveGameCarousel.levels.clear()
                        saveGameCarousel.levels.Component.completed()
                    }

                    selectedModel = null;
                    confirmDeleteAlert.hide()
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
