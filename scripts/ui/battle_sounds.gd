extends RefCounted
## What a battle sounds like. The battle view replays the event log; each
## event kind it can meet is listed in EVENT_KINDS, and `cue_for` names the
## sound of one event (or "" for a deliberately quiet one). A gate on real
## time keeps a fight at 4x from stacking dozens of sounds: each cue starts
## at most a few times a second and only so many cues start at once. Sound
## reads the log and changes nothing in it.

const CueGate = preload("res://addons/hatchery/audio/cue_gate.gd")

## Every event kind the simulation writes, and whether it makes a sound.
## A check fails if the simulation writes one missing here.
const EVENT_KINDS: Dictionary = {
	"turn": false, "attack": true, "damage": true, "death": true, "heal": true, "ward": true,
	"status": true, "status_end": false, "stun_skip": true, "haste": true, "slow": true, "cleanse": true,
	"intercept": true, "resist": true, "chain": false, "trigger": true, "end": false,
}
## The share of a golem's health one blow must take to land as a heavy blow.
const HEAVY_SHARE: float = 0.22
const STATUS_CUES: Dictionary = {"burn": "burn", "soaked": "soaked", "ward": "ward", "stun": "stun"}

var gate: CueGate = _make_gate()


## The cue for `event`; `attack` is the attack event of the beat it belongs
## to (for the kind of blow) and `max_hp` the struck golem's full health.
static func cue_for(event: Dictionary, attack: Dictionary = {}, max_hp: int = 0) -> String:
	match String(event.type):
		"attack":
			if event.get("range", "melee") == "melee":
				return "swing"
			return "cast" if event.get("kind", "physical") == "magical" else "shoot"
		"damage":
			return _damage_cue(event, attack, max_hp)
		"death":
			return "fall"
		"heal":
			return "heal"
		"ward":
			return "ward"
		"status":
			return STATUS_CUES.get(String(event.status), "status")
		"stun_skip":
			return "stun"
		"haste", "slow", "cleanse", "intercept", "resist", "trigger":
			return String(event.type)
	return ""


static func _damage_cue(event: Dictionary, attack: Dictionary, max_hp: int) -> String:
	match String(event.cause):
		"burn":
			return "burn"
		"chain":
			return "chain"
		"attack", "splash", "effect":
			if max_hp > 0 and float(event.amount) >= HEAVY_SHARE * float(max_hp) and event.cause == "attack":
				return "heavy"
			return "hit_magical" if attack.get("kind", "physical") == "magical" and event.cause != "effect" else "hit_physical"
	return "hit_physical"


## Real seconds passed (not battle time, so a faster replay is gated harder).
func advance(seconds: float) -> void:
	gate.advance(seconds)


## True when `cue` may start now.
func admit(cue: String) -> bool:
	return not cue.is_empty() and gate.admit(cue)


static func _make_gate() -> CueGate:
	var made := CueGate.new()
	made.cue_window = 0.25
	made.per_cue = 2
	made.total_window = 0.12
	made.total = 3
	# A fall or a sting always gets through a crowded moment.
	made.caps = {"fall": 4}
	return made
