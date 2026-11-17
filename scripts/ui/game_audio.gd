extends Node
## The game's sound effects and music, apart from the place ambience: owns
## the effects bank and the music player, makes their sounds on a worker
## thread at start (so the title appears at once and plays its theme when it
## is ready), and gives every button in the game a click and every dropdown
## a pick sound without each screen wiring its own.

const SoundBank = preload("res://scripts/ui/sound_bank.gd")
const MusicTracks = preload("res://scripts/ui/music_tracks.gd")
const MusicPlayer = preload("res://addons/hatchery/audio/music_player.gd")

const MUSIC_BUS: String = "Music"

var sounds: SoundBank
var music: MusicPlayer
## The song the current screen wants, played as soon as it is made.
var wanted: String = ""
var _task: int = -1
var _ready_to_play: bool = false
## Songs finished on the worker (the title first, then the rest), copied out
## before the next batch starts so the two threads never share the cache.
var _songs_ready: Dictionary = {}
var _batches: Array = [["title"], ["map", "battle"]]
## Without threads (the web build) the sounds are made a cue or a few notes
## per frame instead, so the title never stalls.
var _threaded: bool = OS.has_feature("threads")
var _render: RefCounted = null


func _ready() -> void:
	sounds = SoundBank.new()
	add_child(sounds)
	music = MusicPlayer.new()
	music.bus = StringName(MUSIC_BUS)
	music.fade_seconds = 1.6
	add_child(music)
	get_tree().node_added.connect(_on_node_added)
	if _threaded:
		_task = WorkerThreadPool.add_task(_make_cues_and.bind(_batches[0]), false, "Spiritwright sounds")


func _process(_delta: float) -> void:
	if not _threaded:
		_make_a_little()
		return
	if _task < 0 or not WorkerThreadPool.is_task_completed(_task):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if not _ready_to_play:
		sounds.register()
		_ready_to_play = true
	for song_name in _batches.pop_front():
		_songs_ready[song_name] = MusicTracks.song_stream(song_name)
	if not _batches.is_empty():
		_task = WorkerThreadPool.add_task(_make_songs.bind(_batches[0]), false, "Spiritwright music")
	if not wanted.is_empty():
		song(wanted)


## One step of making the sounds on the main thread: a cue, else a few
## notes of the next song.
func _make_a_little() -> void:
	if not _ready_to_play:
		if SoundBank.make_next():
			return
		sounds.register()
		_ready_to_play = true
	if _batches.is_empty():
		return
	if _render == null:
		_render = MusicTracks.start(_batches[0][0])
	if not _render.step(2):
		return
	_songs_ready[_batches[0][0]] = _render.stream
	_render = null
	_batches[0].pop_front()
	if _batches[0].is_empty():
		_batches.pop_front()
	if not wanted.is_empty():
		song(wanted)


## Plays `cue` if the sounds are made (false otherwise, or while cooling down).
func cue(cue_name: String, pitch: float = 1.0) -> bool:
	return _ready_to_play and sounds.cue(cue_name, pitch)


## Crossfades to `song_name` ("" fades the music out).
func song(song_name: String) -> void:
	wanted = song_name
	if song_name.is_empty():
		music.stop()
		return
	if not _songs_ready.has(song_name):
		return
	music.play(song_name, _songs_ready[song_name], float(MusicTracks.LEVELS[song_name]))


## Runs on the worker: every cue, then the first songs. Pure synthesis, no nodes.
static func _make_cues_and(songs: Array) -> void:
	SoundBank.streams()
	_make_songs(songs)


static func _make_songs(songs: Array) -> void:
	for song_name in songs:
		MusicTracks.song_stream(song_name)


func _on_node_added(node: Node) -> void:
	if node is OptionButton:
		(node as OptionButton).item_selected.connect(func(_index: int) -> void: cue("select"))
		(node as OptionButton).pressed.connect(func() -> void: cue("click"))
	elif node is BaseButton:
		(node as BaseButton).pressed.connect(func() -> void: cue("click"))


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
