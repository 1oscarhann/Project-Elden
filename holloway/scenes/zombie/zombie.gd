class_name Zombie
extends CharacterBody2D
## One of them. The body: moves, falls, takes hits, bleeds, dies. What it
## wants is ZombieBrain; what it notices is ZombieSenses; how it looks is the
## sheet (zombie_a, the same body base as the player: humans.py).

signal died

const SHAMBLE := 15.0
const WALK := 26.0              # searching: purposeful
const LURCH := 60.0             # chasing: faster than the player walks, slower than a sprint
const GRAVITY := 900.0
const MAX_HP := 3
const BLOOD := preload("res://art/props/blood.png")

## How far it wanders from where it started.
@export var patrol := 90.0
## Stable save key: zombies wander between chunks, so their path isn't stable.
@export var persist_id := ""
## Which sheet it wears: zombie_a, zombie_hivis (a road worker), zombie_farm
## (wax jacket, wellies), zombie_line (the line's fatigues and red armband).
@export var skin := "zombie_a"
## A member of this Horde: the horde spawns, saves and frees it, not its
## chunk (so it's never a roamer or in "persist").
@export var horde := ""
## In a calm horde: where its place in the pack is right now (Horde sets it;
## NAN: on its own, it patrols round home).
var drift_x := NAN
## Its own walking pace (a horde's members are out of step).
var pace := 1.0
var home := Vector2.ZERO
var hp := MAX_HP
var facing := 1
var dead := false
## A sequence is driving it (the zombie step): the brain is off, it only
## moves when told to.
var scripted := false
var _stride := 0.0
var _driven := false

@onready var senses: ZombieSenses = $Senses
@onready var brain: ZombieBrain = $Brain
@onready var nav: ZombieNav = $Nav
@onready var visual: SheetAnimator = $Visual


func _ready() -> void:
	# Its chunk reloaded while it was off roaming in another: this is the copy.
	for z in get_tree().get_nodes_in_group("zombies"):
		if z != self and persist_id != "" and z.persist_id == persist_id:
			queue_free()
			return
	add_to_group("zombies")
	if horde == "":
		add_to_group("roamers")
		add_to_group("persist")
	if skin != "" and skin != visual.sheet:
		visual.set_sheet(skin)
	home = global_position


func _physics_process(delta: float) -> void:
	if not dead and not scripted:
		brain.tick(delta)
	if nav.on_path:
		return
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 520.0)
	if dead or (scripted and not _driven):
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
	_driven = false
	move_and_slide()
	_steps(delta)


# ------------------------------------------------------------------ moving

## Walk toward x. True once it's there.
func walk_to_x(x: float, speed: float) -> bool:
	_driven = true
	var dx := x - global_position.x
	if absf(dx) < 3.0:
		velocity.x = 0.0
		return true
	set_facing(int(signf(dx)))
	velocity.x = signf(dx) * speed
	return false


func halt() -> void:
	velocity.x = 0.0


func set_facing(dir: int) -> void:
	if dir == 0:
		return
	facing = dir
	visual.flip_h = facing < 0


func face_toward(pos: Vector2) -> void:
	set_facing(int(signf(pos.x - global_position.x)))


## Doors / stairs move it directly.
func place(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	reset_physics_interpolation()


func _steps(_delta: float) -> void:
	if dead or not is_on_floor() or absf(velocity.x) < 2.0:
		return
	_stride += absf(velocity.x) * get_physics_process_delta_time()
	if _stride > 20.0:
		_stride = 0.0
		sound("z_step", -16.0 if brain.state != ZombieBrain.S.CHASE else -9.0)


## A positional sound, muffled when the player's in another lane.
func sound(s: String, vol := -6.0) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var muffled := p != null and Lanes.of(p.global_position.y) != Lanes.of(global_position.y)
	AudioDirector.play_at(s, global_position, vol, 0.1, 600.0, 1.0, muffled)


# ------------------------------------------------------------------ damage

func take_hit(dmg: int, dir: int, kind: String) -> void:
	if dead:
		return
	hp -= dmg
	if dmg > 0:
		_bleed()
	if hp <= 0:
		_die(dir)
	else:
		brain.stagger(dir, kind)


## The player shoved it off (won the struggle).
func shoved(dir: int) -> void:
	if not dead:
		brain.stagger(dir, "shove")


func _die(dir: int) -> void:
	dead = true
	brain.die()
	velocity = Vector2(dir * 40.0, 0.0)
	set_collision_layer_value(4, false)
	visual.play("dead")
	sound("groan", -10.0)
	died.emit()


func _bleed() -> void:
	var s := Sprite2D.new()
	s.texture = BLOOD
	s.region_enabled = true
	s.region_rect = Rect2(randi() % 3 * 12, 0, 12, 4)
	s.z_index = -1
	get_parent().add_child(s)
	s.global_position = global_position + Vector2(randf_range(-6, 6), -1)


# ------------------------------------------------------------------ queries

func is_dead() -> bool:
	return dead


func is_hunting() -> bool:
	return not dead and brain.state in [ZombieBrain.S.CHASE, ZombieBrain.S.ATTACK]


func on_player_hid(spot: Node) -> void:
	senses.player_hid(spot)


# ------------------------------------------------------------------ saving

func save_state() -> Dictionary:
	return {"pos": SaveManager.v2a(global_position), "home": SaveManager.v2a(home), "hp": hp,
			"dead": dead, "facing": facing}


func load_state(d: Dictionary) -> void:
	place(SaveManager.a2v(d.get("pos"), global_position))
	home = SaveManager.a2v(d.get("home"), home)
	hp = int(d.get("hp", MAX_HP))
	set_facing(int(d.get("facing", 1)))
	if bool(d.get("dead", false)):
		dead = true
		brain.die()
		set_collision_layer_value(4, false)
		visual.play("dead")
		visual.set_process(true)
