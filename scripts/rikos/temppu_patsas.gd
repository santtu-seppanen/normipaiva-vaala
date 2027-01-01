extends RefCounted
## T8 Patsaan hatutus (#110, rikos/temput.gd:n temppu): Kajaanissa Elias Lönnrotin patsaalle (kajaani.gd _build_statues:
## istuva pronssihahmo matalan kiviterassin päässä Brahenkadun puistikossa, muodot kajaani_patsaat.gd lonnrot) laitetaan liikennetötsä päähän.
## Konstaapeli kävelee patsaan takana edestakaisin. Pelaaja pitää hyppynäppäintä pohjassa edetäkseen: hahmo hiipii
## terassin viereen, loikkaa terassille patsaan viereen ja nostaa tötsän patsaan päähän. Konstaapeli pysähtyy ja kääntyy
## (COP_VAROITUS s) ennen kuin katsoo: jos hahmo liikkuu katseen aikana, otto menee pieleen ("Alas sieltä!").
## Video-Kainuun Kimmo kuvaa patsaan edestä sivusta (elävä kuva hänen etsimestään kuten T5:ssä).
##
## Kehys: patsaan juuri (StaticBody3D), +Z = patsaan kasvot (katsojan puoli), terassin yläpinta y = top. Pelaajan puoli
## sx = -1 (juuren tieto "lava"): terassin lyhyt pää, toisella puolella on pitkä muuri ja alempi porras. Hahmo
## seisoo terassilla pronssilaatan vieressä kasvot samaan suuntaan kuin patsas (+Z, kameraan päin) ja kurottaa patsaan puoleisella kädellä
## sivulle: ei halausta eikä kurotusta patsaan yli. Tötsä on isäntä: sen kärjen rata lasketaan patsaan kehyksessä
## (kanto rinnan edessä, nosto ylös, sivulle pään yläpuolelle, lasku päähän) ja käsi seuraa tötsää IK:lla (ote kartion
## kyljestä, _ote), joten sama toimii toistossa nauhoitetusta tötsän radasta (toisto_tick).
## Tötsän paikka päässä lasketaan patsaan verkon pään pisteistä (ylin 0,3 m): kartio lasketaan niin alas kuin
## pään pinta sallii (sisäsäde kapenee ylöspäin), ei arvata.

const B := preload("res://scripts/build.gd")
const Kartio := preload("res://scripts/liikennekartio.gd")
const Looks := preload("res://scripts/looks.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")
const Ratsia := preload("res://scripts/ratsia.gd")
const Terrain := preload("res://scripts/terrain.gd")

const PATSAS := "Elias Lönnrot"  # kartta.json pois
const PAAN_KORKEUS := 0.3  # pään osuus patsaan verkon laesta alaspäin (m)
const LAHTO_R := 8.0  # REC-vihje tämän säteen sisällä patsaasta

## Liikennetötsä: korkeus, sisäsäde alhaalla ja ylhäällä (pään sovitus), ulkosäteet ja jalkalevyn puolikas.
const TOTSA_H := 0.48
const TOTSA_R0 := 0.135
const TOTSA_R1 := 0.025
const TOTSA_U0 := 0.15
const TOTSA_U1 := 0.032
const TOTSA_LEVY := 0.18
const OTE_KANTO := 0.3  # kantaessa ja nostaessa
const OTE := 0.26  # käden ote kartion kyljestä tällä osuudella korkeudesta (ylempää käsi ei yltäisi patsaan pään yli)
const NOJAUS := 0.17  # suurin nojaus patsasta kohti (rad): enemmän veisi kyljen kiinni patsaan käsivarteen
const OTE_RAKO := 0.01  # kämmen irti kartion kyljestä (m): alhaalta otettaessa kämmenen tyvi painuisi muuten levenevään kylkeen
const KANTO := Vector3(0, 1.45, -0.40)  # tötsän kärki kantaessa hahmon avaruudessa (rinnan edessä, -Z = kasvot)

const HIIVI_M := 2.6  # hiivittävä matka jalustan viereen (m)
const HIIVI_V := 0.55  # m/s
const HIIVI_ANIM := 0.55  # Walk-animaation nopeus hiipiessä (askel vastaa vauhtia)
const LOIKKA_T := 0.45  # s: loikka jalustalle (lyhyempi kuin varoitus: aloitettu loikka ehtii loppuun)
const NOSTO_T := 4.2  # s näppäin pohjassa: tötsä kannosta patsaan päähän
const VOITTO_T := 2.2
const AIKA := 50.0  # nauhan pituus (s)
const ARMO := 0.12  # s: näin kauan liike saa jatkua katseen alettua

const COP_Z := -5.5  # konstaapelin reitti patsaan takana (patsaan kehys)
const COP_X := 6.0
const COP_V := 1.25
const COP_VAROITUS := 0.6  # s: pysähtyy ja kääntyy ennen katsetta
const KIMMO_PAIKKA := Vector2(1.9, 5.6)  # kuvaaja patsaan edessä pelaajan vastakkaisella puolella (x kerrotaan -sx:llä)

## Video-Kainuun Kimmo: sama ulkoasu kuin torikojulla (getaway.gd _k_rakenna).
const KIMMO := {"kuka": "kimmo", "shirt": Color(0.15, 0.15, 0.17), "pants": Color(0.25, 0.3, 0.45), "jeans": true, "shoes": Color(0.9, 0.9, 0.88),
	"shoe": "lenkkari", "hair": "Hair_Long", "hair_color": Color(0.3, 0.22, 0.14), "long_hair": true, "height": 1.8}

const KIMMO_SOVITTU := "Kimmo: \"Lönnrotin patsas Brahenkadun puistikossa. Mää tuun sinne kameran kanssa ja tuon tötsän. " + \
	"Siellä kävelee konstaapeli: liiku vaan, kun se ei katso.\""
## Leviämisen porras 4: paikallislehti huomaa kasetin (Kainuun Sanomat on pelissä jo talona ja lomamiesten repliikissä;
## toimittajan käynti on keksitty).
const KIMMO_LEHTI := "Arvaa, kuka kävi kojulla? Kainuun Sanomien toimittaja. Kysy, kuka se on, joka hatutti Lönnrotin. " + \
	"Mää sanoin, että taiteilija Vaalasta. Kasetteja meni kuus samana päivänä."
const MUIJA_LEHTI := [["Lehessäkin oli se patsasjuttu!", "Lönnrotille tötsä päähän, voi hyvänen aika.", "Tuo se on, se patsaan hatuttaja!"],
	["Kainuun Sanomat kirjotti siitä kasetista.", "Ei Lönnrot sitä pahakseen pannu.", "Konstaapeli ei huomannu mittään!"]]

var t: RefCounted  # temput.gd
var _p := {}  # paikka: {pat, fig, half, top, laatta, sx, xs, zs, akseli (Vector2), pohja_y, laki_y, mitattu, totsa}
var _toisto := {}  # toiston ajan tila: {hy, totsa, irti_t}
var viime_rako := 0.0  # ranteen ja tavoitteen suurin ero viime otossa (m, testi)


func _init(temput: RefCounted) -> void:
	t = temput


# --- Paikka ja mitat -----------------------------------------------------------------------------------------------

## Patsaan juuri ja pronssihahmo Kajaanista (ei omaa viitettä kajaani.gd:ssä: haetaan POI-pisteen kohdalta).
func paikka() -> Dictionary:
	var k: Node3D = t.game.kajaani
	if k == null or not k.built:
		return {}
	if not _p.is_empty() and is_instance_valid(_p.pat):
		return _p
	_p = {}
	var pp: Vector2 = k._poi(PATSAS)
	if pp == Vector2.INF:
		return {}
	for c: Node in k.get_children():
		if not (c is StaticBody3D) or Vector2((c as Node3D).position.x - pp.x, (c as Node3D).position.z - pp.y).length() > 0.6:
			continue
		var f := c.get_node_or_null("Patsas_lonnrot") as MeshInstance3D
		if f != null and c.has_meta("lava"):
			var lava: Dictionary = c.get_meta("lava")
			_p = {"pat": c, "fig": f, "half": float(lava.half), "top": float(lava.top), "laatta": float(lava.laatta), "sx": float(lava.puoli), "mitattu": false, "totsa": null}
	return _p


func lahella(wp: Vector3) -> bool:
	var p := paikka()
	return not p.is_empty() and Vector2(wp.x - (p.pat as Node3D).position.x, wp.z - (p.pat as Node3D).position.z).length() < LAHTO_R


## Patsaan mitat verkosta: pään laki ja akseli, tötsän pohjan korkeus päässä, patsaan ulottuma pelaajan puolelle ja siitä
## pelaajan seisomapaikka terassilla.
func _mittaa() -> void:
	var p := _p
	if p.mitattu:
		return
	var fig: MeshInstance3D = p.fig
	var pts := PackedVector3Array()
	for i in fig.mesh.get_surface_count():
		pts.append_array(fig.transform * (fig.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	var laki := -INF
	for q in pts:
		laki = maxf(laki, q.y)
	var head := PackedVector3Array()
	for q in pts:
		if q.y > laki - PAAN_KORKEUS:
			head.append(q)
	var akseli := Vector2.ZERO
	var pohja := laki - 0.1
	if head.size() > 20:
		var sum := Vector2.ZERO
		var n := 0
		for q in head:
			if q.y > laki - 0.08:
				sum += Vector2(q.x, q.z)
				n += 1
		akseli = sum / float(n)
		# Kartio niin alas kuin pää sallii: pisteen kohdalla kartion sisäsäde on vähintään pisteen etäisyys akselista.
		pohja = -INF
		for q in head:
			var d := Vector2(q.x, q.z).distance_to(akseli)
			pohja = maxf(pohja, q.y - TOTSA_H * clampf((TOTSA_R0 - d) / (TOTSA_R0 - TOTSA_R1), 0.0, 1.0))
		pohja += 0.004
	p["laki_y"] = laki
	p["akseli"] = akseli
	p["pohja_y"] = pohja
	var half: float = p.half
	var top: float = p.top
	var zs := clampf(akseli.y - 0.05, -(half - 0.22), half - 0.22)
	# Patsaan ulottuma sivuille pelaajan ja tötsän kohdalla (z-kaista), terassin yläpuolella: hahmo, jakkara ja kirja.
	var ulos := [0.3, 0.3]  # [-X, +X]
	for q: Vector3 in pts:
		if q.y > top + 0.05 and q.z > zs - 0.4 and q.z < zs + 0.6 and absf(q.x) < half:
			var si := 1 if q.x > 0.0 else 0
			ulos[si] = maxf(ulos[si], absf(q.x))
	var sx: float = p.sx
	p["ulos"] = ulos
	p["xs"] = clampf(maxf(float(ulos[1 if sx > 0.0 else 0]) + 0.42, float(p.laatta) + 0.2), 0.5, half - 0.16)  # kengät pronssilaatan viereen
	p["zs"] = zs
	p.mitattu = true
	print("PATSAS mitat: jalusta ±%.2f × %.2f, laki %.3f, akseli %s, tötsän pohja %.3f (pään pisteitä %d), ulottuma -X %.2f +X %.2f, puoli %+d, paikka x %.2f z %.2f" % [
		half, top, laki, akseli.snapped(Vector2(0.001, 0.001)), pohja, head.size(), float(ulos[0]), float(ulos[1]), int(sx), float(p.xs), zs])


## Maan pinta (maaston törmäyskerros kuten Asento._ground) maailman pisteen g kohdalla; varalla korkeusmalli.
func _maa_y(g: Vector3) -> float:
	var k: Node3D = t.game.kajaani
	var hit := k.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(g + Vector3(0, 3, 0), g - Vector3(0, 4, 0), Terrain.COLLISION_LAYER))
	var l := k.to_local(g)
	# Kadun ja polun asfalttiverkko on maaston yläpuolella (getaway.gd PINTA): jalat sen päälle.
	var pinta: float = float(t._gw().PINTA) if k.drivable(l.x, l.z) else 0.0
	if not hit.is_empty():
		return (hit["position"] as Vector3).y + pinta
	return k.to_global(Vector3(l.x, k.h(l.x, l.z), l.z)).y + pinta


## Patsaan kehyksen piste (x, z) maan pinnalla (tai terassilla) maailmassa.
func _maahan(x: float, z: float) -> Vector3:
	var g: Vector3 = (_p.pat as Node3D).global_transform * Vector3(x, 0, z)
	for o: Array in (_p.pat as Node3D).get_meta("terassi", []):  # ylin taso ensin
		if (o[0] as Rect2).has_point(Vector2(x, z)):
			return g + Vector3(0, float(o[1]), 0)
	return Vector3(g.x, _maa_y(g), g.z)


# --- Esineet ---------------------------------------------------------------------------------------------------------

## Liikennetötsä: oranssi kartio neliön jalkalevyn päällä, kaksi valkoista heijastinraitaa ja musta kärkirengas.
## Origo pohjan keskellä. Sisus on umpinainen: patsaan pää jää kartion sisään.
func _totsa(parent: Node3D) -> Node3D:
	return Kartio.luo(parent, TOTSA_H, TOTSA_U0, TOTSA_U1, TOTSA_LEVY)


# --- Otto ------------------------------------------------------------------------------------------------------------

func alku() -> bool:
	var o: Dictionary = t._otto
	var k: Node3D = t.game.kajaani
	var p := paikka()
	if k == null or p.is_empty() or k.riding or t._k.is_empty():
		return false
	_mittaa()
	var pat: Node3D = p.pat
	var root: Node3D = t._k.root
	var w: Node3D = k.walker
	w.set("controls_enabled", false)
	w.set("velocity", Vector3.ZERO)
	w.visible = false
	if p.totsa != null and is_instance_valid(p.totsa):
		(p.totsa as Node).queue_free()  # edellisen oton tötsä pois patsaan päästä
	p.totsa = null
	var sx: float = p.sx
	var half: float = p.half
	var hy := Looks.make(root, Looks.player())
	Looks.add_cap(hy)
	hy.play("Idle", 0.0)
	var ns := ""  # patsaan puoleinen käsi jalustalla seistessä (hahmon +X osoittaa silloin patsaan kehyksen -X:ään)
	for lr: String in ["_l", "_r"]:
		if signf((hy.bone_position("upperarm" + lr) as Vector3).x) == sx:
			ns = lr
	var totsa := _totsa(root)
	var ku: Node3D = t._kuvaaja(root, KIMMO, _maahan(-sx * KIMMO_PAIKKA.x, KIMMO_PAIKKA.y), pat.global_position - _maahan(-sx * KIMMO_PAIKKA.x, KIMMO_PAIKKA.y))
	ku.set_meta("temppu_vain", true)
	var cop := Ratsia.konstaapeli(root, Ratsia.PARTIO)
	cop.play("Walk", 0.0)
	var kupla := B.bubble(cop, Vector3(0, 2.1, 0), Color.WHITE, 0.75)
	o["kuvaaja"] = ku
	o["hyppaaja"] = hy
	o["totsa"] = totsa
	o["vapauta"] = [hy, totsa, cop]
	o["kasi"] = ns
	o["vaihe"] = "hiivi"
	o["s"] = 0.0  # hiivitty matka
	o["lt"] = 0.0
	o["u"] = 0.0  # noston eteneminen 0..1
	o["nojaus"] = 0.0
	o["nojaus_max"] = 0.0
	o["syy"] = ""
	o["irti_t"] = 0.0
	o["kiinni_maassa"] = true
	o["nahty_ilmassa"] = false
	o["liike_t"] = 0.0
	o["liikkuu"] = false
	o["x0"] = sx * (half + 0.34 + HIIVI_M)
	o["x1"] = sx * (half + 0.34)
	o["cop"] = {"node": cop, "kupla": kupla, "tila": "kavely", "x": -sx * COP_X * 0.6, "suunta": sx, "yaw": 0.0, "seur": randf_range(1.6, 2.6), "vt": 0.0, "kt": 0.0}
	o["keski"] = pat.global_transform * Vector3(0, 1.3, 0)
	var a: Dictionary = t._nayttelija(hy, hy)
	a.anim = "Idle"
	o["hy_a"] = a
	t._nayttelija(totsa)
	var ca: Dictionary = t._nayttelija(cop, cop)
	ca.anim = "Walk"
	o["cop_a"] = ca
	_hahmo_paikalleen(o)
	_cop_paikalleen(o, 0.0)
	var live := Camera3D.new()
	live.far = 3000.0
	t.game.add_child(live)
	live.current = true
	o["live"] = live
	(o.vapauta as Array).append(live)
	_kohde(o, 1.0)
	o["info"] = "PATSAAN HATUTUS   hiivi patsaalle"
	t.game._show_message("Kimmo: \"Kamera käy. Konstaapeli kävelee tuolla takana. Kun se pysähtyy, älä liikahakkaan.\"", 3.5)
	return true


## Kameran kohde ja rajaus: patsas ja hahmo kuvassa, hiipiessä laajempi, jalustalla tiukka (patsas, hahmo ja tötsä isona).
func _kohde(o: Dictionary, w: float) -> void:
	var p := _p
	var hx: float = o.x0 if o.vaihe == "hiivi" else float(p.sx) * float(p.xs)
	if o.vaihe == "hiivi":
		hx = lerpf(float(o.x0), float(o.x1), clampf(float(o.s) / HIIVI_M, 0.0, 1.0))
	var kohde: Vector3 = (p.pat as Node3D).global_transform * Vector3(hx * 0.5, float(p.top) + 0.85, 0.0)
	var puoli := 1.55 + 0.3 * absf(hx)
	o["kohde"] = kohde if w >= 1.0 or not o.has("kohde") else (o.kohde as Vector3).lerp(kohde, w)
	o["puoli"] = puoli if w >= 1.0 or not o.has("puoli") else lerpf(float(o.puoli), puoli, w)


## Hahmon seisoma-asento jalustalla patsaan kehyksessä: kasvot +Z, nojaus a (rad) patsasta kohti jalkapohjien ympäri.
func _seisonta(a: float) -> Transform3D:
	var p := _p
	return Transform3D(Basis(Vector3.BACK, float(p.sx) * a) * Basis(Vector3.UP, PI), Vector3(float(p.sx) * float(p.xs), float(p.top), float(p.zs)))


## Tötsän kärjen rata nostossa patsaan kehyksessä (u 0..1): kannosta suoraan ylös, sivulle pään yläpuolelle (pohja 4 cm
## laen yllä) ja alas päähän. Palauttaa kärjen paikan.
func _karki(u: float) -> Vector3:
	var p := _p
	var ak: Vector2 = p.akseli
	var y_hi: float = float(p.laki_y) + 0.02 + TOTSA_H
	var c0: Vector3 = _seisonta(0.0) * KANTO
	var c1 := Vector3(lerpf(c0.x, ak.x, 0.25), y_hi, lerpf(c0.z, ak.y, 0.3))
	var c2 := Vector3(ak.x, y_hi, ak.y)
	var c3 := Vector3(ak.x, float(p.pohja_y) + TOTSA_H, ak.y)
	if u < 0.4:
		return c0.lerp(c1, smoothstep(0.0, 1.0, u / 0.4))
	if u < 0.75:
		return c1.lerp(c2, smoothstep(0.0, 1.0, (u - 0.4) / 0.35))
	return c2.lerp(c3, smoothstep(0.0, 1.0, (u - 0.75) / 0.25))


var _otekohta := OTE_KANTO
var _otekierto := 0.0

## Käsi liukuu kartion kylkeä 2 cm alemmas, kun tötsä viedään patsaan pään ylle: korkealla vartalon vieressä matala ote vääntäisi
## ranteen kartion sisään, ja kurkottaessa korkea ote ei yltäisi.
static func _ote_radalla(u: float) -> float:
	return lerpf(OTE_KANTO, OTE, smoothstep(0.45, 0.75, u))


## Pään päälle vietäessä kämmen siirtyy kartion takakyljeltä viistosti olkapään puolelle: takana käsivarsi kulkisi patsaan takaraivon läpi.
const KIERTO := 0.9
static func _kierto_radalla(u: float) -> float:
	return KIERTO * smoothstep(0.4, 0.7, u)


## Ote tötsän kyljestä (_otekohta korkeudesta): käsi tulee olkapäästä kartion akselia kohti (sormet siihen suuntaan,
## kyynärvarren jatkeena) ja kämmen on kartion kyljellä hahmon ulko- ja takapuolella (suunta n = sormien suunta
## kierrettynä 90° pystyakselin ympäri, sama kiertosuunta koko radan: kantaessa ulkokylki, patsaan päällä takakylki).
## Kämmenen sovitus kuten kuvaajan kameralla (temput.gd _kasi). tip maailmassa. Palauttaa ranteen tavoitteen maailmassa.
func _ote(hy: Node3D, lr: String, tip: Vector3) -> Vector3:
	return tartu_kartioon(hy, lr, tip, _otekohta, _otekierto)


## Kämmen ja sormet kartion kylkeen (scripts/ote.gd): kartion tilalla on sitä otekohdassa sivuava lieriö, jonka akseli on kallellaan
## kyljen suuntaan, joten sormet kiertävät kylkeä eivätkä mene sen läpi. Säde pyöristetään senttiin, ja lieriö asetetaan
## kosketuskohdan mukaan. Olkapään yläpuolella kyynärvarsi nousee pystyyn eikä ranne taivu niin paljon, että sormet osoittaisivat
## vaakaan (alaspäin laskevan kyynärvarren kanssa sama toisin päin): ote kallistuu (Ote oblique) kyynärvarren mukaan. Kallistus on portaissa (VINOT, sovitus kerran) ja niiden väli
## sekoitetaan, joten käsi kääntyy tasaisesti. Palauttaa ranteen (käden luun) maailmassa.
const VINOT := [-0.6, -0.35, -0.1, 0.12, 0.35, 0.6, 0.85, 1.1, 1.35]
const VINO0 := 0.12  # sormet lähes vaakaan, kun ranne sen sallii
const RANNE_SIVU := 0.3  # näin paljon (rad) sormet saavat poiketa kyynärvarren suunnasta kämmenen tasossa
static func tartu_kartioon(hy: Node3D, lr: String, tip: Vector3, kohta: float, kierto := 0.0) -> Vector3:
	var ylos: Vector3 = (hy.global_basis.orthonormalized().inverse() * Vector3.UP).normalized()
	var o := kartio_ote(hy, lr, hy.to_local(tip), ylos, kohta, kierto)
	if hy.get_meta("kartio_auki" + lr, false):
		hy.set_meta("kartio_auki" + lr, false)
		hy.set_open_hand(lr, 0.0)
	hy.set_meta("kartio_rots" + lr, o.rots)
	hy.set_grip(lr, o.rots)
	hy.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, o.ranne, o.vihje)
	hy.set_ik_orient("arm" + lr, o.asento, 1.0)
	return hy.to_global(o.ranne)


## Ote hahmon avaruudessa: tip = kartion kärki, ylos = kartion akseli, kierto = kosketuskohta takakyljeltä kohti olkapäätä (rad).
## {ranne, asento, rots, vihje, vino}.
static func kartio_ote(hy: Node3D, lr: String, tip: Vector3, ylos: Vector3, kohta: float, kierto := 0.0) -> Dictionary:
	var gp := tip - ylos * TOTSA_H * (1.0 - kohta)
	var sh: Vector3 = hy.bone_position("upperarm" + lr)
	var ns := signf(sh.x)
	var f := gp - sh
	f -= ylos * f.dot(ylos)
	f = Basis(ylos, -ns * kierto) * (f.normalized() if f.length() > 0.05 else Vector3(0, 0, -1))
	var n := Basis(ylos, -ns * PI / 2.0) * f
	# Kartion kylki on kalteva: pinnan normaali osoittaa hieman ylös ja sivuava lieriö nojaa kärkeä kohti.
	var kalt := atan2(TOTSA_U0 - TOTSA_U1, TOTSA_H)
	var nn := (n * cos(kalt) + ylos * sin(kalt)).normalized()
	var akseli := (ylos * cos(kalt) - n * sin(kalt)).normalized()
	var r := lerpf(TOTSA_U0, TOTSA_U1, kohta)
	var sade := snappedf(r / cos(kalt), 0.01)
	var p := gp + n * (r + OTE_RAKO) - nn * sade
	var vihje := sh + Vector3(ns * 0.45, -0.45, 0.1)
	var vino := VINO0
	var out := {}
	for kierros in 3:
		var x := clampf(vino, VINOT[0], VINOT[-1])
		var i := 0
		while i < VINOT.size() - 2 and x > float(VINOT[i + 1]):
			i += 1
		var w := (x - float(VINOT[i])) / (float(VINOT[i + 1]) - float(VINOT[i]))
		var ga := _sovita(hy, lr, sade, VINOT[i])
		var gb := _sovita(hy, lr, sade, VINOT[i + 1])
		if ga.is_empty() or gb.is_empty():
			return {}
		var ka := Ote.kasi(ga, p, akseli, -nn, f)
		var kb := Ote.kasi(gb, p, akseli, -nn, f)
		var rots := {}
		for b: int in ga.rots:
			rots[b] = (ga.rots[b] as Quaternion).slerp((gb.rots as Dictionary).get(b, ga.rots[b]), w)
		out = {"ranne": ka.origin.lerp(kb.origin, w), "asento": Basis(ka.basis.get_rotation_quaternion().slerp(kb.basis.get_rotation_quaternion(), w)),
			"rots": rots, "vihje": vihje, "vino": x}
		# Kyynärvarren suunta samasta kahden luun ratkaisusta kuin IK, ja siitä sormien nousu kartion kylkeä pitkin.
		var kv := _kyynarvarsi(hy, lr, sh, out.ranne, vihje)
		var kulma := atan2(kv.dot(akseli), maxf(kv.dot(f), 0.001))
		vino = clampf(VINO0, kulma - RANNE_SIVU, kulma + RANNE_SIVU)
	return out


## Sovitettu lieriöote (Ote.fit ja solve kerran hahmoa, sädettä ja vinoutta kohden).
static func _sovita(hy: Node3D, lr: String, sade: float, vino: float) -> Dictionary:
	var opts := {"oblique": vino, "sivuava": true}
	var avain := "kartio_" + Ote.tartu_avain(lr, sade, opts)
	if not hy.has_meta(avain):
		hy.set_meta(avain, Ote.solve(hy, lr, sade, opts, Ote.fit(hy, lr, sade, opts)))
	return hy.get_meta(avain)


## Kyynärvarren suunta (kyynärpäästä ranteeseen), kun ranne on pisteessä w ja kyynärpää vihjeen puolella.
static func _kyynarvarsi(hy: Node3D, lr: String, sh: Vector3, w: Vector3, vihje: Vector3) -> Vector3:
	var el: Vector3 = hy.bone_position("lowerarm" + lr)
	var a: float = sh.distance_to(el)
	var b: float = el.distance_to(hy.bone_position("hand" + lr))
	var d := clampf(sh.distance_to(w), absf(a - b) + 0.001, a + b - 0.001)
	var suunta := (w - sh).normalized()
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var sivu := vihje - sh
	sivu = (sivu - suunta * sivu.dot(suunta)).normalized()
	return (w - (sh + suunta * x + sivu * sqrt(maxf(a * a - x * x, 0.0)))).normalized()


## Sormet auki käden irrotessa (e 0..1): ensin otteesta suoriksi, sitten suorasta animaation asentoon.
static func avaa_sormet(hy: Node3D, lr: String, e: float) -> void:
	hy.set_meta("kartio_auki" + lr, true)
	var rots: Dictionary = hy.get_meta("kartio_rots" + lr, {})
	if e < 0.4 and not rots.is_empty():
		hy.set_grip(lr, Ote.osittain(hy, rots, 1.0 - smoothstep(0.0, 0.4, e)))
	else:
		hy.clear_grip(lr)
		hy.set_open_hand(lr, 1.0 - smoothstep(0.4, 1.0, e))


## Molemmat kädet tötsän mukaan (elävässä otossa ja toistossa sama): patsaan puoleinen käsi (lr) pitää otteen, kun
## kiinni = true. Toinen käsi tukee vastakkaiselta kyljeltä vain kantaessa ja irrottaa, kun tötsä nousee kantokorkeudesta
## (2–12 cm): ranne laskeutuu kyljelle ja IK poistuu. Palauttaa patsaan puoleisen ranteen tavoitteen maailmassa.
func _kadet(hy: Node3D, lr: String, tip: Vector3, kiinni: bool) -> Vector3:
	var toinen := "_l" if lr == "_r" else "_r"
	var e := smoothstep(0.02, 0.12, (hy.to_local(tip) as Vector3).y - KANTO.y)
	if e >= 1.0:
		if hy._ik.has("arm" + toinen):
			hy._ik.erase("arm" + toinen)
			avaa_sormet(hy, toinen, 1.0)
	else:
		var g: Vector3 = hy.to_local(_ote(hy, toinen, tip))
		if e > 0.0:
			# Irrotus: ensin suoraan ulos kartion kyljestä (kämmenen asento säilyy), sitten alas kyljelle.
			var sh: Vector3 = hy.bone_position("upperarm" + toinen)
			var asento: Basis = (hy._ik["arm" + toinen] as Array)[6]
			var tl: Vector3 = hy.to_local(tip)
			var ulos := Vector3(g.x - tl.x, 0, g.z - tl.z).normalized()
			var irti := g + ulos * 0.12
			var kohta := g.lerp(irti, smoothstep(0.0, 0.4, e)).lerp(Vector3(signf(sh.x) * 0.3, 0.95, -0.05), smoothstep(0.4, 1.0, e))
			avaa_sormet(hy, toinen, e)
			hy.set_ik("arm" + toinen, "upperarm" + toinen, "lowerarm" + toinen, "hand" + toinen, kohta, sh + Vector3(signf(sh.x) * 0.45, -0.45, 0.1))
			hy.set_ik_orient("arm" + toinen, asento, 1.0 - smoothstep(0.4, 1.0, e))
	if not kiinni:
		return Vector3.INF
	return _ote(hy, lr, tip)


## Jalat jalustalle kapeasti (jalkaterät 0,11 m keskiviivasta kuten kaljakorilla, temput.gd _t5_jalat) ja pohjat
## jalustan pinnan suuntaisiksi myös, kun vartalo nojaa: kohteet lasketaan patsaan kehyksessä ja muunnetaan hahmon
## nykyiseen asentoon (sama elävässä otossa ja toistossa).
func _jalat(hy: Node3D) -> void:
	var p := _p
	var pat: Node3D = p.pat
	var inv: Transform3D = hy.global_transform.affine_inverse() * pat.global_transform
	var foot_h: float = Pose.FOOT_H + float(hy.get("shoe_sole") if hy.get("shoe_sole") != null else 0.0)
	for lr: String in ["_l", "_r"]:
		var sg := signf((hy.bone_position("thigh" + lr) as Vector3).x)  # hahmon +X on jalustalla patsaan kehyksen -X
		var kohde := Vector3(float(p.sx) * float(p.xs) - sg * 0.11, float(p.top) + foot_h, float(p.zs) - 0.02)
		hy.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, inv * kohde, inv * (kohde + Vector3(-sg * 0.03, 0.45, 0.5)))
		hy.set_ik_orient("leg" + lr, (inv.basis * Basis(Vector3.UP, PI) * Pose.Contact.foot_basis(hy, lr, true)).orthonormalized(), 1.0)


## IK-kokoonpano tilan mukaan: jalat kapeasti jalustalla (_jalat) ja kädet tötsässä (_kadet). clear_ik vain, kun kokoonpano vaihtuu (se nollaa myös hiusten heilunnan).
func _ik(hy: Node3D, jalustalla: bool, kasi: bool) -> void:
	var avain := "%s%s" % [jalustalla, kasi]
	if str(hy.get_meta("patsas_ik", "")) == avain:
		return
	hy.set_meta("patsas_ik", avain)
	hy.clear_ik()
	hy.clear_grip("_l")
	hy.clear_grip("_r")


## Hahmo ja tötsä paikoilleen vaiheen mukaan.
func _hahmo_paikalleen(o: Dictionary) -> void:
	var p := _p
	var pat: Node3D = p.pat
	var hy: Node3D = o.hyppaaja
	var totsa: Node3D = o.totsa
	var sx: float = p.sx
	var lr: String = o.kasi
	var kantaa := true
	var vaihe: String = o.vaihe
	if vaihe == "kiinni":
		vaihe = "hiivi" if o.kiinni_maassa else "nosto"
	match vaihe:
		"hiivi":
			var x := lerpf(float(o.x0), float(o.x1), clampf(float(o.s) / HIIVI_M, 0.0, 1.0))
			var g := _maahan(x, float(p.zs))
			_ik(hy, false, true)
			hy.global_transform = Transform3D(pat.global_basis * Basis(Vector3.UP, sx * PI / 2.0), g)
		"loikka":
			var e := clampf(float(o.lt) / LOIKKA_T, 0.0, 1.0)
			var g0 := _maahan(float(o.x1), float(p.zs))
			var g1: Vector3 = pat.global_transform * _seisonta(0.0).origin
			var pos := g0.lerp(g1, smoothstep(0.0, 1.0, e)) + Vector3(0, 0.28 * sin(PI * e), 0)
			_ik(hy, false, true)
			hy.global_transform = Transform3D(pat.global_basis * Basis(Vector3.UP, lerp_angle(sx * PI / 2.0, PI, smoothstep(0.0, 1.0, e))), pos)
		_:
			_ik(hy, true, vaihe != "voitto" or float(o.lt) < 0.5)
			# Käden irrottua vartalo suoristuu, ettei laskeutuva käsi osu patsaan käsivarteen.
			var suorana := smoothstep(0.0, 0.5, float(o.lt)) if vaihe == "voitto" else 0.0
			hy.global_transform = pat.global_transform * _seisonta(float(o.nojaus) * (1.0 - suorana))
			kantaa = false
	var tip: Vector3
	_otekohta = OTE_KANTO if kantaa else _ote_radalla(float(o.u))
	_otekierto = 0.0 if kantaa else _kierto_radalla(float(o.u))
	if kantaa:
		tip = hy.global_transform * KANTO
	else:
		tip = pat.global_transform * _karki(float(o.u))
	totsa.global_transform = Transform3D(pat.global_basis, tip - Vector3(0, TOTSA_H, 0))
	if not kantaa:
		_jalat(hy)
	if vaihe == "voitto":
		_kadet(hy, lr, tip, false)
		# Käsi irti: ranne laskeutuu tötsältä kyljelle puolessa sekunnissa, sitten IK pois (_ik).
		var e2 := clampf(float(o.lt) / 0.5, 0.0, 1.0)
		if e2 < 1.0:
			var sh: Vector3 = hy.bone_position("upperarm" + lr)
			var lepo := Vector3(signf(sh.x) * 0.25, 0.95, -0.05)
			var alku_p: Vector3 = hy.to_local(o.irti_p)
			avaa_sormet(hy, lr, e2)
			hy.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, alku_p.lerp(lepo, smoothstep(0.0, 1.0, e2)),
				sh + Vector3(signf(sh.x) * 0.45, -0.45, 0.1))
		return
	var tavoite := _kadet(hy, lr, tip, true)
	o["irti_p"] = tavoite
	hy.refresh_pose()
	viime_rako = maxf(viime_rako, hy.to_global(hy.bone_position("hand" + lr)).distance_to(tavoite))


## Nojaus (rad) patsasta kohti, jolla käsi yltää radan joka kohtaan (ranne enintään 0,93 × käsivarren mitta olkapäästä).
func _laske_nojaus(hy: Node3D, lr: String) -> float:
	var sh: Vector3 = hy.bone_position("upperarm" + lr)
	var el: Vector3 = hy.bone_position("lowerarm" + lr)
	var ha: Vector3 = hy.bone_position("hand" + lr)
	var mitta := (sh.distance_to(el) + el.distance_to(ha)) * 0.93
	for i in roundi(NOJAUS * 100.0) + 1:
		var a := 0.01 * i
		var inv := _seisonta(a).affine_inverse()
		var ok := true
		for u: float in [0.4, 0.6, 0.75, 0.9, 1.0]:
			var wrist: Vector3 = kartio_ote(hy, lr, inv * _karki(u), (inv.basis * Vector3.UP).normalized(), _ote_radalla(u), _kierto_radalla(u)).ranne
			if wrist.distance_to(sh) > mitta:
				ok = false
		if ok:
			return a
	return NOJAUS


func _cop_paikalleen(o: Dictionary, _dt: float) -> void:
	var c: Dictionary = o.cop
	var cop: Node3D = c.node
	var pat: Node3D = _p.pat
	cop.global_transform = Transform3D(pat.global_basis * Basis(Vector3.UP, float(c.yaw)), _maahan(float(c.x), COP_Z))


## Konstaapeli: kävelee reittiä edestakaisin, pysähtyy ja kääntyy patsaaseen (varoitus), katsoo ja jatkaa.
## katsoo = false: ei uusia katseita (lähtölaskenta ja loppukuva).
func _cop_tick(o: Dictionary, dt: float, katsoo: bool) -> void:
	var c: Dictionary = o.cop
	var cop: Node3D = c.node
	var ca: Dictionary = o.cop_a
	var patsaaseen := B.yaw_to(Vector3(-float(c.x), 0, -COP_Z))
	match c.tila:
		"kavely":
			c.x = float(c.x) + float(c.suunta) * COP_V * dt
			if absf(float(c.x)) > COP_X:
				c.x = signf(float(c.x)) * COP_X
				c.suunta = -signf(float(c.x))
			c.yaw = lerp_angle(float(c.yaw), B.yaw_to(Vector3(float(c.suunta), 0, 0)), minf(1.0, 7.0 * dt))
			if katsoo:
				c.seur = float(c.seur) - dt
				if float(c.seur) <= 0.0:
					c.tila = "varoitus"
					c.vt = 0.0
					c["yaw0"] = c.yaw
					cop.play("Idle", 0.15)
					ca.anim = "Idle"
					Sfx.play("step_hard", -8.0, 0.9)
		"varoitus":
			c.vt = float(c.vt) + dt
			c.yaw = lerp_angle(float(c.yaw0), patsaaseen, smoothstep(0.1, 1.0, float(c.vt) / COP_VAROITUS))
			if float(c.vt) >= COP_VAROITUS:
				c.tila = "katse"
				c.kt = randf_range(1.0, 1.8)
		"katse":
			c.yaw = patsaaseen
			c.kt = float(c.kt) - dt
			if float(c.kt) <= 0.0:
				c.tila = "kavely"
				c.seur = randf_range(1.6, 3.4)
				cop.play("Walk", 0.2)
				ca.anim = "Walk"
		"huuto":
			c.yaw = lerp_angle(float(c.yaw), patsaaseen, minf(1.0, 8.0 * dt))
	_cop_paikalleen(o, dt)


func tick(tt: float, dt: float) -> void:
	var o: Dictionary = t._otto
	var k: Node3D = t.game.kajaani
	if t.game.state != "in_kajaani" or k == null or k.riding or not is_instance_valid(_p.get("pat")):
		t._pieleen("Kuvaus katkesi.")
		return
	var hy: Node3D = o.hyppaaja
	var a: Dictionary = o.hy_a
	var c: Dictionary = o.cop
	_kohde(o, minf(1.0, 2.5 * dt))
	if o.has("live") and is_instance_valid(o.live) and o.kuvaaja != null:
		var ct: Array = t._kuvaaja_kamera(o.kuvaaja, o.kohde, 0.0, float(o.puoli))
		(o.live as Camera3D).global_transform = ct[0]
		(o.live as Camera3D).fov = ct[1]
	if tt < 0.0:
		_cop_tick(o, dt, false)
		_hahmo_paikalleen(o)
		return
	if o.vaihe == "kiinni":
		o.lt = float(o.lt) + dt
		_cop_tick(o, dt, false)
		_hahmo_paikalleen(o)
		if float(o.lt) > 2.2:
			t._pieleen(str(o.syy))
		return
	if o.vaihe == "voitto":
		o.lt = float(o.lt) + dt
		_cop_tick(o, dt, false)
		_hahmo_paikalleen(o)
		if float(o.lt) > VOITTO_T:
			# Tötsä jää patsaan päähän oton jälkeen (ei tallenneta: häviää, kun Kajaani rakennetaan uudelleen tai otto uusitaan).
			(o.vapauta as Array).erase(o.totsa)
			_p.totsa = o.totsa
			_toisto = {"hy": hy, "totsa": o.totsa, "kasi": o.kasi, "irti_t": float(o.irti_t)}
			t._valmis()
		return
	if tt > AIKA:
		t._pieleen("Nauha loppui kesken. Etene aina, kun konstaapeli kävelee.")
		return
	_cop_tick(o, dt, tt > 1.0)
	var pohjassa := Input.is_action_pressed("jump") or Input.is_action_pressed("interact")
	var liikkuu := false
	match o.vaihe:
		"hiivi":
			if pohjassa:
				liikkuu = true
				o.s = float(o.s) + HIIVI_V * dt
				if a.anim != "Walk":
					hy.play("Walk", 0.15, HIIVI_ANIM)
					a.anim = "Walk"
				if float(o.s) >= HIIVI_M:
					o.vaihe = "loikka"
					o.lt = 0.0
					hy.play("Jump", 0.08)
					a.anim = "Jump"
					Sfx.play("whoosh", -12.0, 1.2)
					o.info = "PATSAAN HATUTUS   jalustalle"
			elif a.anim != "Idle":
				hy.play("Idle", 0.15)
				a.anim = "Idle"
		"loikka":
			liikkuu = true
			o.lt = float(o.lt) + dt
			if float(o.lt) >= LOIKKA_T:
				o.vaihe = "nosto"
				hy.play("Idle", 0.15)
				a.anim = "Idle"
				o.nojaus_max = _laske_nojaus(hy, o.kasi)
				Sfx.play("step_hard", -10.0, 1.1)
		"nosto":
			if pohjassa:
				liikkuu = true
				o.u = minf(float(o.u) + dt / NOSTO_T, 1.0)
			o.nojaus = float(o.nojaus_max) * smoothstep(0.3, 0.7, float(o.u))
			o.info = "PATSAAN HATUTUS   tötsä päähän %d %%" % int(float(o.u) * 100.0)
			if float(o.u) >= 1.0:
				o.vaihe = "voitto"
				o.lt = 0.0
				o["irti_t"] = tt
				o.info = "PATSAAN HATUTUS   tötsä on päässä!"
				Sfx.play("tolkki", -3.0)
				Sfx.palaute("onnistuminen")
				liikkuu = false
	o.liikkuu = liikkuu
	_hahmo_paikalleen(o)
	# Konstaapeli katsoo: liike näkyy. Loikka viedään loppuun (hahmo ei jää ilmaan) ja huuto tulee laskeutuessa.
	if c.tila == "katse" and liikkuu:
		o.liike_t = float(o.liike_t) + dt
		if float(o.liike_t) > ARMO:
			if o.vaihe == "loikka":
				o.nahty_ilmassa = true
			else:
				_kiinni(o)
	elif c.tila != "katse":
		o.liike_t = 0.0
	if o.nahty_ilmassa and o.vaihe == "nosto":
		_kiinni(o)


func _kiinni(o: Dictionary) -> void:
	var c: Dictionary = o.cop
	var cop: Node3D = c.node
	var hy: Node3D = o.hyppaaja
	var maassa: bool = o.vaihe == "hiivi"
	o["syy"] = "Konstaapeli näki, kun " + ("hiivit tötsän kanssa patsaalle" if maassa else "liikuit jalustalla") + \
		". Päästä irti heti, kun hän pysähtyy."
	o.vaihe = "kiinni"
	o.kiinni_maassa = maassa
	o.lt = 0.0
	c.tila = "huuto"
	(c.kupla as Label3D).text = "Mitäs te siinä hiivitte?" if maassa else "Alas sieltä!"
	cop.play("Idle_Talking", 0.15)
	(o.cop_a as Dictionary).anim = "Idle_Talking"
	hy.play("Idle", 0.15)
	(o.hy_a as Dictionary).anim = "Idle"
	o.info = "PATSAAN HATUTUS   konstaapeli näki!"
	Sfx.palaute("vaara")


## Oton jälkeen (temput.gd _siivoa): pelaajan kävelijä takaisin näkyviin ja ohjaus päälle.
func siivoa(_o: Dictionary, paikalla: bool) -> void:
	_toisto = {}
	var k: Node3D = t.game.kajaani
	if k == null or not paikalla or k.riding or t.game.state != "in_kajaani":
		return
	k.walker.visible = true
	k.walker.set("controls_enabled", true)


## Toiston aikana (temput.gd _toisto_tick): käsi seuraa nauhoitettua tötsää irrotukseen asti ja jalat ovat kapeasti vain
## jalustalla (IK ei ole nauhalla).
func toisto_tick(u: float) -> void:
	if _toisto.is_empty() or _p.is_empty():
		return
	var hy: Node3D = _toisto.hy
	var totsa: Node3D = _toisto.totsa
	if not is_instance_valid(hy) or not is_instance_valid(totsa) or not is_instance_valid(_p.pat):
		return
	var y: float = ((_p.pat as Node3D).global_transform.affine_inverse() * hy.global_position).y
	var kasi := u < float(_toisto.irti_t)
	_ik(hy, y > float(_p.top) - 0.02, kasi)
	if y > float(_p.top) - 0.02:
		_jalat(hy)
	_kadet(hy, _toisto.kasi, totsa.global_position + Vector3(0, TOTSA_H, 0), kasi)
	if hy.current() == "Walk":
		hy.anim.speed_scale = HIIVI_ANIM  # nauhalla on vain animaation nimi


# --- Käyttöliittymä (temput.gd _ui_draw) -------------------------------------------------------------------------------

func nappaimet() -> String:
	return "%s pohjassa: etene   Päästä irti, kun konstaapeli pysähtyy" % Settings.cap("interact")


## Konstaapelin tila (silmä: kiinni vihreä, raollaan keltainen, auki punainen) ylhäällä keskellä ja etenemispalkki
## alhaalla (hiivi, jalustalle, tötsä päähän).
func ui_draw(ci: Control, s: Vector2, m: float) -> void:
	var o: Dictionary = t._otto
	if not o.has("cop") or float(o.t) < 0.0:
		return
	var f := ThemeDB.fallback_font
	var white := Color(1, 1, 1, 0.95)
	var tila: String = (o.cop as Dictionary).tila
	var vari := Color(0.25, 0.65, 0.25, 0.92)
	var teksti := "KONSTAAPELI KÄVELEE"
	var auki := 0.12
	if tila == "varoitus":
		vari = Color(0.9, 0.72, 0.12, 0.95)
		teksti = "PYSÄHTYY!"
		auki = 0.55
	elif tila == "katse" or tila == "huuto":
		vari = Color(0.8, 0.14, 0.1, 0.95)
		teksti = "KATSOO: ÄLÄ LIIKU" if tila == "katse" else "NÄKI!"
		auki = 1.0
	var bw := 380.0
	var bc := Vector2(s.x / 2.0, m + 44.0)
	ci.draw_rect(Rect2(bc.x - bw / 2.0 - 3, bc.y - 27, bw + 6, 54), Color(0, 0, 0, 0.55))
	ci.draw_rect(Rect2(bc.x - bw / 2.0, bc.y - 24, bw, 48), vari)
	# Silmä: valkoinen manteli, iiris ja pupilli; luomi peittää sen, kun konstaapeli ei katso.
	var ec := Vector2(bc.x - bw / 2.0 + 44.0, bc.y)
	var pts := PackedVector2Array()
	for i in 17:
		var ang := PI * i / 16.0
		pts.append(ec + Vector2(-cos(ang) * 26.0, -sin(ang) * 15.0 * auki))
	for i in 17:
		var ang := PI * i / 16.0
		pts.append(ec + Vector2(cos(ang) * 26.0, sin(ang) * 15.0 * auki))
	ci.draw_colored_polygon(pts, Color(0.97, 0.97, 0.94))
	if auki > 0.3:
		ci.draw_circle(ec, 10.0 * minf(1.0, auki + 0.2), Color(0.25, 0.4, 0.6))
		ci.draw_circle(ec, 4.5, Color(0.05, 0.05, 0.06))
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(0.05, 0.05, 0.06), 2.5)
	ci.draw_string(f, Vector2(bc.x - bw / 2.0 + 84.0, bc.y + 9.0), teksti, HORIZONTAL_ALIGNMENT_LEFT, bw - 92.0, 24, white)
	# Eteneminen: kolme osaa.
	var osat := [clampf(float(o.s) / HIIVI_M, 0.0, 1.0), 1.0 if o.vaihe in ["nosto", "voitto"] or (o.vaihe == "kiinni" and not o.kiinni_maassa) else
		(clampf(float(o.lt) / LOIKKA_T, 0.0, 1.0) if o.vaihe == "loikka" else 0.0), float(o.u)]
	var nimet := ["HIIVI", "JALUSTALLE", "TÖTSÄ PÄÄHÄN"]
	var lev := [170.0, 110.0, 220.0]
	var x := s.x / 2.0 - 260.0
	var y := s.y - m - 104.0
	for i in 3:
		var w: float = lev[i]
		ci.draw_rect(Rect2(x - 3, y - 3, w + 6, 26), Color(0, 0, 0, 0.55))
		ci.draw_rect(Rect2(x, y, w, 20), Color(0.2, 0.2, 0.22, 0.9))
		ci.draw_rect(Rect2(x, y, w * float(osat[i]), 20), Color(1.0, 0.5, 0.1, 0.95) if float(osat[i]) < 1.0 else Color(0.25, 0.65, 0.25, 0.95))
		ci.draw_string(f, Vector2(x, y - 8.0), nimet[i], HORIZONTAL_ALIGNMENT_CENTER, w, 14, white)
		x += w + 10.0
	var jaljella := int(ceil(AIKA - float(o.t)))
	if jaljella <= 15 and o.vaihe in ["hiivi", "loikka", "nosto"]:
		ci.draw_string(f, Vector2(s.x - m - 260, m + 112), "NAUHAA %d s" % jaljella, HORIZONTAL_ALIGNMENT_RIGHT, 240, 22, Color(1, 0.5, 0.4))


# --- Testi: --scene=temput_patsas ----------------------------------------------------------------------------------------

var _botti := ""  # "" = ei paina, "aina" = näppäin pohjassa koko ajan, "botti" = vain kun konstaapeli kävelee


## Testin pelaaja: pitää näppäintä pohjassa vain, kun konstaapeli kävelee (päästää irti varoituksesta).
func _botti_tick() -> void:
	var o: Dictionary = t._otto
	if _botti == "" or o.is_empty() or not o.has("cop") or float(o.t) < 0.0:
		Input.action_release("jump")
		return
	if _botti == "aina" or (o.cop as Dictionary).tila == "kavely":
		Input.action_press("jump")
	else:
		Input.action_release("jump")


func _lapi(Asento: GDScript, ch: Node3D, nimi: String, vain := []) -> void:
	var n: int = Asento.solids(ch, t.game.kajaani, 2.0, vain)
	print("PATSAS läpimenot %s: %d" % [nimi, n])
	if n > 0:
		t._vika("patsas: läpimenoja (%s) %d" % [nimi, n])


## Koko nosto 5 %:n välein samassa ruudussa: konstaapeli voi pysäyttää noston mihin kohtaan tahansa.
func _nosto_lapi(Asento: GDScript, o: Dictionary) -> void:
	var u0: float = o.u
	var n0: float = o.nojaus
	for i in 21:
		o.u = i * 0.05
		o.nojaus = float(o.nojaus_max) * smoothstep(0.3, 0.7, float(o.u))
		_hahmo_paikalleen(o)
		_hahmo_paikalleen(o)  # olkapää seuraa kättä: toinen kierros laskee otteen asettuneesta asennosta
		_lapi(Asento, o.hyppaaja, "nosto %d %%" % (i * 5), [o.totsa, _p.pat])
	o.u = u0
	o.nojaus = n0
	_hahmo_paikalleen(o)


func testi() -> void:
	var gw: Object = t._gw()
	var game: Node = t.game
	gw.kamera = true
	gw.asennettu = true
	t.kasetti_vaala = true
	t.tehdyt = {"t1": game.day}
	t.askel = 2
	game.hatut_omat = ["rambo"]
	game._set_hat("rambo")
	game.money = 100.0
	game._ensure_kajaani()
	game.kajaani.ensure_built()
	game._enter_kajaani()
	await t._tf(40)
	t._eristys()
	var k: Node3D = game.kajaani
	if t._k.is_empty() or gw._k.is_empty():
		t._vika("Kajaanin osaa ei rakennettu")
		return
	var p := paikka()
	if p.is_empty():
		t._vika("Lönnrotin patsasta ei löytynyt")
		return
	var pat: Node3D = p.pat
	var X: Transform3D = pat.global_transform
	# Valinta: vasta Kimmon kopion jälkeen, ei vaadi sankkorallia.
	var ennen: Dictionary = t._valinta("videokimmo", "temput_t8")
	t.kimmo_kopio = true
	var jalkeen: Dictionary = t._valinta("videokimmo", "temput_t8")
	print("PATSAS valinta ennen kopiota %s, kopion jälkeen %s (enabled %s)" % [not ennen.is_empty(), not jalkeen.is_empty(), jalkeen.get("enabled")])
	if not ennen.is_empty() or not jalkeen.get("enabled", false):
		t._vika("patsas: valinta väärin (ennen kopiota näkyy tai kopion jälkeen ei auki)")
	var kimmo: Node3D = gw._k.kimmo
	var kf := -kimmo.global_basis.z
	k.walker.position = kimmo.position + Vector3(kf.x, 0, kf.z) * 1.6 + Vector3(0, 0.3, 0)
	await t._tf(6)
	game._talk_open("videokimmo", kimmo)
	await t._tf(3)
	game._talk_choose("temput_t8")
	await t._tf(3)
	if t.sovittu != "t8":
		t._vika("patsas: temppua ei sovittu")
		return
	# Patsaalle: kävelijä patsaan eteen sivuun.
	k.walker.position = k.to_local(X * Vector3(-2.5, 0.4, 4.0))
	k.walker.rotation.y = B.yaw_to(X.basis * Vector3(0.5, 0, -1))
	await t._tf(30)
	print("PATSAS vihje '%s', katu '%s'" % [game._hint.text, k.street_name(pat.global_position)])
	if not game._hint.text.contains("Patsaan hatutus"):
		t._vika("patsas: REC-vihje puuttuu patsaalla")
	await t._kuva("_00_patsaalla")
	await t._lahikuva("_01_paikka_ylhaalta", X * Vector3(0.01, 26.0, 0.0), X * Vector3(0, 0, 0), 50.0)
	await t._lahikuva("_02_paikka_edesta", X * Vector3(0, 3.0, 12.0), X * Vector3(0, 1.0, 0), 55.0)
	await t._lahikuva("_03_paikka_takaa", X * Vector3(0, 3.0, -13.0), X * Vector3(0, 1.0, 0), 55.0)
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	game.get_tree().process_frame.connect(_botti_tick)
	var w: Node3D = k.walker
	var kokeet := ["kiinni", "kiinni_jalustalla", "onnistuu"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--koe="):  # vain nämä kokeet, esim. --koe=onnistuu
			kokeet = Array(arg.substr(6).split(","))
	for koe: String in kokeet:
		_botti = ""
		t._aloita("t8")
		await t._tf(8)
		if not t.kuvaamassa():
			t._vika("patsaan hatutus ei alkanut (%s)" % koe)
			break
		var o: Dictionary = t._otto
		var hy: Node3D = o.hyppaaja
		var cop: Node3D = (o.cop as Dictionary).node
		var sx: float = p.sx
		viime_rako = 0.0
		if koe == "kiinni":
			var ku: Node3D = o.kuvaaja
			await t._kuva("_04_rec")
			await t._lahikuva("_05_totsa_lahelta", hy.global_transform * Vector3(0.7, 1.3, -1.1), hy.global_transform * Vector3(0, 1.05, -0.3), 35.0)
			await t._kolme("_06_kantaja", hy, 1.0, 2.4)
			_lapi(Asento, hy, "kantaja alussa")
			_lapi(Asento, ku, "Kimmo")
			_lapi(Asento, cop, "konstaapeli")
			await t._kuvaaja_mittaa(ku, k, "Kimmo")
			await t._lahikuva("_07_kimmo", X * Vector3(-sx * KIMMO_PAIKKA.x + 1.6 * sx, 1.7, KIMMO_PAIKKA.y - 2.0), ku.global_position + Vector3(0, 1.3, 0), 40.0)
			o.t = -0.5
		elif koe == "kiinni_jalustalla":
			o.t = -0.2
		else:
			o.t = -0.2
		# Kokeet: "kiinni" pitää näppäintä koko ajan (konstaapelin ensimmäinen katse näkee hiipimisen); "kiinni_jalustalla"
		# pelaa botilla jalustalle ja nostaa sitten katseesta välittämättä; "onnistuu" pelaa botilla loppuun.
		_botti = "aina" if koe == "kiinni" else "botti"
		var n := 0
		var kuvat := {}
		var katseita := 0
		var viime_tila := ""
		var liike_katseessa := 0.0
		var seis := Vector3.INF
		while t.kuvaamassa() and n < 9000:
			o = t._otto
			var c: Dictionary = o.cop
			var vaihe: String = o.vaihe
			if c.tila != viime_tila:
				if c.tila == "katse":
					katseita += 1
					seis = hy.global_position
				viime_tila = c.tila
			if c.tila == "katse" and koe == "onnistuu" and seis != Vector3.INF:
				liike_katseessa = maxf(liike_katseessa, hy.global_position.distance_to(seis))
			if koe == "kiinni" and not kuvat.has("hiivi") and float(o.s) > 0.9:
				kuvat["hiivi"] = 1
				await t._kuva("_08_hiipii")
				_lapi(Asento, hy, "hiipii")
			if koe == "kiinni" and not kuvat.has("varoitus") and c.tila == "varoitus" and float(c.vt) > 0.3:
				kuvat["varoitus"] = 1
				await t._kuva("_09_varoitus")
			if vaihe == "kiinni" and not kuvat.has("kiinni") and float(o.lt) > 0.5:
				kuvat["kiinni"] = 1
				await t._kuva("_10_kiinni" if koe == "kiinni" else "_13_kiinni_jalustalla")
				if koe == "kiinni":
					await t._lahikuva("_11_konstaapeli_huutaa", cop.global_position + (hy.global_position - cop.global_position).normalized() * 3.0 + Vector3(0, 1.6, 0),
						cop.global_position + Vector3(0, 1.5, 0), 40.0)
				else:
					_lapi(Asento, hy, "kiinni jalustalla")
			if koe == "kiinni_jalustalla" and vaihe == "nosto" and float(o.u) > 0.2:
				_botti = "aina"  # tästä eteenpäin katseesta välittämättä
				if c.tila == "kavely":
					c.seur = minf(float(c.seur), 0.3)  # katse tulee varmasti ennen kuin nosto ehtii loppuun
			if koe == "onnistuu" and not kuvat.has("katse") and c.tila == "katse" and float(c.kt) < 0.6 and vaihe == "hiivi":
				kuvat["katse"] = 1
				await t._kuva("_14_jahmettyy_katseessa")
			if koe == "onnistuu" and not kuvat.has("loikka") and vaihe == "loikka" and float(o.lt) > LOIKKA_T * 0.5:
				kuvat["loikka"] = 1
				await t._kuva("_15_loikka")
			if koe == "onnistuu" and not kuvat.has("jalustalla") and vaihe == "nosto" and float(o.u) > 0.03:
				kuvat["jalustalla"] = 1
				_botti = ""  # kuvien ajaksi näppäin ylös: asento pysyy samana kuvissa ja tarkistuksessa
				await t._tf(2)
				await t._kuva("_16_jalustalla")
				await t._lahikuva("_17_jalustalla_edesta", X * Vector3(sx * 0.3, 1.7, 3.6), X * Vector3(sx * 0.3, 1.35, 0), 40.0)
				await t._lahikuva("_18_jalustalla_sivulta", X * Vector3(sx * 4.0, 1.7, 0.2), X * Vector3(0, 1.35, 0.1), 40.0)
				await t._lahikuva("_19_jalustalla_ylhaalta", X * Vector3(sx * 0.3, 5.2, 0.15), X * Vector3(sx * 0.3, 0.5, 0.1), 40.0)
				await t._lahikuva("_20_jalat", X * Vector3(sx * 1.4, 1.0, 1.9), X * Vector3(sx * float(p.xs), 0.6, float(p.zs)), 30.0)
				_lapi(Asento, hy, "jalustalla, tötsä kannossa")
				_nosto_lapi(Asento, o)
				_botti = "botti"
			for raja: Array in [[0.4, "ylhaalla"], [0.75, "paan_ylla"]]:
				if koe == "onnistuu" and not kuvat.has(raja[1]) and vaihe == "nosto" and float(o.u) >= float(raja[0]):
					kuvat[raja[1]] = 1
					_botti = ""
					await t._tf(2)
					await t._kuva("_21_nosto_%s" % raja[1])
					await t._lahikuva("_22_nosto_%s_edesta" % raja[1], X * Vector3(sx * 0.3, 1.9, 3.2), X * Vector3(sx * 0.3, 1.6, 0), 40.0)
					await t._lahikuva("_23_nosto_%s_takaa" % raja[1], X * Vector3(sx * 0.3, 2.0, -3.2), X * Vector3(sx * 0.3, 1.6, 0), 40.0)
					_lapi(Asento, hy, "nosto %s" % raja[1])
					_botti = "botti"
					print("PATSAS nosto %s: nojaus %.2f rad, ranteen rako tähän asti %.3f m" % [raja[1], float(o.nojaus), viime_rako])
			if koe == "onnistuu" and not kuvat.has("paassa") and vaihe == "nosto" and float(o.u) > 0.97:
				kuvat["paassa"] = 1
				_botti = ""
				await t._tf(2)
				await t._kuva("_24_totsa_paassa")
				await t._lahikuva("_25_paassa_edesta", X * Vector3(sx * 0.25, 1.9, 2.6), X * Vector3(sx * 0.2, 1.6, 0), 40.0)
				await t._lahikuva("_26_paassa_sivulta", X * Vector3(-sx * 2.6, 1.9, 0.3), X * Vector3(0, 1.6, 0.15), 40.0)
				await t._lahikuva("_27_paassa_takaa", X * Vector3(sx * 0.2, 2.1, -2.6), X * Vector3(sx * 0.2, 1.6, 0), 40.0)
				_lapi(Asento, hy, "tötsä päässä, käsi tötsässä")
				_botti = "botti"
			if koe == "onnistuu" and not kuvat.has("voitto") and vaihe == "voitto" and float(o.lt) > 0.9:
				kuvat["voitto"] = 1
				_lapi(Asento, hy, "voitto, käsi irti")  # ensin tarkistus: voitto kestää vain VOITTO_T, sitten alkaa toisto
				await t._kuva("_28_voitto")
				if t.kuvaamassa():
					await t._lahikuva("_29_voitto_edesta", X * Vector3(sx * 0.3, 1.8, 3.4), X * Vector3(sx * 0.3, 1.4, 0), 40.0)
			await t._tf(1)
			n += 1
		_botti = ""
		print("PATSAS %s: katseita %d, kuvat %s, ranteen suurin rako %.3f m, katsomassa %s, viesti '%s'" % [koe, katseita, kuvat.keys(), viime_rako,
			gw.katsomassa(), game._msg.text.left(90)])
		if koe != "onnistuu":
			if not game._msg.text.contains("Konstaapeli näki") or not kuvat.has("kiinni"):
				t._vika("patsas: liike katseen aikana ei jäänyt kiinni (%s)" % koe)
			if t.sovittu != "t8" or not w.visible or w.get("controls_enabled") != true:
				t._vika("patsas: kiinnijäännin jälkeen sovittu tai pelaaja ei palannut (%s)" % koe)
			if koe == "kiinni_jalustalla" and not game._msg.text.contains("jalustalla"):
				t._vika("patsas: jalustalla kiinni jäämisen viesti puuttuu")
			await t._tf(20)
		else:
			if viime_rako > 0.04:
				t._vika("patsas: käsi ei yllä tötsän kylkeen (rako %.3f m)" % viime_rako)
			if liike_katseessa > 0.02:
				t._vika("patsas: hahmo liikkui katseen aikana, vaikka näppäin oli ylhäällä (%.3f m)" % liike_katseessa)
			if not gw.katsomassa() or kuvat.size() < 7:
				t._vika("patsas: botin otto ei onnistunut (kuvat %s)" % [kuvat.keys()])
	_botti = ""
	game.get_tree().process_frame.disconnect(_botti_tick)
	Input.action_release("jump")
	if not gw.katsomassa():
		return
	var nay: Array = gw._toisto.nayttelijat
	var hy2: Node3D = _toisto.get("hy")
	var irti: float = _toisto.get("irti_t", 5.0)
	print("PATSAS toiston näyttelijöitä %d, tötsä päähän nauhan kohdassa %.1f s" % [nay.size(), irti])
	if nay.size() < 3:
		t._vika("patsas: tötsä tai konstaapeli puuttuu toistosta")
	await t._testi_toisto("_30_t8", func() -> Vector3: return hy2.global_position + Vector3(0, 1.6, 0) if is_instance_valid(hy2) else Vector3.ZERO,
		maxf(irti - 0.6, 1.0))
	var totsa: Node3D = p.get("totsa")
	var paassa := totsa != null and is_instance_valid(totsa)
	var ero := 9.0
	if paassa:
		ero = (X.affine_inverse() * totsa.global_position).distance_to(Vector3((p.akseli as Vector2).x, float(p.pohja_y), (p.akseli as Vector2).y))
	print("PATSAS: tehdyt %s, kasetti Kajaani %s, pelaaja näkyy %s, tötsä päässä %s (ero %.3f m), viesti '%s'" % [t.tehdyt.keys(), t.kasetti_kajaani,
		w.visible, paassa, ero, game._msg.text.left(160)])
	if not t.tehdyt.has("t8") or not t.kasetti_kajaani or not w.visible or w.get("controls_enabled") != true:
		t._vika("patsas: palkinto tai pelaajan paluu puuttuu")
	if not paassa or ero > 0.01:
		t._vika("patsas: tötsä ei jäänyt patsaan päähän")
	if not game._msg.text.contains("Rambo"):
		t._vika("patsas: Rambo-peruukin lisärepliikki puuttuu")
	await t._lahikuva("_31_jalkeen_patsas", X * Vector3(1.6, 1.9, 3.4), X * Vector3(0, 1.3, 0), 40.0)
	# Leviämisen porras 4: Kimmo kertoo Kainuun Sanomien toimittajasta, maine +1 kerran; torin mummoilla uudet repliikit.
	var maine0: float = game.maine
	var rivi: String = game._talk_hello("videokimmo")
	var maine1: float = game.maine
	var rivi2: String = game._talk_hello("videokimmo")
	print("PATSAS porras 4: Kimmo '%s', lehti %s, maine %.0f -> %.0f -> %.0f, toinen tervehdys sama %s" % [rivi.left(60), t.lehti, maine0, maine1,
		game.maine, rivi2 == KIMMO_LEHTI])
	if rivi != KIMMO_LEHTI or not t.lehti or absf(maine1 - maine0 - 1.0) > 0.01 or absf(game.maine - maine1) > 0.01 or rivi2 == KIMMO_LEHTI:
		t._vika("patsas: porras 4 (lehti) ei toimi: repliikki, maine +1 kerran tai toisto")
	var muijat: Array = t._k.muijat
	k.walker.position = (muijat[0] as Node3D).position + Vector3(2.5, 0.3, 1.5)
	var kuplat: Array = ["", ""]
	var tk := 0.0
	while tk < 9.0:
		await t._tf(1)
		tk += game.get_process_delta_time()
		for i in muijat.size():
			var kt: String = (muijat[i].get_meta("kupla") as Label3D).text
			if kt != "" and kuplat[i] == "":
				kuplat[i] = kt
		if kuplat[0] != "" and kuplat[1] != "":
			break
	print("PATSAS torin mummot portaalla 4: %s" % [kuplat])
	for i in 2:
		if kuplat[i] != "" and not (MUIJA_LEHTI[i] as Array).has(kuplat[i]):
			t._vika("patsas: torin mummon repliikki ei ole portaan 4 repliikki ('%s')" % kuplat[i])
	if kuplat[0] == "" and kuplat[1] == "":
		t._vika("patsas: torin mummot eivät reagoineet portaalla 4")
	var cfg := ConfigFile.new()
	t.save_to(cfg)
	t._nollaa()
	var nollattu: bool = not t.lehti
	t.load_from(cfg)
	print("PATSAS tallennus: nollattu %s, lehti %s, tehdyt %s, kasetti %s" % [nollattu, t.lehti, t.tehdyt.keys(), t.kasetti_kajaani])
	if not nollattu or not t.lehti or not t.tehdyt.has("t8") or not t.kasetti_kajaani:
		t._vika("patsas: tallennus ei säilynyt (porras 4)")
