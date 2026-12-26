extends RefCounted
## Omien käsien keskinäinen läpimeno minipelien testeissä: vasemman käden pisteet oikean kyynärvarren ja kämmenen sisällä.

const Pose := preload("res://scripts/pose.gd")
const SORMET := ["thumb", "index", "middle", "ring", "pinky"]


static func _luut(lr: String) -> Array:
	var l := ["hand" + lr]
	for so: String in SORMET:
		for q in ["01", "02", "03"]:
			l.append("%s_%s%s" % [so, q, lr])
	return l


## Suurin syvyys (m), jonka toisen käden (sormet ja kämmen) piste on oikean kyynärvarren ja kämmenen pinnan sisällä. Oikean käden pinta
## mitataan paistetusta verkosta lokeroina akselin suunnassa ja kiertymän mukaan.
static func lapi(h: Node3D, kehys: Node3D, tarkka := true) -> float:
	var vasen: PackedVector3Array = PackedVector3Array(Pose.limb_points(h, kehys, _luut("_l")))
	var pahin := 0.0
	for osa: Array in [["lowerarm_r", "hand_r"], ["hand_r", "middle_01_r"]]:
		var a: Vector3 = kehys.to_local(h.to_global(h.bone_position(osa[0])))
		var b: Vector3 = kehys.to_local(h.to_global(h.bone_position(osa[1])))
		var akseli := (b - a).normalized()
		var pit := a.distance_to(b)
		var x := akseli.cross(Vector3.UP if absf(akseli.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := akseli.cross(x)
		var sade := {}
		for p: Vector3 in Pose.limb_points(h, kehys, [osa[0]]):
			var k := _lokero(p - a, akseli, x, y, pit)
			if k[0] >= 0:
				sade[k[0]] = maxf(sade.get(k[0], 0.0), k[1])
		for p: Vector3 in vasen:
			if (p - a).dot(akseli) < 0.0 or (p - a).dot(akseli) > pit:
				continue
			var k := _lokero(p - a, akseli, x, y, pit)
			if sade.has(k[0]):
				pahin = maxf(pahin, float(sade[k[0]]) - k[1])
				if not tarkka and pahin > 0.004:
					return pahin
	return pahin


static func _lokero(d: Vector3, akseli: Vector3, x: Vector3, y: Vector3, pit: float) -> Array:
	var u := d.dot(akseli)
	if u < 0.0 or u > pit:
		return [-1, 0.0]
	var v := Vector2(d.dot(x), d.dot(y))
	return [int(u / pit * 7.99) * 12 + int((v.angle() + PI) / TAU * 11.99), v.length()]
