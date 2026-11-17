extends "res://tools/checks/check_module.gd"
## The sound of a battle and of the game: every kind of event the simulation
## writes has a sound (or is listed as quiet on purpose), every cue named is
## made, the songs loop, and a fight replayed at 4x is thinned rather than
## piled up.

const BattleSounds = preload("res://scripts/ui/battle_sounds.gd")
const SoundBank = preload("res://scripts/ui/sound_bank.gd")
const MusicTracks = preload("res://scripts/ui/music_tracks.gd")
const BattleView = preload("res://scripts/ui/battle_view.gd")
const Style = preload("res://scripts/ui/style.gd")


func check_every_event_has_a_sound():
	var seen: Dictionary = {}
	var cues: Dictionary = {}
	for outcome in _sample_battles():
		var attack: Dictionary = {}
		for event in outcome.events:
			seen[event.type] = true
			if event.type == "attack":
				attack = event
			_check("%s is a known event kind" % event.type, BattleSounds.EVENT_KINDS.has(event.type))
			var cue: String = BattleSounds.cue_for(event, attack, 40)
			if BattleSounds.EVENT_KINDS.get(event.type, false):
				_check("%s makes a sound" % event.type, not cue.is_empty())
			cues[cue] = true
	cues.erase("")
	for cue in cues:
		_check("cue %s is made" % cue, SoundBank.LEVELS.has(cue))
	for status in Style.STATUS_LABELS:
		var cue: String = BattleSounds.cue_for({"type": "status", "status": status})
		_check("status %s has a cue" % status, SoundBank.LEVELS.has(cue))
	for kind in ["attack", "damage", "death", "status", "trigger", "heal", "ward"]:
		_check("the sample battles show %s" % kind, seen.has(kind))
	return verdict()


func check_sounds_are_made():
	var made: Dictionary = SoundBank.streams()
	for cue in SoundBank.LEVELS:
		var stream: AudioStreamWAV = made.get(cue)
		_check("%s has a sound" % cue, stream != null and stream.data.size() > 400)
		_check("%s plays once" % cue, stream != null and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED)
		_check("%s sits under full level" % cue, float(SoundBank.LEVELS[cue][0]) <= 0.0)
	for song in MusicTracks.SONGS:
		var stream: AudioStreamWAV = MusicTracks.song_stream(song)
		_check("%s loops" % song, stream.loop_mode == AudioStreamWAV.LOOP_FORWARD)
		_check("%s runs its four chords" % song, absf(stream.get_length() - MusicTracks.length(song)) < 0.05)
		_check("%s has a level" % song, MusicTracks.LEVELS.has(song))
	return verdict()


## The biggest battle in the sample replayed at 4x: never more than the gate's
## total at once, and the crowd is thinned rather than queued.
func check_fast_replay_stays_clean():
	var largest: Dictionary = {}
	for outcome in _sample_battles():
		if largest.is_empty() or outcome.events.size() > largest.events.size():
			largest = outcome
	var sounds := BattleSounds.new()
	var beat_real: float = BattleView.BEAT_SECONDS / 4.0
	var started: Array[float] = []
	var attack: Dictionary = {}
	var clock: float = 0.0
	for event in largest.events:
		if event.type == "turn":
			sounds.advance(beat_real)
			clock += beat_real
		if event.type == "attack":
			attack = event
		if sounds.admit(BattleSounds.cue_for(event, attack, 40)):
			started.append(clock)
	var crowd: int = 0
	for at in started:
		crowd = maxi(crowd, started.filter(func(t: float) -> bool: return t >= at and t - at < 0.01).size())
	_check("a crowded moment starts at most %d sounds" % sounds.gate.total, crowd <= sounds.gate.total, str(crowd))
	_check("a fast replay drops some sounds", not sounds.gate.dropped.is_empty())
	_check("a fast replay still sounds", started.size() > 20, str(started.size()))
	return verdict()


## Every stage's enemies against the next stage's: a wide spread of parts,
## traits and statuses.
func _sample_battles() -> Array:
	var progression := _fresh()
	var stages: Array = catalog.stages.values()
	var outcomes: Array = []
	for i in range(stages.size() - 1):
		var a: Array = progression.enemy_team(stages[i])
		var b: Array = progression.enemy_team(stages[i + 1])
		outcomes.append(BattleSim.new().run(catalog, a, b, 5 + i))
	return outcomes
