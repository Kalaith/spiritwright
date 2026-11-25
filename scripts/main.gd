extends Control
## Owns the catalog and the persistent progression and swaps between screens:
## title, region map, golem laboratory, battle playback and results, the
## Codex and the Shifting Crucible. Also owns the player's settings, the
## settings page over any screen, and the background sound of each place.

const Catalog = preload("res://scripts/core/catalog.gd")
const Progression = preload("res://scripts/core/progression.gd")
const BattleSim = preload("res://scripts/sim/battle_sim.gd")
const Style = preload("res://scripts/ui/style.gd")
const TitleScreen = preload("res://scripts/ui/title_screen.gd")
const CampaignScreen = preload("res://scripts/ui/campaign_screen.gd")
const LaboratoryScreen = preload("res://scripts/ui/laboratory_screen.gd")
const BattleView = preload("res://scripts/ui/battle_view.gd")
const ResultScreen = preload("res://scripts/ui/result_screen.gd")
const CodexScreen = preload("res://scripts/ui/codex_screen.gd")
const CrucibleScreen = preload("res://scripts/ui/crucible_screen.gd")
const Crucible = preload("res://scripts/core/crucible.gd")
const ScreenSwitcher = preload("res://addons/hatchery/ui/screen_switcher.gd")
const SettingsHost = preload("res://addons/hatchery/ui/settings_host.gd")
const GameSettings = preload("res://scripts/ui/game_settings.gd")
const Ambience = preload("res://addons/hatchery/audio/ambience.gd")
const AmbienceBeds = preload("res://scripts/ui/ambience_beds.gd")
const GameAudio = preload("res://scripts/ui/game_audio.gd")
const HowToPlay = preload("res://scripts/ui/how_to_play.gd")
const Tips = preload("res://scripts/ui/tips.gd")
const ScreenFit = preload("res://addons/hatchery/settings/screen_fit.gd")
const SignalsClient = preload("res://addons/hatchery/telemetry/signals_client.gd")
const SignalsConfig = preload("res://addons/hatchery/telemetry/signals_config.gd")
const RunReport = preload("res://scripts/core/run_report.gd")
const TeamCode = preload("res://scripts/core/team_code.gd")
const ReplayScreen = preload("res://scripts/ui/replay_screen.gd")
const MILESTONE_POLL_SECONDS: float = 2.0
const Focus = preload("res://addons/hatchery/ui/focus.gd")

var catalog := Catalog.new()
var progression: Progression
## Swaps whole screens and remembers where Back (Esc or gamepad B) goes from each.
var screens: ScreenSwitcher = ScreenSwitcher.new(self) as ScreenSwitcher
## The screen on show.
var screen: Control:
	get:
		return screens.current as Control
var selected_stage: String = ""
var settings: GameSettings
## Anonymous play stats for Hatchery Signals, for the whole launch.
var analytics: SignalsClient
var _milestone_poll: float = MILESTONE_POLL_SECONDS
## The campaign was unfinished when first seen, so finishing it is a real finish.
var _campaign_open: bool = false
var ambience: Ambience
## Sound effects, button clicks and the music of each screen.
var audio: GameAudio
## Opens the settings page over the current screen, and gives focus back on close.
var settings_host: SettingsHost = SettingsHost.new(self) as SettingsHost
## The settings page while it is open.
var settings_page: Control:
	get:
		return settings_host.page


func _ready() -> void:
	ScreenFit.watch(get_tree().root)
	screens.auto_focus = false
	theme = Style.make_theme()
	settings = GameSettings.new(get_tree())
	settings.load_and_apply()
	_start_analytics()
	ambience = Ambience.new()
	ambience.bus = StringName(GameSettings.AMBIENCE_BUS)
	add_child(ambience)
	audio = GameAudio.new()
	add_child(audio)
	if not catalog.load_all():
		var error := Style.wrapped("Spiritwright could not load its data:\n" + "\n".join(catalog.errors), 16, Style.BAD)
		error.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(error)
		return
	progression = Progression.new(catalog)
	show_title()


## Reporting runs for the whole launch; active time counts away from the title with no settings page open.
func _start_analytics() -> void:
	analytics = SignalsClient.new()
	add_child(analytics)
	analytics.is_playing = func() -> bool:
		return is_instance_valid(screen) and not (screen is TitleScreen) and settings_page == null
	# A tools/ script driving the game (a custom SceneTree) never reports.
	var allowed: bool = SignalsConfig.allowed() and get_tree().get_script() == null
	analytics.start("res://data/analytics.json", allowed, bool(settings.store.values.get(SignalsClient.SETTING_KEY, true)), false)
	settings.changed.connect(func(key: String) -> void:
		if key == SignalsClient.SETTING_KEY or key.is_empty():
			analytics.set_enabled(bool(settings.store.values.get(SignalsClient.SETTING_KEY, true))))


## Every few seconds the laboratory's progress becomes once-per-install milestones.
func _process(delta: float) -> void:
	_milestone_poll -= delta
	if _milestone_poll > 0.0 or analytics == null or not analytics.is_enabled():
		return
	_milestone_poll = MILESTONE_POLL_SECONDS
	if progression == null or not is_instance_valid(screen) or screen is TitleScreen:
		_campaign_open = false
		return
	for name in RunReport.milestones(progression):
		analytics.milestone_once(name)
	var done: bool = progression.campaign_complete()
	if done and _campaign_open:
		analytics.game_completed()
	_campaign_open = not done


func _unhandled_input(event: InputEvent) -> void:
	# Start (or F1) opens and closes the settings over any screen.
	if event.is_action_pressed("open_settings"):
		if settings_page != null:
			close_settings()
		else:
			open_settings()
		get_viewport().set_input_as_handled()
		return
	screens.handle_back(event)


## Shows `next` with its Back target, and the background sound of `bed`
## (a battle scene or "workshop"; see ambience_beds.gd).
func _swap(next: Control, back: Callable, bed: String = "workshop") -> void:
	close_settings()
	screens.show(next, back)
	if next.has_signal("settings_requested"):
		next.connect("settings_requested", open_settings)
	ambience.play_bed(bed, AmbienceBeds.layers(bed))
	audio.song(_song_for(next))
	_offer_tips.call_deferred(next)
	_keep_focus.call_deferred(next)


## Keys and gamepads always have something to move from: a screen that did
## not choose its own first control gets its first focusable one.
func _keep_focus(next: Control) -> void:
	if not is_instance_valid(next) or next != screen:
		return
	var owner_now: Control = get_viewport().gui_get_focus_owner()
	if owner_now == null or not next.is_ancestor_of(owner_now):
		Focus.focus_first(next)


## The first-visit tips of the map, the laboratory and the battle, once the
## screen has its size. A battle holds still while its tip is open.
func _offer_tips(next: Control) -> void:
	if not is_instance_valid(next) or next != screen:
		return
	var tip_screen: String = ""
	if next is CampaignScreen:
		tip_screen = "map"
	elif next is LaboratoryScreen:
		tip_screen = "laboratory"
	elif next is BattleView:
		tip_screen = "battle"
	var card: Control = Tips.offer(next, tip_screen, settings)
	if card != null and next is BattleView:
		next.hold(true)
		card.closed.connect(func(): if is_instance_valid(next): next.hold(false))


## The title has its theme, a battle its drums, and every other screen the
## workshop's walking tune.
func _song_for(next: Control) -> String:
	if next is TitleScreen:
		return "title"
	if next is BattleView:
		return "battle"
	if next is HowToPlay:
		return audio.wanted
	return "map"


## How to play, from the title or the map, and back there.
func show_how_to_play(from_title: bool = false) -> void:
	var page := HowToPlay.new()
	page.catalog = catalog
	page.back_text = "Title" if from_title else "Map"
	var back: Callable = show_title if from_title else show_map
	page.back_requested.connect(back)
	_swap(page, back)


func open_settings() -> void:
	var page: Control = settings_host.open(settings.make_page)
	if page == null:
		return
	page.applied.connect(_on_setting_applied)


func close_settings() -> void:
	settings_host.close()


func _on_setting_applied(key: String) -> void:
	if key == "screen_shake" and screen is BattleView:
		screen.shake.enabled = settings.shake_enabled


func show_title(notice: String = "") -> void:
	var title := TitleScreen.new()
	title.has_save = progression.has_save()
	title.notice = notice
	title.continue_requested.connect(_continue)
	title.new_game_requested.connect(_new_game)
	title.help_requested.connect(func(): show_how_to_play(true))
	title.replay_requested.connect(show_replays)
	title.quit_requested.connect(func(): get_tree().quit())
	_swap(title, Callable(), "ruins")


func _continue() -> void:
	if progression.load_game():
		show_map(progression.last_error)
	else:
		show_title(progression.last_error + " Start a new game to continue playing.")


func _new_game() -> void:
	# The old laboratory is kept beside the save as .previous before it is replaced.
	if not progression.storage.keep_previous():
		show_title(progression.storage.last_error)
		return
	progression.new_game()
	selected_stage = ""
	if not progression.save_game():
		push_warning(progression.last_error)
	show_map()


func show_map(_notice: String = "") -> void:
	var map := CampaignScreen.new()
	map.catalog = catalog
	map.progression = progression
	map.selected = selected_stage
	map.laboratory_requested.connect(func(): _laboratory_from(map))
	map.fight_requested.connect(start_battle)
	map.title_requested.connect(show_title)
	map.new_game_plus_requested.connect(_new_game_plus)
	map.codex_requested.connect(func(): _codex_from(map))
	map.help_requested.connect(func():
		selected_stage = map.selected
		show_how_to_play())
	map.crucible_requested.connect(func():
		selected_stage = map.selected
		show_crucible())
	_swap(map, show_title)


func _codex_from(map: Control) -> void:
	selected_stage = map.selected
	show_codex()


func show_codex() -> void:
	var codex := CodexScreen.new()
	codex.catalog = catalog
	codex.progression = progression
	codex.map_requested.connect(show_map)
	codex.stage_requested.connect(func(stage_id: String):
		selected_stage = stage_id
		show_map())
	_swap(codex, show_map)


func _new_game_plus() -> void:
	if not progression.start_new_game_plus():
		return
	selected_stage = ""
	if not progression.save_game():
		push_warning(progression.last_error)
	show_map()


func _laboratory_from(map: Control) -> void:
	selected_stage = map.selected
	show_laboratory()


func show_laboratory(from_crucible: bool = false) -> void:
	var laboratory := LaboratoryScreen.new()
	laboratory.catalog = catalog
	laboratory.progression = progression
	var back: Callable = show_crucible if from_crucible else show_map
	if from_crucible:
		laboratory.back_text = "Crucible"
	else:
		laboratory.stage_id = selected_stage
	laboratory.map_requested.connect(back)
	laboratory.fight_requested.connect(start_battle)
	_swap(laboratory, back)


func show_crucible() -> void:
	if not progression.crucible_open():
		show_map()
		return
	var crucible := CrucibleScreen.new()
	crucible.catalog = catalog
	crucible.progression = progression
	crucible.fight_requested.connect(start_crucible_battle)
	crucible.laboratory_requested.connect(func(): show_laboratory(true))
	crucible.map_requested.connect(show_map)
	crucible.run_begun.connect(func(): analytics.run_started(RunReport.crucible_started(progression)))
	crucible.run_abandoned.connect(func(run: Dictionary):
		analytics.run_ended(RunReport.crucible_ended(progression, run, "abandoned", int(run.get("next", 0)), analytics.run_seconds())))
	_swap(crucible, show_map, "crucible")


## Fights the Crucible run's next encounter: the locked team and every enemy
## at the tier's level, with the step's own seed.
func start_crucible_battle() -> void:
	var run: Dictionary = progression.crucible.run
	if run.is_empty():
		return
	var index: int = int(run.next)
	var entry: Dictionary = catalog.crucible_encounters[run.sequence[index].encounter]
	var outcome: Dictionary = BattleSim.new().run(catalog, Crucible.player_team(catalog, run),
		Crucible.enemy_team(catalog, run.sequence[index], run.tier), Crucible.battle_seed(catalog, run, index))
	var view := BattleView.new()
	view.catalog = catalog
	view.stage = {"id": entry.id, "name": "%s (%d of %d)" % [entry.name, index + 1, run.sequence.size()]}
	view.scene = "crucible"
	view.outcome = outcome
	view.shake.enabled = settings.shake_enabled
	view.sounds = audio
	view.finished.connect(func(): _show_crucible_result(view.stage, outcome))
	_swap(view, func(): _show_crucible_result(view.stage, outcome), "crucible")


func _show_crucible_result(stage: Dictionary, outcome: Dictionary) -> void:
	var result := ResultScreen.new()
	result.catalog = catalog
	result.stage = stage
	result.outcome = outcome
	var before: Dictionary = progression.crucible.run.duplicate(true)
	result.report = progression.apply_crucible(outcome.result)
	if bool(result.report.get("ended", false)):
		var finished: String = "completed" if bool(result.report.complete) else "defeated"
		var reached: int = int(result.report.index) + (1 if bool(result.report.won) else 0)
		analytics.run_ended(RunReport.crucible_ended(progression, before, finished, reached, analytics.run_seconds()))
	result.crucible = true
	result.sounds = audio
	result.scene = "crucible"
	result.back_text = "Crucible"
	var run: Dictionary = progression.crucible.run
	if not run.is_empty():
		result.next_name = catalog.crucible_encounters[run.sequence[int(run.next)].encounter].name
	if not progression.save_game():
		result.save_error = progression.last_error
	result.map_requested.connect(show_crucible)
	result.laboratory_requested.connect(func(): show_laboratory(true))
	result.next_requested.connect(start_crucible_battle)
	_swap(result, show_crucible, "crucible")


func start_battle(stage_id: String) -> void:
	if progression.stage_state(stage_id) == "locked":
		return
	selected_stage = stage_id
	var stage: Dictionary = catalog.stages[stage_id]
	# Taken before the battle is applied, which changes levels and memories.
	var code: String = TeamCode.encode(catalog, progression, stage_id)
	var outcome: Dictionary = BattleSim.new().run(catalog, progression.resolved_team(), progression.enemy_team(stage), int(stage.seed))
	var view := BattleView.new()
	view.catalog = catalog
	view.stage = stage
	view.scene = catalog.region_of(stage_id).id
	view.outcome = outcome
	view.shake.enabled = settings.shake_enabled
	view.sounds = audio
	view.finished.connect(func(): _show_result(stage, outcome, code))
	_swap(view, func(): _show_result(stage, outcome, code), view.scene)


## Watch a replay, from the title: a team code's battle, seen and not applied.
func show_replays(notice: String = "", code: String = "") -> void:
	var page := ReplayScreen.new()
	page.catalog = catalog
	page.notice = notice
	page.code = code
	page.back_requested.connect(show_title)
	page.watch_requested.connect(func(replay: Dictionary) -> void: _watch_replay(replay, page.code))
	_swap(page, show_title)


func _watch_replay(replay: Dictionary, code: String) -> void:
	var stage: Dictionary = catalog.stages[replay.stage]
	var sides: Dictionary = TeamCode.sides(catalog, replay)
	var outcome: Dictionary = BattleSim.new().run(catalog, sides.allies, sides.enemies, sides.seed)
	var view := BattleView.new()
	view.catalog = catalog
	view.stage = stage
	view.scene = catalog.region_of(stage.id).id
	view.outcome = outcome
	view.shake.enabled = settings.shake_enabled
	view.sounds = audio
	var done: String = "Replay of %s: %s." % [stage.name, "the team won" if outcome.result == "win" else "the team fell"]
	view.finished.connect(func(): show_replays(done, code))
	_swap(view, func(): show_replays(done, code), view.scene)


func _show_result(stage: Dictionary, outcome: Dictionary, code: String = "") -> void:
	var report: Dictionary = progression.apply_battle(stage, outcome.result, outcome.units)
	var result := ResultScreen.new()
	result.catalog = catalog
	result.stage = stage
	result.outcome = outcome
	result.report = report
	result.progression_challenges = progression.challenges
	result.team_code = code
	result.sounds = audio
	result.scene = catalog.region_of(stage.id).id
	if not progression.save_game():
		result.save_error = progression.last_error
	result.map_requested.connect(show_map)
	result.laboratory_requested.connect(show_laboratory)
	result.retry_requested.connect(func(): start_battle(stage.id))
	_swap(result, show_map, result.scene)
