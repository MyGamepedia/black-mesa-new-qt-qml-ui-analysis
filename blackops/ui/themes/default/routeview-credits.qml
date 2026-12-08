import QtQuick 2.9
import QtQuick.Controls 2.2
import CrowbarCollective 1.0

// Credits: the people in credits.json, in one scrolling list grouped by section. The
// footer plays the credits level, if the file names one. A game's own credits.json
// takes the place of Black Mesa's.
RouteView { id: creditsPage
    readonly property string creditsFile: "ui/themes/default/credits.json"

    // The level the footer plays; "" without one.
    property string creditsLevel: ""

    property int listWidth: Math.ceil(930 * Theme.heightScale)
    property int columns: 3
    property int cardSpacing: Math.ceil(16 * Theme.heightScale)
    property int cardWidth: Math.floor((listWidth - cardSpacing * (columns - 1)) / columns)
    property int cardHeight: Math.ceil(90 * Theme.heightScale)
    property int cardPadding: Math.ceil(18 * Theme.heightScale)
    property int sectionHeight: Math.ceil(64 * Theme.heightScale)

    property int listTop: Math.ceil(185 * Theme.heightScale)
    property int listBottom: Math.ceil(766 * Theme.heightScale)

    property int nameFontSize: Math.ceil(20 * Theme.heightScale)
    property int detailFontSize: Math.ceil(15 * Theme.heightScale)
    property int sectionFontSize: Math.ceil(24 * Theme.heightScale)

    readonly property color cardColor: "#10000000"
    readonly property color cardBorderColor: "#10ffffff"
    readonly property int cardBorder: Math.max(1, Math.floor(Theme.heightScale))

    // The rows of the list: a section heading, or a row of up to `columns` people.
    property var rows: []

    // Everyone in list order, with the row and column of their card.
    property var people: []

    // Footer action: play the credits level.
    function playCredits() {
        if (!creditsLevel) {
            return;
        }

        if (BlackMesaEngine.isInGame && !BlackMesaEngine.isLevelMainMenuBackground) {
            confirmPlayAlert.show();
            return;
        }

        BlackMesaUtils.loadMap(creditsLevel);
    }

    // Groups the people into rows under their section headings.
    function buildRows() {
        var rowList = [];
        var personList = [];

        function addSection(label, entries) {
            rowList.push({ section: label, people: [] });

            entries.forEach(function (entry) {
                var row = rowList[rowList.length - 1];

                if (row.section || row.people.length === columns) {
                    row = { section: "", people: [] };
                    rowList.push(row);
                }

                const person = {
                    index: personList.length,
                    row: rowList.length - 1,
                    column: row.people.length,
                    nickname: entry.nickname,
                    fullName: entry.fullName,
                    language: entry.language
                };

                row.people.push(person);
                personList.push(person);
            });
        }

        // { creditsLevel, sections: [{ title (a #token or text), people: [{ nickname, fullName, language }] }] }
        var credits = {};

        try {
            credits = JSON.parse(BlackMesaEngine.readAllText(creditsFile, "GAME") || "{}");
        } catch (error) {
            console.warn("Credits: can't read " + creditsFile + ": " + error);
        }

        creditsLevel = credits.creditsLevel || "";

        (credits.sections || []).forEach(function (section) {
            addSection(L10n.getString(section.title || ""), (section.people || []).map(function (entry) {
                return {
                    nickname: entry.nickname || "",
                    fullName: entry.fullName || "",
                    language: entry.language || ""
                };
            }));
        });

        people = personList;
        rows = rowList;
    }

    Component.onCompleted: buildRows()

    // Keeps the mouse position current between the cards (utils.qml, selectElementOnHover).
    MouseArea {
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        acceptedButtons: Qt.NoButton

        onPositionChanged: BlackMesaUtils.noteMousePosition(mapToItem(null, mouse.x, mouse.y))
    }

    Item { id: listArea
        anchors.horizontalCenter: parent.horizontalCenter
        y: listTop
        width: listWidth + Math.ceil(34 * Theme.heightScale)
        height: listBottom - listTop

        // The whole grid is one navigation item that keeps its own selection, so only
        // the rows on screen need cards; the navigation hands it the arrow keys
        // (utils.qml, processSelfManagedNavigation).
        NavItem { id: grid
            type: "grid"
            width: listWidth
            height: parent.height

            // The cards follow the mouse themselves.
            hoverEnabled: false
            acceptedButtons: Qt.NoButton

            // Index in `people` of the selected card.
            property int currentPerson: 0

            // Left / right walk the list; up / down move to the same column of the
            // next row of cards, skipping the headings.
            function navigate(dx, dy) {
                if (!people.length) {
                    return;
                }

                var next = currentPerson + dx;

                if (dy) {
                    const person = people[currentPerson];
                    var row = person.row + dy;

                    while (row >= 0 && row < rows.length && rows[row].section) {
                        row += dy;
                    }

                    if (row < 0) {
                        next = 0;
                    } else if (row >= rows.length) {
                        next = people.length - 1;
                    } else {
                        next = rows[row].people[Math.min(person.column, rows[row].people.length - 1)].index;
                    }
                }

                select(Math.max(0, Math.min(people.length - 1, next)));
            }

            function select(index) {
                if (index === currentPerson) {
                    return;
                }

                currentPerson = index;
                Sound.playEffect(Theme.sounds.buttonFocused);
                scroller.ensureIndexVisible(people[index].row);
            }

            // Hovering a card selects it, but only when the mouse itself moved; as a
            // hover selection it leaves a list that is already scrolling alone.
            function hoverPerson(index, scenePosition) {
                if (BlackMesaUtils.selectElementOnHover(grid, scenePosition)) {
                    BlackMesaUtils.isHoverSelection = true;
                    select(index);
                    BlackMesaUtils.isHoverSelection = false;
                }
            }

            ListView { id: list
                anchors.fill: parent
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: cardSpacing
                cacheBuffer: (cardHeight + cardSpacing) * 2
                model: rows

                delegate: Item { id: rowItem
                    readonly property var row: modelData

                    width: listWidth
                    height: row.section ? sectionHeight : cardHeight

                    Text {
                        visible: !!rowItem.row.section
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Math.ceil(10 * Theme.heightScale)
                        text: rowItem.row.section
                        textFormat: Text.PlainText
                        font.family: Theme.fonts.bold
                        font.bold: true
                        font.pixelSize: sectionFontSize
                        font.capitalization: Font.AllUppercase
                        color: Theme.colors.buttonText
                    }

                    Row {
                        spacing: cardSpacing

                        Repeater {
                            model: rowItem.row.people
                            delegate: personCard
                        }
                    }
                }
            }
        }

        ListScroller { id: scroller; flickable: list }

        // Scrollbar beside the cards: track with an orange handle.
        VerticalScrollBar {
            flickable: list
            anchors.right: parent.right
        }
    }

    Component { id: personCard
        MouseArea { id: card
            readonly property var person: modelData
            readonly property bool selected: grid.selected && grid.currentPerson === person.index

            width: cardWidth
            height: cardHeight
            hoverEnabled: true

            onEntered: grid.hoverPerson(person.index, mapToItem(null, mouseX, mouseY))
            onPositionChanged: grid.hoverPerson(person.index, mapToItem(null, mouseX, mouseY))

            onClicked: {
                BlackMesaUtils.selectElement(grid);
                grid.select(person.index);
            }

            Rectangle {
                anchors.fill: parent
                color: cardColor
                border.width: card.selected ? Math.max(1, Math.ceil(2 * Theme.heightScale)) : cardBorder
                border.color: card.selected ? Theme.colors.highlight : cardBorderColor
            }

            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: cardPadding
                anchors.rightMargin: cardPadding
                anchors.verticalCenter: parent.verticalCenter
                // The font's line boxes carry more space below the text than above.
                anchors.verticalCenterOffset: -Math.ceil(2 * Theme.heightScale)

                // Fixed line heights instead of the font's own, which leave uneven gaps
                // (more between the two small uppercase lines than under the name).

                Text {
                    width: parent.width
                    text: card.person.nickname
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.family: Theme.fonts.bold
                    font.bold: true
                    font.pixelSize: nameFontSize
                    lineHeightMode: Text.FixedHeight
                    lineHeight: Math.ceil(24 * Theme.heightScale)
                    color: Theme.colors.buttonText
                }

                Text {
                    visible: text.length > 0
                    width: parent.width
                    text: card.person.fullName
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.family: Theme.fonts.bold
                    font.bold: true
                    font.pixelSize: detailFontSize
                    font.capitalization: Font.AllUppercase
                    lineHeightMode: Text.FixedHeight
                    lineHeight: Math.ceil(20 * Theme.heightScale)
                    color: Theme.colors.dimmedText
                }

                Text {
                    visible: text.length > 0
                    width: parent.width
                    text: card.person.language
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.family: Theme.fonts.bold
                    font.bold: true
                    font.pixelSize: detailFontSize
                    font.capitalization: Font.AllUppercase
                    lineHeightMode: Text.FixedHeight
                    lineHeight: Math.ceil(20 * Theme.heightScale)
                    color: Theme.colors.highlight
                }
            }
        }
    }

    // Playing the credits level ends the game in progress.
    Alert { id: confirmPlayAlert
        titleText: L10n.strings.credits.playCredits
        messageText: L10n.strings.credits.playWarning

        actions: [
            AlertAction {
                role: "accept"
                text: L10n.strings.credits.playCredits
                onTriggered: {
                    confirmPlayAlert.hide();
                    BlackMesaUtils.loadMap(creditsLevel);
                }
            },
            AlertAction {
                role: "cancel"
                text: L10n.strings.buttons.cancel
                onTriggered: confirmPlayAlert.hide()
            }
        ]
    }
}
