extends SequenceStep
## {"do": "despawn", "who": "marsh"}: take away something a spawn step
## brought, or one of the area's standing actors (Marsh getting in the
## truck). {"do": "despawn", "all": true}: everything spawned.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var names: Array = seq.actors.keys() if bool(a.get("all", false)) else [str(a.get("who", ""))]
	for n in names:
		var node = seq.actors.get(n)
		if node == null and not (n in ["player", "you", "jamie"]) and seq.main.area != null:
			node = seq.main.area.actor(n)       # one standing in the area
		if node != null and is_instance_valid(node):
			node.queue_free()
		seq.actors.erase(n)
