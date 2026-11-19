pragma Singleton
import QtQuick 2.9

// Keyboard, mouse and controller button glyphs from PromptFont
// (fonts/promptfont.ttf, SIL OFL, https://shinmera.com/promptfont).
//
// Buttons are named like the Source engine names them in binds ("ENTER", "MOUSE1",
// "A_BUTTON", "L_SHOULDER"...), so binding values can be passed straight in.
// Controller glyphs follow controllerType (Xbox by default).
QtObject { id: prompts
    // Loaded with the other fonts in theme.qml.
    readonly property string family: Theme.fonts.prompt

    // Controller family the gamepad glyphs are drawn for, from
    // BlackMesaEngine.controllerType (set by utils.qml): "" / "xbox",
    // "playstation4", "playstation5", "nintendo", "nintendo-positional", "steamdeck",
    // "steamcontroller" or "generic". The names stay the Xbox positions (A_BUTTON is
    // the bottom face button); only the glyphs change.
    property string controllerType: ""

    // Face buttons keep their controller colours on Xbox and PlayStation pads;
    // everything else uses the text colour.
    readonly property var _colorsByType: ({
        "": { "A_BUTTON": "#8bc34a", "B_BUTTON": "#ff5722", "X_BUTTON": "#536dfe", "Y_BUTTON": "#ffd600" },
        "playstation4": { "A_BUTTON": "#7aa6e0", "B_BUTTON": "#f0626a", "X_BUTTON": "#e38fc7", "Y_BUTTON": "#40c4a8" }
    })

    // Disabled for now: every glyph is white. Set this to true to colour the
    // Xbox / PlayStation face buttons again.
    readonly property bool faceButtonColors: false

    readonly property var colors: {
        if (!faceButtonColors) {
            return ({});
        }

        switch (controllerType) {
            case "": case "xbox": return _colorsByType[""];
            case "playstation4": case "playstation5": return _colorsByType["playstation4"];
            default: return ({});
        }
    }

    // Per-type replacements for the controller entries of _codes.
    readonly property var _controllerCodes: {
        var playstation = {
            "A_BUTTON": 0x21E3, "B_BUTTON": 0x21E2, "X_BUTTON": 0x21E0, "Y_BUTTON": 0x21E1,
            "L_SHOULDER": 0x21B0, "R_SHOULDER": 0x21B1, "L_TRIGGER": 0x21B2, "R_TRIGGER": 0x21B3,
            "BACK": 0x21E6, "START": 0x21E8, "STICK1": 0x21EF, "STICK2": 0x21F0,
            "POV_UP": 0x219F, "POV_DOWN": 0x21A1, "POV_LEFT": 0x219E, "POV_RIGHT": 0x21A0,
            "UP": 0x219F, "DOWN": 0x21A1, "LEFT": 0x219E, "RIGHT": 0x21A0, "DPAD": 0x21CE
        };
        var nintendo = {
            "L_SHOULDER": 0x219C, "R_SHOULDER": 0x219D, "L_TRIGGER": 0x219A, "R_TRIGGER": 0x219B,
            "BACK": 0x21FD, "START": 0x21FE,
            "POV_UP": 0x2200, "POV_DOWN": 0x2202, "POV_LEFT": 0x21FF, "POV_RIGHT": 0x2201,
            "UP": 0x2200, "DOWN": 0x2202, "LEFT": 0x21FF, "RIGHT": 0x2201, "DPAD": 0x21CE
        };

        function extend(base, extra) {
            var result = {}, name;
            for (name in base) { result[name] = base[name]; }
            for (name in extra) { result[name] = extra[name]; }
            return result;
        }

        return {
            "playstation4": playstation,
            "playstation5": extend(playstation, { "BACK": 0x2206, "START": 0x2208 }),
            // Steam binds the actions to the matching labels (A is the right button).
            "nintendo": nintendo,
            // The A action is the bottom button, which Nintendo labels B, and so on.
            "nintendo-positional": extend(nintendo, {
                "A_BUTTON": 0x21D2, "B_BUTTON": 0x21D3, "X_BUTTON": 0x21D1, "Y_BUTTON": 0x21D0
            }),
            // Xbox letters, but the Deck labels its bumpers / triggers L1 R1 / L2 R2.
            "steamdeck": {
                "L_SHOULDER": 0x21B0, "R_SHOULDER": 0x21B1, "L_TRIGGER": 0x21B2, "R_TRIGGER": 0x21B3
            },
            // Unlabelled pads: show which face button by position.
            "generic": {
                "A_BUTTON": 0x21A7, "B_BUTTON": 0x21A6, "X_BUTTON": 0x21A4, "Y_BUTTON": 0x21A5,
                "BACK": 0x21F7, "START": 0x21F8
            }
        };
    }

    // Source key name -> PromptFont code point. Letters and digits are computed in glyph().
    readonly property var _codes: ({
        // Keyboard
        "ENTER": 0x242E, "SPACE": 0x243A, "BACKSPACE": 0x242D, "TAB": 0x242B,
        "CAPSLOCK": 0x242C, "NUMLOCK": 0x2433, "SCROLLLOCK": 0x2431, "ESCAPE": 0x242F,
        "INS": 0x2434, "DEL": 0x2437, "HOME": 0x2435, "END": 0x2438,
        "PGUP": 0x2436, "PGDN": 0x2439, "PAUSE": 0x2432,
        "SHIFT": 0x2429, "RSHIFT": 0x2450, "CTRL": 0x2427, "RCTRL": 0x244E,
        "ALT": 0x2428, "RALT": 0x244C, "LWIN": 0x242A, "RWIN": 0x242A,
        "UPARROW": 0x23F6, "DOWNARROW": 0x23F7, "LEFTARROW": 0x23F4, "RIGHTARROW": 0x23F5,
        "F1": 0x2460, "F2": 0x2461, "F3": 0x2462, "F4": 0x2463, "F5": 0x2464, "F6": 0x2465,
        "F7": 0x2466, "F8": 0x2467, "F9": 0x2468, "F10": 0x2469, "F11": 0x246A, "F12": 0x246B,
        "'": 0xFF07, ",": 0xFF0C, "-": 0xFF0D, ".": 0xFF0E, "/": 0xFF0F, "SEMICOLON": 0xFF1B,
        "=": 0xFF1D, "[": 0xFF3B, "\\": 0xFF3C, "]": 0xFF3D, "`": 0xFF40,
        "KP_INS": 0x247D, "KP_END": 0x2474, "KP_DOWNARROW": 0x2475, "KP_PGDN": 0x2476,
        "KP_LEFTARROW": 0x2477, "KP_5": 0x2478, "KP_RIGHTARROW": 0x2479, "KP_HOME": 0x247A,
        "KP_UPARROW": 0x247B, "KP_PGUP": 0x247C, "KP_DEL": 0x247E, "KP_ENTER": 0x247F,
        "KP_MINUS": 0x2480, "KP_PLUS": 0x2481, "KP_SLASH": 0x2482, "KP_MULTIPLY": 0x2483,
        "ARROWS": 0x2424, "WASD": 0x2423,

        // Mouse
        "MOUSE1": 0x27F5, "MOUSE2": 0x27F6, "MOUSE3": 0x27F7, "MOUSE4": 0x278D, "MOUSE5": 0x278E,
        "MWHEELUP": 0x27F0, "MWHEELDOWN": 0x27F1,

        // Controller
        "A_BUTTON": 0x21D3, "B_BUTTON": 0x21D2, "X_BUTTON": 0x21D0, "Y_BUTTON": 0x21D1,
        "L_SHOULDER": 0x2198, "R_SHOULDER": 0x2199, "L_TRIGGER": 0x2196, "R_TRIGGER": 0x2197,
        "START": 0x21FB, "BACK": 0x21FA, "STICK1": 0x21BA, "STICK2": 0x21BB,
        "POV_UP": 0x227B, "POV_DOWN": 0x227D, "POV_LEFT": 0x227A, "POV_RIGHT": 0x227C,
        "UP": 0x227B, "DOWN": 0x227D, "LEFT": 0x227A, "RIGHT": 0x227C,
        "DPAD": 0x2284,
        "S1_UP": 0x21BE, "S1_DOWN": 0x21C2, "S1_LEFT": 0x21BC, "S1_RIGHT": 0x21C0,
        "S2_UP": 0x21BF, "S2_DOWN": 0x21C3, "S2_LEFT": 0x21BD, "S2_RIGHT": 0x21C1
    })

    // The glyph for a button name, or "" when PromptFont has none.
    function glyph(name) {
        if (!name) {
            return "";
        }

        var upper = String(name).toUpperCase(),
            typeCodes = _controllerCodes[controllerType],
            code = typeCodes && typeCodes[upper] !== undefined ? typeCodes[upper] : _codes[upper];

        if (code === undefined && upper.length === 1) {
            var c = upper.charCodeAt(0);

            if ((c >= 0x30 && c <= 0x39) || (c >= 0x41 && c <= 0x5A)) {
                code = 0xFF00 + (c - 0x20); // keyboard-0 is U+FF10, keyboard-a is U+FF21
            }
        }

        return code === undefined ? "" : String.fromCharCode(code);
    }

    function hasColor(name) {
        return colors[String(name).toUpperCase()] !== undefined;
    }

    // Coloured Xbox discs, whose cut-out letter ButtonGlyph fills in white.
    function hasFill(name) {
        var code = glyph(name).charCodeAt(0);
        return hasColor(name) && code >= 0x21D0 && code <= 0x21D3;
    }

    function color(name, fallback) {
        return colors[String(name).toUpperCase()] || fallback;
    }
}
