extends SequenceStep
## {"do": "call", "who": "FloodWest", "method": "set_on", "args": [false]}:
## call a method on an actor (a floodlight going off, anything with no step
## of its own). Missing actors or methods are skipped with a warning.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var who := seq.actor(str(a.get("who", "")))
	var m := str(a.get("method", ""))
	if who == null or not who.has_method(m):
		push_warning("call: no %s.%s()" % [a.get("who", ""), m])
		return
	who.callv(m, a.get("args", []))
	if a.has("time"):
		await seq.wait(float(a.time))
