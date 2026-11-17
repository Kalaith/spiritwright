extends RefCounted
## How a battle is staged, apart from what happens in it: a camera that frames
## the cells in use (a 1v1 fills the field instead of standing small in it;
## a full 6v6 stays as it is), and the bodies' reactions to the log: a flinch
## away from a blow and a clear fall, tipping back and settling in dust. It
## reads the units the view keeps and never touches the outcome.

## The furthest the camera closes in on a small fight.
const MAX_ZOOM: float = 1.45
## Room kept around the golems: head, plate and floaters above, shadow below.
const HEAD_ROOM: float = 66.0
const HALF_WIDTH: float = 74.0
## Seconds a flinch and a fall take.
const FLINCH_SECONDS: float = 0.28
const FALL_SECONDS: float = 0.65

var zoom: float = 1.0
## The world point shown at the centre of the stage area.
var focus: Vector2 = Vector2.ZERO
## The part of the screen the golems may fill (under the bar, over the log).
var area: Rect2 = Rect2()


## Fits the camera to `units` (their feet from `home`) on a screen of `size`.
## The centre line between the sides stays at the centre of the screen.
func frame(units: Array, home: Callable, size: Vector2) -> void:
	area = Rect2(40.0, 64.0, size.x - 80.0, size.y - 64.0 - 150.0)
	var box := Rect2()
	var first: bool = true
	for unit in units:
		var feet: Vector2 = home.call(unit)
		var height: float = 176.0 * float(unit.scale) + HEAD_ROOM
		var rect := Rect2(feet + Vector2(-HALF_WIDTH, -height), Vector2(HALF_WIDTH * 2.0, height + 22.0))
		box = rect if first else box.merge(rect)
		first = false
	if first:
		return
	var half: float = maxf(absf(box.position.x - size.x / 2.0), absf(box.end.x - size.x / 2.0))
	zoom = clampf(minf(area.size.x / (2.0 * half), area.size.y / box.size.y), 1.0, MAX_ZOOM)
	focus = Vector2(size.x / 2.0, box.get_center().y)


## World to screen, with the scene's shake added.
func camera(shake_offset: Vector2) -> Transform2D:
	if zoom <= 1.001:
		return Transform2D(0.0, shake_offset)
	var centre := Vector2(focus.x, area.get_center().y)
	return Transform2D(0.0, Vector2(zoom, zoom), 0.0, centre - focus * zoom + shake_offset)


## The struck golem flinches away from the blow.
static func hurt(unit: Dictionary) -> void:
	unit["flinch"] = 1.0


## The golem starts to fall; `at_once` (when skipping) lays it down already.
static func fell(unit: Dictionary, at_once: bool = false) -> void:
	unit["fall"] = 1.0 if at_once else 0.001


static func step(units: Array, delta: float) -> void:
	for unit in units:
		unit["flinch"] = maxf(0.0, float(unit.get("flinch", 0.0)) - delta / FLINCH_SECONDS)
		var fall: float = float(unit.get("fall", 0.0))
		if fall > 0.0 and fall < 1.0:
			unit["fall"] = minf(1.0, fall + delta / FALL_SECONDS)


## Where the body is drawn relative to its feet: pushed back by a flinch,
## sunk a little as it falls.
static func body_offset(unit: Dictionary, facing: float) -> Vector2:
	var flinch: float = float(unit.get("flinch", 0.0))
	var push: float = -facing * 13.0 * sin(flinch * PI)
	return Vector2(push, 10.0 * _settle(unit))


## The body's tilt about its feet: back, away from the enemy, as it falls.
static func body_angle(unit: Dictionary, facing: float) -> float:
	return -facing * 1.25 * _settle(unit) + -facing * 0.08 * sin(float(unit.get("flinch", 0.0)) * PI)


## Dust thrown up where a golem lands, fading as the fall ends.
static func draw_dust(canvas: CanvasItem, unit: Dictionary, feet: Vector2, facing: float) -> void:
	var fall: float = float(unit.get("fall", 0.0))
	if fall <= 0.0 or fall >= 1.0:
		return
	var spread: float = 30.0 + 60.0 * fall
	for i in range(5):
		var side: float = -facing * (0.2 + 0.2 * i)
		var at: Vector2 = feet + Vector2(side * spread, -6.0 - 10.0 * fall * (i % 2))
		canvas.draw_circle(at, (8.0 + 4.0 * i) * (0.5 + fall), Color(0.62, 0.56, 0.48, 0.32 * (1.0 - fall)))


static func _settle(unit: Dictionary) -> float:
	var fall: float = float(unit.get("fall", 0.0))
	return ease(fall, 0.4)
