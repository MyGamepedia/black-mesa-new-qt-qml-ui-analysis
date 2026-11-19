import QtQuick 2.9
import CrowbarCollective 1.0

// Chapter / campaign card: "CHAPTER 3" under the title.
CarouselItem {
    property int chapterNumber: 0
    property string type: BlackMesaEngine.getLocalizedString("#GameUI_Chapter")

    subtitle: type + " " + chapterNumber.toString()
}
