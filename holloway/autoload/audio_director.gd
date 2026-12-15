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
	# The line. Marsh's footsteps are their own sound (ch7 brings them back).
	_streams["engine"] = _to_wav(_synth_engine(), true)
	_streams["marsh_step"] = _to_wav(_synth_marsh_step())
	_streams["megaphone_on"] = _to_wav(_synth_megaphone_on())
	_streams["dry_fire"] = _to_wav(_synth_dry_fire())
	# Ringing mum from your mobile (beat a): the ringback in your ear, and her
	# voicemail's beep.
	_streams["phone_ring"] = _to_wav(_synth_phone_ring())
	_streams["phone_beep"] = _to_wav(_synth_phone_beep())
	# The radio car in the jam (ch2): its static, and the broadcast's voice
	# through a cheap speaker (the words themselves are captions).
	_streams["radio"] = _to_wav(_synth_radio(false), true)
	_streams["radio_voice"] = _to_wav(_synth_radio(true), true)
	# THE gunshot (beat e). One fixed sound, never a variant: it comes back.
	_streams["gunshot_jamie"] = _to_wav(_synth_gunshot(1414, 1.0))
	# The camp's alarm (ch3): a hand-cranked wail, rising and falling.
	_streams["siren"] = _to_wav(_synth_siren(), true)
	for k in _streams:
		_streams[k] = [_streams[k]]
	# Every other gunshot: a few variants, never the same one twice running.
	var shots := []
	for seed in [201, 202, 203, 204]:
		shots.append(_to_wav(_synth_gunshot(seed, 0.6)))
	_streams["gunshot"] = shots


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


## A gunshot in a street: a crack, a low boom that drops, the body of it, and
## the slap back off the houses (echo: 0..1, how long the street rings). Its
## own seeded generator, so the same seed is the same shot every launch.
func _synth_gunshot(seed: int, echo: float) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var dur := 0.7 + echo * 1.1
	var dry := _buffer(0.5)
	var lp := 0.0
	var lp2 := 0.0
	var phase := 0.0
	var boom_hz := r.randf_range(95.0, 125.0)
	var body_k := r.randf_range(0.10, 0.16)
	for i in dry.size():
		var t := float(i) / RATE
		var n := r.randf_range(-1.0, 1.0)
		lp += (n - lp) * body_k
		lp2 += (lp - lp2) * 0.04
		var crack := n * exp(-t * 900.0) * 1.4
		phase += lerpf(boom_hz, 38.0, minf(1.0, t / 0.18)) / RATE
		var boom := sin(TAU * phase) * exp(-t * 11.0) * 0.9
		var body := lp * exp(-t * 16.0) * 1.6 + lp2 * exp(-t * 6.0) * 1.2
		dry[i] = crack + boom + body
	var s := _buffer(dur)
	for i in dry.size():
		s[i] = dry[i]
	# Reflections: each later, duller and quieter, a touch of random in when.
	var slaps := [[0.09, 0.42], [0.21, 0.3], [0.38, 0.2], [0.62, 0.12], [0.95, 0.07]]
	for sl in slaps:
		var at := int((float(sl[0]) * (0.6 + echo * 0.6) + r.randf_range(-0.01, 0.01)) * RATE)
		var g: float = float(sl[1]) * (0.5 + echo * 0.5)
		var f := 0.0
		for i in dry.size():
			var j := at + i
			if j >= s.size():
				break
			f += (dry[i] - f) * 0.08            # the far walls eat the top end
			s[j] += f * g
	# A low roll under it all, dying away.
	var roll := 0.0
	for i in s.size():
		var t := float(i) / RATE
		roll += (r.randf_range(-1.0, 1.0) - roll) * 0.006
		s[i] += roll * 2.2 * exp(-t * (3.0 - echo * 1.4)) * minf(1.0, t / 0.03)
	var peak := 0.0
	for v in s:
		peak = maxf(peak, absf(v))
	for i in s.size():
		s[i] = s[i] / maxf(peak, 0.001) * 0.95
	return s


## A diesel idling, 2 s seamless loop: a 26 Hz firing pulse (whole cycles in
## 2 s) and its harmonics, a mechanical rattle riding on it. The ends are
## crossfaded so the noise in it doesn't click at the seam.
func _synth_engine() -> PackedFloat32Array:
	var n := int(RATE * 2.0)
	var m := int(RATE * 0.25)
	var b := PackedFloat32Array()
	b.resize(n + m)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var fire := 0.6 + 0.4 * sin(TAU * 26.0 * t)
		lp += (_noise() - lp) * 0.08
		b[i] = (sin(TAU * 26.0 * t) * 0.35 + sin(TAU * 52.0 * t) * 0.25 + sin(TAU * 78.0 * t) * 0.12
				+ sin(TAU * 130.0 * t) * 0.05 + lp * 0.9) * fire * 0.8
	var s := _buffer(2.0)
	for i in n:
		s[i] = b[i]
	for i in m:
		var k := float(i) / m
		s[i] = b[i] * k + b[n + i] * (1.0 - k)
	return s


## Marsh's footstep: a hard boot heel on tarmac. A sharp click, a low knock,
## the leather, and a short ring off the houses. Measured; never hurried.
func _synth_marsh_step() -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var s := _buffer(0.45)
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var n := r.randf_range(-1.0, 1.0)
		lp += (n - lp) * 0.2
		var click := (sin(TAU * 1850.0 * t) * 0.5 + n * 0.5) * exp(-t * 260.0) * 0.9
		var knock := sin(TAU * 72.0 * t) * exp(-t * 38.0) * 0.8
		var scuff := lp * exp(-t * 30.0) * 0.7
		s[i] = click + knock + scuff
	# The ring: one soft reflection.
	var d := int(0.085 * RATE)
	for i in range(s.size() - 1, d - 1, -1):
		s[i] += s[i - d] * 0.25
	return s


## A megaphone switched on: the switch, a hiss, a whine of feedback that
## swells and is cut.
func _synth_megaphone_on() -> PackedFloat32Array:
	var s := _buffer(0.6)
	var phase := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var click := _noise() * exp(-t * 400.0) * 0.8
		var hiss := _noise() * 0.06 * minf(1.0, t / 0.05)
		phase += (2150.0 + sin(t * 31.0) * 25.0) / RATE
		var swell := clampf((t - 0.08) / 0.35, 0.0, 1.0)
		var whine := sin(TAU * phase) * swell * swell * 0.45 if t < 0.48 else 0.0
		s[i] = click + hiss + whine
	return s


## The camp's siren, a 4 s seamless loop: one slow wail up and down (the
## pitch swings round a mean of 620 Hz, so the phase comes back to a whole
## number of cycles at the loop point), a little square-ish edge from two
## overtones, and the rattle of the horn.
func _synth_siren() -> PackedFloat32Array:
	var s := _buffer(4.0)
	var phase := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var f := 620.0 - 240.0 * cos(TAU * t / 4.0)
		phase += f / RATE
		var x := sin(TAU * phase) + 0.32 * sin(TAU * phase * 2.0) + 0.14 * sin(TAU * phase * 3.0)
		var rattle := 1.0 + 0.08 * sin(TAU * 31.0 * t)
		s[i] = x * 0.26 * rattle
	return s


## An empty gun: the hammer falls on nothing. Two small metal clicks.
func _synth_dry_fire() -> PackedFloat32Array:
	var s := _buffer(0.12)
	for i in s.size():
		var t := float(i) / RATE
		var a := exp(-t * 500.0)
		var b := exp(-maxf(0.0, t - 0.03) * 600.0) * (1.0 if t >= 0.03 else 0.0)
		s[i] = (sin(TAU * 3200.0 * t) * 0.6 + _noise() * 0.4) * (a + b * 0.7) * 0.7
	return s


## The UK ringback tone, heard in your ear: burr-burr (400 + 450 Hz, 0.4 s
## on, 0.2 off, 0.4 on), thin and boxy like a phone speaker. One cycle; the
## sequence leaves the gaps.
func _synth_phone_ring() -> PackedFloat32Array:
	var s := _buffer(1.05)
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var on := (t < 0.4) or (t >= 0.6 and t < 1.0)
		if not on:
			s[i] = _noise() * 0.004
			continue
		var tt := t if t < 0.4 else t - 0.6
		var env := minf(1.0, tt / 0.01) * minf(1.0, (0.4 - tt) / 0.01)
		var v := (sin(TAU * 400.0 * t) + sin(TAU * 450.0 * t)) * 0.5
		v = clampf(v * 1.6, -1.0, 1.0)            # the cheap speaker clips it
		lp += (v - lp) * 0.35
		s[i] = (v - lp * 0.6) * env * 0.32 + _noise() * 0.004
	return s


## A voicemail beep: one flat 1 kHz tone.
func _synth_phone_beep() -> PackedFloat32Array:
	var s := _buffer(0.4)
	for i in s.size():
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.006) * minf(1.0, (0.4 - t) / 0.006)
		s[i] = sin(TAU * 1000.0 * t) * env * 0.3
	return s


## A car radio left on, 3 s seamless loop. Static: band-passed noise that
## swells and fades (whole cycles in 3 s) with a few crackles. voice = a man
## talking under it, flat and measured: a buzz at 110 Hz whose harmonics are
## weighted by a moving "vowel", chopped into syllables, through a speaker
## that clips and has no bass. The ends are crossfaded.
func _synth_radio(voice: bool) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = 3800
	var n := int(RATE * 3.0)
	var m := int(RATE * 0.25)
	var b := PackedFloat32Array()
	b.resize(n + m)
	var lp := 0.0
	var lp2 := 0.0
	var hp := 0.0
	var pops: Array[float] = []
	for k in 7:
		pops.append(r.randf_range(0.0, 3.25))
	# Syllables: start time, length, vowel (0..1), stress.
	var syl: Array = []
	var t0 := 0.1
	while t0 < 3.25:
		var ln := r.randf_range(0.11, 0.24)
		syl.append([t0, ln, r.randf(), r.randf_range(0.6, 1.0)])
		t0 += ln + (r.randf_range(0.25, 0.45) if r.randf() < 0.18 else r.randf_range(0.02, 0.07))
	var si := 0
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var x := r.randf_range(-1.0, 1.0)
		lp += (x - lp) * 0.35
		lp2 += (lp - lp2) * 0.04
		var swell := 0.55 + 0.25 * sin(TAU * t / 3.0) + 0.2 * sin(TAU * t * 2.0 / 3.0 + 1.3)
		var v := (lp - lp2) * 0.10 * swell
		for p0 in pops:
			var d := t - p0
			if d >= 0.0 and d < 0.012:
				v += r.randf_range(-1.0, 1.0) * 0.35 * exp(-d * 400.0)
		if voice:
			while si < syl.size() - 1 and t > syl[si][0] + syl[si][1]:
				si += 1
			var sy: Array = syl[si]
			var u: float = (t - sy[0]) / sy[1]
			var env := 0.0
			if u >= 0.0 and u <= 1.0:
				env = sin(PI * u) * sy[3]
			var f0 := 110.0 * (1.0 + 0.04 * sin(TAU * 0.7 * t) - 0.05 * u)
			ph += f0 / RATE
			var vow: float = sy[2]
			var f1 := lerpf(300.0, 750.0, vow)
			var f2 := lerpf(2200.0, 1100.0, vow)
			var buzz := 0.0
			for h in range(2, 24):
				var fh := f0 * h
				var w := exp(-pow((fh - f1) / 160.0, 2.0)) + 0.6 * exp(-pow((fh - f2) / 260.0, 2.0))
				buzz += sin(TAU * ph * h) * w
			v += clampf(buzz * env * 0.22, -0.3, 0.3)
		hp += (v - hp) * 0.08          # no bass in a car's door speaker
		b[i] = clampf((v - hp) * 1.4, -0.6, 0.6)
	var s := _buffer(3.0)
	for i in n:
		s[i] = b[i]
	for i in m:
		var k := float(i) / m
		s[i] = b[i] * k + b[n + i] * (1.0 - k)
	return s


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
