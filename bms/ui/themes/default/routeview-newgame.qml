import QtQuick 2.9
import CrowbarCollective 1.0

RouteView {
    id: newGame
    Carousel {
        id: newGameCarousel

        // Only the official campaign is listed here (mod campaigns are on the Add-ons
        // page), so its file is read directly instead of parsing every campaign.
        property var campaign: {
            try {
                return JSON.parse(BlackMesaEngine.readAllText("campaigns/blackmesa.json", "GAME"));
            } catch (error) {
                console.warn("New Game: can't read campaigns/blackmesa.json: " + error);
                return null;
            }
        }

        // Chapters beyond this number are locked (the engine raises it as the player progresses).
        property int officialChaptersUnlockedCount: Math.max(1, BlackMesaEngine.getConsoleVariableAsInt("sv_unlockedchapters"))

        Component.onCompleted: {
            if (!campaign || !campaign.chapters) {
                return;
            }

            campaign.chapters.forEach(function (item) {
                levels.append(item)
            })

            reset()

            if (levels.count === 1) {
                newGame.loadMapRequest(
                            campaign.chapters[0].levelName,
                            BlackMesaEngine.getLocalizedString(campaign.chapters[0].title))
            }
        }

        itemComponent: CarouselNewGameItem {
            property string localizedTitle: BlackMesaEngine.getLocalizedString(model.title)

            buttonText: L10n.strings.buttons.startGame

            isLocked: (index + 1) > newGameCarousel.officialChaptersUnlockedCount

            thumbnailUrl: model.imageSource
            chapterName: localizedTitle
            chapterNumber: (index + 1)

            onSelected: {
                if (!isLocked) {
                    newGame.loadMapRequest(model.levelName, localizedTitle)
                }
            }
            onSelectedWithDoubleClick: selected()

            type: BlackMesaEngine.getLocalizedString("#GameUI_Chapter")
        }

        levels: ListModel {}
    }
}
