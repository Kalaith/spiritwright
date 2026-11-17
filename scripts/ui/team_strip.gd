extends RefCounted
## The player's golems as a row of portraits above Fight!: one slot per golem
## the team can hold. A built golem shows its spirit, framed in its element's
## colour, with its level; a golem core waiting reads "Build"; the rest are
## empty outlines. Every slot opens the laboratory.

const Style = preload("res://scripts/ui/style.gd")
const SpiritPortrait = preload("res://scripts/ui/spirit_portrait.gd")


static func make(catalog: RefCounted, progression: RefCounted, side: float, open_laboratory: Callable) -> Control:
	var column := Style.vbox(4)
	var size: int = int(catalog.num("team_size"))
	var header := Style.hbox(8)
	column.add_child(header)
	var title := Style.label("YOUR TEAM", 13, Style.GOLD.darkened(0.15))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(Style.label("%d of %d built" % [progression.team.size(), size], 13, Style.MUTED))
	var row := Style.hbox(6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	for slot in range(size):
		var button: Button
		if slot < progression.team.size():
			button = _golem_slot(catalog, progression, progression.team[slot], side)
		elif slot < progression.team.size() + progression.cores:
			button = _open_slot("Build", Style.GOLD, "A golem core waits: build a golem in the laboratory.", side)
		else:
			button = _open_slot("", Color("5a5566"), "An empty cradle: first clears bring golem cores.", side)
		button.pressed.connect(open_laboratory)
		row.add_child(button)
	return column


static func _slot_button(side: float, fill: Color, edge: Color, width: int) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(side, side + 16.0)
	button.focus_mode = Control.FOCUS_ALL
	var face: StyleBoxFlat = Style.box(fill, edge, 6, 0)
	face.set_border_width_all(width)
	button.add_theme_stylebox_override("normal", face)
	var hover: StyleBoxFlat = face.duplicate()
	hover.border_color = edge.lightened(0.35)
	hover.bg_color = fill.lightened(0.08)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	var focus: StyleBoxFlat = Style.box(Color(0, 0, 0, 0), Color.WHITE, 6, 0)
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	return button


static func _golem_slot(catalog: RefCounted, progression: RefCounted, loadout: Dictionary, side: float) -> Button:
	var spirit: Dictionary = catalog.spirit(String(loadout.spirit))
	var element: String = String(spirit.element)
	var color: Color = catalog.element_color(element)
	var level: int = int(progression.spirits[loadout.spirit].level)
	var button: Button = _slot_button(side, Color(color.darkened(0.75), 0.9), color, 2)
	button.tooltip_text = "%s %s - %s, Lv %d\n%s %s / %s / %s" % [spirit.name, spirit.get("title", ""),
		catalog.element_label(element), level, catalog.part("materials", loadout.material).name,
		catalog.part("frames", loadout.frame).name, catalog.part("arms", loadout.arms).name,
		catalog.part("legs", loadout.legs).name]
	var portrait: Control = SpiritPortrait.make(String(loadout.spirit), side - 8.0, color)
	portrait.position = Vector2(4, 3)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(portrait)
	var tag := Style.label("Lv %d" % level, 12, Style.TEXT)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.position = Vector2(0, side - 4.0)
	tag.size = Vector2(side, 18)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(tag)
	return button


static func _open_slot(text: String, color: Color, tip: String, side: float) -> Button:
	var button: Button = _slot_button(side, Color(0, 0, 0, 0.25), Color(0, 0, 0, 0), 0)
	button.tooltip_text = tip
	var dash := _Dash.new()
	dash.color = color
	dash.text = text
	dash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(dash)
	return button


## A dashed outline with an optional word in the middle: a cradle to fill.
class _Dash extends Control:
	var color: Color = Color.WHITE
	var text: String = ""

	func _draw() -> void:
		var rect := Rect2(Vector2(2, 2), size - Vector2(4, 4))
		var corners: Array = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
		for i in range(4):
			var a: Vector2 = corners[i]
			var b: Vector2 = corners[(i + 1) % 4]
			var length: float = a.distance_to(b)
			var t: float = 0.0
			while t < length:
				draw_line(a.lerp(b, t / length), a.lerp(b, minf(t + 6.0, length) / length), color, 1.5)
				t += 11.0
		if text.is_empty():
			draw_line(size / 2.0 - Vector2(7, 0), size / 2.0 + Vector2(7, 0), Color(color, 0.7), 2.0)
			draw_line(size / 2.0 - Vector2(0, 7), size / 2.0 + Vector2(0, 7), Color(color, 0.7), 2.0)
			return
		var font: Font = ThemeDB.fallback_font
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(font, Vector2((size.x - width) / 2.0, size.y / 2.0 + 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)
