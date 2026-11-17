extends RefCounted
## One enemy golem for a scouting report: its body, the spirit inside, level,
## element, build, cell, reaction, trait and sigil. Shared by the campaign map and the Crucible.

const Style = preload("res://scripts/ui/style.gd")
const GolemArt = preload("res://scripts/ui/golem_art.gd")
const GolemPreview = preload("res://scripts/ui/golem_preview.gd")
const SpiritPortrait = preload("res://scripts/ui/spirit_portrait.gd")


## `golem` is a resolved golem (Builds.resolve).
static func make(catalog: RefCounted, golem: Dictionary) -> Control:
	var row := Style.hbox(8)
	var preview := GolemPreview.new()
	preview.custom_minimum_size = Vector2(84, 92)
	preview.animated = true
	preview.setup(GolemArt.look_for(catalog, golem, Style.ENEMY), 0.62, -1.0)
	row.add_child(preview)
	var portrait: Control = SpiritPortrait.make(golem.spirit, 56, catalog.element_color(golem.element))
	portrait.flip = true
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(portrait)
	var info := Style.vbox(1)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(Style.label("%s  Lv %d  %s" % [golem.name, golem.level, catalog.element_label(golem.element)], 15, Style.TEXT))
	var build: String = "%s %s / %s / %s. %s" % [catalog.part("materials", golem.material).name,
		catalog.part("frames", golem.frame).name.trim_suffix(" Frame"),
		catalog.part("arms", golem.arms).name, catalog.part("legs", golem.legs).name, Style.cell_name(golem.row, golem.lane)]
	info.add_child(Style.wrapped(build, 13))
	if not golem.reaction.is_empty():
		info.add_child(Style.wrapped("%s: %s" % [golem.reaction.name, golem.reaction.text], 12, catalog.element_color(golem.element)))
	var trait_def: Dictionary = catalog.spirit(golem.spirit)["trait"]
	info.add_child(Style.wrapped("%s: %s" % [trait_def.name, trait_def.text], 12))
	if not String(golem.sigil).is_empty():
		var sigil: Dictionary = catalog.part("sigils", golem.sigil)
		info.add_child(Style.wrapped("%s: %s" % [sigil.name, sigil.text], 12, Style.GOLD.darkened(0.15)))
	return row


## A one-row enemy for the map's scouting report: body, spirit, level and
## element, build and cell, and the names of its trait, reaction and sigil.
## What each of those does is the tooltip, and opens under the row when it is
## clicked, tapped or chosen with the keyboard, since touch has no hover.
static func compact(catalog: RefCounted, golem: Dictionary) -> Control:
	var color: Color = catalog.element_color(golem.element)
	var card := PanelContainer.new()
	card.focus_mode = Control.FOCUS_ALL
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var rest: StyleBoxFlat = Style.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 6, 4)
	var lit: StyleBoxFlat = Style.box(Color(1, 1, 1, 0.04), Style.GOLD.darkened(0.2), 6, 4)
	card.add_theme_stylebox_override("panel", rest)
	card.focus_entered.connect(func(): card.add_theme_stylebox_override("panel", lit))
	card.focus_exited.connect(func(): card.add_theme_stylebox_override("panel", rest))
	var column := Style.vbox(2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var row := Style.hbox(8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	var preview := GolemPreview.new()
	preview.custom_minimum_size = Vector2(56, 66)
	preview.animated = true
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.setup(GolemArt.look_for(catalog, golem, Style.ENEMY), 0.44, -1.0)
	row.add_child(preview)
	var portrait: Control = SpiritPortrait.make(golem.spirit, 40, color)
	portrait.flip = true
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait)
	var info := Style.vbox(0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info)
	var title := Style.hbox(8)
	title.add_child(Style.label("%s  Lv %d" % [golem.name, golem.level], 15, Style.TEXT))
	title.add_child(Style.label(catalog.element_label(golem.element), 13, color))
	info.add_child(title)
	info.add_child(Style.label("%s %s - %s" % [catalog.part("materials", golem.material).name,
		catalog.part("frames", golem.frame).name.trim_suffix(" Frame"), Style.cell_name(golem.row, golem.lane)], 12, Style.MUTED))
	var trait_def: Dictionary = catalog.spirit(golem.spirit)["trait"]
	var names: Array[String] = [String(trait_def.name)]
	var tip: Array[String] = ["%s / %s" % [catalog.part("arms", golem.arms).name, catalog.part("legs", golem.legs).name],
		"%s: %s" % [trait_def.name, trait_def.text]]
	if not golem.reaction.is_empty():
		names.append(String(golem.reaction.name))
		tip.append("%s: %s" % [golem.reaction.name, golem.reaction.text])
	if not String(golem.sigil).is_empty():
		var sigil: Dictionary = catalog.part("sigils", golem.sigil)
		names.append(String(sigil.name))
		tip.append("%s: %s" % [sigil.name, sigil.text])
	info.add_child(Style.label(", ".join(names), 12, Style.GOLD.darkened(0.15)))
	var more := Style.label("[+]", 13, Style.MUTED)
	more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(more)
	var details := Style.wrapped("\n".join(tip), 12, Style.TEXT)
	details.visible = false
	column.add_child(details)
	card.tooltip_text = "\n".join(tip)
	var toggle := func() -> void:
		details.visible = not details.visible
		more.text = "[-]" if details.visible else "[+]"
		card.tooltip_text = "" if details.visible else "\n".join(tip)
	card.gui_input.connect(func(event: InputEvent) -> void:
		var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if clicked or event.is_action_pressed("ui_accept"):
			toggle.call()
			card.accept_event())
	return card
