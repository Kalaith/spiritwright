extends RefCounted
## One optional challenge as a card: a tick box, its name and rule, and what
## it brings as small reward tiles. Shared by the map's scouting report and
## the Codex's challenge list.

const Style = preload("res://scripts/ui/style.gd")
const GolemArt = preload("res://scripts/ui/golem_art.gd")
const RewardTile = preload("res://scripts/ui/reward_tile.gd")
const CodexText = preload("res://scripts/ui/codex_text.gd")


## `stage_id` gives the rewards their tier colour: the stage's region, one step
## up for an extreme challenge.
static func make(catalog: RefCounted, progression: RefCounted, entry: Dictionary, stage_id: String) -> Control:
	var met: bool = entry.id in progression.challenges
	var color: Color = CodexText.challenge_color(entry, met)
	var row := Style.hbox(8)
	row.tooltip_text = "Optional: any win counts for the stage. Met once, a challenge stays met."
	var box := Tick.new()
	box.met = met
	box.color = color
	box.custom_minimum_size = Vector2(22, 22)
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(box)
	var info := Style.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var words := Style.vbox(0)
	if met:
		words.modulate = Color(1, 1, 1, 0.7)
	info.add_child(words)
	var name: String = String(entry.name) + ("  (extreme)" if entry.get("extreme", false) else "")
	words.add_child(Style.label(name, 15, color))
	words.add_child(Style.wrapped(String(entry.text), 13, Style.TEXT if not met else Style.MUTED))
	var rewards: Dictionary = entry.get("rewards", {})
	if rewards.is_empty():
		return row
	var tier: int = int(catalog.stage_region.get(stage_id, 0)) + (1 if entry.get("extreme", false) else 0)
	var base_look: Dictionary = {}
	if not progression.team.is_empty():
		base_look = GolemArt.look_for(catalog, progression.team[0], Style.ALLY)
	var tiles := HFlowContainer.new()
	tiles.add_theme_constant_override("h_separation", 6)
	tiles.add_theme_constant_override("v_separation", 6)
	info.add_child(tiles)
	for kind in rewards:
		for id in rewards[kind]:
			tiles.add_child(RewardTile.small(catalog, kind, id, tier, base_look, met))
	return row


## A drawn tick box: empty, or ticked in its colour once the challenge is met.
class Tick extends Control:
	var met: bool = false
	var color: Color = Color.WHITE

	func _draw() -> void:
		var rect := Rect2(Vector2(2, 3), Vector2(17, 17))
		draw_rect(rect, Color(0, 0, 0, 0.35))
		draw_rect(rect, color if met else Color(color, 0.7), false, 2.0)
		if met:
			draw_polyline(PackedVector2Array([Vector2(6, 11), Vector2(9, 15), Vector2(16, 7)]), color, 2.5, true)
