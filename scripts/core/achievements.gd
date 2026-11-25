extends RefCounted
## The achievement catalog (data/achievements.json): each entry names one
## record in the progression (challenges met, regions mastered, feats,
## Crucible milestones, spirits with you, stages won or the New Game+ cycle).
## The progression keeps each one once it is met (refresh_achievements), since
## a New Game+ clears the stages won; a store's achievements (Steam) later are
## only a mapping from these ids.

const Catalog = preload("res://scripts/core/catalog.gd")
const Challenges = preload("res://scripts/core/challenges.gd")
const DataRules = preload("res://addons/hatchery/core/data_rules.gd")

## "when" keys, one per entry:
## stage: a stage id won in this playthrough (or any playthrough before it);
## stages: this many stages won; challenges / extreme_challenges: this many
## met; mastery: a region id mastered; feat: a feat id earned; crucible: a
## Crucible milestone id reached; spirits: this many spirits with you, or
## "all"; cycle: this New Game+ cycle reached.
const KINDS: Array[String] = ["stage", "stages", "challenges", "extreme_challenges", "mastery", "feat", "crucible", "spirits", "cycle"]


static func validate(catalog: Catalog) -> void:
	var entries: Variant = catalog.achievement_data.get("achievements")
	if not entries is Array or entries.is_empty():
		catalog.errors.append("achievements.json needs a list of achievements")
		return
	for entry in entries:
		if not entry is Dictionary or not DataRules.nonempty(entry.get("id")) or not DataRules.nonempty(entry.get("name")) \
				or not DataRules.nonempty(entry.get("text")) or not entry.get("when") is Dictionary:
			catalog.errors.append("Each achievement needs an id, name, text and when")
			continue
		if catalog.achievements.has(entry.id):
			catalog.errors.append("Achievement %s is listed twice" % entry.id)
			continue
		var problem: String = _when_problem(catalog, entry.when)
		if not problem.is_empty():
			catalog.errors.append("Achievement %s: %s" % [entry.id, problem])
			continue
		catalog.achievements[entry.id] = entry


static func _when_problem(catalog: Catalog, when: Dictionary) -> String:
	if when.size() != 1 or not String(when.keys()[0]) in KINDS:
		return "when needs exactly one of " + ", ".join(KINDS)
	var kind: String = when.keys()[0]
	var value: Variant = when[kind]
	match kind:
		"stage":
			return "" if catalog.stages.has(String(value)) else "unknown stage %s" % value
		"mastery":
			var regions: Array = catalog.regions().filter(func(region): return region.id == value and region.has("mastery"))
			return "" if not regions.is_empty() else "no region %s with a mastery" % value
		"feat":
			return "" if catalog.feats.has(String(value)) else "unknown feat %s" % value
		"crucible":
			return "" if catalog.crucible_index.milestones.has(String(value)) else "unknown Crucible milestone %s" % value
		"spirits":
			if value is String:
				return "" if value == "all" else "spirits must be a count or \"all\""
			return "" if DataRules.integer_in(value, 1, catalog.player_spirit_ids.size()) else "spirits count out of range"
		"stages":
			return "" if DataRules.integer_in(value, 1, catalog.stages.size()) else "stages count out of range"
		"challenges":
			return "" if DataRules.integer_in(value, 1, catalog.challenges.size()) else "challenges count out of range"
		"extreme_challenges":
			var extreme: int = catalog.challenges.values().filter(func(c): return c.get("extreme", false)).size()
			return "" if DataRules.integer_in(value, 1, extreme) else "extreme_challenges count out of range"
		"cycle":
			return "" if DataRules.integer_in(value, 1, 1000) else "cycle must be at least 1"
	return ""


## Whether `entry` is unlocked by `progression`'s records.
static func met(catalog: Catalog, progression: RefCounted, entry: Dictionary) -> bool:
	var kind: String = entry.when.keys()[0]
	var value: Variant = entry.when[kind]
	# A New Game+ began only after the finale fell, and every stage before it.
	var past: bool = int(progression.cycle) > 0
	match kind:
		"stage":
			var before_finale: bool = int(catalog.stage_region[value]) <= int(catalog.stage_region[catalog.finale_id])
			return (past and before_finale) or value in progression.cleared
		"stages":
			return past or progression.cleared.size() >= int(value)
		"challenges":
			return progression.challenges.size() >= int(value)
		"extreme_challenges":
			return progression.challenges.filter(func(id): return catalog.challenges[id].get("extreme", false)).size() >= int(value)
		"mastery":
			return catalog.regions().any(func(region): return region.id == value and Challenges.mastered(region, progression.challenges))
		"feat":
			return value in progression.feats
		"crucible":
			return value in progression.crucible.milestones
		"spirits":
			var wanted: int = catalog.player_spirit_ids.size() if value is String else int(value)
			return catalog.player_spirit_ids.filter(func(id): return progression.spirits.has(id)).size() >= wanted
		"cycle":
			return int(progression.cycle) >= int(value)
	return false


## The ids unlocked now, in catalog order.
static func unlocked(catalog: Catalog, progression: RefCounted) -> Array:
	return catalog.achievements.keys().filter(func(id): return met(catalog, progression, catalog.achievements[id]))


## Ids in `after` that were not in `before`: what an action just unlocked.
static func newly(before: Array, after: Array) -> Array:
	return after.filter(func(id): return not id in before)
