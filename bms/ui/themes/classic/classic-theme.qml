pragma Singleton

import QtQuick 2.9
import "../default"

// Looks of the classic main menu (routeview-index.qml). Sizes are at 1920x1080.
QtObject {
    readonly property QtObject colors: QtObject {
        readonly property color label: "#e5af14"
        readonly property color labelHighlighted: "white"
        readonly property color description: "#6e6e6e"
        readonly property color descriptionHighlighted: "#b4b4b4"
    }

    // The game's DIN fonts (resource/). Like Theme.fonts, the families switch only once
    // both are loaded; text the fonts lack falls back to the default theme's.
    readonly property QtObject fonts: QtObject {
        readonly property QtObject _loaders: QtObject {
            readonly property FontLoader dinBold: FontLoader {
                source: "vfs:///resource/din-bold.ttf"
            }
            readonly property FontLoader dinPro: FontLoader {
                source: "vfs:///resource/dinpro.ttf"
            }
        }

        readonly property bool ready: _loaders.dinBold.status !== FontLoader.Loading
            && _loaders.dinPro.status !== FontLoader.Loading

        function _family(loader, fallback) {
            return ready && loader.name.length > 0 ? loader.name + ", " + fallback : fallback;
        }

        // din-bold.ttf is the bold weight (700) of the "DIN" family: set font.bold with it.
        readonly property string label: _family(_loaders.dinBold, Theme.fonts.bold)
        readonly property string description: _family(_loaders.dinPro, Theme.fonts.regular)
    }
}
