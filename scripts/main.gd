extends Node
## Holds the current screen in SceneSlot and fades between screens (0.3 s).
##
## Screens load on a background thread while the fader goes black, and stay cached once loaded, so a switch
## only pays for instantiating. Loading them on the main thread froze the fade: 1.3 s into the arena and
## 1.9 to 3.5 s back to the menu. At boot, behind the black fader, warm_up.gd shows every effect once.

const WarmUp := preload("res://scripts/fx/warm_up.gd")
const HITCH_MS := 50.0

@onready var slot: Node = $SceneSlot
@onready var fader: ColorRect = $Fader/Rect
var busy := false
var current := ""
var _scenes := {}          # path -> PackedScene, kept for the whole session
var _last_usec := 0


func _ready() -> void:
	Game.main = self
	busy = true
	fader.color.a = 1.0
	_load(Game.MENU_SCENE)
	await WarmUp.run(get_tree().get_first_node_in_group("arena"))
	await _fade(0.0).finished
	busy = false
	for path in [Game.ARENA_SCENE, Game.RESULTS_SCENE]:
		_request(path)


## Reports frames slower than HITCH_MS to Sentry, with the screen and whether a switch was under way. The
## automatic frame metrics sample one frame a second and miss most single-frame stalls.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _last_usec > 0:
		var ms := (now - _last_usec) / 1000.0
		if ms > HITCH_MS:
			var attrs := {"screen": current.get_file().get_basename(), "switching": busy}
			Telemetry.count("frame_hitch", 1, attrs)
			Telemetry.distribution("frame_hitch_ms", ms, attrs, "millisecond")
	_last_usec = now


func switch_to(path: String) -> void:
	if busy:
		return
	busy = true
	_request(path)
	var t := _fade(1.0)
	await t.finished
	while _status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	_load(path)
	await get_tree().process_frame
	await _fade(0.0).finished
	busy = false


## Starts loading `path` on a background thread unless it is cached or already loading.
func _request(path: String) -> void:
	if not _scenes.has(path) and _status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(path)


func _status(path: String) -> ResourceLoader.ThreadLoadStatus:
	if _scenes.has(path):
		return ResourceLoader.THREAD_LOAD_LOADED
	return ResourceLoader.load_threaded_get_status(path)


func _packed(path: String) -> PackedScene:
	if not _scenes.has(path):
		var s: PackedScene = null
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			s = ResourceLoader.load_threaded_get(path)
		_scenes[path] = s if s else load(path)
	return _scenes[path]


func _load(path: String) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	for c in slot.get_children():
		c.queue_free()
	current = path
	Telemetry.with_span("scene.load", {"scene": path}, func() -> void:
		var scene: Node = _packed(path).instantiate()
		slot.add_child(scene))


func _fade(to: float) -> Tween:
	var t := create_tween().set_ignore_time_scale(true)
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(fader, "color:a", to, 0.3)
	return t
