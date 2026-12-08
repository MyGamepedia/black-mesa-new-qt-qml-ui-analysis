import QtQuick 2.9
import CrowbarCollective 1.0

// New Custom Game: the chapters of the add-on picked on the Installed page
// (BlackMesaUtils.customCampaign), laid out as the New Game page.
RouteView {
    id: customGame

    readonly property var campaign: BlackMesaUtils.customCampaign

    Carousel {
        id: chapterCarousel

        Component.onCompleted: {
            const chapters = customGame.campaign && customGame.campaign.chapters ? customGame.campaign.chapters : [];

            chapters.forEach(function (item) {
                levels.append({
                    title: item.title || "",
                    imageSource: item.imageSource || "",
                    levelName: item.levelName || ""
                });
            });
        }

        itemComponent: Component {
            CarouselNewGameItem {
                property string localizedTitle: BlackMesaEngine.getLocalizedString(model.title)

                buttonText: L10n.strings.buttons.startGame

                isLocked: false

                thumbnailUrl: model.imageSource
                thumbnailSourceWidth: itemWidth
                chapterName: localizedTitle
                chapterNumber: (index + 1)

                onSelected: {
                    if (model.levelName !== "") {
                        customGame.loadMapRequest(model.levelName, localizedTitle);
                    }
                }
                onSelectedWithDoubleClick: selected()

                type: BlackMesaEngine.getLocalizedString("#GameUI_Chapter")
            }
        }

        levels: ListModel {}
    }
}
