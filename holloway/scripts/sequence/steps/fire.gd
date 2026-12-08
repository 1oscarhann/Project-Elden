extends SequenceStep
## {"do": "fire", "who": "marsh", "at": "jamie", "sound": "gunshot_jamie",
##  "anim": "fire"}: they turn to `at` and fire their gun (Human.weapon, or
## "weapon": an id from data/weapons.json). The noise is a gunshot (every
## zombie in range comes running), the sound is the weapon's unless "sound"
## names a fixed one, and there's a muzzle flash. Waits for the shot.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var who := seq.actor(str(a.get("who", "")))
	if who == null:
		return
	if a.has("at") and who.has_method("face_toward"):
		who.face_toward(seq.point(a.at, who))
	var w: Weapon = who.get("weapon") if "weapon" in who else null
	if w == null or a.has("weapon"):
		w = Weapon.make(str(a.get("weapon", "sidearm")))
		if "weapon" in who:
			who.set("weapon", w)
	var anim := str(a.get("anim", "fire"))
	if anim != "" and who.has_method("hold_anim"):
		who.hold_anim(anim)
	w.fire(who, str(a.get("sound", "")))
	await seq.wait(float(a.get("time", 0.3)))
