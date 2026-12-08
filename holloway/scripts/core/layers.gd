class_name Layers
extends RefCounted
## Physics layer bits (names match project.godot [layer_names]).

const WORLD := 1             # floors, walls, solid furniture
const PLAYER := 2
const PLATFORM := 4          # one-way: shed roofs, stair landings, wall tops
const ZOMBIES := 8
const INTERACT := 16         # doors, pickups, hiding spots: the player's reach finds these
const CLIMB := 32            # ledges, ladders, stairs
const THROWN := 64           # bottles and bricks in flight
