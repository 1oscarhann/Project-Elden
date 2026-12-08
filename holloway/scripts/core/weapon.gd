class_name Weapon
extends RefCounted
## A gun: one of data/weapons.json, with what's left in it.
##
## There's no reserve pool: `rounds` is all there is. The player's pistol
## (much later) is {"rounds": 1, "max_rounds": 6}: one bullet. Firing it empty
## just clicks.
##
##   var w := Weapon.make("sidearm")
##   w.fire(marsh, "gunshot_jamie")     # noise, sound, flash; false if empty

const PATH := "res://data/weapons.json"

static var _data := {}

var id := ""
var spec := {}
var rounds := 0
var max_rounds := 0


static func data(weapon_id: String) -> Dictionary:
	if _data.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = d if d is Dictionary else {}
	if not _data.has(weapon_id):
		push_warning("Weapon: no weapon '%s' in %s" % [weapon_id, PATH])
		return {}
	return _data[weapon_id]


static func make(weapon_id: String) -> Weapon:
	var w := Weapon.new()
	w.id = weapon_id
	w.spec = data(weapon_id)
	w.rounds = int(w.spec.get("rounds", 0))
	w.max_rounds = int(w.spec.get("max_rounds", w.rounds))
	return w


func is_empty() -> bool:
	return rounds <= 0


## Where the barrel ends, for someone at `pos` facing `facing` (+1 right).
func muzzle_at(pos: Vector2, facing: int) -> Vector2:
	var m: Array = spec.get("muzzle", [16, -24])
	return pos + Vector2(float(m[0]) * facing, float(m[1]))


## Fire from `shooter` (a Node2D with `facing`). sound: "" for the weapon's
## own (a random variant), or a fixed one ("gunshot_jamie"). Makes the noise
## (every zombie in range comes running), plays the shot, flashes. Returns
## false, with a click, if it's empty.
func fire(shooter: Node2D, sound := "") -> bool:
	var facing := int(shooter.get("facing")) if shooter.get("facing") != null else 1
	var at := muzzle_at(shooter.global_position, facing)
	if is_empty():
		NoiseManager.make(at, "dry_fire", -1.0, shooter)
		AudioDirector.play_at("dry_fire", at, -6.0, 0.0)
		return false
	rounds -= 1
	NoiseManager.make(at, str(spec.get("noise", "gunshot")), float(spec.get("radius", -1.0)), shooter)
	var s := sound if sound != "" else str(spec.get("sound", "gunshot"))
	# Fixed sounds (the prologue's) never get pitch jitter.
	AudioDirector.play_at(s, at, 2.0, 0.0 if sound != "" else 0.05, 2400.0)
	MuzzleFlash.burst(shooter.get_parent(), at, facing, float(spec.get("flash", 1.0)))
	return true
