class_name LaneDoor
extends Area2D
## A way between lanes: a front door (street <-> inside), a back door (garden
## <-> inside), the ginnel gate (street <-> gardens), a coal hatch (street <->
## cellar). Two LaneDoors with the same pair_id are the two sides.
## [interact] goes through: a quick dip to black, and the player comes out of the
## other side. Doors are noisy on both sides. Zombies use them too (carry()).
## A door with no partner, or `locked`, just rattles (and can say something).
## `opens_on_flag`: locked until a story flag says otherwise.

@export var pair_id := ""
@export var locked := false
## "dialogue_id:sequence" to play when it won't open (once).
@export var locked_line := ""
## Locked until this story flag is set (No. 14's doors until the evacuation).
@export var opens_on_flag := ""
@export var sound := "door"
## Where you come out, relative to the door.
@export var exit_offset := Vector2.ZERO
## Hatches: the player comes out crouched.
@export var crouch_through := false
@export var reach := Vector2(24, 40)

var _said := false


func _ready() -> void:
	add_to_group("lane_doors")
	AreaShape.ensure(self, reach)
	collision_layer = Layers.INTERACT
	collision_mask = 0
	monitoring = false


func lane() -> int:
	return Lanes.of(global_position.y)


func partner() -> LaneDoor:
	if pair_id == "":
		return null
	for d in get_tree().get_nodes_in_group("lane_doors"):
		if d != self and (d as LaneDoor).pair_id == pair_id:
			return d
	return null


func is_open() -> bool:
	return not locked and partner() != null and (opens_on_flag == "" or ChapterManager.has_flag(opens_on_flag))


func exit_global() -> Vector2:
	return global_position + exit_offset


func can_interact(_p: Node) -> bool:
	return true


func prompt_position() -> Vector2:
	return global_position + Vector2(0, -34)


func interact(p: Node) -> void:
	var player := p as Player
	if not is_open():
		AudioDirector.play_at("knock", global_position, -10.0)
		NoiseManager.make(global_position, "door", 50.0, p)
		if locked_line != "" and not _said:
			_said = true
			var parts := locked_line.split(":")
			CaptionManager.play(parts[0], parts[1])
		return
	var other := partner()
	player.state = Player.State.BUSY
	player.traversed.emit({"kind": "door", "from": player.global_position, "to": other.exit_global(),
			"door": self, "crouch": crouch_through or other.crouch_through})
	_noise_both(p)
	var go := func():
		player.teleport(other.exit_global())
		if crouch_through or other.crouch_through:
			player.motor.crouching = true
		player.state = Player.State.NORMAL
	if get_tree().get_first_node_in_group("transition") != null:
		get_tree().call_group("transition", "door_fade", go)
	else:
		go.call()


## A zombie goes through.
func carry(z: Node2D) -> void:
	var other := partner()
	if other == null or locked:
		return
	_noise_both(z)
	z.place(other.exit_global())


func _noise_both(src: Node) -> void:
	AudioDirector.play_at(sound, global_position, -6.0)
	NoiseManager.make(global_position, "door", -1.0, src)
	var other := partner()
	if other != null:
		AudioDirector.play_at(sound, other.global_position, -6.0)
		NoiseManager.make(other.global_position, "door", -1.0, src)


## The nearest open door out of `from_lane` toward `to_lane` (direct if there
## is one, else any way out of this lane), for zombies.
static func route(tree: SceneTree, from_lane: int, to_lane: int, x: float) -> LaneDoor:
	var best: LaneDoor = null
	var best_d := INF
	var fallback: LaneDoor = null
	var fallback_d := INF
	for n in tree.get_nodes_in_group("lane_doors"):
		var d := n as LaneDoor
		if d.lane() != from_lane or not d.is_open():
			continue
		var dist := absf(d.global_position.x - x)
		if d.partner().lane() == to_lane:
			if dist < best_d:
				best_d = dist
				best = d
		elif dist < fallback_d:
			fallback_d = dist
			fallback = d
	return best if best != null else fallback
