extends RefCounted
## Pelaajan omat kädet FPS-minipelien työkaluissa (kota_minigame.gd: kirves, saha, myrkkypurkki, harja, lapio, soihtu; V-635).
## Näkyvät kädet ovat pelaajan oman hahmon (Looks.player, sama asu kuin pelissä): runko on silmän alla, pää ja jalat on kutistettu
## piiloon, ja käsivarret viedään työkaluun IK:lla. Sormet sovitetaan varren pintaan (Ote.solve ja fit). Sama malli kuin
## laituri_game.gd:ssä, jossa on omat otteensa naulalle ja sorkkaraudalle. docs/ote.md "Omat kädet minipeleissä".
## Käyttö: var k := OmaKadet.new(self); ote = k.ote("_r", säde, kohta varrella, [työkalun asennot pelin kehyksessä]); joka ruutu
## k.paivita(kumarrus, {"_r": [ote, työkalun Transform3D pelin kehyksessä]}). Tyhjä sanakirja piilottaa kädet.

const Looks := preload("res://scripts/looks.gd")
const Ote := preload("res://scripts/ote.gd")

const LEPO := Vector3(0.24, -0.72, -0.1)  # vapaa käsi katseen ulkopuolella (oikea; vasen peilataan)
const KYYNAR := Vector3(0.6, -0.8, 0.2)  # kyynärpää alas ja hieman ulos

var peli: Node3D
var hahmo: Node3D
var _olka0 := Vector3.ZERO  # hartioiden keskikohta hahmon avaruudessa
var _olat := {}
var _kasivarsi := 0.5
var _olkavarsi := 0.27
var _otteet := {}
var siirto := Vector3.ZERO  # rungon lisäsiirto katseen kehyksessä (sahatessa taaksepäin: kahva käy vatsan edessä)
var _tyokalut := {}  # viimeksi annetut (testi)
var lepo := LEPO  # vapaan käden paikka katseen kehyksessä (oikea; vasen peilataan). Polvillaan (kivet_game.gd) lantion vieressä.
var kallistus_max := 0.95  # selän kallistus eteen täydellä kumarruksella (rad); polvillaan kurottaessa selkä menee lähes vaakaan
var kaanto := 0.6  # osuus katseen käännöstä, jonka vartalo seuraa paikallaan seistessä (1 = vartalo kääntyy katseen mukana)


func _init(p: Node3D) -> void:
	peli = p
	hahmo = Looks.make(peli, Looks.player())
	hahmo.set_meta("omat_kadet", true)
	hahmo.play("Idle", 0.0)
	hahmo.refresh_pose()
	peli._cam.near = 0.1  # oma kaulus aivan silmän alla jää pois
	for lr: String in ["_l", "_r"]:
		_olat[lr] = hahmo.bone_position("upperarm" + lr)
	_olka0 = (_olat["_l"] + _olat["_r"]) / 2.0
	_olkavarsi = hahmo.bone_position("upperarm_r").distance_to(hahmo.bone_position("lowerarm_r"))
	_kasivarsi = _olkavarsi + hahmo.bone_position("lowerarm_r").distance_to(hahmo.bone_position("hand_r"))
	hahmo.visible = false


## Katseen kehys pelin avaruudessa ilman nyökkäystä: -Z eteen, +X pelaajan oikealle.
func katse() -> Basis:
	if peli.walk_ring != Vector2.ZERO:  # kävellen koko vartalo kääntyy katseen mukana
		return Basis(Vector3.UP, PI + peli._yaw)
	var keski: float = peli.yaw_center
	return Basis(Vector3.UP, PI + keski + (peli._yaw - keski) * kaanto)


## Ote varresta (akseli työkalun +Y, peukalo sen puolella): r = varren säde, at = kohta varrella, kierto = käden kiertymä varren ympäri
## (rad) ja kyynar = kyynärpään suunta kyynärvarren puolivälistä katseen kehyksessä (oikea; vasen peilataan). Kierto ja kyynar haetaan
## kerran testillä (minipelit_pihatyot.tscn --hae, hae()) niin, että ranne ja kyynärpää pysyvät nivelrajoissa koko liikkeen.
func ote(lr: String, r: float, at: Vector3, kierto: float, kyynar := KYYNAR, vino := 0.4) -> Dictionary:
	var opts := {"oblique": vino, "sivuava": true}
	var g := Ote.solve(hahmo, lr, r, opts, Ote.fit(hahmo, lr, r, opts))
	if g.is_empty():
		return {}
	return {"rots": g.rots, "kasi": Transform3D(Basis(Vector3.UP, kierto), at) * Transform3D(g.obj_basis, g.center).affine_inverse(), "kyynar": kyynar}


## Pinsettiote levyn reunasta (lautanen): työkalun +Y = reunan suunta ja +Z levyn keskelle, r = puolet reunan paksuudesta. kierto noin
## -1,3: levy on peukalon ja etusormen välissä, peukalo työkalun +X:n puolella (levyn yläpinnalla). opts kuten Ote.pinch.
func pinsetti(lr: String, r: float, kierto: float, kyynar: Vector3, opts: Dictionary) -> Dictionary:
	var g := Ote.pinch_fit(hahmo, lr, r, opts)
	if g.is_empty():
		return {}
	return {"rots": g.rots, "kasi": Transform3D(Basis(Vector3.UP, kierto), Vector3.ZERO) * Transform3D(g.obj_basis, g.center).affine_inverse(), "kyynar": kyynar}


## Paras [hinta, kierto, kyynar] työkalun asennoille (pelin kehyksessä): käden siirtymä ja kiertymä halutusta nivelrajauksen jälkeen.
## Vain testille: kymmeniä asennon laskentoja.
func hae(lr: String, r: float, at: Vector3, asennot: Array, kumarrus: float) -> Array:
	var tulos := [INF, 0.0, KYYNAR]
	for ky: Vector3 in [Vector3(0.3, -1, 0.1), KYYNAR, Vector3(1, 0.6, 0.1), Vector3(0.6, -0.3, 0.8), Vector3(0.9, -0.4, 0.2), Vector3(1, 0.1, 0.1), Vector3(0.2, -0.8, 0.8)]:
		for i in 24:
			var o := ote(lr, r, at, i * TAU / 24.0, ky)
			var hinta := 0.0
			for a: Transform3D in asennot:
				paivita(kumarrus, {lr: [o, a]})
				hahmo.refresh_pose()
				var x: Transform3D = hahmo.transform.affine_inverse() * a * (o.kasi as Transform3D)
				var sk: Skeleton3D = hahmo.skeleton
				var nyt: Basis = (hahmo.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).basis.orthonormalized()
				hinta += virhe(lr, [o, a]) * 10.0 + nyt.get_rotation_quaternion().angle_to(x.basis.orthonormalized().get_rotation_quaternion()) \
					+ 0.01 * float(hahmo.nivel_korjaukset)
			if hinta < tulos[0]:
				tulos = [hinta, i * TAU / 24.0, ky]
	return tulos


## Runko silmän alle; pää ja jalat piiloon.
func _asetu(kumarrus: float) -> void:
	var k := katse()
	var b := k * Basis(Vector3.RIGHT, -lerpf(0.12, kallistus_max, kumarrus))
	var hartiat: Vector3 = peli.eye + k * Vector3(0, lerpf(-0.24, -0.18, kumarrus), lerpf(0.07, 0.09, kumarrus)) + k * siirto
	hahmo.transform = Transform3D(b, hartiat - b * _olka0)
	var sk: Skeleton3D = hahmo.skeleton
	for luu: String in ["neck_01", "thigh_l", "thigh_r"]:
		var i := sk.find_bone(luu)
		sk.set_bone_pose_scale(i, Vector3.ONE * 0.001)
		if luu == "neck_01":  # kaula rintakehän sisään, ettei kauluksen aukko tule katseen eteen
			sk.set_bone_pose_position(i, sk.get_bone_rest(i).origin * -0.4)


## Olkanivelen paikka pelin kehyksessä, jos silmä olisi pisteessä silma ja kumarrus annettu (ilman kurotuksen siirtoa). Pelille, joka
## laskee itse, kuinka pitkälle vartalon pitää nojata, jotta käsi yltää (kivet_game.gd _nojaa).
func olka(lr: String, silma: Vector3, kumarrus: float) -> Vector3:
	var k := katse()
	var b := k * Basis(Vector3.RIGHT, -lerpf(0.12, kallistus_max, kumarrus))
	return silma + k * Vector3(0, lerpf(-0.24, -0.18, kumarrus), lerpf(0.07, 0.09, kumarrus)) + k * siirto + b * ((_olat[lr] as Vector3) - _olka0)


## Silmän paikka, josta kädet yltävät työkaluihin ilman venytystä: lähtöpaikasta silma nojataan työkalua kohti, kunnes olkapäästä
## ranteeseen on enintään osuus käsivarren mitasta. Varaa jää hengityksen ja huojunnan liikkeelle. kadet kuten paivita():ssa.
func nojaa(silma: Vector3, kumarrus: float, kadet: Dictionary, osuus := 0.88) -> Vector3:
	for kierros in 4:
		for lr: String in kadet:
			if (kadet[lr][0] as Dictionary).is_empty():
				continue
			var kasi: Vector3 = ((kadet[lr][1] as Transform3D) * (kadet[lr][0].kasi as Transform3D)).origin
			var d := kasi - olka(lr, silma, kumarrus)
			var yli := d.length() - _kasivarsi * osuus
			if yli > 0.0:
				silma += d.normalized() * yli
	return silma


## Kyynärpään paikka pelin kehyksessä, kun käden luu on pisteessä p: kahden luun ketju, joka taipuu suuntaan kyynar.
func _kyynarpaa(lr: String, p: Vector3, kyynar: Vector3) -> Vector3:
	var olka: Vector3 = hahmo.transform * (_olat[lr] as Vector3)
	var v := p - olka
	var d := clampf(v.length(), 0.05, _kasivarsi * 0.96)
	var u := v.normalized()
	var l1 := _olkavarsi
	var l2 := _kasivarsi - _olkavarsi
	var x := (d * d + l1 * l1 - l2 * l2) / (2.0 * d)
	var sivu := katse() * (kyynar * Vector3(1.0 if lr == "_r" else -1.0, 1, 1))
	sivu = (sivu - u * sivu.dot(u)).normalized()
	return olka + u * x + sivu * sqrt(maxf(l1 * l1 - x * x, 0.0))


## Kädet työkaluihin joka ruutu: tyokalut = {"_l"/"_r": [ote, Transform3D pelin kehyksessä]}. kumarrus 0..1.
func paivita(kumarrus: float, tyokalut: Dictionary) -> void:
	_tyokalut = tyokalut
	hahmo.visible = not tyokalut.is_empty()
	if tyokalut.is_empty():
		return
	_asetu(kumarrus)
	var k := katse()
	# Vartalo kurkottaa, jos käsi ei muuten yletä.
	for kierros in 2:
		for lr: String in tyokalut:
			if (tyokalut[lr][0] as Dictionary).is_empty():
				continue
			var d: Vector3 = ((tyokalut[lr][1] as Transform3D) * (tyokalut[lr][0].kasi as Transform3D)).origin - hahmo.transform * (_olat[lr] as Vector3)
			var yli := d.length() - _kasivarsi * 0.96
			if yli > 0.0:
				hahmo.position += d.normalized() * yli
	var inv := hahmo.transform.affine_inverse()
	for lr: String in ["_l", "_r"]:
		var s := 1.0 if lr == "_r" else -1.0
		var o: Dictionary = tyokalut[lr][0] if tyokalut.has(lr) else {}
		if o.is_empty():
			var p: Vector3 = peli.eye + k * (lepo * Vector3(s, 1, 1))
			hahmo.set_ik("kasi" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * p, inv * (p + k * Vector3(s * 0.2, 0.2, 0.3)))
			if _otteet.has(lr):
				_otteet.erase(lr)
				hahmo.clear_grip(lr)
			continue
		var x: Transform3D = inv * (tyokalut[lr][1] as Transform3D) * (o.kasi as Transform3D)
		var kyynar := _kyynarpaa(lr, hahmo.transform * x.origin, o.kyynar)
		hahmo.set_ik("kasi" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, x.origin, inv * kyynar)
		hahmo.set_ik_orient("kasi" + lr, x.basis.orthonormalized(), 1.0)
		if _otteet.get(lr) != o.rots:
			_otteet[lr] = o.rots
			hahmo.set_grip(lr, o.rots)


# --- Yhden käden työkalu katseessa ---------------------------------------------------------------------------------

const KASIVARSI_OTE := [5.236, Vector3(1.0, 0.1, 0.1)]  # kierto ja kyynär (hae: sama asento kuin ranni_game.gd harja)
var _tk: Node3D  # työkalu kameran lapsena
var _tk_laji := ""
var _tk_ote := {}
var _tk_otteet := {}  # laji -> ote
var _tk_t := -1.0  # heilautuksen aika


## Työkalu oikeaan käteen: "sorkkarauta", "vasara", "avain" (jakoavain), "pensseli" tai "" (tyhjät kädet). Varsi on työkalun +Y.
func tyokalu(laji: String) -> void:
	if laji == _tk_laji:
		return
	_tk_laji = laji
	if _tk != null:
		_tk.queue_free()
		_tk = null
	if laji == "":
		return
	_tk = tee_tyokalu(laji)
	peli._cam.add_child(_tk)
	if not _tk_otteet.has(laji):
		_tk_otteet[laji] = ote("_r", VARRET[laji], Vector3(0, 0.07, 0), KASIVARSI_OTE[0], KASIVARSI_OTE[1])
	_tk_ote = _tk_otteet[laji]


func heilauta() -> void:
	_tk_t = 0.0


static func tyokaluasento(s: float) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(-0.75 - 0.55 * s, 0.15, 0.25)), Vector3(0.24 - 0.12 * s, -0.27 + 0.05 * s, -0.36 - 0.14 * s))


## Joka ruutu: jatkuva = työ käynnissä (terva: edestakainen veto).
func paivita_tyokalu(delta: float, jatkuva := false) -> void:
	if _tk == null:
		paivita(0.1, {})
		return
	var s := 0.0
	if jatkuva:
		s = 0.6 + 0.4 * sin(peli._t * 9.0)
	elif _tk_t >= 0.0:
		_tk_t += delta
		s = sin(clampf(_tk_t / 0.28, 0.0, 1.0) * PI)
		if _tk_t > 0.28:
			_tk_t = -1.0
	_tk.transform = tyokaluasento(s)
	paivita(0.1, {"_r": [_tk_ote, peli._cam.transform * _tk.transform]})


## Varren säde käden kohdalla: ote sovitetaan jokaiseen varteen erikseen.
const VARRET := {"sorkkarauta": 0.0125, "vasara": 0.0158, "avain": 0.0135, "pensseli": 0.0145}


## Työkalu käden kehyksessä: varsi +Y, otteen keskikohta y 0,07 ja lyövä tai tarttuva pää -Z:aan.
static func tee_tyokalu(laji: String) -> Node3D:
	var n := Node3D.new()
	match laji:
		"sorkkarauta":
			n.add_child(preload("res://scripts/omat_tyokalut.gd").sorkkarauta(0.0125))
		"vasara":  # lyöntipinta +X -> -Z
			var v := preload("res://scripts/tyokalut.gd").vasara()
			v.rotation.y = PI / 2.0
			n.add_child(v)
		"avain":  # 12" jakoavain: origo varren keskellä, leuat ylhäällä
			var a := preload("res://scripts/pihatyokalut.gd").jakoavain()
			a.scale = Vector3.ONE * 1.5
			a.position.y = 0.10
			n.add_child(a)
		"pensseli":
			var h := preload("res://scripts/tervavalineet.gd").harja()
			(h.get_meta("karvat") as ShaderMaterial).set_shader_parameter("terva", 0.85)  # kastettu
			n.add_child(h)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Työkalun paikka todellisessa kädessä (pelin kehys): sama kuin pyydetty, ellei nivelten raja tai käsivarren mitta estänyt. Peli, jonka
## työkalu liikkuu nopeasti ilmassa, asettaa työkalun tähän, ettei se irtoa kädestä (terva_game.gd).
func kadessa(lr: String) -> Transform3D:
	hahmo.refresh_pose()
	var sk: Skeleton3D = hahmo.skeleton
	var luu: Transform3D = hahmo.transform * hahmo.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))
	return Transform3D(luu.basis.orthonormalized(), luu.origin) * (_tyokalut[lr][0].kasi as Transform3D).affine_inverse()


## Käden etäisyys varresta (m): kämmenen luun todellinen paikka verrattuna haluttuun. Testille.
func virhe(lr: String, tyokalu: Array) -> float:
	var haluttu: Vector3 = ((tyokalu[1] as Transform3D) * (tyokalu[0].kasi as Transform3D)).origin
	return (hahmo.transform * hahmo.bone_position("hand" + lr)).distance_to(haluttu)
