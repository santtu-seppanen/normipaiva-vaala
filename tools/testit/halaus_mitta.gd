extends RefCounted
## Halauksen läpimenot pinnoista (Pose.limb_points): käsivarret toisen vartaloon ja kasvot toisiinsa.

const Pose := preload("res://scripts/pose.gd")
const Halaus := preload("res://scripts/halaus.gd")


## Syvin kohta, jossa c:n kyynärvarsi tai käsi on o:n vartalon sisällä: [m, "_l"/"_r"]. Sisällä = sädekartan (Halaus.sadekartta) pinnan
## alla; syvyys = matka lähimpään oikeaan pintaan, koska kartta täyttää kainalon kuopan.
static func kadet(c: Node3D, o: Node3D) -> Array:
	var pinta := Pose.limb_points(o, o, Halaus.vartalo(o))
	var kartta := Halaus.sadekartta(pinta)
	var tulos := [0.0, ""]
	for lr: String in ["_l", "_r"]:
		for p in Pose.limb_points(c, o, ["lowerarm" + lr, "hand" + lr]):
			var s := -Halaus.rako(kartta, p)
			if s <= float(tulos[0]):
				continue
			for q in pinta:
				s = minf(s, q.distance_to(p))
				if s <= float(tulos[0]):
					break
			if s > float(tulos[0]):
				tulos = [s, lr]
	return tulos


## Päiden syvin sisäkkäisyys suunnassa s (a:sta b:hen) 1 cm:n ruuduissa, ilman hiuksia.
static func paat(a: Node3D, b: Node3D, tila: Node3D, s: Vector3) -> float:
	return Halaus.paiden_lapimeno(Pose.limb_points(a, tila, ["Head"], 1), Pose.limb_points(b, tila, ["Head"], 1), s)
