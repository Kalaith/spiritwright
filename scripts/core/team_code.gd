extends RefCounted
## A team code: one campaign battle as a short ASCII string to share. It holds
## the stage, the New Game+ cycle and each golem as it fought (spirit, parts,
## cell, level and what the spirit remembered of its last battle), so the
## deterministic sim replays the very same battle from the stage's seed. A
## replay is watched only: it gives nothing and changes nothing.
##   "SW1." + base64url(check + deflate(JSON [1, stage, cycle, [golem, ...]]))
## where check is the first CHECK_BYTES of the deflated bytes' SHA-256, so a
## damaged or foreign code is refused before it is inflated.
## with each golem [spirit, frame, arms, legs, material, sigil, finish, row,
## lane, level, last_frame, last_build, [last_allies], battles in this frame]
## (the last for the frame's resonance).

const Catalog = preload("res://scripts/core/catalog.gd")
const Builds = preload("res://scripts/core/builds.gd")

const PREFIX: String = "SW1."
const VERSION: int = 1
## The most a code may inflate to; a real one is well under a kilobyte.
const MAX_BYTES: int = 16384
const CHECK_BYTES: int = 4


## The code for the battle `progression`'s team would fight at `stage_id` now.
## Take it before the battle is applied: a win changes levels and memories.
static func encode(catalog: Catalog, progression: RefCounted, stage_id: String) -> String:
	var golems: Array = []
	for loadout in progression.team:
		var entry: Dictionary = progression.spirits[loadout.spirit]
		golems.append([loadout.spirit, loadout.frame, loadout.arms, loadout.legs, loadout.material,
			String(loadout.get("sigil", "")), String(loadout.get("finish", "")), loadout.row, int(loadout.lane),
			int(entry.level), String(entry.last_frame), String(entry.last_build), Array(entry.last_allies),
			int(entry.worn.get(loadout.frame, 0))])
	return pack([VERSION, stage_id, int(progression.cycle), golems])


## The code for a raw payload (see the format above).
static func pack(payload: Array) -> String:
	var packed: PackedByteArray = JSON.stringify(payload).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE)
	var bytes: PackedByteArray = _check(packed) + packed
	return PREFIX + Marshalls.raw_to_base64(bytes).replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")


static func _check(packed: PackedByteArray) -> PackedByteArray:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(packed)
	return hashing.finish().slice(0, CHECK_BYTES)


## The replay a code names: {"stage", "cycle", "team": [loadout + "level" and
## "history"]}, or {} when the code is not a valid one for this catalog.
static func decode(catalog: Catalog, code: String) -> Dictionary:
	var body: String = code.strip_edges()
	if not body.begins_with(PREFIX):
		return {}
	body = body.substr(PREFIX.length())
	# Only base64url, and no length base64 cannot have: refused quietly.
	var allowed := RegEx.create_from_string("^[A-Za-z0-9_-]+$")
	if body.length() % 4 == 1 or allowed.search(body) == null:
		return {}
	body = body.replace("-", "+").replace("_", "/")
	while body.length() % 4 != 0:
		body += "="
	var bytes: PackedByteArray = Marshalls.base64_to_raw(body)
	if bytes.size() <= CHECK_BYTES:
		return {}
	var packed: PackedByteArray = bytes.slice(CHECK_BYTES)
	if bytes.slice(0, CHECK_BYTES) != _check(packed):
		return {}
	var raw: PackedByteArray = packed.decompress_dynamic(MAX_BYTES, FileAccess.COMPRESSION_DEFLATE)
	if raw.is_empty():
		return {}
	var data: Variant = JSON.parse_string(raw.get_string_from_utf8())
	if not data is Array or data.size() != 4 or int(data[0]) != VERSION or not catalog.stages.has(String(data[1])):
		return {}
	if not data[2] is float or int(data[2]) < 0 or int(data[2]) > 1000 or not data[3] is Array:
		return {}
	var team: Array = []
	for golem in data[3]:
		var loadout: Dictionary = _loadout(catalog, golem)
		if loadout.is_empty():
			return {}
		team.append(loadout)
	if team.is_empty() or team.size() > int(catalog.num("team_size")) or not Catalog.distinct_cells(team):
		return {}
	var spirits: Array = team.map(func(l): return l.spirit)
	if spirits.size() != _distinct(spirits).size():
		return {}
	for loadout in team:
		loadout.history["allies"] = spirits.filter(func(id): return id != loadout.spirit)
	return {"stage": String(data[1]), "cycle": int(data[2]), "team": team}


static func _loadout(catalog: Catalog, golem: Variant) -> Dictionary:
	if not golem is Array or golem.size() != 14 or not golem[12] is Array:
		return {}
	for index in [0, 1, 2, 3, 4, 5, 6, 7, 10, 11]:
		if not golem[index] is String:
			return {}
	if not golem[8] is float or not golem[9] is float or not golem[13] is float or int(golem[13]) < 0:
		return {}
	var loadout: Dictionary = {"spirit": golem[0], "frame": golem[1], "arms": golem[2], "legs": golem[3],
		"material": golem[4], "sigil": golem[5], "finish": golem[6], "row": golem[7], "lane": int(golem[8])}
	if not loadout.spirit in catalog.player_spirit_ids:
		return {}
	for kind in Catalog.LOADOUT_KEYS:
		if catalog.part(kind, loadout[Catalog.LOADOUT_KEYS[kind]]).is_empty():
			return {}
	if loadout.sigil != "" and catalog.part("sigils", loadout.sigil).is_empty():
		return {}
	if loadout.finish != "" and not catalog.crucible_index.finishes.has(loadout.finish):
		return {}
	if not loadout.row in Catalog.ROWS or not Catalog.valid_lane(loadout.lane):
		return {}
	var level: int = int(golem[9])
	if level < 1 or level > int(catalog.num("level_cap")):
		return {}
	var last_frame: String = golem[10]
	if last_frame != "" and catalog.part("frames", last_frame).is_empty():
		return {}
	if golem[11].length() > 200 or golem[12].any(func(id): return not id is String or not id in catalog.player_spirit_ids):
		return {}
	loadout["level"] = level
	loadout["history"] = {"last_frame": last_frame, "last_build": golem[11], "last_allies": golem[12].duplicate(),
		"worn": {loadout.frame: int(golem[13])}}
	return loadout


static func _distinct(values: Array) -> Array:
	var seen: Array = []
	for value in values:
		if not value in seen:
			seen.append(value)
	return seen


## A wild spirit's level at `cycle`: each New Game+ cycle adds
## new_game_plus.level_step to the level the stage lists, up to level_cap.
static func enemy_level(catalog: Catalog, listed: int, cycle: int) -> int:
	return min(int(catalog.num("level_cap")), listed + cycle * int(catalog.num("new_game_plus.level_step")))


## The two sides of a decoded replay, resolved for the sim, and the stage's seed.
static func sides(catalog: Catalog, replay: Dictionary) -> Dictionary:
	var stage: Dictionary = catalog.stages[replay.stage]
	var allies: Array = replay.team.map(func(l): return Builds.resolve(catalog, l, int(l.level), l.history))
	var enemies: Array = stage.enemies.map(func(enemy): return Builds.resolve(catalog, enemy,
		enemy_level(catalog, int(enemy.level), int(replay.cycle)), {}, true))
	return {"allies": allies, "enemies": enemies, "seed": int(stage.seed)}
