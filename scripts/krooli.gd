extends RefCounted
## Uimarin asennot laskettuina: krooli (vedot, vartalon kierto, potkut, hengitys sivulle), liuku nuolena, sukellushyppy
## ponkkarilta ja maalilautan reunalla roikkuminen. Peli antaa käsien vaiheet, joten veto alkaa juuri näppäimestä.
## Hahmon kehys: +Y päälaelle, -Z rintaan, +X oikealle. Uidessa hahmo on vatsallaan, +Y uintisuuntaan.

const Pose := preload("res://scripts/pose.gd")
const Contact := preload("res://scripts/contact.gd")
const VETO_OSA := 0.44  # käden kierroksesta veden alla
const KIERTO := 0.5  # vartalon kierto pituusakselin ympäri (rad)

## Käden rata olkapäästä käsivarren mitoissa: [vaihe, sivulle, eteen (+Y), alas (-) / ylös (+) selän puolelle].
const RATA := [[0.0, 0.05, 0.97, -0.1], [0.1, 0.12, 0.84, -0.42], [0.22, 0.05, 0.3, -0.8], [0.34, 0.02, -0.38, -0.66], [0.44, 0.16, -0.84, -0.18],
	[0.54, 0.34, -0.7, 0.1], [0.66, 0.46, -0.2, 0.2], [0.78, 0.4, 0.36, 0.22], [0.9, 0.2, 0.8, 0.1], [1.0, 0.05, 0.97, -0.1]]


## Hahmon mitat lepoasennosta: olkapää, käsivarsi, lonkka ja jalka.
static func mitat(ch: Node3D) -> Dictionary:
	var sk: Skeleton3D = ch.skeleton
	var tf: Transform3D = ch.model.transform * sk.transform
	var p := func(b: String) -> Vector3: return tf * sk.get_bone_global_rest(sk.find_bone(b)).origin
	var o: Vector3 = p.call("upperarm_r")
	var ky: Vector3 = p.call("lowerarm_r")
	var ra: Vector3 = p.call("hand_r")
	var lo: Vector3 = p.call("thigh_r")
	var po: Vector3 = p.call("calf_r")
	var ni: Vector3 = p.call("foot_r")
	return {"olka": o, "kasi": o.distance_to(ky) + ky.distance_to(ra), "lonkka": lo, "jalka": lo.distance_to(po) + po.distance_to(ni), "nilkka": ni.y,
		"paa": (p.call("Head") as Vector3).y}


static func _olka(m: Dictionary, s: float) -> Vector3:
	var o: Vector3 = m.olka
	return Vector3(s * absf(o.x), o.y, o.z)


static func _rata(u: float) -> Vector3:
	for k in RATA.size() - 1:
		if u <= RATA[k + 1][0]:
			var a: Array = RATA[k]
			var b: Array = RATA[k + 1]
			var w: float = (u - float(a[0])) / (float(b[0]) - float(a[0]))
			var v: float = lerpf(w, smoothstep(0.0, 1.0, w), 0.5)
			return Vector3(a[1], a[2], a[3]).lerp(Vector3(b[1], b[2], b[3]), v)
	return Vector3(0.05, 0.97, -0.1)


## Kuinka paljon käsi on palautuksessa veden päällä (0..1).
static func palautus(u: float) -> float:
	return sin(PI * clampf((u - VETO_OSA) / (1.0 - VETO_OSA), 0.0, 1.0))


## Vartalon kierto: palauttavan käden puoli nousee.
static func kierto(vl: float, vr: float) -> float:
	return KIERTO * (palautus(vl) - palautus(vr)) + 0.28 * (sin(PI * clampf(vr / VETO_OSA, 0.0, 1.0)) - sin(PI * clampf(vl / VETO_OSA, 0.0, 1.0)))


## Uintiasento. vaiheet = käsien vaiheet {"_l", "_r"} (0 = edessä ojossa), potku = potkun kulma (rad), henki 0..1 = pää
## kyljellä, puoli = hengityspuoli (+1 oikea).
static func uinti(ch: Node3D, m: Dictionary, vaiheet: Dictionary, potku: float, voima: float, henki: float, puoli: float) -> void:
	var kier := kierto(vaiheet._l, vaiheet._r)
	for lr: String in ["_l", "_r"]:
		var s := 1.0 if lr == "_r" else -1.0
		var u: float = vaiheet[lr]
		var r := _rata(u)
		var o := _olka(m, s)
		var k: float = m.kasi
		var kohde: Vector3 = o + Vector3(s * r.x, r.y, r.z) * k * 0.985
		var nouse := palautus(u)
		# Kyynärpää: vedossa ulos ja pinnan puolelle, palautuksessa korkealla.
		var pole := o + Vector3(s * 0.75, 0.25, 0.1).lerp(Vector3(s * 0.55, -0.1, 0.8), nouse)
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, kohde, pole)
		ch.set_open_hand(lr, 0.9, true)
		# Kämmen työntää vettä taakse vedossa, palautuksessa sormet roikkuvat rentoina.
		var veto := sin(PI * clampf(u / VETO_OSA, 0.0, 1.0))
		var sormet := Vector3(0, 1.0, -0.12).lerp(Vector3(-s * 0.1, 0.05, -1.0), veto).lerp(Vector3(s * 0.12, 0.35, -0.75), nouse).normalized()
		var kammen := Vector3(0, -0.15, -1.0).lerp(Vector3(0, -1.0, -0.05), veto).lerp(Vector3(-s * 0.15, -0.8, -0.3), nouse).normalized()
		ch.set_ik_orient("arm" + lr, Pose.palm_basis(ch, lr, sormet, kammen), 0.75)
	jalat(ch, m, potku, voima)
	# Pää katsoo alaviistoon eteen ja pysyy paikallaan, kun vartalo kiertyy; hengittäessä se kääntyy kyljen mukana.
	ch.set_override("spine_02", Vector3.RIGHT, 0.06)
	var niska := Vector3(0.42 * (1.0 - 0.5 * henki), -puoli * 0.42 * henki, 0)
	ch.set_override("neck_01", niska.normalized(), niska.length())
	ch.set_override("Head", Vector3.UP, -kier * 0.75 * (1.0 - henki) - puoli * 0.84 * henki)


## Potkut: suorat jalat, nilkat ojennettuina, polvi taipuu hieman alaspotkussa.
static func jalat(ch: Node3D, m: Dictionary, potku: float, voima: float) -> void:
	for lr: String in ["_l", "_r"]:
		var s := 1.0 if lr == "_r" else -1.0
		var a := sin(potku + (PI if lr == "_l" else 0.0))
		var p := Vector3(s * (absf(m.lonkka.x) * 0.8), m.lonkka.y - m.jalka * (0.985 - 0.02 * maxf(a, 0.0)), m.lonkka.z + 0.02 + 0.14 * voima * a)
		ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, p, Vector3(p.x + s * 0.06, m.lonkka.y - m.jalka * 0.5, -1.0))
		ch.set_ik_orient("leg" + lr, Basis(Vector3.RIGHT, -0.85 - 0.12 * a) * Contact.foot_basis(ch, lr, true), 0.85)


## Nuoli: kädet päällekkäin pään jatkeena. avaa 0..1 = kädet levällään (mahalasku).
static func nuoli(ch: Node3D, m: Dictionary, potku: float, voima: float, avaa := 0.0) -> void:
	for lr: String in ["_l", "_r"]:
		var s := 1.0 if lr == "_r" else -1.0
		var o := _olka(m, s)
		var kohde := Vector3(s * 0.045, m.olka.y + m.kasi * 0.95, m.olka.z - 0.04).lerp(o + Vector3(s * 0.72, 0.42, -0.28) * float(m.kasi), avaa)
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, kohde, o + Vector3(s * 0.8, 0.45, 0.1))
		ch.set_ik_orient("arm" + lr, Pose.palm_basis(ch, lr, Vector3(-s * 0.12 * (1.0 - avaa), 1.0, -0.05), Vector3(0, -0.05, -1)), 0.8)
		ch.set_open_hand(lr, 0.95, true)
	jalat(ch, m, potku, voima)
	ch.set_override("spine_02", Vector3.RIGHT, 0.06)
	ch.set_override("neck_01", Vector3.RIGHT, lerpf(-0.12, 0.3, avaa))
	ch.set_override("Head", Vector3.UP, 0.0)


## Ponkkarilla: polvet koukkuun ja kädet taakse, kun jalkoja jännitetään. juuri = jalkojen väli laudan pinnalla pelin
## kehyksessä, kulma = laudan nousu. Palauttaa hahmon muunnoksen (katse uintisuuntaan, +X).
static func laudalla(ch: Node3D, m: Dictionary, juuri: Vector3, kulma: float, kyykky: float, tarina: float) -> void:
	var eteen := 0.1 + 0.62 * kyykky  # vartalo kallistuu nilkoista ja lantiosta
	var lasku := 0.3 * kyykky
	var kaanto := Basis(Vector3.UP, -PI / 2.0)
	ch.basis = kaanto * Basis(Vector3.RIGHT, -eteen * 0.55)
	ch.position = juuri + Vector3(-0.1 * kyykky, -lasku, 0)
	var inv: Transform3D = ch.transform.affine_inverse()
	for lr: String in ["_l", "_r"]:
		var s := 1.0 if lr == "_r" else -1.0
		var x := -0.03 if lr == "_l" else -0.11
		var nilkka := juuri + Vector3(x, 0.012 + m.nilkka + x * sin(kulma), s * 0.105)
		ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, inv * nilkka, inv * (nilkka + Vector3(1.2, 0.5, s * 0.1)))
		ch.set_ik_orient("leg" + lr, inv.basis * kaanto * Basis(Vector3.UP, -s * 0.1) * Basis(Vector3.RIGHT, kulma) * Contact.foot_basis(ch, lr, true), 1.0)
		var o := _olka(m, s)
		var rento: Vector3 = o + Vector3(s * 0.24, -0.93, -0.12) * float(m.kasi)
		var taakse: Vector3 = o + Vector3(s * 0.26, -0.72, 0.52) * float(m.kasi)
		var kohde := rento.lerp(taakse, smoothstep(0.0, 1.0, kyykky)) + Vector3(0, sin(tarina * 31.0 + s) * 0.006 * kyykky, 0)
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, kohde, o + Vector3(s * 0.7, -0.5, 0.7))
		ch.set_open_hand(lr, 0.6)
	ch.set_override("neck_01", Vector3.RIGHT, 0.25 * kyykky)
	ch.set_override("spine_02", Vector3.RIGHT, -0.3 * kyykky)
	ch.set_override("Head", Vector3.UP, 0.0)


## Maalilautan reunalla: joki on tässä rinnan syvyinen, joten uimari nousee seisomaan pohjalle ja nojaa käsillään kanteen.
## reuna = kannen reuna ja pohja = joen pohja pelin kehyksessä, u 0..1 = uinnista seisomaan, tuuletus 0..1 = nyrkki ylhäällä.
static func reunalla(ch: Node3D, m: Dictionary, reuna: Vector3, pohja: float, potku: float, u: float, tuuletus: float, t: float) -> void:
	var inv: Transform3D = ch.transform.affine_inverse()
	for lr: String in ["_l", "_r"]:
		var s := 1.0 if lr == "_r" else -1.0
		var o := _olka(m, s)
		var kannella := inv * (reuna + Vector3(0.075, 0.05, s * 0.2))
		var kohde := kannella
		var sormet: Vector3 = inv.basis * Vector3(1, -0.12, -s * 0.12)
		var alas: Vector3 = inv.basis * Vector3(0, -1, 0)
		var pole := o + Vector3(s * 0.7, -0.6, -0.1)
		if lr == "_r" and tuuletus > 0.0:
			var ylos := o + Vector3(0.16, 0.86 + 0.06 * sin(t * 9.0), -0.2) * float(m.kasi)
			kohde = kannella.lerp(ylos, tuuletus) + Vector3(0, 0, -0.1) * sin(PI * tuuletus)
			sormet = sormet.slerp(Vector3(0, 1, -0.1).normalized(), tuuletus)
			alas = alas.slerp(Vector3(-0.2, 0.05, -1).normalized(), tuuletus)
			pole = pole.lerp(o + Vector3(0.9, 0.2, -0.3), tuuletus)
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, kohde, pole)
		ch.set_ik_orient("arm" + lr, Pose.palm_basis(ch, lr, sormet.normalized(), alas.normalized()), 1.0)
		ch.set_open_hand(lr, 0.8 * (1.0 - (tuuletus if lr == "_r" else 0.0)))
		var a := sin(potku + (PI if lr == "_l" else 0.0))
		var ui := Vector3(s * 0.1, m.lonkka.y - m.jalka * 0.96, m.lonkka.z + 0.05 + 0.13 * a)
		var seiso: Vector3 = inv * Vector3(reuna.x - 0.5 - 0.1 * s, pohja + m.nilkka + 0.012, reuna.z + s * 0.14)
		var p := ui.lerp(seiso, u)
		ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, p, Vector3(p.x + s * 0.12, m.lonkka.y - m.jalka * 0.5, -1.0))
		var uiva := (Basis(Vector3.RIGHT, -0.85) * Contact.foot_basis(ch, lr, true)).get_rotation_quaternion()
		var seisova := (inv.basis * Basis(Vector3.UP, -PI / 2.0 - s * 0.12) * Contact.foot_basis(ch, lr, true)).get_rotation_quaternion()
		ch.set_ik_orient("leg" + lr, Basis(uiva.slerp(seisova, u)), 1.0)
	ch.set_override("spine_02", Vector3.RIGHT, 0.0)
	ch.set_override("neck_01", Vector3.RIGHT, lerpf(0.4, 0.05, u))
	ch.set_override("Head", Vector3.UP, 0.0)
