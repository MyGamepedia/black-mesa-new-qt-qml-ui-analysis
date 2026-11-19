import QtQuick 2.9
import QtQuick.Controls 2.2
import QtGraphicalEffects 1.0
import CrowbarCollective 1.0

// Server list: the page of each multiplayer tab (Servers, Favorites, Recent),
// which differ in the list they query (listKind). Rows are built by a Repeater (not a
// view that recycles them) so every row stays known to the keyboard/gamepad
// navigation in utils.qml.
RouteView { id: joinPage
    // "internet" (LAN servers, then the Internet ones), "favorites" or "history".
    property string listKind: "internet"

    readonly property bool isInternetList: listKind === "internet"
    readonly property bool isHistoryList: listKind === "history"
    readonly property bool isFavoritesList: listKind === "favorites"

    // Route of this tab, for the host and character pages to come back to.
    readonly property string listRouteName: {
        switch (listKind) {
            case "favorites": return Routes.favorites.name;
            case "history": return Routes.recent.name;
            default: return Routes.join.name;
        }
    }

    // 0 -> before search, 1 -> searching LAN servers, 2 -> searching Internet servers,
    // 3 -> searching the tab's own list
    property int stepServerList: 0

    property string searchTextState: isInternetList
        ? BlackMesaEngine.getLocalizedString("#BlackMesaUI_Multiplayer_SearchingServersLocal")
        : L10n.strings.multiplayer.searching
    property var fastpathServerName: /(fastpath)/ig

    // Every server the query returned; serverList holds the filtered, sorted ones.
    property var allServers: []

    // Server waiting for its password (see requestJoin).
    property string pendingServerName: ""
    property string pendingServerAddress: ""
    property string pendingServerMap: ""

    // True while a server query is running or about to start (drives the spinner).
    property bool isSearching: true

    // The field the list is sorted by ("name", "map", "players", "ping" or
    // "lastPlayed"): FILTER (Y) cycles through filterFields, and the column headings
    // pick one too. Name and map are also what the search looks in.
    property string sortField: isHistoryList ? "lastPlayed" : "name"
    property bool sortDescending: isHistoryList
    property string searchText: ""

    readonly property var filterFields: isHistoryList
        ? ["lastPlayed", "map", "name", "players", "ping"]
        : ["map", "name", "players", "ping"]

    readonly property string filterLabel: {
        switch (sortField) {
            case "map": return L10n.strings.multiplayer.filterMap;
            case "players": return L10n.strings.multiplayer.columnPlayers;
            case "ping": return L10n.strings.multiplayer.columnPing;
            case "lastPlayed": return L10n.strings.multiplayer.filterLastPlayed;
            default: return L10n.strings.multiplayer.filterName;
        }
    }

    // The selected row, for the favorite action in the footer (-1 when no row is selected).
    property int selectedIndex: -1
    property string selectedAddress: ""
    property int selectedQueryPort: 0

    // Row to select once the rows are scanned again after one was removed.
    property int indexToSelect: -1

    // Internet results are reused when coming back to the tab this soon.
    readonly property int cacheLifetime: 5 * 60 * 1000

    readonly property bool isSelectedFavorite: selectedAddress !== ""
        && !!BlackMesaUtils.favoriteServers[selectedAddress]
        && BlackMesaUtils.favoriteServers[selectedAddress].isFavorite

    // The footer's favorite hint, shown while a server is selected.
    readonly property string favoriteActionLabel: selectedAddress === "" ? ""
        : isHistoryList
        ? L10n.strings.multiplayer.removeRecent
        : isSelectedFavorite ? L10n.strings.multiplayer.removeFavorite : L10n.strings.multiplayer.addFavorite

    // The list spans most of the page, a little inside the title and its actions;
    // the rows leave room for the scrollbar.
    property int sideMargin: Math.ceil(200 * Theme.widthScale)
    property int scrollBarSpace: Math.ceil(44 * Theme.heightScale)
    property int contentWidth: width - 2 * sideMargin
    property int rowWidth: contentWidth - scrollBarSpace
    property int rowHeight: Math.ceil(125 * Theme.heightScale)
    property int rowSpacing: Math.ceil(16 * Theme.heightScale)
    property int thumbnailWidth: Math.ceil(241 * Theme.heightScale)
    property int playersWidth: Math.ceil(170 * Theme.heightScale)
    property int pingWidth: Math.ceil(130 * Theme.heightScale)
    property int textMargin: Math.ceil(26 * Theme.heightScale)
    property int starSize: Math.ceil(26 * Theme.heightScale)

    property int actionRowY: Math.ceil(16 * Theme.heightScale)
    property int columnsY: Math.ceil(158 * Theme.heightScale)
    property int listTop: Math.ceil(206 * Theme.heightScale)
    property int listBottom: Math.ceil(756 * Theme.heightScale)

    property int nameFontSize: Math.ceil(28 * Theme.heightScale)
    property int subtitleFontSize: Math.ceil(21 * Theme.heightScale)
    property int columnFontSize: Math.ceil(24 * Theme.heightScale)
    property int countFontSize: Math.ceil(30 * Theme.heightScale)

    QtObject { id: d
        property string queryHandle
    }

    // Reads the game mode out of the description the server reports
    // ("Black Mesa: Deathmatch"); servers that report no mode show none.
    function gameModeOf(gameDescription) {
        const separatorIndex = gameDescription ? gameDescription.indexOf(":") : -1;

        if (separatorIndex === -1) {
            return "";
        }

        const mode = gameDescription.substring(separatorIndex + 1).trim();
        const knownModes = {
            "deathmatch": L10n.strings.multiplayer.modeDeathmatch,
            "team deathmatch": L10n.strings.multiplayer.modeTeamDeathmatch
        };

        return knownModes[mode.toLowerCase()] || mode;
    }

    // When the server was last played on, in Unix time (0 when never): the query
    // says, and the game's list knows about a join since.
    function lastPlayedOf(server) {
        const entry = BlackMesaUtils.favoriteServers[server.connectionAddressString];

        return Math.max(Number(server.lastPlayedTimestamp) || 0, entry ? entry.lastPlayed : 0);
    }

    // "5 min ago", "2 h ago"... and the date once it is a week old.
    function lastPlayedText(timestamp) {
        if (!timestamp) {
            return "";
        }

        const strings = L10n.strings.multiplayer;
        const minutes = Math.max(0, Math.floor((Date.now() / 1000 - timestamp) / 60));

        if (minutes < 1) {
            return strings.justNow;
        }

        if (minutes < 60) {
            return strings.minutesAgo.arg(minutes);
        }

        if (minutes < 24 * 60) {
            return strings.hoursAgo.arg(Math.floor(minutes / 60));
        }

        if (minutes < 7 * 24 * 60) {
            return strings.daysAgo.arg(Math.floor(minutes / (24 * 60)));
        }

        return Qt.formatDate(new Date(timestamp * 1000), Qt.DefaultLocaleShortDate);
    }

    // What the line under the server name says: network or address, game mode, and
    // when it was last played (Recent tab).
    function detailsOf(server) {
        var details = [];

        if (!server) {
            return details;
        }

        if (!server.isResponding) {
            details.push(L10n.strings.multiplayer.notResponding);
        } else if (isInternetList) {
            details.push(server.lan === 1
                ? BlackMesaEngine.getLocalizedString("#BlackMesaUI_Multiplayer_ServerTypeLocal")
                : BlackMesaEngine.getLocalizedString("#BlackMesaUI_Multiplayer_ServerTypeInternet"));
        } else {
            details.push(server.connectionAddressString);
        }

        const mode = gameModeOf(server.gameDescription);

        if (mode !== "") {
            details.push(mode);
        }

        if (isHistoryList) {
            const lastPlayed = lastPlayedText(lastPlayedOf(server));

            if (lastPlayed !== "") {
                details.push(lastPlayed);
            }
        }

        return details;
    }

    // The engine hands out query handles in lower case but reports them in upper
    // case, so compare them without case.
    function isCurrentQuery(queryHandle) {
        return (queryHandle || "").toLowerCase() === (d.queryHandle || "").toLowerCase();
    }

    // The search looks in the map names while the list is filtered by map, and in
    // the server names otherwise.
    function matchesSearch(server) {
        if (searchText === "") {
            return true;
        }

        const field = sortField === "map" ? server.map : server.name;

        return (field || "").toLowerCase().indexOf(searchText.toLowerCase()) !== -1;
    }

    function sortValueOf(server) {
        switch (sortField) {
            case "map": return (server.map || "").trim().toLowerCase();
            case "players": return Number(server.playersOnServerCurrently) || 0;
            case "ping": return Number(server.ping) || 0;
            case "lastPlayed": return lastPlayedOf(server);
            default: return (server.name || "").trim().toLowerCase();
        }
    }

    function compareServers(left, right) {
        // Servers that did not answer go last.
        if (left.isResponding !== right.isResponding) {
            return left.isResponding ? -1 : 1;
        }

        const leftValue = sortValueOf(left);
        const rightValue = sortValueOf(right);
        var compared = typeof leftValue === "string" ? leftValue.localeCompare(rightValue) : leftValue - rightValue;

        if (compared !== 0) {
            return sortDescending ? -compared : compared;
        }

        compared = (left.name || "").trim().toLowerCase().localeCompare((right.name || "").trim().toLowerCase());

        return compared !== 0 ? compared : left.ping - right.ping;
    }

    // A heading click sorts by its column; clicking it again reverses the order.
    function sortBy(field) {
        if (sortField === field) {
            sortDescending = !sortDescending;
            rebuildServerList();
            return;
        }

        setFilterField(field);
    }

    function setFilterField(field) {
        sortField = field;
        // Most players and latest first; names, maps and pings from the top.
        sortDescending = field === "players" || field === "lastPlayed";
        rebuildServerList();
    }

    // FILTER (Y): the next field.
    function cycleFilterField() {
        const fieldIndex = filterFields.indexOf(sortField);

        setFilterField(filterFields[(fieldIndex + 1) % filterFields.length]);
    }

    // Rebuilds the visible rows, e.g. after the sort order changed.
    function rebuildServerList() {
        const visibleServers = allServers.filter(matchesSearch).sort(compareServers);

        serverList.clear();
        visibleServers.forEach(function (server) { serverList.append(server); });

        clearSelection();
        rescanTimer.restart();
    }

    function addServer(server) {
        // A server that answers late replaces its "not responding" row.
        for (var serverIndex = 0; serverIndex < allServers.length; ++serverIndex) {
            if (allServers[serverIndex].connectionAddressString === server.connectionAddressString) {
                allServers.splice(serverIndex, 1);

                for (var rowIndex = 0; rowIndex < serverList.count; ++rowIndex) {
                    if (serverList.get(rowIndex).connectionAddressString === server.connectionAddressString) {
                        serverList.remove(rowIndex);
                        break;
                    }
                }

                break;
            }
        }

        allServers.push(server);

        if (!matchesSearch(server)) {
            return;
        }

        // Keep the list sorted while results are still coming in.
        var insertAt = serverList.count;

        for (var i = 0; i < serverList.count; ++i) {
            if (compareServers(server, serverList.get(i)) < 0) {
                insertAt = i;
                break;
            }
        }

        serverList.insert(insertAt, server);
        rescanTimer.restart();
    }

    // Drops a row: a server taken off the favorites (Favorites tab) or the recent
    // ones (Recent tab). The selection moves to the row that takes its place.
    function removeServerRow(address) {
        allServers = allServers.filter(function (server) { return server.connectionAddressString !== address; });

        for (var rowIndex = 0; rowIndex < serverList.count; ++rowIndex) {
            if (serverList.get(rowIndex).connectionAddressString === address) {
                serverList.remove(rowIndex);
                indexToSelect = Math.min(rowIndex, serverList.count - 1);
                break;
            }
        }

        clearSelection();
        updateFinishedText();
        rescanTimer.restart();
    }

    function clearSelection() {
        selectedIndex = -1;
        selectedAddress = "";
        selectedQueryPort = 0;
    }

    // Y / the star: favorite or unfavorite a server; on the Recent tab Y removes
    // the selected server from the list instead.
    function toggleFavorite(address, queryPort) {
        if (BlackMesaUtils.isFavoriteServer(address)) {
            BlackMesaUtils.setServerFavorite(address, queryPort, false);

            if (isFavoritesList) {
                removeServerRow(address);
            }
        } else {
            BlackMesaUtils.setServerFavorite(address, queryPort, true);
        }
    }

    function processFavoriteAction() {
        if (selectedAddress === "") {
            return;
        }

        if (isHistoryList) {
            BlackMesaUtils.removeServerHistory(selectedAddress);
            removeServerRow(selectedAddress);
            return;
        }

        toggleFavorite(selectedAddress, selectedQueryPort);
    }

    function startQuery() {
        if (d.queryHandle && isSearching) {
            BlackMesaEngine.matchmakingCancelQuery(d.queryHandle);
        }

        allServers = [];
        serverList.clear();
        clearSelection();
        isSearching = true;

        switch (listKind) {
            case "favorites":
                d.queryHandle = BlackMesaEngine.requestFavoritesServerList();
                break;
            case "history":
                d.queryHandle = BlackMesaEngine.requestHistoryServerList();
                break;
            default:
                // First the LAN servers, then the Internet ones.
                searchTextState = BlackMesaEngine.getLocalizedString("#BlackMesaUI_Multiplayer_SearchingServersLocal");
                stepServerList = 1;
                d.queryHandle = BlackMesaEngine.requestLANServerList();
                rescanTimer.restart();
                return;
        }

        searchTextState = L10n.strings.multiplayer.searching;
        stepServerList = 3;
        rescanTimer.restart();
    }

    function refreshServers() {
        deferredQueryTimer.stop();
        startQuery();
    }

    // Result line once the query is done: how many servers, or why there are none.
    function updateFinishedText() {
        if (isSearching) {
            return;
        }

        if (allServers.length > 0) {
            searchTextState = isInternetList
                ? BlackMesaEngine.getLocalizedString("#BlackMesaUI_Multiplayer_ServersFoundCount").arg(allServers.length)
                : L10n.strings.multiplayer.serverCount.arg(allServers.length);
            return;
        }

        switch (listKind) {
            case "favorites": searchTextState = L10n.strings.multiplayer.noFavorites; break;
            case "history": searchTextState = L10n.strings.multiplayer.noRecent; break;
            default: searchTextState = BlackMesaEngine.getLocalizedString("#BlackMesaUI_Multiplayer_NoServersFound");
        }
    }

    function finishQuery() {
        isSearching = false;
        stepServerList = 0;
        updateFinishedText();

        if (isInternetList) {
            BlackMesaUtils.internetServersCache = { servers: allServers.slice(), time: Date.now() };
        }

        // Rows arrive in query order, so the selection can end up anywhere in
        // the sorted list; start at the top once the results are complete.
        BlackMesaUtils.currentElement = null;
        clearSelection();
        rescanTimer.restart();
    }

    // Password protected servers ask for the password first.
    function requestJoin(server) {
        if (!server.isPasswordProtected) {
            connectToServer(server.connectionAddressString, "", server.map);
            return;
        }

        pendingServerName = server.name.trim();
        pendingServerAddress = server.connectionAddressString;
        pendingServerMap = server.map || "";
        passwordAlert.show();
    }

    function connectToServer(connectionAddressString, password, mapName) {
        // Quotes and semicolons would break out of the command; the engine has no
        // way to escape them.
        const safePassword = password.replace(/["';]/g, "");

        // The loading screen shows the server's map while it connects (main.qml).
        BlackMesaUtils.connectingServerMap = (mapName || "").trim();

        BlackMesaEngine.executeClientCommandUnrestricted(
            "password \"" + safePassword + "\"; disconnect; connect " + connectionAddressString);
    }

    Component.onCompleted: {
        BlackMesaUtils.lastServerListRoute = listRouteName;

        // Back on the Servers tab soon after a search: show what it found.
        const cache = BlackMesaUtils.internetServersCache;

        if (isInternetList && cache && Date.now() - cache.time < cacheLifetime) {
            allServers = cache.servers.slice();
            isSearching = false;
            rebuildServerList();
            updateFinishedText();
            return;
        }

        deferredQueryTimer.start();
    }

    Component.onDestruction: {
        if (d.queryHandle && isSearching) {
            BlackMesaEngine.matchmakingCancelQuery(d.queryHandle);
        }
    }

    // Rows appear as the query answers; re-register them for keyboard/gamepad
    // navigation once the arrivals settle down.
    Timer { id: rescanTimer
        interval: 150
        repeat: false

        onTriggered: {
            BlackMesaUtils.clearUIElementsData();
            BlackMesaUtils.traverseUIElements(appRoot);
            BlackMesaUtils.afterTraverseCallback();

            if (indexToSelect !== -1) {
                const row = rowRepeater.itemAt(indexToSelect);
                indexToSelect = -1;

                if (row) {
                    BlackMesaUtils.selectElement(row);
                }
            }
        }
    }

    // The query starts once the page transition is over.
    Timer { id: deferredQueryTimer
        interval: isInternetList ? 1250 : 500
        repeat: false

        onTriggered: joinPage.startQuery()
    }

    Connections {
        target: BlackMesaEngine

        onMatchmakingServerResponded: {
            if (!isCurrentQuery(queryHandle)) {
                return; // a cancelled query still answering
            }

            // Older builds of the UI library don't say; those only reported servers
            // that answered.
            serverEntry.isResponding = serverEntry.isResponding !== false;

            if (!serverEntry.isResponding) {
                // Only the address is known. The Servers tab lists live servers;
                // the others keep a server that is down, as the VGUI browser does.
                if (isInternetList) {
                    return;
                }
            } else if (serverEntry.steamApplicationId !== BlackMesaEngine.steamApplicationId || serverEntry.gameDirectory !== "bms") {
                return;
            }

            serverEntry.lan = stepServerList === 1 ? 1 : 0;
            serverEntry.queryPort = serverEntry.queryPort || 0;
            serverEntry.lastPlayedTimestamp = serverEntry.lastPlayedTimestamp || 0;

            if (serverEntry.name.search(fastpathServerName) === -1 && serverEntry.gameDescription.search(fastpathServerName) === -1) {
                addServer(serverEntry);
            }
        }

        onMatchmakingQueryCompleted: {
            if (!isCurrentQuery(queryHandle)) {
                return;
            }

            if (stepServerList === 1) {
                searchTextState = BlackMesaEngine.getLocalizedString("#BlackMesaUI_Multiplayer_SearchingServersInternet");
                d.queryHandle = BlackMesaEngine.requestInternetServerList();
                stepServerList = 2;
                return;
            }

            if (stepServerList === 2 || stepServerList === 3) {
                finishQuery();
            }
        }
    }

    // Keeps the mouse position current between the rows (utils.qml, selectElementOnHover).
    MouseArea {
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        acceptedButtons: Qt.NoButton

        onPositionChanged: BlackMesaUtils.noteMousePosition(mapToItem(null, mouse.x, mouse.y))
    }

    // Search field and the page actions, on the title's row.
    Row { id: actions
        anchors.right: parent.right
        anchors.rightMargin: Math.ceil(134 * Theme.widthScale)
        y: actionRowY
        spacing: Math.ceil(30 * Theme.heightScale)

        FooterHint {
            objectName: "ui:btn:action[host]"
            anchors.verticalCenter: parent.verticalCenter
            gamepadButton: "X_BUTTON"
            key: "X"
            isControllerUsed: BlackMesaUtils.isControllerUsed
            label: L10n.strings.menus.host
            onClicked: joinPage.routeRequest(Routes.host.name)
        }

        FooterHint {
            objectName: "ui:btn:action[filter]"
            anchors.verticalCenter: parent.verticalCenter
            gamepadButton: "Y_BUTTON"
            key: "Y"
            isControllerUsed: BlackMesaUtils.isControllerUsed
            // The column headings show which field it is on.
            label: L10n.strings.multiplayer.filter
            onClicked: joinPage.cycleFilterField()
        }

        FooterHint {
            objectName: "ui:btn:action[character]"
            anchors.verticalCenter: parent.verticalCenter
            gamepadButton: "STICK2"
            key: "C"
            isControllerUsed: BlackMesaUtils.isControllerUsed
            label: L10n.strings.multiplayer.character
            onClicked: joinPage.routeRequest(Routes.character.name)
        }

        Rectangle { id: searchBox
            visible: false
            anchors.verticalCenter: parent.verticalCenter
            width: visible ? Math.ceil(300 * Theme.heightScale) : 0
            height: visible ? Math.ceil(44 * Theme.heightScale) : 0
            color: "#40000000"
            border.width: 1
            border.color: searchInput.activeFocus ? Theme.colors.highlight : "#60ffffff"

            TextInput { id: searchInput
                anchors.fill: parent
                anchors.leftMargin: Math.ceil(12 * Theme.heightScale)
                anchors.rightMargin: Math.ceil(12 * Theme.heightScale)
                verticalAlignment: TextInput.AlignVCenter
                clip: true

                font.family: Theme.fonts.regular
                font.pixelSize: subtitleFontSize
                color: Theme.colors.buttonText
                selectionColor: Theme.colors.highlight
                selectByMouse: true

                onTextChanged: {
                    joinPage.searchText = text;
                    joinPage.rebuildServerList();
                }

                // Enter hands navigation back to the page. It must not reach the page
                // itself, where Enter joins the selected server.
                Keys.onReturnPressed: { appRoot.forceActiveFocus(); event.accepted = true; }
                Keys.onEnterPressed: { appRoot.forceActiveFocus(); event.accepted = true; }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text === ""
                    text: L10n.strings.multiplayer.search + ": " + joinPage.filterLabel
                    font.family: Theme.fonts.regular
                    font.pixelSize: subtitleFontSize
                    font.capitalization: Font.AllUppercase
                    color: Theme.colors.dimmedText
                }
            }
        }
    }

    // Column headings
    Item { id: columns
        anchors.left: listArea.left
        y: columnsY
        width: rowWidth
        height: columnFontSize

        SortHeading {
            x: 0
            text: L10n.strings.multiplayer.columnMap
            field: "map"
            sortField: joinPage.sortField
            sortDescending: joinPage.sortDescending
            onSortRequested: joinPage.sortBy(field)
        }

        SortHeading {
            x: thumbnailWidth + textMargin
            text: L10n.strings.multiplayer.columnName
            field: "name"
            sortField: joinPage.sortField
            sortDescending: joinPage.sortDescending
            onSortRequested: joinPage.sortBy(field)
        }

        SortHeading {
            anchors.horizontalCenter: playersHeading.horizontalCenter
            text: L10n.strings.multiplayer.columnPlayers
            field: "players"
            sortField: joinPage.sortField
            sortDescending: joinPage.sortDescending
            onSortRequested: joinPage.sortBy(field)
        }

        SortHeading {
            anchors.horizontalCenter: pingHeading.horizontalCenter
            text: L10n.strings.multiplayer.columnPing
            field: "ping"
            sortField: joinPage.sortField
            sortDescending: joinPage.sortDescending
            onSortRequested: joinPage.sortBy(field)
        }

        // Where the players and ping columns sit, as in the rows.
        Item { id: pingHeading
            anchors.right: parent.right
            width: pingWidth
            height: parent.height
        }

        Item { id: playersHeading
            anchors.right: pingHeading.left
            width: playersWidth
            height: parent.height
        }
    }

    ListModel { id: serverList }

    Item { id: listArea
        anchors.horizontalCenter: parent.horizontalCenter
        y: listTop
        width: contentWidth
        height: listBottom - listTop

        Flickable { id: listFlickable
            anchors.fill: parent
            anchors.rightMargin: scrollBarSpace
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: rows.height

            Column { id: rows
                width: rowWidth
                spacing: rowSpacing

                Repeater { id: rowRepeater
                    model: serverList

                    delegate: NavItem { id: serverRow
                        type: "join"
                        // A row the list is removing re-evaluates this with an index
                        // that no longer has a server (serverList.clear() on a rebuild).
                        readonly property var details: index >= 0 && index < serverList.count
                            ? joinPage.detailsOf(serverList.get(index))
                            : []
                        readonly property bool isFavorite: !!BlackMesaUtils.favoriteServers[connectionAddressString]
                            && BlackMesaUtils.favoriteServers[connectionAddressString].isFavorite

                        width: rowWidth
                        height: rowHeight
                        cursorShape: Qt.PointingHandCursor

                        onSelectedChanged: {
                            if (selected) {
                                scroller.ensureVisible(serverRow);
                                joinPage.selectedIndex = index;
                                joinPage.selectedAddress = connectionAddressString;
                                joinPage.selectedQueryPort = queryPort;
                            } else if (joinPage.selectedIndex === index) {
                                joinPage.clearSelection();
                            }
                        }

                        // Replaces NavItem's own click handler: typing focus has to
                        // leave the search field before the selection moves.
                        onClicked: {
                            appRoot.forceActiveFocus(); // typing goes back to navigation
                            BlackMesaUtils.selectElement(serverRow);
                        }

                        // Join with a double click; the footer hint and Enter / A also join.
                        onDoubleClicked: joinPage.requestJoin(serverList.get(index))

                        Rectangle { id: rowBackground
                            anchors.fill: parent
                            anchors.leftMargin: thumbnailWidth
                            // A faint black strip (90% transparent) behind rows not selected.
                            color: serverRow.selected ? Theme.colors.highlight : "#1A000000"
                        }

                        // Map thumbnail with the map name over it
                        Item { id: thumbnail
                            width: thumbnailWidth
                            height: parent.height
                            clip: true
                            opacity: isResponding ? 1.0 : 0.5

                            Rectangle {
                                anchors.fill: parent
                                color: "#111111"
                            }

                            Image { id: thumbnailImage
                                anchors.fill: parent
                                source: map !== "" ? "image://game/materials/vgui/multiplayer/map_backgrounds/" + map + "_0_widescreen_16_10.vtf" : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                opacity: status === Image.Ready ? 1.0 : 0.0

                                Behavior on opacity { OpacityAnimator { duration: 200 } }
                            }

                            // Stand-in for maps without artwork
                            Image {
                                visible: thumbnailImage.status !== Image.Ready
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: map !== "" ? -Math.ceil(10 * Theme.heightScale) : 0
                                width: Math.ceil(44 * Theme.heightScale)
                                height: width
                                source: "image://game/ui/themes/default/images/no-image.png"
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                opacity: 0.75
                            }

                            Rectangle {
                                visible: map !== ""
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: mapName.height + Math.ceil(10 * Theme.heightScale)
                                color: "#99000000"
                            }

                            Text { id: mapName
                                visible: map !== ""
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: Math.ceil(5 * Theme.heightScale)
                                width: parent.width - Math.ceil(16 * Theme.heightScale)
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: map.indexOf("dm_") === 0 ? map.substring(3) : map
                                font.family: Theme.fonts.bold
                                font.bold: true
                                font.pixelSize: subtitleFontSize
                                color: Theme.colors.buttonText
                            }
                        }

                        // Server name and details (network or address, game mode, last played)
                        Item {
                            anchors.left: thumbnail.right
                            anchors.leftMargin: textMargin
                            anchors.right: playersArea.left
                            anchors.verticalCenter: parent.verticalCenter
                            height: nameRow.height + detailsRow.height + Math.ceil(6 * Theme.heightScale)
                            opacity: isResponding || serverRow.selected ? 1.0 : 0.6

                            Row { id: nameRow
                                width: parent.width
                                spacing: Math.ceil(10 * Theme.heightScale)

                                // Favorite mark; with the mouse over the row, a click
                                // on it favorites or unfavorites the server.
                                MouseArea { id: starButton
                                    readonly property bool isShown: serverRow.isFavorite || serverRow.selected || serverRow.containsMouse

                                    visible: isShown
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: starSize
                                    height: starSize
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor

                                    onClicked: {
                                        BlackMesaUtils.selectElement(serverRow);
                                        joinPage.toggleFavorite(connectionAddressString, queryPort);
                                    }

                                    StarIcon {
                                        anchors.fill: parent
                                        filled: serverRow.isFavorite
                                        color: serverRow.selected ? Theme.colors.buttonText : Theme.colors.highlight
                                        opacity: serverRow.isFavorite || starButton.containsMouse ? 1.0 : 0.6
                                    }
                                }

                                Text {
                                    width: Math.min(implicitWidth, parent.width
                                        - (starButton.visible ? starButton.width + parent.spacing : 0)
                                        - (lockIcon.visible ? lockIcon.width + parent.spacing : 0))
                                    elide: Text.ElideRight
                                    text: name.trim()
                                    font.family: Theme.fonts.bold
                                    font.bold: true
                                    font.pixelSize: nameFontSize
                                    font.capitalization: Font.AllUppercase
                                    color: Theme.colors.buttonText
                                }

                                // Password protected servers
                                Item { id: lockIcon
                                    visible: isPasswordProtected
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.ceil(nameFontSize * 0.62)
                                    height: Math.ceil(nameFontSize * 0.92)

                                    Image { id: lockImage
                                        anchors.fill: parent
                                        source: "image://game/ui/themes/default/images/lock.png"
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        visible: false
                                    }

                                    // The accent colour, or white on the selected row's
                                    // accent fill.
                                    ColorOverlay {
                                        anchors.fill: lockImage
                                        source: lockImage
                                        color: serverRow.selected ? Theme.colors.buttonText : Theme.colors.highlight
                                    }
                                }
                            }

                            Row { id: detailsRow
                                anchors.top: nameRow.bottom
                                anchors.topMargin: Math.ceil(6 * Theme.heightScale)
                                spacing: Math.ceil(6 * Theme.heightScale)

                                Repeater {
                                    model: serverRow.details

                                    delegate: Row {
                                        spacing: Math.ceil(6 * Theme.heightScale)

                                        Text {
                                            visible: index > 0
                                            text: "/"
                                            font.family: Theme.fonts.bold
                                            font.bold: true
                                            font.pixelSize: subtitleFontSize
                                            color: Theme.colors.buttonText
                                        }

                                        Text {
                                            text: modelData
                                            font.family: Theme.fonts.bold
                                            font.bold: true
                                            font.pixelSize: subtitleFontSize
                                            font.capitalization: Font.AllUppercase
                                            color: serverRow.selected ? Theme.colors.buttonText : Theme.colors.highlight
                                        }
                                    }
                                }
                            }
                        }

                        // Players
                        Item { id: playersArea
                            anchors.right: pingArea.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: playersWidth
                            height: countFontSize

                            Text {
                                visible: !isResponding
                                anchors.centerIn: parent
                                text: "-"
                                font.family: Theme.fonts.bold
                                font.bold: true
                                font.pixelSize: countFontSize
                                color: Theme.colors.dimmedText
                            }

                            Row {
                                visible: isResponding
                                anchors.centerIn: parent
                                spacing: Math.ceil(8 * Theme.heightScale)

                                Text {
                                    text: playersOnServerCurrently.toString()
                                    font.family: Theme.fonts.bold
                                    font.bold: true
                                    font.pixelSize: countFontSize
                                    color: Theme.colors.buttonText
                                }

                                Text {
                                    text: "/"
                                    font.family: Theme.fonts.bold
                                    font.bold: true
                                    font.pixelSize: countFontSize
                                    color: serverRow.selected ? Theme.colors.buttonText : Theme.colors.highlight
                                }

                                Text {
                                    text: playersOnServerMaximum.toString()
                                    font.family: Theme.fonts.bold
                                    font.bold: true
                                    font.pixelSize: countFontSize
                                    color: serverRow.selected ? Theme.colors.buttonText : Theme.colors.highlight
                                }
                            }
                        }

                        // Ping
                        Item { id: pingArea
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: pingWidth
                            height: countFontSize

                            Text {
                                anchors.centerIn: parent
                                text: isResponding ? ping : "-"
                                font.family: Theme.fonts.bold
                                font.bold: true
                                font.pixelSize: countFontSize
                                color: isResponding || serverRow.selected ? Theme.colors.buttonText : Theme.colors.dimmedText
                            }
                        }
                    }
                }
            }
        }

        // Scrollbar beside the rows: track with an orange handle.
        ListScroller { id: scroller; flickable: listFlickable }

        VerticalScrollBar {
            flickable: listFlickable
            anchors.right: parent.right
            visible: serverList.count > 0
        }

        // Nothing to show: searching, no servers, or nothing matches the search.
        Column {
            visible: serverList.count === 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.ceil(60 * Theme.heightScale)
            spacing: Math.ceil(24 * Theme.heightScale)

            Spinner {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: joinPage.isSearching
                size: Math.ceil(64 * Theme.heightScale)
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: allServers.length > 0 ? L10n.strings.multiplayer.noMatches : searchTextState
                font.family: Theme.fonts.regular
                font.pixelSize: columnFontSize
                color: Theme.colors.dimmedText
            }
        }
    }

    // Query progress / result count
    Row {
        visible: serverList.count > 0
        anchors.left: listArea.left
        y: listBottom + Math.ceil(16 * Theme.heightScale)
        spacing: Math.ceil(10 * Theme.heightScale)

        Spinner {
            anchors.verticalCenter: parent.verticalCenter
            visible: joinPage.isSearching
            size: Math.ceil(22 * Theme.heightScale)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: searchTextState
            font.family: Theme.fonts.regular
            font.pixelSize: subtitleFontSize
            color: Theme.colors.dimmedText
        }
    }

    Alert { id: passwordAlert
        titleText: BlackMesaEngine.getLocalizedString("#GameUI_Password")
        messageText: pendingServerName

        function submit() {
            joinPage.connectToServer(pendingServerAddress, contentItem ? contentItem.password : "", pendingServerMap);
            passwordAlert.hide();
        }

        onStateChanged: {
            if (state === "visible" && contentItem) {
                contentItem.reset();
            }
        }

        contentComponent: Component {
            Rectangle {
                readonly property alias password: passwordInput.text

                function reset() {
                    passwordInput.text = "";
                    passwordInput.forceActiveFocus();
                }

                height: Math.ceil(44 * Theme.heightScale)
                color: "#40000000"
                border.width: 1
                border.color: passwordInput.activeFocus ? Theme.colors.highlight : "#60ffffff"

                TextInput { id: passwordInput
                    anchors.fill: parent
                    anchors.leftMargin: Math.ceil(12 * Theme.heightScale)
                    anchors.rightMargin: Math.ceil(12 * Theme.heightScale)
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true

                    echoMode: TextInput.Password
                    font.family: Theme.fonts.regular
                    font.pixelSize: joinPage.subtitleFontSize
                    color: Theme.colors.buttonText
                    selectionColor: Theme.colors.highlight
                    selectByMouse: true

                    // Enter (gamepad A) joins.
                    Keys.onReturnPressed: { passwordAlert.handleKey(event); event.accepted = true; }
                    Keys.onEnterPressed: { passwordAlert.handleKey(event); event.accepted = true; }

                    // Backspace (gamepad B) deletes while there is something to
                    // delete, and closes the dialog once the field is empty.
                    Keys.onPressed: {
                        if (event.key === Qt.Key_Backspace && text === "") {
                            passwordAlert.handleKey(event);
                            event.accepted = true;
                        }
                    }
                }
            }
        }

        actions: [
            AlertAction {
                role: "accept"
                text: L10n.strings.menus.join
                onTriggered: passwordAlert.submit()
            },
            AlertAction {
                role: "cancel"
                text: L10n.strings.buttons.cancel
                onTriggered: passwordAlert.hide()
            }
        ]
    }
}
