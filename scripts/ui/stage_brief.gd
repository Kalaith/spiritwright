extends RefCounted
## The map's scouting report for one stage, in sections read top to bottom:
## the place, the enemy team, what a win brings, and the optional challenges.
## The team and Fight! stay pinned below it (campaign_screen.gd).

const Style = preload("res://scripts/ui/style.gd")
const EnemyCard = preload("res://scripts/ui/enemy_card.gd")
const GolemArt = preload("res://scripts/ui/golem_art.gd")
const RewardTile = preload("res://scripts/ui/reward_tile.gd")
const CodexText = preload("res://scripts/ui/codex_text.gd")


static func build(into: Control, catalog: RefCounted, progression: RefCounted, stage_id: String) -> void:
	var stage: Dictionary = catalog.stages[stage_id]
	var state: String = progression.stage_state(stage_id)
	_location(into, catalog, progression, stage, state)
	var enemies: Array = progression.enemy_team(stage)
	var foes: VBoxContainer = Style.section(into, "Enemy team", "%d golem%s" % [enemies.size(), "" if enemies.size() == 1 else "s"])
	for golem in enemies:
		foes.add_child(EnemyCard.compact(catalog, golem))
	_rewards(into, catalog, progression, stage, state)
	_challenges(into, catalog, progression, stage)


static func _location(into: Control, catalog: RefCounted, progression: RefCounted, stage: Dictionary, state: String) -> void:
	var column := Style.vbox(6)
	into.add_child(column)
	column.add_child(Style.label(stage.name, 26, Style.GOLD))
	var badges := Style.hbox(6)
	column.add_child(badges)
	badges.add_child(_badge(catalog.region_of(stage.id).name, Style.MUTED))
	badges.add_child(_badge("Enemies Lv %d" % progression.stage_level(stage), Style.TEXT))
	if stage.get("boss", false):
		badges.add_child(_badge("BOSS", Style.BAD))
	if state == "cleared":
		badges.add_child(_badge("CLEARED", Style.GOOD))
	column.add_child(Style.wrapped(stage.text, 15, Style.TEXT))


## A small rounded tag in its colour.
static func _badge(text: String, color: Color) -> Control:
	var plate := PanelContainer.new()
	var face: StyleBoxFlat = Style.box(Color(color, 0.12), Color(color, 0.55), 10, 8)
	face.content_margin_top = 1
	face.content_margin_bottom = 1
	plate.add_theme_stylebox_override("panel", face)
	plate.add_child(Style.label(text, 12, color))
	return plate


static func _rewards(into: Control, catalog: RefCounted, progression: RefCounted, stage: Dictionary, state: String) -> void:
	var level: int = progression.stage_level(stage)
	var cleared: bool = state == "cleared"
	var xp: int = progression.stage_xp(stage, level, catalog.num("xp.repeat_win" if cleared else "xp.first_clear"))
	var title: String = "Replay rewards" if cleared else "First-clear rewards"
	var column: VBoxContainer = Style.section(into, title, "+%d XP each" % xp, Style.GOOD)
	var note: Label = column.get_child(0).get_child(1)
	note.mouse_filter = Control.MOUSE_FILTER_STOP
	note.tooltip_text = "%d XP for each Lv %d spirit that fights; lower-level spirits earn more, higher-level less." % [xp, level]
	var tier: int = int(catalog.stage_region.get(stage.id, 0)) + (1 if stage.get("boss", false) else 0)
	var base_look: Dictionary = {}
	if not progression.team.is_empty():
		base_look = GolemArt.look_for(catalog, progression.team[0], Style.ALLY)
	var fresh: Array = new_rewards(catalog, progression, stage)
	for reward in fresh:
		column.add_child(RewardTile.make(catalog, reward[0], reward[1], tier, base_look))
	# What this stage gave before: shown, greyed, so a replay still says what it was for.
	for kind in stage.get("rewards", {}):
		if kind == "cores":
			continue
		for id in stage.rewards[kind]:
			if not fresh.has([kind, id]):
				column.add_child(RewardTile.make(catalog, kind, id, tier, base_look, true))
	if fresh.is_empty() and not cleared:
		column.add_child(Style.wrapped("No new parts or spirits wait here: this fight is for experience.", 13))
	elif cleared:
		column.add_child(Style.wrapped("A replay is for experience: XP for every spirit that fights.", 13))


static func _challenges(into: Control, catalog: RefCounted, progression: RefCounted, stage: Dictionary) -> void:
	var entries: Array = stage.get("challenges", [])
	if entries.is_empty():
		return
	var done: int = entries.filter(func(c): return c.id in progression.challenges).size()
	var column: VBoxContainer = Style.section(into, "Optional challenges", "%d / %d" % [done, entries.size()],
		Style.GOOD if done == entries.size() else Style.MUTED)
	for entry in entries:
		column.add_child(_challenge_card(catalog, entry, entry.id in progression.challenges))


## One objective: a tick box, its name and rule, and what it brings.
static func _challenge_card(catalog: RefCounted, entry: Dictionary, met: bool) -> Control:
	var color: Color = CodexText.challenge_color(entry, met)
	var row := Style.hbox(8)
	row.tooltip_text = "Optional: any win counts for the stage. Met once, a challenge stays met."
	if met:
		row.modulate = Color(1, 1, 1, 0.7)
	var box := _Tick.new()
	box.met = met
	box.color = color
	box.custom_minimum_size = Vector2(22, 22)
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(box)
	var info := Style.vbox(0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var name: String = String(entry.name) + ("  (extreme)" if entry.get("extreme", false) else "")
	info.add_child(Style.label(name, 15, color))
	info.add_child(Style.wrapped(String(entry.text), 13, Style.TEXT if not met else Style.MUTED))
	var reward: String = CodexText.reward_line(catalog, entry)
	if not reward.is_empty():
		info.add_child(Style.wrapped(reward, 12, Style.MUTED if met else Style.GOLD))
	return row


## [kind, id] pairs a first clear would still give: in New Game+ most parts and
## spirits are already owned, and cores only fill empty cradles.
static func new_rewards(catalog: RefCounted, progression: RefCounted, stage: Dictionary) -> Array:
	var rewards: Array = []
	for kind in stage.get("rewards", {}):
		if kind == "cores":
			var room: int = int(catalog.num("team_size")) - progression.team.size() - progression.cores
			if room > 0:
				rewards.append([kind, str(min(room, int(stage.rewards.cores)))])
			continue
		for id in stage.rewards[kind]:
			var owned: bool = progression.spirits.has(id) if kind == "spirits" else id in progression.unlocks[kind]
			if not owned:
				rewards.append([kind, id])
	return rewards


## A drawn tick box: empty, or green and ticked once the challenge is met.
class _Tick extends Control:
	var met: bool = false
	var color: Color = Color.WHITE

	func _draw() -> void:
		var rect := Rect2(Vector2(2, 3), Vector2(17, 17))
		draw_rect(rect, Color(0, 0, 0, 0.35))
		draw_rect(rect, color if met else Color(color, 0.7), false, 2.0)
		if met:
			draw_polyline(PackedVector2Array([Vector2(6, 11), Vector2(9, 15), Vector2(16, 7)]), color, 2.5, true)
