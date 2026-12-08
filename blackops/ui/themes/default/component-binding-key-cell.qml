import QtQuick 2.9
import CrowbarCollective 1.0

// One key of a binding row (primary or secondary). Cells are option items that manage
// their own selection, so up / down move a row and left / right switch column
// (utils.qml, navigationStep). Enter starts rebinding, the footer clears.
NavItem { id: cell
    type: "binding-cell"

    // Two columns: up / down move by a whole row.
    readonly property int navigationStep: 2

    property string command: ""
    property string label: ""
    property string ordinal: "key1"

    // Both keys of the row: input-bindings-manager.qml works with the pair.
    property string key1: ""
    property string key2: ""

    readonly property string key: ordinal === "key1" ? key1 : key2

    // With a controller the page shows its Steam Input buttons in one column (the
    // primary cell); the secondary cell is hidden and left out of the navigation.
    property bool showController: false
    // { glyph, description } from the game's controllerBindingsChanged, or null when
    // the command is on no button.
    property var controllerBinding: null

    readonly property bool navigationSkipped: showController && ordinal === "key2"

    visible: !navigationSkipped

    readonly property bool isBinding: state === "binding"

    signal scrollIntoView(var cell)

    cursorShape: Qt.PointingHandCursor

    // A third state on top of NavItem's two: waiting for the key to bind.
    states: [
        State { name: "blurred" },
        State { name: "focused" },
        State { name: "binding" }
    ]

    onSelectedChanged: {
        if (selected) {
            select();
            scrollIntoView(cell);
        }
    }

    // Tells the bindings manager which key the footer actions apply to. The shape of
    // this config matches what the old binding rows passed (see input-bindings-manager.qml).
    function select() {
        InputBindingsManager.selectBinding({
            type: "binding",
            command: cell.command,
            label: cell.label,
            key1: cell.key1,
            key2: cell.key2,
            ordinal: cell.ordinal,
            current: cell.key,
            begin: function () { cell.state = "binding"; },
            end: function () { cell.state = cell.containsMouse ? "focused" : "blurred"; }
        });
    }

    // Enter / A: capture the next key pressed. Controller buttons are Steam Input's:
    // open its binding panel instead.
    function activate() {
        if (showController) {
            BlackMesaEngine.executeClientCommandUnrestricted("steam_input_show_bindings");
            return;
        }

        select();
        InputBindingsManager.startBindingRequest();
    }

    // Footer "clear binding" (keys only).
    function clearBinding() {
        if (showController) {
            return;
        }

        select();
        InputBindingsManager.clearSelectedBinding();
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: Math.ceil(4 * Theme.heightScale)
        color: cell.isBinding ? Theme.colors.highlight : "transparent"
        border.width: cell.selected ? Math.max(1, Math.ceil(2 * Theme.heightScale)) : 0
        border.color: Theme.colors.highlight
    }

    // The controller button: PromptFont's glyph, else Steam's name for it, else a dash.
    readonly property string _controllerGlyph: controllerBinding && controllerBinding.glyph ? controllerBinding.glyph : ""
    readonly property string _controllerDescription: controllerBinding && controllerBinding.description ? controllerBinding.description : ""

    Text {
        visible: cell.showController
        anchors.centerIn: parent
        text: cell._controllerGlyph || cell._controllerDescription || "—"
        font.family: cell._controllerGlyph ? Prompts.family : Theme.fonts.bold
        font.bold: !cell._controllerGlyph
        // PromptFont's glyphs are a bit smaller than the em square (as in ButtonGlyph).
        font.pixelSize: cell._controllerGlyph ? Math.ceil(34 * Theme.heightScale * 1.15) : Math.ceil(21 * Theme.heightScale)
        font.capitalization: Font.AllUppercase
        color: cell._controllerGlyph || cell._controllerDescription ? Theme.colors.buttonText : Theme.colors.dimmedText
    }

    // PromptFont glyph for the key when there is one, otherwise its name.
    readonly property bool _hasGlyph: Prompts.glyph(cell.key) !== ""

    ButtonGlyph {
        visible: cell._hasGlyph && !cell.isBinding && !cell.showController
        anchors.centerIn: parent
        size: Math.ceil(34 * Theme.heightScale)
        key: cell.key
    }

    Text {
        visible: !cell._hasGlyph && !cell.showController
        anchors.centerIn: parent
        text: cell.isBinding ? "" : (cell.key || L10n.strings.options.values.none)
        font.family: Theme.fonts.bold
        font.bold: true
        font.pixelSize: Math.ceil(21 * Theme.heightScale)
        font.capitalization: Font.AllUppercase
        color: cell.key ? Theme.colors.buttonText : Theme.colors.dimmedText
    }
}
