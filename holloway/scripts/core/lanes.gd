class_name Lanes
extends RefCounted
## The journey is side-on, but a street has depth: the street itself, the back
## gardens behind it, and the insides of the houses. Each of those is a LANE,
## a horizontal band of the world stacked 1000 px apart, all sharing the same x.
## A door moves you between lanes and keeps your x, so "the back door of No. 14"
## is directly above "the front door of No. 14" in world space.
##
## Which lane something is in comes from its y alone (no bookkeeping).

const STREET := 0
const GARDEN := 1
const INTERIOR := 2

## The floor line of each lane.
const FLOOR_Y := {STREET: 0.0, GARDEN: -1000.0, INTERIOR: -2000.0}
const NAMES := {STREET: "street", GARDEN: "garden", INTERIOR: "interior"}
## Noise heard through a wall / a floor carries this fraction of its radius.
const CROSS_LANE := 0.4


static func of(y: float) -> int:
	return clampi(int(roundf(-y / 1000.0)), STREET, INTERIOR)


static func floor_y(lane: int) -> float:
	return float(FLOOR_Y.get(lane, 0.0))


static func lane_name(lane: int) -> String:
	return str(NAMES.get(lane, "street"))


static func from_name(n: String) -> int:
	for k in NAMES:
		if NAMES[k] == n:
			return k
	return STREET
