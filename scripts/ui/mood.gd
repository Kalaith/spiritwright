extends RefCounted
## The title's light carried into the rest of the game: a warm lantern wash
## from the upper right (added light, as from the workshop lamps on the title
## art), a vignette that darkens the edges, and a faint grain so flat panels
## and backdrops read as surfaces rather than fills. Each is a full-rect layer
## that ignores the mouse; `behind` puts them behind the parent's own drawing
## (over its scenery, under its golems).

## The warm light of the title's lanterns.
const LAMP := Color("ffb46a")
const SHADOW := Color("07050a")

static var _grain: NoiseTexture2D = null


## Adds the wash, the vignette and the grain to `parent`. `warmth` and
## `edge` scale the wash and the vignette (0 leaves one out).
static func add(parent: Control, warmth: float = 1.0, edge: float = 1.0, behind: bool = false) -> void:
	if warmth > 0.0:
		var wash: TextureRect = _layer(_radial(Vector2(0.86, 0.0), Vector2(0.1, 1.05), Color(LAMP, 0.16 * warmth)))
		var add_light := CanvasItemMaterial.new()
		add_light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		wash.material = add_light
		_mount(parent, wash, behind)
	if edge > 0.0:
		var vignette: TextureRect = _layer(_radial(Vector2(0.5, 0.45), Vector2(1.12, 1.12), Color(SHADOW, 0.0), Color(SHADOW, 0.62 * edge)))
		_mount(parent, vignette, behind)
	var grain: TextureRect = _layer(grain_texture())
	grain.stretch_mode = TextureRect.STRETCH_TILE
	grain.modulate = Color(1, 1, 1, 0.045)
	_mount(parent, grain, behind)


## A small tiling noise, made once (on the engine's own thread) and shared.
static func grain_texture() -> NoiseTexture2D:
	if _grain == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_VALUE
		noise.frequency = 0.6
		noise.seed = 7
		_grain = NoiseTexture2D.new()
		_grain.width = 128
		_grain.height = 128
		_grain.seamless = true
		_grain.noise = noise
	return _grain


static func _radial(from: Vector2, to: Vector2, inner: Color, outer: Color = Color(0, 0, 0, 0)) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = from
	texture.fill_to = to
	texture.width = 256
	texture.height = 256
	texture.gradient = Gradient.new()
	texture.gradient.set_color(0, inner)
	texture.gradient.set_color(1, outer if outer.a > 0.0 or inner.a == 0.0 else Color(inner, 0.0))
	return texture


static func _layer(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


static func _mount(parent: Control, layer: Control, behind: bool) -> void:
	layer.show_behind_parent = behind
	parent.add_child(layer)
