extends RefCounted
## One reward as a collectible: an icon (the part worn by one of the player's
## golems, the spirit's portrait, or a drawn core or sigil), a border in the
## find's tier colour, its name and the first line of what it does. The full
## text is the tooltip.

const Style = preload("res://scripts/ui/style.gd")
const GolemPreview = preload("res://scripts/ui/golem_preview.gd")
const SpiritPortrait = preload("res://scripts/ui/spirit_portrait.gd")

## Border colours by tier: the region a find comes from, a boss's one step up.
const TIER_COLORS: Array = [Color("8fa3b8"), Color("6fcf7f"), Color("5aa8f0"), Color("b07cf0"), Color("f0a040"), Color("ffd27a")]
const PART_KINDS: Array = ["frames", "arms", "legs", "materials"]
const ICON := Vector2(60, 64)
const SMALL_ICON := Vector2(36, 38)


## `base_look` is a golem look to show a part on (one of the player's golems).
## `earned` greys the tile out: the find is already the player's.
static func make(catalog: RefCounted, kind: String, id: String, tier: int, base_look: Dictionary, earned: bool = false) -> Control:
	var lines: Array = Style.reward_text(catalog, kind, id)
	var color: Color = TIER_COLORS[clampi(tier, 0, TIER_COLORS.size() - 1)]
	if earned:
		color = Color("55525e")
	var plate := PanelContainer.new()
	var face: StyleBoxFlat = Style.box(Color("16131d", 0.9), color, 8, 8)
	face.set_border_width_all(2)
	face.shadow_color = Color(color, 0.0 if earned else 0.22)
	face.shadow_size = 6
	plate.add_theme_stylebox_override("panel", face)
	plate.tooltip_text = "%s\n%s" % [lines[0], lines[1]]
	plate.mouse_filter = Control.MOUSE_FILTER_STOP
	if earned:
		plate.modulate = Color(1, 1, 1, 0.6)
	var row := Style.hbox(10)
	plate.add_child(row)
	row.add_child(_icon(catalog, kind, id, color, base_look, ICON))
	var info := Style.vbox(1)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	var title: String = String(lines[0])
	var kind_name: String = "Reward"
	if title.contains(": "):
		kind_name = title.get_slice(": ", 0)
		title = title.substr(kind_name.length() + 2)
	info.add_child(Style.label(kind_name.to_upper() + ("  -  already yours" if earned else ""), 11, color))
	info.add_child(Style.label(title, 16, Style.TEXT if earned else Style.GOLD.lightened(0.2)))
	var short: String = _first_line(String(lines[1]))
	var effect := Style.wrapped(short, 12)
	info.add_child(effect)
	# Touch has no hover: a click, tap or Accept shows the whole description.
	if short != String(lines[1]):
		plate.focus_mode = Control.FOCUS_ALL
		plate.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		plate.gui_input.connect(func(event: InputEvent) -> void:
			var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
			if clicked or event.is_action_pressed("ui_accept"):
				effect.text = String(lines[1]) if effect.text == short else short
				plate.accept_event())
	return plate


## A small tile for a line of finds (a challenge's rewards): the icon, the
## kind and the name; the whole description is the tooltip, and a click, tap
## or Accept shows it under the name.
static func small(catalog: RefCounted, kind: String, id: String, tier: int, base_look: Dictionary, earned: bool = false) -> Control:
	var lines: Array = Style.reward_text(catalog, kind, id)
	var color: Color = TIER_COLORS[clampi(tier, 0, TIER_COLORS.size() - 1)]
	if earned:
		color = Color("55525e")
	var plate := PanelContainer.new()
	var face: StyleBoxFlat = Style.box(Color("16131d", 0.9), color, 6, 5)
	face.set_border_width_all(2)
	face.shadow_color = Color(color, 0.0 if earned else 0.18)
	face.shadow_size = 4
	plate.add_theme_stylebox_override("panel", face)
	plate.tooltip_text = "%s
%s" % [lines[0], lines[1]]
	plate.mouse_filter = Control.MOUSE_FILTER_STOP
	if earned:
		plate.modulate = Color(1, 1, 1, 0.6)
	var row := Style.hbox(7)
	plate.add_child(row)
	row.add_child(_icon(catalog, kind, id, color, base_look, SMALL_ICON))
	var info := Style.vbox(0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	var title: String = String(lines[0])
	var kind_name: String = "Reward"
	if title.contains(": "):
		kind_name = title.get_slice(": ", 0)
		title = title.substr(kind_name.length() + 2)
	info.add_child(Style.label(kind_name.to_upper() + ("  -  yours" if earned else ""), 10, color))
	info.add_child(Style.label(title, 14, Style.TEXT if earned else Style.GOLD.lightened(0.2)))
	var effect := Style.wrapped(String(lines[1]), 12)
	effect.visible = false
	info.add_child(effect)
	plate.focus_mode = Control.FOCUS_ALL
	plate.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	plate.gui_input.connect(func(event: InputEvent) -> void:
		var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if clicked or event.is_action_pressed("ui_accept"):
			effect.visible = not effect.visible
			plate.accept_event())
	return plate


## The first sentence of a description, for the tile; the tooltip has the rest.
static func _first_line(text: String) -> String:
	var line: String = text.get_slice("\n", 0)
	var stop: int = line.find(". ")
	return line if stop < 0 else line.substr(0, stop + 1)


static func _icon(catalog: RefCounted, kind: String, id: String, color: Color, base_look: Dictionary, icon: Vector2) -> Control:
	var well := PanelContainer.new()
	well.add_theme_stylebox_override("panel", Style.box(Color("0c0a11"), Color(color, 0.5), 6, 0))
	well.custom_minimum_size = icon
	well.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if kind == "spirits":
		var spirit: Dictionary = catalog.spirit(id)
		well.add_child(SpiritPortrait.make(id, icon.y - 4.0, catalog.element_color(String(spirit.element))))
	elif kind in PART_KINDS and not base_look.is_empty():
		var look: Dictionary = base_look.duplicate()
		look[{"frames": "frame", "arms": "arms", "legs": "legs", "materials": "material"}[kind]] = id
		var preview := GolemPreview.new()
		preview.custom_minimum_size = icon
		preview.setup(look, 0.42 * icon.y / ICON.y)
		well.add_child(preview)
	else:
		var glyph := _Glyph.new()
		glyph.kind = kind
		glyph.color = color
		glyph.custom_minimum_size = icon
		well.add_child(glyph)
	return well


## A drawn icon for finds with no body to show: a golem core's glowing gem,
## a sigil's ring, or a Crucible title's star.
class _Glyph extends Control:
	var kind: String = ""
	var color: Color = Color.WHITE

	func _draw() -> void:
		# Drawn at the big tile's size and scaled down for a small one.
		var scale: float = size.y / ICON.y
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(scale, scale))
		var centre: Vector2 = size / 2.0 / scale
		Style.radial(self, centre, 28.0, Color(color, 0.45))
		if kind == "cores":
			var gem := PackedVector2Array([centre + Vector2(0, -18), centre + Vector2(14, -4), centre + Vector2(8, 16),
				centre + Vector2(-8, 16), centre + Vector2(-14, -4)])
			draw_colored_polygon(gem, Color("6fd8e8"))
			draw_polyline(gem + PackedVector2Array([gem[0]]), Color("dffaff"), 2.0, true)
			draw_line(centre + Vector2(0, -18), centre + Vector2(0, 16), Color(1, 1, 1, 0.35), 1.5, true)
			draw_circle(centre + Vector2(-4, -6), 3.0, Color(1, 1, 1, 0.7))
		elif kind == "sigils":
			draw_arc(centre, 17.0, 0, TAU, 32, color.lightened(0.3), 3.0, true)
			draw_arc(centre, 10.0, 0, TAU, 24, color, 2.0, true)
			for i in range(6):
				var a: float = TAU * i / 6.0
				draw_line(centre + Vector2(cos(a), sin(a)) * 10.0, centre + Vector2(cos(a), sin(a)) * 17.0, color, 2.0, true)
		else:
			var star := PackedVector2Array()
			for i in range(10):
				var a: float = -PI / 2.0 + TAU * i / 10.0
				star.append(centre + Vector2(cos(a), sin(a)) * (18.0 if i % 2 == 0 else 8.0))
			draw_colored_polygon(star, color.lightened(0.2))
