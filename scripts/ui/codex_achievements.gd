extends RefCounted
## The Codex's Achievements tab: every achievement in data/achievements.json
## as a card, unlocked ones ticked in green, the rest saying what they need.

const Style = preload("res://scripts/ui/style.gd")
const Achievements = preload("res://scripts/core/achievements.gd")
const ChallengeCard = preload("res://scripts/ui/challenge_card.gd")


static func fill(into: VBoxContainer, catalog: RefCounted, progression: RefCounted, columns: int) -> void:
	var unlocked: Array = Achievements.unlocked(catalog, progression)
	into.add_child(Style.label("Achievements  %d of %d" % [unlocked.size(), catalog.achievements.size()], 20, Style.GOLD))
	into.add_child(Style.wrapped("Each one follows a record that only grows: stages won, challenges met, regions mastered, feats, Crucible milestones and the spirits with you. Once unlocked, an achievement stays unlocked.", 14))
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(grid)
	for id in catalog.achievements:
		grid.add_child(_card(catalog.achievements[id], id in unlocked))


static func _card(entry: Dictionary, done: bool) -> Control:
	var color: Color = Style.GOOD if done else Style.MUTED
	var plate := PanelContainer.new()
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.add_theme_stylebox_override("panel", Style.box(Color(Style.PANEL_LIGHT, 0.55 if done else 0.3), Color(color, 0.6), 8, 10))
	var row := Style.hbox(8)
	plate.add_child(row)
	var box := ChallengeCard.Tick.new()
	box.met = done
	box.color = color
	box.custom_minimum_size = Vector2(22, 22)
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(box)
	var info := Style.vbox(0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(Style.label(String(entry.name), 16, Style.GOLD if done else Style.TEXT))
	info.add_child(Style.wrapped(String(entry.text), 13, Style.TEXT if done else Style.MUTED))
	return plate
