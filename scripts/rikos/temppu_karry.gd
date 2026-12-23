extends RefCounted
## T6 Ostoskärryralli (#110, temput.gd:n VHS-temppu): pelaaja istuu K-marketin ostoskärryssä polvet koukussa, kärrypoika
## Kake työntää vauhtiin ja päästää irti, ja kärry rullaa suoraa linjaa K-marketin pihan poikki. Pelaaja ohjaa painollaan
## viiden tötsäportin läpi (portit vuorotellen linjan molemmin puolin). Tötsään osuminen tai portin ohitus kaataa kärryn
## (otto pieleen, uusi yritys heti tötsiltä), kaikki portit = purkissa. Reiska kuvaa linjan päästä, joten kuvassa kärry
## tulee kohti ja ohjaus on kuvan suuntainen (vasen = kuvan vasen).
##
## Linjan kehys: s = matka lähdöstä (m), x = sivupoikkeama kuvan oikealle (Reiskan etsimestä katsoen, eli kärryn
## vasemmalle). Kärryn oma kehys: -Z = keula (kuten hahmoilla), +X = kärryn oikea, origo maassa pyörien keskellä.
## Kake (K-marketin kärrypoika) on keksitty hahmo.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")

const KAKE_LOOK := {"kuka": "kake", "shirt": Color(0.78, 0.1, 0.1), "pants": Color(0.2, 0.25, 0.4), "jeans": true, "shoes": Color(0.9, 0.9, 0.88),
	"shoe": "lenkkari", "hair": "Hair_Buzzed", "hair_color": Color(0.75, 0.6, 0.3), "height": 1.76, "bulk": -0.4}

# Linja ja portit.
const PORTTI_S := [7.0, 12.5, 18.0, 23.5, 29.0]
const PORTTI_X := [-0.75, 0.75, -0.75, 0.75, -0.75]
const PORTTI_PUOLI := 0.9  # tötsät portin keskeltä
const KARRY_PUOLI := 0.3  # kärryn puolileveys
const TOTSA_R := 0.15
const IKKUNA := PORTTI_PUOLI - KARRY_PUOLI - TOTSA_R  # sallittu poikkeama portin keskeltä
const REUNA := 2.6  # linjalta karkaamisen raja (m)
const KAYTAVA := 2.1  # vapaana pidettävä käytävä linjan molemmin puolin (säteet)
const S_ALKU := -1.8  # Kake kärryn takana
const S_LOPPU := 33.5  # kärry on pysähtynyt tähän mennessä
const S_KUVA := 37.0  # Reiska kuvaa täältä
const S_MERKKI := -3.0  # lähtötötsät: pelaaja kävelee tähän
const NOSTO := 0.07  # kadun asfaltin pinta maaston yllä (0,1:llä pyörät leijuivat kuvassa, 0,05:llä jalkakäytävällä jalat upposivat)
# Ajo.
const V0 := 4.8  # m/s työnnön lopussa
const TYONTO := 1.3  # s
const KITKA := 0.2  # m/s² rullatessa
const V_MIN := 3.6
const JARRU := 2.6  # m/s² viimeisen portin jälkeen
const OHJAUS := 10.0  # sivukiihtyvyys täydellä nojalla (m/s²)
const VAIM := 2.5
const VISPAUS := 1.4  # vispaava etupyörä vetää sivulle (m/s²)
const KALLISTUS := 0.09  # rad: kärry nousee kahdelle pyörälle nojan puolelle
# Kärryn mitat.
const LATTIA := 0.5  # korin pohja maasta
const REUNA_Y := 0.93  # korin yläreuna
const ZR := 0.44  # korin takareuna (kahvan puoli)
const ZF := -0.56  # korin etureuna
const WR := 0.29  # yläreunan puolileveys takana
const WF := 0.22  # ja edessä (kori kapenee keulaan)
const KAHVA_Y := 1.0
const KAHVA_Z := 0.56
const PYORA_X := 0.25
const ISTUIN_Z := 0.19  # istujan lantio
const JALKA_Z := -0.25  # istujan nilkat
const KAKE_Z := KAHVA_Z + 0.5  # työntäjä kahvan takana

var t  # temput.gd (rikos-osa): yhteiset apurit ja otto
var _s := {}  # lavastus: root, vl, linja {a, dir, oik, ...}, karry, kake, totsat, merkki
var _toisto := {}  # onnistuneen oton toisto: {irti: nauhan aika, jolloin Kake päästää irti}
var _kake_ote := false
var _botti := ""  # testi: "" = ei ohjausta, "aja" = säädin ohjaa, "ohi" = pohjassa oikealle
var _loki := false


func _init(temput: Object) -> void:
	t = temput


func _valid() -> bool:
	return not _s.is_empty() and is_instance_valid(_s.root) and is_instance_valid(_s.vl)


# --- Linja -----------------------------------------------------------------------------------------------------------

## Piste linjalla Vaalan kehyksessä maan pinnalla.
func _p(s: float, x: float) -> Vector3:
	var l: Dictionary = _s.linja
	var p: Vector3 = (l.a as Vector3) + (l.dir as Vector3) * s + (l.oik as Vector3) * x
	p.y = float((_s.vl as Node3D).h(p.x, p.z)) + NOSTO
	return p


## Onko käytävä a:sta suuntaan dir vapaa (S_ALKU..S_LOPPU, leveys ±KAYTAVA): säteet 0,5 ja 1,2 m korkeudelta (autot,
## puut, tolpat; pelaajan mopo ja kävelijä ohitetaan). Palauttaa esteen kuvauksen tai "".
func _este(vl: Node3D, a: Vector3, dir: Vector3) -> String:
	var tila: PhysicsDirectSpaceState3D = vl.get_world_3d().direct_space_state
	var ohi: Array = []
	var mt: Node = t.game.mopo_trip
	if mt != null:
		ohi.append((mt.mopo as CollisionObject3D).get_rid())
		if mt.on_foot != null:
			ohi.append((mt.on_foot as CollisionObject3D).get_rid())
	var oik := -dir.cross(Vector3.UP).normalized()
	for sx: float in [-KAYTAVA, 0.0, KAYTAVA]:
		var p0: Vector3 = a + dir * S_ALKU + oik * sx
		var p1: Vector3 = a + dir * S_LOPPU + oik * sx
		p0.y = vl.h(p0.x, p0.z)
		p1.y = vl.h(p1.x, p1.z)
		for hy: float in [0.5, 1.2]:
			var q := PhysicsRayQueryParameters3D.create(vl.to_global(p0 + Vector3(0, hy, 0)), vl.to_global(p1 + Vector3(0, hy, 0)))
			q.exclude = ohi
			var hit := tila.intersect_ray(q)
			if not hit.is_empty():
				var c: Object = hit.collider
				return "%s (sivu %.1f, korkeus %.1f, %.1f m lähdöstä)" % [str(c.name) if c is Node else "este", sx, hy,
					(vl.to_local(hit.position) - p0).length() + S_ALKU]
	return ""


## Linjan maaston korkeusero (m) lähdöstä kuvauspaikalle.
func _korkeusero(vl: Node3D, a: Vector3, dir: Vector3) -> float:
	var lo := INF
	var hi := -INF
	var s := S_ALKU
	while s <= S_KUVA:
		var p: Vector3 = a + dir * s
		var y: float = vl.h(p.x, p.z)
		lo = minf(lo, y)
		hi = maxf(hi, y)
		s += 1.5
	return hi - lo


## Etsii vapaan suoran K-marketin edestä julkisivun suuntaisesti (parkkiruutujen edessä kadun asfaltilla, kuten
## mummoslalom; kadulla ei ole liikennettä): vähintään 5 m mummojen penkistä ja rollaattorimummosta (lähin tötsä), 3 m
## Reiskan työpukista, käytävä vapaa (säteet) ja korkeusero alle 0,6 m. Ensin 11–13 m penkistä (ruutujen ja pihan
## päiden puiden ohi), sitten lähempää. {} = ei löytynyt.
func _etsi(vl: Node3D) -> Dictionary:
	var m: Node3D = vl.mummot
	if m == null:
		return {}
	var f: Vector3 = vl.kmarket_face.normalized()
	var x: Vector3 = m.basis.x.normalized()
	var koti: Vector3 = _reiska_koti()
	var rolla: Vector3 = vl.to_local((m._stand as Node3D).global_position)
	var ulkona := PORTTI_PUOLI + absf(float(PORTTI_X[0]))  # uloin tötsä linjalta
	for v: float in [11.0, 12.0, 10.0, 13.0, 9.0, 8.0, 14.0]:
		for u0: float in [0.0, -4.0, 4.0, -8.0, 8.0, -12.0, 12.0]:
			for sg: float in [1.0, -1.0]:
				var dir: Vector3 = x * sg
				var a: Vector3 = m.position + f * v + x * u0 - dir * 15.0
				var huono := false
				for e: Array in [[m.position, 5.0 + ulkona], [rolla, 5.0 + ulkona], [koti, 3.0]]:
					var ep: Vector3 = e[0]
					var p0: Vector3 = a + dir * S_ALKU
					var p1: Vector3 = a + dir * S_LOPPU
					var c := Geometry2D.get_closest_point_to_segment(Vector2(ep.x, ep.z), Vector2(p0.x, p0.z), Vector2(p1.x, p1.z))
					if c.distance_to(Vector2(ep.x, ep.z)) < float(e[1]):
						huono = true
				if huono:
					continue
				var ero := _korkeusero(vl, a, dir)
				if ero > 0.6 or _este(vl, a, dir) != "":
					continue
				a.y = 0.0
				return {"a": a, "dir": dir, "oik": -dir.cross(Vector3.UP).normalized(), "v": v, "u": u0, "korkeusero": ero}
	return {}


func _reiska_koti() -> Vector3:
	if _s.has("koti"):
		return (_s.koti as Array)[0]
	var rk: Node3D = t._gw().reiska()
	return rk.position if rk != null else Vector3.INF


# --- Lavastus: kärry, Kake, tötsät -------------------------------------------------------------------------------------

## Liikennetötsä: oranssi kartio, valkoinen heijastinvyö ja neliöjalusta.
func _totsa(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var or_ := Color(1.0, 0.42, 0.05)
	B.mesh(n, B.boxm(Vector3(0.3, 0.025, 0.3)), Vector3(0, 0.0125, 0), or_.darkened(0.15))
	B.mesh(n, B.cyl(0.025, 0.125, 0.5, 12), Vector3(0, 0.275, 0), or_)
	B.mesh(n, B.cyl(0.062, 0.085, 0.1, 12), Vector3(0, 0.33, 0), Color(0.95, 0.95, 0.95))
	return n


## Korin yläreunan puolileveys kohdassa z (kori kapenee keulaan).
static func _leveys(z: float) -> float:
	return lerpf(WR, WF, clampf((ZR - z) / (ZR - ZF), 0.0, 1.0))


## Ostoskärry (90-luvun teräslankakärry): keulaan kapeneva ritiläkori, punainen työntökahva ja kolikkolukko,
## takaseinässä lastenistuimen punainen läppä jalka-aukkoineen, putkirunko, alataso ja neljä kääntyvää pyörää.
func _rakenna_karry(parent: Node3D) -> Node3D:
	var k := Node3D.new()
	k.name = "Ostoskarry"
	parent.add_child(k)
	var ter := Color(0.74, 0.76, 0.79)
	var pun := Color(0.8, 0.08, 0.06)
	var py := LATTIA
	var ry := REUNA_Y
	var sis := 0.035  # pohja on yläreunaa kapeampi ja lyhyempi (seinät kallistuvat ulos)
	# Kulmat: yläreuna ja pohja.
	var yla := func(sx: float, z: float) -> Vector3: return Vector3(sx * _leveys(z), ry, z)
	var ala := func(sx: float, z: float) -> Vector3:
		var zz := clampf(z, ZF + 0.05, ZR - 0.06)
		return Vector3(sx * (_leveys(zz) - sis), py, zz)
	# Yläreunan kehä (paksu lanka) ja pohjan kehä.
	for sx: float in [-1.0, 1.0]:
		B.tube(k, yla.call(sx, ZR), yla.call(sx, ZF), 0.011, ter)
		B.tube(k, ala.call(sx, ZR), ala.call(sx, ZF), 0.008, ter)
		# Kyljen ritilä: pystylangat ja kaksi vaakalankaa.
		for i in 13:
			var z := lerpf(ZR, ZF, (i + 0.5) / 13.0)
			B.tube(k, yla.call(sx, z), ala.call(sx, z), 0.0045, ter)
		for hk: float in [0.36, 0.7]:
			B.tube(k, (ala.call(sx, ZR) as Vector3).lerp(yla.call(sx, ZR), hk), (ala.call(sx, ZF) as Vector3).lerp(yla.call(sx, ZF), hk), 0.0045, ter)
	for z: float in [ZR, ZF]:
		B.tube(k, yla.call(-1.0, z), yla.call(1.0, z), 0.011, ter)
		B.tube(k, ala.call(-1.0, z), ala.call(1.0, z), 0.008, ter)
		var n := 8 if z == ZR else 6
		for i in n:
			var u := lerpf(-1.0, 1.0, (i + 0.5) / float(n))
			B.tube(k, yla.call(u, z), ala.call(u, z), 0.0045, ter)
		for hk: float in [0.36, 0.7]:
			B.tube(k, (ala.call(-1.0, z) as Vector3).lerp(yla.call(-1.0, z), hk), (ala.call(1.0, z) as Vector3).lerp(yla.call(1.0, z), hk), 0.0045, ter)
	# Pohjan ritilä.
	for i in 7:
		var u := lerpf(-1.0, 1.0, (i + 0.5) / 7.0)
		B.tube(k, ala.call(u, ZR), ala.call(u, ZF), 0.0045, ter)
	for i in 8:
		var z := lerpf(ZR - 0.06, ZF + 0.05, (i + 0.5) / 8.0)
		B.tube(k, ala.call(-1.0, z), ala.call(1.0, z), 0.0045, ter)
	# Lastenistuimen läppä takaseinän yläosassa (suljettuna seinää vasten): punainen muovilevy ja kaksi jalka-aukkoa.
	# Takaseinä kallistuu: alareuna 6 cm edempänä kuin yläreuna. Osat seinän sisäpinnassa samassa kulmassa.
	var kulma := atan2(0.06, ry - py)
	var sz := func(y: float) -> float: return ZR - 0.06 * (ry - y) / (ry - py) - 0.014
	var lappa := B.mesh(k, B.boxm(Vector3(0.4, 0.17, 0.012)), Vector3(0, ry - 0.12, sz.call(ry - 0.12)), pun)
	lappa.rotation.x = kulma
	for sx: float in [-1.0, 1.0]:
		var kehys := B.mesh(k, B.boxm(Vector3(0.1, 0.11, 0.008)), Vector3(sx * 0.09, ry - 0.3, sz.call(ry - 0.3)), Color(0.9, 0.9, 0.92))
		kehys.rotation.x = kulma
		var aukko := B.mesh(k, B.boxm(Vector3(0.08, 0.09, 0.01)), Vector3(sx * 0.09, ry - 0.3, sz.call(ry - 0.3)), Color(0.12, 0.12, 0.13))
		aukko.rotation.x = kulma
	# Työntökahva: punainen muoviputki, päätykappaleet ja kolikkolukko.
	B.tube(k, Vector3(-0.27, KAHVA_Y, KAHVA_Z), Vector3(0.27, KAHVA_Y, KAHVA_Z), 0.017, pun)
	for sx: float in [-1.0, 1.0]:
		B.tube(k, Vector3(sx * WR, ry, ZR), Vector3(sx * 0.27, KAHVA_Y, KAHVA_Z), 0.012, ter)
		B.mesh(k, B.boxm(Vector3(0.03, 0.045, 0.045)), Vector3(sx * 0.27, KAHVA_Y, KAHVA_Z), pun.darkened(0.2))
	B.mesh(k, B.boxm(Vector3(0.07, 0.04, 0.055)), Vector3(0.0, KAHVA_Y - 0.005, KAHVA_Z - 0.035), Color(0.85, 0.7, 0.1))
	# Runko: takapystyputket pyöriltä korin takakulmiin, pohjaputket keulaan, vinotuet koriin ja alataso.
	var ay := 0.15
	for sx: float in [-1.0, 1.0]:
		var taka := Vector3(sx * PYORA_X, ay, ZR - 0.06)
		var etu := Vector3(sx * 0.18, ay, ZF + 0.12)
		B.tube(k, taka, ala.call(sx, ZR), 0.013, ter)
		B.tube(k, ala.call(sx, ZR) as Vector3, Vector3(sx * WR, ry, ZR), 0.013, ter)
		B.tube(k, taka, etu, 0.013, ter)
		B.tube(k, taka.lerp(etu, 0.25), ala.call(sx, 0.0), 0.011, ter)
		for z: float in [taka.z, etu.z]:
			var wx := PYORA_X if z == taka.z else 0.18
			# Kääntyvä pyörä: haarukka, kumipyörä ja napa.
			B.mesh(k, B.boxm(Vector3(0.045, 0.07, 0.05)), Vector3(sx * wx, 0.115, z), Color(0.55, 0.57, 0.6))
			B.mesh(k, B.cyl(0.055, 0.055, 0.032, 14), Vector3(sx * wx, 0.055, z + 0.02), Color(0.13, 0.13, 0.14), Vector3(0, 0, 90))
			B.mesh(k, B.cyl(0.028, 0.028, 0.036, 10), Vector3(sx * wx, 0.055, z + 0.02), Color(0.78, 0.78, 0.8), Vector3(0, 0, 90))
	B.tube(k, Vector3(-0.18, ay, ZF + 0.12), Vector3(0.18, ay, ZF + 0.12), 0.013, ter)
	B.tube(k, Vector3(-PYORA_X, ay, ZR - 0.06), Vector3(PYORA_X, ay, ZR - 0.06), 0.013, ter)
	for i in 5:
		var u := lerpf(-0.8, 0.8, i / 4.0)
		B.tube(k, Vector3(u * PYORA_X, ay + 0.012, ZR - 0.06), Vector3(u * 0.18, ay + 0.012, ZF + 0.12), 0.0045, ter)
	return k


## Lavastus linjalle: kärry ja Kake lähdössä, porttien tötsät ja lähtötötsät. etsi = linja haetaan uudelleen.
func _rakenna(vl: Node3D, etsi: bool) -> bool:
	if _valid() and _s.vl == vl and not etsi:
		return true
	var linja := _etsi(vl)
	if linja.is_empty():
		return false
	var vanha := _s
	if not vanha.is_empty() and is_instance_valid(vanha.get("root")):
		(vanha.root as Node).queue_free()
	var root := Node3D.new()
	root.name = "Karryralli"
	(t._v.root as Node3D).add_child(root)
	_s = {"root": root, "vl": vl, "linja": linja}
	for key: String in ["koti", "reiska_i"]:
		if vanha.has(key):
			_s[key] = vanha[key]
	_s["karry"] = _rakenna_karry(root)
	var kake := Looks.make(root, KAKE_LOOK)
	kake.name = "Kake"
	_s["kake"] = kake
	var totsat: Array = []
	for i in PORTTI_S.size():
		for sx: float in [-1.0, 1.0]:
			var c := _totsa(root)
			c.position = _p(float(PORTTI_S[i]), float(PORTTI_X[i]) + sx * PORTTI_PUOLI)
			totsat.append(c)
	_s["totsat"] = totsat
	var merkki: Array = []
	for sx: float in [-1.0, 1.0]:
		var c := _totsa(root)
		c.position = _p(S_MERKKI, sx * 1.4)
		merkki.append(c)
	_s["merkki"] = merkki
	_asettele()
	# Reiskan kävelyreitti kuvauspaikalle: ulos omalta paikalta tötsien ulkopuolelle, linjan vierestä päähän.
	var koti := _reiska_koti()
	if koti != Vector3.INF:
		var d: Vector3 = koti - (linja.a as Vector3)
		var sk := clampf(d.dot(linja.dir), 0.0, S_LOPPU)
		var puoli := 1.0 if d.dot(linja.oik) >= 0.0 else -1.0
		_s["reitti"] = [_p(sk, puoli * 2.4), _p(S_LOPPU + 1.0, puoli * 2.4), _p(S_KUVA, 0.0)]
		_s["reiska_i"] = 0
	if B.diag():
		print("TEMPUT ostoskärryralli: linja %.1f m penkistä, siirto %.0f m, korkeusero %.2f m" % [float(linja.v), float(linja.u), float(linja.korkeusero)])
	return true


## Kärryn paikka linjalla (Vaalan kehys): suunta = linja + kääntö, kallistus matalan puolen pyörien varassa
## (kallistus > 0 = kuvan oikealle eli kärryn vasemmalle; napa = pyörien etäisyys keskilinjasta).
func _karry_tf(s: float, x: float, kaanto: float, kallistus: float, napa := PYORA_X) -> Transform3D:
	var dir: Vector3 = _s.linja.dir
	var b := Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.UP, kaanto)
	var pv := Vector3((-1.0 if kallistus >= 0.0 else 1.0) * napa, 0, 0)
	return Transform3D(b, _p(s, x)) * Transform3D(Basis.IDENTITY, pv) * Transform3D(Basis(Vector3.BACK, kallistus), Vector3.ZERO) * \
		Transform3D(Basis.IDENTITY, -pv)


## Kake kärryn takana kahvan kohdalla (kärryn suunta ilman kallistusta), jalat maassa.
func _kake_karryyn(s: float, x: float, kaanto: float) -> void:
	var kake: Node3D = _s.kake
	var tf := _karry_tf(s, x, kaanto, 0.0)
	var p: Vector3 = tf * Vector3(0, 0, KAKE_Z)
	p.y = float((_s.vl as Node3D).h(p.x, p.z)) + NOSTO
	kake.transform = Transform3D(tf.basis, p)


## Kaken kädet kahvalle: kämmenet päältä, sormet eteen, kyynärpäät alas ja ulos (vasen peilikuvana, Pose.palm_down).
## Kohteet Kaken omassa avaruudessa: Kake liikkuu kärryn mukana, joten ote pysyy.
func _kake_ote_aseta(on: bool) -> void:
	var kake: Node3D = _s.kake
	_kake_ote = on
	kake.clear_ik()
	if not on:
		return
	for lr: String in ["_l", "_r"]:
		var sx := signf(kake.bone_position("upperarm" + lr).x)
		var ranne := Vector3(sx * 0.17, KAHVA_Y + 0.055, KAHVA_Z - KAKE_Z + 0.055)
		kake.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ranne, kake.bone_position("upperarm" + lr) + Vector3(sx * 0.3, -0.5, 0.25))
		kake.set_ik_orient("arm" + lr, Pose.palm_down(Vector3(0, -0.25, -1).normalized(), lr == "_l"), 1.0)


## Lähtöasetelma: kärry lähdössä, Kake kahvassa, tötsät pystyssä paikoillaan.
func _asettele() -> void:
	var karry: Node3D = _s.karry
	karry.transform = _karry_tf(0.0, 0.0, 0.0, 0.0)
	_kake_karryyn(0.0, 0.0, 0.0)
	(_s.kake as Node3D).play("Idle", 0.2)
	_kake_ote_aseta(true)
	var totsat: Array = _s.totsat
	for i in totsat.size():
		var c: Node3D = totsat[i]
		c.transform = Transform3D(Basis.IDENTITY, _p(float(PORTTI_S[i / 2]), float(PORTTI_X[i / 2]) + (-1.0 if i % 2 == 0 else 1.0) * PORTTI_PUOLI))


# --- Pelin koukut (temput.gd tick, choose) -------------------------------------------------------------------------------

func _paalla() -> bool:
	return t.sovittu == "t6" or (t.kuvaamassa() and str(t._otto.id) == "t6")


## Reiskan valinta "temput_t6": linja haetaan ja lavastus rakennetaan; ilman vapaata linjaa temppua ei sovita.
func valitse() -> void:
	var vl: Node3D = t._v.vl
	if not _rakenna(vl, true):
		t.game._show_message("Reiska: \"Piha on täynnä autoja, ei tässä mahu rullaamaan. Tuu myöhemmin uuestaan.\"", 4.0)
		return
	t.sovittu = "t6"
	t.game._show_message("Reiska: \"Kake tuo kärryn tötsille ja työntää vauhdit. Sää istut kyytiin ja nojaat tötsien välistä. " +
		"Mää meen pihan päähän kuvaamaan.\"", 4.5)


## Joka ruutu Vaalassa: lavastus näkyy vain, kun temppu on sovittu tai käynnissä; Reiska kävelee kuvauspaikalle ja
## palaa työpukilleen, kun temppu ei ole enää sovittu.
func tick_lava(vl: Node3D) -> void:
	var gw: Object = t._gw()
	var rk: Node3D = gw.reiska() if gw != null else null
	if not _paalla():
		if _valid():
			(_s.root as Node3D).visible = false
		if _s.has("koti") and rk != null:
			rk.position = (_s.koti as Array)[0]
			rk.rotation.y = (_s.koti as Array)[1]
			rk.play("Idle", 0.2)
			_s.erase("koti")
			if t.sovittu == "t1":
				t._t1_reitti(vl)  # mummoslalomin reitti laskettiin Reiskan ollessa poissa paikaltaan
		return
	if not _valid() or _s.vl != vl:
		if not _rakenna(vl, false):
			t.sovittu = ""
			return
	(_s.root as Node3D).visible = true
	if rk != null and not t.kuvaamassa() and not gw.katsomassa():
		_reiska_kavely(rk, t.game.get_process_delta_time())


func _reiska_kavely(rk: Node3D, dt: float) -> void:
	if not _s.has("reitti"):
		return
	if not _s.has("koti"):
		_s["koti"] = [rk.position, rk.rotation.y]
	var reitti: Array = _s.reitti
	var i: int = _s.get("reiska_i", 0)
	if i >= reitti.size():
		return
	var kohde: Vector3 = reitti[i]
	var d := kohde - rk.position
	d.y = 0.0
	var askel := 3.0 * dt
	if d.length() <= askel:
		rk.position = Vector3(kohde.x, _reiska_y(kohde), kohde.z)
		_s["reiska_i"] = i + 1
		if i + 1 >= reitti.size():
			rk.rotation.y = B.yaw_to(-(_s.linja.dir as Vector3))
			rk.play("Idle", 0.3)
		return
	var p := rk.position + d.normalized() * askel
	rk.position = Vector3(p.x, _reiska_y(p), p.z)
	rk.rotation.y = lerp_angle(rk.rotation.y, B.yaw_to(d), minf(1.0, 8.0 * dt))
	if rk.current() != "Jog_Fwd":
		rk.play("Jog_Fwd", 0.2)


func _reiska_y(p: Vector3) -> float:
	return float((_s.vl as Node3D).h(p.x, p.z)) + float(t._gw().PINTA)


## Reiska suoraan kuvauspaikalle (otto alkaa ennen kuin hän ehti kävellä).
func _reiska_paikalle(rk: Node3D) -> void:
	if not _s.has("koti"):
		_s["koti"] = [rk.position, rk.rotation.y]
	var kp := _p(S_KUVA, 0.0)
	rk.position = Vector3(kp.x, _reiska_y(kp), kp.z)
	rk.rotation.y = B.yaw_to(-(_s.linja.dir as Vector3))
	rk.play("Idle", 0.0)
	_s["reiska_i"] = 99


## Lähtövihje tötsillä jalan: [vuorovaikutus] REC. Palauttaa true, jos vihje näytettiin.
func tick_vihje(wp: Vector3, riding: bool, e: bool) -> bool:
	if t.sovittu != "t6" or not _valid() or riding or not t._tasolla(wp, _p(S_MERKKI, 0.0), 3.5):
		return false
	t.game._hint.text = "%s REC: Ostoskärryralli (Kake työntää, Reiska kuvaa)" % Settings.cap("interact")
	if e and Engine.get_process_frames() != t.game._talk_end_frame:
		t._aloita("t6")
	return true


# --- Otto --------------------------------------------------------------------------------------------------------------

func alku() -> bool:
	var mt: Node = t.game.mopo_trip
	var vl: Node3D = t._v.vl
	var rk: Node3D = t._gw().reiska()
	if rk == null or mt.on_foot == null or not _rakenna(vl, false):
		return false
	var l: Dictionary = _s.linja
	var este := _este(vl, l.a, l.dir)
	# Pelaajan oma mopo ohitetaan säteissä: se ei saa jäädä linjalle.
	var md: Vector3 = vl.to_local((mt.mopo as Node3D).global_position) - (l.a as Vector3)
	if este == "" and absf(md.dot(l.oik)) < KAYTAVA + 0.4 and md.dot(l.dir) > S_ALKU - 1.0 and md.dot(l.dir) < S_LOPPU + 1.0:
		este = "oma mopo"
	if este != "":
		t.game._show_message("Reiska: \"Linjalla on jotain tiellä, siirrä se pois!\"", 3.5)
		if B.diag():
			print("TEMPUT ostoskärryralli: este linjalla: " + este)
		return false
	var w: Node3D = mt.on_foot
	w.set("controls_enabled", false)
	w.set("speed", 0.0)
	w.visible = false
	_asettele()
	_reiska_paikalle(rk)
	var karry: Node3D = _s.karry
	var kake: Node3D = _s.kake
	# Istuja: pelaajan näköinen hahmo hattuineen kärryn korissa (kärryn lapsi: istuu kyydissä, kunnes kärry kaatuu).
	var hy := Looks.make(karry, Looks.player())
	Looks.add_cap(hy)
	hy.name = "Istuja"
	_istuta(hy)
	var o: Dictionary = t._otto
	o["kuvaaja"] = rk
	o["hyppaaja"] = hy
	o["vapauta"] = [hy]
	o["vaihe"] = "tyonto"
	o["s"] = 0.0
	o["v"] = 0.0
	o["x"] = 0.0
	o["lv"] = 0.0
	o["noja"] = 0.0
	o["portti"] = 0
	o["vispaus_k"] = randf() * TAU
	o["kolina"] = 0.0
	t._nayttelija(karry)
	var a: Dictionary = t._nayttelija(hy, hy)
	a.anim = "Sitting_Idle"
	o["hy_a"] = a
	var ka: Dictionary = t._nayttelija(kake, kake)
	ka.anim = "Idle"
	o["kake_a"] = ka
	o["keski"] = vl.to_global(_p(15.0, 0.0))
	o["puoli"] = 2.0
	o["info"] = "OSTOSKÄRRYRALLI   portit 0/%d" % PORTTI_S.size()
	var live := Camera3D.new()
	live.far = 3000.0
	t.game.add_child(live)
	live.current = true
	o["live"] = live
	(o.vapauta as Array).append(live)
	o["kohde"] = karry.global_position + Vector3(0, 0.85, 0)
	_toisto = {}
	return true


## Istuja korin pohjalle selkä takaseinää päin, kasvot keulaan (-Z): lantio ISTUIN_Z:ssa, jalkapohjat korin pohjalla
## polvet koukussa ylhäällä, kämmenet korin sivureunoilla (vasen peilikuvana). Kohteet hahmon omassa avaruudessa.
func _istuta(hy: Node3D) -> void:
	hy.play("Sitting_Idle", 0.0)
	var pohja := LATTIA + 0.008
	Pose.seat(hy, Vector3.FORWARD, Vector3(0, pohja, ISTUIN_Z))
	var foot_h: float = Pose.FOOT_H + float(hy.get("shoe_sole") if hy.get("shoe_sole") != null else 0.0)
	for lr: String in ["_l", "_r"]:
		var sx := signf(hy.bone_position("thigh" + lr).x)
		hy.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, Vector3(sx * 0.1, pohja + foot_h, JALKA_Z) - hy.position,
			Vector3(sx * 0.14, pohja + 1.2, (ISTUIN_Z + JALKA_Z) * 0.5) - hy.position)
		hy.set_ik_orient("leg" + lr, Pose.Contact.foot_basis(hy, lr, true), 1.0)
		# Kämmen reunalangan päälle: sormet eteen ja hieman sisään (kyynärvarren jatkeena), kyynärpää ulos ja taakse.
		var kz := -0.2
		var sormet := Vector3(-sx * 0.25, 0, -1).normalized()
		var kosketus := Vector3(sx * _leveys(kz), REUNA_Y + 0.011, kz)
		var ranne := kosketus - sormet * 0.06 + Vector3(0, 0.02, 0) - hy.position
		hy.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ranne, Vector3(sx * 0.75, REUNA_Y + 0.05, 0.5) - hy.position)
		hy.set_ik_orient("arm" + lr, Pose.palm_down(sormet, lr == "_l"), 1.0)
		hy.set_open_hand(lr, 0.5)


func tick(tt: float, dt: float) -> void:
	var o: Dictionary = t._otto
	var mt: Node = t.game.mopo_trip
	if mt == null or not mt.active or t.game.state != "ulkona" or not _valid():
		t._pieleen("Kuvaus katkesi.")
		return
	var vl: Node3D = _s.vl
	var karry: Node3D = _s.karry
	var kake: Node3D = _s.kake
	var hy: Node3D = o.hyppaaja
	if o.vaihe == "kaatuu":
		o["kohde"] = (o.kohde as Vector3).lerp(hy.global_position + Vector3(0, 0.6, 0), minf(1.0, 4.0 * dt))
	else:
		o["kohde"] = karry.global_position + Vector3(0, 0.85, 0)
	if o.has("live") and is_instance_valid(o.live) and o.kuvaaja != null:
		var ct: Array = t._kuvaaja_kamera(o.kuvaaja, o.kohde, 0.0, float(o.puoli))
		(o.live as Camera3D).global_transform = ct[0]
		(o.live as Camera3D).fov = ct[1]
	if tt < 0.0:
		return
	if o.vaihe == "kaatuu":
		_kaatuu_tick(dt)
		return
	# Ohjaus kuvan suuntaan: oikea = +x. Vispaava etupyörä vetää sivulle; seisovaa kärryä ei voi ohjata.
	var v: float = o.v
	var u := Input.get_axis("left", "right") if o.vaihe != "maali" else 0.0
	var teho := clampf(v / 2.5, 0.0, 1.0) if o.vaihe != "tyonto" else 0.0  # työnnön ajan Kake pitää linjan
	var vispaus := VISPAUS * sin(1.3 * tt + float(o.vispaus_k)) if o.vaihe == "rulla" else 0.0
	o.lv += ((OHJAUS * u + vispaus) * teho - VAIM * float(o.lv)) * dt
	o.x += float(o.lv) * dt
	o.noja = lerpf(float(o.noja), u if o.vaihe == "rulla" else 0.0, minf(1.0, 7.0 * dt))
	var ka: Dictionary = o.kake_a
	match o.vaihe:
		"tyonto":
			if ka.anim != "Sprint":
				kake.play("Sprint", 0.15)
				ka.anim = "Sprint"
				Sfx.play("whoosh", -10.0, 0.8)
			v = minf(V0, v + V0 / TYONTO * dt)
			if tt >= TYONTO:
				o.vaihe = "rulla"
				o["irti_t"] = tt
				o["kake_s"] = float(o.s)
				o["kake_x"] = float(o.x)
				o["kake_v"] = v
				_kake_ote_aseta(false)
				Sfx.play("whoosh", -8.0, 1.2)
		"rulla":
			v = maxf(V_MIN, v - KITKA * dt)
		"maali":
			v = maxf(0.0, v - JARRU * dt)
	o.v = v
	var s0: float = o.s
	o.s = s0 + v * dt
	var s: float = o.s
	var x: float = o.x
	var kaanto := atan2(float(o.lv), maxf(v, 1.0)) * 0.8
	karry.transform = _karry_tf(s, x, kaanto, KALLISTUS * float(o.noja))
	if o.vaihe == "tyonto":
		_kake_karryyn(s, x, kaanto)
	else:
		# Kake jää jälkeen: jarruttaa muutaman askeleen ja jää katsomaan.
		o.kake_v = maxf(0.0, float(o.kake_v) - 4.5 * dt)
		o.kake_s += float(o.kake_v) * dt
		var kp := _karry_tf(float(o.kake_s), float(o.kake_x), 0.0, 0.0) * Vector3(0, 0, KAKE_Z)
		kp.y = float(vl.h(kp.x, kp.z)) + NOSTO
		kake.position = kp
		if float(o.kake_v) < 1.2 and ka.anim != "Idle":
			kake.play("Idle", 0.3)
			ka.anim = "Idle"
	# Pyörien kolina vauhdin mukaan.
	o.kolina -= dt * v
	if float(o.kolina) <= 0.0 and v > 0.8:
		o.kolina = 1.6
		Sfx.play("rattle", -15.0, 1.5)
	if absf(x) > REUNA:
		_kaadu(-signf(x), "Kärry karkasi linjalta ja kaatui.", -1)  # kaatuu linjalle päin: sivussa voi olla autoja
		return
	var i: int = o.portti
	if i < PORTTI_S.size() and s0 < float(PORTTI_S[i]) and s >= float(PORTTI_S[i]):
		var d := x - float(PORTTI_X[i])
		if _loki:
			print("TEMPUT T6 portti %d: poikkeama %.2f m (sallittu %.2f), vauhti %.1f m/s, t %.1f s" % [i + 1, d, IKKUNA, v, tt])
		if absf(d) <= IKKUNA:
			o.portti = i + 1
			o.info = "OSTOSKÄRRYRALLI   portit %d/%d" % [i + 1, PORTTI_S.size()]
			Sfx.palaute("mittari_ylos")
			if i + 1 >= PORTTI_S.size():
				o.vaihe = "maali"
				Sfx.palaute("onnistuminen")
		elif absf(d) < PORTTI_PUOLI + KARRY_PUOLI + TOTSA_R:
			_kaadu(signf(d), "Tötsä kaatui portilla %d, ja kärry meni nurin." % (i + 1), i * 2 + (1 if d > 0.0 else 0))
		else:
			_kaadu(signf(d), "Ohi portista %d! Kärry kaatui mutkassa." % (i + 1), -1)
		return
	if o.vaihe == "maali" and v <= 0.3:
		_toisto = {"irti": float(o.get("irti_t", TYONTO))}
		t._valmis()


## Kärry kaatuu kyljelleen puolelle sg (kuvan oikea = +1) ja istuja lentää samalle puolelle eteen. osuma = kaatuvan
## tötsän indeksi (-1 = ei osumaa).
func _kaadu(sg: float, syy: String, osuma: int) -> void:
	var o: Dictionary = t._otto
	var hy: Node3D = o.hyppaaja
	var vl: Node3D = _s.vl
	o.vaihe = "kaatuu"
	o["lt"] = 0.0
	o["sg"] = sg
	o["syy"] = syy
	o["osuma"] = osuma
	o["kaanto0"] = atan2(float(o.lv), maxf(float(o.v), 1.0)) * 0.8
	o["noja0"] = KALLISTUS * float(o.noja)
	o["hy_p0"] = vl.to_local(hy.global_position)
	o["hy_v"] = (_s.linja.dir as Vector3) * float(o.v) + (_s.linja.oik as Vector3) * sg * 3.1
	o["maassa"] = false
	hy.clear_ik()
	hy.play("Jump", 0.12)
	(o.hy_a as Dictionary).anim = "Jump"
	if _kake_ote:
		_kake_ote_aseta(false)
	(_s.kake as Node3D).play("Idle", 0.3)
	(o.kake_a as Dictionary).anim = "Idle"
	if osuma >= 0:
		t._nayttelija(_s.totsat[osuma])
	Sfx.play("bike_fall", -3.0, 1.1)
	Sfx.play("rattle_hard", -4.0, 0.9)


func _kaatuu_tick(dt: float) -> void:
	var o: Dictionary = t._otto
	var vl: Node3D = _s.vl
	var karry: Node3D = _s.karry
	var hy: Node3D = o.hyppaaja
	o.lt += dt
	var lt: float = o.lt
	var sg: float = o.sg
	# Kärry: liukuu ja pysähtyy, kaatuu kyljelleen sg-puolen pyörien yli (napa korin kyljen kohdalla: kylki jää maahan).
	o.v = maxf(0.0, float(o.v) - 7.0 * dt)
	o.s += float(o.v) * dt
	var e := smoothstep(0.0, 1.0, clampf(lt / 0.45, 0.0, 1.0))
	karry.transform = _karry_tf(float(o.s), float(o.x), float(o.kaanto0) + sg * 0.35 * e, lerpf(float(o.noja0), sg * PI * 0.5, e), WR + 0.03)
	# Istuja: nousee korista ja lentää kaaressa sivulle eteen, laskeutuu jaloilleen ja kaatuu selälleen.
	var dir: Vector3 = _s.linja.dir
	if not bool(o.maassa):
		var p0: Vector3 = o.hy_p0
		var hv: Vector3 = o.hy_v
		var nousu := (LATTIA + 0.15 - (p0.y - _p(float(o.s), float(o.x)).y)) * clampf(lt / 0.12, 0.0, 1.0)
		var p := p0 + hv * lt + Vector3(0, nousu + 2.2 * lt - 4.9 * lt * lt, 0)
		var maa: float = float(vl.h(p.x, p.z)) + NOSTO
		if lt > 0.2 and p.y <= maa:
			p.y = maa
			o.maassa = true
			o["hy_p"] = p
			hy.play("Death01", 0.1)
			(o.hy_a as Dictionary).anim = "Death01"
			Sfx.play("body_fall", -3.0)
		hy.global_transform = vl.global_transform * Transform3D(Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.BACK, sg * 0.25 * clampf(lt / 0.3, 0.0, 1.0)), p)
	else:
		hy.global_transform = vl.global_transform * Transform3D(Basis.looking_at(dir, Vector3.UP), o.hy_p)
	# Osuttu tötsä lentää eteen ja jää kyljelleen.
	var osuma: int = o.osuma
	if osuma >= 0:
		var c: Node3D = _s.totsat[osuma]
		var c0 := _p(float(PORTTI_S[osuma / 2]), float(PORTTI_X[osuma / 2]) + (-1.0 if osuma % 2 == 0 else 1.0) * PORTTI_PUOLI)
		var ce := smoothstep(0.0, 1.0, clampf(lt / 0.5, 0.0, 1.0))
		var cp := c0 + dir * 1.6 * ce - (_s.linja.oik as Vector3) * sg * 0.9 * ce
		cp.y = float(vl.h(cp.x, cp.z)) + NOSTO + 0.125 * ce + 0.35 * sin(PI * ce)
		c.transform = Transform3D(Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5 * ce) * Basis(Vector3.UP, 2.0 * ce), cp)
	if lt > 2.4:
		t._pieleen(str(o.syy) + " Uusi otto tötsiltä.")


## Oton jälkeen (pieleen tai toiston loputtua): pelaaja takaisin lähtötötsille jalan ja lavastus lähtöasetelmaan.
func takaisin(_o: Dictionary, paikalla: bool) -> void:
	_toisto = {}
	var mt: Node = t.game.mopo_trip
	if _valid():
		_asettele()
	if mt == null or mt.on_foot == null:
		return
	var w: Node3D = mt.on_foot
	if _valid() and paikalla:
		var vl: Node3D = _s.vl
		w.global_position = vl.to_global(_p(S_MERKKI, 0.0) + Vector3(0, 0.15, 0))
		w.global_rotation.y = vl.global_rotation.y + B.yaw_to(_s.linja.dir)
	w.visible = true
	w.set("controls_enabled", true)
	if paikalla and w.has_method("activate_camera"):
		w.activate_camera()


## Toiston aikana Kaken ote kahvasta kuten otossa (IK ei tallennu nauhalle): kädet kahvalla, kunnes hän päästää irti.
func toisto_tick(u: float) -> void:
	if _toisto.is_empty() or not _valid():
		return
	var ote: bool = u < float(_toisto.irti)
	if ote != _kake_ote:
		_kake_ote_aseta(ote)


## Sivupoikkeaman mittari etsinkuvan alareunassa: kärry (valkoinen), seuraavan portin tötsät (oranssit) ja niiden
## välinen sallittu alue (vihreä). Suunta sama kuin kuvassa.
func ui_draw(ci: Control, s: Vector2, m: float) -> void:
	var o: Dictionary = t._otto
	if float(o.t) < 0.0 or not o.has("x"):
		return
	var mw := 460.0
	var mc := Vector2(s.x / 2.0, s.y - m - 96.0)
	var k := mw / (2.0 * REUNA)
	ci.draw_rect(Rect2(mc.x - mw / 2.0 - 3, mc.y - 13, mw + 6, 26), Color(0, 0, 0, 0.55))
	ci.draw_rect(Rect2(mc.x - mw / 2.0, mc.y - 10, mw, 20), Color(0.3, 0.3, 0.32, 0.9))
	var mx := mc.x + clampf(float(o.x) / REUNA, -1.0, 1.0) * mw / 2.0
	var i: int = o.portti
	var portti: bool = i < PORTTI_S.size() and o.vaihe != "kaatuu"
	var gx: float = mc.x + float(PORTTI_X[mini(i, PORTTI_S.size() - 1)]) * k
	if portti:
		ci.draw_rect(Rect2(gx - IKKUNA * k, mc.y - 10, 2.0 * IKKUNA * k, 20), Color(0.25, 0.65, 0.25, 0.9))
	ci.draw_rect(Rect2(mx - KARRY_PUOLI * k, mc.y - 15, 2.0 * KARRY_PUOLI * k, 30), Color(1, 1, 1, 0.92))
	ci.draw_rect(Rect2(mx - KARRY_PUOLI * k, mc.y - 15, 2.0 * KARRY_PUOLI * k, 30), Color(0, 0, 0, 0.8), false, 2.0)
	if portti:
		for sx: float in [-1.0, 1.0]:
			var cx := gx + sx * PORTTI_PUOLI * k
			ci.draw_colored_polygon(PackedVector2Array([Vector2(cx - 9, mc.y + 12), Vector2(cx + 9, mc.y + 12), Vector2(cx, mc.y - 18)]), Color(1.0, 0.45, 0.05))


# --- Testi: --scene=temput_karry ---------------------------------------------------------------------------------------

## Testin ohjaus näppäimillä kuten pelaaja: "aja" = säädin kohti seuraavan portin keskikohtaa, "ohi" = oikea pohjassa.
func _botti_tick() -> void:
	var o: Dictionary = t._otto
	var u := 0.0
	if _botti != "" and not o.is_empty() and str(o.id) == "t6" and o.has("x") and float(o.t) >= 0.0:
		if _botti == "ohi":
			u = 1.0
		else:
			var i: int = mini(int(o.portti), PORTTI_S.size() - 1)
			u = 3.0 * (float(PORTTI_X[i]) - float(o.x)) - 1.0 * float(o.lv)
	for pari: Array in [["right", u > 0.15], ["left", u < -0.15]]:
		if pari[1]:
			Input.action_press(pari[0])
		else:
			Input.action_release(pari[0])


## Ostoskärryralli: valinta Reiskalta, linjan esteettömyys ja etäisyys penkistä, lähtövihje jalan, ohjaamaton otto
## (tötsä kaatuu, kärry nurin, uusi yritys), ohi ajettu otto (karkaa linjalta) ja säätimen ohjaama onnistunut otto
## toistoineen, palkinto, foliohatun repliikki ja pelaajan ja Reiskan paluu.
func testi() -> void:
	var game: Node = t.game
	var gw: Object = t._gw()
	game.money = 100.0
	game.mokki.ensure_built()
	game._start_mopo()
	await t._tf(20)
	var mt: Node3D = game.mopo_trip
	var vl: Node3D = mt.vaala
	var door: Dictionary = {}
	for d in vl.doors:
		if d.id == "kmarket":
			door = d
	mt.siirra("vaala", (door.pos as Vector3) + (door.out as Vector3) * 9.0, 0.0)
	await t._tf(40)
	t._eristys()
	if t._v.is_empty() or gw.reiska() == null:
		t._vika("Vaalan osaa ei rakennettu")
		return
	var rk: Node3D = gw.reiska()
	var rk_koti: Vector3 = rk.position
	gw.kamera = true
	game.hatut_omat = ["folio"]
	game._set_hat("folio")
	game._talk_open("reiska", rk)
	await t._tf(3)
	var o6: Dictionary = t._valinta("reiska", "temput_t6")
	game._talk_choose("temput_t6")
	await t._tf(5)
	print("TEMPUT T6 valinta %s, sovittu '%s', lavastus %s" % [o6.get("enabled"), t.sovittu, _valid()])
	if t.sovittu != "t6" or not _valid():
		t._vika("ostoskärryralli: ei sovittu tai linjaa ei löytynyt")
		return
	var l: Dictionary = _s.linja
	var m: Node3D = vl.mummot
	var este := _este(vl, l.a, l.dir)
	var penkki := INF
	for c: Node3D in (_s.totsat as Array) + (_s.merkki as Array) + [_s.karry, _s.kake]:
		penkki = minf(penkki, Vector2(c.position.x - m.position.x, c.position.z - m.position.z).length())
	print("TEMPUT T6 linja: %.1f m penkin edessä, siirto %.0f m, korkeusero %.2f m, este '%s', lähin tötsä penkistä %.1f m" % [
		float(l.v), float(l.u), float(l.korkeusero), este, penkki])
	if este != "":
		t._vika("linjalla on este: " + este)
	if penkki < 5.0:
		t._vika("linja liian lähellä mummojen penkkiä (%.1f m)" % penkki)
	if mt.on_foot == null:
		game._mopo_dismount()
	await t._tf(3)
	var w: Node3D = mt.on_foot
	(mt.mopo as Node3D).global_position = vl.to_global(_p(S_MERKKI - 5.0, 3.0) + Vector3(0, 0.3, 0))  # oma mopo pois linjalta
	w.global_position = vl.to_global(_p(S_MERKKI, 0.0) + Vector3(0, 0.2, 0))
	await t._tf(20)
	print("TEMPUT T6 vihje '%s', Reiska kävelee: anim %s, kotoa %.1f m" % [game._hint.text, rk.current(), rk.position.distance_to(rk_koti)])
	if not game._hint.text.contains("Ostoskärryralli"):
		t._vika("ostoskärryrallin lähtövihje puuttuu")
	var G := func(s: float, x: float, y: float) -> Vector3: return vl.to_global(_p(s, x) + Vector3(0, y, 0))
	await t._lahikuva("_01_linja_ylhaalta", G.call(15.0, 0.01, 46.0), G.call(15.0, 0.0, 0.0), 50.0)
	await t._lahikuva("_02_lahto", G.call(-7.0, 2.5, 2.6), G.call(4.0, 0.0, 0.5), 50.0)
	await t._lahikuva("_03_karry_viistosta", G.call(-1.6, 1.5, 1.5), G.call(0.1, 0.0, 0.6), 40.0)
	await t._lahikuva("_03b_karry_sivulta", G.call(0.0, 2.4, 0.8), G.call(0.0, 0.0, 0.6), 35.0)
	await t._lahikuva("_03c_karry_edesta", G.call(2.4, 0.3, 1.0), G.call(0.0, 0.0, 0.6), 35.0)
	await t._lahikuva("_03d_karry_ylhaalta", G.call(0.25, 0.01, 3.2), G.call(0.25, 0.0, 0.5), 35.0)
	await t._lahikuva("_03e_pyorat", G.call(0.2, 1.1, 0.25), G.call(0.0, 0.0, 0.12), 30.0)
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var lk: int = Asento.solids(_s.kake, vl, 2.0)
	print("TEMPUT T6 Kaken läpimenot lähdössä %d" % lk)
	if lk > 0:
		t._vika("Kaken läpimenoja %d" % lk)
	game.get_tree().process_frame.connect(_botti_tick)
	_loki = true
	for koe: String in ["tötsä", "ohi", "onnistuu"]:
		_botti = {"tötsä": "", "ohi": "ohi", "onnistuu": "aja"}[koe]
		w.global_position = vl.to_global(_p(S_MERKKI, 0.0) + Vector3(0, 0.2, 0))
		await t._tf(12)
		if not game._hint.text.contains("Ostoskärryralli"):
			t._vika("lähtövihje puuttuu ennen koetta %s ('%s')" % [koe, game._hint.text])
		Input.action_press("interact")
		await t._tf(3)
		Input.action_release("interact")
		await t._tf(2)
		if not t.kuvaamassa():
			t._aloita("t6")
			await t._tf(2)
			print("TEMPUT T6 %s: vuorovaikutusnäppäin ei aloittanut, aloitettu suoraan" % koe)
		if not t.kuvaamassa():
			t._vika("ostoskärryralli ei alkanut (%s)" % koe)
			break
		var hy: Node3D = t._otto.hyppaaja
		if koe == "tötsä":
			await t._tf(12)
			await t._kuva("_04_rec")
			var c: Vector3 = (_s.karry as Node3D).global_position
			await t._kolme("_05_istuja", hy, 0.85, 2.2)
			await t._lahikuva("_06_tyontaja_sivulta", G.call(0.6, 2.6, 1.1), G.call(0.6, 0.0, 0.8), 40.0)
			await t._lahikuva("_06b_tyontaja_takaa", G.call(-3.4, 0.5, 1.6), G.call(0.0, 0.0, 0.9), 35.0)
			await t._lahikuva("_06c_kadet_reunalla", c + Vector3(0, 1.6, 0) + vl.global_basis * (l.oik as Vector3) * 0.9 + vl.global_basis * (l.dir as Vector3) * 0.9, c + Vector3(0, 0.9, 0), 35.0)
			await t._lahikuva("_06d_jalat_korissa", c + Vector3(0, 2.3, 0) + vl.global_basis * (l.dir as Vector3) * 0.5, c + Vector3(0, 0.6, 0) + vl.global_basis * (l.dir as Vector3) * 0.15, 35.0)
			await t._kolme("_07_kuvaaja", rk, 1.55, 1.6)
			t._kuvaaja_mittaa(rk, vl, "Reiska (kärryralli)")
			var lh: int = Asento.solids(hy, vl, 2.0)
			var lk2: int = Asento.solids(_s.kake, vl, 2.0)
			print("TEMPUT T6 istujan läpimenot %d, Kaken %d (ritiläkorin 5 mm langat eivät näy tarkistuksessa: katso kuvat)" % [lh, lk2])
			if lh + lk2 > 0:
				t._vika("istujan tai työntäjän läpimenoja %d" % (lh + lk2))
			t._otto.t = -1.0
		else:
			t._otto.t = -0.3
		var n := 0
		var kuvat := {}
		var x_max := 0.0
		while t.kuvaamassa() and n < 4000:
			var o: Dictionary = t._otto
			x_max = maxf(x_max, absf(float(o.get("x", 0.0))))
			var vaihe: String = o.get("vaihe", "")
			var tt: float = o.t
			if koe == "tötsä" and not kuvat.has("tyonto") and vaihe == "tyonto" and tt > 0.7:
				kuvat["tyonto"] = 1
				await t._kuva("_08_tyonto")
			if koe == "tötsä" and not kuvat.has("irti") and vaihe == "rulla":
				kuvat["irti"] = 1
				await t._lahikuva("_09_irti_sivulta", G.call(float(o.s) + 0.6, 4.0, 1.3), G.call(float(o.s) + 0.4, 0.0, 0.8), 45.0)
			if koe == "tötsä" and not kuvat.has("kaatuu") and vaihe == "kaatuu" and float(o.get("lt", 0.0)) > 0.25:
				kuvat["kaatuu"] = 1
				await t._kuva("_10_kaatuu")
			if koe == "tötsä" and not kuvat.has("nurin") and vaihe == "kaatuu" and float(o.get("lt", 0.0)) > 1.7:
				kuvat["nurin"] = 1
				await t._kuva("_11_nurin")
				var lh3: int = Asento.solids(hy, vl, 2.5)
				print("TEMPUT T6 kaatuneen istujan läpimenot %d" % lh3)
				if lh3 > 0:
					t._vika("kaatuneen istujan läpimenoja %d" % lh3)
				await t._lahikuva("_11b_nurin_sivulta", G.call(float(o.s) + 1.0, 5.5, 2.2), G.call(float(o.s) + 1.0, float(o.sg) * 1.0, 0.3), 45.0)
			if koe == "ohi" and not kuvat.has("ohi") and vaihe == "kaatuu" and float(o.get("lt", 0.0)) > 0.3:
				kuvat["ohi"] = 1
				await t._kuva("_12_karkasi")
			if koe == "onnistuu" and not kuvat.has("p1") and int(o.get("portti", 0)) == 1:
				kuvat["p1"] = 1
				await t._kuva("_13_portti1")
			if koe == "onnistuu" and not kuvat.has("noja") and int(o.get("portti", 0)) == 2 and absf(float(o.get("noja", 0.0))) > 0.7:
				kuvat["noja"] = 1
				await t._lahikuva("_14_noja_edesta", G.call(float(o.s) + 4.5, 0.0, 1.2), G.call(float(o.s) + 0.6, float(o.x), 0.7), 35.0)
			if koe == "onnistuu" and not kuvat.has("p4") and int(o.get("portti", 0)) == 4:
				kuvat["p4"] = 1
				await t._kuva("_15_portti4")
			if koe == "onnistuu" and not kuvat.has("maali") and vaihe == "maali" and float(o.get("v", 9.0)) < 1.2:
				kuvat["maali"] = 1
				await t._kuva("_16_maali")
			await t._tf(1)
			n += 1
		await t._tf(3)
		print("TEMPUT T6 %s: suurin poikkeama %.2f m, kuvat %s, katsomassa %s, viesti '%s'" % [koe, x_max, kuvat.keys(), gw.katsomassa(), game._msg.text.left(80)])
		if koe == "tötsä" and (not game._msg.text.contains("Tötsä kaatui") or kuvat.size() < 4):
			t._vika("ohjaamaton kärry ei kaatunut tötsään")
		if koe == "ohi" and (not game._msg.text.contains("OTTO MENI PIELEEN") or kuvat.is_empty()):
			t._vika("ohi ohjattu kärry ei kaatunut")
		if koe != "onnistuu" and (t.sovittu != "t6" or not w.visible or w.get("controls_enabled") != true or gw.katsomassa()):
			t._vika("pieleen menneen oton jälkeen sovittu tai pelaaja ei palannut (%s)" % koe)
		if koe == "onnistuu" and (not gw.katsomassa() or kuvat.size() < 3):
			t._vika("ohjattu kärry ei päässyt porttien läpi")
	_botti = ""
	_loki = false
	game.get_tree().process_frame.disconnect(_botti_tick)
	Input.action_release("left")
	Input.action_release("right")
	if not gw.katsomassa():
		return
	var nay: Array = gw._toisto.nayttelijat
	print("TEMPUT T6 toiston näyttelijöitä %d" % nay.size())
	if nay.size() < 3:
		t._vika("kärry, istuja tai Kake puuttuu toistosta")
	var hy2: Node3D = nay[1].node if nay.size() > 1 else null
	await t._testi_toisto("_17_t6", func() -> Vector3: return hy2.global_position + Vector3(0, 1.0, 0) if is_instance_valid(hy2) else Vector3.ZERO, 4.5)
	await t._tf(10)
	print("TEMPUT T6: tehdyt %s, kasetti %s, askel %d, pelaaja näkyy %s, sovittu '%s', lavastus näkyy %s, Reiska kotoa %.1f m, viesti '%s'" % [
		t.tehdyt.keys(), t.kasetti_vaala, t.askel, w.visible, t.sovittu, (_s.root as Node3D).visible, rk.position.distance_to(rk_koti), game._msg.text.left(160)])
	if not t.tehdyt.has("t6") or not t.kasetti_vaala or not w.visible or w.get("controls_enabled") != true:
		t._vika("ostoskärryralli: palkinto tai pelaajan paluu puuttuu")
	if not game._msg.text.contains("Foliohattu"):
		t._vika("foliohatun lisärepliikki puuttuu")
	if t.sovittu != "" or (_s.root as Node3D).visible or rk.position.distance_to(rk_koti) > 0.1:
		t._vika("tempun jälkeen lavastus jäi näkyviin tai Reiska ei palannut")
	await t._kuva("_18_lopuksi")
