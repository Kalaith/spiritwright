extends Control
## A region map: illustrated ground with a landmark for every stage, the trails
## between them and the golem laboratory where the region's journey starts. Locked stages lie under fog and cannot be chosen; cleared stages
## stay repeatable. The player's golems walk to whichever place is selected.

signal stage_selected(stage_id: String)
signal laboratory_selected
## Accept pressed on the map with a stage chosen (keyboard or gamepad).
signal stage_activated(stage_id: String)

const Style = preload("res://scripts/ui/style.gd")
const GolemArt = preload("res://scripts/ui/golem_art.gd")
const MapTerrain = preload("res://scripts/ui/map_terrain.gd")
const MapLandmarks = preload("res://scripts/ui/map_landmarks.gd")
const LAB_ID: String = "laboratory"
const PARTY_SCALE: float = 0.4
const PARTY_SPEED: float = 280.0
## The size the region files place things in, and the room kept around it for
## name tags; the map grows from this to fill a bigger screen.
const AUTHORED := Vector2(860, 560)
const FIT_ROOM := Vector2(900, 620)
const MIN_SCALE: float = 0.9
const MAX_SCALE: float = 1.6
## How far past a marker's ring a click or hover still counts.
const HIT_SLACK: float = 14.0

var stages: Array = []
## stage id -> "locked" | "open" | "cleared"
var states: Dictionary = {}
var selected: String = ""
## {"name", "map_pos"} from the region data.
var laboratory: Dictionary = {}
## The region's "terrain" block from its region file.
var terrain: Dictionary = {}
## One look per built golem, leader first.
var party_looks: Array = []
var golem_slots: int = 3
var core_ready: bool = false
var _hover: String = ""
var _time: float = 0.0
var _party_pos: Vector2 = Vector2.INF
var _walking: bool = false
var _terrain := _Layer.new()
var _live := _Layer.new()
## Screen pixels per authored map unit; every painter draws in authored units.
var _scale: float = 1.0


## A full-rect child that paints with its owner's function, so the still
## ground is drawn once while the moving parts redraw every frame.
class _Layer extends Control:
	var painter: Callable

	func _draw() -> void:
		painter.call(self)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	focus_entered.connect(_live.queue_redraw)
	focus_exited.connect(_live.queue_redraw)
	for layer in [_terrain, _live]:
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	_terrain.painter = _draw_terrain
	_live.painter = _draw_live
	# The title's lantern light and a vignette over the painted map.
	Style.Mood.add(self, 0.7, 0.75)
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	_scale = clampf(minf(size.x / FIT_ROOM.x, size.y / FIT_ROOM.y), MIN_SCALE, MAX_SCALE)
	_terrain.queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	var target: Vector2 = _party_anchor()
	if _party_pos == Vector2.INF:
		_party_pos = target
	var gap: Vector2 = target - _party_pos
	_walking = gap.length() > 1.0
	_party_pos = target if gap.length() <= PARTY_SPEED * delta else _party_pos + gap.normalized() * PARTY_SPEED * delta
	_live.queue_redraw()


## The control's size in authored units.
func _view() -> Vector2:
	return size / _scale


func _offset() -> Vector2:
	# Positions are authored for an 860x560 map; centre them in the control.
	return (_view() - AUTHORED) / 2.0


func _at(point: Array) -> Vector2:
	return _offset() + Vector2(point[0], point[1])


## Where the leading golem stands: just left of a stage marker, or in front of
## the laboratory's cradle.
func _party_anchor() -> Vector2:
	if selected.is_empty() or selected == LAB_ID or _find(selected).is_empty():
		return _at(laboratory.map_pos) + Vector2(64, 14)
	return _at(_find(selected).map_pos) + Vector2(-44, 22)


## The place under `point`, in authored units: a marker with some slack
## around its ring, or its name tag.
func _place_at(point: Vector2) -> String:
	if not laboratory.is_empty() and point.distance_to(_at(laboratory.map_pos) + Vector2(-14, -46)) < 56.0:
		return LAB_ID
	for stage in stages:
		var at: Vector2 = _at(stage.map_pos)
		if point.distance_to(at) < _radius(stage) + HIT_SLACK:
			return stage.id
		if _tag_rect(stage.name, _tag_centre(stage, at), _tag_size(stage)).grow(4.0).has_point(point):
			return stage.id
	return ""


func _gui_input(event: InputEvent) -> void:
	# Left and right step through the open stages; up and down leave the map.
	for step in [["ui_left", -1], ["ui_right", 1]]:
		if event.is_action_pressed(step[0]):
			_step_stage(step[1])
			accept_event()
			return
	if event.is_action_pressed("ui_accept") and not selected.is_empty():
		stage_activated.emit(selected)
		accept_event()
		return
	if event is InputEventMouseMotion:
		var hovered: String = _place_at(event.position / _scale)
		if hovered != _hover:
			_hover = hovered
			var usable: bool = not hovered.is_empty() and states.get(hovered) != "locked"
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if usable else Control.CURSOR_ARROW
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id: String = _place_at(event.position / _scale)
		if id == LAB_ID:
			laboratory_selected.emit()
			accept_event()
		elif not id.is_empty() and states.get(id) != "locked":
			selected = id
			stage_selected.emit(id)
			accept_event()


func _step_stage(step: int) -> void:
	var open: Array = stages.filter(func(stage): return states.get(stage.id) != "locked").map(func(stage): return stage.id)
	if open.is_empty():
		return
	var index: int = open.find(selected)
	index = clampi(index + step, 0, open.size() - 1) if index >= 0 else 0
	selected = open[index]
	stage_selected.emit(selected)


func _draw_terrain(ci: Control) -> void:
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(_scale, _scale))
	MapTerrain.draw(ci, _view(), _offset(), terrain)
	for stage in stages:
		var requires: Array = stage.get("requires", [])
		# A stage reached from another region (or from nowhere) starts at the laboratory.
		var froms: Array = requires.map(func(id): return _find(id).get("map_pos", laboratory.map_pos))
		if requires.is_empty():
			froms = [laboratory.map_pos]
		for from in froms:
			_trail(ci, _at(from), _at(stage.map_pos), states.get(stage.id) != "locked")
	MapLandmarks.draw(ci, "laboratory", _at(laboratory.map_pos))
	for stage in stages:
		MapLandmarks.draw(ci, stage.landmark, _at(stage.map_pos), 1.0 if states.get(stage.id) == "locked" else 0.0)
	for stage in stages:
		if states.get(stage.id) == "locked":
			MapTerrain.fog(ci, _at(stage.map_pos), terrain)
	ci.draw_set_transform(Vector2.ZERO)
	MapTerrain.vignette(ci, size)


func _draw_live(ci: Control) -> void:
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(_scale, _scale))
	MapTerrain.draw_live(ci, _offset(), _time, terrain)
	MapLandmarks.draw_live(ci, "laboratory", _at(laboratory.map_pos), _time, core_ready)
	for stage in stages:
		if states.get(stage.id) != "locked":
			MapLandmarks.draw_live(ci, stage.landmark, _at(stage.map_pos), _time, false)
	_lab_label(ci)
	for stage in stages:
		_marker(ci, stage, _at(stage.map_pos))
	_party(ci)
	ci.draw_set_transform(Vector2.ZERO)
	if has_focus():
		ci.draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Style.GOLD.darkened(0.1), false, 2.0)


func _find(id: String) -> Dictionary:
	for stage in stages:
		if stage.id == id:
			return stage
	return {}


## A worn dirt trail with a dashed line on top: gold once it can be walked.
func _trail(ci: Control, a: Vector2, b: Vector2, open: bool) -> void:
	ci.draw_line(a, b, Color("2a2419", 0.85), 12.0, true)
	ci.draw_line(a, b, Color("3a3224", 0.9), 7.0, true)
	var length: float = a.distance_to(b)
	var direction: Vector2 = (b - a).normalized()
	var t: float = 30.0
	if not open:
		# Dotted and grey: a road not yet walkable.
		while t < length - 30.0:
			ci.draw_circle(a + direction * t, 1.8, Color("5a5a5e"))
			t += 11.0
		return
	while t < length - 30.0:
		ci.draw_line(a + direction * t, a + direction * min(t + 10.0, length - 30.0), Style.GOLD.darkened(0.25), 3.0, true)
		t += 20.0


func _radius(stage: Dictionary) -> float:
	var radius: float = 24.0 if stage.get("boss", false) else 19.0
	return radius * 0.82 if states.get(stage.id, "locked") == "locked" else radius


## The stage the player most likely goes to next: the last open one.
func _next_stage() -> String:
	var next: String = ""
	for stage in stages:
		if states.get(stage.id) == "open":
			next = stage.id
	return next


func _marker(ci: Control, stage: Dictionary, at: Vector2) -> void:
	var state: String = states.get(stage.id, "locked")
	var chosen: bool = stage.id == selected
	var radius: float = _radius(stage)
	var fill: Color = Color("27272b")
	var ring: Color = Color("4a4a50")
	var glyph: Color = Color("76767c")
	if state == "open":
		fill = Color("5a4520")
		ring = Style.GOLD
		glyph = Style.TEXT
		var pulse: float = 0.5 + 0.5 * sin(_time * 3.0)
		ci.draw_arc(at, radius + 6.0 + pulse * 7.0, 0, TAU, 48, Color(Style.GOLD, 0.55 * (1.0 - pulse)), 2.5, true)
	elif state == "cleared":
		fill = Color("1f3328")
		ring = Style.GOOD.darkened(0.3)
		glyph = Style.GOOD.darkened(0.1)
	if chosen:
		# A warm glow under the chosen stage, so the next fight reads first.
		Style.radial(ci, at, radius + 34.0, Color(Style.GOLD, 0.38))
	ci.draw_circle(at + Vector2(2, 3), radius + 3.0, Color(0, 0, 0, 0.45))
	ci.draw_circle(at, radius + 3.0, Color("3a3b40"))
	ci.draw_circle(at, radius, fill)
	ci.draw_arc(at, radius, 0, TAU, 40, ring, 2.5, true)
	ci.draw_arc(at, radius + 3.0, PI * 1.1, PI * 1.6, 10, Color(1, 1, 1, 0.18), 2.0, true)
	if chosen:
		ci.draw_arc(at, radius + 6.0, 0, TAU, 48, Style.GOLD, 4.5, true)
	elif stage.id == _hover and state != "locked":
		ci.draw_arc(at, radius + 5.0, 0, TAU, 48, Color(1, 1, 1, 0.55), 2.0, true)
	if state == "cleared":
		ci.draw_polyline(PackedVector2Array([at + Vector2(-8, 0), at + Vector2(-2, 7), at + Vector2(9, -7)]), glyph, 3.5, true)
	elif state == "locked":
		ci.draw_rect(Rect2(at + Vector2(-6, -2), Vector2(12, 9)), glyph)
		ci.draw_arc(at + Vector2(0, -2), 4.5, PI, TAU, 10, glyph, 2.5, true)
	elif stage.get("boss", false):
		ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-11, 7), at + Vector2(11, 7), at + Vector2(13, -8),
			at + Vector2(5, -1), at + Vector2(0, -11), at + Vector2(-5, -1), at + Vector2(-13, -8)]), Style.GOLD)
	else:
		_text(ci, str(stages.find(stage) + 1), at + Vector2(0, 7), 20, glyph)
	var tag_color: Color = {"open": Style.TEXT, "cleared": Style.MUTED, "locked": Color("7c7882")}[state]
	if chosen:
		_banner(ci, stage.name, _tag_centre(stage, at))
	else:
		_name_tag(ci, stage.name, _tag_centre(stage, at), tag_color, 0.5 if state == "locked" else 0.72)
	if stage.id == _next_stage():
		_pennant(ci, at + Vector2(0, -radius - 12.0))


func _tag_centre(stage: Dictionary, at: Vector2) -> Vector2:
	return at + Vector2(0, _radius(stage) + 20.0)


func _tag_size(stage: Dictionary) -> int:
	return 17 if stage.id == selected else 15


## The chosen stage's name on a raised, gold-edged plate.
func _banner(ci: Control, text: String, centre: Vector2) -> void:
	var box: Rect2 = _tag_rect(text, centre, 17).grow_individual(4.0, 3.0, 4.0, 3.0)
	ci.draw_rect(Rect2(box.position + Vector2(2, 3), box.size), Color(0, 0, 0, 0.5))
	ci.draw_rect(box, Color("2e2416", 0.95))
	ci.draw_rect(box, Style.GOLD, false, 2.0)
	_text(ci, text, centre + Vector2(0, 2), 17, Style.GOLD.lightened(0.25))


## A small gold flag saying NEXT above the stage the journey goes on from.
func _pennant(ci: Control, foot: Vector2) -> void:
	var base: Vector2 = foot + Vector2(0, sin(_time * 2.4) * 2.0)
	var top: float = base.y - 24.0
	ci.draw_colored_polygon(PackedVector2Array([Vector2(base.x - 24.0, top), Vector2(base.x + 24.0, top),
		Vector2(base.x + 24.0, base.y - 6.0), Vector2(base.x + 6.0, base.y - 6.0), base,
		Vector2(base.x - 6.0, base.y - 6.0), Vector2(base.x - 24.0, base.y - 6.0)]), Style.GOLD)
	_text(ci, "NEXT", Vector2(base.x, base.y - 10.0), 13, Color("2a1d0c"))


func _lab_label(ci: Control) -> void:
	var at: Vector2 = _at(laboratory.map_pos)
	var color: Color = Style.GOLD if _hover == LAB_ID else Style.TEXT
	_name_tag(ci, laboratory.name, at + Vector2(-14, 18), color)
	var line: String = "Golems %d / %d" % [party_looks.size(), golem_slots]
	if core_ready:
		line = "Golem core ready!"
	_text(ci, line, at + Vector2(-14, 36), 13, Style.GOLD if core_ready else Style.MUTED)


## The built golems in a short file, the leader in front; they bob as they walk.
func _party(ci: Control) -> void:
	# Drawn before the first frame has placed the party: nothing to show yet.
	if _party_pos == Vector2.INF:
		return
	for i in range(party_looks.size() - 1, -1, -1):
		var at: Vector2 = _party_pos + Vector2(-30.0 * i, -7.0 * i)
		if _walking:
			at.y -= abs(sin(_time * 9.0 + i * 1.3)) * 3.0
		var shadow := PackedVector2Array()
		for k in range(16):
			var a: float = TAU * k / 16.0
			shadow.append(at + Vector2(cos(a) * 19.0, sin(a) * 5.5))
		ci.draw_colored_polygon(shadow, Color(0, 0, 0, 0.4))
		GolemArt.draw(ci, at, PARTY_SCALE, 1.0, party_looks[i], {"time": _time + i * 0.7})


func _tag_rect(text: String, centre: Vector2, font_size: int) -> Rect2:
	var width: float = ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return Rect2(centre + Vector2(-width / 2.0 - 7.0, -font_size + 1.0), Vector2(width + 14.0, font_size + 5.0))


func _name_tag(ci: Control, text: String, centre: Vector2, color: Color, shade: float = 0.72) -> void:
	var box: Rect2 = _tag_rect(text, centre, 15)
	ci.draw_rect(box, Color(0.05, 0.05, 0.07, shade))
	ci.draw_rect(box, Color(1, 1, 1, 0.08), false, 1.0)
	_text(ci, text, centre + Vector2(0, 1), 15, color)


## Text centred on `baseline_centre` (authored units), drawn at screen size so
## a scaled-up map keeps its letters sharp.
func _text(ci: Control, text: String, baseline_centre: Vector2, font_size: int, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var pixels: int = roundi(font_size * _scale)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
	var at: Vector2 = baseline_centre * _scale - Vector2(width / 2.0, 0)
	ci.draw_set_transform(Vector2.ZERO)
	ci.draw_string(font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, Color(0, 0, 0, 0.8))
	ci.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(_scale, _scale))
