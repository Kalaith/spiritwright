extends RefCounted
## Spiritwright's three songs, written as notes and rendered into seamless
## loops on first use (no audio files): a slow, warm title theme, an easy
## walking tune for the map and the workshop screens, and a driving battle
## loop with drums. All in D, so a crossfade between them never clashes.
## Rendering is split into steps (`Render`) so a song can be made a few notes
## per frame without stalling the screen.

const Shapes = preload("res://scripts/ui/sound_shapes.gd")
const Synth = preload("res://addons/hatchery/audio/synth.gd")

const D3: float = 146.83
## Chord roots in semitones over D3, and whether the chord is minor.
const PROGRESSIONS: Dictionary = {
	"title": [[0, true], [-4, false], [3, false], [-2, false]],
	"map": [[3, false], [-2, false], [0, true], [-4, false]],
	"battle": [[0, true], [0, true], [-4, false], [-2, false]],
}
const TEMPO: Dictionary = {"title": 70.0, "map": 92.0, "battle": 128.0}
## Bars per chord; every song is four chords long.
const BARS_PER_CHORD: Dictionary = {"title": 2, "map": 2, "battle": 1}
const SONGS: Array[String] = ["title", "map", "battle"]
## Mix levels of each song on the Music bus.
const LEVELS: Dictionary = {"title": -9.0, "map": -12.0, "battle": -11.0}


## A song being rendered: call `step` until it returns true, then `stream`.
class Render:
	extends RefCounted
	var song: String
	var notes: Array = []
	var out: PackedFloat32Array
	var rng := RandomNumberGenerator.new()
	var stream: AudioStreamWAV = null
	var _next: int = 0
	## How far into the current pad note rendering has got, in samples.
	var _pad_done: int = 0

	func _init(song_name: String, song_notes: Array, seconds: float) -> void:
		song = song_name
		rng.seed = hash("music_" + song)
		out = Shapes.buffer(seconds)
		notes = song_notes

	## Renders up to `count` notes (a long pad counts one note per half
	## second of it); true once the song is finished.
	func step(count: int = 12) -> bool:
		if stream != null:
			return true
		var budget: int = count
		while budget > 0 and _next < notes.size():
			var note: Array = notes[_next]
			budget -= 1
			if String(note[0]) == "pad":
				var chunk: int = int(0.5 * Shapes.RATE)
				Shapes.pad(out, note[1], note[2], note[3], note[4], true, _pad_done, _pad_done + chunk)
				_pad_done += chunk
				if _pad_done < int(float(note[3]) * Shapes.RATE):
					continue
				_pad_done = 0
			else:
				_play(note)
			_next += 1
		if _next >= notes.size():
			stream = Shapes.to_stream(out, 0.7, true)
			notes.clear()
		return stream != null

	func _play(note: Array) -> void:
		var at: float = note[1]
		var hz: float = note[2]
		var seconds: float = note[3]
		var gain: float = note[4]
		match String(note[0]):
			"pluck":
				Shapes.pluck(out, at, hz, seconds, 3.2, gain, true)
			"bass":
				Shapes.sweep(out, at, hz, hz, seconds, 3.0, gain, 0.0, null, [[2.0, 0.25]], true)
			"kick":
				Shapes.sweep(out, at, 120.0, 45.0, 0.3, 12.0, gain, 0.1, rng, [], true)
			"snare":
				Shapes.noise(out, at, rng, 0.22, 0.85, 18.0, gain, 0.002, true)
			"hat":
				Shapes.noise(out, at, rng, 0.06, 0.95, 60.0, gain, 0.001, true)


static var _made: Dictionary = {}


## The finished song, rendering it now if it has not been made yet.
static func song_stream(song: String) -> AudioStreamWAV:
	if not _made.has(song):
		var render: Render = start(song)
		while not render.step(64):
			pass
		_made[song] = render.stream
	return _made[song]


## A render of `song` to step through (see Render).
static func start(song: String) -> Render:
	return Render.new(song, score(song), length(song))


## Seconds in one loop of `song`: four chords.
static func length(song: String) -> float:
	return 60.0 / float(TEMPO[song]) * 4.0 * float(BARS_PER_CHORD[song]) * 4.0


## Every note of `song`: [voice, start seconds, hz, seconds, gain].
static func score(song: String) -> Array:
	var notes: Array = []
	var beat: float = 60.0 / float(TEMPO[song])
	var bars: int = int(BARS_PER_CHORD[song])
	var chord_seconds: float = beat * 4.0 * bars
	var index: int = 0
	for chord in PROGRESSIONS[song]:
		var start: float = chord_seconds * index
		var root: float = Synth.pitch(D3, float(chord[0]))
		var third: float = 3.0 if chord[1] else 4.0
		var tones: Array = [root, Synth.pitch(root, third), Synth.pitch(root, 7.0)]
		for hz in tones:
			notes.append(["pad", start, hz, chord_seconds + beat * 0.5, 0.16 if song == "battle" else 0.22])
		for bar in range(bars):
			_bar(notes, song, start + bar * beat * 4.0, beat, tones, index * bars + bar)
		index += 1
	return notes


## One bar of plucked melody, bass and (in battle) drums over the chord `tones`.
static func _bar(notes: Array, song: String, at: float, beat: float, tones: Array, bar: int) -> void:
	var up: Array = [tones[0] * 2.0, tones[1] * 2.0, tones[2] * 2.0, tones[0] * 4.0]
	match song:
		"title":
			notes.append(["bass", at, tones[0] * 0.5, beat * 3.5, 0.3])
			var shape: Array = [0, 2, 1, 3] if bar % 2 == 0 else [3, 1, 2, 0]
			for i in range(4):
				notes.append(["pluck", at + beat * i, up[shape[i]], beat * 2.5, 0.22])
		"map":
			notes.append(["bass", at, tones[0] * 0.5, beat * 1.8, 0.32])
			notes.append(["bass", at + beat * 2.0, tones[2] * 0.5, beat * 1.8, 0.28])
			var walk: Array = [0, 1, 2, 1, 3, 2, 1, 2] if bar % 2 == 0 else [2, 1, 0, 1, 2, 3, 2, 0]
			for i in range(8):
				if i % 4 != 3:
					notes.append(["pluck", at + beat * 0.5 * i, up[walk[i]], beat * 1.5, 0.18])
		"battle":
			for i in range(8):
				notes.append(["bass", at + beat * 0.5 * i, tones[0] * 0.5, beat * 0.45, 0.34 if i % 2 == 0 else 0.22])
				notes.append(["hat", at + beat * 0.5 * i, 0.0, 0.0, 0.08 if i % 2 == 0 else 0.05])
			for i in [0, 2]:
				notes.append(["kick", at + beat * i, 0.0, 0.0, 0.7])
			notes.append(["kick", at + beat * 3.5, 0.0, 0.0, 0.45])
			for i in [1, 3]:
				notes.append(["snare", at + beat * i, 0.0, 0.0, 0.35])
			var riff: Array = [0, 2, 3, 2] if bar % 2 == 0 else [3, 2, 1, 2]
			for i in range(4):
				notes.append(["pluck", at + beat * i + beat * 0.5, up[riff[i]], beat * 1.2, 0.16])
