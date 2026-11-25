extends "res://addons/hatchery/testing/capture_runner.gd"
## The map screen alone, at 1920x1080 and 1280x720 (and a live resize): a new game on the Mossy
## Gate, and a later Ruins map with golems built and stages cleared. A quick
## look for layout work, apart from the full tour (tools/capture.gd).
##   godot --path . --audio-driver Dummy --script res://tools/capture_map.gd

const Expect = preload("res://addons/hatchery/testing/expect.gd")
const GameSettings = preload("res://scripts/ui/game_settings.gd")

var main: Control


func tour() -> void:
	main = await open_scene("res://scenes/main.tscn")
	main.progression.save_path = Expect.scratch_path("capture_map_save.json")
	main.settings.store.save_enabled = false
	main.settings.store.values = GameSettings.DEFAULTS.duplicate(true)
	main.settings.store.values.muted = true
	main.settings.store.values.show_tips = false
	# Before any size is set: the player's own full screen setting is undone
	# here, and leaving full screen falls back to the restore size.
	main.settings.apply_all()
	await frames(4)
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		root.size = size
		await frames(6)
		var tag: String = "%d" % size.y
		main._new_game()
		main.selected_stage = "ruins_gate"
		main.show_map()
		await seconds(1.0)
		await shot("map_new_%s" % tag)
		for id in ["ruins_gate", "ruins_court"]:
			main.progression.apply_battle(main.catalog.stages[id], "win")
		main.progression.build_golem()
		main.selected_stage = "ruins_stair"
		main.show_map()
		await seconds(1.0)
		await shot("map_later_%s" % tag)
	# An enemy row opened by a click: what its trait does, without hover.
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var cards: Array[Node] = main.screen._details.find_children("*", "PanelContainer", true, false)
	for card in cards:
		if card.focus_mode == Control.FOCUS_ALL:
			card.gui_input.emit(click)
			break
	await frames(6)
	await shot("map_enemy_open_720")
	# Full screen on a live map, with no rebuild: the report and team widen.
	root.size = Vector2i(1920, 1080)
	await seconds(0.5)
	await shot("map_resized_1080")
	# A late save at 1280x720 with New Game+ and the longest Crucible title,
	# and the first-visit tip: the title line and the tip stay clear of the bar.
	root.size = Vector2i(1280, 720)
	await frames(6)
	main.progression.cycle = 1
	main.progression.crucible.title = "master"
	main.settings.store.values.show_tips = true
	main.settings.store.values.tips_seen = ""
	main.selected_stage = "ruins_gate"
	main.show_map()
	await seconds(1.0)
	await shot("map_tip_honours_720")
	# Challenge cards with their reward tiles, one met: the map's report and the
	# Codex's challenge list share the card.
	main.settings.store.values.show_tips = false
	root.size = Vector2i(1920, 1080)
	await frames(6)
	main.progression.challenges.append("stair_cold")
	main.selected_stage = "ruins_vault"
	main.show_map()
	await seconds(1.0)
	await shot("map_challenges_1080")
	main.show_codex()
	await frames(10)
	main.screen._show("Challenges")
	await frames(10)
	await shot("codex_challenges_1080")
	# The sixth region, past the Storm Crown: every earlier stage cleared.
	for id in main.catalog.stages:
		if not id.begins_with("shore_") and not id in main.progression.cleared:
			main.progression.cleared.append(id)
	main.selected_stage = "shore_strand"
	main.show_map()
	await seconds(1.0)
	await shot("map_shore_1080")
	# Its battleground: the sea horizon, the mist and the spray; Pyra in Tidepearl.
	main.progression.unlocks.materials.append("tidepearl")
	main.progression.set_slot(0, "material", "tidepearl")
	main.start_battle("shore_strand")
	main.screen._leave_in = INF
	await seconds(1.5)
	await shot("battle_shore")
