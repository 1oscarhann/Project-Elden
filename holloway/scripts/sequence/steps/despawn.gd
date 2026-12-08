extends SequenceStep
## {"do": "despawn", "who": "marsh"}: take away something a spawn step
## brought. {"do": "despawn", "all": true}: everything spawned.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var names: Array = seq.actors.keys() if bool(a.get("all", false)) else [str(a.get("who", ""))]
	for n in names:
		var node = seq.actors.get(n)
		if node != null and is_instance_valid(node):
			node.queue_free()
		seq.actors.erase(n)
