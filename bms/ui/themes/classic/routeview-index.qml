import QtQuick 2.9
import QtQuick.Controls 2.2
import QtGraphicalEffects 1.0
import CrowbarCollective 1.0
import "../default"

MainMenuView { id: classicMenu
	showsLayout: false

	// The page starts below the header row (main.qml).
	readonly property real pageTop: 128 * Theme.heightScale

	readonly property real labelX: 173 * Theme.widthScale
	readonly property real descriptionX: 577 * Theme.widthScale
	// From one entry to the next, and the top of the first one's capitals: the list ends
	// where the main menu's seven entries do, so the longer pause menu reaches up instead.
	readonly property real rowPitch: 73 * Theme.heightScale
	readonly property real firstCapTop: 510 * Theme.heightScale - Math.max(0, menuEntries.length - 7) * rowPitch

	// The classic WON menu sounds. Up when a section page opens over the menu, down when
	// going back to it. Section pages are pushed over this page and popped off again,
	// so it stays in the stack and sees both; dialogs (not section pages) stay silent.
	property bool hasLeftForSection: false

	Connections {
		target: classicMenu.StackView.view

		onCurrentItemChanged: {
			const page = classicMenu.StackView.view.currentItem;

			if (page === classicMenu) {
				if (hasLeftForSection) {
					hasLeftForSection = false;
					Sound.playEffect("common/launch_dnmenu1.wav");
				}
				return;
			}

			const route = page ? Routes[page.routeName] : null;

			if (!hasLeftForSection && route && route.isSectionPage) {
				hasLeftForSection = true;
				Sound.playEffect("common/launch_upmenu1.wav");
			}
		}
	}

	// Makes the pause menu darker than the default theme
	Rectangle {
		readonly property real overhang: 400 * Theme.heightScale

		visible: isInGame
		x: -overhang
		y: -pageTop - overhang
		width: classicMenu.width + 2 * overhang
		height: Theme.rootHeight + 2 * overhang
		color: "black"
		opacity: 0.55
	}

	Item { id: logo
		// Narrower screens (4:3) shrink it to keep the same margin on the right.
		readonly property real artScale: classicMenu.width > 0
			? Math.min(Theme.heightScale, (classicMenu.width - 2 * labelX) / 1404)
			: Theme.heightScale
		readonly property string source: "image://game/ui/themes/classic/images/logo.svg"

		// Only while the menu is on screen.
		readonly property bool isAnimating: classicMenu.visible

		readonly property real wordWidth: 1404 * artScale
		readonly property real capTop: 0.75 * artScale
		readonly property real capHeight: 87.65 * artScale

		// -1 - 1 across its range (7.4% of the word's width either way), and how strong
		// the flash is (0 - 1).
		property real drift: 0
		property real flare: 0
		readonly property real driftOffset: drift * 0.074 * wordWidth

		x: Math.round(labelX + driftOffset)
		y: Math.round(124 * Theme.heightScale - capTop - pageTop)
		width: Math.round(1404 * artScale)
		height: Math.round(93 * artScale)

		onIsAnimatingChanged: {
			if (!isAnimating) {
				flareAnimation.stop();
				flare = 0;
			}
		}

		// Each new target is reached in the time until the next one, so the drift never
		// stops, it only turns.
		Behavior on drift {
			NumberAnimation { duration: driftTimer.interval; easing.type: Easing.InOutSine }
		}

		Timer { id: driftTimer
			running: logo.isAnimating
			repeat: true
			triggeredOnStart: true
			onTriggered: {
				interval = 1200 + Math.random() * 1800;
				logo.drift = Math.random() * 2 - 1;
			}
		}

		// The flashes last a frame or two of the original's video, at varying strength.
		Timer {
			running: logo.isAnimating
			repeat: true
			interval: 1000
			onTriggered: {
				interval = 500 + Math.random() * 1300;
				flareAnimation.strength = 0.3 + 0.7 * Math.pow(Math.random(), 1.5);
				flareAnimation.restart();
			}
		}

		SequentialAnimation { id: flareAnimation
			property real strength: 1

			PropertyAction { target: logo; property: "flare"; value: flareAnimation.strength }
			PauseAnimation { duration: 50 }
			NumberAnimation { target: logo; property: "flare"; to: 0; duration: 30 }
		}

		Item { id: ghost
			readonly property real ghostScale: 2.1
			readonly property int reduction: 4

			x: Math.round(-0.357 * logo.wordWidth + 2.7 * logo.driftOffset)
			y: Math.round(logo.capTop * (1 - ghostScale) + 0.28 * logo.capHeight)
			width: Math.round(logo.width * ghostScale)
			height: Math.round(logo.height * ghostScale)
			opacity: 0.6 + 0.2 * logo.flare

			Image { id: ghostSource
				visible: false
				width: Math.round(ghost.width / ghost.reduction)
				height: Math.round(ghost.height / ghost.reduction)
				sourceSize: Qt.size(width, height)
				source: logo.source
			}

			// About 12 px of Gaussian deviation at 1080p, as measured.
			GaussianBlur {
				width: ghostSource.width
				height: ghostSource.height
				source: ghostSource
				radius: 9
				samples: 19
				transparentBorder: true
				cached: true
				transformOrigin: Item.TopLeft
				scale: ghost.reduction
			}
		}

		// The flash: the letters swell into a white bloom.
		Glow {
			anchors.fill: logoImage
			source: logoImage
			color: "white"
			radius: Math.ceil(14 * Theme.heightScale)
			samples: 1 + radius * 2
			spread: 0.45
			transparentBorder: true
			cached: true
			opacity: logo.flare
			visible: opacity > 0
		}

		Image { id: logoImage
			anchors.fill: parent
			// Rendered at the size it is drawn, so it stays sharp.
			sourceSize: Qt.size(width, height)
			source: logo.source
		}
	}

	Item { id: entries
		anchors.fill: parent

		Repeater {
			model: menuEntries

			delegate: MouseArea { id: entry
				objectName: "ui:menu-item"

				// Read by the navigation code (utils.qml), which also sets highlighted.
				property bool disabled: modelData.disabled
				property bool highlighted: false

				readonly property bool isLit: highlighted && !disabled
				// The capitals start this far below the entry's top, and are this tall.
				readonly property real capTopOffset: Math.round(24 * Theme.heightScale)
				readonly property real capHeight: Math.round(24 * Theme.heightScale)

				x: labelX
				y: Math.round(firstCapTop + index * rowPitch - capTopOffset - pageTop)
				width: descriptionX - labelX + description.implicitWidth
				height: Math.round(rowPitch)
				opacity: disabled ? 0.35 : 1.0

				hoverEnabled: true
				cursorShape: disabled ? Qt.ArrowCursor : Qt.PointingHandCursor

				onEntered: {
					if (!disabled) {
						BlackMesaUtils.selectElement(entry);
					}
				}

				onHighlightedChanged: {
					if (highlighted) {
						Sound.playEffect(Theme.sounds.buttonFocused);
					}
				}

				onPressed: mouse.accepted = !disabled
				onClicked: {
					Sound.playEffect(Theme.sounds.buttonClicked);
					classicMenu.activate(modelData.key);
				}

				Text { id: label
					anchors.baseline: parent.top
					anchors.baselineOffset: entry.capTopOffset + entry.capHeight
					text: modelData.label
					font.family: ClassicTheme.fonts.label
					font.bold: true
					font.pixelSize: Math.ceil(33 * Theme.heightScale)
					color: entry.isLit ? ClassicTheme.colors.labelHighlighted : ClassicTheme.colors.label

					Behavior on color { ColorAnimation { duration: 120 } }
				}

				Text { id: description
					x: descriptionX - labelX
					anchors.baseline: parent.top
					anchors.baselineOffset: entry.capTopOffset + entry.capHeight + Math.round(Theme.heightScale)
					text: L10n.strings.menuDescriptions[modelData.key] || ""
					font.family: ClassicTheme.fonts.description
					font.pixelSize: Math.ceil(32 * Theme.heightScale)
					color: entry.isLit ? ClassicTheme.colors.descriptionHighlighted : ClassicTheme.colors.description

					Behavior on color { ColorAnimation { duration: 120 } }
				}
			}
		}
	}
}
