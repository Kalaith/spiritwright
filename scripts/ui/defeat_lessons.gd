extends RefCounted
## What a lost battle teaches, read from its event log: who fell first and to
## whom, which enemy did the most harm to the team, and a status that kept
## landing with nothing to wash it off, with the parts that answer it. The
## result screen shows these on a defeat, then points at the scouting report.

## Statuses worth a lesson when they land this often on the team, unanswered.
const STATUS_TIMES: int = 3
const ANSWERS: Dictionary = {
	"burn": "Crawler Treads cannot burn, a Soaked golem cannot catch fire, and a Cleansing Charm washes Burn away.",
	"stun": "Pillar Legs, Crawler Treads and the Colossus Frame cannot be Stunned, and a Cleansing Charm washes it away.",
	"soaked": "A Cleansing Charm washes it off itself and the ally in its lane.",
	"weaken": "A Cleansing Charm washes it off itself and the ally in its lane.",
	"expose": "A Cleansing Charm washes it off itself and the ally in its lane.",
}
const STATUS_NAMES: Dictionary = {"burn": "Burn", "stun": "Stun", "soaked": "Soaked", "weaken": "Weaken", "expose": "Expose"}


## Up to three plain sentences for a defeat (side 0 is the player's).
static func lines(outcome: Dictionary) -> Array[String]:
	var labels: Dictionary = {}
	var sides: Dictionary = {}
	for unit in outcome.units:
		labels[unit.id] = unit.label
		sides[unit.id] = int(unit.side)
	var result: Array[String] = []
	var harm: Dictionary = {}
	var taken: int = 0
	var landed: Dictionary = {}
	var cleansed: bool = false
	var attacker: String = ""
	var last_hit_by: Dictionary = {}
	var first_fall: String = ""
	for event in outcome.events:
		match String(event.type):
			"attack":
				attacker = String(event.unit)
			"damage":
				if sides.get(event.unit, 0) != 0:
					continue
				taken += int(event.amount)
				var source: String = "Burn" if event.cause == "burn" else String(labels.get(attacker, ""))
				if event.cause in ["attack", "splash", "burn"] and not source.is_empty():
					harm[source] = int(harm.get(source, 0)) + int(event.amount)
				last_hit_by[event.unit] = source if event.cause in ["attack", "splash", "burn"] else ""
			"status":
				if sides.get(event.unit, 1) == 0 and ANSWERS.has(String(event.status)):
					landed[event.status] = int(landed.get(event.status, 0)) + 1
			"cleanse":
				if sides.get(event.unit, 1) == 0:
					cleansed = true
			"death":
				if first_fall.is_empty() and sides.get(event.unit, 1) == 0:
					first_fall = String(event.unit)
	if not first_fall.is_empty():
		var by: String = String(last_hit_by.get(first_fall, ""))
		var how: String = "" if by.is_empty() else (" to Burn" if by == "Burn" else " to " + by)
		result.append("%s fell first%s." % [labels[first_fall], how])
	var worst: String = ""
	for source in harm:
		if worst.is_empty() or int(harm[source]) > int(harm[worst]):
			worst = source
	if not worst.is_empty() and taken > 0:
		var share: int = int(round(100.0 * float(harm[worst]) / float(taken)))
		result.append("%s did %d of the %d damage your golems took (%d%%)." % [worst, int(harm[worst]), taken, share])
	if not cleansed:
		var status: String = ""
		for key in landed:
			if int(landed[key]) >= STATUS_TIMES and (status.is_empty() or int(landed[key]) > int(landed[status])):
				status = key
		if not status.is_empty():
			result.append("%s landed on your golems %d times and nothing washed it off. %s" % [STATUS_NAMES[status],
				int(landed[status]), ANSWERS[status]])
	return result
