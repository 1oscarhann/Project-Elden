class_name ChunkStreamer
extends Node
## Keeps the chunks around the player loaded: their chunk and one each side, requested
## on a background thread (ResourceLoader.load_threaded_request) well before
## they get there; anything two or more chunks away is saved and freed.
##
## Roamers (zombies) that have wandered out of their own chunk are moved into
## the loaded chunk they're standing in before theirs unloads, so nothing
## chasing you vanishes. prime() loads synchronously (start / load a save).

const RADIUS := 1

## persist key -> state, for nodes whose chunk isn't loaded (Area merges this).
var saved := {}
var loaded := {}          # index -> Node2D
var _requested := {}      # index -> path

@onready var area: Area = owner


## Load what's needed around x right now (blocking). For spawning.
func prime(x: float) -> void:
	var c := area.chunk_index(x)
	for i in range(c - RADIUS, c + RADIUS + 1):
		if i >= 0 and i < area.chunk_count and not loaded.has(i):
			var ps := load(area.chunk_path(i)) as PackedScene
			if ps != null:
				_add(i, ps)
	_requested.clear()


func update(x: float) -> void:
	var c := area.chunk_index(x)
	for i in range(c - RADIUS, c + RADIUS + 1):
		if i < 0 or i >= area.chunk_count or loaded.has(i):
			continue
		var path := area.chunk_path(i)
		if not _requested.has(i):
			if ResourceLoader.load_threaded_request(path) == OK:
				_requested[i] = path
			continue
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_requested.erase(i)
			_add(i, ResourceLoader.load_threaded_get(path) as PackedScene)
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_requested.erase(i)
			push_warning("ChunkStreamer: couldn't load %s" % path)
	for i in loaded.keys():
		if absi(i - c) > RADIUS:
			_unload(i)


func _add(i: int, ps: PackedScene) -> void:
	if ps == null or loaded.has(i):
		return
	var chunk := ps.instantiate() as Node2D
	chunk.name = "chunk_%d" % i
	area.chunks.add_child(chunk)
	loaded[i] = chunk
	for n in get_tree().get_nodes_in_group("persist"):
		if chunk.is_ancestor_of(n):
			var k := area.persist_key(n)
			if saved.has(k):
				n.load_state(saved[k])
				saved.erase(k)


func _unload(i: int) -> void:
	var chunk: Node2D = loaded[i]
	loaded.erase(i)
	for n in get_tree().get_nodes_in_group("roamers"):
		if chunk.is_ancestor_of(n):
			var j := area.chunk_index((n as Node2D).global_position.x)
			if j != i and loaded.has(j):
				n.reparent(loaded[j])
	for n in get_tree().get_nodes_in_group("persist"):
		if chunk.is_ancestor_of(n):
			saved[area.persist_key(n)] = n.save_state()
	chunk.queue_free()
