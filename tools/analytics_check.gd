extends SceneTree
## Analytics for Hatchery Signals: data/analytics.json must read cleanly,
## every milestone name (core/run_report.gd) must be snake_case, a new game
## must reach none and a finished campaign must reach the campaign ones, and
## Crucible reports from scripted runs (won through, lost at the first step,
## abandoned) must pass the portal's shape rules (the toolkit's
## telemetry/report_rules.gd), name only catalogue ids, and survive the
## unsent-queue file's JSON round trip with their counts still integers.
## Seconds; prints FAIL lines and exits 1 on a problem.
##
## With `-- --endpoint=http://127.0.0.1:8765/events` it also sends a real batch
## through the toolkit's signals_client.gd to that address (a local server,
## never the live portal) and expects HTTP 202.
##
## Run: godot --headless --path . --script res://tools/analytics_check.gd

const Catalog = preload("res://scripts/core/catalog.gd")
const Progression = preload("res://scripts/core/progression.gd")
const RunReport = preload("res://scripts/core/run_report.gd")
const SignalsClient = preload("res://addons/hatchery/telemetry/signals_client.gd")
const SignalsConfig = preload("res://addons/hatchery/telemetry/signals_config.gd")
const ReportRules = preload("res://addons/hatchery/telemetry/report_rules.gd")
const JsonIo = preload("res://addons/hatchery/core/json_io.gd")
const AtomicFile = preload("res://addons/hatchery/storage/atomic_file.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")

const CONFIG := "res://data/analytics.json"
const SEND_TIMEOUT := 20.0
const IDS_FILE := "user://analytics_check_ids.json"
const QUEUE_FILE := "user://analytics_check_queue.json"

var _failures: int = 0
var _catalog := Catalog.new()
var _client: SignalsClient
var _waited: float = 0.0
var _replies: Array[int] = []
var _sent: int = 0
var _expected: int = 0


func _initialize() -> void:
	if not _catalog.load_all():
		for error in _catalog.errors:
			print("DATA  ", error)
		quit(1)
		return
	var errors: Array[String] = []
	SignalsConfig.read(CONFIG, errors)
	for error in errors:
		_check(false, "config: %s" % error)
	var snake := RegEx.create_from_string("^[a-z][a-z0-9]*(_[a-z0-9]+)*$")
	var names: Array[String] = RunReport.milestone_names(_catalog)
	for name in names:
		_check(snake.search(name) != null, "milestone '%s' is not snake_case" % name)
	var progression := Progression.new(_catalog)
	progression.save_enabled = false
	progression.new_game()
	_check(RunReport.milestones(progression).is_empty(), "a new game reaches %s" % str(RunReport.milestones(progression)))
	for stage_id in _catalog.stages:
		progression.cleared.append(stage_id)
	var reached: Array[String] = RunReport.milestones(progression)
	for name in ["first_battle_won", "campaign_finished"]:
		_check(reached.has(name), "a cleared campaign never sends '%s'" % name)
	var reports: Array[Dictionary] = []
	var tier: String = str(_catalog.crucible_index.tiers.keys()[0])
	for plan in ["completed", "defeated", "abandoned"]:
		_check(progression.start_crucible("classic", tier, 5 + reports.size()), "%s: the Crucible run did not start" % plan)
		var started: Dictionary = RunReport.crucible_started(progression)
		var run: Dictionary = progression.crucible.run.duplicate(true)
		var outcome: String = plan
		var wave: int = 0
		if plan == "abandoned":
			progression.crucible.abandon()
		else:
			for step in range(64):
				run = progression.crucible.run.duplicate(true)
				var report: Dictionary = progression.apply_crucible("win" if plan == "completed" else "loss")
				if bool(report.ended):
					outcome = "completed" if bool(report.complete) else "defeated"
					wave = int(report.index) + (1 if bool(report.won) else 0)
					break
		_check(outcome == plan, "%s: run ended as '%s'" % [plan, outcome])
		var ended: Dictionary = RunReport.crucible_ended(progression, run, outcome, wave, 200)
		for report in [started, ended]:
			for problem in ReportRules.problems(report):
				_check(false, "%s: %s" % [plan, problem])
			_check_round_trip(report, plan)
		_check_ids(ended, plan)
		reports.append(ended)
	_check(RunReport.milestones(progression).has("crucible_entered"), "Crucible runs never send crucible_entered")
	print("analytics_check: %d milestones, Crucible runs %s" % [names.size(), str(reports.map(func(r: Dictionary) -> String: return "%s at %d of %d" % [r.outcome, r.steps_won, r.steps]))])
	var endpoint: String = LaunchArgs.value("endpoint")
	if endpoint.is_empty():
		_finish()
		return
	# The client's HTTPRequest needs the running tree, which starts after this.
	_send.call_deferred(endpoint, reports)


func _check_ids(report: Dictionary, where: String) -> void:
	_check(not (report["spirits"] as Dictionary).is_empty(), "%s: no team" % where)
	for id: Variant in report["spirits"]:
		_check(_catalog.spirits.has(str(id)), "%s: '%s' is not a spirit" % [where, id])
	for id: Variant in report["parts"]:
		var known: bool = false
		for kind in Catalog.PART_KINDS:
			known = known or _catalog.parts[kind].has(str(id))
		_check(known, "%s: '%s' is not a part" % [where, id])


## Through the queue file's JSON and back: same report, counts still ints.
func _check_round_trip(report: Dictionary, where: String) -> void:
	var back: Variant = JsonIo.from_bytes(JsonIo.bytes({"data": report}))
	var restored: Dictionary = JsonIo.whole_numbers(back)["data"]
	_check(JSON.stringify(restored) == JSON.stringify(report), "%s: report changed through the queue file:
  %s
  %s" % [where, JSON.stringify(report), JSON.stringify(restored)])
	_check(restored["steps"] is int, "%s: steps came back as %s" % [where, type_string(typeof(restored["steps"]))])


func _process(delta: float) -> bool:
	if _client == null:
		return false
	_waited += delta
	if _sent >= _expected or _waited > SEND_TIMEOUT:
		_check(_sent == _expected, "only %d of %d events were answered" % [_sent, _expected])
		for code in _replies:
			_check(code == 202, "local endpoint answered %d, expected 202" % code)
		print("analytics_check: sent %d events in %d batches, HTTP %s" % [_sent, _replies.size(), str(_replies)])
		# Off first, so quitting does not queue (and save) a session end.
		_client.set_enabled(false)
		AtomicFile.remove_all(IDS_FILE)
		AtomicFile.remove_all(QUEUE_FILE)
		_finish()
	return false


func _send(endpoint: String, reports: Array[Dictionary]) -> void:
	AtomicFile.remove_all(IDS_FILE)
	AtomicFile.remove_all(QUEUE_FILE)
	_client = SignalsClient.new()
	_client.ids_path = IDS_FILE
	_client.queue_path = QUEUE_FILE
	_client.endpoint_override = endpoint
	_client.batch_sent.connect(func(code: int, count: int) -> void:
		_replies.append(code)
		_sent += count)
	var ended: Array[Dictionary] = []
	for report in reports:
		if report.has("outcome"):
			ended.append(report)
	# session_started, each ended report and the once-only first_run_finished milestone.
	_expected = 2 + ended.size()
	root.add_child(_client)
	_client.start(CONFIG, true, false, false)
	_check(_client.status != "", "client should stay off until enabled")
	_client.set_enabled(true)
	for report in ended:
		_client.run_ended(report)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL  ", message)


func _finish() -> void:
	print("analytics_check: %d failures" % _failures)
	quit(1 if _failures > 0 else 0)
