extends RefCounted
## Parta ja viikset MPFB-hahmoille (look.beard, look.parta = tyyli; docs/ilmeet.md). Kaksi osaa samassa verkossa:
## - pohja: kasvojen ihosta kopioitu umpinainen muoto, joka on nostettu irti karvan pituuden verran ja ohenee reunoilla ihoon.
##   Ihoa ei näy karvojen läpi, ja parran ääriviiva on oikean muotoinen (leuassa pisin, poskella ohut).
## - suortuvat: satoja kapenevia nauhoja, jotka kasvavat pohjan pinnasta kasvusuuntaan (poski alas, viikset keskeltä sivuille,
##   leuka alas ja eteen) ja taipuvat painovoiman mukaan. Varjostin (mpfb_parta.gdshader) piirtää nauhaan karvat.
## Paikat mitataan kasvojen verkosta (_mitat): huulet ja korvat ovat omia pintojaan, joten suupielet, huulten reunat ja korvan
## etureuna ovat tarkkoja. (Vanha parta arvioi suun leuan kärjestä 17 mm liian ylös, ja viikset kasvoivat nenänpäästä.)
## Jokaisella pisteellä on ihossa juuri, jonka luupainot ja ilmeiden muotoavaimet se saa (ilmeet.gd _parran_verkko): parta
## seuraa leukaa, suuta ja poskia.

const Lukko := preload("res://scripts/lukko.gd")

## Tyylit: karvan pituus (m) poskella, leuassa ja viiksissä; karvoja = suortuvien määrä, lev = suortuvan leveys (m), osia = suortuvan osat,
## alue: "koko" (poskiparta, leuka ja viikset), "pukki" (leuka ja viikset suupielistä yhdistettynä), "leuka", "viikset" ja
## "hammasharja" (Chaplinin viikset: kapea tiheä harja nenän alla, karvat suoraan alas eivätkä huulen päällä).
const TYYLIT := {
	"sanki": {"alue": "koko", "poski": 0.0, "leuka": 0.0, "viikset": 0.0, "karvoja": 0, "lev": 0.0, "osia": 3},  # parin päivän sänki: väri ihossa
	"lyhyt": {"alue": "koko", "poski": 0.006, "leuka": 0.012, "viikset": 0.007, "karvoja": 1800, "lev": 0.0015, "osia": 3},
	"taysi": {"alue": "koko", "poski": 0.012, "leuka": 0.032, "viikset": 0.012, "karvoja": 1700, "lev": 0.0019, "osia": 3},
	"pitka": {"alue": "koko", "poski": 0.017, "leuka": 0.095, "viikset": 0.017, "karvoja": 1700, "lev": 0.0023, "osia": 4},
	"pukinparta": {"alue": "pukki", "poski": 0.006, "leuka": 0.016, "viikset": 0.007, "karvoja": 800, "lev": 0.0014, "osia": 3},
	"leukaparta": {"alue": "leuka", "poski": 0.006, "leuka": 0.016, "viikset": 0.007, "karvoja": 700, "lev": 0.0014, "osia": 3},  # pukinparta ilman viiksiä
	"viikset": {"alue": "viikset", "poski": 0.0, "leuka": 0.0, "viikset": 0.012, "karvoja": 420, "lev": 0.0016, "osia": 3},
	"mursu": {"alue": "viikset", "poski": 0.0, "leuka": 0.0, "viikset": 0.022, "karvoja": 560, "lev": 0.0020, "osia": 4},
	"tuuhea mursu": {"alue": "viikset", "poski": 0.0, "leuka": 0.0, "viikset": 0.031, "karvoja": 980, "lev": 0.0021, "osia": 5},  # ylähuuli peitossa (Joni)
	"chaplin": {"alue": "hammasharja", "poski": 0.0, "leuka": 0.0, "viikset": 0.010, "karvoja": 360, "lev": 0.0012, "osia": 3},
}
const POHJA := 0.45  # pohjan korkeus karvan pituudesta
const POHJA_MAX := 0.017  # pohja enintään (m): pitkän parran pää on pelkkiä suortuvia, ei levyä

static var _verkot := {}  # tyyppi/tyyli -> ArrayMesh (null = kasvoja ei tunnistettu)


## Hahmon parran tyyli look-arvoista ("" = ei partaa). look.parta = tyyli; pelkkä look.beard saa lyhyen tai täyden parran
## ulkonäön mukaan (aina saman samalle hahmolle). Pelaajalla on pukinparta.
static func tyyli(look: Dictionary) -> String:
	if look.has("parta"):
		return String(look.parta)
	if look.get("player", false):
		return "pukinparta"
	if look.get("chaplin", false):
		return "chaplin"
	if look.get("beard", false):
		return "taysi" if hash([look.get("height", 1.8), look.get("hair_color", Color.BLACK), look.get("belly", 0.0)]) % 2 == 0 else "lyhyt"
	return ""


## Parran väri: look.parta_vari tai hiusten väri. Pelaajan pukinparta on vaaleaa tukkaa hieman tummempi.
static func vari(look: Dictionary, tukka: Color) -> Color:
	return look.get("parta_vari", tukka.darkened(0.22) if look.get("player", false) else tukka)


## Parta tai viikset valmiille hahmolle (valeasun tekoviikset, naamiaisasu). Palauttaa solmun (poisto queue_free) tai null, jos
## hahmolla ei ole MPFB-kasvoja.
static func hahmolle(c: Node3D, t: String, v: Color) -> MeshInstance3D:
	var kind := String(c.get("_mpfb_kind")) if c.get("_mpfb_kind") != null else ""
	if kind == "":
		return null
	var silmat: MeshInstance3D = null
	for n in c.skeleton.get_children():
		if n is MeshInstance3D and String(n.name).ends_with("low-poly"):
			silmat = n
	var mi := lisaa(c.skeleton, c.body_mi, silmat, kind, v, t)
	if mi != null and c.get("ilmeet") != null:
		c.ilmeet.uudet_osat()  # viikset seuraavat huulta
	return mi


## Lisää parran luurankoon. Palauttaa solmun tai null, jos kasvoja ei tunnistettu.
static func lisaa(sk: Skeleton3D, body: MeshInstance3D, silmat: MeshInstance3D, kind: String, v: Color, t := "taysi") -> MeshInstance3D:
	if not TYYLIT.has(t):
		push_warning("Tuntematon parta: %s" % t)
		t = "taysi"
	var avain := kind + "/" + t
	if not Lukko.on(_verkot, avain):
		Lukko.aseta(_verkot, avain, _tee(body.mesh as ArrayMesh, silmat, t))
	var me: ArrayMesh = Lukko.hae(_verkot, avain)
	if me == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "Parta"  # toinen samalla hahmolla (valeasu) on Parta2 (add_child readable): ilmeet.gd tunnistaa alun "Parta"
	mi.set_meta("tyyli", t)
	mi.set_meta("vari", v)
	mi.mesh = me
	mi.skin = body.skin
	mi.transform = body.transform
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/mpfb_sanki.gdshader" if t == "sanki" else "res://shaders/mpfb_parta.gdshader")
	sm.set_shader_parameter("color", v)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # ohuet suortuvat varjostaisivat ihoa laikuiksi
	sk.add_child(mi, true)
	mi.skeleton = mi.get_path_to(sk)
	return mi


## Kasvojen mitat verkosta (mallin mitat, kasvot +Z): huulten reunat 2 mm:n välein keskeltä suupieleen, suupieli, nenän alus,
## leuan kärki ja alapinta, korvan etureuna ja korvannipukka. Tyhjä, jos verkko ei ole MPFB-kasvot.
static func _mitat(m: ArrayMesh, silmat: MeshInstance3D) -> Dictionary:
	var huulet := PackedVector3Array()
	var korvat := PackedVector3Array()
	for s in m.get_surface_count():
		var mat := m.surface_get_material(s)
		var nimi := mat.resource_name if mat != null else ""
		if nimi.ends_with("lips"):
			huulet = m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		elif nimi.ends_with("ears"):
			korvat = m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
	if huulet.is_empty() or korvat.is_empty():
		return {}
	var d := {"ye": silmat.mesh.get_aabb().get_center().y}
	var pieli := Vector3.ZERO
	for p in huulet:
		if p.x > pieli.x:
			pieli = p
	var yla := PackedFloat32Array()
	var ala := PackedFloat32Array()
	yla.resize(20)
	ala.resize(20)
	yla.fill(-INF)
	ala.fill(INF)
	for p in huulet:
		if p.z > pieli.z - 0.004:  # huulten ulkopinta, ei suun sisään kääntyvä reuna
			var k := int(absf(p.x) / 0.002)
			if k < 20:
				yla[k] = maxf(yla[k], p.y)
				ala[k] = minf(ala[k], p.y)
	for k in 20:
		if yla[k] == -INF:
			yla[k] = pieli.y if k * 0.002 > pieli.x - 0.003 or k == 0 else yla[k - 1]
			ala[k] = pieli.y if k * 0.002 > pieli.x - 0.003 or k == 0 else ala[k - 1]
	d.merge({"pieli": pieli, "yla": yla, "ala": ala, "huuli_yla": yla[0], "huuli_ala": ala[0]})
	var kb := AABB(korvat[0], Vector3.ZERO)
	for p in korvat:
		kb = kb.expand(p)
	d["korva_z"] = kb.end.z  # etureuna
	d["korva_ala"] = kb.position.y
	d["korva_kesk"] = kb.get_center().y
	return d


## Ihon ulkopinnan pisteet: leuan kärjestä kolmioita pitkin saavutettavat (suun sisäpinta on erillinen, huulet välissä).
static func _ulkopinta(v: PackedVector3Array, ix: PackedInt32Array, alku: int, ylaraja: float, alaraja: float) -> PackedByteArray:
	var sama := {}
	var ryhma := PackedInt32Array()
	ryhma.resize(v.size())
	for i in v.size():
		var a := Vector3i((v[i] * 50000.0).round())
		if not sama.has(a):
			sama[a] = sama.size()
		ryhma[i] = sama[a]
	var naapurit := {}
	for t in range(0, ix.size(), 3):
		var y := v[ix[t]].y
		if y > ylaraja or y < alaraja:
			continue
		var g := [ryhma[ix[t]], ryhma[ix[t + 1]], ryhma[ix[t + 2]]]
		for k in 3:
			if not naapurit.has(g[k]):
				naapurit[g[k]] = []
			naapurit[g[k]].append(g[(k + 1) % 3])
			naapurit[g[k]].append(g[(k + 2) % 3])
	var kayty := {ryhma[alku]: true}
	var jono := [ryhma[alku]]
	while not jono.is_empty():
		for q: int in naapurit.get(jono.pop_back(), []):
			if not kayty.has(q):
				kayty[q] = true
				jono.append(q)
	var out := PackedByteArray()
	out.resize(v.size())
	for i in v.size():
		out[i] = 1 if kayty.has(ryhma[i]) else 0
	return out


static func _tee(iho: ArrayMesh, silmat: MeshInstance3D, tyyli: String) -> ArrayMesh:
	if iho == null or silmat == null or silmat.mesh == null:
		return null
	var t: Dictionary = TYYLIT[tyyli]
	var d := _mitat(iho, silmat)
	if d.is_empty():
		return null
	var arr := iho.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var per := bo.size() / v.size()
	# Keskiviiva: leuan kärki (etummainen kohta alahuulen alla), leuan alapinta ja nenän alus.
	var karki := -1
	for i in v.size():
		if absf(v[i].x) < 0.003 and v[i].y < d.huuli_ala - 0.005 and v[i].y > d.huuli_ala - 0.035 and (karki < 0 or v[i].z > v[karki].z):
			karki = i
	if karki < 0:
		return null
	var ulko := _ulkopinta(v, ix, karki, d.ye, v[karki].y - 0.09)
	var leuka_y := v[karki].y - 0.03
	var nena := -INF
	var alapinta := -INF
	for i in v.size():
		if ulko[i] == 1 and absf(v[i].x) < 0.003:
			if v[i].y < v[karki].y and n[i].y < -0.9:
				alapinta = maxf(alapinta, v[i].y)
			if v[i].y > d.huuli_yla + 0.004 and v[i].y < d.ye - 0.02 and n[i].y > -0.5 and n[i].z > 0.5 and v[i].z < v[karki].z + 0.0085:
				nena = maxf(nena, v[i].y)
	d["karki"] = v[karki]
	d["suora"] = t.alue == "hammasharja"
	d["huuli_raja"] = -INF  # ylähuulen korkein reuna viiksien kohdalla
	for k in 8:
		d["huuli_raja"] = maxf(d.huuli_raja, d.yla[k] - 0.0005)
	d["leuka_y"] = alapinta if alapinta > -10.0 else leuka_y
	d["nena"] = nena if nena > -10.0 and nena < d.huuli_yla + 0.02 else d.huuli_yla + 0.011

	# Peitto, pituus ja kasvusuunta ihon pisteissä.
	var peitto := PackedFloat32Array()
	peitto.resize(v.size())
	for i in v.size():
		if ulko[i] == 1 and v[i].y < d.ye and v[i].y > d.leuka_y - 0.05 and v[i].z > d.korva_z - 0.06:
			peitto[i] = _peitto(v[i], n[i], d, t.alue)
	var kaytossa := {}
	var kolmiot := PackedInt32Array()
	for k in range(0, ix.size(), 3):
		if peitto[ix[k]] + peitto[ix[k + 1]] + peitto[ix[k + 2]] > 0.02:
			kolmiot.append_array([ix[k], ix[k + 1], ix[k + 2]])
			for j in 3:
				kaytossa[ix[k + j]] = -1
	if kolmiot.is_empty():
		return null
	var pit := {}
	var pinta := {}  # pohjan pinta ihon pisteen kohdalla
	for i: int in kaytossa:
		pit[i] = _pituus(v[i], n[i], d, t)
		var m := peitto[i]
		var L: float = pit[i] * sqrt(m)
		pinta[i] = _kayra(v[i], n[i], _suunta(v[i], n[i], d, pit[i]), L, minf(POHJA, POHJA_MAX / maxf(L, 0.001))) + n[i] * lerpf(-0.0004, 0.0006, clampf(m * 3.0, 0.0, 1.0))

	var o := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "b": PackedInt32Array(), "w": PackedFloat32Array(),
		"u": PackedVector2Array(), "i": PackedInt32Array(), "juuri": PackedInt32Array(), "iho": PackedVector3Array(), "iho_w": PackedVector3Array()}
	# --- Pohja
	for i: int in kaytossa:
		kaytossa[i] = o.v.size()
		o.juuri.append(o.iho_w.size())
		o.iho.append_array([v[i], v[i], v[i]])
		o.iho_w.append(Vector3(1, 0, 0))
		o.v.append(pinta[i])
		o.n.append(Vector3.ZERO)
		o.c.append(Color(0.0, 0.5, peitto[i], 0.0))
		o.u.append(Vector2(atan2(v[i].x, v[i].z - 0.03) * 0.11, v[i].y))
		for k in per:
			o.b.append(bo[i * per + k])
			o.w.append(we[i * per + k])
	for q in kolmiot:
		o.i.append(kaytossa[q])
	# Normaalit pohjan omasta muodosta: iho-normaalit valaisisivat pitkän parran väärin.
	var summat := {}
	for k in range(0, o.i.size(), 3):
		var fn: Vector3 = (o.v[o.i[k + 2]] - o.v[o.i[k]]).cross(o.v[o.i[k + 1]] - o.v[o.i[k]])
		for j in 3:
			var a := Vector3i((v[kolmiot[k + j]] * 50000.0).round())
			summat[a] = summat.get(a, Vector3.ZERO) + fn
	for i: int in kaytossa:
		var nn: Vector3 = summat[Vector3i((v[i] * 50000.0).round())]
		if nn.dot(n[i]) < 0.0 and nn.normalized().dot(n[i]) < -0.5:
			nn = -nn
		o.n[kaytossa[i]] = (nn.normalized() * 0.8 + n[i] * 0.2).normalized()

	# --- Suortuvat: juuret pinta-alan ja peiton mukaan tasavälein, järjestys satunnainen (kaukana piirretään vain alku).
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(tyyli)
	var kert := PackedFloat32Array()
	var summa := 0.0
	for k in range(0, kolmiot.size(), 3):
		var a := kolmiot[k]
		var b := kolmiot[k + 1]
		var c := kolmiot[k + 2]
		var m := (peitto[a] + peitto[b] + peitto[c]) / 3.0
		var L: float = (pit[a] + pit[b] + pit[c]) / 3.0
		summa += (v[b] - v[a]).cross(v[c] - v[a]).length() * m * clampf(0.014 / maxf(L, 0.001), 0.7, 1.5)
		kert.append(summa)
	var juuret := []
	var kt := 0
	for k in int(t.karvoja):
		var r := (k + rng.randf()) / float(t.karvoja) * summa
		while kt < kert.size() - 1 and kert[kt] < r:
			kt += 1
		var r1 := sqrt(rng.randf())
		var r2 := rng.randf()
		juuret.append([kt, Vector3(1.0 - r1, r1 * (1.0 - r2), r1 * r2)])
	for k in range(juuret.size() - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var x: Array = juuret[k]
		juuret[k] = juuret[j]
		juuret[j] = x
	var pohjan := o.i.size() as int
	for e: Array in juuret:
		_suortuva(o, e, kolmiot, v, n, peitto, pit, pinta, bo, we, per, d, t, rng)

	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = o.v
	a[Mesh.ARRAY_NORMAL] = o.n
	a[Mesh.ARRAY_COLOR] = o.c
	a[Mesh.ARRAY_TEX_UV] = o.u
	a[Mesh.ARRAY_BONES] = o.b
	a[Mesh.ARRAY_WEIGHTS] = o.w
	a[Mesh.ARRAY_INDEX] = o.i
	var ik: PackedInt32Array = o.i
	var yhden := (int(t.osia) * 2 - 1) * 3
	var lods := {
		0.0035: ik.slice(0, pohjan + yhden * int(t.karvoja * 0.4)),
		0.012: ik.slice(0, pohjan + yhden * int(t.karvoja * 0.12)),
	}
	for raja: float in lods.keys():  # lyhyt parta: karsittu versio ei ole kokonaista pienempi
		if (lods[raja] as PackedInt32Array).size() >= ik.size():
			lods.erase(raja)
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	# Juuret ihossa: ilmeet.gd _parran_verkko hakee niillä suun ja poskien liikkeen.
	me.set_meta("juuri", o.juuri)
	me.set_meta("iho", o.iho)
	me.set_meta("iho_w", o.iho_w)
	me.set_meta("lods", lods)
	return me


## Yksi suortuva: kapeneva nauha pohjan pinnasta kasvusuuntaan. Nauhan leveyssuunta on pinnan suuntainen (hieman kierretty), ja
## reunojen normaalit kääntyvät sivuille, joten suortuva näyttää pyöreältä.
static func _suortuva(o: Dictionary, e: Array, kolmiot: PackedInt32Array, v: PackedVector3Array, n: PackedVector3Array, peitto: PackedFloat32Array,
		pit: Dictionary, pinta: Dictionary, bo: PackedInt32Array, we: PackedFloat32Array, per: int, d: Dictionary, t: Dictionary, rng: RandomNumberGenerator) -> void:
	var a := kolmiot[int(e[0]) * 3]
	var b := kolmiot[int(e[0]) * 3 + 1]
	var c := kolmiot[int(e[0]) * 3 + 2]
	var w: Vector3 = e[1]
	var p := v[a] * w.x + v[b] * w.y + v[c] * w.z
	var nn := (n[a] * w.x + n[b] * w.y + n[c] * w.z).normalized()
	var m := _peitto(p, nn, d, t.alue)  # tarkasti juuren kohdalta: ihon pisteistä tasoitettu peitto tekisi rajasta kulmikkaan
	if 0.15 + rng.randf() * 0.5 > m:  # harvassa reunassa ei yksittäisiä karvoja keskellä paljasta ihoa
		m = 0.0
	var L: float = pit[a] * w.x + pit[b] * w.y + pit[c] * w.z
	var pp: Vector3 = pinta[a] * w.x + pinta[b] * w.y + pinta[c] * w.z
	var f := _suunta(p, nn, d, L)
	# Kampaamaton: suunta vaihtelee hieman, viereiset samaan suuntaan (tuppoina).
	var tuppo := sin(p.x * 410.0 + sin(p.y * 270.0) * 1.7) * 0.16
	f = (f + nn.cross(f) * (tuppo + rng.randfn(0.0, 0.13))).normalized()
	var ph := minf(POHJA, POHJA_MAX / maxf(L, 0.001))
	var alku := rng.randf_range(0.35, 1.0)  # lähtökorkeus pohjan sisällä: osa suortuvista on alempana
	if d.suora:  # tasainen alareuna heti huulen yläpuolella
		L = clampf(p.y - d.huuli_raja, 0.002, L)
	var pituus := L * sqrt(clampf(m, 0.05, 1.0)) * (rng.randf_range(0.65, 1.0) if not d.suora else rng.randf_range(0.92, 1.0)) * lerpf(1.1, 0.85, alku)
	pituus = maxf(pituus, 0.003) if m > 0.0 else 0.0
	var lev: float = t.lev * rng.randf_range(0.65, 1.25) * lerpf(0.5, 1.0, clampf(m * 1.5, 0.0, 1.0))
	var pisteet := [p.lerp(pp, alku) + nn * rng.randf_range(0.0002, 0.0014)]
	var taipuma := clampf(L / 0.045, 0.12, 0.95)
	var suunnat := []
	var aalto := rng.randf_range(-1.0, 1.0)
	var vaihe := rng.randf() * TAU
	var osia: int = t.osia
	for k in osia:
		var s := (k + 0.5) / osia
		var q: Vector3 = pisteet[k]
		var g := Vector3(-q.x * 4.0, -1.0, -0.04).normalized()
		var dir := (f + nn * lerpf(0.22, 0.04, s)).lerp(g, smoothstep(0.0, 0.65, ph * alku + s * (1.0 - ph * alku)) * taipuma).normalized()
		dir = (dir + dir.cross(nn) * sin(vaihe + s * 5.0) * aalto * 0.22).normalized()
		suunnat.append(dir)
		pisteet.append(q + dir * pituus / osia)
	var savy := rng.randf()
	var kierto := rng.randf_range(-0.6, 0.6)
	var sateittain := Vector3(p.x, 0.0, p.z - 0.05).normalized()
	var lahin := a if w.x >= w.y and w.x >= w.z else (b if w.y >= w.z else c)
	var i0: int = o.v.size()
	var juuri: int = o.iho_w.size()
	o.iho.append_array([v[a], v[b], v[c]])
	o.iho_w.append(w)
	for k in osia + 1:
		var dir: Vector3 = suunnat[mini(k, osia - 1)]
		var ulos := nn.lerp(sateittain, 0.35)
		ulos = ulos - dir * ulos.dot(dir)
		if ulos.length() < 0.25:
			ulos = sateittain - dir * sateittain.dot(dir)
		ulos = ulos.normalized()
		var sivu := dir.cross(ulos).normalized().rotated(dir, kierto)
		var h := float(k) / osia
		var lv: float = lev * (0.0 if k == osia else lerpf(0.8, 1.0, smoothstep(0.0, 0.3, h)) * (1.0 - 0.5 * smoothstep(0.4, 0.9, h))) * 0.5
		for r in ([-1.0, 1.0] if k < osia else [0.0]):
			o.v.append(pisteet[k] + sivu * lv * r)
			o.n.append((ulos + sivu * 0.55 * r).normalized())
			o.c.append(Color(h, savy, m, 1.0))
			o.u.append(Vector2(r * 0.5 + 0.5, h))
			o.juuri.append(juuri)
			for j in per:
				o.b.append(bo[lahin * per + j])
				o.w.append(we[lahin * per + j])
	for k in osia:
		var q := i0 + k * 2
		if k < osia - 1:
			o.i.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
		else:
			o.i.append_array([q, q + 1, q + 2])


## Karvan paikka osuudella s (0..1) pituudesta L. Lähtee kasvusuuntaan ihosta irti ja taipuu alas.
static func _kayra(p: Vector3, nn: Vector3, f: Vector3, L: float, s: float) -> Vector3:
	var q := p
	var taipuma := clampf(L / 0.045, 0.12, 0.95)
	for k in 4:
		var u := (k + 0.5) / 4.0 * s
		var g := Vector3(-q.x * 4.0, -1.0, 0.0).normalized()
		var dir := (f + nn * lerpf(0.75, 0.2, u)).lerp(g, smoothstep(0.0, 1.0, u) * taipuma).normalized()
		q += dir * L * s / 4.0
	return q


## Kasvusuunta ihon pinnassa: poski alas ja hieman eteen, viikset keskeltä sivuille ja suupielistä alas, leuan alla eteen ja alas
## (pitkä parta riippuu suoraan alas jo juuresta).
static func _suunta(p: Vector3, nn: Vector3, d: Dictionary, pituus: float) -> Vector3:
	var x := absf(p.x)
	var puoli := clampf(p.x / 0.005, -1.0, 1.0)
	var pieli: Vector3 = d.pieli
	var f := Vector3(-p.x * 3.0, -1.0, 0.3)
	# Leuan alla iho osoittaa alas: karva kasvaa eteenpäin ja kääntyy sitten alas.
	var pitka := clampf((pituus - 0.03) / 0.035, 0.0, 1.0)
	f = f.lerp(Vector3(0, -0.35, 1.0), smoothstep(0.45, 0.95, -nn.y) * (1.0 - pitka))
	var viiksi := smoothstep(d.huuli_yla - 0.012, d.huuli_yla - 0.002, p.y) * (1.0 - smoothstep(pieli.x + 0.004, pieli.x + 0.014, x)) * smoothstep(pieli.z - 0.012, pieli.z - 0.002, p.z)
	if viiksi > 0.0:
		var u := clampf(x / pieli.x, 0.0, 1.2)
		if d.suora:
			puoli *= 0.12
		f = f.lerp(Vector3(puoli * lerpf(0.45, 1.0, sin(minf(u, 1.0) * PI * 0.62)), -0.85, 0.1), viiksi)
	f -= nn * f.dot(nn) * 0.9 * (1.0 - pitka)
	return f.normalized()


## Karvan pituus: posken pituudesta leuan reunaa kohti kasvava, leuan kärjessä pisin.
static func _pituus(p: Vector3, _nn: Vector3, d: Dictionary, t: Dictionary) -> float:
	var x := absf(p.x)
	var pieli: Vector3 = d.pieli
	var karki: Vector3 = d.karki
	if p.y > d.huuli_ala + 0.004 and x < pieli.x + 0.009 and p.z > pieli.z - 0.012:
		return t.viikset * lerpf(0.85, 1.1, smoothstep(0.0, pieli.x, x))
	var alas := 1.0 - smoothstep(karki.y - 0.004, pieli.y + 0.004, p.y)
	var L := lerpf(t.poski, lerpf(t.poski, t.leuka, 0.38), alas)
	var keski := exp(-pow(x / 0.034, 2.0)) * (1.0 - smoothstep(karki.y + 0.004, d.huuli_ala, p.y)) * smoothstep(karki.z - 0.075, karki.z - 0.03, p.z)
	# Korvan alla ja leukakulmassa lyhenee: kulman iho osoittaa taakse, ja täysimittaiset karvat törröttäisivät siinä.
	return lerpf(L, t.leuka, keski) * lerpf(0.4, 1.0, smoothstep(d.korva_z - 0.032, d.korva_z + 0.012, p.z))


## Parran peitto pisteessä (0..1) alueen mukaan.
static func _peitto(p: Vector3, nn: Vector3, d: Dictionary, alue: String) -> float:
	var x := absf(p.x)
	var pieli: Vector3 = d.pieli
	var karki: Vector3 = d.karki
	var kk := clampi(int(x / 0.002), 0, 19)
	# Etäisyys huuliin: ylä- ja alapuolella pystysuunnassa, suupielen vieressä sivusuunnassa.
	var huuli := 1.0
	if x < pieli.x:
		huuli = smoothstep(0.0, 0.002, p.y - d.yla[kk]) + smoothstep(0.0015, 0.0045, d.ala[kk] - p.y)
	elif x < pieli.x + 0.008:
		huuli = clampf(smoothstep(0.0005, 0.004, Vector2(x - pieli.x, p.y - pieli.y).length()), 0.0, 1.0)
	# Viikset: nenän aluksesta ylähuulen reunaan, ulkoreunassa nenä-huulipoimua pitkin alas suupielen ohi.
	var katto: float = d.nena + 0.0015 - maxf(x - 0.009, 0.0) * 0.26
	var viikset := (1.0 - smoothstep(katto - 0.002, katto + 0.001, p.y)) * smoothstep(pieli.y - 0.006, pieli.y - 0.001, p.y)
	viikset *= 1.0 - smoothstep(pieli.x + 0.004, pieli.x + 0.011, x)
	viikset *= smoothstep(-0.75, -0.45, nn.y) * smoothstep(pieli.z - 0.012, pieli.z - 0.004, p.z)
	if alue == "hammasharja":
		return clampf(viikset * huuli * (1.0 - smoothstep(0.0150, 0.0165, x)), 0.0, 1.0)
	if alue == "viikset":
		return clampf(viikset * huuli, 0.0, 1.0)
	# Kaularaja: leuan alla ennen aataminomenaa, takana leukakulman yläpuolella.
	var alaraja: float = lerpf(d.leuka_y - 0.014, d.leuka_y + 0.022, clampf((karki.z - 0.045 - p.z) / 0.07, 0.0, 1.0))
	var kaula := smoothstep(alaraja - 0.007, alaraja + 0.006, p.y)
	# Alahuulen alla paljas kohta (keskitupsu osuisi vain parille ihon pisteelle ja näkyisi irrallisina viiruina).
	var harva := (1.0 - smoothstep(0.018, 0.028, x)) * smoothstep(d.huuli_ala - 0.011, d.huuli_ala - 0.007, p.y) * (1.0 - smoothstep(d.huuli_ala + 0.001, d.huuli_ala + 0.005, p.y))
	if alue == "leuka":
		viikset = 0.0
	if alue == "pukki" or alue == "leuka":
		var leuka := (1.0 - smoothstep(0.024, 0.033, x)) * (1.0 - smoothstep(d.huuli_ala - 0.002, d.huuli_ala + 0.001, p.y))
		var sivu := (1.0 - smoothstep(0.004, 0.009, absf(x - pieli.x - 0.004))) * (1.0 - smoothstep(pieli.y + 0.004, pieli.y + 0.010, p.y)) * smoothstep(karki.y - 0.004, karki.y + 0.012, p.y)
		kaula *= smoothstep(karki.z - 0.036, karki.z - 0.022, p.z)
		return clampf(maxf(maxf(leuka * (1.0 - harva * 0.95), sivu) * kaula, viikset) * huuli, 0.0, 1.0)
	# Poskiraja: suupielen yläpuolelta loivasti korvaa kohti ja korvan edessä jyrkästi ylös pulisongiksi.
	var u := clampf((pieli.z - p.z) / (pieli.z - d.korva_z - 0.006), 0.0, 1.0)
	var raja := lerpf(pieli.y + 0.007, d.korva_kesk + 0.006, pow(u, 2.7))
	var poski := 1.0 - smoothstep(raja - 0.008, raja + 0.004, p.y)
	if x < pieli.x + 0.004:
		poski *= 1.0 - smoothstep(pieli.y - 0.004, pieli.y + 0.003, p.y)
	# Takaraja: korvan etureuna, nipukan alla leukakulmaa kohti.
	var taka: float = lerpf(d.korva_z - 0.004, d.korva_z - 0.030, clampf((d.korva_ala - p.y) / 0.04, 0.0, 1.0))
	poski *= smoothstep(taka - 0.003, taka + 0.006, p.z)
	return clampf(maxf(poski * kaula * (1.0 - harva * 0.95), viikset) * huuli, 0.0, 1.0)
