extends "res://addons/hatchery/audio/cue_bank.gd"
## Every sound effect in Spiritwright, synthesised once from fixed seeds (no
## audio files) and played by name on the Effects bus: blows by attack kind,
## heavy blows and falls, each status landing, traits and sigils firing,
## heals, the victory and defeat stings, button clicks and the rewards on the
## result screen. Each cue has its own level and a cooldown, so a burst of
## events at 4x speed thins out instead of piling up.

const Shapes = preload("res://scripts/ui/sound_shapes.gd")

const BUS: String = "Effects"
## cue -> [decibels, cooldown seconds]. `build` makes one stream for each.
const LEVELS: Dictionary = {
	"swing": [-15.0, 0.06], "shoot": [-14.0, 0.06], "cast": [-16.0, 0.06],
	"hit_physical": [-8.0, 0.05], "hit_magical": [-10.0, 0.05], "heavy": [-5.0, 0.12],
	"fall": [-4.0, 0.2], "burn": [-13.0, 0.08], "soaked": [-12.0, 0.08], "ward": [-14.0, 0.08],
	"stun": [-11.0, 0.1], "status": [-15.0, 0.08], "trigger": [-15.0, 0.08], "heal": [-13.0, 0.08],
	"chain": [-12.0, 0.08], "resist": [-14.0, 0.08], "intercept": [-10.0, 0.1], "haste": [-15.0, 0.1],
	"slow": [-15.0, 0.1], "cleanse": [-14.0, 0.1], "victory": [-5.0, 1.0], "defeat": [-5.0, 1.0],
	"click": [-14.0, 0.04], "select": [-13.0, 0.04], "unlock": [-7.0, 0.3], "join": [-6.0, 0.5],
	"awaken": [-5.0, 0.5],
}

static var _streams: Dictionary = {}


func _init() -> void:
	bus = StringName(BUS)
	voices = 10


## Adds every cue to the bank; call once `streams` has been made (it is slow,
## so the game makes it on a worker thread first).
func register() -> void:
	var made: Dictionary = streams()
	for cue_name in LEVELS:
		add(cue_name, made[cue_name], float(LEVELS[cue_name][0]), float(LEVELS[cue_name][1]))


## Every cue's stream, made the first time it is asked for and kept.
static func streams() -> Dictionary:
	while make_next():
		pass
	return _streams


## Makes one cue not yet made; false once every cue exists (so a build
## without threads can spread the work over frames).
static func make_next() -> bool:
	for cue_name in LEVELS:
		if not _streams.has(cue_name):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(cue_name)
			_streams[cue_name] = build(cue_name, rng)
			return true
	return false


static func build(cue_name: String, rng: RandomNumberGenerator) -> AudioStreamWAV:
	match cue_name:
		"swing", "shoot", "cast", "hit_physical", "hit_magical", "heavy", "fall", "chain", "intercept", "resist":
			return _combat(cue_name, rng)
		"burn", "soaked", "ward", "stun", "status", "trigger", "heal", "haste", "slow", "cleanse":
			return _status(cue_name, rng)
	return _interface(cue_name, rng)


## Attacks and the blows that land.
static func _combat(cue_name: String, rng: RandomNumberGenerator) -> AudioStreamWAV:
	var out: PackedFloat32Array
	match cue_name:
		"swing":
			out = Shapes.buffer(0.22)
			Shapes.noise(out, 0.0, rng, 0.22, 0.25, 14.0, 1.0, 0.08)
		"shoot":
			out = Shapes.buffer(0.3)
			Shapes.pluck(out, 0.0, 196.0, 0.3, 14.0, 0.9)
			Shapes.noise(out, 0.0, rng, 0.05, 0.9, 60.0, 0.4)
		"cast":
			out = Shapes.buffer(0.35)
			Shapes.sweep(out, 0.0, 440.0, 990.0, 0.35, 7.0, 0.7, 0.0, null, [[2.0, 0.2], [3.01, 0.1]])
		"hit_physical":
			out = Shapes.buffer(0.25)
			Shapes.sweep(out, 0.0, 170.0, 55.0, 0.25, 16.0, 1.0, 0.45, rng)
		"hit_magical":
			out = Shapes.buffer(0.3)
			Shapes.sweep(out, 0.0, 1100.0, 420.0, 0.3, 12.0, 0.8, 0.15, rng, [[1.5, 0.3]])
		"heavy":
			out = Shapes.buffer(0.6)
			Shapes.sweep(out, 0.0, 120.0, 38.0, 0.6, 6.0, 1.0, 0.4, rng)
			Shapes.noise(out, 0.0, rng, 0.4, 0.08, 9.0, 0.8)
		"fall":
			out = Shapes.buffer(1.1)
			Shapes.noise(out, 0.0, rng, 1.1, 0.04, 3.2, 1.0, 0.05)
			Shapes.sweep(out, 0.0, 90.0, 28.0, 0.9, 4.0, 0.8)
			for i in range(5):
				Shapes.sweep(out, 0.12 + 0.13 * i + rng.randf() * 0.05, 260.0, 120.0, 0.08, 40.0, 0.35, 0.6, rng)
		"chain":
			out = Shapes.buffer(0.22)
			Shapes.noise(out, 0.0, rng, 0.22, 0.95, 14.0, 0.8)
			Shapes.sweep(out, 0.0, 1600.0, 900.0, 0.18, 18.0, 0.4)
		"intercept":
			out = Shapes.buffer(0.5)
			Shapes.sweep(out, 0.0, 410.0, 400.0, 0.5, 8.0, 0.8, 0.08, rng, [[2.46, 0.5], [3.98, 0.25]])
		_:
			out = Shapes.buffer(0.12)
			Shapes.sweep(out, 0.0, 300.0, 240.0, 0.12, 30.0, 0.8, 0.3, rng)
	return Shapes.to_stream(out, 0.8)


## Statuses landing, traits and sigils firing, and mending.
static func _status(cue_name: String, rng: RandomNumberGenerator) -> AudioStreamWAV:
	var out: PackedFloat32Array
	match cue_name:
		"burn":
			out = Shapes.buffer(0.45)
			Shapes.noise(out, 0.0, rng, 0.45, 0.9, 7.0, 0.9, 0.03)
			Shapes.sweep(out, 0.0, 180.0, 120.0, 0.3, 10.0, 0.4, 0.5, rng)
		"soaked":
			out = Shapes.buffer(0.4)
			Shapes.sweep(out, 0.0, 280.0, 820.0, 0.12, 22.0, 0.8)
			Shapes.sweep(out, 0.08, 340.0, 900.0, 0.12, 24.0, 0.6)
			Shapes.noise(out, 0.0, rng, 0.35, 0.7, 10.0, 0.4)
		"ward":
			out = Shapes.buffer(0.8)
			for i in range(3):
				Shapes.pluck(out, 0.05 * i, [660.0, 990.0, 1320.0][i], 0.8, 4.5, 0.5)
		"stun":
			out = Shapes.buffer(0.6)
			Shapes.sweep(out, 0.0, 880.0, 860.0, 0.6, 6.0, 0.6, 0.0, null, [[1.414, 0.5], [2.71, 0.2]])
		"trigger":
			out = Shapes.buffer(0.5)
			Shapes.pluck(out, 0.0, 1046.5, 0.5, 6.0, 0.6)
			Shapes.pluck(out, 0.06, 1568.0, 0.45, 7.0, 0.4)
		"heal":
			out = Shapes.buffer(0.7)
			for i in range(3):
				Shapes.pluck(out, 0.07 * i, [523.25, 659.25, 783.99][i], 0.6, 5.0, 0.5)
		"haste":
			out = Shapes.buffer(0.3)
			Shapes.sweep(out, 0.0, 300.0, 900.0, 0.3, 8.0, 0.6, 0.3, rng)
		"slow":
			out = Shapes.buffer(0.4)
			Shapes.sweep(out, 0.0, 600.0, 180.0, 0.4, 6.0, 0.6, 0.2, rng)
		"cleanse":
			out = Shapes.buffer(0.7)
			for i in range(3):
				Shapes.pluck(out, 0.06 * i, [1318.5, 1046.5, 880.0][i], 0.6, 5.5, 0.45)
		_:
			out = Shapes.buffer(0.25)
			Shapes.sweep(out, 0.0, 520.0, 400.0, 0.25, 12.0, 0.7, 0.0, null, [[2.0, 0.2]])
	return Shapes.to_stream(out, 0.75)


## Stings, menus and rewards.
static func _interface(cue_name: String, _rng: RandomNumberGenerator) -> AudioStreamWAV:
	var out: PackedFloat32Array
	match cue_name:
		"victory":
			out = Shapes.buffer(2.4)
			var rise: Array = [392.0, 523.25, 659.25, 783.99, 1046.5]
			for i in range(rise.size()):
				Shapes.pluck(out, 0.11 * i, rise[i], 2.0, 2.2, 0.55)
			Shapes.pad(out, 0.5, 261.63, 1.8, 0.35)
			Shapes.pad(out, 0.5, 392.0, 1.8, 0.25)
		"defeat":
			out = Shapes.buffer(2.6)
			var fall: Array = [440.0, 349.23, 293.66, 220.0]
			for i in range(fall.size()):
				Shapes.pluck(out, 0.28 * i, fall[i], 1.8, 2.0, 0.55)
			Shapes.pad(out, 0.8, 146.83, 1.8, 0.35)
		"click":
			out = Shapes.buffer(0.05)
			Shapes.sweep(out, 0.0, 1900.0, 1500.0, 0.05, 70.0, 0.8)
		"select":
			out = Shapes.buffer(0.16)
			Shapes.sweep(out, 0.0, 1200.0, 1200.0, 0.07, 40.0, 0.6)
			Shapes.sweep(out, 0.06, 1600.0, 1600.0, 0.08, 40.0, 0.6)
		"unlock":
			out = Shapes.buffer(1.3)
			var notes: Array = [1046.5, 1318.5, 1568.0, 2093.0]
			for i in range(notes.size()):
				Shapes.pluck(out, 0.08 * i, notes[i], 1.1, 3.5, 0.45)
		"join":
			out = Shapes.buffer(1.8)
			for hz in [261.63, 329.63, 392.0]:
				Shapes.pad(out, 0.0, hz, 1.8, 0.35)
			Shapes.pluck(out, 0.3, 783.99, 1.4, 2.5, 0.4)
		_:
			out = Shapes.buffer(2.8)
			for i in range(4):
				Shapes.pad(out, 0.12 * i, [196.0, 293.66, 392.0, 587.33][i], 2.6 - 0.12 * i, 0.3)
			for i in range(6):
				Shapes.pluck(out, 0.6 + 0.09 * i, Shapes.Synth.pitch(783.99, [0, 4, 7, 12, 16, 19][i]), 1.6, 2.6, 0.35)
	return Shapes.to_stream(out, 0.8)
