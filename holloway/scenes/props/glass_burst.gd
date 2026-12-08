class_name GlassBurst
extends CPUParticles2D
## A bottle going: a spray of shards (art/props/shards, 4 frames) that skitter
## and settle. One-shot; frees itself.


static func spawn(parent: Node, pos: Vector2) -> void:
	var g := GlassBurst.new()
	parent.add_child(g)
	g.global_position = pos


func _ready() -> void:
	texture = load("res://art/props/shards.png")
	var mat := CanvasItemMaterial.new()
	mat.particles_animation = true
	mat.particles_anim_h_frames = 4
	mat.particles_anim_v_frames = 1
	material = mat
	amount = 14
	lifetime = 1.4
	one_shot = true
	explosiveness = 1.0
	direction = Vector2(0, -1)
	spread = 70.0
	initial_velocity_min = 40.0
	initial_velocity_max = 110.0
	gravity = Vector2(0, 520)
	damping_min = 30.0
	damping_max = 60.0
	anim_offset_max = 1.0
	emitting = true
	finished.connect(queue_free)
