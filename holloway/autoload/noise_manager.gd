extends Node
## NoiseManager (autoload): every sound the AI can hear goes through here.
##
## A noise is a point, a radius and a kind. Anything that listens (zombies)
## connects to `noise_made` and asks `loudness_at()` how much of it reached them:
##   same lane     falls off with distance, 0 at the radius
##   other lane    through a wall or a floor: the radius is cut to CROSS_LANE
##                 and only the x distance counts (the lanes share x)
## Sources: footsteps (sprint loud, walk soft, sneak nearly nothing), landing,
## melee, glass, thrown things landing, doors, a zombie's own groans (no).

signal noise_made(noise: Dictionary)

## Radii in px, by kind. Callers can pass their own.
const RADIUS := {
	"step_sneak": 18.0, "step_walk": 70.0, "step_sprint": 210.0, "land": 120.0,
	"swing": 60.0, "hit": 160.0, "door": 90.0, "glass": 320.0, "thud": 200.0,
	"pickup": 30.0, "vault": 90.0, "grate": 70.0, "shout": 260.0,
}

## The last few noises, for the debug overlay (F3).
var recent: Array[Dictionary] = []


## Make a noise. Returns the noise (for tests).
func make(pos: Vector2, kind: String, radius := -1.0, source: Node = null) -> Dictionary:
	var r := radius if radius > 0.0 else float(RADIUS.get(kind, 80.0))
	var n := {"pos": pos, "radius": r, "kind": kind, "source": source, "lane": Lanes.of(pos.y), "age": 0.0}
	recent.append(n)
	if recent.size() > 24:
		recent.pop_front()
	noise_made.emit(n)
	return n


## 0..1: how loud `noise` is at `listener`.
func loudness_at(noise: Dictionary, listener: Vector2) -> float:
	var pos: Vector2 = noise.pos
	var r: float = noise.radius
	var d: float
	if Lanes.of(listener.y) == int(noise.lane):
		d = pos.distance_to(listener)
	else:
		r *= Lanes.CROSS_LANE
		d = absf(pos.x - listener.x)
	if d >= r:
		return 0.0
	return 1.0 - d / r


func _process(delta: float) -> void:
	for n in recent:
		n.age += delta
	while not recent.is_empty() and float(recent[0].age) > 1.5:
		recent.pop_front()
