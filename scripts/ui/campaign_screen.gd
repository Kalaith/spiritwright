extends Control
## Region map (one region at a time, stepped with < and >) plus the selected
## stage's scouting report (stage_brief.gd): enemy builds, traits, rewards and
## challenges, so the player can plan a counter in the laboratory. The team's
## portraits, the Laboratory and Fight! stay pinned under the report.

signal laboratory_requested
signal fight_requested(stage_id: String)
signal title_requested
signal new_game_plus_requested
signal codex_requested
signal crucible_requested
signal settings_requested
signal help_requested

const Style = preload("res://scripts/ui/style.gd")
const GolemArt = preload("res://scripts/ui/golem_art.gd")
const CampaignMap = preload("res://scripts/ui/campaign_map.gd")
const StageBrief = preload("res://scripts/ui/stage_brief.gd")
const TeamStrip = preload("res://scripts/ui/team_strip.gd")
const Confirm = preload("res://addons/hatchery/ui/confirm.gd")
const ScreenFit = preload("res://addons/hatchery/settings/screen_fit.gd")

var catalog: RefCounted
var progression: RefCounted
var selected: String = ""
var _map: Control
var _map_holder: HBoxContainer
var _details: VBoxContainer
var _actions: HBoxContainer
var _fight: Button
var _side: PanelContainer
var _team_holder: VBoxContainer
var _wide: bool = false
var _region_index: int = 0
var _region_name: Label
var _region_text: Label
var _region_count: Label
var _region_honours: Label
var _prev: Button
var _next: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Style.backdrop(self)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)
	var column := Style.vbox(10)
	margin.add_child(column)
	var bar := Style.hbox(12)
	column.add_child(bar)
	_prev = Style.button("<", func(): _step_region(-1))
	bar.add_child(_prev)
	var titles := Style.vbox(0)
	bar.add_child(titles)
	_region_name = Style.label("", 26, Style.GOLD)
	titles.add_child(_region_name)
	_region_count = Style.label("", 13, Style.MUTED)
	titles.add_child(_region_count)
	# New Game+ and a Crucible title on a line of their own, so a long title
	# never pushes the count line under the > button.
	_region_honours = Style.label("", 13, Style.GOLD)
	titles.add_child(_region_honours)
	_next = Style.button(">", func(): _step_region(1))
	bar.add_child(_next)
	_region_text = Style.wrapped("", 14)
	_region_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_region_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_region_text)
	if progression.crucible_open():
		bar.add_child(Style.button("Crucible", func(): crucible_requested.emit()))
	bar.add_child(Style.button("Codex", func(): codex_requested.emit()))
	bar.add_child(Style.button("Help", func(): help_requested.emit()))
	bar.add_child(Style.button("Settings", func(): settings_requested.emit()))
	bar.add_child(Style.button("Title", func(): title_requested.emit()))
	var body := Style.hbox(12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	_map_holder = Style.hbox(0)
	_map_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_map_holder)
	_side = Style.panel(14)
	body.add_child(_side)
	var side_column := Style.vbox(10)
	_side.add_child(side_column)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_column.add_child(scroll)
	_details = Style.vbox(8)
	_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_details)
	# Pinned under the scouting report, so Fight! never needs a scroll to reach,
	# with the team it sends right above it.
	side_column.add_child(HSeparator.new())
	_team_holder = Style.vbox(0)
	side_column.add_child(_team_holder)
	_actions = Style.hbox(10)
	_actions.add_child(_lab_button())
	_fight = Style.primary_button("Fight!", func(): fight_requested.emit(selected))
	_fight.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions.add_child(_fight)
	side_column.add_child(_actions)
	_fit_width(true)
	resized.connect(_fit_width)
	if selected.is_empty() or progression.stage_state(selected) == "locked":
		selected = _furthest_open(catalog.stages.keys())
	_show_region(int(catalog.stage_region[selected]))
	_select(selected)
	# Keys and gamepad start on the map: left and right choose a stage.
	_map.grab_focus.call_deferred()


## A 1920-wide layout has room for a wider report and bigger team portraits;
## 1280 keeps the old widths. Follows full screen and window resizes.
func _fit_width(force: bool = false) -> void:
	var wide: bool = ScreenFit.is_wide(self)
	if wide == _wide and not force:
		return
	_wide = wide
	_side.custom_minimum_size.x = 500 if wide else 410
	_fight.add_theme_font_size_override("font_size", 24 if wide else 22)
	var focused: Control = get_viewport().gui_get_focus_owner()
	var had_focus: bool = focused != null and _team_holder.is_ancestor_of(focused)
	for child in _team_holder.get_children():
		_team_holder.remove_child(child)
		child.queue_free()
	_team_holder.add_child(TeamStrip.make(catalog, progression, 66.0 if wide else 52.0, func(): laboratory_requested.emit()))
	if had_focus:
		_fight.grab_focus()


## The last open stage of `ids` in campaign order, else the last one not locked,
## else the first: the place the player most likely wants to go next.
func _furthest_open(ids: Array) -> String:
	var open: String = ""
	var reached: String = ""
	for id in ids:
		var state: String = progression.stage_state(id)
		if state == "open":
			open = id
		elif state == "cleared":
			reached = id
	if not open.is_empty():
		return open
	return reached if not reached.is_empty() else ids[0]


## A region can be visited once any of its stages is open or cleared.
func _region_reached(index: int) -> bool:
	return catalog.regions()[index].stages.any(func(stage): return progression.stage_state(stage.id) != "locked")


func _step_region(step: int) -> void:
	var index: int = _region_index + step
	if index < 0 or index >= catalog.regions().size() or not _region_reached(index):
		return
	_show_region(index)
	_select(_furthest_open(catalog.regions()[index].stages.map(func(stage): return stage.id)))


func _show_region(index: int) -> void:
	_region_index = index
	var region: Dictionary = catalog.regions()[index]
	_region_name.text = region.name
	_region_text.text = region.text
	_region_count.text = "Region %d of %d" % [index + 1, catalog.regions().size()]
	_region_count.text += "  -  Spirits %d of %d" % [progression.spirits.size(), catalog.player_spirit_ids.size()]
	var honours: PackedStringArray = []
	if progression.cycle > 0:
		honours.append("New Game+ %d" % progression.cycle)
	if not progression.crucible.title.is_empty():
		honours.append(catalog.crucible_index.titles[progression.crucible.title].name)
	_region_honours.text = "  -  ".join(honours)
	_region_honours.visible = not honours.is_empty()
	_prev.disabled = index == 0
	_next.disabled = index + 1 >= catalog.regions().size() or not _region_reached(index + 1)
	if _map != null:
		_map.queue_free()
	_map = CampaignMap.new()
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.stages = region.stages
	_map.laboratory = region.laboratory
	_map.terrain = region.terrain
	_map.golem_slots = int(catalog.num("team_size"))
	_map.core_ready = progression.can_build()
	for slot in range(progression.team.size()):
		_map.party_looks.append(GolemArt.look_for(catalog, progression.team[slot], Style.ALLY))
	for stage in region.stages:
		_map.states[stage.id] = progression.stage_state(stage.id)
	_map.stage_selected.connect(_select)
	_map.stage_activated.connect(func(id: String): fight_requested.emit(id))
	_map.laboratory_selected.connect(func(): laboratory_requested.emit())
	_map_holder.add_child(_map)


func _select(stage_id: String) -> void:
	selected = stage_id
	_map.selected = stage_id
	for child in _details.get_children():
		child.queue_free()
	StageBrief.build(_details, catalog, progression, stage_id)
	if progression.campaign_complete():
		_details.add_child(_new_game_plus_offer())


func _new_game_plus_offer() -> Control:
	var box := Style.vbox(6)
	box.add_child(HSeparator.new())
	var step: int = int(catalog.num("new_game_plus.level_step"))
	box.add_child(Style.label("New Game+ %d" % (progression.cycle + 1), 17, Style.GOLD))
	box.add_child(Style.wrapped("%s has fallen. Walk the road again from the Mossy Gate: your spirits, their levels, your parts and golems come with you, and every wild spirit stands %d levels stronger (up to Lv %d)." % [
		catalog.stages[catalog.finale_id].name, step, int(catalog.num("level_cap"))], 13))
	var confirm := Confirm.new()
	confirm.vertical = false
	confirm.add_theme_constant_override("separation", 8)
	confirm.setup(Style.label("Start over the map?", 14, Style.BAD),
		Style.button("Begin", func(): pass, 15), Style.button("Not yet", func(): pass, 15))
	confirm.confirmed.connect(func(): new_game_plus_requested.emit())
	var begin := Style.button("Begin New Game+", func(): pass, 16)
	begin.pressed.connect(func(): confirm.ask(begin))
	box.add_child(begin)
	box.add_child(confirm)
	return box


## Beside Fight!, quieter; it glows gold while a golem core waits.
func _lab_button() -> Button:
	var core_ready: bool = progression.can_build()
	var button: Button = Style.secondary_button("Laboratory" + ("\n(core ready!)" if core_ready else ""), func(): laboratory_requested.emit())
	if core_ready:
		button.add_theme_color_override("font_color", Style.GOLD)
		button.add_theme_stylebox_override("normal", Style.box(Color(Style.GOLD, 0.1), Style.GOLD, 6, 10))
	return button
