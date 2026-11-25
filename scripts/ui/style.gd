extends RefCounted
## Shared palette, theme and small widget helpers, built on the toolkit's
## Palette and UiKit (`Style.ui` for toolkit widgets). UI text is ASCII only:
## the web build's default font has no arrows, bullets or multiplication signs.

const Mood = preload("res://scripts/ui/mood.gd")
const Palette = preload("res://addons/hatchery/ui/palette.gd")
const UiKit = preload("res://addons/hatchery/ui/ui_kit.gd")

const BG := Color("14111a")
const PANEL := Color("1f1b26")
## Panels are edged in a warm line and cast a soft shadow, as on the title.
const PANEL_EDGE := Color("4a3e4a")
const PANEL_LIGHT := Color("2a2738")
const LINE := Color("3b3750")
const TEXT := Color("ece6f5")
const MUTED := Color("a49cb8")
const GOLD := Color("e8c170")
const GOOD := Color("7fd38b")
const BAD := Color("ef6f6c")
const ALLY := Color("4cc9c0")
const ENEMY := Color("e0605a")
const STAT_LABELS: Dictionary = {"hp": "HP", "str": "STR", "mag": "MAG", "spd": "SPD", "def": "DEF", "res": "RES"}
const STATUS_COLORS: Dictionary = {
	"burn": Color("ff7a3d"), "soaked": Color("4fb6ff"), "ward": Color("e8e2ff"),
	"stun": Color("f2d34f"), "taunt": Color("e0605a"), "regen": Color("7fd35a"), "haste": Color("9fe8c8"),
	"weaken": Color("b68ad8"), "expose": Color("ff9fb0"), "slow": Color("8fc8ff"),
}
const STATUS_LABELS: Dictionary = {
	"burn": "BURN", "soaked": "SOAK", "ward": "WARD", "stun": "STUN", "taunt": "TAUNT", "regen": "REGEN",
	"weaken": "WEAK", "expose": "EXPOSED",
}


## The workshop's colours and sizes as a toolkit palette.
static var palette: Palette = _palette()
## The toolkit's widget builders over that palette.
static var ui: UiKit = UiKit.new(palette)


static func _palette() -> Palette:
	var result := Palette.new()
	result.background = BG
	result.panel = PANEL
	result.panel_light = PANEL_LIGHT
	result.line = LINE
	result.text = TEXT
	result.muted = MUTED
	result.accent = GOLD
	result.good = GOOD
	result.bad = BAD
	# Text here is drawn flat, without a drop shadow.
	result.shadow = Color(0, 0, 0, 0)
	result.button_fill = PANEL_LIGHT
	result.button_primary = Color("383449")
	result.button_pressed = Color("443e58")
	result.button_disabled = Color("1f1d29")
	result.body_size = 16
	result.radius = 6
	result.panel_radius = 10
	result.margin = 12
	return result


static func make_theme() -> Theme:
	var theme: Theme = ui.theme()
	# The house buttons: a gold rule that warms on hover and press.
	for kind in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", kind, box(PANEL_LIGHT, LINE, 6, 8))
		theme.set_stylebox("hover", kind, box(Color("383449"), GOLD.darkened(0.3), 6, 8))
		theme.set_stylebox("pressed", kind, box(Color("443e58"), GOLD, 6, 8))
		theme.set_stylebox("disabled", kind, box(Color("1f1d29"), Color("2c293a"), 6, 8))
		theme.set_stylebox("focus", kind, box(Color(0, 0, 0, 0), GOLD.darkened(0.1), 6, 8))
		theme.set_color("font_disabled_color", kind, Color("6d6680"))
	theme.set_stylebox("panel", "PanelContainer", panel_box(12))
	theme.set_stylebox("panel", "TooltipPanel", box(Color("0d0c13"), GOLD.darkened(0.4), 6, 8))
	theme.set_stylebox("background", "ProgressBar", box(Color("0d0c13"), LINE, 4, 0))
	return theme


static func box(fill: Color, border: Color, radius: int, margin: int) -> StyleBoxFlat:
	return ui.box(fill, border, radius, margin)


static func label(text: String, size: int = 16, color: Color = TEXT) -> Label:
	return ui.label(text, size, color)


static func wrapped(text: String, size: int = 14, color: Color = MUTED) -> Label:
	return ui.wrapped(text, size, color)


static func button(text: String, callback: Callable, size: int = 16) -> Button:
	var node := Button.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.pressed.connect(callback)
	return node


## The one action a screen is for: an amber plate with dark letters.
static func primary_button(text: String, callback: Callable, size: int = 22) -> Button:
	var node := button(text, callback, size)
	var fill: Color = Color("e0a940")
	node.add_theme_stylebox_override("normal", box(fill, fill.lightened(0.25), 8, 14))
	node.add_theme_stylebox_override("hover", box(fill.lightened(0.15), Color("fff1c8"), 8, 14))
	node.add_theme_stylebox_override("pressed", box(fill.darkened(0.15), Color("fff1c8"), 8, 14))
	var focus: StyleBoxFlat = box(Color(0, 0, 0, 0), Color.WHITE, 8, 14)
	focus.set_border_width_all(2)
	node.add_theme_stylebox_override("focus", focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		node.add_theme_color_override(state, Color("2a1a06"))
	node.custom_minimum_size.y = 54
	return node


## A quieter button beside a primary one: an outline on the panel.
static func secondary_button(text: String, callback: Callable, size: int = 15) -> Button:
	var node := button(text, callback, size)
	node.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0), LINE.lightened(0.15), 6, 10))
	return node


## A titled block of the scouting report: a header row with an optional note
## on the right, over a faint plate. Children go in the returned box.
static func section(parent: Control, title: String, note: String = "", note_color: Color = MUTED) -> VBoxContainer:
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", box(Color(PANEL_LIGHT, 0.55), Color(LINE, 0.7), 8, 10))
	parent.add_child(plate)
	var column := vbox(6)
	plate.add_child(column)
	var header := hbox(8)
	column.add_child(header)
	var heading := label(title.to_upper(), 13, GOLD.darkened(0.15))
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	if not note.is_empty():
		header.add_child(label(note, 13, note_color))
	return column


## A small rounded tag in its colour, for a report's heading.
static func badge(text: String, color: Color) -> Control:
	var plate := PanelContainer.new()
	var face: StyleBoxFlat = box(Color(color, 0.12), Color(color, 0.55), 10, 8)
	face.content_margin_top = 1
	face.content_margin_bottom = 1
	plate.add_theme_stylebox_override("panel", face)
	plate.add_child(label(text, 12, color))
	return plate


static func panel(margin: int = 12) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel", panel_box(margin))
	return node


## A panel's face: slightly translucent so the warm light behind shows
## through, a warm edge, and a soft shadow beneath.
static func panel_box(margin: int = 12) -> StyleBoxFlat:
	var style: StyleBoxFlat = box(Color(PANEL, 0.94), PANEL_EDGE, 10, margin)
	style.shadow_color = Color(0, 0, 0, 0.38)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 3)
	return style


static func vbox(separation: int = 8) -> VBoxContainer:
	return ui.vbox(separation)


static func hbox(separation: int = 8) -> HBoxContainer:
	return ui.hbox(separation)


## "Front, lane 2": lanes count from the top of the battlefield.
static func cell_name(row: String, lane: int) -> String:
	return "%s, lane %d" % [row.capitalize(), lane + 1]


static func spacer() -> Control:
	var node: Control = ui.spacer()
	# A plain Control's default, as before: it takes the pointer.
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	return node


static func stat_line(stats: Dictionary) -> String:
	var parts: Array[String] = []
	for stat in STAT_LABELS:
		if stats.has(stat) and int(stats[stat]) != 0:
			parts.append("%s %s%d" % [STAT_LABELS[stat], "+" if int(stats[stat]) > 0 else "", int(stats[stat])])
	return ", ".join(parts)


## A soft round light: full `color` at the centre, nearly half by half the
## radius, nothing at the rim. Smooth gradients, so no rings show.
static func radial(ci: CanvasItem, centre: Vector2, radius: float, color: Color, squash: Vector2 = Vector2.ONE) -> void:
	var mid := Color(color, color.a * 0.45)
	var clear := Color(color, 0.0)
	for i in range(16):
		var a := Vector2(cos(TAU * i / 16.0), sin(TAU * i / 16.0)) * squash
		var b := Vector2(cos(TAU * (i + 1) / 16.0), sin(TAU * (i + 1) / 16.0)) * squash
		ci.draw_polygon(PackedVector2Array([centre, centre + a * radius * 0.5, centre + b * radius * 0.5]),
			PackedColorArray([color, mid, mid]))
		ci.draw_polygon(PackedVector2Array([centre + a * radius * 0.5, centre + a * radius, centre + b * radius,
			centre + b * radius * 0.5]), PackedColorArray([mid, clear, clear, mid]))


## Fills a full-rect screen background so each screen owns its backdrop.
static func backdrop(parent: Control, color: Color = BG) -> void:
	var rect := ColorRect.new()
	rect.color = color
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	# A soft pool of light high in the middle, falling off to dark corners.
	var light := GradientTexture2D.new()
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.3)
	light.fill_to = Vector2(1.15, 1.1)
	light.gradient = Gradient.new()
	light.gradient.set_color(0, Color(color.lerp(Color("3a2a26"), 0.55), 1.0))
	light.gradient.set_color(1, Color(color.darkened(0.45), 1.0))
	var glow := TextureRect.new()
	glow.texture = light
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(glow)
	Mood.add(parent)


## "Spirit: Sefa the Zephra" / "Arms: Spirit Cannon" plus what it does.
static func reward_text(catalog: RefCounted, kind: String, id: String) -> Array:
	if kind == "cores":
		var count: int = int(id)
		return ["Golem core" if count == 1 else "%d golem cores" % count,
			"Take it to the Golem Laboratory to build a new golem for a resting spirit."]
	if kind == "spirits":
		var spirit: Dictionary = catalog.spirit(id)
		return ["New spirit: %s %s" % [spirit.name, spirit.get("title", "")], String(spirit.get("description", ""))]
	if kind == "titles":
		return ["Title: %s" % catalog.crucible_index.titles[id].name, "Choose it in the Crucible's milestones to wear it on the map."]
	if kind == "finishes":
		var finish: Dictionary = catalog.crucible_index.finishes[id]
		return ["Vessel finish: %s" % finish.name, "%s Any golem can wear it: pick it on the golem's card in the laboratory." % finish.text]
	var part: Dictionary = catalog.part(kind, id)
	var kinds: Dictionary = {"frames": "Frame", "arms": "Arms", "legs": "Legs", "sigils": "Sigil", "materials": "Material"}
	var text: String = material_text(catalog, part) if kind == "materials" else String(part.get("text", ""))
	return ["%s: %s" % [kinds.get(kind, kind), part.name], text]


## A material's description, stats and every element it reacts with.
static func material_text(catalog: RefCounted, material: Dictionary) -> String:
	var lines: Array[String] = [String(material.text) + " " + stat_line(material.get("stats", {}))]
	var reactions: Dictionary = material.get("reactions", {})
	for element in reactions:
		lines.append("With %s: %s - %s" % [catalog.element_label(element), reactions[element].name, reactions[element].text])
	return "
".join(lines)
