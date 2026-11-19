pragma Singleton

import QtQuick 2.9
import CrowbarCollective 1.0

QtObject {
    property int rootWidth
    property int rootHeight

    property real widthScale
    property real heightScale

    // What a theme built on this one changes: the "overrides" object of its
    // ui/themes/<name>.json. main.qml loads them as each theme starts, 
    // replacing the previous theme's; a key left out keeps the default. 
    // A new override is one property below plus where it is used.
    readonly property QtObject overrides: QtObject {
        property var values: ({})
        // The theme the values came from, for its own files.
        property string themeName: ""

        // Its own pages by route name (Routes), as URLs; a route left out keeps the
        // default page. In the JSON, files in the theme's folder:
        // "pages": { "credits": "credits.qml" }. "mainMenuPage" is the "index" page.
        readonly property var pages: _resolvePages(values)
        // A still image covering the background level while out of a game (an image URL),
        // or a list of them to pick one from at random each time the theme starts.
        readonly property string menuBackground: _pickMenuBackground(values.menuBackground)
        // The main menu's input hints without the orange bar behind them.
        readonly property bool plainMenuHints: !!values.plainMenuHints
        // false leaves the accent colour out of the dark shading behind the menu.
        readonly property bool menuTint: values.menuTint !== false
        // A theme's own accent colour (colors.highlight); unset keeps the mesa orange.
        readonly property color accent: values.accent || "transparent"
        // The menu without the engine's background level: it is unloaded once loaded,
        // and not loaded again when leaving a game (a still menuBackground covers it).
        readonly property bool noBackgroundLevel: !!values.noBackgroundLevel
        // Sounds by their name in Theme.sounds (buttonFocused, buttonClicked, music1,
        // music2), as paths under sound/, e.g. "sounds": { "buttonClicked": "common/launch_select2.wav" }.
        readonly property var sounds: values.sounds || ({})
        // Strings by the token default's l10n.qml asks for, to a token of the game's own,
        // e.g. "strings": { "#QTUI_Quit_Quote01": "#MYGAME_Quit_Quote01" } (L10n.getString).
        readonly property var strings: values.strings || ({})
        // A game with no multiplayer: its menus and options leave multiplayer out.
        readonly property bool singleplayerOnly: !!values.singleplayerOnly

        readonly property bool hasAccent: accent.a > 0

        function _resolvePages(themeValues) {
            var files = {};
            var resolved = {};

            if (typeof themeValues.pages === "object" && themeValues.pages !== null) {
                Object.keys(themeValues.pages).forEach(function(routeName) {
                    files[routeName] = themeValues.pages[routeName];
                });
            }

            if (themeValues.mainMenuPage) {
                files.index = themeValues.mainMenuPage;
            }

            Object.keys(files).forEach(function(routeName) {
                if (files[routeName]) {
                    resolved[routeName] = Qt.resolvedUrl("../" + themeName + "/" + files[routeName]);
                }
            });

            return resolved;
        }

        function _pickMenuBackground(value) {
            if (Array.isArray(value)) {
                return value.length ? value[Math.floor(Math.random() * value.length)] : "";
            }

            return value || "";
        }

        // Loads the overrides of the theme named; none when its JSON has no
        // "overrides" (the default theme) or can't be read.
        function load(name) {
            const fileName = "ui/themes/" + name + ".json";
            const text = BlackMesaEngine.readAllText(fileName, "GAME");
            var themeValues = {};

            if (text) {
                try {
                    const theme = JSON.parse(text);

                    if (theme && typeof theme.overrides === "object" && theme.overrides !== null) {
                        themeValues = theme.overrides;
                    }
                } catch (error) {
                    console.warn("Theme: can't read " + fileName + ": " + error);
                }
            }

            // A missing page would leave its route blank (no menu at all, for the main menu).
            function hasFile(file) {
                return typeof file === "string" && file.length > 0
                    && BlackMesaEngine.listDirectoryEntries("ui/themes/" + name + "/" + file, "GAME").length > 0;
            }

            if (themeValues.mainMenuPage && !hasFile(themeValues.mainMenuPage)) {
                console.warn("Theme: " + name + " has no " + themeValues.mainMenuPage + "; using the default main menu");
                delete themeValues.mainMenuPage;
            }

            if (typeof themeValues.pages === "object" && themeValues.pages !== null) {
                Object.keys(themeValues.pages).forEach(function(routeName) {
                    if (!hasFile(themeValues.pages[routeName])) {
                        console.warn("Theme: " + name + " has no " + themeValues.pages[routeName] + "; using the default " + routeName + " page");
                        delete themeValues.pages[routeName];
                    }
                });
            }

            themeName = name;
            values = themeValues;
        }
    }

    readonly property QtObject dictionary: QtObject {
        readonly property string brazilian: "pt_BR"
        readonly property string bulgarian: "bg_BG"
        readonly property string czech: "cs_CS"
        readonly property string danish: "da_DK"
        readonly property string dutch: "nl_NL"
        readonly property string english: "en_US"
        readonly property string finnish: "fi_FI"
        readonly property string french: "fr_FR"
        readonly property string german: "de_DE"
        readonly property string greek: "el_GR"
        readonly property string hungarian: "hu_HU"
        readonly property string italian: "it_IT"
        readonly property string japanese: "ja_JP"
        readonly property string korean: "ko_KR"
        readonly property string koreana: "ko_KR"
        readonly property string norwegian: "no_NO"
        readonly property string polish: "pl_PL"
        readonly property string portuguese: "pt_PT"
        readonly property string romanian: "ro_RO"
        readonly property string russian: "ru_RU"
        readonly property string schinese: "zh_CN"
        readonly property string spanish: "es_ES"
        readonly property string swedish: "sv_SE"
        readonly property string tchinese: "zh_CN"
        readonly property string thai: "th_TH"
        readonly property string turkish: "tr_TR"
        readonly property string ukrainian: "uk_UA"
    }

    function getDateTimeString(date) {
        var localeName = dictionary[BlackMesaEngine.getConsoleVariableAsString("cl_language")] || "C";
        return date && date.toLocaleString(Qt.locale(localeName), BlackMesaEngine.getLocalizedString("#BlackMesaUI_Generic_DateFormat")) || "";
    }

    readonly property QtObject colors: QtObject {
        readonly property color highlight: overrides.hasAccent ? overrides.accent : "#e47125"
        readonly property color text: "white"
        readonly property color buttonText: "white"
        readonly property color headerText: "white"
        readonly property color dimmedText: "#888888"
        readonly property color dimmedSlider: "#aaaaaa"
        readonly property color subNavBackground: "#111111"
        readonly property color skrim: "#2d2d2d"
        readonly property color modalBackground: "#222222"
        readonly property color warning: "#c72424"
        readonly property color warningText: "black"
    }

    readonly property QtObject opacity: QtObject {
        readonly property real subNav: 0.5
        readonly property real mainNav: 0.75
        readonly property real modal: 0.95
        readonly property real modalHeader: 0.85
        readonly property real modalSkrim: 0.9
        readonly property real pageSkrimLight: 0.75
        // Lighter over the game: the engine blurs it, and the blur has to show through.
        readonly property real pageSkrimInGame: 0.3
    }

    readonly property QtObject sounds: QtObject {
        readonly property string buttonFocused: overrides.sounds.buttonFocused || "common/launch_glow1.wav"
        readonly property string buttonClicked: overrides.sounds.buttonClicked || "bms_objects/clickbeep/beep1.wav"
        readonly property string music1: _music(overrides.sounds.music1 || "ui/gamestartup_1.wav")
        readonly property string music2: _music(overrides.sounds.music2 || "ui/gamestartup_2.wav")

        // Ambient (music) files need a leading '#' (cf. CHAR_DRYMIX in snd_dma.cpp);
        // added here so a theme's music works with or without it.
        function _music(fileName) {
            return fileName.charAt(0) === "#" ? fileName : "#" + fileName;
        }
    }

    readonly property QtObject fonts: QtObject {
        readonly property QtObject _loaders: QtObject {
			readonly property FontLoader firaMonoRegular: FontLoader { 
				source: "vfs:///ui/themes/default/fonts/firamono-regular.ttf"
			}
			readonly property FontLoader notoSansLight: FontLoader { 
				source: "vfs:///ui/themes/default/fonts/notosans-light.ttf"
			}
            readonly property FontLoader notoSansBold: FontLoader { 
				source: "vfs:///ui/themes/default/fonts/notosans-bold.ttf"
			}
            readonly property FontLoader notoSansRegular: FontLoader { 
				source: "vfs:///ui/themes/default/fonts/notosans-regular.ttf"
			}
            readonly property FontLoader notoSansCJKLight: FontLoader { 
				source: "vfs:///ui/themes/default/fonts/notosanscjkjp-light.otf"
			}
            readonly property FontLoader notoSansCJKBold: FontLoader { 
				source: "vfs:///ui/themes/default/fonts/notosanscjkjp-bold.otf"
			}
            readonly property FontLoader notoSansCJKRegular: FontLoader { 
				source: "vfs:///ui/themes/default/fonts/notosanscjkjp-regular.otf"
			}
            // Button glyphs (prompts.qml).
            readonly property FontLoader promptFont: FontLoader {
                source: "vfs:///ui/themes/default/fonts/promptfont.ttf"
            }
        }

        // The loaders finish one by one, and every family name that changes makes Qt
        // look fonts up and lay out all text again, which takes about half a second
        // each time (the menu took ~4 s to appear). So every family below keeps its
        // fallback until all the fonts are done, then they all switch at once.
        // A font that failed to load counts as done (its family is then skipped).
        readonly property bool ready: [
            _loaders.firaMonoRegular, _loaders.notoSansLight, _loaders.notoSansBold,
            _loaders.notoSansRegular, _loaders.notoSansCJKLight, _loaders.notoSansCJKBold,
            _loaders.notoSansCJKRegular, _loaders.promptFont
        ].every(function (loader) { return loader.status !== FontLoader.Loading; })

        // Never an empty family: DirectWrite warns about the "MS Sans Serif" bitmap font
        // it falls back to then.
        function _families(names, fallback) {
            var loaded = ready ? names.filter(function (name) { return name.length > 0; }) : [];
            return loaded.length > 0 ? loaded.join(", ") : fallback;
        }

        readonly property string devConsole: _families([_loaders.firaMonoRegular.name], "Consolas")
        readonly property string prompt: _families([_loaders.promptFont.name], "Segoe UI")
        readonly property string light: _families([_loaders.notoSansCJKLight.name, _loaders.notoSansLight.name], "Segoe UI")
        readonly property string bold: _families([_loaders.notoSansCJKBold.name, _loaders.notoSansBold.name], "Segoe UI")
        readonly property string regular: _families([_loaders.notoSansCJKRegular.name, _loaders.notoSansRegular.name], "Segoe UI")
    }

    readonly property QtObject devConsole: QtObject {
        readonly property QtObject colors: QtObject {
            readonly property color background: "#d0202020"
            readonly property color message: "lightgray"
            readonly property color inputText: "#ffd0d0d0";

            readonly property color suggestionsBackground: "#f0181818"
            readonly property color suggestionsBorder: "#40ffffff"
            readonly property color suggestionsHighlight: "#50ffffff"
            readonly property color suggestionValue: "#ff808080"
        }
    }
}
