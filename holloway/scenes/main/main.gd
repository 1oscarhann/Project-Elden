extends Node2D
## The game scene. Holds the World (the current area + the player), the camera, the
## post effects and the UI, and runs the flow between them:
##   new game   ChapterManager.start -> title card (black) -> load the area
##              behind it -> card lifts -> auto-save -> the chapter's captions
##   continue   SaveManager's pending save -> load the area -> put everything
##              back -> fade in (-> the chapter's opening again, if that save
##              is from before it finished)
##   death      "you turned." -> back to the newest save
##   sequences  scripted scenes (SequencePlayer, a child): a chapter can open
##              with one ("sequence" in chapters.json) instead of captions
##   jamie      if the area has a "jamie" spawn point, he's there at chapter
##              start, following you (spawn_companion). He's saved with you.
## SaveManager calls collect_save() here.

const PLAYER := preload("res://scenes/player/player.tscn")
const COMPANION := preload("res://scenes/human/jamie.tscn")

@onready var world: Node2D = $World
@onready var camera: CinematicCamera = $Camera
@onready var ui: CanvasLayer = $UI
@onready var post_fx: CanvasLayer = $PostFX

var area: Area = null
var player: Player = null
## Jamie (a Human with a Companion brain), when he's with you.
var companion: Human = null
var sequences: SequencePlayer
var _chapter := {}


func _ready() -> void:
	SaveManager.world = self
	SaveManager.blocked = 0
	sequences = SequencePlayer.new()
	sequences.name = "Sequences"
	sequences.main = self
	add_child(sequences)
	AudioDirector.set_world_silent(false)
	ChapterManager.chapter_started.connect(_on_chapter_started)
	ui.death_done.connect(_after_death)
	ui.pause_save.connect(func(): SaveManager.save("manual"))
	ui.pause_load.connect(func(): SaveManager.load_slot())
	ui.pause_quit.connect(func():
		get_tree().paused = false
		get_tree().change_scene_to_file(SaveManager.TITLE_SCENE))
	var pending := SaveManager.take_pending()
	if pending.has("world"):
		_load_save(pending)
	else:
		ChapterManager.start(ChapterManager.current_id if ChapterManager.current_id != "" else ChapterManager.first_id())


func _physics_process(_delta: float) -> void:
	if area != null and player != null:
		area.streamer.update(player.global_position.x)


# ------------------------------------------------------------------ chapters

func _on_chapter_started(c: Dictionary) -> void:
	_chapter = c
	CaptionManager.clear()
	if player != null:
		player.set_control(false)
	ui.title_card.play(ChapterManager.card_heading(c), ChapterManager.card_title(c))
	await ui.title_card.covered
	if str(c.get("area", "")) == "":
		push_warning("Main: chapter %s has no area yet" % c.id)
		return
	_load_area(str(c.area))
	_spawn_player(area.spawn_point(str(c.get("spawn", "start"))))
	if area.has_spawn("jamie"):
		spawn_companion(area.spawn_point("jamie"))
	else:
		despawn_companion()
	player.set_control(false)
	await ui.title_card.finished
	player.set_control(true)
	SaveManager.autosave()
	if str(c.get("sequence", "")) != "":
		sequences.play(str(c.sequence))
	elif str(c.get("dialogue", "")) != "" and str(c.get("intro", "")) != "":
		CaptionManager.play(str(c.dialogue), str(c.intro))


# ------------------------------------------------------------------ world

func _load_area(path: String) -> void:
	if area != null:
		area.queue_free()
		area = null
	for n in get_tree().get_nodes_in_group("dropped_items"):
		n.queue_free()
	var ps := load(path) as PackedScene
	area = ps.instantiate() as Area
	world.add_child(area)
	world.move_child(area, 0)


func _spawn_player(pos: Vector2) -> void:
	if player == null:
		player = PLAYER.instantiate()
		world.add_child(player)
		player.died.connect(_on_player_died)
		player.lane_changed.connect(_on_lane_changed)
		player.health.hurt.connect(func(a: float): post_fx.hurt(a))
		player.health.struggle_changed.connect(func(p: float):
			ui.set_struggle(p)
			post_fx.set_held(p >= 0.0))
		camera.target = player
	area.streamer.prime(pos.x)
	player.teleport(pos)
	_on_lane_changed(player.lane)
	camera.snap()


## Jamie, at `pos`, following you.
func spawn_companion(pos: Vector2) -> Human:
	if companion == null:
		companion = COMPANION.instantiate()
		world.add_child(companion)
		brain().attach(player)
	companion.place(pos)
	companion.set_facing(player.facing)
	return companion


func despawn_companion() -> void:
	if companion != null:
		player.hand_mode = false
		player.hand_joined = false
		companion.queue_free()
		companion = null


func brain() -> Companion:
	return companion.get_node("Companion") as Companion if companion != null else null


func _on_lane_changed(lane: int) -> void:
	if area != null:
		area.set_lane_audio(lane)
	post_fx.set_lane(lane)


# ------------------------------------------------------------------ death

func _on_player_died(cause: String) -> void:
	player.set_control(false)
	AudioDirector.set_world_silent(true)
	ui.show_death(cause)


func _after_death() -> void:
	AudioDirector.set_world_silent(false)
	if not SaveManager.load_slot():
		SaveManager.new_game()


# ------------------------------------------------------------------ saving

func collect_save() -> Dictionary:
	var dropped := []
	for n in get_tree().get_nodes_in_group("dropped_items"):
		var pk := n as Pickup
		if pk != null and not pk.is_queued_for_deletion():
			dropped.append({"item": pk.item, "pos": SaveManager.v2a(pk.global_position)})
	return {
		"area": area.scene_file_path if area != null else "",
		"player": player.save_state() if player != null else {},
		"persist": area.collect_persist() if area != null else {},
		"companion": brain().save_state() if companion != null else {},
		"dropped": dropped,
	}


func _load_save(d: Dictionary) -> void:
	var w: Dictionary = d.get("world", {})
	_chapter = ChapterManager.current()
	_load_area(str(w.get("area", _chapter.get("area", ""))))
	var pd: Dictionary = w.get("player", {})
	_spawn_player(SaveManager.a2v(pd.get("pos"), area.spawn_point("start")))
	player.load_state(pd)
	var cd: Dictionary = w.get("companion", {})
	if cd.is_empty():
		despawn_companion()
	else:
		spawn_companion(SaveManager.a2v(cd.get("pos"), player.global_position))
		brain().load_state(cd)
	area.apply_persist(w.get("persist", {}))
	var scene := preload("res://scenes/props/pickup.tscn")
	for it in w.get("dropped", []):
		var pk: Pickup = scene.instantiate()
		pk.item = str(it.item)
		pk.dropped = true
		world.add_child(pk)
		pk.global_position = SaveManager.a2v(it.pos)
	camera.snap()
	ui.fade_in(0.9)
	# Saved before the chapter's opening scene finished (the chapter-start
	# autosave): it plays again.
	var opening := str(_chapter.get("sequence", ""))
	if opening != "" and not ChapterManager.has_flag("done_" + opening):
		sequences.play(opening)
