extends PanelContainer
## One golem in the laboratory, named for the spirit inside it: pick the
## spirit, where it stands on the board, every part and the material the body
## is made of, and see the resolved stats with where each number comes from.
## Every choice in a dropdown shows what it would change before it is picked;
## the card keeps its headline (temperament and reaction) in view and folds
## the full rules of its parts behind Rules, for every card at once.

signal changed(slot: int, key: String, value: String)

const Style = preload("res://scripts/ui/style.gd")
const GolemArt = preload("res://scripts/ui/golem_art.gd")
const GolemPreview = preload("res://scripts/ui/golem_preview.gd")
const SpiritPortrait = preload("res://scripts/ui/spirit_portrait.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Crucible = preload("res://scripts/core/crucible.gd")
const Builds = preload("res://scripts/core/builds.gd")
const RULES_GROUP: StringName = &"slot_card_rules"

## Whether the full rules are unfolded on every card (kept across rebuilds).
static var show_rules: bool = false

var catalog: RefCounted
var progression: RefCounted
var slot: int = 0
var _rules: VBoxContainer
var _rules_button: Button
## The golem as it stands, to compare each dropdown choice against.
var _golem: Dictionary = {}


func _ready() -> void:
	add_theme_stylebox_override("panel", Style.box(Style.PANEL, Style.LINE, 10, 10))
	var loadout: Dictionary = progression.team[slot]
	var golem: Dictionary = progression.resolve_slot(slot)
	_golem = golem
	add_to_group(RULES_GROUP)
	var column := Style.vbox(6)
	add_child(column)
	var head := Style.hbox(6)
	column.add_child(head)
	var title := Style.label(catalog.spirit(loadout.spirit).name, 18, Style.GOLD)
	title.tooltip_text = "Golem %d" % (slot + 1)
	title.mouse_filter = Control.MOUSE_FILTER_PASS
	title.clip_text = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_cell_picker(loadout))
	# The spirit beside the body it wears.
	var stage := Style.hbox(0)
	column.add_child(stage)
	var portrait: Control = SpiritPortrait.make(loadout.spirit, 96, catalog.element_color(String(golem.element)))
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stage.add_child(portrait)
	var preview := GolemPreview.new()
	preview.custom_minimum_size = Vector2(0, 128)
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.backdrop = Color("16151f")
	preview.animated = true
	preview.setup(GolemArt.look_for(catalog, golem, Style.ALLY), 0.9)
	stage.add_child(preview)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	column.add_child(grid)
	_selector(grid, "Spirit", "spirit", _spirit_options(), loadout.spirit)
	_selector(grid, "Frame", "frame", _part_options("frames"), loadout.frame)
	_selector(grid, "Arms", "arms", _part_options("arms"), loadout.arms)
	_selector(grid, "Legs", "legs", _part_options("legs"), loadout.legs)
	_selector(grid, "Material", "material", _material_options(String(golem.element)), loadout.material)
	var sigils: Array = [["", "None", "No sigil."]]
	sigils.append_array(_part_options("sigils"))
	_selector(grid, "Sigil", "sigil", sigils, loadout.sigil)
	var finishes: Array = Crucible.unlocked(catalog, progression.crucible.milestones, "finishes")
	if not finishes.is_empty():
		var options: Array = [["", "Plain", "No finish: the body shows its own material."]]
		for id in finishes:
			var finish: Dictionary = catalog.crucible_index.finishes[id]
			options.append([id, finish.name, finish.text + " Only for looks."])
		_selector(grid, "Finish", "finish", options, String(loadout.get("finish", "")))
	column.add_child(_stats(golem))
	var pref: Dictionary = golem.preference
	if not pref.label.is_empty():
		var state: String = "ACTIVE " + Style.stat_line(pref.bonus) if pref.active else "inactive"
		column.add_child(Style.wrapped("%s: %s" % [pref.label, state], 13, Style.GOOD if pref.active else Style.MUTED))
		column.get_child(-1).tooltip_text = pref.text
		column.get_child(-1).mouse_filter = Control.MOUSE_FILTER_PASS
	# Resonance: lit once the spirit has fought enough battles in this frame.
	var resonance: Dictionary = golem.resonance
	if not resonance.is_empty():
		var state: String = "RESONATING" if resonance.active else "%d of %d battles in this frame" % [
			mini(int(resonance.battles), int(resonance.needed)), int(resonance.needed)]
		var line := Style.wrapped("Resonance %s: %s" % [resonance.name, state], 13, Style.GOLD if resonance.active else Style.MUTED)
		line.tooltip_text = resonance.text
		line.mouse_filter = Control.MOUSE_FILTER_PASS
		column.add_child(line)
	var reaction: Dictionary = golem.reaction
	var spirit: Dictionary = catalog.spirit(loadout.spirit)
	var notes: Array[String] = []
	if not reaction.is_empty():
		var reacts := Style.wrapped("%s (%s in %s)" % [reaction.name, catalog.element_label(golem.element),
			catalog.part("materials", loadout.material).name], 13, catalog.element_color(golem.element))
		reacts.tooltip_text = reaction.text
		reacts.mouse_filter = Control.MOUSE_FILTER_PASS
		column.add_child(reacts)
		notes.append("%s: %s" % [reaction.name, reaction.text])
	notes.append_array([
		catalog.part("arms", loadout.arms).text,
		catalog.part("legs", loadout.legs).text,
		"%s: %s" % [spirit["trait"].name, spirit["trait"].text],
	])
	if not resonance.is_empty():
		notes.append("%s (resonance%s): %s" % [resonance.name, "" if resonance.active else ", not yet", resonance.text])
	if golem.awakened:
		notes.append("%s (awakened): %s" % [spirit.awakening.name, spirit.awakening.text])
	if not String(loadout.sigil).is_empty():
		notes.append(catalog.part("sigils", loadout.sigil).text)
	_rules_button = Style.button("", func(): get_tree().call_group(RULES_GROUP, "set_rules_shown", not show_rules), 13)
	_rules_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_rules_button)
	_rules = Style.vbox(4)
	column.add_child(_rules)
	for note in notes:
		_rules.add_child(Style.wrapped("- " + note, 12))
	set_rules_shown(show_rules)


## Unfolds or folds the full rules (called on every card at once).
func set_rules_shown(shown: bool) -> void:
	show_rules = shown
	_rules.visible = shown
	_rules_button.text = "Hide rules" if shown else "Rules: attack, legs, trait (%d)" % _rules.get_child_count()


## The six cells of the board; picking one another golem holds swaps the two.
func _cell_picker(loadout: Dictionary) -> OptionButton:
	var picker := OptionButton.new()
	picker.add_theme_font_size_override("font_size", 14)
	picker.fit_to_longest_item = false
	picker.clip_text = true
	picker.custom_minimum_size.x = 130
	picker.tooltip_text = "Blades and cannons strike the nearest front-row golem; bows and Spider Legs reach the back row. Melee from the back row hits at half power. Shields guard the back row in their own and neighbouring lanes."
	var cells: Array[String] = []
	for row in Catalog.ROWS:
		for lane in range(Catalog.LANES):
			var cell: String = "%s:%d" % [row, lane]
			var text: String = Style.cell_name(row, lane)
			for other in progression.team:
				if other != loadout and Catalog.cell_of(other) == cell:
					text += " (swap with %s)" % catalog.spirit(other.spirit).name
			picker.add_item(text, cells.size())
			cells.append(cell)
	picker.select(cells.find(Catalog.cell_of(loadout)))
	picker.item_selected.connect(func(index: int): changed.emit(slot, "cell", cells[index]))
	return picker


func _selector(grid: GridContainer, label_text: String, key: String, options: Array, current: String) -> void:
	grid.add_child(Style.label(label_text, 14, Style.MUTED))
	var picker := OptionButton.new()
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.add_theme_font_size_override("font_size", 14)
	picker.fit_to_longest_item = false
	picker.clip_text = true
	for i in range(options.size()):
		var change: String = "" if options[i][0] == current else _change_if(key, String(options[i][0]))
		picker.add_item(options[i][1] + ("   " + change if not change.is_empty() else ""), i)
		picker.set_item_tooltip(i, options[i][2] + ("
Would change: " + change if not change.is_empty() else ""))
		if options[i][0] == current:
			picker.select(i)
	# The button shows the plain name of what is chosen, without a change.
	picker.tooltip_text = options[max(0, picker.selected)][2]
	picker.item_selected.connect(func(index: int): changed.emit(slot, key, String(options[index][0])))
	grid.add_child(picker)


## What picking `value` for `key` would do to this golem's stats, e.g.
## "STR +2  DEF -1", or "" when nothing would change.
func _change_if(key: String, value: String) -> String:
	if key == "finish":
		return ""
	var loadout: Dictionary = progression.team[slot].duplicate(true)
	loadout[key] = value
	var spirit_id: String = String(loadout.spirit)
	if not progression.spirits.has(spirit_id):
		return ""
	var level: int = int(progression.spirits[spirit_id].level)
	var after: Dictionary = Builds.resolve(catalog, loadout, level, progression.history_of(spirit_id))
	var parts: Array[String] = []
	for stat in Catalog.STATS:
		var gap: int = int(after.stats[stat]) - int(_golem.stats[stat])
		if gap != 0:
			parts.append("%s %s%d" % [Style.STAT_LABELS[stat], "+" if gap > 0 else "", gap])
	return "  ".join(parts)


func _spirit_options() -> Array:
	var options: Array = []
	for id in catalog.player_spirit_ids:
		if progression.spirits.has(id):
			var spirit: Dictionary = catalog.spirit(id)
			options.append([id, "%s  Lv %d" % [spirit.name, progression.spirits[id].level],
				"%s %s (%s). %s" % [spirit.name, spirit.title, catalog.element_label(spirit.element), spirit.description]])
	return options


func _part_options(kind: String) -> Array:
	var options: Array = []
	for id in progression.unlocks[kind]:
		var part: Dictionary = catalog.part(kind, id)
		var stats: String = Style.stat_line(part.get("stats", {}))
		options.append([id, part.name, part.text + ("\n" + stats if not stats.is_empty() else "")])
	return options


## Materials name the reaction they would cause with this spirit's element.
func _material_options(element: String) -> Array:
	var options: Array = []
	for id in progression.unlocks.materials:
		var material: Dictionary = catalog.part("materials", id)
		var reaction: Dictionary = catalog.reaction(id, element)
		var label: String = material.name if reaction.is_empty() else "%s - %s!" % [material.name, reaction.name]
		options.append([id, label, Style.material_text(catalog, material)])
	return options


func _stats(golem: Dictionary) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	for stat in Catalog.STATS:
		var value := Style.label("%s %d" % [Style.STAT_LABELS[stat], int(golem.stats[stat])], 15, Style.TEXT)
		value.mouse_filter = Control.MOUSE_FILTER_PASS
		var lines: Array[String] = []
		for source in golem.breakdown:
			if int(source.stats.get(stat, 0)) != 0:
				lines.append("%s: %+d" % [source.label, int(source.stats[stat])])
		value.tooltip_text = "\n".join(lines)
		grid.add_child(value)
	return grid
