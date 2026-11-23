extends RefCounted
## What goes to Hatchery Signals (the toolkit's telemetry/signals_client.gd,
## started in main.gd). Campaign battles are progress, reported as
## once-per-install milestones; each Shifting Crucible attempt is a run.
## Catalogue ids, counts and flags only (the portal rejects free text).
## Pure: same progression, same report.


## Milestones the progression has reached.
static func milestones(progression: RefCounted) -> Array[String]:
	var catalog: RefCounted = progression.catalog
	var names: Array[String] = []
	if progression.team.size() > catalog.campaign.start.team.size():
		names.append("first_golem_built")
	if not progression.cleared.is_empty():
		names.append("first_battle_won")
	if progression.spirits.size() > catalog.campaign.start.spirits.size():
		names.append("first_spirit_recruited")
	for index in range(1, catalog.regions().size()):
		var region: Dictionary = catalog.regions()[index]
		for stage_id in progression.cleared:
			if catalog.region_of(str(stage_id)).id == region.id:
				names.append(region_name(str(region.id)))
				break
	if not progression.crucible.records.is_empty():
		names.append("crucible_entered")
	if progression.campaign_complete():
		names.append("campaign_finished")
	return names


static func region_name(id: String) -> String:
	return "region_%s_reached" % id


## Every milestone name the game can send, for tools/analytics_check.gd.
static func milestone_names(catalog: RefCounted) -> Array[String]:
	var names: Array[String] = ["first_golem_built", "first_battle_won", "first_spirit_recruited", "crucible_entered", "campaign_finished"]
	for index in range(1, catalog.regions().size()):
		names.append(region_name(str(catalog.regions()[index].id)))
	return names


## Sent when a Crucible run begins: its mode, tier, steps and locked team.
static func crucible_started(progression: RefCounted) -> Dictionary:
	var run: Dictionary = progression.crucible.run
	return {
		"mode": str(run.get("mode", "")), "tier": str(run.get("tier", "")), "steps": (run.get("sequence", []) as Array).size(),
		"spirits": spirit_counts(run.get("team", [])), "parts": part_counts(run.get("team", [])),
		"cycle": int(progression.cycle),
	}


## Sent when a Crucible run ends. `report` is the result screen's report
## (CrucibleRecord.apply_result) for a won or lost step; `run` is the run as it
## stood before the result ended it. `outcome` is "completed", "defeated" or
## "abandoned"; `reached` the steps won.
static func crucible_ended(progression: RefCounted, run: Dictionary, outcome: String, reached: int, seconds: int) -> Dictionary:
	var team: Array = run.get("team", [])
	return {
		"mode": str(run.get("mode", "")), "tier": str(run.get("tier", "")), "steps": (run.get("sequence", []) as Array).size(),
		"outcome": outcome, "steps_won": reached, "seconds": maxi(seconds, 0),
		"spirits": spirit_counts(team), "parts": part_counts(team), "cycle": int(progression.cycle),
	}


## {spirit id: golems} in a locked team.
static func spirit_counts(team: Array) -> Dictionary:
	var result: Dictionary = {}
	for loadout in team:
		var id: String = str(loadout.get("spirit", ""))
		result[id] = int(result.get(id, 0)) + 1
	return result


## {part id: uses} across the team's frames, arms, legs, materials and sigils.
static func part_counts(team: Array) -> Dictionary:
	var result: Dictionary = {}
	for loadout in team:
		for kind in ["frame", "arms", "legs", "material", "sigil"]:
			var id: String = str(loadout.get(kind, ""))
			if not id.is_empty():
				result[id] = int(result.get(id, 0)) + 1
	return result
