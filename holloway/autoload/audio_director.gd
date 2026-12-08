extends Node
## AudioDirector (autoload). Kept from Night Shift, trimmed for hold my hand.
##
## A sound NAME maps to a list of variants. Recordings live in res://audio/
## (see FILES); every play picks one variant at random, never the same one twice
## in a row. Names with no files fall back to a sound synthesised at startup.
##
## Buses (the volume sliders are the three categories, each feeds Master):
##   Effects / Ambience / Zombies         the categories
##   World / WorldAmbience / WorldZombies positional sounds, with a reverb that
##                                        changes per space (street, house, cellar)
##   Distant  (-> Zombies)                far-off moans: low-passed, big tail
##   Muffled  (-> Zombies)                heard through a wall / floor (another lane)
##
## Everything positional goes through play_at(), so the player can locate a
## zombie by ear. Noise for the AI is a separate thing: NoiseManager.

const RATE := 22050
const EFFECTS_BUS := &"Effects"
const AMBIENCE_BUS := &"Ambience"
const ZOMBIE_BUS := &"Zombies"
const WORLD_BUS := &"World"
const AMB_WORLD_BUS := &"WorldAmbience"
const ZOMBIE_WORLD_BUS := &"WorldZombies"
const DISTANT_BUS := &"Distant"
const MUFFLED_BUS := &"Muffled"

const ENGINE := "res://audio/engine/"
const ZOMBIE := "res://audio/creature/"
## name -> recordings (Night Shift's creature pack, reused for the infected).
const FILES := {
	"hum": [ENGINE + "hum.ogg"],
	"drip": [ENGINE + "drip_1.ogg", ENGINE + "drip_2.ogg", ENGINE + "drip_3.ogg", ENGINE + "drip_4.ogg"],
	"tap": [ENGINE + "tap_1.ogg", ENGINE + "tap_2.ogg", ENGINE + "tap_3.ogg"],
	"caught": [ENGINE + "caught.ogg"],
	"groan": [ZOMBIE + "creature_gurgle_1.ogg", ZOMBIE + "creature_gurgle_2.ogg", ZOMBIE + "creature_gurgle_3.ogg"],
	"growl": [ZOMBIE + "creature_growl_1.ogg", ZOMBIE + "creature_growl_2.ogg", ZOMBIE + "creature_growl_3.ogg"],
	"notice": [ZOMBIE + "wail_notice_sting.ogg"],
	"breath_fast": [ZOMBIE + "creature_breath_fast.ogg"],
	"wheeze": [ZOMBIE + "creature_wheeze.ogg"],
	"drag": [ZOMBIE + "creature_drag.ogg"],
	"moan_distant": [ZOMBIE + "creature_moan_distant.ogg"],
	"wail_distant": [ZOMBIE + "wail_distant.ogg"],
	"through_wall": [ZOMBIE + "wail_through_wall.ogg"],
}
const LOOPS := ["hum", "drag", "drone"]
const DISTANT := ["moan_distant", "wail_distant"]
const ZOMBIE_SOUNDS := ["groan", "growl", "notice", "breath_fast", "wheeze", "drag", "moan_distant",
		"wail_distant", "through_wall", "z_step"]
const AMBIENCE_SOUNDS := ["hum", "drip", "drone", "heartbeat", "breath_in", "breath_out", "creak"]

const DRONE_MIN_DB := -42.0
const DRONE_MAX_DB := -12.0
## 0..1: how close things are. The player's threat sense sets it each frame.
var tension := 0.0

var _streams: Dictionary = {}
var _last: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _drone: AudioStreamPlayer
var _drone_hush := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 1337
	_setup_buses()
	_build_library()
	_load_files()
	_drone = AudioStreamPlayer.new()
	_drone.stream = get_stream("drone")
	_drone.volume_db = -80.0
	_drone.bus = AMBIENCE_BUS
	add_child(_drone)
	_drone.play()
	get_tree().node_added.connect(_on_node_added)


## Anything that plays straight to Master counts as an effect.
func _on_node_added(n: Node) -> void:
	if (n is AudioStreamPlayer or n is AudioStreamPlayer2D) and n.bus == &"Master":
		n.bus = EFFECTS_BUS


func _process(delta: float) -> void:
	_drone_hush = maxf(0.0, _drone_hush - delta)
	var target := -80.0
	if _drone_hush <= 0.0 and tension > 0.01:
		target = lerpf(DRONE_MIN_DB, DRONE_MAX_DB, clampf(tension, 0.0, 1.0))
	var rate := 60.0 if target < _drone.volume_db else 6.0
	_drone.volume_db = move_toward(_drone.volume_db, target, rate * delta)


# --------------------------------------------------------------------------- API

func get_stream(sound: String) -> AudioStream:
	if not _streams.has(sound):
		push_warning("AudioDirector: unknown sound '%s'" % sound)
		return null
	var list: Array = _streams[sound]
	if list.size() == 1:
		return list[0]
	var i := _rng.randi() % list.size()
	if i == int(_last.get(sound, -1)):
		i = (i + 1 + _rng.randi() % (list.size() - 1)) % list.size()
	_last[sound] = i
	return list[i]


func has_sound(sound: String) -> bool:
	return _streams.has(sound)


func hush_drone(seconds: float) -> void:
	_drone_hush = maxf(_drone_hush, seconds)


## Death / title cards: every world sound stops (UI still plays).
func set_world_silent(on: bool) -> void:
	for bus: StringName in [WORLD_BUS, AMB_WORLD_BUS, ZOMBIE_WORLD_BUS, DISTANT_BUS, MUFFLED_BUS]:
		var idx := AudioServer.get_bus_index(bus)
		if idx != -1:
			AudioServer.set_bus_mute(idx, on)
	_drone_hush = 9999.0 if on else 0.0
	if on and _drone != null:
		_drone.volume_db = -80.0


func world_bus_for(sound: String) -> StringName:
	if sound in ZOMBIE_SOUNDS:
		return ZOMBIE_WORLD_BUS
	if sound in AMBIENCE_SOUNDS:
		return AMB_WORLD_BUS
	return WORLD_BUS


## A far-off moan, off to one side of `listener`.
func play_distant(sound: String, listener: Vector2, volume_db := -6.0) -> AudioStreamPlayer2D:
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	var pos := listener + Vector2(side * _rng.randf_range(260.0, 420.0), _rng.randf_range(-30.0, 30.0))
	return play_at(sound, pos, volume_db, 0.06, 1600.0)


## Fire-and-forget positional sound. muffled = true: it's in another lane
## (through a wall or a floor), so it goes through the Muffled bus.
func play_at(sound: String, pos: Vector2, volume_db := 0.0, pitch_jitter := 0.08,
		max_distance := 600.0, pitch := 1.0, muffled := false) -> AudioStreamPlayer2D:
	var stream := get_stream(sound)
	if stream == null:
		return null
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = maxf(0.05, pitch + _rng.randf_range(-pitch_jitter, pitch_jitter))
	p.max_distance = max_distance
	p.attenuation = 1.6
	p.bus = MUFFLED_BUS if muffled else world_bus_for(sound)
	if sound in DISTANT:
		p.bus = DISTANT_BUS
		p.attenuation = 0.6
	var parent: Node = get_tree().current_scene
	if parent == null:
		parent = get_tree().root
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()
	return p


func play_ui(sound: String, volume_db := 0.0) -> AudioStreamPlayer:
	var stream := get_stream(sound)
	if stream == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	p.bus = ZOMBIE_BUS if sound in ZOMBIE_SOUNDS else (AMBIENCE_BUS if sound in AMBIENCE_SOUNDS else EFFECTS_BUS)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p


## The world buses' reverb (street: small and wet; house: dry; cellar: boomy).
func set_reverb(room_size: float, wet: float) -> void:
	for bus: StringName in [WORLD_BUS, AMB_WORLD_BUS, ZOMBIE_WORLD_BUS]:
		var idx := AudioServer.get_bus_index(bus)
		if idx == -1:
			continue
		var reverb := AudioServer.get_bus_effect(idx, 0) as AudioEffectReverb
		if reverb:
			reverb.room_size = room_size
			reverb.wet = wet


# ------------------------------------------------------------------------- setup

func _add_bus(bus_name: StringName, send: StringName) -> int:
	var idx := AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, send)
	return idx


func _setup_buses() -> void:
	if AudioServer.get_bus_index(WORLD_BUS) != -1:
		return
	_add_bus(EFFECTS_BUS, &"Master")
	_add_bus(AMBIENCE_BUS, &"Master")
	_add_bus(ZOMBIE_BUS, &"Master")
	for pair in [[WORLD_BUS, EFFECTS_BUS], [AMB_WORLD_BUS, AMBIENCE_BUS], [ZOMBIE_WORLD_BUS, ZOMBIE_BUS]]:
		var idx := _add_bus(pair[0], pair[1])
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.3
		reverb.damping = 0.6
		reverb.spread = 0.8
		reverb.dry = 1.0
		reverb.wet = 0.1
		AudioServer.add_bus_effect(idx, reverb)
	var d := _add_bus(DISTANT_BUS, ZOMBIE_BUS)
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 700.0
	lp.resonance = 0.4
	AudioServer.add_bus_effect(d, lp)
	var far := AudioEffectReverb.new()
	far.room_size = 0.95
	far.damping = 0.75
	far.dry = 0.35
	far.wet = 0.75
	AudioServer.add_bus_effect(d, far)
	var m := _add_bus(MUFFLED_BUS, ZOMBIE_BUS)
	AudioServer.set_bus_volume_db(m, -4.0)
	var mlp := AudioEffectLowPassFilter.new()
	mlp.cutoff_hz = 520.0
	mlp.resonance = 0.5
	AudioServer.add_bus_effect(m, mlp)


func _load_files() -> void:
	for sound: String in FILES:
		var list: Array = []
		for path: String in FILES[sound]:
			if not ResourceLoader.exists(path):
				continue
			var stream := load(path) as AudioStream
			if stream == null:
				continue
			if sound in LOOPS and "loop" in stream:
				stream.loop = true
			list.append(stream)
		if not list.is_empty():
			_streams[sound] = list


func _build_library() -> void:
	_streams["click"] = _to_wav(_synth_click())
	_streams["key_back"] = _to_wav(_synth_key_back())
	_streams["step"] = _to_wav(_synth_step())
	_streams["z_step"] = _to_wav(_synth_step())
	_streams["creak"] = _to_wav(_synth_creak())
	_streams["crack"] = _to_wav(_synth_crack())
	_streams["slam"] = _to_wav(_synth_slam())
	_streams["knock"] = _to_wav(_synth_knock())
	_streams["clunk"] = _to_wav(_synth_clunk())
	_streams["hum"] = _to_wav(_synth_hum(), true)
	_streams["drone"] = _to_wav(_synth_drone(), true)
	_streams["caught"] = _to_wav(_synth_caught())
	_streams["drip"] = _to_wav(_synth_drip())
	_streams["breath_in"] = _to_wav(_synth_breath(true))
	_streams["breath_out"] = _to_wav(_synth_breath(false))
	_streams["exhale"] = _to_wav(_synth_exhale())
	_streams["gasp"] = _to_wav(_synth_gasp())
	_streams["heartbeat"] = _to_wav(_synth_heartbeat())
	# New for hold my hand.
	_streams["glass"] = _to_wav(_synth_glass())
	_streams["thud"] = _to_wav(_synth_thud())
	_streams["swing"] = _to_wav(_synth_swing())
	_streams["hit"] = _to_wav(_synth_hit())
	_streams["door"] = _to_wav(_synth_door())
	_streams["land"] = _to_wav(_synth_thud())
	_streams["pickup"] = _to_wav(_synth_click())
	# Holding Jamie's hand: the game's title, so it gets its own soft sound.
	_streams["hand_take"] = _to_wav(_synth_hand(true))
	_streams["hand_let"] = _to_wav(_synth_hand(false))
	for k in _streams:
		_streams[k] = [_streams[k]]


# --------------------------------------------------------------------- synthesis
# Tiny DSP helpers: everything is noise, sines and exponential envelopes.

## A bottle smashing: a bright crack, then tinkling shards (random high pings).
func _synth_glass() -> PackedFloat32Array:
	var s := _buffer(0.9)
	var lp := 0.0
	var pings := []
	for _i in 14:
		pings.append([_rng.randf_range(0.02, 0.6), _rng.randf_range(2600.0, 6200.0), _rng.randf_range(0.2, 0.6)])
	for i in s.size():
		var t := float(i) / RATE
		var n := _noise()
		lp += (n - lp) * 0.5
		var v := (n - lp) * 1.2 * exp(-t * 30.0)
		for p in pings:
			var dt: float = t - float(p[0])
			if dt > 0.0:
				v += sin(TAU * float(p[1]) * dt) * float(p[2]) * exp(-dt * 40.0)
		s[i] = clampf(v * 0.55, -1.0, 1.0)
	return s


## A brick landing: a dull low thump and a bit of grit.
func _synth_thud() -> PackedFloat32Array:
	var s := _buffer(0.35)
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		lp += (_noise() - lp) * 0.08
		var boom := sin(TAU * (90.0 - 50.0 * t) * t) * exp(-t * 20.0)
		s[i] = clampf((boom * 1.2 + lp * 2.0 * exp(-t * 25.0)) * 0.7, -1.0, 1.0)
	return s


## A pipe through the air: band-passed noise sweeping up then down.
func _synth_swing() -> PackedFloat32Array:
	var s := _buffer(0.22)
	var lp := 0.0
	var lp2 := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var u := t / 0.22
		var cut := 0.05 + 0.25 * sin(PI * u)
		lp += (_noise() - lp) * cut
		lp2 += (lp - lp2) * 0.5
		s[i] = (lp - lp2) * 2.2 * sin(PI * u)
	return s


## Metal into a body: a short dull smack with a ring on top.
func _synth_hit() -> PackedFloat32Array:
	var s := _buffer(0.3)
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		lp += (_noise() - lp) * 0.15
		var smack := lp * 2.0 * exp(-t * 45.0)
		var ring := sin(TAU * 820.0 * t) * 0.18 * exp(-t * 18.0)
		var body := sin(TAU * 110.0 * t) * exp(-t * 28.0)
		s[i] = clampf((smack + ring + body) * 0.8, -1.0, 1.0)
	return s


## A house door: the latch, a short creak.
func _synth_door() -> PackedFloat32Array:
	var s := _buffer(0.5)
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		lp += (_noise() - lp) * 0.3
		var latch := (_noise() - lp) * exp(-t * 90.0)
		var f := 180.0 + 60.0 * sin(TAU * 7.0 * t)
		var creak := (fmod(t * f, 1.0) - 0.5) * 0.35 * clampf((t - 0.06) * 10.0, 0.0, 1.0) * exp(-t * 7.0)
		s[i] = clampf((latch * 0.8 + creak) * 0.8, -1.0, 1.0)
	return s


func _noise() -> float:
	return _rng.randf_range(-1.0, 1.0)


func _buffer(seconds: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(RATE * seconds))
	return s


## Breathing while you hide: soft filtered noise swelling in and out. In is a
## little brighter and shorter, out longer and duller.
func _synth_breath(inhale: bool) -> PackedFloat32Array:
	var dur := 0.9 if inhale else 1.2
	var s := _buffer(dur)
	var lp := 0.0
	var lp2 := 0.0
	var k := 0.10 if inhale else 0.06
	for i in s.size():
		var t := float(i) / RATE
		var env := sin(PI * t / dur)
		lp += (_noise() - lp) * k
		lp2 += (lp - lp2) * k
		s[i] = (lp - lp2 * 0.6) * env * env * 1.8
	return s


## A hand taken (or let go): a sleeve brushing a sleeve, a soft pat of skin on
## skin, and (taking it) a small breath out, like relief. Quiet on purpose.
func _synth_hand(take: bool) -> PackedFloat32Array:
	var dur := 0.55 if take else 0.32
	var s := _buffer(dur)
	var lp := 0.0
	var lp2 := 0.0
	var br := 0.0
	for i in s.size():
		var t := float(i) / RATE
		# Cloth: band-passed noise in two brushes (reach, then the grip).
		lp += (_noise() - lp) * 0.22
		lp2 += (lp - lp2) * 0.05
		var brush := exp(-pow((t - 0.04) / 0.035, 2.0)) + 0.7 * exp(-pow((t - 0.13) / 0.04, 2.0))
		var v := (lp - lp2) * brush * 0.9
		# Skin: a low, soft pat as the hands meet.
		var dt := t - 0.12
		if dt > 0.0 and take:
			v += sin(TAU * 170.0 * dt) * exp(-dt * 34.0) * 0.22
		# A small breath out.
		if take and t > 0.16:
			br += (_noise() - br) * 0.05
			var u := (t - 0.16) / (dur - 0.16)
			v += br * sin(PI * u) * sin(PI * u) * 0.5
		s[i] = clampf(v, -1.0, 1.0)
	return s


## Letting a held breath go: shaky, in little pulses.
func _synth_exhale() -> PackedFloat32Array:
	var dur := 1.0
	var s := _buffer(dur)
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		lp += (_noise() - lp) * 0.07
		var env := minf(t / 0.05, 1.0) * exp(-t * 2.6) * (0.6 + 0.4 * sin(TAU * 9.0 * t))
		s[i] = lp * env * 2.0
	return s


## A gasp: sudden, loud, a rasping inhale with a bit of voice in it.
## Your heart in a chase: lub-dub, low and thick.
func _synth_heartbeat() -> PackedFloat32Array:
	var dur := 0.55
	var s := _buffer(dur)
	for i in s.size():
		var t := float(i) / RATE
		var v := 0.0
		for beat in [[0.0, 52.0, 1.0], [0.19, 44.0, 0.7]]:
			var bt: float = t - float(beat[0])
			if bt >= 0.0:
				v += sin(TAU * float(beat[1]) * bt) * exp(-bt * 20.0) * float(beat[2]) * minf(bt / 0.004, 1.0)
		s[i] = v * 0.95
	return s


func _synth_gasp() -> PackedFloat32Array:
	var dur := 0.65
	var s := _buffer(dur)
	var lp := 0.0
	var ph := 0.0
	for i in s.size():
		var t := float(i) / RATE
		lp += (_noise() - lp) * 0.35
		ph += TAU * (190.0 + 140.0 * t) / RATE
		var env := minf(t / 0.03, 1.0) * exp(-t * 3.5)
		s[i] = (lp * 0.9 + sin(ph) * 0.25) * env
	return s


## Torch click: tiny, dry, satisfying.
func _synth_click() -> PackedFloat32Array:
	var s := _buffer(0.04)
	for i in s.size():
		var t := float(i) / RATE
		s[i] = (sin(TAU * 2300.0 * t) * 0.5 + _noise() * 0.5) * exp(-t * 170.0) * 0.6
	return s


## A heavy door slammed: a big wooden boom, the frame rattling after it.
func _synth_slam() -> PackedFloat32Array:
	var dur := 0.9
	var s := _buffer(dur)
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var n := _noise()
		lp += (n - lp) * 0.12
		var boom := sin(TAU * (70.0 - 30.0 * t) * t) * exp(-t * 7.0)
		var crack := n * exp(-t * 60.0)
		var buzz := (n - lp) * 0.2 * exp(-t * 5.0) * (0.5 + 0.5 * sin(TAU * 31.0 * t))
		s[i] = (boom * 1.1 + lp * 1.4 * exp(-t * 9.0) + crack * 0.6 + buzz) * 0.8
	return s


## The bottom text's backspace: a soft, dull key tap (no tone: never a beep).
func _synth_key_back() -> PackedFloat32Array:
	var s := _buffer(0.03)
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		lp += (_noise() - lp) * 0.35
		s[i] = lp * exp(-t * 220.0) * 0.7
	return s


## Footstep on concrete: low thump + short filtered scuff.
func _synth_step() -> PackedFloat32Array:
	var s := _buffer(0.14)
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		lp += (_noise() - lp) * 0.18
		var thump := sin(TAU * 85.0 * t) * exp(-t * 55.0) * 0.7
		s[i] = (lp * 1.5 + thump) * exp(-t * 32.0) * 0.8
	return s


## Board strain: a wobbling sawtooth groan, used when you start pulling.
func _synth_creak() -> PackedFloat32Array:
	var dur := 0.7
	var s := _buffer(dur)
	var phase := 0.0
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var f := 150.0 + 35.0 * sin(TAU * 3.0 * t) + _rng.randf_range(-8.0, 8.0)
		phase = fposmod(phase + f / RATE, 1.0)
		var saw := phase * 2.0 - 1.0
		lp += (saw - lp) * 0.25
		s[i] = lp * sin(PI * t / dur) * 0.45
	return s


## Board ripping free: splintering crackle + a wooden thunk. Loud on purpose.
func _synth_crack() -> PackedFloat32Array:
	var s := _buffer(0.5)
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var n := _noise()
		lp += (n - lp) * 0.3
		var hp := n - lp
		var crackle := 0.0
		if _rng.randf() < 0.025 * exp(-t * 6.0):
			crackle = _rng.randf_range(-1.0, 1.0)
		var thunk := sin(TAU * 130.0 * t) * exp(-t * 18.0)
		s[i] = clampf(hp * 0.55 * exp(-t * 22.0) + crackle * 0.7 + thunk * 0.6, -1.0, 1.0) * exp(-t * 4.0)
	return s


## Low electrical hum for the tunnels. 2 s loop, whole cycles of 50 Hz.
func _synth_hum() -> PackedFloat32Array:
	var s := _buffer(2.0)
	for i in s.size():
		var t := float(i) / RATE
		s[i] = sin(TAU * 50.0 * t) * 0.28 + sin(TAU * 100.0 * t) * 0.12 \
				+ sin(TAU * 150.0 * t) * 0.05 + _noise() * 0.015
	return s


## Sub-bass drone, 4 s seamless loop: two close low sines beating against each
## other (45 + 52 Hz, whole cycles in 4 s), a quiet octave so small speakers get
## a hint of it, and a slow swell. Felt more than heard.
func _synth_drone() -> PackedFloat32Array:
	var s := _buffer(4.0)
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		lp += (_noise() - lp) * 0.01
		var swell := 0.75 + 0.25 * sin(TAU * 0.25 * t)
		s[i] = (sin(TAU * 45.0 * t) * 0.45 + sin(TAU * 52.0 * t) * 0.35
				+ sin(TAU * 90.0 * t) * 0.08 + lp * 0.6) * swell
	return s


## A knock in the pipes: a dull thud ringing on in a few inharmonic metal
## partials. False alarms knock two to four times.
func _synth_knock() -> PackedFloat32Array:
	var s := _buffer(0.6)
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		lp += (_noise() - lp) * 0.2
		var thud := sin(TAU * 95.0 * t) * exp(-t * 30.0) * 0.8 + lp * exp(-t * 60.0) * 0.8
		var ring := (sin(TAU * 412.0 * t) * 0.35 + sin(TAU * 731.0 * t) * 0.22
				+ sin(TAU * 1187.0 * t) * 0.12) * exp(-t * 7.0)
		s[i] = (thud + ring) * 0.7
	return s


## Caught: a low falling boom. No scream, no gore.
func _synth_caught() -> PackedFloat32Array:
	var s := _buffer(1.4)
	var phase := 0.0
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var f := lerpf(75.0, 28.0, minf(t / 1.2, 1.0))
		phase += f / RATE
		lp += (_noise() - lp) * 0.08
		s[i] = (sin(TAU * phase) * exp(-t * 2.5) * 0.9 + lp * exp(-t * 6.0) * 1.2) * 0.9
	return s


func _synth_clunk() -> PackedFloat32Array:
	var s := _buffer(0.45)
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		lp += (_noise() - lp) * 0.12
		s[i] = (sin(TAU * 60.0 * t) * exp(-t * 14.0) + lp * exp(-t * 30.0) * 1.5) * 0.8
	return s


## Water drip: a short falling "plink".
func _synth_drip() -> PackedFloat32Array:
	var s := _buffer(0.25)
	var phase := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var f := 1500.0 * exp(-t * 14.0) + 550.0
		phase += f / RATE
		s[i] = sin(TAU * phase) * exp(-t * 22.0) * 0.5
	return s


func _to_wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav
