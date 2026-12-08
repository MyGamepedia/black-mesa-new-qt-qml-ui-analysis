import QtQuick 2.9
import QtQuick.Controls 2.2
import QtGraphicalEffects 1.0
import CrowbarCollective 1.0

// Team choice in a multiplayer match: the two teams as large cards, with auto assign
// and spectate as rows below them, in team deathmatch; spawn and spectate rows in
// deathmatch. The game opens it when the server asks the player to pick (on joining,
// or when the picked team is full), and the pause menu lists it. Choosing closes the
// UI once the game shows the result; B / Cancel closes it and keeps the team.
//
// The map the match is on sits beside the choices, read from maps/<map>.txt like the
// old VGUI menus did.
RouteView { id: teamPage
    // The game's team state (BlackMesaUtils.teamState), sent whenever it changes.
    readonly property var teamState: BlackMesaUtils.teamState || ({
        isTeamplay: false,
        allowSpectators: true,
        localTeam: -1,
        isLocalPlayerPlaying: false,
        teamPlayerCounts: [0, 0, 0, 0]
    })

    // Player counts and the player's team change while the page is up; a choice made
    // closes the page once the game shows it.
    onTeamStateChanged: {
        buildChoices();

        if (isWaitingOnChoice && !isCloseRequested && isChoiceShown(teamState)) {
            close();
        }
    }

    // The team cards { team, label, logo, accent } and the rows below them
    // { team, label }. Rebuilt only when the set of choices changes, so the selection
    // survives the player counts changing.
    property var teamChoices: []
    property var rowChoices: []
    property string choicesKey: ""

    // From maps/<map>.txt: name, recommended players, a background image, a description.
    property var mapInfo: ({ name: "", players: "", images: [], descriptions: [] })

    readonly property bool isActivePage: StackView.status === StackView.Active

    // Each team in the colour of its logo.
    readonly property color scientistsColor: Theme.colors.highlight
    readonly property color marinesColor: "#52a616"

    property int mapPanelWidth: Math.ceil(640 * Theme.heightScale)
    property int columnWidth: Math.ceil(640 * Theme.heightScale)
    property int columnGap: Math.ceil(40 * Theme.heightScale)
    property int contentTop: Math.ceil(158 * Theme.heightScale)
    property int contentHeight: Math.ceil(642 * Theme.heightScale)

    // As tall as the map image beside them, so the two columns line up.
    property int cardHeight: Math.round(mapPanelWidth * 9 / 16)
    property int logoSize: Math.ceil(180 * Theme.heightScale)
    property int cardAccentHeight: Math.ceil(4 * Theme.heightScale)
    property int rowHeight: Math.ceil(panelPadding * 2 + labelCapHeight + rowLineGap + noteAscent)
    property int rowGap: Math.ceil(8 * Theme.heightScale)
    property int panelPadding: Math.ceil(22 * Theme.heightScale)
    property int textGap: Math.ceil(4 * Theme.heightScale)
    property int mapTextGap: Math.ceil(14 * Theme.heightScale)
    property int spinnerSize: Math.ceil(36 * Theme.heightScale)
    property int imageArrowSize: Math.ceil(48 * Theme.heightScale)
    property int imageArrowMargin: Math.ceil(14 * Theme.heightScale)
    property int cardSpinnerSize: Math.ceil(24 * Theme.heightScale)

    readonly property color rowColor: "#10000000"
    readonly property color rowBorderColor: "#10ffffff"
    // Room for the divider between the team cards and the rows; the column's spacing
    // adds rowGap either side.
    property int dividerSpace: Math.ceil(14 * Theme.heightScale)
    // Text and glyphs on a chosen card's or row's coloured fill.
    readonly property color chosenContentColor: "#111111"
    readonly property int rowBorder: Math.max(1, Math.floor(Theme.heightScale))
    readonly property int selectedBorder: Math.max(1, Math.ceil(2 * Theme.heightScale))

    property int cardLabelFontSize: Math.ceil(32 * Theme.heightScale)
    property int labelFontSize: Math.ceil(26 * Theme.heightScale)
    property int noteFontSize: Math.ceil(19 * Theme.heightScale)
    property int tagFontSize: Math.ceil(18 * Theme.heightScale)
    property int mapNameFontSize: Math.ceil(40 * Theme.heightScale)
    property int mapTextFontSize: Math.ceil(20 * Theme.heightScale)

    // The rows pad the visible text, not the line boxes around it, which leave extra
    // space above the capitals: the label's capitals start panelPadding below the top,
    // the note's baseline sits panelPadding above the bottom, rowLineGap between them.
    readonly property real labelCapHeight: labelCapMetrics.tightBoundingRect.height
    readonly property real noteAscent: noteAscentMetrics.tightBoundingRect.height
    property int rowLineGap: Math.ceil(14 * Theme.heightScale)

    TextMetrics { id: labelCapMetrics
        text: "H"
        font.family: Theme.fonts.bold
        font.bold: true
        font.pixelSize: labelFontSize
    }

    // Capitals and ascenders, no descenders.
    TextMetrics { id: noteAscentMetrics
        text: "Hdl"
        font.family: Theme.fonts.regular
        font.pixelSize: noteFontSize
    }

    function playerCountText(count) {
        const strings = L10n.strings.multiplayer;
        return count === 1 ? strings.playerCountOne : strings.playerCount.arg(count);
    }

    // The line under a choice's label: how many are on that team, or what it does.
    function noteOf(team) {
        const teams = BlackMesaUtils.teams;
        const counts = teamState.teamPlayerCounts || [];

        if (team === teams.ANY) {
            return L10n.strings.multiplayer.autoAssignNote;
        }

        if (team === teams.SPECTATOR) {
            return L10n.strings.multiplayer.spectatorCount.arg(counts[teams.SPECTATOR] || 0);
        }

        return playerCountText(counts[team] || 0);
    }

    function buildChoices() {
        const teams = BlackMesaUtils.teams;
        const strings = L10n.strings.multiplayer;
        const logos = "image://game/materials/vgui/multiplayer/";

        var cards = [];
        var rows = [];

        if (teamState.isTeamplay) {
            cards = [
                { team: teams.SCIENTISTS, label: strings.teamScientists, logo: logos + "lambda_logo.vtf", accent: scientistsColor },
                { team: teams.MARINES, label: strings.teamMarines, logo: logos + "hecu_logo.vtf", accent: marinesColor }
            ];
            rows.push({ team: teams.ANY, label: strings.autoAssign });
        } else {
            rows.push({ team: teams.UNASSIGNED, label: strings.spawn });
        }

        if (teamState.allowSpectators) {
            rows.push({ team: teams.SPECTATOR, label: strings.spectate });
        }

        const key = cards.concat(rows).map(function(choice) { return choice.team; }).join(",");

        if (key === choicesKey) {
            return;
        }

        const isRebuild = choicesKey !== "";

        choicesKey = key;
        teamChoices = cards;
        rowChoices = rows;

        // The router scans the choices after its transition; later changes (the server
        // turning spectating on or off) need a scan of their own.
        if (isRebuild && isActivePage) {
            Qt.callLater(rescanNavigation);
        }
    }

    function rescanNavigation() {
        // Called later: the page may be gone by then, which leaves appRoot undefined.
        if (typeof appRoot === "undefined") {
            return;
        }

        BlackMesaUtils.clearUIElementsData();
        BlackMesaUtils.traverseUIElements(appRoot);
        BlackMesaUtils.afterTraverseCallback();
    }

    // The card that down left from, so up goes back to it.
    property int lastCardIndex: 0

    // Arrow keys / d-pad, laid out as on screen: left and right between the two cards,
    // up and down between the cards and the rows below them (utils.qml,
    // processSelfManagedNavigation).
    function navigateFrom(item, dx, dy) {
        var cards = [];
        var rows = [];

        for (var i = 0; i < cardRepeater.count; ++i) {
            cards.push(cardRepeater.itemAt(i));
        }

        for (var j = 0; j < rowRepeater.count; ++j) {
            rows.push(rowRepeater.itemAt(j));
        }

        const cardIndex = cards.indexOf(item);
        const rowIndex = rows.indexOf(item);
        var target = null;

        if (cardIndex !== -1) {
            if (dx !== 0) {
                target = cards[cardIndex + dx] || null;
            } else if (dy > 0) {
                lastCardIndex = cardIndex;
                target = rows.length ? rows[0] : null;
            }
        } else if (rowIndex !== -1 && dy !== 0) {
            if (dy < 0 && rowIndex === 0) {
                target = cards[lastCardIndex] || cards[0] || null;
            } else {
                target = rows[rowIndex + dy] || null;
            }
        }

        if (target) {
            BlackMesaUtils.selectElement(target);
        }
    }

    // Set once a choice is made: further choices are ignored while the page closes.
    property bool isClosing: false

    // The choice the page waits on before closing: { team, wasSpectating }.
    // The server's answer takes a few frames (a respawn ~80 ms on a listen server), and
    // closing before it shows the menu camera the joining player is still watching.
    property var pendingChoice: null

    readonly property bool isWaitingOnChoice: pendingChoice !== null
    readonly property var chosenTeam: isWaitingOnChoice ? pendingChoice.team : undefined

    // The chosen choice says "Spawning..." with a spinner once the wait is long enough
    // to notice; a fast server answers before, and the choice is only filled.
    property bool showsSpawning: false
    readonly property int spawningDelay: 200

    // Closes anyway after this long, e.g. when the server never answers. B closes
    // sooner, without waiting.
    readonly property int choiceTimeout: 5000

    function choose(team) {
        if (isClosing) {
            return;
        }

        Sound.playEffect(Theme.sounds.buttonClicked);

        // Picking the team the player is on already just closes the page.
        if (team === teamState.localTeam) {
            close();
            return;
        }

        isClosing = true;
        pendingChoice = {
            team: team,
            wasSpectating: teamState.localTeam === BlackMesaUtils.teams.SPECTATOR
        };

        BlackMesaUtils.sendMessage({ id: "joinTeam", team: team });
    }

    // Whether the game shows the outcome of pendingChoice yet.
    function isChoiceShown(state) {
        const teams = BlackMesaUtils.teams;
        const team = pendingChoice.team;

        const isOnTeam = team === teams.ANY
            ? state.localTeam === teams.MARINES || state.localTeam === teams.SCIENTISTS
            : state.localTeam === team;

        if (!isOnTeam) {
            return false;
        }

        // A spectator who joins is respawned, so wait for that. Players who switch
        // teams are killed instead, and the death view is fine to close onto.
        return team === teams.SPECTATOR || !pendingChoice.wasSpectating || state.isLocalPlayerPlaying;
    }

    // Set when the UI is told to hide. The chosen choice stays filled until it is gone.
    property bool isCloseRequested: false

    function close() {
        isClosing = true;
        isCloseRequested = true;

        // On the next engine frame, so the frame that shows the result is drawn first.
        BlackMesaEngine.executeClientCommandUnrestricted("wait;gameui_hide");
    }

    // The game asked for this page while it is up: the server turned the choice down
    // (e.g. the team is full) and asks again, so let the player choose again.
    function onRouteRequestedAgain() {
        isClosing = false;
        isCloseRequested = false;
        pendingChoice = null;
        buildChoices();
    }

    // maps/<map>.txt is a KeyValues file; only a few flat keys and two lists are needed.
    function loadMapInfo() {
        const mapName = BlackMesaEngine.levelNameShort;
        const mapInfoFile = BlackMesaUtils.readMapInfo(mapName);

        var info = {
            name: mapInfoFile.name || mapName.toUpperCase(),
            players: mapInfoFile.players,
            descriptions: mapInfoFile.descriptions,
            // The 16:9 versions fit the panel; the plain one if a map has none.
            images: mapInfoFile.images.map(function(image) {
                return {
                    key: image.key,
                    url: BlackMesaUtils.mapImageUrl(image.path, "_widescreen"),
                    fallbackUrl: BlackMesaUtils.mapImageUrl(image.path, "")
                };
            })
        };

        // Open on the image the loading screen showed: the player is watching the
        // camera it was taken from (component-wallpaper.qml, _findLevelImage).
        const shownKey = BlackMesaEngine.getConsoleVariableAsString("bm_loading_screen_index");
        var shownIndex = 0;

        for (var i = 0; i < info.images.length; ++i) {
            if (info.images[i].key === shownKey) {
                shownIndex = i;
            }
        }

        const descriptions = info.descriptions;
        randomDescription = descriptions.length ? descriptions[Math.floor(Math.random() * descriptions.length)].text : "";

        mapInfo = info;
        imageIndex = shownIndex;
    }

    // Descriptions go with the image of the same key where a map has them (the wiki's
    // pairing); otherwise one of them, picked once.
    property string randomDescription: ""

    readonly property string currentDescription: {
        const image = mapInfo.images[imageIndex];
        const descriptions = mapInfo.descriptions || [];

        for (var i = 0; image && i < descriptions.length; ++i) {
            if (descriptions[i].key === image.key) {
                return descriptions[i].text;
            }
        }

        return randomDescription;
    }

    // The map's images, one at a time: arrows inside the image, LB / RB (A / D) on any
    // choice (utils.qml, processTurn); the carousel wraps around. They are large
    // textures (2048x2048), so all of them load in the background as the page opens.
    property int imageIndex: 0

    // A held LB / RB repeats; page no faster than this.
    property real lastImageStepTime: 0
    readonly property int imageStepInterval: 300

    function stepImage(direction, isHeldKey) {
        const count = mapInfo.images ? mapInfo.images.length : 0;

        if (count < 2) {
            return;
        }

        const now = Date.now();

        if (isHeldKey && now - lastImageStepTime < imageStepInterval) {
            return;
        }

        lastImageStepTime = now;
        imageIndex = (imageIndex + direction + count) % count;

        Sound.playEffect(Theme.sounds.buttonFocused);
    }

    Component.onCompleted: {
        loadMapInfo();
        buildChoices();
    }

    onIsWaitingOnChoiceChanged: {
        if (!isWaitingOnChoice) {
            showsSpawning = false;
        }
    }

    Timer {
        interval: teamPage.spawningDelay
        running: teamPage.isWaitingOnChoice
        onTriggered: teamPage.showsSpawning = true
    }

    // The game's answer to a choice comes as a team state (onTeamStateChanged); this
    // closes the page if it never does.
    Timer {
        interval: teamPage.choiceTimeout
        running: teamPage.isWaitingOnChoice && !teamPage.isCloseRequested
        onTriggered: teamPage.close()
    }

    // Keeps the mouse position current between the choices (utils.qml, selectElementOnHover).
    MouseArea {
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        acceptedButtons: Qt.NoButton

        onPositionChanged: BlackMesaUtils.noteMousePosition(mapToItem(null, mouse.x, mouse.y))
    }

    Item { id: content
        anchors.horizontalCenter: parent.horizontalCenter
        y: contentTop
        width: mapPanelWidth + columnGap + columnWidth
        height: contentHeight

        // The map of the match.
        Column { id: mapPanel
            width: mapPanelWidth
            spacing: mapTextGap

            Rectangle { id: mapImages
                readonly property int count: teamPage.mapInfo.images.length

                width: parent.width
                height: Math.round(width * 9 / 16)
                color: "#111111"
                clip: true

                // The shown image could not be loaded, neither version of it.
                readonly property bool shownImageFailed: {
                    const shownImage = imageRepeater.count > teamPage.imageIndex
                        ? imageRepeater.itemAt(teamPage.imageIndex)
                        : null;

                    return shownImage !== null && shownImage.failed;
                }

                // The images cross-fade. The 16:9 ones are stored as squares, so they
                // are stretched back, as the old VGUI loading screens did.
                Repeater { id: imageRepeater
                    model: teamPage.mapInfo.images

                    delegate: Image {
                        // A map may have no 16:9 version; then the plain one.
                        property bool usesFallback: false
                        readonly property bool failed: usesFallback && status === Image.Error

                        anchors.fill: parent
                        source: usesFallback ? modelData.fallbackUrl : modelData.url
                        sourceSize: Qt.size(mapImages.width, mapImages.height)
                        onStatusChanged: {
                            if (status === Image.Error && !usesFallback) {
                                usesFallback = true;
                            }
                        }
                        // Decoded on Qt's loader thread; on the UI thread each one
                        // stalled the menu for a moment.
                        asynchronous: true
                        fillMode: Image.Stretch
                        opacity: index === teamPage.imageIndex && status === Image.Ready ? 1.0 : 0.0

                        Behavior on opacity {
                            NumberAnimation { duration: 250 }
                        }
                    }
                }

                // Stand-in for maps without artwork, as on the server list and carousels.
                // Not while an image is still loading, so a map with art never flashes it.
                Image {
                    visible: mapImages.count === 0 || mapImages.shownImageFailed
                    anchors.centerIn: parent
                    width: Math.ceil(64 * Theme.heightScale)
                    height: width
                    source: "image://game/ui/themes/default/images/no-image.png"
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    opacity: 0.75
                }

                // Previous / next, inside the image: arrows for the mouse, LB / RB
                // glyphs while a controller is in use.
                Repeater {
                    model: mapImages.count > 1 ? [-1, 1] : []

                    delegate: Item {
                        readonly property int direction: modelData

                        anchors.verticalCenter: parent.verticalCenter
                        x: direction < 0 ? imageArrowMargin : mapImages.width - width - imageArrowMargin
                        width: imageArrowSize
                        height: imageArrowSize

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: arrowArea.containsMouse ? "#c0000000" : "#80000000"
                        }

                        TriangleButton { id: arrowArea
                            visible: !BlackMesaUtils.isControllerUsed
                            anchors.fill: parent
                            triangleWidth: Math.ceil(20 * Theme.heightScale)
                            triangleHeight: Math.ceil(20 * Theme.heightScale)
                            direction: parent.direction < 0 ? directions.left : directions.right

                            onClicked: teamPage.stepImage(parent.direction, false)
                        }

                        ButtonGlyph {
                            visible: BlackMesaUtils.isControllerUsed
                            anchors.centerIn: parent
                            size: Math.ceil(30 * Theme.heightScale)
                            isControllerUsed: true
                            gamepadButton: parent.direction < 0 ? "L_SHOULDER" : "R_SHOULDER"
                        }
                    }
                }

                // Which image is up.
                Row {
                    visible: mapImages.count > 1
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: imageArrowMargin
                    spacing: Math.ceil(6 * Theme.heightScale)

                    Repeater {
                        model: mapImages.count

                        delegate: Rectangle {
                            width: Math.ceil(28 * Theme.heightScale)
                            height: Math.max(2, Math.ceil(4 * Theme.heightScale))
                            color: index === teamPage.imageIndex ? Theme.colors.highlight : "#a0ffffff"

                            Behavior on color {
                                ColorAnimation { duration: 150 }
                            }
                        }
                    }
                }
            }

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: teamPage.mapInfo.name
                font.family: Theme.fonts.bold
                font.bold: true
                font.pixelSize: mapNameFontSize
                font.capitalization: Font.AllUppercase
                color: Theme.colors.buttonText
            }

            Text {
                visible: text !== ""
                width: parent.width
                elide: Text.ElideRight
                text: teamPage.mapInfo.players
                font.family: Theme.fonts.bold
                font.pixelSize: mapTextFontSize
                font.capitalization: Font.AllUppercase
                color: Theme.colors.highlight
            }

            Text {
                visible: text !== ""
                width: parent.width
                wrapMode: Text.WordWrap
                maximumLineCount: 5
                elide: Text.ElideRight
                text: teamPage.currentDescription
                font.family: Theme.fonts.regular
                font.pixelSize: mapTextFontSize
                color: Theme.colors.dimmedText
            }
        }

        Column { id: choices
            anchors.right: parent.right
            width: columnWidth
            spacing: rowGap

            // The two teams, side by side, each in the colour of its logo.
            Row { id: cards
                visible: cardRepeater.count > 0
                width: parent.width
                spacing: rowGap

                Repeater { id: cardRepeater
                    model: teamPage.teamChoices

                    delegate: NavItem { id: card
                        type: "card"

                        readonly property color accent: modelData.accent
                        readonly property bool isCurrent: modelData.team === teamPage.teamState.localTeam
                        readonly property bool isChosen: teamPage.chosenTeam === modelData.team
                        readonly property bool showsSelection: selected && !teamPage.isWaitingOnChoice

                        width: (cards.width - cards.spacing) / 2
                        height: cardHeight

                        enabled: !teamPage.isWaitingOnChoice
                        opacity: teamPage.isWaitingOnChoice && !isChosen ? 0.4 : 1.0

                        Behavior on opacity {
                            NumberAnimation { duration: 150 }
                        }

                        function activate() {
                            teamPage.choose(modelData.team);
                        }

                        function navigate(dx, dy) {
                            teamPage.navigateFrom(card, dx, dy);
                        }

                        // LB / RB (A / D) page through the map images.
                        function turn(direction) {
                            teamPage.stepImage(direction, true);
                        }

                        // Background, solid in the team colour once chosen.
                        Rectangle {
                            anchors.fill: parent
                            color: card.isChosen ? card.accent : rowColor
                        }

                        // The team colour rising from the bottom, brighter while selected,
                        // with scanlines like the HUD's (and the main menu's highlight):
                        // every other screen pixel row at scanlineGap of the colour. Rows
                        // are counted on the screen, so they stay one pixel each.
                        ShaderEffect {
                            visible: !card.isChosen
                            anchors.fill: parent
                            opacity: card.showsSelection ? 0.45 : 0.22

                            property color accent: card.accent
                            property real scanlineGap: 0.35

                            fragmentShader: "
                                varying highp vec2 qt_TexCoord0;
                                uniform lowp float qt_Opacity;
                                uniform lowp vec4 accent;
                                uniform highp float scanlineGap;

                                void main() {
                                    highp float strength = qt_TexCoord0.y;

                                    if (mod(floor(gl_FragCoord.y), 2.0) >= 1.0) {
                                        strength *= scanlineGap;
                                    }

                                    gl_FragColor = vec4(accent.rgb, 1.0) * strength * qt_Opacity;
                                }"

                            Behavior on opacity {
                                NumberAnimation { duration: 150 }
                            }
                        }

                        // A bar in the team colour along the bottom.
                        Rectangle {
                            visible: !card.isChosen
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: cardAccentHeight
                            color: card.accent
                        }

                        Rectangle {
                            visible: !card.isChosen
                            anchors.fill: parent
                            color: "transparent"
                            border.width: card.showsSelection ? selectedBorder : rowBorder
                            border.color: card.showsSelection ? card.accent : rowBorderColor
                        }

                        Column {
                            anchors.centerIn: parent
                            width: parent.width - panelPadding * 2
                            spacing: textGap

                            Image {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: logoSize
                                height: logoSize
                                source: modelData.logo
                                sourceSize: Qt.size(logoSize, logoSize)
                                // 1024x1024 textures: decoded off the UI thread.
                                asynchronous: true
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                scale: card.showsSelection ? 1.06 : 1.0

                                Behavior on scale {
                                    NumberAnimation { duration: 150; easing.type: Easing.OutQuad }
                                }

                                // The logo would disappear into the fill in its own colour.
                                layer.enabled: card.isChosen
                                layer.effect: ColorOverlay {
                                    color: chosenContentColor
                                }
                            }

                            Item {
                                width: 1
                                height: textGap * 3
                            }

                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: modelData.label
                                font.family: Theme.fonts.bold
                                font.bold: true
                                font.pixelSize: cardLabelFontSize
                                font.capitalization: Font.AllUppercase
                                color: {
                                    if (card.isChosen) {
                                        return chosenContentColor;
                                    }

                                    return card.showsSelection ? card.accent : Theme.colors.buttonText;
                                }

                                Behavior on color {
                                    ColorAnimation { duration: 75 }
                                }
                            }

                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: textGap * 2

                                Spinner {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: card.isChosen && teamPage.showsSpawning
                                    size: cardSpinnerSize

                                    // The spinner image is orange, like a chosen fill.
                                    color: chosenContentColor
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: card.isChosen && teamPage.showsSpawning
                                        ? L10n.strings.multiplayer.spawning
                                        : teamPage.noteOf(modelData.team)
                                    font.family: Theme.fonts.regular
                                    font.pixelSize: noteFontSize
                                    color: card.isChosen ? chosenContentColor : Theme.colors.dimmedText
                                    opacity: card.isChosen ? 0.8 : 1.0
                                }
                            }
                        }

                        // The team the player is on now.
                        Text {
                            visible: card.isCurrent && !card.isChosen
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: panelPadding * 0.75
                            text: L10n.strings.multiplayer.currentTeam
                            font.family: Theme.fonts.bold
                            font.bold: true
                            font.pixelSize: tagFontSize
                            font.capitalization: Font.AllUppercase
                            color: card.accent
                        }
                    }
                }
            }

            // Sets the teams apart from the choices below them.
            Item {
                visible: cards.visible
                width: parent.width
                height: dividerSpace

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: rowBorder
                    color: rowBorderColor
                }
            }

            // Auto assign / spawn and spectate.
            Repeater { id: rowRepeater
                model: teamPage.rowChoices

                delegate: NavItem { id: choiceRow
                    type: "card"

                    readonly property bool isCurrent: modelData.team === teamPage.teamState.localTeam

                    // The choice sent to the server: filled orange until the page closes.
                    readonly property bool isChosen: teamPage.chosenTeam === modelData.team

                    // The selection outline means nothing while a choice is on its way.
                    readonly property bool showsSelection: selected && !teamPage.isWaitingOnChoice

                    width: choices.width
                    height: rowHeight

                    // The choices not chosen step back while the choice is on its way.
                    enabled: !teamPage.isWaitingOnChoice
                    opacity: teamPage.isWaitingOnChoice && !isChosen ? 0.4 : 1.0

                    Behavior on opacity {
                        NumberAnimation { duration: 150 }
                    }

                    function activate() {
                        teamPage.choose(modelData.team);
                    }

                    function navigate(dx, dy) {
                        teamPage.navigateFrom(choiceRow, dx, dy);
                    }

                    // LB / RB (A / D) page through the map images.
                    function turn(direction) {
                        teamPage.stepImage(direction, true);
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: choiceRow.isChosen ? Theme.colors.highlight : rowColor
                        border.width: choiceRow.isChosen ? 0 : choiceRow.showsSelection ? selectedBorder : rowBorder
                        border.color: choiceRow.showsSelection ? Theme.colors.highlight : rowBorderColor
                    }

                    // The label's capitals and the note's baseline sit the same padding
                    // in from the top and bottom as the text is from the left.
                    Item {
                        anchors.left: parent.left
                        anchors.leftMargin: panelPadding
                        anchors.right: trailing.left
                        anchors.rightMargin: panelPadding
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom

                        Text {
                            anchors.baseline: parent.top
                            anchors.baselineOffset: panelPadding + teamPage.labelCapHeight
                            width: parent.width
                            elide: Text.ElideRight
                            text: modelData.label
                            font.family: Theme.fonts.bold
                            font.bold: true
                            font.pixelSize: labelFontSize
                            font.capitalization: Font.AllUppercase
                            color: {
                                if (choiceRow.isChosen) {
                                    return chosenContentColor;
                                }

                                return choiceRow.showsSelection ? Theme.colors.highlight : Theme.colors.buttonText;
                            }

                            Behavior on color {
                                ColorAnimation { duration: 75 }
                            }
                        }

                        Text {
                            anchors.baseline: parent.bottom
                            anchors.baselineOffset: -panelPadding
                            width: parent.width
                            elide: Text.ElideRight
                            text: choiceRow.isChosen && teamPage.showsSpawning
                                ? L10n.strings.multiplayer.spawning
                                : teamPage.noteOf(modelData.team)
                            font.family: Theme.fonts.regular
                            font.pixelSize: noteFontSize
                            color: choiceRow.isChosen ? chosenContentColor : Theme.colors.dimmedText
                            opacity: choiceRow.isChosen ? 0.8 : 1.0
                        }
                    }

                    // Right side: the team the player is on now, or the spinner while
                    // this row's choice takes a while.
                    Row { id: trailing
                        anchors.right: parent.right
                        anchors.rightMargin: panelPadding
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: choiceRow.isCurrent && !choiceRow.isChosen
                            text: L10n.strings.multiplayer.currentTeam
                            font.family: Theme.fonts.bold
                            font.bold: true
                            font.pixelSize: tagFontSize
                            font.capitalization: Font.AllUppercase
                            color: Theme.colors.highlight
                        }

                        Spinner {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: choiceRow.isChosen && teamPage.showsSpawning
                            size: spinnerSize

                            // The spinner image is orange, like the fill behind it.
                            color: chosenContentColor
                        }
                    }
                }
            }
        }
    }
}
