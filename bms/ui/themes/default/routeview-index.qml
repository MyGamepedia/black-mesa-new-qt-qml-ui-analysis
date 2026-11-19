import QtQuick 2.9
import QtQuick.Controls 2.2
import QtGraphicalEffects 1.0
import CrowbarCollective 1.0

// Main menu / pause menu: logo, a vertical list of entries and (outside of a
// game) the promo card in the top-right corner.
RouteView { id: menuView
	property bool isInGame: false

	// Entries shown in the list: { key, label, disabled }
	property var menuEntries: []

	// Off, a page built on this one draws the menu itself (themes/classic): it lists
	// menuEntries and calls activate(key).
	property bool showsLayout: true

	// For a page built on this one that keeps the layout: a function(entries) returning
	// the entries to list instead, a logo of its own in place of the Black Mesa one, and
	// customEntryActivated for the keys of its own entries.
	property var editEntries: null
	property Component customLogo: null
	signal customEntryActivated(string key)

	property int menuLeftMargin: Math.ceil(120 * Theme.widthScale)
	property int logoTopMargin: Math.ceil(160 * Theme.heightScale)
	property int logoHeight: Math.ceil(86 * Theme.heightScale)
	property int logoWidth: Math.ceil(logoHeight * 609 / 69)
	property int menuTopMargin: Math.ceil(45 * Theme.heightScale)
	property int chapterFontSize: Math.ceil(21 * Theme.heightScale)

	function buildMenu() {
		var menus = L10n.strings.menus;
		var buttons = L10n.strings.buttons;
		var isMultiplayer = appRoot.isInMultiplayerMode;
		var canLoad = BlackMesaUtils.getSaveGames().length > 0 && !isMultiplayer;
		
		var tempMenuList;
		
		if (isInGame) {
			// Saves don't exist in multiplayer, so those entries are left out there.
			// A match lists its team page instead, and the character page, as the
			// server list it lives under is out of reach.
			var multiplayer = L10n.strings.multiplayer;
			var teamState = BlackMesaUtils.teamState;

			var middle = isMultiplayer
				? [
					{
						key: "team",
						label: teamState && !teamState.isTeamplay ? multiplayer.playOrSpectate : multiplayer.changeTeam,
						disabled: !teamState
					},
					{ key: "character", label: multiplayer.character, disabled: false }
				]
				: [
					{ key: "quicksave", label: buttons.quicksave, disabled: false },
					{ key: "savegame", label: buttons.saveGame, disabled: false },
					{ key: "loadgame", label: menus.loadgame, disabled: !canLoad }
				];

			tempMenuList = [
				{ key: "resume", label: buttons.resume, disabled: false }
			].concat(middle, [
				{ key: "achievements", label: menus.achievements, disabled: false },
				{ key: "options", label: menus.options, disabled: false },
				{ key: "disconnect", label: L10n.leaveGameLabel(isMultiplayer), disabled: false },
				{ key: "quit", label: buttons.quit, disabled: false }
			]);
		} else {
			tempMenuList = [
				{ key: "newgame", label: menus.newgame, disabled: false },
				{ key: "loadgame", label: menus.loadgame, disabled: !canLoad },
				{ key: "multiplayer", label: menus.multiplayer, disabled: false },
				{ key: "addons", label: menus.addons, disabled: false },
				{ key: "achievements", label: menus.achievements, disabled: false },
				{ key: "options", label: menus.options, disabled: false },
				{ key: "quit", label: buttons.quit, disabled: false }
			].filter(function(entry) {
				return entry.key !== "multiplayer" || !Theme.overrides.singleplayerOnly;
			});
		}

		if (typeof editEntries === "function") {
			tempMenuList = editEntries(tempMenuList);
		}
		menuEntries = tempMenuList;
	}

	function activate(key) {
		switch (key) {
		case "newgame": menuView.routeRequest(Routes.newgame.name); break;
		case "loadgame": menuView.routeRequest(Routes.loadgame.name); break;
		case "savegame": menuView.routeRequest(Routes.savegame.name); break;
		case "multiplayer": menuView.routeRequest(Routes.multiplayer.name); break;
		case "character": menuView.routeRequest(Routes.character.name); break;
		case "team": menuView.routeRequest(Routes.team.name); break;
		case "addons":
			BlackMesaUtils.refreshCustomGames();
			menuView.routeRequest(Routes.steamworkshop.name);
			break;
		case "achievements": menuView.routeRequest(Routes.achievements.name); break;
		case "options": menuView.routeRequest(Routes.options.name); break;
		case "quit": menuView.routeRequest(isInGame ? Routes.savebeforequit.name : Routes.quit.name); break;
		case "resume": BlackMesaEngine.executeClientCommand("gameui_hide"); break;
		case "quicksave": menuView.saveGameRequest("quick"); break;
		case "disconnect": menuView.routeRequest(Routes.disconnect.name); break;
		default: menuView.customEntryActivated(key); break;
		}
	}

	// The pause menu's footer hint favorites the server the game is on (the footer
	// shows it while favoriteActionLabel is set, as on the server lists).
	readonly property bool isCurrentServerFavorite: !!BlackMesaUtils.currentServer
		&& BlackMesaUtils.isFavoriteServer(BlackMesaUtils.currentServer.address)

	readonly property string favoriteActionLabel: !isInGame || !BlackMesaUtils.currentServer ? ""
		: isCurrentServerFavorite ? L10n.strings.multiplayer.removeServerFavorite
		: L10n.strings.multiplayer.addServerFavorite

	function processFavoriteAction() {
		var server = BlackMesaUtils.currentServer;

		if (server) {
			BlackMesaUtils.setServerFavorite(server.address, server.queryPort, !isCurrentServerFavorite);
		}
	}

	// Re-register the entries for keyboard/gamepad navigation when the list changes
	// without a route change (the router re-scans after its own transitions).
	function rescanNavigation() {
		// Called later (Qt.callLater): the router may have destroyed the page by
		// then, which leaves appRoot undefined here.
		if (typeof appRoot === "undefined") {
			return;
		}

		BlackMesaUtils.clearUIElementsData();
		BlackMesaUtils.traverseUIElements(appRoot);
		BlackMesaUtils.afterTraverseCallback();
	}

	Component.onCompleted: {
		isInGame = appRoot.isInGame;
		buildMenu();
	}

	// The router passes isInGame only when it creates the page. After a level load the
	// menu page is created while isInGame is still false and then reused for the first
	// pause, so follow the app state to switch to the pause menu entries.
	Connections {
		target: appRoot
		onIsInGameChanged: menuView.isInGame = appRoot.isInGame

		// Multiplayer has entries of its own, and the app may only learn it is
		// in a match after the menu was built.
		onIsInMultiplayerModeChanged: {
			buildMenu();
			Qt.callLater(rescanNavigation);
		}
	}

	onIsInGameChanged: {
		buildMenu();
		Qt.callLater(rescanNavigation);
	}

	// Back from a page that may have saved or deleted games: Load Game follows
	// whether any save is left.
	StackView.onActivated: {
		var wasDisabled = loadGameDisabled();
		buildMenu();

		if (loadGameDisabled() !== wasDisabled) {
			Qt.callLater(rescanNavigation);
		}
	}

	function loadGameDisabled() {
		var entry = menuEntries.find(function(e) { return e.key === "loadgame"; });
		return !entry || entry.disabled;
	}

	Column { id: content
		visible: showsLayout
		x: menuLeftMargin
		y: logoTopMargin

		// A page built on this one may show its own logo instead (customLogo).
		Loader {
			active: !!customLogo
			visible: active
			sourceComponent: customLogo
		}

		// The logo keeps the old PNG's place: that art (839x97) was drawn logoHeight tall.
		// The SVG's letters are the same size in its units, with a little more margin
		// (844x103, letters from 16.55, 17.07 instead of 16, 15), so it is drawn at the
		// same scale and moved up to put them where the PNG had them.
		Item { id: logo
			visible: !customLogo
			width: logoWidth
			height: logoHeight

			readonly property real artScale: logoHeight / 97

			Image { id: logoImage
				x: Math.round((16 - 16.55) * logo.artScale)
				y: Math.round((15 - 17.07) * logo.artScale)
				width: Math.round(844 * logo.artScale)
				height: Math.round(103 * logo.artScale)
				// Rendered at the size it is drawn, so it stays sharp.
				sourceSize: Qt.size(width, height)
				source: "image://game/ui/themes/default/images/logo.svg"
				visible: false
			}

			// The PNG's shadow, measured from it: black at 38%, not offset, a Gaussian
			// blur of 6.5 px at its own size (DropShadow's deviation is (radius + 1) / 3.3333).
			DropShadow {
				anchors.fill: logoImage
				source: logoImage
				transparentBorder: true
				color: Qt.rgba(0, 0, 0, 0.38)
				radius: Math.round(6.5 * logo.artScale * 3.3333 - 1)
				samples: 1 + radius * 2
				// It never changes: render the blur once.
				cached: true
			}
		}

		// Chapter and time, only while paused in a game.
		Text { id: chapterText
			visible: false
			topPadding: Math.ceil(12 * Theme.heightScale)
			leftPadding: Math.ceil(12 * Theme.heightScale)
			font.family: Theme.fonts.light
			font.pixelSize: chapterFontSize
			font.capitalization: Font.AllUppercase
			color: Theme.colors.buttonText
			style: Text.Raised
			styleColor: "#60000000"

			function refresh() {
				var chapter = BlackMesaEngine.getLocalizedString(BlackMesaEngine.chapterName);
				var time = Theme.getDateTimeString(new Date());
				text = chapter ? chapter + "  —  " + time : time;
			}

			Timer {
				interval: 1000
				running: chapterText.visible
				repeat: true
				triggeredOnStart: true
				onTriggered: chapterText.refresh()
			}
		}

		Item {
			width: 1
			height: menuTopMargin
		}

		Repeater {
			model: menuEntries

			delegate: MenuButton {
				text: modelData.label
				disabled: modelData.disabled
				onClicked: menuView.activate(modelData.key)
			}
		}
	}

	PromoCard {
		// visible: !isInGame
		visible: false
		anchors.top: parent.top
		anchors.right: parent.right
		// The card sits in the (empty) header area above the route view.
		anchors.topMargin: -Math.ceil(60 * Theme.heightScale)
	}
}
