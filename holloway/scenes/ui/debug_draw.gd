extends Node2D
## F3: the systems made visible, drawn in the world.
##   noises         rings at their radius (fading), labelled by kind
##   zombies        state, awareness, sight range toward the player
##   lanes          which lane the player is in, how lit they are
## Off by default.

var on := false


func _ready() -> void:
	z_index = 100
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		on = not on
		queue_redraw()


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
	if p != null:
		var t := "%s  lit %.2f  vis %.2f  %s" % [Lanes.lane_name(p.lane), p.lit, p.visibility(),
				Player.State.keys()[p.state].to_lower()]
		draw_string(font, p.global_position + Vector2(-30, -44), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.6, 1, 0.6))
