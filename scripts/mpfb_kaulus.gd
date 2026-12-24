extends RefCounted
## Paidan kaulus MPFB-hahmoille (look.kaulus, flanellipaidassa aina): MPFB-paidan pääntie on leveä venepääntie, joten
## paitapuseron ja pikeen kaulus rakennetaan kahdesta osasta: 1) olkakaarroke = rungon ihon kuori kaulan juuresta paidan
## alle (täyttää pääntien, edessä V-aukko, varjostimen leikkaus uniformilla `pt`), 2) käännetty kaulus kaulan ympäri:
## pystyosa ja alas taitettu lehti, jonka kärjet ovat edessä pidemmät. Lehti on nauha, joka lähtee taitteesta ulos ja alas
## ja laskeutuu paidan pinnalle (säteet ihoon ja paitaan), ja levy, jolla on paksuus ja oma reuna. Pisteet saavat luupainonsa
## ympäröivästä ihosta, joten kaulus seuraa kaulaa ja hartioita. Pikeellä (look.kaulus_raita) on lisäksi nappilista.

const Taustarakennus := preload("res://scripts/taustarakennus.gd")
const KangasLepo := preload("res://scripts/kangas_lepo.gd")
const N := 44  # pisteitä kaulan ympäri
const RIVIT := 9  # pisteitä lehden pituudella
const AUKKO := 0.50  # kauluksen aukon puolikas edessä (rad)
const EDESSA := 0.022  # kauluksen juuri edessä niskaa alempana (m): paidan reuna on mitattuna 2,1 cm niskan juuren alla
const YLOS_TAKA := 0.030  # pystyosan korkeus niskassa ja edessä (m)
const YLOS_ETU := 0.020
const LEHTI_TAKA := 0.046  # taitetun lehden pituus niskassa, hartialla ja kärjessä (m)
const LEHTI_SIVU := 0.034
const KARKI := 0.064
const RUUTU := 0.03
const PAKSU := 0.0035  # lehden paksuus
const IRTI := 0.0060  # lehden yläpinta paidan pinnasta
const TASOITUS := 4  # lehden luupainojen tasoitus: kaistoja kummallekin puolelle
const KAARROKE := 0.0165  # kaarroke ihosta (paita on mitattuna 17 mm irti ihosta)

static var _verkot := {}  # tyyppi -> {"kaarroke": ArrayMesh, "lehti": ArrayMesh, "pt": Vector4}


## Lisää kauluksen luurankoon paidan materiaalilla. raita = neulekauluksen reunaraidat (pikee; alfa 0 = ei). Palauttaa solmun tai null.
## aukko = pyöreä pääntie ilman kaulusta (t-paita, pusero, verkkatakin pystyreuna): reunan etäisyys kaulan juuresta edessä ja
## takana (m); ZERO = paidan kaulus. Etäisyys mitataan kaulan ympäri kulkevasta renkaasta (uniform kaulam) eikä korkeudesta:
## T-asennossa olkapää on kaulan juuren korkeudella, ja korkeudella leikattu pääntie repeili sivuilta.
## pysty = takin neuleisen pystykauluksen korkeus (m); alle 0 = pääntie kaulan juureen asti joka puolella (mummon pusero).
static func lisaa(sk: Skeleton3D, body: MeshInstance3D, kind: String, paita_mi: MeshInstance3D, raita := Color(0, 0, 0, 0), aukko := Vector2.ZERO, pysty := 0.0) -> Node3D:
	var avain := "%s %s %s" % [kind, paita_mi.name, raita.a > 0.5]
	if not _verkot.has(avain):
		_verkot[avain] = _tee(sk, body, paita_mi, raita.a > 0.5, kind.ends_with("_old"))
	var d: Dictionary = _verkot[avain]
	var paita: ShaderMaterial = paita_mi.material_override
	if d.is_empty():
		return null
	var juuri: MeshInstance3D = null
	paita.set_shader_parameter("kaulam", d.kaulam)
	if aukko != Vector2.ZERO:
		paita.set_shader_parameter("pt", Vector4(aukko.x, aukko.y, 2.0 if pysty >= 0.0 else 3.0, maxf(pysty, 0.0)))
	for osa: String in (["kaarroke"] if aukko != Vector2.ZERO else ["kaarroke", "lehti"]):
		var mi := MeshInstance3D.new()
		mi.name = "Kaulus" if osa == "lehti" else "Kaarroke"
		mi.mesh = d[osa]
		mi.skin = body.skin
		mi.transform = body.transform
		var sm: ShaderMaterial = paita.duplicate()
		Taustarakennus.pida(sm)
		if osa == "kaarroke":
			if aukko == Vector2.ZERO:
				sm.set_shader_parameter("pt", d.pt)
		else:
			sm.set_shader_parameter("lehti", 1.0)
			sm.set_shader_parameter("raita", raita)
		mi.material_override = sm
		sk.add_child(mi)
		mi.skeleton = mi.get_path_to(sk)
		juuri = mi
	# Venepääntien reuna kaarrokkeen pintaan. Kumarassa reuna irtoaa hartialla enemmän, ja raosta näkyi tausta läpi (vertailtu 4–16 mm).
	var vanha := kind.ends_with("_old")
	paita.set_shader_parameter("reuna_alas", 0.012 if vanha else 0.004)
	if vanha:
		paita.set_shader_parameter("reuna_matka", Vector2(0.06, 0.1))
	return juuri


static func _tee(sk: Skeleton3D, body: MeshInstance3D, paita_mi: MeshInstance3D, pikee: bool, vanha: bool) -> Dictionary:
	var ni := sk.find_bone("neck_01")
	var hi := sk.find_bone("Head")
	if ni < 0 or hi < 0 or body == null or body.mesh == null:
		return {}
	var inv := body.transform.affine_inverse()
	var kaula := inv * sk.get_bone_global_rest(ni).origin
	var paa := inv * sk.get_bone_global_rest(hi).origin
	var tm := body.mesh.generate_triangle_mesh()
	var tp := paita_mi.mesh.generate_triangle_mesh()  # paita samassa lepoasennossa ja samalla siirrolla kuin iho
	var arr := body.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var per := bo.size() / v.size()
	var yj := kaula.y - 0.014  # kauluksen juuri niskassa; edessä EDESSA alempana (mitattu: kaulakuoppa 7 cm neck_01:n alla)
	if vanha:  # köyryssä hartiat ovat kaulan luuhun nähden korkeammalla: juuri hartian yläpinnasta (nuorilla sama ero 2 mm)
		var hartia := -INF
		for p in v:
			if absf(p.x - 0.09) < 0.008 and p.y < kaula.y + 0.03:
				hartia = maxf(hartia, p.y)
		yj = maxf(yj, hartia + 0.002)
	# --- Kaarroke: rungon kolmiot kaulan juuresta paidan pääntien alle.
	var kv := PackedVector3Array()
	var kn := PackedVector3Array()
	var kb := PackedInt32Array()
	var kw := PackedFloat32Array()
	var ki := PackedInt32Array()
	var kc := PackedColorArray()
	var kuv := PackedVector2Array()  # lepoasennon x ja y; UV2 = korkeus taitteesta ja normaalin z. Varjostin leikkaa näistä, ei liikkuvasta asennosta
	var kuv2 := PackedVector2Array()
	var uusi := {}
	var alue := {}  # lähimmän ihopisteen hakuun: ruutu (3 cm) -> pisteet, Vector3i.MAX = kaikki
	alue[Vector3i.MAX] = []
	for i in v.size():
		if absf(v[i].x) < 0.2 and v[i].y > yj - 0.16 and v[i].y < yj + 0.09:
			var ru := Vector3i((v[i] / RUUTU).floor())
			if not alue.has(ru):
				alue[ru] = []
			alue[ru].append(i)
			alue[Vector3i.MAX].append(i)
	var paidasta := {}  # iholta paidan pintaan (m), INF = pääntien aukko
	var kolmiot: Array[PackedInt32Array] = []
	for t in range(0, ix.size(), 3):
		var ok := true
		for k in 3:
			var p := v[ix[t + k]]
			ok = ok and absf(p.x) < 0.15 and p.y > yj - 0.14 and p.y < yj + 0.045
		if not ok:
			continue
		kolmiot.append(PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]]))
		for k in 3:
			var q := ix[t + k]
			if not paidasta.has(q):
				var pe := tp.intersect_ray(v[q] + n[q] * 0.05, -n[q])
				var d: float = INF if pe.is_empty() else (pe.position - v[q]).dot(n[q])
				paidasta[q] = d if d > -0.02 else INF
	# Vain kaulasta alkava aukko täytetään: yksittäinen piste, josta säde menee paidan ohi, tulisi muuten rinnalla läpi.
	var auki := {}
	for q: int in paidasta:
		if v[q].y > yj - EDESSA * smoothstep(-0.05, 0.09, v[q].z):
			auki[q] = true
	var kasvoi := true
	while kasvoi:
		kasvoi = false
		for t in kolmiot:
			if not (auki.has(t[0]) or auki.has(t[1]) or auki.has(t[2])):
				continue
			for q in t:
				if not auki.has(q) and paidasta[q] == INF:
					auki[q] = true
					kasvoi = true
	# Kaarroke jatkuu kolmiorivin verran paidan alle, muuten iho pilkottaa niiden välistä hartialla, kun käsivarsi laskee.
	var reunus := auki.duplicate()
	for t in kolmiot:
		if auki.has(t[0]) or auki.has(t[1]) or auki.has(t[2]):
			for q in t:
				reunus[q] = true
	for t in kolmiot:
		if not (reunus.has(t[0]) or reunus.has(t[1]) or reunus.has(t[2])):
			continue
		var ohi := false  # piste, josta säde menee paidan ohi muualla kuin pääntiellä
		for q in t:
			ohi = ohi or (paidasta[q] == INF and not auki.has(q))
		if ohi:
			continue
		for q in t:
			if not uusi.has(q):
				uusi[q] = kv.size()
				# Kaarroke jatkaa paidan pintaa pääntien yli ja kapenee kaulaa kohti; paidan kohdalla se jää paidan alle.
				var yr := yj - EDESSA * smoothstep(-0.05, 0.09, v[q].z)
				var ulos := lerpf(KAARROKE, 0.002, smoothstep(yr - 0.035, yr + 0.002, v[q].y))
				kv.append(v[q] + n[q] * minf(ulos, paidasta[q] - (0.002 if auki.has(q) else 0.007)))  # paidan alle jäävä rivi syvemmälle
				kc.append(Color.WHITE)
				kn.append(n[q])
				kuv.append(Vector2(v[q].x, v[q].y))
				var ed := 0.5 + 0.5 * cos(atan2(v[q].x, v[q].z - kaula.z))
				kuv2.append(Vector2(v[q].y - (yj - EDESSA * ed + lerpf(YLOS_TAKA, YLOS_ETU, ed) - 0.006), n[q].z))  # yli taitteen = pois
				for b in per:
					kb.append(bo[q * per + b])
					kw.append(we[q * per + b])
			ki.append(uusi[q])
	if kv.is_empty():
		return {}
	# Kaulan rengas: juuren korkeus, keskikohdan z ja säteet sivulle ja eteen (varjostimen kaulam).
	var rs := []
	for su: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD]:
		var alku := Vector3(kaula.x, yj - EDESSA * (0.5 + 0.5 * su.z), kaula.z)
		var o := tm.intersect_ray(alku, su)
		rs.append(0.06 if o.is_empty() else clampf((o.position - alku).dot(su), 0.035, 0.085))
	var kaulam := Vector4(yj, kaula.z + (rs[1] - rs[2]) * 0.5, rs[0], (rs[1] + rs[2]) * 0.5)
	# --- Lehti: nauha taitteesta alaspäin joka suunnassa, kulkee paidan pintaa pitkin. a = 0 edessä (+Z), PI takana.
	var suunta := (paa - kaula).normalized()
	var pysty: Array[PackedVector3Array] = []  # [juuri, yläreunan sisäpuoli, taite] joka suunnassa
	var ulko: Array[PackedVector3Array] = []  # lehden yläpinta taitteesta reunaan
	var nor: Array[PackedVector3Array] = []
	var pituus := PackedFloat32Array()  # lehden pituus joka suunnassa
	for j in N + 1:
		var a := lerpf(AUKKO, TAU - AUKKO, float(j) / N)
		var puoli := -signf(a - PI)  # +1 = +X-puoli
		var ed := 0.5 + 0.5 * cos(a)  # 1 edessä, 0 takana
		var dir := Vector3(sin(a), 0, cos(a))
		var ylos := lerpf(YLOS_TAKA, YLOS_ETU, ed)
		var ytaite := yj - EDESSA * ed + ylos  # kaulan juuri laskee eteen
		var c := kaula + suunta * ((ytaite - kaula.y) / maxf(suunta.y, 0.3))
		c.y = ytaite
		var osu := tm.intersect_ray(c, dir)
		var sade := 0.07 if osu.is_empty() else Vector2(osu.position.x - c.x, osu.position.z - c.z).length()
		pysty.append(PackedVector3Array([c + dir * (sade + 0.004) + Vector3(0, -ylos - 0.012, 0), c + dir * (sade + 0.004) + Vector3(0, -0.005, 0), c + dir * (sade + 0.0075)]))
		var karki := pow(clampf(1.0 - (minf(a, TAU - a) - AUKKO) / 0.75, 0.0, 1.0), 1.4)  # kärki aukon vieressä
		var l := lerpf(lerpf(LEHTI_TAKA, LEHTI_SIVU, absf(sin(a))), KARKI, karki)
		pituus.append(l)
		var q := c + dir * (sade + 0.0125) + Vector3(0, -0.002, 0)
		var ulos := dir.rotated(Vector3.UP, puoli * 0.6 * karki)  # etureuna kääntyy viistoon sivulle
		var t := (ulos * 0.75 + Vector3.DOWN * 0.65).normalized()
		var rivi := PackedVector3Array([q])
		var rn := PackedVector3Array([(ulos + Vector3.UP).normalized()])
		for r in range(1, RIVIT):
			var ds := l / (RIVIT - 1)
			t = (t + Vector3.DOWN * 0.22).normalized()  # riippuu, kunnes paita tai hartia tulee vastaan
			var u := q + t * ds
			var un := t.cross(Vector3.UP).cross(t).normalized()
			for kerta in 2:
				var w := _pinnalle(u, v, n, alue, tm, tp)
				if w[1] != Vector3.ZERO:
					u = w[0]
					un = w[1]
				u = q + (u - q).normalized() * ds
			t = (u - q).normalized()
			q = u
			rivi.append(q)
			rn.append(un)
		ulko.append(rivi)
		nor.append(rn)
	# Ihon kolmiot ovat harvoja, joten naapurikaistat osuvat eri korkeuksiin: tasoitetaan kaulan ympäri ja nostetaan irti paidasta.
	for kerta in 4:
		for r in range(1, RIVIT):
			var ennen := PackedVector3Array()
			for j in N + 1:
				ennen.append(ulko[j][r])
			for j in range(1, N):
				ulko[j][r] = ennen[j] * 0.5 + (ennen[j - 1] + ennen[j + 1]) * 0.25
	for j in N + 1:
		for r in range(2, RIVIT):
			var w := _pinnalle(ulko[j][r], v, n, alue, tm, tp)
			if w[1] != Vector3.ZERO:
				ulko[j][r] = w[0]
	# Pisteet tasavälein lehden pintaa pitkin: paidalle painetut pisteet kasautuvat hartialla, ja reunasta mitattu raita
	# leveni ja kapeni siinä (V-571). pituus = lehden todellinen pituus.
	for j in N + 1:
		var matka := PackedFloat32Array([0.0])
		for r in range(1, RIVIT):
			matka.append(matka[r - 1] + ulko[j][r].distance_to(ulko[j][r - 1]))
		pituus[j] = matka[RIVIT - 1]
		var uv := PackedVector3Array()
		var un := PackedVector3Array()
		var s := 0
		for r in RIVIT:
			var m := pituus[j] * r / (RIVIT - 1)
			while s < RIVIT - 2 and matka[s + 1] < m:
				s += 1
			var f := clampf((m - matka[s]) / maxf(matka[s + 1] - matka[s], 0.00001), 0.0, 1.0)
			uv.append(ulko[j][s].lerp(ulko[j][s + 1], f))
			un.append(nor[j][s].lerp(nor[j][s + 1], f).normalized())
		ulko[j] = uv
		nor[j] = un
	var g := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "i": PackedInt32Array()}
	# Pystyosa ja lehden yläpinta: sisäpuoli tummempi, taite pyöreä.
	var rivit: Array = []
	for j in N + 1:
		var ed_m := minf(j, N - j) * 0.0085  # likimääräinen matka etureunasta (tikkaus)
		var x := []
		for k in 3:
			x.append([pysty[j][k], Color([0.5, 0.62, 0.9][k], 0, 0), Vector2(1, 1)])
		for r in RIVIT:  # UV.y = matka reunasta (raidat ja tikkaus)
			x.append([ulko[j][r], Color(1, 1, 0), Vector2(ed_m, pituus[j] * (1.0 - float(r) / (RIVIT - 1)))])
		rivit.append(x)
	_pinta(g, rivit, kaula, false)
	# Pystyosan ulkopinta: lehden alta katsottuna kauluksen läpi näkyi tausta.
	var ulkoa: Array = []
	for j in N + 1:
		var x := []
		for k in 3:
			x.append([pysty[j][k], Color([0.35, 0.4, 0.45][k], 0, 0), Vector2(1, 1)])
		ulkoa.append(x)
	_pinta(g, ulkoa, kaula, false)
	# Alapinta ja reunat: lehti on oikea levy, jonka reuna erottuu paidasta.
	var ala: Array = []
	for j in N + 1:
		var x := []
		for r in RIVIT:
			x.append([ulko[j][r] - nor[j][r] * PAKSU * minf(1.0, r / 2.0), Color(0.45, 0, 0), Vector2(1, 1)])
		ala.append(x)
	_pinta(g, ala, kaula, true)
	var reuna: Array = []
	for j in N + 1:
		var e := RIVIT - 1
		reuna.append([[ulko[j][e], Color(0.6, 0, 0), Vector2(1, 1)], [ala[j][e][0], Color(0.5, 0, 0), Vector2(1, 1)]])
	_pinta(g, reuna, kaula, false)
	for j: int in [0, N]:
		var kylki: Array = []
		for r in RIVIT:
			kylki.append([[ulko[j][r], Color(0.6, 0, 0), Vector2(1, 1)], [ala[j][r][0], Color(0.5, 0, 0), Vector2(1, 1)]])
		_pinta(g, kylki, ulko[j if j == 0 else N][0] + Vector3(ulko[j][1].x, 0, 0) * 3.0, false)
	if pikee:
		_nappilista(g, tp, yj, kaula)
	var lb := PackedInt32Array()
	var lw := PackedFloat32Array()
	# Lehden luupainot: joka kaistalla yhdet painot, tasoitettuna kaulan ympäri. Pistekohtaiset painot venyttivät lehteä
	# eri tavalla vierekkäisissä pisteissä, kun käsivarret laskivat, ja raita levisi läikiksi (V-571).
	var kaista := {}  # lehden piste -> kaista
	var kaistat: Array[Dictionary] = []
	for j in N + 1:
		var s := {}
		for r in range(1, RIVIT):
			_kertyma(ulko[j][r], v, bo, we, per, alue, s)
		var yht := 0.0
		for luu: int in s:
			yht += s[luu]
		for luu: int in s:
			s[luu] /= yht
		kaistat.append(s)
		for r in RIVIT:
			kaista[ulko[j][r]] = j
			kaista[ala[j][r][0]] = j
	var tasaiset: Array[Dictionary] = []
	for j in N + 1:
		var s := {}
		for d in range(-TASOITUS, TASOITUS + 1):
			var o := kaistat[clampi(j + d, 0, N)]
			for luu: int in o:
				s[luu] = float(s.get(luu, 0.0)) + o[luu] * (TASOITUS + 1 - absi(d))
		tasaiset.append(s)
	for p: Vector3 in g.v:
		if kaista.has(p) and not tasaiset[kaista[p]].is_empty():
			_luut(tasaiset[kaista[p]], per, lb, lw)
		else:
			_painot(p, v, bo, we, per, alue, lb, lw)
	return {"kaarroke": _verkko(kv, kn, kc, kb, kw, ki, per, kuv, kuv2), "lehti": _verkko(g.v, g.n, g.c, lb, lw, g.i, per, g.uv),
		"kaulam": kaulam, "pt": Vector4(yj - 0.122, 0.36, 1.0, 0.0)}  # V-aukon kärki (y) ja jyrkkyys (varjostimen leikkaus, mpfb_cloth.gdshader)


## Nostaa pisteen lehden etäisyydelle paidan (tai kaarrokkeen) pinnasta. Palauttaa [paikka, pinnan normaali], normaali nolla = oli jo irti.
static func _pinnalle(u: Vector3, v: PackedVector3Array, n: PackedVector3Array, alue: Dictionary, tm: TriangleMesh, tp: TriangleMesh) -> Array[Vector3]:
	var pn: Vector3 = n[_lahin(v, alue, u)]
	var yli := -INF
	var o1 := tm.intersect_ray(u + pn * 0.08, -pn)
	if not o1.is_empty():
		yli = (o1.position - u).dot(pn) + KAARROKE
	var o2 := tp.intersect_ray(u + pn * 0.08, -pn)
	if not o2.is_empty():
		yli = maxf(yli, (o2.position - u).dot(pn))
	if yli <= -IRTI:
		return [u, Vector3.ZERO]
	return [u + pn * (yli + IRTI), pn]


## Pikeen nappilista: kapea kaistale pääntiestä rinnalle ja kolme nappia, paidan pinnan mukaan (säde edestä).
static func _nappilista(g: Dictionary, tp: TriangleMesh, yj: float, kaula: Vector3) -> void:
	var piste := func(x: float, y: float, irti: float) -> Vector3:
		var o := tp.intersect_ray(Vector3(x, y, kaula.z + 0.4), Vector3(0, 0, -1))
		return Vector3(x, y, (kaula.z + 0.1 if o.is_empty() else float(o.position.z)) + irti)
	const LEV := 0.0155
	const YLA := -0.0225
	const ALA := -0.142
	var pinta: Array = []
	var reunat: Array = [[], []]
	var paa: Array = []
	for r in 11:
		var y := yj + lerpf(YLA, ALA, r / 10.0)
		var rivi := []
		for k in 5:
			rivi.append([piste.call(lerpf(-LEV, LEV, k / 4.0), y, 0.0032), Color(0.97, 0, 0), Vector2(1, 1)])
		pinta.append(rivi)
		for s in 2:
			var x := LEV * (-1.0 if s == 0 else 1.0)
			reunat[s].append([[piste.call(x, y, 0.0032), Color(0.58, 0, 0), Vector2(1, 1)], [piste.call(x * 1.06, y, -0.001), Color(0.58, 0, 0), Vector2(1, 1)]])
	for k in 5:
		var x := lerpf(-LEV, LEV, k / 4.0)
		paa.append([[piste.call(x, yj + ALA, 0.0032), Color(0.58, 0, 0), Vector2(1, 1)], [piste.call(x, yj + ALA - 0.001, -0.001), Color(0.58, 0, 0), Vector2(1, 1)]])
	_pinta(g, pinta, kaula, false)
	var keski: Vector3 = piste.call(0.0, yj + (YLA + ALA) / 2.0, 0.0)
	for q: Array in [reunat[0], reunat[1], paa]:
		_pinta(g, q, keski, false)
	for y: float in [-0.040, -0.080, -0.120]:
		var nappi: Array = []
		for k in 13:
			var a := k * TAU / 12.0
			var u := Vector2(cos(a), sin(a))
			var rivi := []
			for e: Array in [[0.0, 0.0056, 0.80], [0.0042, 0.0056, 0.86], [0.0055, 0.0050, 0.70], [0.0060, 0.0030, 0.45]]:
				rivi.append([piste.call(u.x * e[0], yj + y + u.y * e[0], e[1]), Color(e[2], 0, 0), Vector2(1, 1)])
			nappi.append(rivi)
		_pinta(g, nappi, kaula, false)


## Pisteen luupainot ympäröivien ihopisteiden (3 cm) painotettuna keskiarvona. Lähimmän pisteen painot vaihtuisivat hyppäyksin,
## ja kangas venyisi laikuittain, kun käsivarret laskeutuvat lepoasennosta.
static func _painot(p: Vector3, v: PackedVector3Array, bo: PackedInt32Array, we: PackedFloat32Array, per: int, alue: Dictionary, lb: PackedInt32Array, lw: PackedFloat32Array) -> void:
	var summa := {}
	_kertyma(p, v, bo, we, per, alue, summa)
	if summa.is_empty():
		var q := _lahin(v, alue, p)
		for b in per:
			lb.append(bo[q * per + b])
			lw.append(we[q * per + b])
		return
	_luut(summa, per, lb, lw)


## Ihon luupainot pisteen ympäriltä (luu -> paino) summaan.
static func _kertyma(p: Vector3, v: PackedVector3Array, bo: PackedInt32Array, we: PackedFloat32Array, per: int, alue: Dictionary, summa: Dictionary) -> void:
	var ru := Vector3i((p / RUUTU).floor())
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for dz in range(-1, 2):
				for q: int in alue.get(ru + Vector3i(dx, dy, dz), []):
					var d := v[q].distance_to(p)
					if d < RUUTU:
						var k := (1.0 - d / RUUTU) * (1.0 - d / RUUTU)
						for b in per:
							var w := we[q * per + b]
							if w > 0.0:
								summa[bo[q * per + b]] = float(summa.get(bo[q * per + b], 0.0)) + w * k


## Suurimmat painot (per kpl) verkon taulukoihin.
static func _luut(summa: Dictionary, per: int, lb: PackedInt32Array, lw: PackedFloat32Array) -> void:
	var luut := summa.keys()
	luut.sort_custom(func(a: int, b: int) -> bool: return summa[a] > summa[b])
	var yht := 0.0
	for b in mini(per, luut.size()):
		yht += summa[luut[b]]
	for b in per:
		lb.append(luut[b] if b < luut.size() else 0)
		lw.append(summa[luut[b]] / yht if b < luut.size() else 0.0)


static func _lahin(v: PackedVector3Array, alue: Dictionary, p: Vector3) -> int:
	var ru := Vector3i((p / RUUTU).floor())
	var lahin := -1
	var ld := RUUTU * RUUTU  # tätä lähempi on varmasti viereisissä ruuduissa
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for dz in range(-1, 2):
				for q: int in alue.get(ru + Vector3i(dx, dy, dz), []):
					var dd := v[q].distance_squared_to(p)
					if dd < ld:
						ld = dd
						lahin = q
	if lahin >= 0:
		return lahin
	ld = INF
	for q: int in alue[Vector3i.MAX]:
		var dd := v[q].distance_squared_to(p)
		if dd < ld:
			ld = dd
			lahin = q
	return lahin


## Ruudukko (rivit[j][r] = [paikka, väri, uv]) omina pisteinään: pehmeät normaalit, etupuoli pois pisteestä `sisus`
## (`sisaan` = etupuoli sitä kohti). Varjostin piirtää vain etupuolet, ja Godotin etupuoli on myötäpäivään.
static func _pinta(g: Dictionary, rivit: Array, sisus: Vector3, sisaan: bool) -> void:
	var a0: int = g.v.size()
	var m: int = rivit[0].size()
	var ix := PackedInt32Array()
	for j in rivit.size():
		for r in m:
			g.v.append(rivit[j][r][0])
			g.c.append(rivit[j][r][1])
			g.uv.append(rivit[j][r][2])
	for j in rivit.size() - 1:
		for r in m - 1:
			var q := j * m + r
			ix.append_array([q, q + m, q + 1, q + 1, q + m, q + m + 1])
	var ln := PackedVector3Array()
	ln.resize(rivit.size() * m)
	var summa := 0.0
	for t in range(0, ix.size(), 3):
		var p0: Vector3 = g.v[a0 + ix[t]]
		var f: Vector3 = (g.v[a0 + ix[t + 1]] - p0).cross(g.v[a0 + ix[t + 2]] - p0)
		for k in 3:
			ln[ix[t + k]] += f
		if ix[t] % m >= m - 2:  # suunta reunimmaisesta kaistasta: pystyosan sisäpuoli osoittaa toisin päin
			summa += f.dot(p0 - sisus)
	var e := signf(summa) * (-1.0 if sisaan else 1.0)
	for q in ln:
		g.n.append((q * e).normalized())
	for t in range(0, ix.size(), 3):
		g.i.append_array([a0 + ix[t], a0 + ix[t + 2], a0 + ix[t + 1]] if e > 0.0 else [a0 + ix[t], a0 + ix[t + 1], a0 + ix[t + 2]])


static func _verkko(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, b: PackedInt32Array, w: PackedFloat32Array, i: PackedInt32Array, per: int, uv := PackedVector2Array(), uv2 := PackedVector2Array()) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_BONES] = b
	a[Mesh.ARRAY_WEIGHTS] = w
	a[Mesh.ARRAY_INDEX] = i
	if not uv.is_empty():
		a[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty():
		a[Mesh.ARRAY_TEX_UV2] = uv2
	KangasLepo.kanavat(a)  # flanellin ruudut lepoasennosta kuten paidassa
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0) | KangasLepo.MUOTO)
	return me
