extends Control
## Watch a replay, from the title: paste a team code (shown after any campaign
## battle) to see that battle play again from its stage's seed. A replay is
## only watched: it gives nothing and changes no save.

signal watch_requested(replay: Dictionary)
signal back_requested

const Style = preload("res://scripts/ui/style.gd")
const TeamCode = preload("res://scripts/core/team_code.gd")

var catalog: RefCounted
## A line about the last replay watched, or why a code was refused.
var notice: String = ""
## The last code entered, kept when coming back from a replay.
var code: String = ""
var _field: LineEdit
var _status: Label
var _summary: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Style.backdrop(self)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := Style.panel(22)
	panel.custom_minimum_size.x = 760
	center.add_child(panel)
	var column := Style.vbox(12)
	panel.add_child(column)
	column.add_child(Style.label("Watch a replay", 28, Style.GOLD))
	column.add_child(Style.wrapped("After every campaign battle the result shows a team code. Paste one here to watch that battle again: the same golems, the same foes, the same seed, so the same fight. Nothing is won or lost and your save is not touched.", 15, Style.TEXT))
	_field = LineEdit.new()
	_field.placeholder_text = "SW1...."
	_field.text = code
	_field.add_theme_font_size_override("font_size", 15)
	_field.text_changed.connect(func(_text: String) -> void: _describe())
	_field.text_submitted.connect(func(_text: String) -> void: _watch())
	column.add_child(_field)
	_summary = Style.wrapped("", 14, Style.MUTED)
	column.add_child(_summary)
	_status = Style.wrapped(notice, 14, Style.GOLD)
	column.add_child(_status)
	var buttons := Style.hbox(10)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(buttons)
	buttons.add_child(Style.button("Paste", func() -> void:
		_field.text = DisplayServer.clipboard_get().strip_edges()
		_describe(), 16))
	buttons.add_child(Style.button("Back", func(): back_requested.emit(), 16))
	var watch := Style.primary_button("Watch", _watch, 20)
	watch.custom_minimum_size.x = 180
	buttons.add_child(watch)
	_describe()
	_field.call_deferred("grab_focus")


## What the code in the field is, as the player types or pastes.
func _describe() -> void:
	code = _field.text.strip_edges()
	if code.is_empty():
		_summary.text = ""
		return
	var replay: Dictionary = TeamCode.decode(catalog, code)
	if replay.is_empty():
		_summary.text = "Not a team code this version of the game can read."
		return
	var stage: Dictionary = catalog.stages[replay.stage]
	var names: Array = replay.team.map(func(l): return "%s Lv %d" % [catalog.spirit(l.spirit).name, int(l.level)])
	var where: String = "%s (%s)" % [stage.name, catalog.region_of(stage.id).name]
	if int(replay.cycle) > 0:
		where += ", New Game+ %d" % int(replay.cycle)
	_summary.text = "%s: %s." % [where, ", ".join(names)]


func _watch() -> void:
	var replay: Dictionary = TeamCode.decode(catalog, _field.text)
	if replay.is_empty():
		_status.text = "That code could not be read. Copy the whole line from a result screen, starting SW1."
		_status.add_theme_color_override("font_color", Style.BAD)
		return
	watch_requested.emit(replay)
