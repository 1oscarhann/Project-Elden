class_name RadioBroadcast
extends Node2D
## A car radio left on in the jam: the line's broadcast on a loop. Static
## you hear from a way off; come close (same lane, within `range_px`) and the
## words come through as captions (`sequence` in `dialogue`: the chapter's
## file if ""), over and over with a gap. Walk away and the words stop mid-
## line; the static stays. It never talks over a scripted scene or your phone,
## and it waits for other captions to finish.

@export var dialogue := ""
@export var sequence := "broadcast"
@export var range_px := 150.0
## Seconds of static between one broadcast and the next.
@export var gap := 3.5
@export var volume_db := -9.0

var _static: AudioStreamPlayer2D
var _voice: AudioStreamPlayer2D
var _talking := false
var _gap_t := 0.0
var _player: Player


func _ready() -> void:
	add_to_group("radios")
	_static = _player_for("radio", volume_db)
	_voice = _player_for("radio_voice", volume_db + 2.0)
	CaptionManager.sequence_finished.connect(_on_finished)


func _exit_tree() -> void:
	if _talking:
		CaptionManager.drop(_dialogue(), sequence)
	if CaptionManager.sequence_finished.is_connected(_on_finished):
		CaptionManager.sequence_finished.disconnect(_on_finished)


func is_talking() -> bool:
	return _talking


func _player_for(sound: String, db: float) -> AudioStreamPlayer2D:
	var p := AudioStreamPlayer2D.new()
	p.stream = AudioDirector.get_stream(sound)
	p.volume_db = db
	p.max_distance = range_px * 3.0
	p.attenuation = 1.8
	p.bus = AudioDirector.WORLD_BUS
	add_child(p)
	if sound == "radio":
		p.play()
	return p


func _dialogue() -> String:
	return dialogue if dialogue != "" else str(ChapterManager.current().get("dialogue", ""))


## Close enough to make out the words, and nothing else wants the captions.
func in_earshot() -> bool:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if _player == null or _player.state == Player.State.DEAD:
		return false
	if Lanes.of(_player.global_position.y) != Lanes.of(global_position.y):
		return false
	if absf(_player.global_position.x - global_position.x) > range_px:
		return false
	return _player.phone == null or not _player.phone.is_up()


func _process(delta: float) -> void:
	var near := in_earshot()
	var seq := get_tree().get_first_node_in_group("sequences") as SequencePlayer
	if seq != null and seq.is_playing():
		near = false
	if _talking and not near:
		_stop()
	elif not _talking and near:
		_gap_t -= delta
		if _gap_t <= 0.0 and not CaptionManager.is_busy() and CaptionManager.play(_dialogue(), sequence):
			_talking = true
			_voice.play()
	elif not near:
		_gap_t = minf(_gap_t, 0.6)


func _stop() -> void:
	_talking = false
	_voice.stop()
	CaptionManager.drop(_dialogue(), sequence)
	_gap_t = 0.6


func _on_finished(dialogue_id: String, key: String) -> void:
	if _talking and dialogue_id == _dialogue() and key == sequence:
		_talking = false
		_voice.stop()
		_gap_t = gap
