extends "res://addons/hatchery/testing/capture_runner.gd"
## Drives the real game through every screen once and saves a PNG of each,
## using a throwaway save file, on the toolkit's capture runner. Battles are
## only shown long enough to be on screen; the replay is skipped to its
## result. Needs a rendering window (not --headless), runs in under a minute:
##   godot --path . --audio-driver Dummy --script res://tools/capture.gd [-- --size=1600x900]
## The tour runs at the game's 1920x1080 unless --size asks for another
## window; 12_deck_map is always the Steam Deck's 1280x800. The map alone at
## two sizes and a live resize is tools/capture_map.gd.
## Shots go to docs/verification/ (the toolkit's capture runner).

const Expect = preload("res://addons/hatchery/testing/expect.gd")
const GameSettings = preload("res://scripts/ui/game_settings.gd")

var main: Control


func tour() -> void:
	var tour_size: Vector2i = requested_size if requested_size.x > 0 else Vector2i(1920, 1080)
	main = await open_scene("res://scenes/main.tscn")
	main.progression.save_path = Expect.scratch_path("capture_save.json")
	# The tour never touches the player's settings file, and plays silently at
	# the default size whatever the player chose.
	main.settings.store.save_enabled = false
	main.settings.store.values = GameSettings.DEFAULTS.duplicate(true)
	main.settings.store.values.muted = true
	main.settings.store.values.show_tips = false
	# Before any size is set: the player's own full screen setting is undone
	# here, and leaving full screen falls back to the restore size.
	main.settings.apply_all()
	await frames(4)
	root.size = tour_size
	main.show_title()
	await frames(10)
	await shot("01_title")
	# A new game's laboratory: one golem and a cradle, on a wide screen.
	main._new_game()
	main.show_laboratory()
	await frames(10)
	await shot("13_laboratory_new")
	# A run a few stages in: three golems, so the map and laboratory have content.
	main._new_game()
	for id in ["ruins_gate", "ruins_court"]:
		main.progression.apply_battle(main.catalog.stages[id], "win")
	while main.progression.build_golem():
		pass
	# Pyra has fought five battles in her frame: her card shows the resonance.
	main.progression.spirits["pyra"].worn[main.progression.team[0].frame] = int(main.catalog.num("resonance.battles"))
	main.selected_stage = "ruins_stair"
	main.show_map()
	await seconds(0.8)
	await shot("02_map")
	main.show_laboratory()
	await frames(10)
	await shot("03_laboratory")
	main.start_battle("ruins_stair")
	main.screen._leave_in = INF
	await seconds(1.2)
	await shot("04_battle")
	main.screen._skip()
	main.screen.finished.emit()
	await frames(10)
	await shot("05_result")
	main.show_replays("", main.TeamCode.encode(main.catalog, main.progression, "ruins_stair"))
	await frames(10)
	await shot("15_replay")
	# Watched to its end, it comes back here saying how it went.
	main.screen._watch()
	main.screen._leave_in = INF
	await seconds(0.5)
	main.screen._skip()
	main.screen.finished.emit()
	await frames(10)
	await shot("16_replay_done")
	await _late_game()
	main.open_settings()
	await frames(10)
	await shot("09_settings")
	main.close_settings()
	main.show_how_to_play()
	await frames(10)
	await shot("10_how_to_play")
	main.settings.store.values.show_tips = true
	main.settings.store.values.tips_seen = ""
	main.selected_stage = "ruins_gate"
	main.show_map()
	await seconds(0.8)
	await shot("11_tip_map")
	main.settings.store.values.show_tips = false
	root.size = Vector2i(1280, 800)
	main.show_map()
	await seconds(0.8)
	await shot("12_deck_map")


## Every stage cleared, so the Codex is full and the Crucible is open.
func _late_game() -> void:
	for id in main.catalog.stages:
		if not id in main.progression.cleared:
			main.progression.cleared.append(id)
	main.show_codex()
	await frames(10)
	await shot("06_codex")
	main.screen.open_journal("odo")
	await frames(10)
	await shot("07_journal")
	main.progression.challenges.append_array(main.catalog.challenges.keys().slice(0, 12))
	main.progression.refresh_achievements()
	main.show_codex()
	await frames(4)
	main.screen._show("Achievements")
	await frames(10)
	await shot("14_codex_achievements")
	main.show_crucible()
	await frames(10)
	main.screen._select(4)
	await frames(10)
	await shot("08_crucible")
