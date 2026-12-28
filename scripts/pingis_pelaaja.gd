extends RefCounted
## Pihapingiksen pelaajan liikkeet (pingis_game.gd): valmiusasento, askeleet, lyönnit, syöttö, hyppy ja tunteet. Mitään ei
## toisteta valmiista animaatiosta: asento lasketaan joka ruutu pallon oikeasta radasta, joten maila kohtaa pallon.
## Esikuva on rantamailapeli (matkot, frescobol): polvet joustavat, kylki kääntyy palloon, lyönti lähtee jaloista ja
## lantiosta, ja lapa saattaa pallon lentosuuntaan (docs/pihapingis.md).
##
## Avaruudet: maailma = pelin solmu (kentän keskellä maa y 0, muualla maa(x, z)). Juuri = pelaajan seisomapaikka maassa, katse -Z, oikea +X. Rinta = olkapäiden
## keskipiste juuren avaruudessa, kierto vain hartioiden kierto h: mailan ja vasemman käden paikat ovat rinnan avaruudessa,
## joten ne kulkevat vartalon mukana. Osumassa mailan paikka korjataan tarkasti palloon.
##
## Maila: origo otteen keskellä, +Y varresta lapaan, +Z lavan kämmenpuoli (kämmenlyönnissä kohti vastustajaa,
## rystylyönnissä poispäin), sama kehys kuin Ote.hold antaa esineelle.

const B := preload("res://scripts/build.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")
const Contact := preload("res://scripts/contact.gd")

const LAPA_PELAAJA := Color(0.62, 0.08, 0.06)  # punainen erottuu pelaajan sinisestä verkkapuvusta
const LAPA_SANTTU := Color(0.10, 0.22, 0.42)
const PALLO_VARI := Color(1.0, 0.45, 0.10)
const LAPA_R := 0.185
const LAPA_KESKI := 0.25  # otteen keskeltä lavan keskelle
const LAPA_PAKSUUS := 0.014
const VARSI_R := 0.0165
const OTE := {"oblique": 0.45, "sivuava": true}
const PALLO_R := 0.055  # vaahtomuovipallo, vähän oikeaa isompi, jotta se näkyy
const HZ := 240.0  # pallon radan näytteitä sekunnissa (pingis_game.gd)

const ETEEN := 0.17  # taka-asennosta osumaan (s)
const SAATTO := 0.17  # osumasta saaton loppuun
const LOPPU := 0.34  # osumasta siihen, kun valmiusasento alkaa palautua
const NOPEUS := 3.6  # juoksu (m/s)
const KIIHTYVYYS := 17.0
const HYPPY := 3.4
const G := 9.81
const KASI := ["upperarm_r", "lowerarm_r", "hand_r"]
const PONNISTUS := 0.05  # s: polvet joustavat ennen ponnistusta
const NOUSU := 0.06  # s: ponnistus, jossa vauhti kasvaa HYPPY:yn

## Asennon kanavat: polvien jousto, eteenkumarrus, kallistus oikealle, lantion ja hartioiden kierto (+ = vasemmalle), oikean
## kyynärpään kulma, lavan keskipiste (3), vasen käsi (3), vasemman kyynärpään kulma.
enum { D, E, S, L, HA, K, CX, CY, CZ, VX, VY, VZ, KV, N }

## Osuma-asennot pallon korkeuden mukaan (178 cm:n mies): [korkeus, d, e, s, l, h, psi, k]. psi (asteina) = varren kulma
## vaakatasosta lyöntipuolelle: negatiivinen = lapa ranteen alapuolella (matala pallo), 90 = lapa ylhäällä.
const OSUMA := {
	"kammen": [
		[0.35, 0.34, 0.60, 0.21, -0.18, -0.46, -22.0, -0.16],
		[0.70, 0.22, 0.39, 0.15, -0.14, -0.30, -6.0, -0.28],
		[1.05, 0.11, 0.20, 0.08, -0.10, -0.19, 17.0, -0.54],
		[1.40, 0.06, 0.10, 0.01, -0.05, -0.07, 48.0, -0.56],
		[1.75, 0.01, 0.01, -0.07, 0.0, 0.11, 87.0, -0.22]],
	"rysty": [
		[0.35, 0.34, 0.60, -0.14, 0.25, 0.93, -21.0, 1.34],
		[0.70, 0.22, 0.39, -0.09, 0.22, 0.86, -5.0, 1.56],
		[1.05, 0.11, 0.20, -0.04, 0.18, 0.82, 18.0, 1.51],
		[1.40, 0.05, 0.09, 0.0, 0.13, 0.75, 46.0, 1.36],
		[1.75, 0.0, 0.01, 0.05, 0.14, 0.79, 80.0, 1.05]],
	"yla": [
		[1.60, 0.10, 0.10, -0.10, -0.04, 0.10, 103.0, 0.02],
		[1.95, 0.02, 0.02, -0.12, 0.0, 0.08, 126.0, 0.5],
		[2.20, -0.02, -0.01, -0.13, 0.04, 0.07, 124.0, 0.29]],
}
## Pallon paras paikka osumassa juuresta: [korkeus, oikealle, eteen]. Kämmenlyönnissä pallo on selvästi sivulla (käsi irti
## vartalosta), rystyssä edessä vasemmalla ja pään yltä oikean olkapään edessä.
const IHANNE := {
	"kammen": [[0.35, 0.60, 0.46], [0.70, 0.66, 0.39], [1.05, 0.72, 0.35], [1.40, 0.68, 0.32], [1.75, 0.53, 0.28]],
	"rysty": [[0.35, -0.41, 0.53], [0.70, -0.42, 0.43], [1.05, -0.47, 0.36], [1.40, -0.42, 0.32], [1.75, -0.30, 0.27]],
	"yla": [[1.60, 0.41, 0.34], [1.95, 0.32, 0.35], [2.20, 0.26, 0.36]],
}
const VASEN_OSUMA := {"kammen": Vector3(-0.22, -0.20, -0.20), "rysty": Vector3(-0.42, -0.30, 0.02), "yla": Vector3(-0.20, -0.16, -0.22)}
## Jalkojen paikat juuresta: [vasen, oikea], Vector3 = (sivulle x, eteen/taakse z (- = eteen), kierto (+ = varpaat vasemmalle)).
const JALAT := {
	"valmis": [Vector3(-0.21, -0.07, 0.22), Vector3(0.21, 0.07, -0.22)],
	"kammen": [Vector3(-0.12, -0.36, -0.15), Vector3(0.20, 0.26, -0.75)],
	"rysty": [Vector3(-0.20, 0.26, 0.75), Vector3(0.12, -0.36, 0.15)],
	"yla": [Vector3(-0.14, -0.28, -0.1), Vector3(0.18, 0.26, -0.7)],
	"seisoo": [Vector3(-0.13, 0.0, 0.18), Vector3(0.13, 0.02, -0.18)],
}

var ch: Node3D
var maila: Node3D
var yaw := 0.0
var suunta := 1.0  # +1 = katsoo +X
var juuri := Vector3.ZERO  # seisomapaikka maassa
var maa := Callable()  # maan korkeus (x, z) -> y; tyhjä = tasainen kenttä y 0
var y := 0.0  # hyppy
var v := Vector3.ZERO  # vaakanopeus
var kohde_v := 0.0  # haluttu nopeus X-suunnassa (m/s)
var z_kohde := 0.0  # sivuaskel pallon linjalle
var x_raja := Vector2(-100, 100)
var katse := Vector3(0, 1.3, 0)  # maailmassa
var tila := "valmis"  # valmis | ilo | suru | voitto
var koko := 1.0  # hartioiden korkeus verrattuna 178 cm:n mieheen
var avaimet := {}  # nimi -> [PackedFloat32Array, Quaternion]
var pallo_kadessa := false
var askel_cb := Callable()  # ääni jalan osuessa maahan: (kovuus)
var osumavirhe := -1.0  # lavan keskeltä palloon viimeisimmässä osumassa (m)
var luisto := 0.0  # suurin maassa olevan jalan liike (m, testit)

var _hyppy_t := -1.0
var _alas := 0.0  # polvien jousto alastulossa (m)
var _alas_v := 0.0
var _ilmassa := false
var _ote := {}
var _l := {}  # käynnissä oleva lyönti (lyo)
var _a := PackedFloat32Array()
var _av := PackedFloat32Array()
var _q := Quaternion.IDENTITY  # mailan kierto rinnan avaruudessa (vain sovitus, _kadet_ik)
var _n: Array = []  # oikean käsivarren nivelet nyt: olkavarsi, kyynärvarsi, käsi (paikalliset kierrot)
var _nv: Array = []  # niiden nopeudet (Vector4)
var mitat := {}  # avainasennot sellaisina kuin ne on mitoitettu: [kanavat, mailan kierto] (sovitustyökalu)
var _odotus := {}
var _aika := 0.0
var _tila_t := 0.0
var _hop := -1.0  # hyppyaskel (split step) vastustajan osumasta
var _hop_y := 0.0
var _jalka := {}
var _nosto := 0.0  # hahmon solmun korkeus juuresta (hyppy miinus polvien jousto)
var _lasku := 0.0  # polvien jousto, jossa jalat yltävät maahan
var _jalkapituus := 0.86
var _kasipituus := 0.54
var _katse_s := Vector3(0, 0, -1)
var _kiihtyvyys := 0.0
var _vauhti := 0.0  # juoksun osuus viiveellä (askelpituus)
var _pallokasi := {}


func _init(hahmo: Node3D, x: float, katsoo: float, lapavari: Color, maasto := Callable()) -> void:
	ch = hahmo
	maa = maasto
	suunta = katsoo
	yaw = B.yaw_to(Vector3(katsoo, 0, 0))
	juuri = _maassa(Vector3(x, 0, 0))
	ch.play("Idle", 0.0)
	ch.anim.speed_scale = 0.0  # pohja-asento paikallaan: hengityskin kääntäisi rintaa 3° ja veisi mailan ohi pallosta
	ch.rotation = Vector3(0, yaw, 0)
	ch.position = juuri
	ch.refresh_pose()
	koko = _olat().y / 1.45
	_jalkapituus = ch.bone_position("thigh_l").distance_to(ch.bone_position("calf_l")) + ch.bone_position("calf_l").distance_to(ch.bone_position("foot_l"))
	_kasipituus = ch.bone_position("upperarm_r").distance_to(ch.bone_position("lowerarm_r")) + ch.bone_position("lowerarm_r").distance_to(ch.bone_position("hand_r"))
	maila = tee_maila(lapavari)
	Ote.hold(ch, "_r", maila, VARSI_R, Vector3.ZERO, OTE)
	_ote = Ote.solve(ch, "_r", VARSI_R, OTE, Ote.fit(ch, "_r", VARSI_R, OTE))
	var pallo := {"oblique": 0.1, "sivuava": true}
	_pallokasi = Ote.solve(ch, "_l", PALLO_R * 0.9, pallo, Ote.fit(ch, "_l", PALLO_R * 0.9, pallo))
	_tee_avaimet()
	_nivelavaimet()
	aseta(x)


## Puumaila: pyöreä vanerilapa, reunalista, kaula ja nahkanauhalla kääritty varsi.
static func tee_maila(vari: Color) -> Node3D:
	var m := Node3D.new()
	var puu := Color(0.62, 0.44, 0.26)
	B.mesh(m, B.cyl(LAPA_R, LAPA_R, LAPA_PAKSUUS * 0.7, 28), Vector3(0, LAPA_KESKI, 0), vari, Vector3(90, 0, 0))
	B.mesh(m, B.cyl(LAPA_R + 0.004, LAPA_R + 0.004, LAPA_PAKSUUS * 0.45, 28), Vector3(0, LAPA_KESKI, 0), puu, Vector3(90, 0, 0))
	B.mesh(m, B.cyl(LAPA_R * 0.62, LAPA_R * 0.62, LAPA_PAKSUUS * 0.76, 24), Vector3(0, LAPA_KESKI, 0), vari.lightened(0.22), Vector3(90, 0, 0))
	B.mesh(m, B.cyl(LAPA_R * 0.54, LAPA_R * 0.54, LAPA_PAKSUUS * 0.8, 24), Vector3(0, LAPA_KESKI, 0), vari, Vector3(90, 0, 0))
	B.mesh(m, B.boxm(Vector3(0.05, 0.07, LAPA_PAKSUUS * 1.3)), Vector3(0, LAPA_KESKI - LAPA_R + 0.012, 0), puu)
	B.mesh(m, B.cyl(VARSI_R, VARSI_R, 0.155, 12), Vector3(0, -0.005, 0), Color(0.3, 0.19, 0.12))
	for i in 7:  # nahkanauhan kierrokset
		B.mesh(m, B.cyl(VARSI_R + 0.0008, VARSI_R + 0.0008, 0.004, 12), Vector3(0, -0.07 + i * 0.022, 0), Color(0.2, 0.12, 0.08), Vector3(0, 0, 8))
	B.mesh(m, B.cyl(VARSI_R + 0.003, VARSI_R + 0.004, 0.012, 12), Vector3(0, -0.085, 0), puu)
	return m


## Avainasennot rinnan avaruudessa: lavan keskipiste, varren suunta (varresta lapaan) ja kämmenpuolen suunta.
func _tee_avaimet() -> void:
	avaimet = {
		"valmis": _avain([0.10, 0.24, 0.0, 0.0, 0.0, -0.01], Vector3(0.04, -0.18, -0.53), Vector3(-0.08, 0.68, -0.73), Vector3(-0.98, -0.18, -0.06), Vector3(-0.15, -0.32, -0.32), 0.35),
		"kammen_taka": _avain([0.13, 0.16, 0.06, -0.45, -0.95, -0.54], Vector3(0.59, -0.06, 0.02), Vector3(0.44, 0.78, 0.43), Vector3(0.29, 0.33, -0.90), Vector3(-0.10, -0.12, -0.46), 0.5),
		"kammen_taka_ala": _avain([0.26, 0.42, 0.15, -0.35, -0.80, -0.57], Vector3(0.54, -0.48, -0.02), Vector3(0.98, 0.16, -0.08), Vector3(-0.05, -0.18, -0.98), Vector3(-0.12, -0.24, -0.42), 0.5),
		"kammen_loppu": _avain([0.07, 0.14, -0.04, 0.28, 0.62, 0.28], Vector3(0.04, 0.09, -0.51), Vector3(0.15, 0.85, -0.51), Vector3(-0.96, 0.25, 0.12), Vector3(-0.35, -0.28, -0.12), 0.6),
		"rysty_taka": _avain([0.13, 0.18, -0.05, 0.45, 0.90, 1.26], Vector3(-0.11, -0.14, -0.42), Vector3(-0.64, 0.58, -0.50), Vector3(-0.69, -0.14, 0.71), Vector3(-0.20, -0.30, -0.26), 0.4),
		"rysty_taka_ala": _avain([0.26, 0.42, -0.10, 0.35, 0.80, 1.46], Vector3(-0.10, -0.44, -0.34), Vector3(-0.78, 0.10, -0.62), Vector3(-0.62, -0.03, 0.78), Vector3(-0.26, -0.34, -0.22), 0.4),
		"rysty_loppu": _avain([0.06, 0.12, 0.05, -0.12, -0.10, 0.56], Vector3(0.39, 0.07, -0.53), Vector3(0.07, 0.92, -0.38), Vector3(-0.89, -0.12, -0.44), Vector3(-0.45, -0.30, 0.05), 0.5),
		"yla_taka": _avain([0.12, -0.06, -0.12, -0.45, -0.95, -0.26], Vector3(0.39, 0.40, 0.20), Vector3(-0.51, 0.57, 0.64), Vector3(0.09, 0.78, -0.62), Vector3(-0.12, 0.40, -0.34), 0.4),
		"yla_loppu": _avain([0.14, 0.40, -0.05, 0.30, 0.60, 1.59], Vector3(0.10, -0.37, -0.45), Vector3(-0.66, 0.07, -0.75), Vector3(-0.65, -0.55, 0.52), Vector3(-0.32, -0.34, -0.10), 0.5),
		"ilo": _avain([0.03, -0.04, 0.0, 0.0, 0.15, 0.49], Vector3(0.30, 0.52, -0.16), Vector3(-0.64, 0.73, 0.25), Vector3(-0.22, 0.14, -0.97), Vector3(-0.20, -0.16, -0.30), 0.5),
		"voitto": _avain([0.005, -0.08, 0.0, 0.0, 0.0, 0.23], Vector3(0.36, 0.60, -0.10), Vector3(-0.57, 0.80, 0.17), Vector3(0.11, 0.28, -0.96), Vector3(-0.36, 0.42, -0.10), 1.0),
		"suru": _avain([0.06, 0.34, 0.0, 0.0, 0.0, 0.74], Vector3(0.25, -0.70, -0.17), Vector3(0.08, -0.40, -0.91), Vector3(-0.97, -0.25, 0.02), Vector3(-0.22, -0.52, -0.06), 0.5),
		"syotto": _avain([0.07, 0.10, 0.02, -0.15, -0.35, -0.38], Vector3(0.55, -0.17, -0.43), Vector3(0.71, 0.61, -0.35), Vector3(-0.47, 0.03, -0.88), Vector3(-0.06, -0.22, -0.38), 0.4),
		"heitto": _avain([0.05, 0.02, 0.02, -0.38, -0.80, -0.66], Vector3(0.62, -0.06, 0.01), Vector3(0.42, 0.20, 0.88), Vector3(0.45, 0.80, -0.40), Vector3(0.02, 0.12, -0.44), 0.4),
	}


func _avain(k: Array, c: Vector3, varsi: Vector3, kammen: Vector3, vasen: Vector3, kv: float) -> Array:
	c *= koko
	vasen *= koko
	return [PackedFloat32Array([k[0] * koko, k[1], k[2], k[3], k[4], k[5], c.x, c.y, c.z, vasen.x, vasen.y, vasen.z, kv]),
		kanta(varsi, kammen).get_rotation_quaternion()]


## Mailan kehys varren suunnasta ja kämmenpuolen suunnasta.
static func kanta(varsi: Vector3, kammen: Vector3) -> Basis:
	var yy := varsi.normalized()
	var zz := (kammen - yy * kammen.dot(yy)).normalized()
	return Basis(yy.cross(zz), yy, zz)


## Pelaaja paikalleen valmiusasentoon (erän alku).
func aseta(x: float) -> void:
	juuri = Vector3(x, 0, 0)
	v = Vector3.ZERO
	y = 0.0
	_hyppy_t = -1.0
	_alas = 0.0
	_alas_v = 0.0
	_l = {}
	_a = (avaimet.valmis[0] as PackedFloat32Array).duplicate()
	_av = PackedFloat32Array()
	_av.resize(N)
	_n = (avaimet.valmis[2] as Array).duplicate()
	_nv = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	for lr: String in ["_l", "_r"]:
		var k: Vector3 = JALAT.valmis[0 if lr == "_l" else 1]
		_jalka[lr] = {"p": _maassa(_maailmaan(Vector3(k.x, 0, k.y) * koko)), "yaw": k.z, "askel": false, "t": 0.0, "kesto": 0.2,
			"p0": Vector3.ZERO, "p1": Vector3.ZERO, "yaw0": 0.0, "nosto": 0.04, "kanta": 0.0, "kanta0": 0.0, "y": 0.0,
			"v": Vector3.ZERO, "lisa": 0.0}
	paivita(0.0)


func vaihda_tila(uusi: String) -> void:
	tila = uusi
	_tila_t = 0.0


# --- Avaruudet ja mitat --------------------------------------------------------------------------

## Piste maan pinnalla samassa kohdassa.
func _maassa(p: Vector3) -> Vector3:
	return Vector3(p.x, maa.call(p.x, p.z) if maa.is_valid() else 0.0, p.z)


func _maailmaan(p: Vector3) -> Vector3:
	return juuri + Basis(Vector3.UP, yaw) * p


func _juureen(p: Vector3) -> Vector3:
	return Basis(Vector3.UP, -yaw) * (p - juuri)


func _olat() -> Vector3:
	return (ch.bone_position("upperarm_l") + ch.bone_position("upperarm_r")) / 2.0


## Rinnan kehys juuren avaruudessa edellisen ruudun asennosta.
func _rinta() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _a[HA]), _olat() + Vector3(0, _nosto, 0))


## Käden luun paikka ja kanta, kun maila on asennossa m (origo = otteen keskipiste).
func _kasi(m: Transform3D) -> Transform3D:
	var lok := (_ote.obj_basis as Basis).orthonormalized()
	var b := m.basis.orthonormalized() * lok.transposed()
	return Transform3D(b, m.origin - b * (_ote.center as Vector3) * float(_ote.scale))


static func _rivi(taulu: Array, h: float) -> Array:
	if h <= float(taulu[0][0]):
		return taulu[0]
	for i in taulu.size() - 1:
		if h <= float(taulu[i + 1][0]):
			var w := (h - float(taulu[i][0])) / (float(taulu[i + 1][0]) - float(taulu[i][0]))
			var out: Array = []
			for k in (taulu[i] as Array).size():
				out.append(lerpf(taulu[i][k], taulu[i + 1][k], w))
			return out
	return taulu[-1]


func _ihanne(laji: String, h: float) -> Vector3:
	var r := _rivi(IHANNE[laji], h / koko)
	return Vector3(r[1], 0, -r[2]) * koko


static func _sekoita(a: Array, b: Array, w: float) -> Array:
	var out := PackedFloat32Array()
	for i in N:
		out.append(lerpf(a[0][i], b[0][i], w))
	return [out, (a[1] as Quaternion).slerp(b[1], w), [(a[2][0] as Quaternion).slerp(b[2][0], w), (a[2][1] as Quaternion).slerp(b[2][1], w),
		(a[2][2] as Quaternion).slerp(b[2][2], w)]]


## Avainasentojen oikea käsivarsi nivelkulmiksi: asento lasketaan kerran hahmolla (IK ja nivelrajat), ja sen jälkeen liike
## kulkee nivelkulmissa. Kanavat CX..CZ jäävät nollaan: ajossa ne ovat enää pieni siirto käden paikkaan (juoksun heilahdus).
func _nivelavaimet() -> void:
	for nimi: String in avaimet:
		var k: Array = avaimet[nimi]
		mitat[nimi] = [(k[0] as PackedFloat32Array).duplicate(), k[1]]
		_vartalo(k[0])
		ch.refresh_pose()
		_kasivirhe(k[0], k[1])
		k.append(_nivelet_nyt())
		k[0][CX] = 0.0
		k[0][CY] = 0.0
		k[0][CZ] = 0.0


func _nivelet_nyt() -> Array:
	var out: Array = []
	for luu: String in KASI:
		out.append(ch.skeleton.get_bone_pose_rotation(ch.skeleton.find_bone(luu)))
	return out


static func _raaka(q: Quaternion) -> Vector4:
	return Vector4(q.x, q.y, q.z, q.w)


## Sama kierto samalla etumerkillä kuin vierus (q = -q), jotta väli kulkee lyhintä tietä.
static func _v4(q: Quaternion, vierus: Vector4) -> Vector4:
	var u := Vector4(q.x, q.y, q.z, q.w)
	return u if u.dot(vierus) >= 0.0 else -u


static func _kvat(u: Vector4) -> Quaternion:
	return Quaternion(u.x, u.y, u.z, u.w).normalized()


## Taka-asento lyöntilajille pallon korkeuden mukaan.
func _taka(laji: String, h: float) -> Array:
	if laji == "yla":
		return avaimet.yla_taka
	return _sekoita(avaimet[laji + "_taka"], avaimet[laji + "_taka_ala"], clampf((1.0 - h / koko) / 0.6, 0.0, 1.0))


# --- Lyönnin suunnittelu ---------------------------------------------------------------------------

## Missä ja milloin lyönti kohtaa pallon: käy läpi pallon tulevan radan ja valitsee hetken, johon ehtii luontevimmin.
## isku = smash-nappi. Palauttaa {osuu, aika (s nyt-hetkestä), piste, laji, h, laatu (0 hyvä .. 1 huono)}.
func suunnittele(isku: bool, rata: PackedVector3Array, nyt: float, alku := 0.10, loppu := 0.60, kiire := 1.0) -> Dictionary:
	var paras := {"osuu": false, "aika": 0.24, "laji": "kammen", "h": 1.05, "laatu": 1.0, "hinta": INF}
	var t := alku
	while t <= loppu:
		var i := roundi((nyt + t) * HZ)
		if i >= rata.size():
			break
		var maailma := rata[i]
		var p := _juureen(maailma)
		p.y -= _hyppy_korkeus(t)
		var h := p.y / koko
		if h > 0.13 and h < 2.42:
			var laji := "kammen" if p.x > 0.10 else "rysty"
			if h > 1.72 or (isku and h > 1.58):
				laji = "yla"
			var ih := _ihanne(laji, p.y)
			var tarve := Vector2(p.x - ih.x, p.z - ih.z) - Vector2(0, v.x * -suunta) * t * 0.5
			var matka := tarve.length()
			var vara := _vara(t) if y <= 0.0 else 0.25
			var vajaa := maxf(0.0, matka - vara)
			var hinta := matka + absf(t - 0.27) * 1.2 * kiire + vajaa * 6.0
			# Yli 2,1 m:n korkeudelle suora käsi ei enää yllä kunnolla: odotetaan, että pallo laskeutuu.
			hinta += absf(h - 2.02) * 0.7 + maxf(0.0, h - 2.12) * 9.0 - (0.8 if isku else 0.0) if laji == "yla" else absf(h - 1.12) * 0.55
			if p.z > 0.5:
				hinta += 3.0
			# Täydestä juoksusta ei pysähdytä paikalleen: äkkijarrutus tai suunnanvaihto maksaa, joten lyönti otetaan myöhemmin.
			if y <= 0.0:
				var dx := -(p.z - ih.z)
				hinta += maxf(0.0, absf(6.0 * dx - 4.0 * v.x * suunta * t - 0.9 * t) / (t * t) - 45.0) * 0.006
			if hinta < float(paras.hinta):
				paras = {"osuu": vajaa < 0.22 and p.z < 0.45, "aika": t, "piste": maailma, "laji": laji, "h": p.y, "hinta": hinta,
					"laatu": clampf(vajaa * 2.5 + maxf(0.0, absf(t - 0.27) - 0.15) * 1.8 + maxf(0.0, matka - 0.6) * 0.35, 0.0, 1.0)}
		t += 0.01
	if not paras.has("piste"):  # palloa ei ole lähellä: lyönti ilmaan
		paras.laji = "yla" if isku else "kammen"
		paras.h = (2.0 if isku else 1.05) * koko
		var ih2 := _ihanne(paras.laji, paras.h)
		paras["piste"] = _maailmaan(Vector3(ih2.x, paras.h + _hyppy_korkeus(0.24), ih2.z))
	return paras


## Kuinka pitkälle vartalo ehtii siirtyä ajassa t (m): lyhyessä ajassa kiihtyvyys rajaa, pidemmässä vauhti.
static func _vara(t: float) -> float:
	return 0.06 + minf(3.2 * t, 10.0 * t * t)


func _hyppy_korkeus(t: float) -> float:
	return maxf(0.0, _hypyn_y(_hyppy_t + t)) if _hyppy_t >= 0.0 else 0.0


## Lantion nousu hypyssä ajan t (s napista) funktiona: jousto, ponnistus kiihtyen NOUSU sekunnissa ja vapaa lento.
static func _hypyn_y(t: float) -> float:
	t -= PONNISTUS
	if t <= 0.0:
		return 0.0
	if t < NOUSU:
		return HYPPY * t * t / (2.0 * NOUSU)
	t -= NOUSU
	return HYPPY * NOUSU / 2.0 + HYPPY * t - G * t * t / 2.0


## Aloittaa lyönnin suunnitelman mukaan. normaali = lavan suunta osumassa (maailmassa, pallon menosuuntaan), teho 0..1.
func lyo(plan: Dictionary, normaali: Vector3, teho := 0.0) -> void:
	var aika := float(plan.aika)
	_l = plan.duplicate()
	_l["t"] = 0.0
	_l["osunut"] = false
	_l["n"] = normaali.normalized()
	_l["teho"] = teho
	_l["x0"] = juuri
	_l["v0"] = v
	_l["hyppy"] = _hyppy_korkeus(aika)
	var osuma := [_sovita(), Quaternion.IDENTITY, []]
	var h := float(plan.h)
	var laji: String = plan.laji
	var taka: Array = plan.get("taka", _taka(laji, h))
	var alku := [_a.duplicate(), Quaternion.IDENTITY, _n.duplicate()]
	var tb := float(plan.get("tb", maxf(aika - ETEEN, aika * 0.42)))
	if not plan.has("taka"):  # mitä myöhemmin lyönti alkaa, sitä lyhyempi taakse vienti
		# Käsi ehtii tb:ssä taka-asentoon vain rajallisella kiihtyvyydellä (matka ~ tb²).
		taka = _sekoita(alku, taka, clampf(tb * tb * 27.0, 0.2, 1.0))
	var loppu: Array = avaimet[laji + "_loppu"]
	var rento := _sekoita(loppu, avaimet.valmis, 0.35)
	_l["ajat"] = [0.0, tb, aika, aika + SAATTO, aika + LOPPU]
	_l["avaimet"] = [alku, taka, osuma, loppu, rento]
	# Tangentit: alku nykyisestä nopeudesta, taka-asennossa käännös, osumassa lapa kulkee lentosuuntaan.
	var m: Array = []
	for k in 5:
		var r := PackedFloat32Array()
		r.resize(N)
		if k == 0:
			for i in N:
				r[i] = _av[i]
		elif k == 2 or k == 3:
			var a0: PackedFloat32Array = _l.avaimet[k - 1][0]
			var a1: PackedFloat32Array = _l.avaimet[k + 1][0]
			var dt: float = _l.ajat[k + 1] - _l.ajat[k - 1]
			for i in N:
				r[i] = (a1[i] - a0[i]) / dt * (1.0 if k == 2 else 0.5)
		m.append(r)
	_l["m"] = m
	# Lantio ja hartiat johtavat kättä (_lyontiasento), joten osumahetkellä ne ovat jo ohi avainasennosta: käsi sovitetaan siihen.
	var osumassa: PackedFloat32Array = (osuma[0] as PackedFloat32Array).duplicate()
	for i in N:
		osumassa[i] = _kayra(i, aika + _johto(i))
	_l["d1"] = osumassa[D]
	osuma[2] = _sovita_kasi(osumassa)
	# Nivelkäyrä: jokainen avain samalle puolelle kuin edellinen (kvaternion q = -q), sitten tangentit kuten kanavilla.
	var nk: Array = []
	var nm: Array = []
	for j in 3:
		var rivi: Array = []
		for k in 5:
			rivi.append(_v4(_l.avaimet[k][2][j], rivi[k - 1]) if k > 0 else _raaka(_n[j]))
		var tang: Array = [_nv[j], Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
		for k in [2, 3]:
			tang[k] = ((rivi[k + 1] as Vector4) - (rivi[k - 1] as Vector4)) / (float(_l.ajat[k + 1]) - float(_l.ajat[k - 1])) * (0.5 if k == 3 else (0.45 if j == 2 else 1.0))
		nk.append(rivi)
		nm.append(tang)
	_l["nk"] = nk
	_l["nm"] = nm
	# Etujalka astuu lyöntiin: kämmenlyönnissä ja smashissa vasen, rystyssä oikea.
	if y <= 0.0 and _hyppy_t < 0.0:
		var etu := "_r" if laji == "rysty" else "_l"
		if not _jalka[etu].askel:  # kesken oleva askel vain kääntyy osumapaikkaan
			_astu(etu, clampf(aika - 0.02, 0.14, 0.32), 0.05)
	# Sovitus kokeili osuma-asentoa hahmolla: takaisin nykyiseen, muuten seuraava ruutu lasketaan väärästä olkapäästä.
	_vartalo(_a)
	ch.refresh_pose()
	_kadet()
	ch.refresh_pose()


func lyomassa() -> bool:
	return not _l.is_empty()


## Lyönti on kohdannut pallon tällä ruudulla (kerran): ylimenevä aika sekunteina, muuten -1.
func osuma_nyt() -> float:
	if _l.is_empty() or _l.osunut or not _l.osuu or float(_l.t) < float(_l.aika):
		return -1.0
	_l.osunut = true
	return float(_l.t) - float(_l.aika)


## Osuma-asento: vartalo pallon korkeuden mukaan, ja juuri siirtyy niin, että käsi yltää. Kokeillaan hahmolla itsellään
## (vartalon ohitukset, sitten olkapään paikka), joten sama toimii eri kokoisille.
func _sovita() -> Array:
	var laji: String = _l.laji
	var h := float(_l.h)
	var r := _rivi(OSUMA[laji], h / koko)
	var ih := _ihanne(laji, h)
	var pallo: Vector3 = _l.piste
	var b := Basis(Vector3.UP, yaw)
	var kohde := pallo - b * Vector3(ih.x, 0, ih.z)
	kohde.y = juuri.y
	var siirto := kohde - juuri  # vaakataso; maan korkeus osumapaikassa _maassa(juuri + siirto)
	var vara := _vara(float(_l.aika)) if y <= 0.0 and _hyppy_t < 0.0 else 0.25
	siirto = siirto.limit_length(vara)
	var n: Vector3 = b.inverse() * (_l.n as Vector3)
	var oik := n.cross(Vector3.UP).normalized()
	var ylos := oik.cross(n).normalized()
	var psi := deg_to_rad(float(r[6]))
	var varsi := (oik if laji != "rysty" else -oik) * cos(psi) + ylos * sin(psi)
	var kb := kanta(varsi, n if laji != "rysty" else -n)
	var d := float(r[1]) * koko
	var a := PackedFloat32Array([d, r[2], r[3], r[4], r[5], r[7], 0, 0, 0, 0, 0, 0, 0.5])
	var vas: Vector3 = VASEN_OSUMA[laji] * koko
	a[VX] = vas.x
	a[VY] = vas.y
	a[VZ] = vas.z
	for kierros in 4:
		_vartalo(a)
		ch.refresh_pose()
		var ylhaalla := Vector3(0, float(_l.hyppy) - a[D], 0)
		var olka: Vector3 = ch.bone_position("upperarm_r") + ylhaalla
		var lapa := b.inverse() * (pallo - _maassa(juuri + siirto)) - n * (PALLO_R + LAPA_PAKSUUS / 2.0)
		var ka := _kasi(Transform3D(kb, lapa - kb.y * LAPA_KESKI))
		var ero := ka.origin - olka
		var yli := ero.length() - _kasipituus * 0.97
		var vaaka := Vector3(ero.x, 0, ero.z)
		if yli > 0.0:
			if ero.y < -0.3 * koko and a[D] < 0.42 * koko:  # matala pallo: polvista alas
				a[D] = minf(a[D] + yli * 0.8, 0.42 * koko)
			siirto += b * vaaka.normalized() * yli * 1.1
		elif ero.length() < 0.30 * koko:  # pallo vartalossa kiinni: askel taakse
			siirto -= b * Vector3(ero.x * 0.5, 0, -1).normalized() * (0.30 * koko - ero.length())
	siirto = siirto.limit_length(vara + 0.3)
	siirto.x = clampf(juuri.x + siirto.x, x_raja.x - 0.5, x_raja.y + 0.5) - juuri.x
	_l["x1"] = _maassa(juuri + siirto)
	return a


## Käsivarren nivelet osumassa: vartalo on asennossa a (osumahetken kanavat) ja juuri paikassa x1, ja lapa sovitetaan palloon.
func _sovita_kasi(a: PackedFloat32Array) -> Array:
	var laji: String = _l.laji
	var r := _rivi(OSUMA[laji], float(_l.h) / koko)
	var b := Basis(Vector3.UP, yaw)
	var n: Vector3 = b.inverse() * (_l.n as Vector3)
	var oik := n.cross(Vector3.UP).normalized()
	var ylos := oik.cross(n).normalized()
	var psi := deg_to_rad(float(r[6]))
	var kammen := n if laji != "rysty" else -n
	_vartalo(a)
	ch.refresh_pose()
	var rk := Transform3D(Basis(Vector3.UP, a[HA]), _olat() + Vector3(0, float(_l.hyppy) - a[D], 0))
	var c := rk.affine_inverse() * (b.inverse() * ((_l.piste as Vector3) - (_l.x1 as Vector3)) - n * (PALLO_R + LAPA_PAKSUUS / 2.0))
	a = a.duplicate()
	a[K] = r[7]
	a[CX] = c.x
	a[CY] = c.y
	a[CZ] = c.z
	# Taulukon ranne ja kyynärpää sopivat tavallisiin lyönteihin. Jos nivelrajat eivät riitä tähän lavan suuntaan tai olkavarsi
	# joutuisi pyörähtämään ympäri taka-asennosta, kokeillaan toista kyynärpään ja varren kulmaa ja otetaan paras.
	var taka: Array = _taka(laji, float(_l.h))[2]
	var paras := []
	var virhe := INF
	for dp: float in [0.0, -0.3, 0.3, 0.6]:
		for dk: float in [0.0, 0.5, 1.0, -0.4]:
			var s := (oik if laji != "rysty" else -oik) * cos(psi + dp) + ylos * sin(psi + dp)
			var q := (Basis(Vector3.UP, -a[HA]) * kanta(s, kammen)).get_rotation_quaternion()
			var ak := a.duplicate()
			ak[K] = a[K] + dk
			var e := _kasivirhe(ak, q)
			var nivelet := _nivelet_nyt()
			var matka := 0.0
			for j in 3:
				matka += (nivelet[j] as Quaternion).angle_to(taka[j])
			if e < 0.02 and matka < 2.4:
				return nivelet
			if e + matka * 0.06 < virhe:
				virhe = e + matka * 0.06
				paras = nivelet
	return paras


## Kuinka kauas käsi jää tavoitteestaan (m, kulmavirhe mukana), kun nivelrajat on otettu huomioon. Vartalo on jo asennossa a.
func _kasivirhe(a: PackedFloat32Array, q: Quaternion) -> float:
	var ennen := [_a, _q, _l, _nosto]
	_a = a
	_q = q
	_l = {}
	_nosto = 0.0
	_kadet_ik()
	ch.refresh_pose()
	var ik: Array = ch._ik["arm_r"]
	var kasi: Basis = (ch.model.transform * ch.skeleton.transform).basis.orthonormalized() * ch.skeleton.get_bone_global_pose(ch.skeleton.find_bone("hand_r")).basis.orthonormalized()
	var e := (ch.bone_position("hand_r") as Vector3).distance_to(ik[3]) + 0.25 * kasi.get_rotation_quaternion().angle_to((ik[6] as Basis).get_rotation_quaternion())
	_a = ennen[0]
	_q = ennen[1]
	_l = ennen[2]
	_nosto = ennen[3]
	return e


## Pallo lähestyy: seuraava lyönti ennakoidaan (kylki kääntyy ja maila lähtee taakse ennen nappia).
func odota(rata: PackedVector3Array, nyt: float) -> void:
	if rata.is_empty():
		_odotus = {}
		return
	var p := suunnittele(false, rata, nyt, 0.05, 1.5, 0.0)
	if p.osuu or float(p.hinta) < 3.0:
		_odotus = p
		var ih := _ihanne(p.laji, p.h)
		var ero := _juureen(p.piste).x - ih.x
		z_kohde = clampf(juuri.z + (Basis(Vector3.UP, yaw) * Vector3(ero, 0, 0)).z, -0.75, 0.75)
	else:
		_odotus = {}


func ei_odota() -> void:
	_odotus = {}
	z_kohde = 0.0


## Vastustaja osui palloon: pieni hyppyaskel (split step), josta lähtee kumpaankin suuntaan.
func havahdu() -> void:
	if _l.is_empty() and y <= 0.0 and _hyppy_t < 0.0 and _hop < 0.0:
		_hop = 0.0


func hyppaa() -> void:
	if not _l.is_empty() and float(_l.t) < float(_l.aika):
		return  # lyönti on jo mitoitettu maasta (tai ilmasta): hyppy kesken lyönnin veisi mailan ohi pallosta
	if y <= 0.0 and _hyppy_t < 0.0:
		_hyppy_t = 0.0


# --- Ruutu ---------------------------------------------------------------------------------------

func paivita(delta: float) -> void:
	_aika += delta
	_tila_t += delta
	if not _l.is_empty():
		_l.t = float(_l.t) + delta
	_liike(delta)
	_asento(delta)
	_askeleet(delta)
	_lantio(delta)
	ch.rotation = Vector3(0, yaw, 0)
	ch.position = juuri + Vector3(0, _nosto, 0)
	_vartalo(_a)
	_kadet()
	_jalat(delta)
	_katso(delta)
	if not _l.is_empty() and float(_l.t) > float(_l.aika) + LOPPU:
		_l = {}


func _liike(delta: float) -> void:
	var v0 := v
	if not _l.is_empty() and float(_l.t) <= float(_l.aika):
		# Lyöntiin: juuri osumapaikkaan niin, että paino siirtyy eteen osuman yli.
		var aika := float(_l.aika)
		var u := clampf(float(_l.t) / aika, 0.0, 1.0)
		var p0: Vector3 = _l.x0
		var p1: Vector3 = _l.x1
		var m0: Vector3 = (_l.v0 as Vector3) * aika
		var m1 := Vector3(suunta * 0.45, 0, 0) * aika
		var u2 := u * u
		var u3 := u2 * u
		var uusi := (2.0 * u3 - 3.0 * u2 + 1.0) * p0 + (u3 - 2.0 * u2 + u) * m0 + (3.0 * u2 - 2.0 * u3) * p1 + (u3 - u2) * m1
		if delta > 0.0:
			v = (uusi - juuri) / delta
		juuri = uusi
	else:
		var hidas := 0.35 if not _l.is_empty() else (0.8 if kohde_v * suunta < 0.0 else 1.0)  # taaksepäin peruuttaa hitaammin
		if y > 0.0:
			v.x = move_toward(v.x, kohde_v, KIIHTYVYYS * 0.25 * delta)
		else:
			v.x = move_toward(v.x, kohde_v * hidas, KIIHTYVYYS * delta)
		var dz := z_kohde - juuri.z
		v.z = move_toward(v.z, clampf(dz * 6.0, -1.3, 1.3), 9.0 * delta)
		juuri += v * delta
	# Lyöntiin saa kurottaa hieman alueen yli; takaisin palataan juosten eikä hypähtäen.
	var alueella := clampf(juuri.x, x_raja.x, x_raja.y)
	if not _l.is_empty():
		juuri.x = clampf(juuri.x, x_raja.x - 0.5, x_raja.y + 0.5)
	else:
		juuri.x = move_toward(juuri.x, alueella, NOPEUS * maxf(delta, 0.0)) if absf(juuri.x - alueella) > 0.03 else alueella
		if (alueella - juuri.x) * v.x < 0.0 or (juuri.x == alueella and v.x != 0.0 and (alueella == x_raja.x and v.x < 0.0 or alueella == x_raja.y and v.x > 0.0)):
			v.x = 0.0
	juuri = _maassa(juuri)
	v.y = 0.0
	if delta > 0.0:
		_kiihtyvyys = lerpf(_kiihtyvyys, clampf((v.x - v0.x) / delta * suunta, -25.0, 25.0), 1.0 - exp(-14.0 * delta))
	# Hyppy: jousto, ponnistus ja alastulo polvilla.
	if _hyppy_t >= 0.0:
		_hyppy_t += delta
		var korkeus := _hypyn_y(_hyppy_t)
		y = maxf(0.0, korkeus)
		if y <= 0.0 and _hyppy_t > PONNISTUS + NOUSU:
			_hyppy_t = -1.0
			_alas_v = HYPPY  # polvet jatkavat alas samaa vauhtia
			_alas = -korkeus - HYPPY * delta  # _lantio liikuttaa vielä tämän ruudun verran
			_laskeudu()
	if _hop >= 0.0:
		_hop += delta
		var u := _hop / 0.2
		_hop_y = 0.05 * 4.0 * u * (1.0 - u) if u < 1.0 else 0.0
		if u >= 1.0:
			_hop = -1.0
			_alas_v += 1.0
			if askel_cb.is_valid():
				askel_cb.call(0.4)


## Tavoiteasento ja sen seuraaminen: lyönnissä tarkka käyrä, muuten jousi.
func _asento(delta: float) -> void:
	if not _l.is_empty():
		_lyontiasento(delta)
		return
	var kohde: Array = avaimet.valmis
	var w := 13.0
	match tila:
		"ilo":
			kohde = _sekoita(avaimet.ilo, avaimet.valmis, 0.0)
			var jytky := absf(sin(_tila_t * 7.0))
			kohde[0][CY] += 0.10 * jytky
			kohde[0][VY] += -0.10 * jytky
			kohde[0][D] += 0.05 * (1.0 - jytky)
			if _tila_t > 1.3:
				kohde = _sekoita(kohde, avaimet.valmis, smoothstep(1.3, 1.8, _tila_t))
		"voitto":
			kohde = _sekoita(avaimet.voitto, avaimet.valmis, 0.0)
			var k := sin(_tila_t * 8.0)
			kohde[0][S] = 0.10 * sin(_tila_t * 4.0)
			kohde[0][CY] += 0.05 * k
			kohde[0][VY] += 0.05 * k
			kohde[0][HA] = 0.18 * sin(_tila_t * 4.0)
			if _tila_t < 2.6 and y <= 0.0 and _hop < 0.0 and fmod(_tila_t, 0.55) < 0.05:
				_hop = 0.0
		"suru":
			kohde = _sekoita(avaimet.suru, avaimet.valmis, 0.0)
			kohde[0][CX] += 0.06 * koko  # maila roikkuu reiden vieressä
			w = 6.0
		_:
			if pallo_kadessa:
				kohde = avaimet.syotto
			elif not _odotus.is_empty():
				var t := float(_odotus.aika)
				var valmius := 0.8 * smoothstep(0.80, 0.28, t)
				kohde = _sekoita(avaimet.valmis, _taka(_odotus.laji, _odotus.h), valmius)
				w = lerpf(12.0, 10.0, valmius)
			# Valmiusasennon pieni pomppu päkiöillä ja hengitys.
			kohde = [(kohde[0] as PackedFloat32Array).duplicate(), kohde[1], kohde[2]]
			var eloisa := 1.0 if not pallo_kadessa else 0.35
			kohde[0][D] += 0.012 * eloisa * sin(_aika * TAU * 1.9 + suunta)
			kohde[0][CY] += 0.010 * eloisa * sin(_aika * TAU * 1.9 + suunta - 0.7)
			kohde[0][HA] += 0.03 * eloisa * sin(_aika * TAU * 0.5 + suunta)
	# Juoksu: kumarrus kiihdytyksen ja nopeuden mukaan, lantio ja hartiat askelten vastatahtiin, kädet mukana.
	var eteen := v.x * suunta
	var osuus := clampf(absf(eteen) / NOPEUS, 0.0, 1.0)
	var ka: PackedFloat32Array = kohde[0]
	ka[E] += clampf(eteen * 0.035 + _kiihtyvyys * 0.012, -0.24, 0.30)
	var tahti := clampf((_juureen(_jalka["_r"].p).z - _juureen(_jalka["_l"].p).z) / (0.8 * koko), -1.0, 1.0) * osuus if not _jalka.is_empty() else 0.0
	ka[L] += -0.16 * tahti
	ka[HA] += 0.22 * tahti
	ka[CZ] += -0.07 * tahti * koko
	ka[VZ] += 0.16 * tahti * koko
	ka[VY] += (0.05 * osuus - 0.04 * absf(tahti)) * koko
	if _hyppy_t >= 0.0 and _hyppy_t < PONNISTUS:
		ka[D] += 0.20 * koko
	if delta <= 0.0:
		return
	# Kriittisesti vaimennettu jousi, pieninä askelina (30 ruudun videolla sama liike).
	var n := maxi(1, ceili(delta * 120.0))
	var dt := delta / n
	for s in n:
		for i in N:
			var kk := w * w * (1.6 if i == D else 1.0)
			_av[i] += ((ka[i] - _a[i]) * kk - _av[i] * 2.0 * sqrt(kk)) * dt
			_a[i] += _av[i] * dt
		for j in 3:
			var nyt := _raaka(_n[j])
			var pyri := _v4(kohde[2][j], nyt)
			_nv[j] = (_nv[j] as Vector4) + ((pyri - nyt) * w * w - (_nv[j] as Vector4) * 2.0 * w) * dt
			_n[j] = _kvat(nyt + (_nv[j] as Vector4) * dt)


## Lyöntikäyrä: lantio johtaa hartioita ja hartiat kättä (liikeketju jaloista lapaan).
func _lyontiasento(delta: float) -> void:
	var t := float(_l.t)
	var vanha := _a.duplicate()
	for i in N:
		_a[i] = _kayra(i, t + _johto(i))
	if delta > 0.0:
		for i in N:
			_av[i] = clampf((_a[i] - vanha[i]) / delta, -12.0, 12.0)
	for j in 3:
		var ennen := _raaka(_n[j])
		_n[j] = _kvat(_hermite(_l.nk[j], _l.nm[j], t))
		if delta > 0.0:
			_nv[j] = (_v4(_n[j], ennen) - ennen) / delta


## Kuinka paljon kanava kulkee kättä edellä (s).
static func _johto(i: int) -> float:
	return 0.05 if i == L else (0.03 if i == HA else (0.02 if i == E or i == S else 0.0))


func _hermite(p: Array, m: Array, t: float) -> Vector4:
	var ajat: Array = _l.ajat
	var k := 0
	while k < 3 and t > float(ajat[k + 1]):
		k += 1
	var dt := maxf(0.001, float(ajat[k + 1]) - float(ajat[k]))
	var u := clampf((t - float(ajat[k])) / dt, 0.0, 1.0)
	var u2 := u * u
	var u3 := u2 * u
	return (p[k] as Vector4) * (2.0 * u3 - 3.0 * u2 + 1.0) + (m[k] as Vector4) * ((u3 - 2.0 * u2 + u) * dt) \
		+ (p[k + 1] as Vector4) * (3.0 * u2 - 2.0 * u3) + (m[k + 1] as Vector4) * ((u3 - u2) * dt)


func _kayra(i: int, t: float) -> float:
	var ajat: Array = _l.ajat
	var k := 0
	while k < 3 and t > float(ajat[k + 1]):
		k += 1
	var dt := maxf(0.001, float(ajat[k + 1]) - float(ajat[k]))
	var u := clampf((t - float(ajat[k])) / dt, 0.0, 1.0)
	var u2 := u * u
	var u3 := u2 * u
	return (2.0 * u3 - 3.0 * u2 + 1.0) * float(_l.avaimet[k][0][i]) + (u3 - 2.0 * u2 + u) * dt * float(_l.m[k][i]) \
		+ (3.0 * u2 - 2.0 * u3) * float(_l.avaimet[k + 1][0][i]) + (u3 - u2) * dt * float(_l.m[k + 1][i])


# --- Jalat ---------------------------------------------------------------------------------------

func _asennon_nimi() -> String:
	if not _l.is_empty() and float(_l.t) < float(_l.aika) + 0.12:
		return _l.laji
	if tila == "suru" or tila == "voitto":
		return "seisoo"
	return "valmis"


func _koti(lr: String) -> Vector3:
	return JALAT[_asennon_nimi()][0 if lr == "_l" else 1]


## Jalan laskeutumispaikka: kotipaikka juuren alla, juoksussa sen verran edellä, että juuri ehtii jalan päälle.
func _laskupaikka(lr: String, aikaa: float) -> Vector3:
	var k := _koti(lr)
	var osuus := clampf(absf(v.x) / NOPEUS, 0.0, 1.0)
	var j := juuri + v * (aikaa + 0.10 * osuus)
	if not _l.is_empty() and float(_l.t) < float(_l.aika):
		j = _l.x1  # lyöntiaskel osumapaikan mukaan
	return j + Basis(Vector3.UP, yaw) * Vector3(k.x * (1.0 - 0.45 * osuus), 0, k.y * (1.0 - osuus)) * koko


func _astu(lr: String, kesto: float, nosto: float) -> void:
	var j: Dictionary = _jalka[lr]
	j.askel = true
	j.t = 0.0
	j.kesto = kesto
	j.p0 = j.p
	j.p1 = _laskupaikka(lr, kesto)
	j.yaw0 = j.yaw
	j.kanta0 = j.kanta
	j.nosto = nosto


func _laskeudu() -> void:
	for lr: String in _jalka:
		var j: Dictionary = _jalka[lr]
		j.y = 0.0
		j.v = Vector3.ZERO
		j.askel = false
	if askel_cb.is_valid():
		askel_cb.call(1.0)


func _askeleet(delta: float) -> void:
	var osuus := clampf(Vector2(v.x, v.z).length() / NOPEUS, 0.0, 1.0)
	if y <= 0.0:
		_ilmassa = false
	else:  # ilmassa: jalat vartalon mukana, saksaus lyönnissä
		for lr: String in _jalka:
			var j: Dictionary = _jalka[lr]
			var k: Vector3 = JALAT.yla[0 if lr == "_l" else 1]
			var kohta := _maailmaan(Vector3(k.x, 0, k.y * 0.8) * koko)
			var w := 1.0 - exp(-10.0 * smoothstep(0.0, 0.2, y) * delta)
			# Jousi, joka lähtee jalan omasta vauhdista: kesken askeleen oleva jalka ei pysähdy ponnistukseen.
			var n := maxi(1, ceili(delta * 120.0))
			for s in n if float(j.y) > 0.004 else 0:  # maassa oleva jalka pysyy, kunnes irtoaa
				j.v = (j.v as Vector3) + ((kohta - (j.p as Vector3)) * 100.0 + (v - (j.v as Vector3)) * 20.0) * delta / n
				j.p = (j.p as Vector3) + (j.v as Vector3) * delta / n
			j.p = _maassa(j.p)
			j.yaw = lerp_angle(j.yaw, k.z * 0.5, w)
			var koukku := (0.05 if lr == "_l" else 0.16) * smoothstep(0.02, 0.25, y)
			var korkeus := maxf(0.0, y - 0.05 + koukku)
			if not _ilmassa:
				j.lisa = maxf(0.0, float(j.y) - korkeus)
			j.lisa = float(j.lisa) * exp(-9.0 * delta)
			j.y = korkeus + float(j.lisa)
			j.kanta = lerpf(j.kanta, 0.75, w)
			j.askel = false
		_ilmassa = true
		return
	for lr: String in _jalka:
		var j: Dictionary = _jalka[lr]
		if not j.askel:
			continue
		j.t += delta
		var u := clampf(j.t / float(j.kesto), 0.0, 1.0)
		if u < 0.75:
			j.p1 = (j.p1 as Vector3).lerp(_laskupaikka(lr, float(j.kesto) - j.t), 1.0 - exp(-14.0 * delta))
		var s := u * u * (3.0 - 2.0 * u)
		var uusi := _maassa((j.p0 as Vector3).lerp(j.p1, s))
		if delta > 0.0:
			j.v = (uusi - (j.p as Vector3)) / delta
		j.p = uusi
		j.yaw = lerp_angle(j.yaw0, _koti(lr).z, s)
		j.y = float(j.nosto) * sin(PI * pow(u, 0.85))
		# Irti päkiältä, juoksussa eteen kantapää edellä, taaksepäin varpaat edellä.
		var lopuksi := -0.16 * osuus if v.x * suunta > 0.4 else 0.18
		j.kanta = lerpf(lerpf(j.kanta0, 0.55 * osuus + 0.15, smoothstep(0.0, 0.4, u)), lopuksi, smoothstep(0.45, 1.0, u))
		if u >= 1.0:
			j.askel = false
			j.y = 0.0
			j.v = Vector3.ZERO
			if askel_cb.is_valid():
				askel_cb.call(0.25 + 0.6 * osuus)
	# Uusi askel sille jalalle, joka on eniten jäljessä.
	var paras := ""
	var paras_ero := 1.0
	# Lähtö: ensimmäinen askel heti, ja askelpituus kasvaa vauhdin mukana parissa askelessa.
	_vauhti = lerpf(_vauhti, osuus, 1.0 - exp(-(5.0 if osuus > _vauhti else 14.0) * delta))
	var raja := lerpf(0.075, 0.42, _vauhti) * koko
	if not _l.is_empty() and float(_l.t) < float(_l.aika) + 0.10:
		raja = 0.55 * koko
	for lr: String in _jalka:
		var j: Dictionary = _jalka[lr]
		if j.askel:
			continue
		var toinen: Dictionary = _jalka["_r" if lr == "_l" else "_l"]
		# Juoksussa jalka irtoaa ennen kuin toinen on maassa (lentovaihe); venyvä jalka irtoaa aikaisemmin kuin lantio painuu.
		var jalessa := absf(_juureen(j.p).z) / koko
		if toinen.askel and (osuus < 0.45 or toinen.t < float(toinen.kesto) * (0.62 if jalessa < 0.46 else 0.3)):
			continue
		var ero := (_laskupaikka(lr, 0.0) - v * 0.10 * osuus - (j.p as Vector3)).length() / raja
		ero = maxf(ero, absf(angle_difference(j.yaw, _koti(lr).z)) / 0.6 if osuus < 0.3 and _l.is_empty() else 0.0)
		if ero > paras_ero:
			paras_ero = ero
			paras = lr
	if paras != "":
		_astu(paras, lerpf(0.17, 0.25, _vauhti), lerpf(0.035, 0.10, osuus))


## Polvien jousto niin, että maassa olevat jalat yltävät: pitkä askel laskee lantiota.
func _lantio(delta: float) -> void:
	var osa := delta / 4.0
	for s in 4:
		_alas_v += (-_alas * 110.0 - _alas_v * 21.0) * osa
		_alas += _alas_v * osa
	var tarve := _a[D] + _alas
	if y <= 0.0:
		var pohja := _pohja()
		for lr: String in _jalka:
			var j: Dictionary = _jalka[lr]
			var lonkka: Vector3 = ch.bone_position("thigh" + lr)
			var nilkka := _juureen(j.p)
			nilkka.y += float(j.y) + pohja
			var nousu := sin(clampf(j.kanta, 0.0, 1.2)) * 0.15
			nilkka += Basis(Vector3.UP, j.yaw) * Vector3(0, nousu, -nousu * 0.35)
			var vaaka := Vector2(lonkka.x - nilkka.x, lonkka.z - nilkka.z).length()
			var pit := _jalkapituus * 0.985
			var korkeus := nilkka.y + sqrt(maxf(0.04, pit * pit - vaaka * vaaka))
			tarve = maxf(tarve, lonkka.y - korkeus)
	tarve = minf(tarve, 0.50 * koko)
	_lasku = tarve if delta <= 0.0 or tarve > _lasku else lerpf(_lasku, tarve, 1.0 - exp(-16.0 * delta))
	_nosto = y + _hop_y - _lasku


func _pohja() -> float:
	return Pose.FOOT_H + float(ch.shoe_sole)


func _jalat(delta: float) -> void:
	for lr: String in _jalka:
		var j: Dictionary = _jalka[lr]
		var jp := _juureen(j.p)
		if not j.askel and y <= 0.0:
			# Kantapää nousee, kun vartalo menee jalan ohi (ja valmiusasennossa hieman: paino päkiöillä).
			var tausta := jp.z - 0.17 * koko
			var kanta_k := clampf(tausta * 2.4, 0.0, 0.95) + (0.10 if tila == "valmis" else 0.0)
			j.kanta = lerpf(j.kanta, kanta_k, 1.0 - exp(-18.0 * delta)) if delta > 0.0 else kanta_k
		var pohja := _pohja()
		var asento := Basis(Vector3.UP, j.yaw)
		var kohta := Vector3(jp.x, jp.y + float(j.y) + _hop_y * 0.8 + pohja, jp.z)
		var kierto := Basis(Vector3.RIGHT, -float(j.kanta))
		if float(j.kanta) > 0.0:
			var pakia := Vector3(0, -pohja, -0.16)
			kohta += asento * (pakia - kierto * pakia)
		else:
			var kantapaa := Vector3(0, -pohja, 0.05)
			kohta += asento * (kantapaa - kierto * kantapaa)
		kohta.y -= _nosto
		var etu := Basis(Vector3.UP, lerpf(j.yaw, _a[L], 0.35)) * Vector3(0.06 if lr == "_r" else -0.06, 0, -1)
		var lonkka: Vector3 = ch.bone_position("thigh" + lr)
		var polvi := (lonkka + kohta) / 2.0 + etu.normalized() * 0.6
		ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, kohta, polvi)
		ch.set_ik_orient("leg" + lr, asento * kierto * Contact.foot_basis(ch, lr, true), 1.0)


# --- Vartalo, kädet ja pää ------------------------------------------------------------------------

func _vartalo(a: PackedFloat32Array) -> void:
	var lantio := Basis(Vector3.UP, a[L]) * Basis(Vector3.RIGHT, -a[E] * 0.4) * Basis(Vector3.BACK, -a[S] * 0.35)
	var rinta := Basis(Vector3.UP, a[HA]) * Basis(Vector3.RIGHT, -a[E]) * Basis(Vector3.BACK, -a[S])
	_ohita("pelvis", lantio.get_rotation_quaternion())
	var q := (rinta * lantio.inverse()).get_rotation_quaternion()
	var kolmas := Quaternion.IDENTITY.slerp(q, 1.0 / 3.0)
	for s: String in ["spine_01", "spine_02", "spine_03"]:
		_ohita(s, kolmas)


func _ohita(luu: String, q: Quaternion) -> void:
	q = q.normalized()
	if q.w < 0.0:
		q = -q
	var k := q.get_angle()
	ch.set_override(luu, q.get_axis() if k > 0.0001 else Vector3.UP, k if k > 0.0001 else 0.0)


## Kyynärpään suunta: levossa alas ja hieman ulos, kiertyy käsivarren suunnan mukana (ylhäällä eteen, alhaalla taakse).
static func _kyynarpaa(olka: Vector3, kasi: Vector3, h: float, kulma: float, vasen: bool) -> Vector3:
	var b := Basis(Vector3.UP, h)
	var u := b.inverse() * (kasi - olka).normalized()
	var q := Quaternion(Vector3.FORWARD, u) if u.dot(Vector3.FORWARD) > -0.999 else Quaternion(Vector3.UP, PI)
	var s := -1.0 if vasen else 1.0
	var suunta_k := Vector3(sin(kulma) * s, -cos(kulma), 0)
	return (olka + kasi) / 2.0 + b * (q * suunta_k) * 0.4


## Oikea käsivarsi nivelkulmista (_n) ja vasen käsi paikkaansa.
func _kadet() -> void:
	var siirto := Basis(Vector3.UP, _a[HA]) * Vector3(_a[CX], _a[CY], _a[CZ])
	if not _l.is_empty() and _l.has("d1"):
		# Osuman ympärillä käsi korjaa sen, minkä alueen raja ja jalkojen ulottuvuus muuttivat suunnitellusta.
		var t := float(_l.t) - float(_l.aika)
		var w := smoothstep(-0.12, -0.01, t) * (1.0 - smoothstep(0.01, 0.12, t))
		var yli := (_l.x1 as Vector3).x - clampf((_l.x1 as Vector3).x, x_raja.x - 0.5, x_raja.y + 0.5)
		var ero := Basis(Vector3.UP, -yaw) * Vector3(yli, 0, 0) + Vector3(0, _lasku - _a[D] - _hop_y, 0)
		siirto += ero.limit_length(0.25) * w
		# Matala kämmenlyönti: maila kiertää reiden ulkopuolelta.
		if _l.laji == "kammen":
			var u := clampf((float(_l.t) - float(_l.ajat[1])) / (float(_l.aika) - float(_l.ajat[1])), 0.0, 1.0)
			siirto += Basis(Vector3.UP, _a[HA]) * Vector3(0.12, 0, 0) * koko * sin(PI * u) * sin(PI * u) * (1.0 - smoothstep(0.65, 1.0, float(_l.h) / koko))
	ch.clear_ik_chain("arm_r")
	ch.set_joint_pose("arm_r", KASI[0], KASI[1], KASI[2], _n, siirto)
	_vasen_kasi(_rinta())


## Mitoitus: maila paikkaan (CX..CZ) ja kiertoon _q rinnan avaruudessa IK:lla. Vain avainasentojen ja osuman sovitukseen.
func _kadet_ik() -> void:
	var rk := _rinta()
	var kb := rk.basis * Basis(_q)
	var lapa := rk * Vector3(_a[CX], _a[CY], _a[CZ])
	var ylos := Vector3(0, _nosto, 0)
	var olka: Vector3 = ch.bone_position("upperarm_r") + ylos
	var ka := _kasi(Transform3D(kb, lapa - kb.y * LAPA_KESKI))
	# Kyynärpää jää hieman koukkuun: ei täysin suoraa käsivartta.
	var ero := ka.origin - olka
	if ero.length() > _kasipituus * 0.985:
		ka.origin = olka + ero.normalized() * _kasipituus * 0.985
	ch.clear_joint_pose("arm_r")
	ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", ka.origin - ylos, _kyynarpaa(olka, ka.origin, _a[HA], _a[K], false) - ylos)
	ch.set_ik_orient("arm_r", ka.basis, 1.0)
	_vasen_kasi(rk)


func _vasen_kasi(rk: Transform3D) -> void:
	var ylos := Vector3(0, _nosto, 0)
	var olka_v: Vector3 = ch.bone_position("upperarm_l") + ylos
	var vas := rk * Vector3(_a[VX], _a[VY], _a[VZ])
	ch.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", vas - ylos, _kyynarpaa(olka_v, vas, _a[HA], _a[KV], true) - ylos)
	if pallo_kadessa and not _pallokasi.is_empty():
		var sormet := Basis(Vector3.UP, _a[HA]) * Vector3(0.35, 0.05, -1.0)
		ch.set_ik_orient("arm_l", Pose.palm_basis(ch, "_l", sormet, Vector3(0.1, 1, 0.1)), 1.0)


## Ote pallosta vasemmalla kädellä (syöttö) tai käsi vapaaksi.
func ota_pallo(on: bool) -> void:
	if on == pallo_kadessa:
		return
	pallo_kadessa = on
	if on and not _pallokasi.is_empty():
		ch.set_grip("_l", _pallokasi.rots)
	else:
		ch.clear_grip("_l")


## Pallon paikka vasemmassa kädessä (maailma = hahmon vanhempi).
func pallon_paikka() -> Vector3:
	if _pallokasi.is_empty():
		return _maailmaan(Vector3(-0.1, 1.2, -0.4))
	var kasi: Transform3D = ch.model.transform * ch.skeleton.transform * ch.skeleton.get_bone_global_pose(ch.skeleton.find_bone("hand_l"))
	return ch.transform * (kasi * (_pallokasi.center as Vector3))


## Lavan keskipiste oikeasti näkyvässä asennossa (hahmon vanhemman avaruus).
func lapa_nyt() -> Transform3D:
	var kasi: Transform3D = ch.model.transform * ch.skeleton.transform * ch.skeleton.get_bone_global_pose(ch.skeleton.find_bone("hand_r"))
	var m := ch.transform * kasi * Transform3D(_ote.obj_basis, _ote.center)
	return Transform3D(m.basis.orthonormalized(), m * Vector3(0, LAPA_KESKI, 0))


## Katse seuraa palloa: kaula ja pää kääntyvät yhdessä, ja pää pysyy pystyssä, vaikka vartalo kallistuu.
func _katso(delta: float) -> void:
	var paa: Vector3 = _maailmaan(ch.bone_position("Head") + Vector3(0, _nosto + 0.08, 0))
	var kohde := katse
	if tila == "suru":
		kohde = _maailmaan(Vector3(0.35 * sin(_tila_t * 5.0) * smoothstep(0.4, 0.8, _tila_t), 0.35, -1.2))
	var d := Basis(Vector3.UP, -yaw) * (kohde - paa)
	if d.length() > 0.05:
		_katse_s = _katse_s.slerp(d.normalized(), 1.0 - exp(-16.0 * delta)).normalized() if delta > 0.0 and _katse_s.dot(d.normalized()) > -0.99 else d.normalized()
	var kaanto := clampf(atan2(-_katse_s.x, -_katse_s.z), _a[HA] - 1.25, _a[HA] + 1.25)
	var nosto := clampf(asin(clampf(_katse_s.y, -1.0, 1.0)), -0.75, 0.75)
	var haluttu := Basis(Vector3.UP, kaanto) * Basis(Vector3.RIGHT, nosto)
	var rinta := Basis(Vector3.UP, _a[HA]) * Basis(Vector3.RIGHT, -_a[E]) * Basis(Vector3.BACK, -_a[S])
	var q := (haluttu * rinta.inverse()).get_rotation_quaternion()
	_ohita("neck_01", Quaternion.IDENTITY.slerp(q, 0.42))
	_ohita("Head", Quaternion.IDENTITY.slerp(q, 0.50))


# --- Syöttö ---------------------------------------------------------------------------------------

const SYOTTO_T := 0.66  # napista osumaan
const HEITTO_T := 0.22  # pallo irti kädestä

## Syötön osumapiste (maailma): pallo heitetään ylös oikealle eteen ja lyödään kämmenellä.
func syottopiste() -> Vector3:
	return _maailmaan(Vector3(0.48, 1.15, -0.48) * koko)


## Käynnissä olevan syötön osumapiste (juuri liikkuu lyöntiin, piste ei).
func syottopiste_l() -> Vector3:
	return _l.piste if not _l.is_empty() else syottopiste()


## Syöttö: vasen heittää pallon ja maila vie taakse, sitten kämmenlyönti. normaali kuten lyo.
func syota(normaali: Vector3) -> void:
	var p := syottopiste()
	# Taka-asento on heittoasento: vasen käsi ylhäällä. Se saavutetaan heiton jälkeen.
	lyo({"osuu": true, "aika": SYOTTO_T, "piste": p, "laji": "kammen", "h": _juureen(p).y, "laatu": 0.0, "taka": avaimet.heitto,
		"tb": SYOTTO_T - ETEEN - 0.06}, normaali, 0.1)
