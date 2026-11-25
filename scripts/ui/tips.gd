extends PanelContainer
## The guided first visit: a short card of tips on a screen the first time
## the player sees it (the map, the laboratory's spirit, parts and formation,
## the battle's controls). Each tip shows once and is remembered in the
## settings file, not the save, so a new game does not repeat them; "Skip
## tips" turns the rest off (Settings can turn them back on). The card never
## blocks the screen behind it except where it sits.

signal closed

const Style = preload("res://scripts/ui/style.gd")
const ScreenFit = preload("res://addons/hatchery/settings/screen_fit.gd")

## screen -> its tips in order: [id, heading, text].
const TIPS: Dictionary = {
	"map": [
		["map_stage", "The region map", "Each marker is a stage. Pick one to scout it: the enemy team, what a first win brings and its two challenges. Locked stages open as you win."],
		["map_lab", "Build, then fight", "Open the Laboratory to build your golems, then press Fight! on the stage. Help, at the top, explains rows, aiming and statuses at any time."],
	],
	"laboratory": [
		["lab_spirit", "Choose the spirit", "Each golem is a vessel for one spirit. The spirit brings its element, trait and temperament into any body; a spirit whose temperament likes the build gets a bonus."],
		["lab_parts", "Choose the body", "Frame, arms, legs, material and sigil each change how the golem fights. Arms decide the attack and which row it aims at. A material may react with the spirit's element."],
		["lab_formation", "Place it on the board", "Pick the golem's cell at the top of its card. The front row meets the enemy first and shields the back row; lanes decide who faces whom."],
	],
	"battle": [
		["battle_controls", "The battle plays itself", "Your preparation decides it. Pause (Space), change the speed or skip to the end. The log below says why each thing happened, and the result screen shows what every golem did."],
	],
}
## Where each screen's card sits, as a share of the screen (its centre).
const PLACES: Dictionary = {"map": Vector2(0.34, 0.2), "laboratory": Vector2(0.5, 0.86), "battle": Vector2(0.5, 0.88)}
## The least distance from the top a screen's card keeps, clear of its top
## bar (the map's region name and count line).
const TOP_CLEAR: Dictionary = {"map": 96.0}
const WIDTH: float = 470.0

var _queue: Array = []
var _settings: RefCounted
var _heading: Label
var _text: Label
var _count: Label
var _next: Button
var _share := Vector2(0.5, 0.5)
var _top: float = 12.0


## Shows the unseen tips for `screen` over `host`; null when there are none
## (or the player turned tips off). `settings` is the game's GameSettings.
static func offer(host: Control, screen: String, settings: RefCounted) -> Control:
	if settings == null or not bool(settings.value("show_tips")) or not TIPS.has(screen):
		return null
	var unseen: Array = TIPS[screen].filter(func(tip: Array) -> bool: return not seen(settings, tip[0]))
	if unseen.is_empty():
		return null
	var card: Control = (load("res://scripts/ui/tips.gd") as GDScript).new()
	card._queue = unseen
	card._settings = settings
	card._top = float(TOP_CLEAR.get(screen, 12.0))
	host.add_child(card)
	card.place(PLACES.get(screen, Vector2(0.5, 0.5)))
	return card


static func seen(settings: RefCounted, tip_id: String) -> bool:
	return tip_id in String(settings.value("tips_seen")).split(",", false)


func _ready() -> void:
	add_theme_stylebox_override("panel", Style.box(Color("1d1a24f2"), Style.GOLD, 10, 16))
	custom_minimum_size.x = WIDTH
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 20
	var column := Style.vbox(8)
	add_child(column)
	var top := Style.hbox(8)
	column.add_child(top)
	_heading = Style.label("", 19, Style.GOLD)
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_heading)
	_count = Style.label("", 13, Style.MUTED)
	top.add_child(_count)
	_text = Style.wrapped("", 15, Style.TEXT)
	_text.custom_minimum_size.x = WIDTH - 32.0
	column.add_child(_text)
	var buttons := Style.hbox(8)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(buttons)
	buttons.add_child(Style.button("Skip tips", _skip_all, 14))
	_next = Style.button("Got it", _advance, 15)
	buttons.add_child(_next)
	_show_current()
	_next.call_deferred("grab_focus")


## Centres the card on `share` of the parent's size, kept on screen, and
## keeps it there when the window is resized or goes full screen.
func place(share: Vector2) -> void:
	_share = share
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	var host: Control = get_parent() as Control
	if host != null and not host.resized.is_connected(_replace):
		host.resized.connect(_replace)
	# A host not laid out yet has no size: use the layout the screen will get.
	var area: Vector2 = host.size if host != null and host.size != Vector2.ZERO else ScreenFit.layout_size(self)
	reset_size()
	var at: Vector2 = area * share - get_combined_minimum_size() / 2.0
	var far: Vector2 = area - get_combined_minimum_size() - Vector2(12, 12)
	position = Vector2(clampf(at.x, 12.0, far.x), clampf(at.y, _top, maxf(_top, far.y)))


func _replace() -> void:
	place(_share)


func _show_current() -> void:
	var tip: Array = _queue[0]
	_heading.text = tip[1]
	_text.text = tip[2]
	_count.text = "Tip" if _queue.size() == 1 else "%d more" % (_queue.size() - 1)
	_next.text = "Got it" if _queue.size() == 1 else "Next"


func _advance() -> void:
	_mark(_queue.pop_front()[0])
	if _queue.is_empty():
		_close()
	else:
		_show_current()
		reset_size()


func _skip_all() -> void:
	for tip in _queue:
		_mark(tip[0])
	_settings.store.set_value("show_tips", false)
	_settings.store.save_settings()
	_close()


func _mark(tip_id: String) -> void:
	var ids: PackedStringArray = String(_settings.value("tips_seen")).split(",", false)
	if not tip_id in ids:
		ids.append(tip_id)
	_settings.store.set_value("tips_seen", ",".join(ids))
	_settings.store.save_settings()


func _close() -> void:
	closed.emit()
	queue_free()
