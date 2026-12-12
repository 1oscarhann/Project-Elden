extends Node
## Settings (autoload): the player's settings, kept in user://settings.cfg.
##
##   [audio]  master, effects, ambience, zombies    0..1, one audio bus each
##   [video]  fullscreen, vsync, brightness, brightness_set
##   [game]   text_size ("normal" / "large"), screen_shake
##   [keys]   action -> the events bound to it (rebinding writes the InputMap
##            and this file; the controls panel and CONTROLS.md read the
##            InputMap, so they follow on their own)
##
## Kept from Night Shift. Brightness is a post-process on the FINAL image (a
## gamma curve on a layer over everything); a gamma curve keeps black black,
## so the dark between the lights stays dark whatever the slider says.

signal changed(key: String)

const PATH := "user://settings.cfg"
## The gamma range of the brightness slider (1.0 = untouched).
const BRIGHTNESS_MIN := 0.5
const BRIGHTNESS_MAX := 2.0
const VOLUME_BUSES := {"master": &"Master", "effects": &"Effects", "ambience": &"Ambience", "zombies": &"Zombies"}
## The actions the player can rebind, in the order the keys screen lists them.
const REBINDABLE := ["move_left", "move_right", "move_up", "move_down", "sprint", "crouch", "jump",
		"interact", "attack", "aim", "phone", "pause"]
const ACTION_NAMES := {
	"move_left": "walk left", "move_right": "walk right", "move_up": "up (climb, ladders, stairs)",
	"move_down": "down (ladders, stairs, drop)", "sprint": "sprint (loud) / hold your breath",
	"crouch": "sneak", "jump": "climb / vault", "interact": "use / door / hide / pick up",
	"attack": "swing", "aim": "aim a throw (release to throw)", "phone": "ring mum", "pause": "pause",
}

var volume := {"master": 1.0, "effects": 1.0, "ambience": 1.0, "zombies": 1.0}
var fullscreen := false
var vsync := true
var brightness := 1.0
## False until the player has been through the brightness screen once.
var brightness_set := false
var text_size := "normal"
var screen_shake := true

## The credits have been seen to the end once (they can't be skipped till then).
var credits_seen := false

var _default_keys := {}          # action -> Array[InputEvent], the project's own
var _gamma_layer: CanvasLayer
var _gamma_mat: ShaderMaterial


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Nothing ever falls back to Godot's smooth default font (art pass 2).
	ThemeDB.fallback_font = load("res://fonts/PixelifySans.ttf")
	ThemeDB.fallback_font_size = 11
	for a: String in REBINDABLE:
		if InputMap.has_action(a):
			_default_keys[a] = InputMap.action_get_events(a).duplicate()
	_build_gamma()
	load_settings()
	apply_all()
	apply_window_title()


# ---------------------------------------------------------------- file

func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	for k: String in volume:
		volume[k] = clampf(float(cf.get_value("audio", k, volume[k])), 0.0, 1.0)
	fullscreen = bool(cf.get_value("video", "fullscreen", fullscreen))
	vsync = bool(cf.get_value("video", "vsync", vsync))
	brightness = clampf(float(cf.get_value("video", "brightness", brightness)), BRIGHTNESS_MIN, BRIGHTNESS_MAX)
	brightness_set = bool(cf.get_value("video", "brightness_set", brightness_set))
	text_size = str(cf.get_value("game", "text_size", text_size))
	if not text_size in ["normal", "large"]:
		text_size = "normal"
	screen_shake = bool(cf.get_value("game", "screen_shake", screen_shake))
	credits_seen = bool(cf.get_value("progress", "credits_seen", credits_seen))
	if cf.has_section("keys"):
		for a: String in REBINDABLE:
			if not cf.has_section_key("keys", a) or not InputMap.has_action(a):
				continue
			var evs := []
			for d in cf.get_value("keys", a, []):
				var ev := _dict_to_event(d)
				if ev != null:
					evs.append(ev)
			if evs.is_empty():
				continue                     # (never leave an action with nothing)
			InputMap.action_erase_events(a)
			for ev: InputEvent in evs:
				InputMap.action_add_event(a, ev)


func save_settings() -> void:
	var cf := ConfigFile.new()
	for k: String in volume:
		cf.set_value("audio", k, snappedf(volume[k], 0.01))
	cf.set_value("video", "fullscreen", fullscreen)
	cf.set_value("video", "vsync", vsync)
	cf.set_value("video", "brightness", snappedf(brightness, 0.01))
	cf.set_value("video", "brightness_set", brightness_set)
	cf.set_value("game", "text_size", text_size)
	cf.set_value("game", "screen_shake", screen_shake)
	cf.set_value("progress", "credits_seen", credits_seen)
	for a: String in REBINDABLE:
		if not InputMap.has_action(a):
			continue
		var list := []
		for ev in InputMap.action_get_events(a):
			var d := _event_to_dict(ev)
			if not d.is_empty():
				list.append(d)
		cf.set_value("keys", a, list)
	cf.save(PATH)


func _event_to_dict(ev: InputEvent) -> Dictionary:
	if ev is InputEventKey:
		var k := ev as InputEventKey
		return {"key": int(k.physical_keycode if k.physical_keycode != 0 else k.keycode)}
	if ev is InputEventMouseButton:
		return {"mouse": int((ev as InputEventMouseButton).button_index)}
	if ev is InputEventJoypadButton:
		return {"pad": int((ev as InputEventJoypadButton).button_index)}
	if ev is InputEventJoypadMotion:
		var jm := ev as InputEventJoypadMotion
		return {"axis": int(jm.axis), "dir": signf(jm.axis_value)}
	return {}


func _dict_to_event(d) -> InputEvent:
	if not (d is Dictionary):
		return null
	if d.has("key"):
		var k := InputEventKey.new()
		k.physical_keycode = int(d.key) as Key
		return k
	if d.has("mouse"):
		var m := InputEventMouseButton.new()
		m.button_index = int(d.mouse) as MouseButton
		return m
	if d.has("pad"):
		var b := InputEventJoypadButton.new()
		b.button_index = int(d.pad) as JoyButton
		return b
	if d.has("axis"):
		var a := InputEventJoypadMotion.new()
		a.axis = int(d.axis) as JoyAxis
		a.axis_value = float(d.get("dir", 1.0))
		return a
	return null


# ---------------------------------------------------------------- apply

func apply_all() -> void:
	for k: String in volume:
		_apply_volume(k)
	_apply_window()
	_apply_brightness()


func mark_credits_seen() -> void:
	credits_seen = true
	save_settings()


func window_title() -> String:
	return String(ProjectSettings.get_setting("application/config/name"))


func apply_window_title() -> void:
	var t := window_title()
	DisplayServer.window_set_title(t)
	if get_tree() != null and get_tree().root != null:
		get_tree().root.title = t


func set_volume(which: String, v: float) -> void:
	volume[which] = clampf(v, 0.0, 1.0)
	_apply_volume(which)
	save_settings()
	changed.emit("volume_" + which)


func _apply_volume(which: String) -> void:
	var idx := AudioServer.get_bus_index(VOLUME_BUSES[which])
	if idx == -1:
		return
	var v: float = volume[which]
	AudioServer.set_bus_volume_db(idx, linear_to_db(v) if v > 0.001 else -80.0)
	AudioServer.set_bus_mute(idx, v <= 0.001)


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply_window()
	save_settings()
	changed.emit("fullscreen")


func set_vsync(on: bool) -> void:
	vsync = on
	_apply_window()
	save_settings()
	changed.emit("vsync")


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var now := DisplayServer.window_get_mode()
	var is_full := now == DisplayServer.WINDOW_MODE_FULLSCREEN or now == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if is_full != fullscreen:
		DisplayServer.window_set_mode(want)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


func set_brightness(v: float, save := true) -> void:
	brightness = clampf(v, BRIGHTNESS_MIN, BRIGHTNESS_MAX)
	_apply_brightness()
	if save:
		save_settings()
	changed.emit("brightness")


func mark_brightness_set() -> void:
	brightness_set = true
	save_settings()


func _apply_brightness() -> void:
	if _gamma_mat == null:
		return
	_gamma_mat.set_shader_parameter("gamma", brightness)
	# At 1.0 the layer does nothing: leave it off.
	_gamma_layer.visible = absf(brightness - 1.0) > 0.005


func set_text_size(s: String) -> void:
	text_size = s if s in ["normal", "large"] else "normal"
	save_settings()
	changed.emit("text_size")


func set_screen_shake(on: bool) -> void:
	screen_shake = on
	save_settings()
	changed.emit("screen_shake")


## The gamma layer: over everything (the game, the UI, the menus).
func _build_gamma() -> void:
	_gamma_layer = CanvasLayer.new()
	_gamma_layer.layer = 127
	_gamma_layer.name = "Brightness"
	add_child(_gamma_layer)
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gamma_mat = ShaderMaterial.new()
	_gamma_mat.shader = preload("res://scenes/ui/brightness.gdshader")
	rect.material = _gamma_mat
	_gamma_layer.add_child(rect)
	_gamma_layer.visible = false


# ---------------------------------------------------------------- keys

func action_name(a: String) -> String:
	return str(ACTION_NAMES.get(a, a))


## The keys on `action` replace its FIRST binding with `ev` (a second key,
## like the arrow keys, stays). Anything else using `ev` gets this action's
## old key instead: a swap, so nothing is ever left unbound.
func rebind(action: String, ev: InputEvent) -> void:
	if not InputMap.has_action(action):
		return
	var evs: Array = InputMap.action_get_events(action)
	var old: InputEvent = evs[0] if evs.size() > 0 else null
	for other: String in REBINDABLE:
		if other == action or not InputMap.has_action(other):
			continue
		var oevs: Array = InputMap.action_get_events(other)
		for i in oevs.size():
			if _same(oevs[i], ev):
				InputMap.action_erase_event(other, oevs[i])
				if old != null and InputMap.action_get_events(other).is_empty():
					InputMap.action_add_event(other, old)
	# Rebuild this action: the new key first, then the rest minus duplicates.
	var rest := []
	for i in range(1, evs.size()):
		if not _same(evs[i], ev):
			rest.append(evs[i])
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, ev)
	for e: InputEvent in rest:
		InputMap.action_add_event(action, e)
	save_settings()
	changed.emit("keys")


func reset_keys() -> void:
	for a: String in _default_keys:
		InputMap.action_erase_events(a)
		for ev: InputEvent in _default_keys[a]:
			InputMap.action_add_event(a, ev)
	save_settings()
	changed.emit("keys")


func _same(a: InputEvent, b: InputEvent) -> bool:
	var da := _event_to_dict(a)
	return not da.is_empty() and da == _event_to_dict(b)
