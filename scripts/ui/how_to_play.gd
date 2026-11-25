extends Control
## How to play, from the title and the map: what the player is doing, how a
## golem is built, rows and lanes, aiming, statuses, temperaments, material
## reactions and the battle controls. The numbers, temperaments and reactions
## are read from the catalog, so the page stays true when the data changes.

signal back_requested

const Style = preload("res://scripts/ui/style.gd")
## The widest the reading panel grows: past it, lines get too long to read,
## so a wide screen centres the tabs and panel instead.
const READING_WIDTH: float = 980.0
const SECTIONS: Array[String] = ["The goal", "Building a golem", "Rows and lanes", "Aiming", "Statuses",
	"Temperaments", "Reactions", "Battle controls"]

var catalog: RefCounted
## Back to the title or the map.
var back_text: String = "Back"
var _body: VBoxContainer
var _scroll: ScrollContainer
var _tabs: Array[Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Style.backdrop(self)
	var outer := Style.vbox(12)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.offset_left = 18
	outer.offset_right = -18
	outer.offset_top = 14
	outer.offset_bottom = -14
	add_child(outer)
	var bar := Style.hbox(12)
	outer.add_child(bar)
	var title := Style.label("How to play", 30, Style.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	var back := Style.button(back_text, func(): back_requested.emit(), 18)
	bar.add_child(back)
	var row := Style.hbox(14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(row)
	var list := Style.vbox(6)
	list.custom_minimum_size.x = 230
	row.add_child(list)
	for index in range(SECTIONS.size()):
		var tab := Style.button(SECTIONS[index], _show.bind(index), 16)
		tab.toggle_mode = true
		tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		list.add_child(tab)
		_tabs.append(tab)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var panel := Style.panel(18)
	row.add_child(panel)
	var fit := func() -> void: panel.custom_minimum_size.x = minf(READING_WIDTH, row.size.x - list.custom_minimum_size.x - 14.0)
	row.resized.connect(fit)
	fit.call()
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(_scroll)
	_body = Style.vbox(10)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	_show(0)
	_tabs[0].call_deferred("grab_focus")


func _show(index: int) -> void:
	for i in range(_tabs.size()):
		_tabs[i].set_pressed_no_signal(i == index)
	for child in _body.get_children():
		child.queue_free()
	_heading(SECTIONS[index])
	for line in lines(index):
		if line.begins_with("# "):
			_body.add_child(Style.label(line.substr(2), 17, Style.GOLD))
		else:
			_body.add_child(Style.wrapped(line, 16, Style.TEXT))
	_scroll.scroll_vertical = 0


func _heading(text: String) -> void:
	_body.add_child(Style.label(text, 24, Style.GOLD))


## The paragraphs of section `index`; a line starting "# " is a subheading.
func lines(index: int) -> Array[String]:
	match index:
		0:
			return [
				"Collect spirits, build each one a golem body, arrange the team and watch the battle play out on its own. There is no control during a fight: the laboratory is where it is won.",
				"Win stages on the map to rescue new spirits, find new parts and golem cores (each core builds one more golem). Every stage has two challenges for those who want more.",
				"Losing costs nothing. Spirits are never lost, they still earn experience, and you can change the build and try again at once. The result screen and the log say why a fight went the way it did.",
			]
		1:
			return [
				"# The spirit",
				"The spirit is the character: its level, stats, element, trait and temperament travel with it into any body. Any spirit can wear any part you have unlocked.",
				"# The body",
				"Frame: the body's build and size. Arms: the attack itself (blades, hammers, bows, cannons, shields) and which enemy row it aims at. Legs: speed and footing (Pillar Legs cannot be Stunned, Spider Legs hunt the weakest enemy). Material: shifts stats and may react with the spirit's element. Sigil: one extra effect that triggers in battle.",
				"Hover or focus a stat in the laboratory to see where every point comes from. Rebuilding is free.",
				"# Resonance",
				"A spirit remembers the frames it has fought in. After %d battles in one frame, wins or losses, it resonates with that frame and wakes an extra effect whenever it wears it again; the golem card counts the battles. Resonance only ever adds: a new frame starts its own count and loses nothing." % int(_num("resonance.battles")),
			]
		2:
			return [
				"Each side has three lanes (top to bottom) and two rows: front, facing the enemy, and back.",
				"Most attacks strike the front row first. The back row is safe from them until its front row has fallen, so place sturdy golems in front and fragile ones behind.",
				"A melee golem in the back row has to reach past its own front line and hits at %d%% power. Ranged and magical arms work just as well from the back." % int(round(_num("battle.back_row_melee_factor") * 100.0)),
				"Shield Arms step in front of a back-row ally when it is attacked. Tower Legs brace a front-row golem against blows.",
			]
		3:
			return [
				"A golem attacks when its speed gauge fills; heavier arms take longer.",
				"Arms aim at a row: blades, hammers and cannons at the front row, bows lob over it at the back. Within that row, the enemy in the nearest lane is struck. When a row is empty the other row is struck instead.",
				"Spider Legs ignore rows and hunt the weakest enemy anywhere. A golem with Taunt draws every enemy attack to itself while it lasts.",
				"Physical attacks use STR and are blunted by DEF; magical attacks use MAG and are blunted by RES. A hit always keeps some of its power.",
			]
		4:
			return _statuses()
		5:
			return _temperaments()
		6:
			return _reactions()
	return [
		"Pause or play: the Pause button, Space, or Y on a gamepad.",
		"Speed: 1x, 2x and 4x (F, or the right bumper). Skip to end (S, or X) shows the result at once.",
		"Continue (or Enter) goes on to the result screen: damage dealt and taken, healing, ward given, defeats and triggers for every golem, with a line on what decided the fight.",
		"Before a fight, the stage's scouting report on the map shows the enemy team, their parts and traits. On the map, left and right choose a stage and Enter (or A) fights it.",
		"Esc (or B) goes back from any screen; F1 (or Start) opens the settings, where the gamepad buttons can be moved.",
	]


func _statuses() -> Array[String]:
	return [
		"# Burn",
		"Deals %d damage per stack at the start of the golem's turn (up to %d stacks), losing a stack each time." % [int(_num("status.burn_damage_per_stack")), int(_num("status.burn_max_stacks"))],
		"# Soaked",
		"Magical attacks deal %d%% more and the golem is slower. Soaking puts out Burn, and a Soaked golem cannot catch fire." % int(round(_num("status.soaked_magic_bonus") * 100.0)),
		"# Ward",
		"A shield that takes damage before health does.",
		"# Stun",
		"The golem loses its next turn. Pillar Legs and some bodies cannot be Stunned.",
		"# Taunt",
		"Every enemy attack is drawn to this golem while it lasts.",
		"# Regen",
		"Heals %d at the start of each turn while it lasts." % int(_num("status.regen_heal")),
		"# Weaken and Exposed",
		"A Weakened golem deals %d%% less damage; an Exposed golem takes %d%% more." % [int(round(_num("status.weaken_fraction") * 100.0)), int(round(_num("status.expose_fraction") * 100.0))],
	]


func _temperaments() -> Array[String]:
	var result: Array[String] = ["Every spirit has a temperament. A body it likes gives it a bonus; any other body works too, with no penalty."]
	if catalog == null:
		return result
	for id in catalog.temperaments:
		var entry: Dictionary = catalog.temperaments[id]
		result.append("# " + String(entry.label))
		result.append(String(entry.text))
	return result


func _reactions() -> Array[String]:
	var result: Array[String] = ["Some materials react with the element of the spirit inside them: a named bonus, sometimes with a trade-off or a new behaviour. No material is ever closed to a spirit."]
	if catalog == null:
		return result
	for material_id in catalog.part_order.get("materials", []):
		var material: Dictionary = catalog.part("materials", material_id)
		var reactions: Dictionary = material.get("reactions", {})
		for element in reactions:
			var reaction: Dictionary = reactions[element]
			var element_name: String = String(catalog.elements.get(element, {}).get("label", String(element).capitalize()))
			result.append("# %s: %s in %s" % [reaction.name, element_name, material.name])
			result.append(String(reaction.text))
	return result


func _num(key: String) -> float:
	return float(catalog.num(key)) if catalog != null else 0.0
