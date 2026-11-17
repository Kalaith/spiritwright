extends Control
## Title: continue, start fresh (asks first when a save would be lost), the
## settings, and a short primer on what the player is doing.

signal continue_requested
signal new_game_requested
signal settings_requested
signal help_requested

const Style = preload("res://scripts/ui/style.gd")
const TitleBackdrop = preload("res://addons/hatchery/ui/title_backdrop.gd")
const TITLE_ART: Texture2D = preload("res://assets/art/ui/title_screen.png")
const Confirm = preload("res://addons/hatchery/ui/confirm.gd")
const CreditsPage = preload("res://addons/hatchery/ui/credits_page.gd")

var has_save: bool = false
var notice: String = ""
var _confirm: Confirm
var _new_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	TitleBackdrop.mount(self, TITLE_ART)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.anchor_right = 0.46
	center.offset_left = 36
	center.offset_right = -24
	add_child(center)
	var column := Style.vbox(14)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.custom_minimum_size.x = 0
	center.add_child(column)
	var title := Style.label("SPIRITWRIGHT", 54, Style.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# A dark edge and a faint gold halo lift the name off the scene behind it.
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.06, 0.9))
	title.add_theme_color_override("font_shadow_color", Color(Style.GOLD, 0.28))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 0)
	title.add_theme_constant_override("shadow_outline_size", 22)
	column.add_child(title)
	var pitch := Style.wrapped("Collect spirits. Build them vessels of stone, wood, ice and stranger things. Arrange your team and watch the battle play out on its own: the fight is decided in the laboratory.", 17, Style.MUTED)
	pitch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(pitch)
	var buttons := Style.vbox(10)
	buttons.custom_minimum_size.x = 320
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(buttons)
	if has_save:
		var resume := Style.button("Continue", func(): continue_requested.emit(), 22)
		buttons.add_child(resume)
		resume.call_deferred("grab_focus")
	_new_button = Style.button("New Game", _on_new_game, 18 if has_save else 22)
	buttons.add_child(_new_button)
	if not has_save:
		_new_button.call_deferred("grab_focus")
	buttons.add_child(Style.button("How to play", func(): help_requested.emit(), 18))
	buttons.add_child(Style.button("Settings", func(): settings_requested.emit(), 18))
	buttons.add_child(Style.button("Credits", func(): CreditsPage.open(self), 18))
	_confirm = Confirm.new()
	_confirm.alignment = BoxContainer.ALIGNMENT_CENTER
	_confirm.add_theme_constant_override("separation", 8)
	_confirm.setup(Style.label("Erase your laboratory?", 15, Style.BAD),
		Style.button("Erase and start", func(): pass, 15), Style.button("Keep it", func(): pass, 15))
	_confirm.confirmed.connect(func(): new_game_requested.emit())
	column.add_child(_confirm)
	if not notice.is_empty():
		var note := Style.wrapped(notice, 14, Style.GOLD)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(note)
	var hint := Style.label("Mouse or touch to play. Esc goes back.", 13, Style.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)


func _on_new_game() -> void:
	if has_save:
		_confirm.ask(_new_button)
	else:
		new_game_requested.emit()
