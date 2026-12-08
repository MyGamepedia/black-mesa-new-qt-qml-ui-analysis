import QtQuick 2.9
import CrowbarCollective 1.0

// UI themes, one row per ui/themes/<name>.json in any search path (loose files and
// Workshop items alike), like the campaigns on the Campaigns tab. The JSON gives the
// row's title, author and imageSource; <name> is the theme's folder,
// ui/themes/<name>/main.qml, and what ui_theme is set to. Switching reloads the whole
// UI in the new theme.
RouteView { id: themesPage

    readonly property var themeEntries: listThemeEntries()

    // The theme in use. ui_theme naming a theme that isn't installed runs the default one.
    readonly property string activeThemeName: {
        const name = String(BlackMesaEngine.currentSceneName).toLowerCase();

        for (var i = 0; i < themeEntries.length; ++i) {
            if (themeEntries[i].name.toLowerCase() === name) {
                return themeEntries[i].name;
            }
        }

        return "default";
    }

    // The selected theme, for the footer's A / Enter hint (component-footer.qml).
    property var selectedTheme: themeEntries.length ? themeEntries[0] : null

    readonly property bool hasSelectAction: !!selectedTheme && !isActive(selectedTheme)
    readonly property string selectActionLabel: L10n.strings.menus.switchTheme

    function isActive(theme) {
        return theme.name.toLowerCase() === activeThemeName.toLowerCase();
    }

    function listThemeEntries() {
        var entries = [];
        var seenNames = {};

        BlackMesaEngine.listDirectoryEntries("ui/themes/*.json", "GAME").forEach(function (file) {
            const name = file.substring(file.lastIndexOf("/") + 1, file.length - ".json".length);

            // The classic UI is unavailable in Black Ops, including shared and Workshop files.
            if (name.toLowerCase() === "classic") {
                return;
            }

            // The name goes into a console command, so letters, digits, - and _ only.
            if (seenNames[name.toLowerCase()] || !/^[A-Za-z0-9_-]+$/.test(name) || BlackMesaEngine.isDirectory(file, "GAME")) {
                return;
            }

            // Without its main.qml, ui_theme would fall back to the default theme.
            if (BlackMesaEngine.listDirectoryEntries("ui/themes/" + name + "/main.qml", "GAME").length === 0) {
                return;
            }

            var theme;

            try {
                theme = JSON.parse(BlackMesaEngine.readAllText(file, "GAME"));
            } catch (error) {
                console.warn("Themes: can't read " + file + ": " + error);
                return;
            }

            if (!theme || typeof theme !== "object") {
                return;
            }

            seenNames[name.toLowerCase()] = true;
            theme.name = name;
            theme.title = BlackMesaEngine.getLocalizedString(theme.title ? String(theme.title) : name);
            entries.push(theme);
        });

        return entries.sort(function (left, right) { return left.title.localeCompare(right.title) });
    }

    function switchTheme(theme) {
        if (theme && theme.name.toLowerCase() !== "classic" && !isActive(theme)) {
            BlackMesaEngine.executeClientCommandUnrestricted("ui_theme " + theme.name);
        }
    }

    AddonList { id: addonList
        model: themesPage.themeEntries

        delegate: AddonRow { id: addonRow
            readonly property var theme: modelData
            readonly property string author: theme.author ? String(theme.author).trim() : ""

            title: theme.title
            subtitle: author.length > 0 ? L10n.strings.menus.byAuthor.arg(author) : ""
            imageSource: theme.imageSource ? String(theme.imageSource) : ""
            titleIconSource: themesPage.isActive(theme) ? "image://game/ui/themes/default/images/enabled.png" : ""

            onActivated: themesPage.switchTheme(theme)

            onSelectedChanged: {
                if (selected) {
                    themesPage.selectedTheme = theme;
                    addonList.ensureVisible(addonRow);
                }
            }
        }
    }

    // Page actions on the title's row, placed like the server list's (routeview-join.qml).
    Row { id: actions
        anchors.right: parent.right
        anchors.rightMargin: Math.ceil(134 * Theme.widthScale)
        y: Math.ceil(16 * Theme.heightScale)
        z: 1
        spacing: Math.ceil(30 * Theme.heightScale)

        FooterHint {
            objectName: "ui:btn:action[workshop]"
            anchors.verticalCenter: parent.verticalCenter
            gamepadButton: "X_BUTTON"
            key: "X"
            isControllerUsed: BlackMesaUtils.isControllerUsed
            label: L10n.strings.menus.workshop
            onClicked: BlackMesaEngine.activateSteamOverlayToWebPage("https://steamcommunity.com/app/362890/workshop")
        }
    }
}
