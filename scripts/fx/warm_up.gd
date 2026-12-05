extends RefCounted
## Shows every effect, enemy model and pickup once at boot, behind the black fader, so the first kill, the first
## explosion or the first fire of a run does not stall. Godot builds a material's shader and its GPU pipeline
## the first time the material is used, on the main thread: measured on a desktop RTX 3060, the cartoon
## explosion took 128 ms, an impact on a bandit 74 ms, the first bandit 50 ms and the muzzle flash 44 ms the
## first time, and under 6 ms ever after. The effects share their materials through static caches
## (tracer.gd, muzzle_flash.gd, particles_once.gd, textures.gd), so warming them once covers the session.

const Textures := preload("res://scripts/fx/textures.gd")
const FX := [
	"res://scenes/fx/tracer.tscn", "res://scenes/fx/muzzle_flash.tscn", "res://scenes/fx/impact.tscn",
	"res://scenes/fx/burst.tscn", "res://scenes/fx/burning.tscn", "res://scenes/fx/fire_patch.tscn",
	"res://scenes/fx/cartoon_explosion.tscn",
]
const MODELS := [
	"res://assets/Toon Shooter Game Kit - Dec 2022/Characters/glTF/Character_Enemy.gltf",
	"res://assets/Toon Shooter Game Kit - Dec 2022/Characters/glTF/Character_Hazmat.gltf",
	"res://assets/Toon Shooter Game Kit - Dec 2022/Environment/glTF/GasTank.gltf",
	"res://assets/Toon Shooter Game Kit - Dec 2022/Environment/glTF/Health.gltf",
]
## The colours the game draws tracers, flashes, impacts and bursts in (each colour is its own shared material).
const COLORS := ["#ffe066", "#ff8a5a", "#ff5a4a", "#d9b48a", "#6dff7a", "#ffd36b", "#c8c8c8", "#ff9a3a"]
const FRAMES := 4

static var done := false


## Spawns everything in front of the camera of `host`, keeps it for a few rendered frames, then frees it.
static func run(host: Node3D) -> void:
	if done or host == null or not host.is_inside_tree():
		return
	done = true
	var cam := host.get_viewport().get_camera_3d()
	if cam == null:
		return
	var root := Node3D.new()
	root.name = "WarmUp"
	host.add_child(root)
	var front := cam.global_position - cam.global_basis.z * 8.0
	Textures.star()
	var i := 0
	for path in FX + MODELS:
		var n: Node = load(path).instantiate()
		if n is Node3D:
			n.process_mode = Node.PROCESS_MODE_DISABLED if path in MODELS else Node.PROCESS_MODE_INHERIT
		root.add_child(n)
		if n is Node3D:
			n.global_position = front + cam.global_basis.x * (float(i % 6) - 2.5) * 1.5 + Vector3.UP * floorf(i / 6.0)
		i += 1
		var c := Color(COLORS[i % COLORS.size()])
		if n.has_method("setup") and path.ends_with("tracer.tscn"):
			n.setup(n.global_position + Vector3.LEFT, n.global_position + Vector3.RIGHT, c)
		elif n.has_method("setup"):
			n.setup(n.global_position, Vector3.UP, c)
		if n is GPUParticles3D:
			n.emitting = true
		for p in n.find_children("*", "AudioStreamPlayer3D", true, false):
			p.stop()
	# every colour variant of the shared effect materials
	for hex in COLORS:
		var t: Node = load(FX[0]).instantiate()
		root.add_child(t)
		t.setup(front + Vector3(-1, 2, 0), front + Vector3(1, 2, 0), Color(hex))
		var f: Node = load(FX[1]).instantiate()
		root.add_child(f)
		f.set_color(Color(hex))
		f.global_position = front + Vector3.UP * 2.0
		for path in [FX[2], FX[3]]:
			var p: Node = load(path).instantiate()
			root.add_child(p)
			p.setup(front + Vector3.UP, Vector3.UP, Color(hex))
	for k in FRAMES:
		await host.get_tree().process_frame
	root.queue_free()
