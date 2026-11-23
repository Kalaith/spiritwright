extends "res://addons/hatchery/settings/settings_bundle.gd"
## The player's preferences (sound, window, UI size, screen shake) kept in
## user://settings.json, apart from the laboratory's save, and pushed to the
## engine whenever one changes. Opens the toolkit's settings page over any
## screen.

const PadBindings = preload("res://addons/hatchery/input/pad_bindings.gd")
const SignalsClient = preload("res://addons/hatchery/telemetry/signals_client.gd")

const AMBIENCE_BUS: String = "Ambience"
## Gamepad buttons the player can move on the settings page. A (accept), B
## (back) and Y (pause, the engine's ui_select) stay where they are.
const PAD_ACTIONS: Dictionary = {"battle_speed": "Battle speed", "battle_skip": "Skip to the end", "open_settings": "Settings"}
const PAD_FIXED: Array[int] = [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y]
const EFFECTS_BUS: String = "Effects"
const MUSIC_BUS: String = "Music"
## The UI size slider runs from 75 % to 125 %; its middle is 100 %.
const SCALE_MIN: float = 0.75
const SCALE_MAX: float = 1.25
const DEFAULTS: Dictionary = {
	"master": 0.8, "effects": 0.8, "music": 0.6, "ambience": 0.7, "muted": false,
	"fullscreen": false, "ui_scale": 0.5, "screen_shake": true,
	"show_tips": true, "tips_seen": "",
	SignalsClient.SETTING_KEY: true,
}
## Kept with the preferences but not on the page: which first-visit tips the
## player has read (comma-separated ids, see tips.gd).
const HIDDEN: Array[String] = ["tips_seen"]
const SECTIONS: Array = [
	{"title": "Sound", "sliders": ["master", "effects", "music", "ambience"], "toggles": ["muted"]},
	{"title": "Display", "sliders": ["ui_scale"], "toggles": ["fullscreen", "screen_shake", SignalsClient.SETTING_KEY]},
	{"title": "Help", "toggles": ["show_tips"]},
]
const WORDS: Dictionary = {
	"setting_master": "Master volume", "setting_effects": "Sound effects", "setting_music": "Music",
	"setting_ambience": "Background sound", "setting_muted": "Mute all sound",
	"setting_fullscreen": "Full screen", "setting_ui_scale": "Interface size", "setting_screen_shake": "Screen shake",
	"setting_show_tips": "Tips for new players",
	"setting_" + SignalsClient.SETTING_KEY: SignalsClient.SETTING_LABEL,
}

var shake_enabled: bool:
	get:
		return bool(store.values.screen_shake)


func _init(scene_tree: SceneTree, path: String = "user://settings.json") -> void:
	super(DEFAULTS, scene_tree, {"Master": "master", EFFECTS_BUS: "effects", MUSIC_BUS: "music", AMBIENCE_BUS: "ambience"}, path)
	store.pad = PadBindings.new(PAD_ACTIONS, PAD_FIXED)
	engine.scale_min = SCALE_MIN
	engine.scale_max = SCALE_MAX
	sections = SECTIONS
	words = WORDS
	panel_size = Vector2(680, 720)
