import QtQuick 2.9
import QtQuick.Controls 2.2
import CrowbarCollective 1.0

// Host a multiplayer game: server name, map and match settings.
//
// Rows are option items that handle their own selection state and value changes
// (utils.qml calls adjust() for left / right and activate() for enter).
RouteView { id: hostPage
    property string serverName: ""
    property string mapName: "dm_stalkyard"
    property int fragLimit: Math.max(0, BlackMesaEngine.getConsoleVariableAsInt("mp_fraglimit"))
    property int timeLimit: Math.max(0, Math.round(BlackMesaEngine.getConsoleVariableAsInt("mp_timelimit") / 60))
    property bool teamPlay: BlackMesaEngine.getConsoleVariableAsBoolean("mp_teamplay")
    property bool forceRespawn: BlackMesaEngine.getConsoleVariableAsBoolean("mp_forcerespawn")
    property bool isLanGame: BlackMesaEngine.getConsoleVariableAsBoolean("sv_lan")

    readonly property var officialMaps: [
        "dm_bounce", "dm_chopper", "dm_crossfire", "dm_gasworks", "dm_lambdabunker",
        "dm_power", "dm_rail", "dm_stack", "dm_stalkyard", "dm_subtransit", "dm_undertow"
    ]

    // Workshop maps follow the official ones, with their own art: name -> image source.
    // Set once when the page is complete, not bound: the listing reads files.
    property var workshopMapImages: ({})
    property var workshopMaps: []

    readonly property var maps: officialMaps.concat(workshopMaps)

    property int panelWidth: Math.ceil(740 * Theme.heightScale)
    property int panelPadding: Math.ceil(22 * Theme.heightScale)
    property int rowHeight: Math.ceil(64 * Theme.heightScale)
    property int rowGap: Math.ceil(8 * Theme.heightScale)
    property int labelWidth: Math.ceil(230 * Theme.heightScale)
    property int numberWidth: Math.ceil(70 * Theme.heightScale)
    property int arrowWidth: Math.ceil(40 * Theme.heightScale)

    property int visibleThumbnails: 3
    property int thumbnailSpacing: Math.ceil(10 * Theme.heightScale)
    property int thumbnailWidth: Math.floor((panelWidth - thumbnailSpacing * (visibleThumbnails - 1)) / visibleThumbnails)
    property int thumbnailHeight: Math.ceil(152 * Theme.heightScale)
    property int captionHeight: Math.ceil(32 * Theme.heightScale)

    readonly property color rowColor: "#10000000"
    readonly property color rowBorderColor: "#10ffffff"
    readonly property int rowBorder: Math.max(1, Math.floor(Theme.heightScale))
    readonly property int selectedBorder: Math.max(1, Math.ceil(2 * Theme.heightScale))

    property int labelFontSize: Math.ceil(22 * Theme.heightScale)
    property int valueFontSize: Math.ceil(22 * Theme.heightScale)
    property int captionFontSize: Math.ceil(17 * Theme.heightScale)

    readonly property int mapIndex: Math.max(0, maps.indexOf(mapName))

    // Steam sets the player's name in the "name" cvar.
    readonly property string playerName: BlackMesaEngine.getConsoleVariableAsString("name")
    readonly property string defaultServerName: {
        const player = playerName.trim();

        return player === ""
            ? BlackMesaEngine.getLocalizedString("#BlackMesaUI_Multiplayer_HostGame")
            : BlackMesaEngine.getLocalizedString("#QTUI_Multiplayer_DefaultServerName").arg(player);
    }

    Component.onCompleted: {
        // An official map a Workshop item replaces keeps its place among the official ones.
        const images = {};
        const names = [];

        BlackMesaEngine.listWorkshopMaps().forEach(function (entry) {
            if (officialMaps.indexOf(entry.name.toLowerCase()) === -1) {
                names.push(entry.name);
                images[entry.name] = entry.imageSource;
            }
        });

        workshopMapImages = images;
        workshopMaps = names;

        // Keep a server name the player chose; otherwise name it after them. The stock
        // names come from server.cfg ("hostname Black Mesa: Deathmatch" is unquoted, so
        // the engine only keeps "Black").
        const storedName = BlackMesaEngine.getConsoleVariableAsString("hostname").trim();
        const stockNames = ["", "black", "black mesa", "black mesa: deathmatch", "black mesa deathmatch", "half-life 2 deathmatch"];

        serverName = stockNames.indexOf(storedName.toLowerCase()) === -1 ? storedName : defaultServerName;
    }

    function clamp(value, minimum, maximum) {
        return Math.max(minimum, Math.min(maximum, value));
    }

    function selectMap(direction) {
        setMap(maps[clamp(mapIndex + direction, 0, maps.length - 1)]);
    }

    function setMap(name) {
        if (name !== mapName) {
            Sound.playEffect(Theme.sounds.buttonClicked);
            mapName = name;
        }
    }

    // Rows sound like the option rows (component-optionslist-row.qml) when the
    // mouse or the navigation lands on them.
    function startGame() {
        BlackMesaEngine.executeClientCommandUnrestricted("disconnect");
        launchGameTimer.start();
    }

    // Keeps the mouse position current between the rows (utils.qml, selectElementOnHover).
    MouseArea {
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        acceptedButtons: Qt.NoButton

        onPositionChanged: BlackMesaUtils.noteMousePosition(mapToItem(null, mouse.x, mouse.y))
    }

    Timer { id: launchGameTimer
        interval: 125
        running: false
        repeat: true

        onTriggered: {
            if (BlackMesaEngine.isInGame) {
                return;
            }

            BlackMesaEngine.setConsoleVariableAsString("hostname", serverName);
            BlackMesaEngine.setConsoleVariableAsInt("mp_timelimit", timeLimit * 60);
            BlackMesaEngine.setConsoleVariableAsInt("mp_fraglimit", fragLimit);
            BlackMesaEngine.setConsoleVariableAsBoolean("mp_teamplay", teamPlay);
            BlackMesaEngine.setConsoleVariableAsBoolean("mp_forcerespawn", forceRespawn);
            BlackMesaEngine.setConsoleVariableAsBoolean("mp_friendlyfire", false);
            BlackMesaEngine.setConsoleVariableAsBoolean("mp_flashlight", false);
            BlackMesaEngine.setConsoleVariableAsInt("mp_warmup_time", 15);
            BlackMesaEngine.setConsoleVariableAsBoolean("sv_lan", isLanGame);

            BlackMesaEngine.executeClientCommandUnrestricted("sv_cheats 0; maxplayers %1; map %2".arg(12).arg(mapName));

            launchGameTimer.stop();
            BlackMesaEngine.writeHostMultiplayerSettings();
        }
    }

    // Internet / LAN, on the title's row
    FooterHint {
        objectName: "ui:btn:action[filter]" // Y cycles it, like the server list filter
        anchors.right: parent.right
        anchors.rightMargin: Math.ceil(134 * Theme.widthScale)
        y: Math.ceil(28 * Theme.heightScale)

        gamepadButton: "Y_BUTTON"
        key: "Y"
        isControllerUsed: BlackMesaUtils.isControllerUsed
        label: BlackMesaEngine.getLocalizedString("#QTUI_Multiplayer_Type") + ":"
        detail: isLanGame
            ? BlackMesaEngine.getLocalizedString("#BlackMesaUI_Multiplayer_ServerTypeLocal")
            : BlackMesaEngine.getLocalizedString("#BlackMesaUI_Multiplayer_ServerTypeInternet")

        onClicked: isLanGame = !isLanGame
    }

    // Map arrows sit beside the panel: a child anchored outside its parent never
    // receives clicks, so they belong to the page rather than to the map row.
    Component { id: mapArrow
        TriangleButton { id: arrow
            property bool pointsLeft: true

            width: Math.ceil(56 * Theme.heightScale)
            height: width
            y: panel.y + mapRow.y + (mapRow.height - height) / 2
            triangleWidth: Math.ceil(28 * Theme.heightScale)
            triangleHeight: Math.ceil(28 * Theme.heightScale)
            direction: pointsLeft ? arrow.directions.left : arrow.directions.right

            enabled: pointsLeft ? mapIndex > 0 : mapIndex < maps.length - 1
            opacity: enabled ? 1.0 : 0.25
            cursorShape: Qt.PointingHandCursor

            onClicked: {
                BlackMesaUtils.selectElement(mapRow);
                selectMap(pointsLeft ? -1 : 1);
            }

            Behavior on opacity {
                NumberAnimation { duration: 350 }
            }
        }
    }

    Loader {
        sourceComponent: mapArrow

        onLoaded: {
            item.pointsLeft = true;
            item.x = Qt.binding(function () { return panel.x - item.width; });
        }
    }

    Loader {
        sourceComponent: mapArrow

        onLoaded: {
            item.pointsLeft = false;
            item.x = Qt.binding(function () { return panel.x + panel.width; });
        }
    }

    Item { id: panel
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.ceil(158 * Theme.heightScale)
        width: panelWidth
        height: rows.height

        Column { id: rows
            width: parent.width
            spacing: rowGap

            // Server name
            NavItem { id: nameRow
                type: "host-row"

                width: parent.width
                height: rowHeight

                function activate() {
                    Sound.playEffect(Theme.sounds.buttonClicked);
                    nameInput.forceActiveFocus();
                    nameInput.selectAll();
                }

                Rectangle {
                    anchors.fill: parent
                    color: rowColor
                    border.width: nameRow.selected ? selectedBorder : rowBorder
                    border.color: nameRow.selected ? Theme.colors.highlight : rowBorderColor
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: panelPadding
                    anchors.verticalCenter: parent.verticalCenter
                    width: labelWidth
                    text: BlackMesaEngine.getLocalizedString("#QTUI_Multiplayer_Name")
                    font.family: Theme.fonts.bold
                    font.bold: true
                    font.pixelSize: labelFontSize
                    font.capitalization: Font.AllUppercase
                    color: nameRow.selected ? Theme.colors.highlight : Theme.colors.buttonText

                    Behavior on color {
                        ColorAnimation { duration: 75 }
                    }
                }

                TextInput { id: nameInput
                    anchors.left: parent.left
                    anchors.leftMargin: panelPadding + Math.ceil(110 * Theme.heightScale)
                    anchors.right: parent.right
                    anchors.rightMargin: panelPadding
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true

                    text: hostPage.serverName
                    maximumLength: 63
                    font.family: Theme.fonts.bold
                    font.bold: true
                    font.pixelSize: valueFontSize
                    font.capitalization: Font.AllUppercase
                    color: Theme.colors.highlight
                    selectionColor: Theme.colors.highlight
                    selectedTextColor: Theme.colors.buttonText
                    selectByMouse: true

                    onTextChanged: hostPage.serverName = text

                    // Enter confirms instead of reaching the page behind the field.
                    Keys.onReturnPressed: { appRoot.forceActiveFocus(); event.accepted = true; }
                    Keys.onEnterPressed: { appRoot.forceActiveFocus(); event.accepted = true; }

                    Keys.onPressed: {
                        if (event.key === Qt.Key_Backspace && text === "") {
                            appRoot.forceActiveFocus();
                            event.accepted = true;
                        }
                    }
                }
            }

            // Map
            NavItem { id: mapRow
                type: "host-row"

                // First thumbnail of the visible window, kept around the selection.
                property int firstVisible: clamp(mapIndex - 1, 0, Math.max(0, maps.length - visibleThumbnails))

                width: parent.width
                height: thumbnailHeight
                clip: true

                function adjust(direction) {
                    selectMap(direction);
                }

                // One thumbnail per map, slid to the visible window: each keeps its own
                // source, so scrolling never reloads (and blanks) the art.
                Row { id: thumbnails
                    x: -mapRow.firstVisible * (thumbnailWidth + thumbnailSpacing)
                    height: parent.height
                    spacing: thumbnailSpacing

                    Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }

                    Repeater {
                        model: maps

                        delegate: MouseArea {
                            readonly property string thumbnailMap: modelData
                            readonly property bool isCurrent: thumbnailMap === mapName

                            width: thumbnailWidth
                            height: thumbnailHeight
                            // Clipped thumbnails still get mouse input; keep them off the arrows.
                            enabled: index >= mapRow.firstVisible && index < mapRow.firstVisible + visibleThumbnails
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onClicked: {
                                BlackMesaUtils.selectElement(mapRow);
                                setMap(thumbnailMap);
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: "#111111"
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    source: workshopMapImages[thumbnailMap] !== undefined
                                        ? workshopMapImages[thumbnailMap]
                                        : "image://game/materials/vgui/multiplayer/map_backgrounds/" + thumbnailMap + "_0_widescreen_16_10.vtf"
                                    sourceSize: Qt.size(thumbnailWidth, 0)
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    opacity: isCurrent ? 1.0 : 0.6
                                }
                            }

                            // Selected row: outline the chosen map.
                            Rectangle {
                                anchors.fill: parent
                                color: "transparent"
                                border.width: isCurrent && mapRow.selected ? selectedBorder : 0
                                border.color: Theme.colors.highlight
                            }

                            // Caption over the bottom of the thumbnail
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: captionHeight
                                color: isCurrent ? Theme.colors.highlight : "#99000000"

                                Text {
                                    anchors.centerIn: parent
                                    width: parent.width - Math.ceil(8 * Theme.heightScale)
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: thumbnailMap.indexOf("dm_") === 0 ? thumbnailMap.substring(3) : thumbnailMap
                                    font.family: Theme.fonts.bold
                                    font.bold: true
                                    font.pixelSize: captionFontSize
                                    color: Theme.colors.buttonText
                                }
                            }
                        }
                    }
                }

            }

            // Match settings
            Repeater {
                model: ListModel {
                    ListElement { key: "fragLimit"; kind: "number"; minimum: 0; maximum: 100; step: 5 }
                    ListElement { key: "timeLimit"; kind: "number"; minimum: 0; maximum: 60; step: 5 }
                    ListElement { key: "teamPlay"; kind: "switch"; minimum: 0; maximum: 0; step: 0 }
                    ListElement { key: "forceRespawn"; kind: "switch"; minimum: 0; maximum: 0; step: 0 }
                }

                delegate: NavItem { id: settingRow
                    type: "host-row"

                    readonly property string label: {
                        switch (key) {
                        case "fragLimit": return BlackMesaEngine.getLocalizedString("#BlackMesaUI_Multiplayer_FragLimit");
                        case "timeLimit": return BlackMesaEngine.getLocalizedString("#BlackMesaUI_Multiplayer_TimeLimit");
                        case "teamPlay": return BlackMesaEngine.getLocalizedString("#BlackMesaUI_Multiplayer_TeamPlay");
                        default: return BlackMesaEngine.getLocalizedString("#BlackMesaUI_Multiplayer_ForceRespawn");
                        }
                    }

                    readonly property var currentValue: {
                        switch (key) {
                        case "fragLimit": return hostPage.fragLimit;
                        case "timeLimit": return hostPage.timeLimit;
                        case "teamPlay": return hostPage.teamPlay;
                        default: return hostPage.forceRespawn;
                        }
                    }

                    readonly property string valueText: kind === "switch"
                        ? (currentValue ? L10n.strings.options.values.yes : L10n.strings.options.values.no)
                        : (key === "timeLimit"
                            ? BlackMesaEngine.getLocalizedString("#QTUI_Multiplayer_Minutes").arg(currentValue)
                            : currentValue.toString())

                    width: rows.width
                    height: rowHeight

                    // Like a select: left is NO, right is YES; numbers stop at their range.
                    readonly property bool canDecrease: kind === "switch" ? !!currentValue : currentValue > minimum
                    readonly property bool canIncrease: kind === "switch" ? !currentValue : currentValue < maximum

                    readonly property color valueColor: selected ? Theme.colors.highlight : Theme.colors.buttonText

                    function adjust(direction) {
                        if (direction < 0 ? !canDecrease : !canIncrease) {
                            return;
                        }

                        switch (key) {
                        case "fragLimit":
                            hostPage.fragLimit = clamp(hostPage.fragLimit + direction * step, minimum, maximum);
                            break;
                        case "timeLimit":
                            hostPage.timeLimit = clamp(hostPage.timeLimit + direction * step, minimum, maximum);
                            break;
                        case "teamPlay":
                            hostPage.teamPlay = direction > 0;
                            break;
                        default:
                            hostPage.forceRespawn = direction > 0;
                            break;
                        }

                        Sound.playEffect(Theme.sounds.buttonClicked);
                    }

                    function activate() {
                        if (kind === "switch") {
                            adjust(currentValue ? -1 : 1);
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: rowColor
                        border.width: settingRow.selected ? selectedBorder : rowBorder
                        border.color: settingRow.selected ? Theme.colors.highlight : rowBorderColor
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: panelPadding
                        anchors.verticalCenter: parent.verticalCenter
                        width: labelWidth
                        text: settingRow.label
                        font.family: Theme.fonts.bold
                        font.bold: true
                        font.pixelSize: labelFontSize
                        font.capitalization: Font.AllUppercase
                        color: settingRow.valueColor

                        Behavior on color {
                            ColorAnimation { duration: 75 }
                        }
                    }

                    // Numbers keep their value in a column of its own, so a long label
                    // never runs into it.
                    Text {
                        visible: kind === "number"
                        anchors.left: parent.left
                        anchors.leftMargin: panelPadding + labelWidth
                        anchors.verticalCenter: parent.verticalCenter
                        width: numberWidth
                        horizontalAlignment: Text.AlignRight
                        text: settingRow.valueText
                        font.family: Theme.fonts.bold
                        font.bold: true
                        font.pixelSize: valueFontSize
                        // Shrinks a very large out-of-range value instead of running into the label.
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: Math.ceil(10 * Theme.heightScale)
                        color: settingRow.valueColor

                        Behavior on color {
                            ColorAnimation { duration: 75 }
                        }
                    }

                    // Arrows that change the value, as on the option rows
                    // (component-optionslist-input-select.qml / -slider.qml).
                    Item {
                        anchors.left: parent.left
                        anchors.leftMargin: panelPadding + labelWidth + (kind === "number" ? numberWidth + Math.ceil(8 * Theme.heightScale) : 0)
                        anchors.right: parent.right
                        anchors.rightMargin: panelPadding
                        anchors.verticalCenter: parent.verticalCenter
                        height: parent.height

                        TriangleButton { id: decreaseArrow
                            anchors.left: parent.left
                            width: arrowWidth
                            height: parent.height
                            triangleWidth: Math.ceil(20 * Theme.heightScale)
                            triangleHeight: Math.ceil(20 * Theme.heightScale)
                            direction: decreaseArrow.directions.left

                            enabled: settingRow.canDecrease
                            opacity: enabled ? 1.0 : 0.25

                            onClicked: {
                                BlackMesaUtils.selectElement(settingRow);
                                settingRow.adjust(-1);
                            }

                            Behavior on opacity {
                                NumberAnimation { duration: 350 }
                            }
                        }

                        // Numbers show how far along the range they are, like a slider. A
                        // cvar set outside the range (e.g. from the console) pins the bar
                        // to its end.
                        Item { id: bar
                            readonly property real ratio: maximum > minimum ? clamp((settingRow.currentValue - minimum) / (maximum - minimum), 0, 1) : 0
                            readonly property int handleWidth: Math.ceil(15 * Theme.heightScale)

                            visible: kind === "number"
                            anchors.left: decreaseArrow.right
                            anchors.right: increaseArrow.left
                            anchors.leftMargin: Math.ceil(10 * Theme.heightScale)
                            anchors.rightMargin: Math.ceil(10 * Theme.heightScale)
                            anchors.verticalCenter: parent.verticalCenter
                            height: parent.height

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                height: Math.ceil(10 * Theme.heightScale)
                                color: "#33ffffff"

                                Rectangle {
                                    anchors.left: parent.left
                                    width: handle.x
                                    height: parent.height
                                    color: settingRow.valueColor

                                    Behavior on color {
                                        ColorAnimation { duration: 75 }
                                    }
                                }
                            }

                            Rectangle { id: handle
                                x: bar.ratio * (bar.width - width)
                                anchors.verticalCenter: parent.verticalCenter
                                width: bar.handleWidth
                                height: Math.ceil(30 * Theme.heightScale)
                                color: settingRow.valueColor
                                border.color: Theme.colors.modalBackground
                                border.width: Math.ceil(2 * Theme.widthScale)

                                Behavior on color {
                                    ColorAnimation { duration: 75 }
                                }

                                Behavior on x {
                                    NumberAnimation { duration: 350; easing.type: Easing.OutQuint }
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: kind === "switch"
                            text: settingRow.valueText
                            font.family: Theme.fonts.bold
                            font.bold: true
                            font.pixelSize: valueFontSize
                            font.capitalization: Font.AllUppercase
                            color: settingRow.valueColor

                            Behavior on color {
                                ColorAnimation { duration: 75 }
                            }
                        }

                        TriangleButton { id: increaseArrow
                            anchors.right: parent.right
                            width: arrowWidth
                            height: parent.height
                            triangleWidth: Math.ceil(20 * Theme.heightScale)
                            triangleHeight: Math.ceil(20 * Theme.heightScale)
                            direction: increaseArrow.directions.right

                            enabled: settingRow.canIncrease
                            opacity: enabled ? 1.0 : 0.25

                            onClicked: {
                                BlackMesaUtils.selectElement(settingRow);
                                settingRow.adjust(1);
                            }

                            Behavior on opacity {
                                NumberAnimation { duration: 350 }
                            }
                        }
                    }
                }
            }

            // Start the game
            NavItem { id: startRow
                type: "host-row"

                width: rows.width
                height: rowHeight
                cursorShape: Qt.PointingHandCursor

                function activate() {
                    Sound.playEffect(Theme.sounds.buttonClicked);
                    hostPage.startGame();
                }

                Rectangle {
                    anchors.fill: parent
                    color: rowColor
                    border.width: startRow.selected ? selectedBorder : rowBorder
                    border.color: startRow.selected ? Theme.colors.highlight : rowBorderColor
                }

                FooterHint { id: startButton
                    objectName: "ui:btn:action[start]"
                    anchors.centerIn: parent

                    // The row handles hover (border + sound); the hint only keeps the X shortcut and clicks.
                    hoverEnabled: false

                    gamepadButton: "X_BUTTON"
                    key: "X"
                    isControllerUsed: BlackMesaUtils.isControllerUsed
                    label: BlackMesaEngine.getLocalizedString("#QTUI_Multiplayer_StartGame")

                    onClicked: hostPage.startGame()
                }
            }
        }
    }
}
