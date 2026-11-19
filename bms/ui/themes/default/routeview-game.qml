import QtQuick 2.9
import QtQuick.Controls 2.2
import CrowbarCollective 1.0

RouteView {
    OptionsList { id: gameOptions
        title: L10n.strings.headers.gameOptions
        visibleRows: 8
        listHeight: Math.ceil(580 * Theme.heightScale)
        alwaysShowScrollbar: true
        anchors.horizontalCenter: parent.horizontalCenter

        y: Math.ceil(180 * Theme.heightScale)

        onRequestSettingsChange: {
            setValue(model, value);
        }

        model: ListModel { id: gameOptionsModel
            Component.onCompleted: {
                var labels = L10n.strings.options.labels,
                    values = L10n.strings.options.values;

                append({
                    label: labels.game_difficulty,
                    type: "select",
                    valueType: "int",
                    value: "",
                    key: "game_difficulty",
                    cvar: "skill",
                    options: [
                        { label: values.difficultyEasy, value: "1" },
                        { label: values.difficultyNormal, value: "2" },
                        { label: values.difficultyHard, value: "3" }
                    ]
                });
				
                append({
                    label: labels.game_puzzleDifficulty,
                    type: "select",
                    valueType: "int",
                    value: "",
                    key: "game_puzzleDifficulty",
                    cvar: "skill_puzzle",
                    options: [
                        { label: values.puzzleEasy, value: "1" },
                        { label: values.puzzleNormal, value: "2" },
                        { label: values.puzzleHard, value: "3" }
                    ]
                });

                append({
                    label: labels.game_alwaysRun,
                    type: "select",
                    valueType: "int",
                    value: "",
                    key: "game_alwaysRun",
                    cvar: "sv_always_run",
                    options: [
                        { label: values.no, value: "0" },
                        { label: values.yes, value: "1" }
                    ]
                });

                append({
                    label: labels.game_viewRoll,
                    type: "slider",
                    valueType: "real",
                    value: "",
                    key: "game_viewRoll",
                    cvar: "cl_view_roll",
                    minValue: 0.0,
                    maxValue: 3.5,
                    precision: 1,
                    formatter: 'decimal',
                    stepValue: 0.1
                });

                append({
                    label: labels.game_weaponSwitch,
                    type: "select",
                    valueType: "int",
                    value: "",
                    key: "game_fastWeapon",
                    cvar: "hud_fastswitch",
                    options: [
                        { label: values.no, value: "0" },
                        { label: values.yes, value: "1" }
                    ]
                });

                append({
                    label: labels.game_AutoWeaponSwitch,
                    type: "select",
                    valueType: "int",
                    value: "",
                    key: "game_AutoWeaponSwitch",
                    cvar: "cl_weapon_autoswitch",
                    options: [
                        { label: values.no, value: "0" },
                        { label: values.yes, value: "1" }
                    ]
                });

                append({
                    label: BlackMesaEngine.getLocalizedString("#BlackMesaUI_Options_Game_IronSightClassic"),
                    type: "select",
                    valueType: "int",
                    value: "",
                    key: "game_classicIronSight",
                    cvar: "cl_ironsight_classic",
                    options: [
                        { label: values.no, value: "0" },
                        { label: values.yes, value: "1" }
                    ]
                });

                append({
                    label: labels.game_ironSightSticky,
                    type: "select",
                    valueType: "int",
                    value: "",
                    key: "game_ironSightSticky",
                    cvar: "cl_ironsight_sticky",
                    options: [
                        { label: values.no, value: "0" },
                        { label: values.yes, value: "1" }
                    ]
                });

                append({
                    label: labels.game_autoCrouchJump,
                    type: "select",
                    valueType: "int",
                    value: "",
                    key: "game_autoCrouch",
                    cvar: "cl_auto_crouch_jump",
                    options: [
                         { label: values.no, value: "0" },
                         { label: values.yes, value: "1" }
                    ]
                });

                append({
                    label: labels.game_toggleCrouch,
                    type: "select",
                    valueType: "int",
                    value: "",
                    key: "game_toggleCrouch",
                    cvar: "cl_toggle_duck",
                    options: [
                         { label: values.no, value: "0" },
                         { label: values.yes, value: "1" }
                    ]
                });

                append({
                    label: labels.game_devConsole,
                    type: "select",
                    valueType: "int",
                    value: "",
                    key: "game_devConsole",
                    cvar: "con_enable",
                    options: [
                         { label: values.no, value: "0" },
                         { label: values.yes, value: "1" }
                    ]
                });


				append({
					label: labels.game_autoAim,
                    type: "select",
                    valueType: "int",
					value: "",
					key: "game_autoAim",
                    cvar: "sk_autoaim_enabled",
                    options: [
                        { label: values.no, value: "0" },
                        { label: values.yes, value: "1" }
                    ]
				});

                append({
                    label: labels.game_houndeyeTinnitus,
                    type: "select",
                    valueType: "int",
                    value: "",
                    key: "game_houndeyeTinnitus",
                    cvar: "sv_houndeye_tinnitus",
                    options: [
                        { label: values.no, value: "0" },
                        { label: values.yes, value: "1" }
                    ]
                });

                // The rest are multiplayer's.
                if (Theme.overrides.singleplayerOnly) {
                    return;
                }

                append({
                    label: L10n.strings.menus.multiplayer,
                    type: "separator"
                });

                append({
                    label: labels.game_announcer,
                    type: "select",
                    valueType: "string",
                    value: "",
                    key: "game_announcer",
                    cvar: "bm_killstreaks_voice_pack_file",
                    options: [
                        { label: values.announcerMarine, value: BlackMesaEngine.getConsoleVariableAsString("bm_marine_announcer") },
                        { label: values.announcerScientist, value: BlackMesaEngine.getConsoleVariableAsString("bm_scientist_announcer") }
                    ]
                });

                append({
                    label: labels.game_downloadFilter,
                    type: "select",
                    valueType: "string",
                    value: "",
                    key: "game_downloadFilter",
                    cvar: "cl_downloadfilter",
                    options: [
                        { label: values.downloadFilterAll, value: "all" },
                        { label: values.downloadFilterNoSounds, value: "nosounds" },
                        { label: values.downloadFilterMapsOnly, value: "mapsonly" },
                        { label: values.downloadFilterNone, value: "none" }
                    ]
                });
                // ----------------------------------------------
            }
        }
    }
}
