class_name Controls
extends RefCounted
## The controls, read from the real InputMap (never a hardcoded list that can
## go out of date). Used by the pause menu's Controls panel and CONTROLS.md.
## Each entry: [what, actions (their keys joined with " / "), note].

const ENTRIES := [
	["walk", ["move_left", "move_right"], ""],
	["sprint", ["sprint"], "loud: they hear it"],
	["sneak", ["crouch"], "quiet, slow"],
	["climb / vault", ["jump"], "fences, sheds, low roofs"],
	["ladders, stairs", ["move_up", "move_down"], ""],
	["doors, pick up, hide", ["interact"], "again to come out"],
	["hold jamie's hand", ["interact"], "near him; again to let go. no sprinting"],
	["hold your breath", ["sprint"], "while hidden, 4 s at most"],
	["swing", ["attack"], ""],
	["throw", ["aim"], "hold to aim, let go to throw"],
	["ring mum", ["phone"], "chapter two on. stand still; move, or again, to hang up"],
	["pause", ["pause"], "save at a safe spot, load, settings"],
]

const NAMES := {
	"Left": "left arrow", "Right": "right arrow", "Up": "up arrow", "Down": "down arrow",
	"Ctrl": "ctrl", "Shift": "shift", "Escape": "esc", "Space": "space", "Enter": "enter",
}

## Pad buttons by Godot's (SDL) index, Xbox-style names.
const PAD := {
	0: "pad a", 1: "pad b", 2: "pad x", 3: "pad y", 4: "pad back", 6: "pad start",
	7: "pad l3", 8: "pad r3", 9: "pad lb", 10: "pad rb",
	11: "d-pad up", 12: "d-pad down", 13: "d-pad left", 14: "d-pad right",
}


## One input event, in words: "a", "shift", "left click".
static func event_text(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var code: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
		var s := OS.get_keycode_string(code)
		return str(NAMES.get(s, s.to_lower()))
	if ev is InputEventMouseButton:
		match ev.button_index:
			MOUSE_BUTTON_LEFT: return "left click"
			MOUSE_BUTTON_RIGHT: return "right click"
			MOUSE_BUTTON_MIDDLE: return "middle click"
		return "mouse button %d" % ev.button_index
	if ev is InputEventJoypadButton:
		return str(PAD.get(ev.button_index, "pad button %d" % ev.button_index))
	if ev is InputEventJoypadMotion:
		return "left stick" if ev.axis <= JOY_AXIS_LEFT_Y else "right stick"
	return ev.as_text().to_lower()


## The keys for some actions: "a / left arrow / d / right arrow".
static func keys_text(actions: Array) -> String:
	var out := PackedStringArray()
	for a in actions:
		if not InputMap.has_action(a):
			continue
		for ev in InputMap.action_get_events(a):
			var t := event_text(ev)
			if not out.has(t):
				out.append(t)
	return " / ".join(out)


## [[what, keys, note], ...]
static func rows() -> Array:
	var out := []
	for e in ENTRIES:
		var keys: String = keys_text(e[1]) if not (e[1] as Array).is_empty() else ""
		if keys == "" and (e[1] as Array).size() > 0:
			continue                          # (an action with nothing bound: left out)
		out.append([e[0], keys if keys != "" else e[2], e[2] if keys != "" else ""])
	return out


## "torch: left click" lines (the checklist, the pause panel).
static func lines(with_notes := true) -> PackedStringArray:
	var out := PackedStringArray()
	for r in rows():
		var line := "%s: %s" % [r[0], r[1]]
		if with_notes and r[2] != "":
			line += "  (%s)" % r[2]
		out.append(line)
	return out


## The same list as Markdown (CONTROLS.md, the itch.io page).
static func markdown() -> String:
	var md := "# it's warm down here: controls\n\n"
	md += "Generated from the game's input map (tools/write_controls.gd), so it matches the game.\n\n"
	md += "| | keys | |\n|---|---|---|\n"
	for r in rows():
		md += "| %s | %s | %s |\n" % [r[0], r[1], r[2]]
	md += "\nThe same list is pinned by the till at the start of the game (walk up to it and press %s to read it), and it's on the pause menu (%s -> Controls).\n" % [keys_text(["interact"]), keys_text(["pause"])]
	return md
