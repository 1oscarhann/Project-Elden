extends Node2D
## F3: the systems made visible, drawn in the world.
##   noises         rings at their radius (fading), labelled by kind
##   zombies        state, awareness, sight range toward the player
##   hordes         each pack's anchor, calm or stirred
##   lanes          which lane the player is in, how lit they are
##   soldiers       state, awareness, sight range, torch; searchlights' sweep
##                  and how long you've been in the beam; the alarm
## Off by default.
## F6 (debug builds): raise a test horde of six a little ahead of you, walking
## away from you, in your lane.
## F8 (debug builds): a soldier with a torch, patrolling a little ahead of you.

var on := false


func _ready() -> void:
	z_index = 100
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


var _hordes := 0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		on = not on
		queue_redraw()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F6 \
			and OS.is_debug_build():
		_test_horde()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8 \
			and OS.is_debug_build():
		_test_soldier()


var _soldiers := 0


## A patrolling soldier, a little ahead of you, walking a 240 px round.
func _test_soldier() -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	var area = get_tree().current_scene.get("area")
	if p == null or not (area is Area):
		return
	_soldiers += 1
	var s := (load("res://scenes/soldier/soldier.tscn") as PackedScene).instantiate() as Soldier
	s.name = "DebugSoldier%d" % _soldiers
	s.sheet = "soldier_a" if _soldiers % 2 == 1 else "soldier_b"
	var x := p.global_position.x + p.facing * 220.0
	s.route = PackedFloat32Array([x, x + p.facing * 240.0])
	s.start_facing = p.facing
	s.position = Vector2(x, p.global_position.y)
	(area as Area).add_child(s)
	CaptionManager.say("system", "[debug] a soldier, ahead of you.", 1.4)


func _test_horde() -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	var area = get_tree().current_scene.get("area")
	if p == null or not (area is Area):
		return
	_hordes += 1
	var h := Horde.new()
	h.horde_id = "debug_%d" % _hordes
	h.lane_y = p.global_position.y
	h.anchor_x = p.global_position.x + p.facing * 260.0
	h.from_x = h.anchor_x
	h.to_x = h.anchor_x + p.facing * 500.0
	h.skins = PackedStringArray(["zombie_a", "zombie_hivis", "zombie_farm", "zombie_line", "zombie_a", "zombie_farm"])
	(area as Area).add_child(h)
	CaptionManager.say("system", "[debug] a horde, ahead of you.", 1.4)


func _process(_delta: float) -> void:
	if on:
		queue_redraw()


func _draw() -> void:
	if not on:
		return
	var font := ThemeDB.fallback_font
	for n in NoiseManager.recent:
		var a := clampf(1.0 - float(n.age) / 1.5, 0.0, 1.0)
		draw_arc(n.pos, n.radius, 0.0, TAU, 48, Color(0.9, 0.9, 0.5, 0.5 * a), 1.0)
		draw_string(font, n.pos + Vector2(-10, -4), str(n.kind), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 0.6, a))
	var p := get_tree().get_first_node_in_group("player") as Player
	for z in get_tree().get_nodes_in_group("zombies"):
		var zb := z as Zombie
		if zb == null:
			continue
		var col := Color(1, 0.3, 0.3) if zb.is_hunting() else Color(0.7, 0.8, 1.0)
		var txt := "%s  %.2f" % [zb.brain.state_name(), zb.senses.awareness]
		draw_string(font, zb.global_position + Vector2(-24, -52), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
		if p != null:
			var r := zb.senses.sight_range(p)
			var from := zb.global_position + ZombieSenses.EYE
			draw_line(from, from + Vector2(r * zb.facing, 0), Color(col, 0.5), 1.0)
		draw_line(zb.global_position, zb.brain.target, Color(1, 0.5, 0.2, 0.35), 1.0)
	for h in get_tree().get_nodes_in_group("hordes"):
		var hd := h as Horde
		var at := Vector2(hd.anchor_x, hd.lane_y)
		var hc := Color(0.7, 0.8, 1.0) if hd.calm else Color(1, 0.5, 0.3)
		draw_line(at + Vector2(0, -70), at + Vector2(0, -62), hc, 1.0)
		draw_line(at + Vector2(-hd.spread * 0.5, -66), at + Vector2(hd.spread * 0.5, -66), Color(hc, 0.5), 1.0)
		draw_string(font, at + Vector2(-18, -74), "horde " + ("calm" if hd.calm else "stirred"),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, hc)
	for n in get_tree().get_nodes_in_group("soldiers"):
		var so := n as Soldier
		if so == null:
			continue
		var sc := Color(1, 0.3, 0.3) if so.is_hunting() else (Color(1, 0.8, 0.4) if so.brain.is_on_edge() else Color(0.7, 1.0, 0.8))
		var st := "%s  %.2f%s%s" % [so.brain.state_name(), so.senses.awareness, "  torch" if so.torch_is_on() else "",
				"  [scripted]" if so.scripted else ""]
		draw_string(font, so.global_position + Vector2(-30, -54), st, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, sc)
		if p != null:
			var r := so.senses.sight_range(p)
			var e := so.global_position + SoldierSenses.EYE
			draw_line(e, e + Vector2(r * so.facing, 0), Color(sc, 0.5), 1.0)
			draw_line(e + Vector2(r * so.facing, -3), e + Vector2(r * so.facing, 3), Color(sc, 0.5), 1.0)
		if so.brain.state != SoldierBrain.S.PATROL and so.brain.state != SoldierBrain.S.POST:
			draw_line(so.global_position, so.brain.target, Color(1, 0.5, 0.2, 0.35), 1.0)
		for x in so.route:
			draw_line(Vector2(x, so.home.y - 4), Vector2(x, so.home.y + 2), Color(0.7, 1.0, 0.8, 0.5), 1.0)
	for n in get_tree().get_nodes_in_group("searchlights"):
		var sl := n as Searchlight
		var g := sl.ground_y()
		var lc := Color(1, 0.3, 0.3) if sl.tracking else Color(0.9, 0.9, 1.0)
		draw_line(Vector2(sl.global_position.x + sl.sweep_from, g + 4), Vector2(sl.global_position.x + sl.sweep_to, g + 4),
				Color(lc, 0.4), 1.0)
		draw_string(font, Vector2(sl.global_position.x - 30, sl.global_position.y - 8),
				"light  %s  %.1f" % ["on you" if sl.tracking else "sweep", sl.seen], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, lc)
	for n in get_tree().get_nodes_in_group("alarm"):
		var al := n as CampAlarm
		if al != null and al.active:
			draw_string(font, al.global_position + Vector2(-20, -10), "ALARM  %.0f" % al._calm,
					HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.3, 0.3))
	if p != null:
		var t := "%s  lit %.2f  vis %.2f  %s" % [Lanes.lane_name(p.lane), p.lit, p.visibility(),
				Player.State.keys()[p.state].to_lower()]
		draw_string(font, p.global_position + Vector2(-30, -44), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.6, 1, 0.6))
