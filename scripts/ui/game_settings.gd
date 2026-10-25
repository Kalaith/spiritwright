extends RefCounted
## The player's preferences (sound, window, UI size, screen shake) kept in
## user://settings.json, apart from the laboratory's save, and pushed to the
## engine whenever one changes. Opens the toolkit's settings page over any
## screen.

const SettingsStore = preload("res://addons/hatchery/settings/settings_store.gd")
const SettingsPanel = preload("res://addons/hatchery/ui/settings_panel.gd")
const Display = preload("res://addons/hatchery/settings/display.gd")
const EngineSettings = preload("res://addons/hatchery/settings/engine_settings.gd")
const UiKit = preload("res://addons/hatchery/ui/ui_kit.gd")

const AMBIENCE_BUS: String = "Ambience"
## The UI size slider runs from 75 % to 125 %; its middle is 100 %.
const SCALE_MIN: float = 0.75
const SCALE_MAX: float = 1.25
const DEFAULTS: Dictionary = {
	"master": 0.8, "ambience": 0.7, "muted": false,
	"fullscreen": false, "ui_scale": 0.5, "screen_shake": true,
}
const SECTIONS: Array = [
	{"title": "Sound", "sliders": ["master", "ambience"], "toggles": ["muted"]},
	{"title": "Display", "sliders": ["ui_scale"], "toggles": ["fullscreen", "screen_shake"]},
]
const WORDS: Dictionary = {
	"setting_master": "Master volume", "setting_ambience": "Background sound", "setting_muted": "Mute all sound",
	"setting_fullscreen": "Full screen", "setting_ui_scale": "Interface size", "setting_screen_shake": "Screen shake",
}

var store: SettingsStore
var engine: EngineSettings
var shake_enabled: bool:
	get:
		return bool(store.values.screen_shake)


func _init(scene_tree: SceneTree, path: String = "user://settings.json") -> void:
	store = SettingsStore.new(DEFAULTS, path)
	engine = EngineSettings.new(store, scene_tree, {"Master": "master", AMBIENCE_BUS: "ambience"})
	engine.scale_min = SCALE_MIN
	engine.scale_max = SCALE_MAX


func load_and_apply() -> void:
	store.load_settings()
	apply_all()


func apply_all() -> void:
	engine.apply_all()


## Pushes one changed value to the engine ("" applies everything).
func apply(key: String) -> void:
	engine.apply(key)


func ui_scale() -> float:
	return engine.ui_scale()


## The settings page, ready to add over the current screen. A browser can
## leave full screen on its own (Esc), so the toggle starts from the window.
func make_page() -> Control:
	if not Display.is_headless():
		store.values.fullscreen = Display.is_fullscreen()
	var page := SettingsPanel.new()
	page.store = store
	page.ui = UiKit.new()
	page.sections = SECTIONS
	page.panel_size = Vector2(680, 600)
	page.commit_on_release = ["ui_scale"]
	page.text = func(word: String, english: String) -> String: return WORDS.get(word, english)
	page.slider_text = engine.slider_text
	page.applied.connect(apply)
	return page
