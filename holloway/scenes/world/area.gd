class_name Area
extends Node2D
## One area of the journey (Hazel Road, the high street, the allotments...).
## The root of an area scene holds what's always there: the darkness
## (CanvasModulate), the sky, spawn points. Everything else is in CHUNKS,
## strips of the world chunk_width wide (all three lanes of that strip),
## streamed in and out around the player by ChunkStreamer. No loading screens.
##
## Actors: people and things standing there from the start (the evacuation
## point's soldiers, Marsh, the vehicles, floodlights), under Actors/.
## Sequences reach them by name (SequencePlayer.actor).
##
## Saving: every node in the "persist" group with save_state()/load_state()
## is keyed by its persist_id (if it has one) or its path from here.

@export var area_name := "hazel road"
@export var chunk_width := 768.0
@export var chunk_count := 4
## "%d" is the chunk index.
@export_file("*.tscn") var chunk_pattern := "res://areas/hazel_road/chunk_%d.tscn"
## Reverb per lane: [room_size, wet].
@export var reverb := {"street": [0.35, 0.12], "garden": [0.25, 0.08], "interior": [0.15, 0.05]}

@onready var chunks: Node2D = $Chunks
@onready var streamer: ChunkStreamer = $ChunkStreamer


func chunk_path(i: int) -> String:
	return chunk_pattern % i


func chunk_index(x: float) -> int:
	return clampi(int(floor(x / chunk_width)), 0, chunk_count - 1)


func has_spawn(spawn_name: String) -> bool:
	return has_node("Spawns/" + spawn_name)


func spawn_point(spawn_name: String) -> Vector2:
	var n := get_node_or_null("Spawns/" + spawn_name) as Node2D
	if n == null:
		push_warning("Area: no spawn '%s'" % spawn_name)
		return Vector2.ZERO
	return n.global_position


## One of the area's actors by name (null if there's no such one).
func actor(actor_name: String) -> Node2D:
	return get_node_or_null("Actors/" + actor_name) as Node2D


func persist_key(n: Node) -> String:
	var pid = n.get("persist_id")
	if pid is String and pid != "":
		return id_key(pid)
	return str(get_path_to(n))


## The persist key of something with a persist_id (a zombie by name).
static func id_key(pid: String) -> String:
	return "id:" + pid


func collect_persist() -> Dictionary:
	var out: Dictionary = streamer.saved.duplicate(true)
	for n in get_tree().get_nodes_in_group("persist"):
		if is_ancestor_of(n) and not n.is_queued_for_deletion():
			out[persist_key(n)] = n.save_state()
	return out


func apply_persist(d: Dictionary) -> void:
	streamer.saved = d.duplicate(true)
	for n in get_tree().get_nodes_in_group("persist"):
		if is_ancestor_of(n):
			var k := persist_key(n)
			if streamer.saved.has(k):
				n.load_state(streamer.saved[k])


func set_lane_audio(lane: int) -> void:
	var r: Array = reverb.get(Lanes.lane_name(lane), [0.3, 0.1])
	AudioDirector.set_reverb(r[0], r[1])
