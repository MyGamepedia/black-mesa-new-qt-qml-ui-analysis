import QtQuick 2.9
import QtQuick.Controls 2.2
import CrowbarCollective 1.0

Item { id: container
    anchors.left: parent.left
    anchors.right: parent.right

    height: parent.height * 0.375

    opacity: 0.0
    visible: opacity > 0.0009765625

    enabled: visible
    state: "closed"

    readonly property int fontPixelSize: Math.ceil(16 * Theme.heightScale)

    // Gives the input the keys again, e.g. when the menu reopens over the open console.
    function refocus() {
        commandField.forceActiveFocus();
    }

    // The output is one read-only rich-text TextEdit so selection can span lines and
    // Ctrl+C copies. Every engine line (the client already splits on "\n") becomes its
    // own block, and each batch goes in as a single HTML insert: inserting line by line
    // re-lays out the growing document every time and stalls on a flood.
    QtObject { id: output
        // Same budget as the VGUI console (RichText's default 64K characters): once it's
        // exceeded, the oldest half goes in one cut, here rounded to whole lines.
        property int maxChars: 64 * 1024
        property var lineLengths: []     // plain-text length of each block, for trimming
        property int totalChars: 0       // sum of lineLengths
        property bool followTail: true  // keep scrolled to the bottom as text arrives

        function escapeMarkup(value) {
            return value.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
        }

        // messages: [{ color, text }], one line each
        function appendLines(messages) {
            var first, i, text, html, batchChars;

            if (messages.length === 0) {
                return;
            }

            // Of a flood, only insert the tail that fits the budget.
            first = messages.length;
            batchChars = 0;

            while (first > 0 && batchChars + messages[first - 1].text.length + 1 <= maxChars) {
                first--;
                batchChars += messages[first].text.length + 1;
            }

            // A single line over the budget still shows.
            first = Math.min(first, messages.length - 1);

            html = "";

            for (i = first; i < messages.length; i++) {
                // An empty block would be dropped by the HTML import, so keep a space.
                text = messages[i].text.replace(/\r/g, "") || " ";

                html += "<div style=\"white-space:pre-wrap; color:" + messages[i].color + "\">" + escapeMarkup(text) + "</div>";
                lineLengths.push(text.length);
                totalChars += text.length + 1;
            }

            outputText.append(html);
            trim();
        }

        function trim() {
            var removeCount, removeLength;

            if (totalChars <= maxChars) {
                return;
            }

            removeCount = 0;
            removeLength = 0;

            while (removeCount < lineLengths.length - 1 && totalChars - removeLength > maxChars / 2) {
                removeLength += lineLengths[removeCount] + 1; // + the block separator
                removeCount++;
            }

            outputText.remove(0, removeLength);
            lineLengths.splice(0, removeCount);
            totalChars -= removeLength;
        }

        function clear() {
            outputText.text = "";
            lineLengths = [];
            totalChars = 0;
        }

        function scrollToEnd() {
            followTail = true;
            outputView.contentY = Math.max(0, outputView.contentHeight - outputView.height);
        }
    }

    Rectangle { id: background
        anchors.fill: parent
        color: Theme.devConsole.colors.background
    }

    Flickable { id: outputView
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: commandField.top

        clip: true

        contentWidth: width
        contentHeight: outputText.height

        // Mouse drags select text instead of flicking; the wheel is handled below.
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: VerticalScrollBar { id: outputScrollBar }

        onContentYChanged: {
            output.followTail = contentY >= contentHeight - height - 1;
        }

        onContentHeightChanged: {
            if (output.followTail) {
                output.scrollToEnd();
            }
        }

        onHeightChanged: {
            if (output.followTail) {
                output.scrollToEnd();
            }
        }

        TextEdit { id: outputText
            width: outputView.width - outputScrollBar.width

            readOnly: true
            selectByMouse: true
            persistentSelection: false
            textFormat: TextEdit.RichText
            wrapMode: TextEdit.Wrap

            font.family: Theme.fonts.devConsole
            font.pixelSize: container.fontPixelSize

            color: Theme.devConsole.colors.message
            selectionColor: Theme.devConsole.colors.inputText
            selectedTextColor: Theme.devConsole.colors.background

            // Follow the selection when dragging past the top or bottom edge.
            onCursorRectangleChanged: {
                if (!activeFocus || selectionStart === selectionEnd) {
                    return;
                }

                if (cursorRectangle.y < outputView.contentY) {
                    outputView.contentY = Math.max(0, cursorRectangle.y);
                } else if (cursorRectangle.y + cursorRectangle.height > outputView.contentY + outputView.height) {
                    outputView.contentY = Math.min(outputView.contentHeight - outputView.height, cursorRectangle.y + cursorRectangle.height - outputView.height);
                }
            }

            // Ctrl+C / Ctrl+A stay here; anything typed goes to the input line.
            Keys.onPressed: {
                // Modifier keys alone must not move focus (it would drop the selection
                // before Ctrl+C). Don't rely on event.modifiers for them: QKeyEvent flips
                // a modifier key's own bit, so in-game a Ctrl press reports ctrl=false.
                if (event.key === Qt.Key_Control || event.key === Qt.Key_Shift || event.key === Qt.Key_Alt || event.key === Qt.Key_Meta
                    || (event.modifiers & Qt.ControlModifier)) {
                    return;
                }

                commandField.forceActiveFocus();

                if (event.text.length > 0 && event.text.charCodeAt(0) >= 32) {
                    commandField.insert(commandField.cursorPosition, event.text);
                }

                event.accepted = true;
            }

            Component.onCompleted: output.appendLines([{ color: "gold", text: "Black Mesa Console Initialized" }])
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton

            onWheel: {
                var step, notches;

                // 120 per notch; high-resolution wheels send less, so count every
                // event as at least one notch.
                step = Math.ceil(container.fontPixelSize * 1.5) * 3;
                notches = wheel.angleDelta.y / 120;

                if (notches !== 0 && Math.abs(notches) < 1) {
                    notches = notches > 0 ? 1 : -1;
                }

                outputView.contentY = Math.max(0, Math.min(outputView.contentHeight - outputView.height,
                                                           outputView.contentY - notches * step));
            }
        }
    }

    TextField { id: commandField
        QtObject { id: history
            property var entries: []
            property int entryIndex: 0

            onEntriesChanged: {
                entryIndex = entries.length;
            }

            onEntryIndexChanged: {
                if (entryIndex < 0) {
                    entryIndex = 0;

                    return;
                }

                if (entryIndex > entries.length) {
                    entryIndex = entries.length;

                    return;
                }

                suggestions.suppressed = true;
                commandField.clear();

                if (entryIndex < entries.length) {
                    commandField.text = entries[entryIndex];
                }

                suggestions.suppressed = false;
                suggestions.hide();
            }
        }

        anchors.left: parent.left
        anchors.right: parent.right

        anchors.bottom: parent.bottom

        color: Theme.devConsole.colors.inputText

        selectionColor: Theme.devConsole.colors.inputText
        selectedTextColor: Theme.devConsole.colors.background

        font.family: Theme.fonts.devConsole
        font.pixelSize: container.fontPixelSize

        selectByMouse: true

        placeholderText: BlackMesaEngine.getLocalizedString("#BlackMesaUI_Console_Hint")

        background: Item {
            anchors.fill: parent
        }

        onActiveFocusChanged: {
            if (!activeFocus) {
                suggestions.hide();
            }
        }

        onTextChanged: {
            if (!suggestions.suppressed) {
                suggestions.update();
            }
        }

        onAccepted: {
            suggestions.hide();

            if (text.toLowerCase().trim() !== "clear") {
                BlackMesaEngine.printConsoleMessage(Theme.devConsole.colors.message, "> " + text + "\n");
            }

            BlackMesaEngine.executeClientCommandUnrestricted(text);

            history.entries.push(text);
            history.entries = history.entries;
        }

        Keys.onPressed: {
            switch (event.key) {
            case Qt.Key_Tab:
                event.accepted = true;
                suggestions.step(event.modifiers & Qt.ShiftModifier ? -1 : 1);
                break;
            case Qt.Key_Backtab:
                event.accepted = true;
                suggestions.step(-1);
                break;
            case Qt.Key_Down:
                event.accepted = true;

                if (suggestions.active) {
                    suggestions.step(1);
                } else {
                    history.entryIndex++;
                }
                break;
            case Qt.Key_Up:
                event.accepted = true;

                if (suggestions.active) {
                    suggestions.step(-1);
                } else {
                    history.entryIndex--;
                }
                break;
            case Qt.Key_Escape:
                if (suggestions.active) {
                    event.accepted = true;
                    suggestions.hide();
                }
                break;
            }
        }
    }

    // Live completion list under the input line, like the fallback (VGUI) console.
    // Typing re-queries the engine; Tab / Up / Down walk the list and write the
    // highlighted entry into the input without re-querying.
    Rectangle { id: suggestions
        property var entries: []        // [{ name, value, completion }]
        property bool suppressed: false
        property string typedText: ""    // input before the user started walking the list
        property int maxVisibleRows: 10

        readonly property bool active: entries.length > 0
        readonly property real rowHeight: Math.ceil(suggestionsFontMetrics.height * 1.25)
        readonly property real horizontalPadding: Math.ceil(8 * Theme.heightScale)

        function hide() {
            entries = [];
        }

        function update() {
            var input, segmentStart, segment, leading, spaceIndex, commandName, results, list, i, result, valueIndex, maxChars;

            input = commandField.text;

            // Complete the last command of a ";" separated line.
            segmentStart = input.lastIndexOf(";") + 1;

            while (segmentStart < input.length && input.charAt(segmentStart) === " ") {
                segmentStart++;
            }

            leading = input.substring(0, segmentStart);
            segment = input.substring(segmentStart);

            if (segment.trim().length === 0) {
                hide();
                return;
            }

            list = [];
            spaceIndex = segment.indexOf(" ");

            if (spaceIndex === -1) {
                // Commands and cvars; cvars come back as "name value".
                results = BlackMesaEngine.listConsoleAutocompleteEntries(segment);

                for (i = 0; i < results.length; i++) {
                    result = results[i];
                    valueIndex = result.indexOf(" ");

                    list.push({
                        name: valueIndex === -1 ? result : result.substring(0, valueIndex),
                        value: valueIndex === -1 ? "" : result.substring(valueIndex + 1)
                    });
                }

                for (i = 0; i < list.length; i++) {
                    list[i].completion = leading + list[i].name + " ";
                }
            } else {
                // Arguments of commands with an autocomplete callback (map, load, exec...).
                commandName = segment.substring(0, spaceIndex);
                results = BlackMesaEngine.listConsoleSuggestions(commandName, segment.substring(spaceIndex + 1));

                for (i = 0; i < results.length; i++) {
                    list.push({
                        name: results[i],
                        value: "",
                        completion: leading + commandName + " " + results[i]
                    });
                }
            }

            // Nothing left to suggest once the only match is what's already typed.
            if (list.length === 1 && list[0].value === "" && list[0].completion.trim() === input.trim()) {
                list = [];
            }

            maxChars = 0;

            for (i = 0; i < list.length; i++) {
                maxChars = Math.max(maxChars, list[i].name.length + (list[i].value.length > 0 ? list[i].value.length + 2 : 0));
            }

            typedText = input;
            suggestionsView.longestEntryChars = maxChars;
            entries = list;
            // After the model swap: ListView resets currentIndex to 0 on a new model.
            suggestionsView.currentIndex = -1;
        }

        // Moves the highlight; index -1 is "nothing picked", which restores what was typed.
        function step(direction) {
            var index;

            if (!active) {
                return;
            }

            index = suggestionsView.currentIndex + direction;

            if (index >= entries.length) {
                index = -1;
            } else if (index < -1) {
                index = entries.length - 1;
            }

            pick(index);
        }

        function pick(index) {
            suggestionsView.currentIndex = index;

            if (index >= 0) {
                suggestionsView.positionViewAtIndex(index, ListView.Contain);
            }

            suppressed = true;
            commandField.text = index >= 0 ? entries[index].completion : typedText;
            commandField.cursorPosition = commandField.length;
            suppressed = false;
        }

        FontMetrics { id: suggestionsFontMetrics
            font.family: Theme.fonts.devConsole
            font.pixelSize: container.fontPixelSize
        }

        visible: active && container.state === "opened"

        anchors.top: parent.bottom
        x: commandField.leftPadding

        width: Math.min(container.width - x,
                        suggestionsView.longestEntryChars * suggestionsFontMetrics.averageCharacterWidth + horizontalPadding * 2 + (suggestionsScrollBar.visible ? suggestionsScrollBar.width : 0) + 2)
        height: Math.min(entries.length, maxVisibleRows) * rowHeight + 2

        color: Theme.devConsole.colors.suggestionsBackground
        border.color: Theme.devConsole.colors.suggestionsBorder
        border.width: 1

        ListView { id: suggestionsView
            property int longestEntryChars: 0

            anchors.fill: parent
            anchors.margins: 1

            clip: true
            currentIndex: -1
            highlightFollowsCurrentItem: false
            boundsBehavior: Flickable.StopAtBounds

            model: suggestions.entries

            ScrollBar.vertical: VerticalScrollBar { id: suggestionsScrollBar
                visible: suggestions.entries.length > suggestions.maxVisibleRows
            }

            delegate: Rectangle {
                width: suggestionsView.width
                height: suggestions.rowHeight

                color: index === suggestionsView.currentIndex || rowMouseArea.containsMouse ? Theme.devConsole.colors.suggestionsHighlight : "transparent"

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: suggestions.horizontalPadding
                    anchors.rightMargin: suggestions.horizontalPadding + (suggestionsScrollBar.visible ? suggestionsScrollBar.width : 0)

                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    textFormat: Text.StyledText

                    font.family: Theme.fonts.devConsole
                    font.pixelSize: container.fontPixelSize

                    color: Theme.devConsole.colors.inputText
                    text: escapeMarkup(modelData.name) + (modelData.value.length > 0 ? "  <font color=\"" + Theme.devConsole.colors.suggestionValue + "\">" + escapeMarkup(modelData.value) + "</font>" : "")

                    function escapeMarkup(value) {
                        return value.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
                    }
                }

                MouseArea { id: rowMouseArea
                    anchors.fill: parent
                    hoverEnabled: true

                    onClicked: {
                        suggestions.pick(index);
                        suggestions.hide();
                        commandField.forceActiveFocus();
                    }
                }
            }
        }
    }

    states: [
        State {
            name: "closed"
            PropertyChanges {
                target: container
                y: -container.height
                opacity: 0.0
            }
        },
        State {
            name: "opened"
            PropertyChanges {
                target: container
                y: 0
                opacity: 1.0
            }
        }
    ]

    transitions: [
        Transition {
            from: "closed"
            to: "opened"
            SequentialAnimation {
                NumberAnimation {
                    properties: "y, opacity"
                    duration: 50
                    easing.type: Easing.OutQuint
                }
                ScriptAction {
                    script: {
                        BlackMesaUtils.disableUINavigation = true;
                        output.scrollToEnd();
                        commandField.forceActiveFocus();
                    }
                }
            }
        },
        Transition {
            from: "opened"
            to: "closed"
            SequentialAnimation {
                ScriptAction {
                    script: {
                        suggestions.hide();
                        commandField.focus = false;
                        appRoot.forceActiveFocus();
                    }
                }
                NumberAnimation {
                    properties: "y, opacity"
                    duration: 50
                    easing.type: Easing.OutQuint
                }
                ScriptAction {
                    script: {
                        BlackMesaUtils.disableUINavigation = false;
                    }
                }
            }
        }
    ]

    Connections {
        target: BlackMesaEngine

        onGameConsoleMessagesReceived: {
            var i, messageEntry, messagesListLength, lines = [];

            messagesListLength = messagesList.length;

            for (i = 0; i < messagesListLength; i++) {
                messageEntry = messagesList[i];
                if (messageEntry.text.indexOf("^@#!_lensflareeditor") !== -1) {
                    container.state = "closed";
                    lensFlareEditor.show();
                    continue;
                }
                lines.push({ color: messageEntry.color.toString(), text: messageEntry.text });
            }

            output.appendLines(lines);
        }

        onGameConsoleCleared: {
            output.clear();
        }

        onGameConsoleActived: {
            if (appRoot.isLensFlareEditorOpen) {
                BlackMesaEngine.executeClientCommandUnrestricted("unpause nomsg");
                return;
            }
            // Already open, no transition runs to give the input the keys, and the menu
            // opening with it has just taken them.
            if (container.state === "opened") {
                refocus();
            }

            container.state = "opened";
        }

        onGameConsoleHidden: {
            container.state = "closed";
        }
    }
}
