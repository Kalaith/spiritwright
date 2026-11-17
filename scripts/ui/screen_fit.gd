extends RefCounted
## Picks how many screen pixels one layout unit gets, so text keeps its pixel
## size and a bigger screen shows more room instead of bigger letters:
##   - 1920x1080 and up: scaled so the layout is at least 1920x1080 (4K doubles);
##   - between 1280x720 and 1920x1080: one unit per pixel, the layout is the screen;
##   - smaller than 1280x720: shrunk so the layout is still 1280x720.
## The player's Interface size setting multiplies on top (content_scale_factor).

const FULL := Vector2(1920, 1080)
const SMALLEST := Vector2(1280, 720)


static func watch(window: Window) -> void:
	window.size_changed.connect(func(): fit(window))
	fit(window)


static func fit(window: Window) -> void:
	var screen := Vector2(window.size)
	if screen.x <= 0.0 or screen.y <= 0.0:
		return
	var pixels_per_unit: float = 1.0
	if screen.x >= FULL.x and screen.y >= FULL.y:
		pixels_per_unit = minf(screen.x / FULL.x, screen.y / FULL.y)
	elif screen.x < SMALLEST.x or screen.y < SMALLEST.y:
		pixels_per_unit = minf(screen.x / SMALLEST.x, screen.y / SMALLEST.y)
	var layout := Vector2i((screen / pixels_per_unit).round())
	if window.content_scale_size != layout:
		window.content_scale_size = layout
