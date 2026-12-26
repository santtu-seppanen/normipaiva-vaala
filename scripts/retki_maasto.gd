extends RefCounted
## Retkipaikkojen (retki_*.gd) yhteinen maasto (V-762): yksi maaverkko, jossa kulkualue on tasainen (y = 0) ja ympäristö
## kumpuilee, polut ja tiet pehmein reunoin, vesialtaat penkkoineen, metsä pelin omista puista (forest.gd) ja aluskasvit.
## Ennen maa oli irrallinen laatikko tumman laatikon päällä ja puut kartioita. Paikallinen +Z = kamera: sinne ja kulkualueen
## päälle ei tule puita, etteivät ne peitä pelaajaa.
##
## Käyttö: RetkiMaasto.luo(self, HALF, {"polut": [...], "vedet": [...], "metsa": {...}, ...}). Avaimet:
##   nurmi, metsa_maa = [väri a, väri b, soraisuus]; oletukset NURMI ja METSA
##   polut   = [[[Vector2, ...], leveys, pinta], ...]   pinta = SORA, HIEKKA, POLKU, ASFALTTI tms.
##   laikut  = [[Vector2 keskikohta, Vector2 puolikkaat, pinta, kasveja?], ...]   pehmeäreunaiset soikiot
##   vedet   = [{"alue": Rect2, "y": -0.12, "syv": 0.9, "ranta": 1.4, "mutka": 0.4, "pyoristys": 1.6, "saaret": [Rect2, ...],
##              "syva": Color, "lapi": 0.4, "pohja": pinta, "vaahto": rantavaahto (rantaviiva vain +Z-reunalla)}, ...]
##   kumpu   = ympäristön kumpujen korkeus (m), oletus 1,2; tasainen = [Rect2, ...] ilman kumpuja
##   avoin   = suunta (Vector2), johon näkyy järvi tai meri: ei metsää taivaanrannassa; selka = vastarannan etäisyys (0 = ei rantaa)
##   metsa   = {"n": 130, "osuudet": Vector3(mänty, kuusi, koivu), "h": Vector2(7, 13), "pois": [Rect2, ...], "alue": Rect2}
##   puut    = [[x, z, korkeus, laji, tyven y?], ...]   yksittäiset puut, myös kulkualueella ja kallion päällä
##   ruoho   = tupasta / m² kulkualueella (0 = ei), ruoho_h = pituus; tyhjat = [Rect2, ...] ei kasveja (talot, lavat)
##   kukat   = [[laji, Rect2, n], ...]; varvut = määrä metsässä; kivet = määrä,
##             kivettomat = [Rect2, ...] ei irtokiviä; siemen

const B := preload("res://scripts/build.gd")
const Forest := preload("res://scripts/forest.gd")
const Lavaste := preload("res://scripts/alkulavaste.gd")
const Keisari := preload("res://scripts/keisarin_maisema.gd")

const NURMI := [Color(0.27, 0.37, 0.14), Color(0.42, 0.47, 0.2), 0.0]
const METSA := [Color(0.19, 0.25, 0.1), Color(0.35, 0.32, 0.17), 0.05]
const SORA := [Color(0.42, 0.39, 0.34), Color(0.56, 0.52, 0.45), 1.0]
const HIEKKA := [Color(0.66, 0.57, 0.4), Color(0.78, 0.7, 0.53), 0.7]
const POLKU := [Color(0.36, 0.29, 0.19), Color(0.47, 0.39, 0.27), 0.7]
const ASFALTTI := [Color(0.15, 0.15, 0.16), Color(0.23, 0.225, 0.22), 1.0]
const MUTA := [Color(0.2, 0.17, 0.11), Color(0.31, 0.27, 0.18), 0.4]
const KAMERA := Vector3(0, 4.9, 8.6)  # player_walker.gd kamera: matalampi kuin huoneissa, jotta maisema näkyy
const KATSE := 1.7
const ULOTTUVUUS := Rect2(-78.0, -66.0, 156.0, 100.0)  # maaverkon reunat (paikallinen xz)

var half := Vector2.ZERO
var o := {}
var _polut := []
var _vedet := []
var _k := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()


static func luo(isa: Node3D, puolikkaat: Vector2, valinnat: Dictionary) -> RefCounted:
	var m: RefCounted = new()
	m.half = puolikkaat
	m.o = valinnat
	m._polut = valinnat.get("polut", [])
	m._vedet = valinnat.get("vedet", [])
	m._k.seed = int(valinnat.get("siemen", 7))
	m._k.frequency = 0.09
	m._rng.seed = int(valinnat.get("siemen", 7))
	m._maa(isa)
	for v: Dictionary in m._vedet:
		m._vesi(isa, v)
	m._metsa(isa)
	m._kasvit(isa)
	m._kivet(isa)
	m._taivaanranta(isa)
	return m


## Pelaajan kamera retkipaikalle: matalalta viistosti, ei suoraan ylhäältä.
static func kamera(walker: Node) -> void:
	walker.kamera = KAMERA
	walker.katse = KATSE


# --- Muoto ------------------------------------------------------------------------------------------------------------

## Etäisyys kulkualueen ulkopuolelle (0 alueen sisällä).
func ulkona(x: float, z: float) -> float:
	return Vector2(maxf(absf(x) - half.x, 0.0), maxf(absf(z) - half.y, 0.0)).length()


## Etäisyys pyöristetyn suorakaiteen reunaan (negatiivinen sisällä).
static func _suorakaiteeseen(r: Rect2, x: float, z: float, pyo: float) -> float:
	var p := (Vector2(x, z) - r.get_center()).abs() - r.size / 2.0 + Vector2.ONE * pyo
	return Vector2(maxf(p.x, 0.0), maxf(p.y, 0.0)).length() + minf(maxf(p.x, p.y), 0.0) - pyo


## Etäisyys veden rajaan: negatiivinen vedessä. Raja mutkittelee kohinan mukaan.
func veteen(v: Dictionary, x: float, z: float) -> float:
	var pyo := float(v.get("pyoristys", 1.6))
	var d := _suorakaiteeseen(v["alue"], x, z, pyo)
	for saari: Rect2 in v.get("saaret", []):
		d = maxf(d, -_suorakaiteeseen(saari, x, z, pyo))
	return d + _k.get_noise_2d(x * 3.2, z * 3.2) * float(v.get("mutka", 0.4))


func lahin_vesi(x: float, z: float) -> float:
	var d := INF
	for v: Dictionary in _vedet:
		d = minf(d, veteen(v, x, z))
	return d


static func _janaan(p: Vector2, a: Vector2, b: Vector2) -> float:
	var u := b - a
	return p.distance_to(a + u * clampf((p - a).dot(u) / maxf(u.length_squared(), 0.0001), 0.0, 1.0))


## Etäisyys polun reunaan (negatiivinen polulla).
static func polkuun(polku: Array, p: Vector2) -> float:
	var d := INF
	var pts: Array = polku[0]
	for i in pts.size() - 1:
		d = minf(d, _janaan(p, pts[i], pts[i + 1]))
	return d - float(polku[1]) / 2.0


func lahin_polku(x: float, z: float) -> float:
	var d := INF
	for q: Array in _polut:
		d = minf(d, polkuun(q, Vector2(x, z)))
	return d


func korkeus(x: float, z: float) -> float:
	var r := ulkona(x, z)
	var h := 0.0
	if r > 0.0:
		var n := 0.5 + 0.5 * _k.get_noise_2d(x * 0.55, z * 0.55) + 0.25 * _k.get_noise_2d(x * 2.0, z * 2.0)
		h = n * float(o.get("kumpu", 1.2)) * smoothstep(0.5, 11.0, r)
		h *= smoothstep(0.0, 4.0, lahin_polku(x, z))
		for t: Rect2 in o.get("tasainen", []):
			h *= smoothstep(0.0, 6.0, _suorakaiteeseen(t, x, z, 1.0))
	for v: Dictionary in _vedet:
		var d := veteen(v, x, z)
		h *= smoothstep(0.0, 7.0, d)
		if d < 0.1:
			h = minf(h, -float(v.get("syv", 0.9)) * smoothstep(0.1, -float(v.get("ranta", 1.4)), d))
	return h


func _pinta(x: float, z: float) -> Array:
	var r := ulkona(x, z)
	var n := _k.get_noise_2d(x * 2.6, z * 2.6)
	var a: Array = o.get("nurmi", NURMI)
	var m: Array = o.get("metsa_maa", METSA)
	var ca: Color = a[0]
	var cb: Color = a[1]
	var s := float(a[2])
	var t := smoothstep(0.0, 5.0, r + n * 3.0)
	ca = ca.lerp(m[0], t)
	cb = cb.lerp(m[1], t)
	s = lerpf(s, m[2], t)
	for l: Array in o.get("laikut", []):
		var q := (Vector2(x, z) - (l[0] as Vector2)) / (l[1] as Vector2)
		t = 1.0 - smoothstep(0.82, 1.12, q.length() + n * 0.22)
		ca = ca.lerp(l[2][0], t)
		cb = cb.lerp(l[2][1], t)
		s = lerpf(s, l[2][2], t)
	for q: Array in _polut:
		var d := polkuun(q, Vector2(x, z))
		if d > 0.8:
			continue
		var kova: bool = q[2] == ASFALTTI
		t = 1.0 - (smoothstep(-0.02, 0.1, d) if kova else smoothstep(-0.22, 0.3, d + n * 0.25))
		ca = ca.lerp(q[2][0], t)
		cb = cb.lerp(q[2][1], t)
		s = lerpf(s, q[2][2], t)
	for v: Dictionary in _vedet:
		var d := veteen(v, x, z)
		if d > 0.9:
			continue
		var p: Array = v.get("pohja", MUTA)
		t = 1.0 - smoothstep(-0.1, 0.7, d + n * 0.2)
		var tumma := 1.0 - 0.45 * smoothstep(0.0, -1.6, d)
		ca = ca.lerp((p[0] as Color) * tumma, t)
		cb = cb.lerp((p[1] as Color) * tumma, t)
		s = lerpf(s, p[2], t)
	return [ca, cb, s]


# --- Maaverkko ja vesi ------------------------------------------------------------------------------------------------

## Verkon viivat: 0,3 m välein kulkualueella ja sen reunoilla, siitä ulospäin harvenevasti.
static func _viivat(tiheys: float, alku: float, loppu: float, puoli: float) -> PackedFloat32Array:
	var ulos := PackedFloat32Array()
	var x := puoli + 2.4
	var vali := tiheys
	while x < maxf(absf(alku), loppu):
		x += vali
		vali = minf(vali * 1.13, 3.2)
		ulos.append(x)
	var out := PackedFloat32Array()
	for i in range(ulos.size() - 1, -1, -1):
		if -ulos[i] >= alku - 3.0:
			out.append(-ulos[i])
	var n := int(ceil((puoli + 2.4) * 2.0 / tiheys))
	for i in n + 1:
		out.append(-(puoli + 2.4) + (puoli + 2.4) * 2.0 * i / n)
	for u in ulos:
		if u <= loppu + 3.0:
			out.append(u)
	return out


func _maa(isa: Node3D) -> void:
	var xs := _viivat(0.3, ULOTTUVUUS.position.x, ULOTTUVUUS.end.x, half.x)
	var zs := _viivat(0.3, ULOTTUVUUS.position.y, ULOTTUVUUS.end.y, half.y)
	var w := xs.size()
	var rivit: Array = []
	rivit.resize(zs.size())
	var laske := func(j: int) -> void:
		var v := PackedVector3Array()
		var c := PackedColorArray()
		var c0 := PackedFloat32Array()
		for x in xs:
			var m := _pinta(x, zs[j])
			var cb: Color = (m[1] as Color).srgb_to_linear()
			v.append(Vector3(x, korkeus(x, zs[j]), zs[j]))
			c.append((m[0] as Color).srgb_to_linear())
			c0.append_array([cb.r, cb.g, cb.b, m[2]])
		rivit[j] = [v, c, c0]
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(laske, zs.size(), -1, true, "retken maasto"))
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var c0 := PackedFloat32Array()
	for t: Array in rivit:
		v.append_array(t[0])
		c.append_array(t[1])
		c0.append_array(t[2])
	var n := PackedVector3Array()
	n.resize(v.size())
	var idx := PackedInt32Array()
	for j in zs.size():
		for i in w:
			var k := j * w + i
			var dx := v[k + (1 if i < w - 1 else 0)] - v[k - (1 if i > 0 else 0)]
			var dz := v[k + (w if j < zs.size() - 1 else 0)] - v[k - (w if j > 0 else 0)]
			n[k] = dz.cross(dx).normalized()
			if j < zs.size() - 1 and i < w - 1:
				idx.append_array([k, k + 1, k + w, k + 1, k + w + 1, k + w])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_CUSTOM0] = c0
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mi := MeshInstance3D.new()
	mi.name = "Maa"
	mi.mesh = am
	mi.material_override = B.shader_mat("res://shaders/ground_blend.gdshader", {"bump": 0.4})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	isa.add_child(mi)


func _vesi(isa: Node3D, v: Dictionary) -> void:
	var r: Rect2 = (v["alue"] as Rect2).grow(0.5 + float(v.get("mutka", 0.4)))
	var pm := PlaneMesh.new()
	pm.size = r.size
	var mi := MeshInstance3D.new()
	mi.name = "Vesi"
	mi.mesh = pm
	mi.position = Vector3(r.get_center().x, float(v.get("y", -0.12)), r.get_center().y)
	var vaahto := isa.global_position.z + (v["alue"] as Rect2).end.y - 0.4 if v.get("vaahto", false) else -10000.0
	mi.material_override = B.shader_mat("res://shaders/mini_vesi.gdshader", {"ranta_z": vaahto, "syva": v.get("syva", Color(0.06, 0.17, 0.2)),
		"taivas": v.get("taivas", Color(0.46, 0.6, 0.7)), "lapi": v.get("lapi", 0.4), "aalto": v.get("aalto", 0.5), "korkeus": v.get("aallokko", 0.8)})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	isa.add_child(mi)


# --- Kasvit ja kivet --------------------------------------------------------------------------------------------------

func _tyhjassa(x: float, z: float, vara := 0.0) -> bool:
	for r: Rect2 in o.get("tyhjat", []):
		if r.grow(vara).has_point(Vector2(x, z)):
			return true
	return false


## Näkeekö pelikamera kohdan yli pelaajaan (kulkualueen edusta +Z:ssa ja reunat): sinne ei tule puita.
func _kameran_tiella(x: float, z: float) -> bool:
	return z > -half.y and absf(x) < half.x + (2.5 if z < half.y + 1.0 else 7.0)


func _metsa(isa: Node3D) -> void:
	var puut: Array = []
	for t: Array in o.get("puut", []):
		puut.append({"pos": Vector3(t[0], t[4] if t.size() > 4 else korkeus(t[0], t[1]) - 0.05, t[1]), "h": float(t[2]), "sp": int(t[3])})
	var m: Dictionary = o.get("metsa", {})
	var osuudet: Vector3 = m.get("osuudet", Vector3(0.5, 0.35, 0.15))
	var h: Vector2 = m.get("h", Vector2(7.0, 13.0))
	var alue: Rect2 = m.get("alue", Rect2(-62.0, -56.0, 124.0, 84.0))
	var yritys := 0
	var n := int(m.get("n", 130)) + puut.size()
	while puut.size() < n and yritys < 6000:
		yritys += 1
		var x := _rng.randf_range(alue.position.x, alue.end.x)
		var z := _rng.randf_range(alue.position.y, alue.end.y)
		if yritys % 3 == 0:  # tiheämpi reunametsä kulkualueen takana
			x = _rng.randf_range(-half.x - 14.0, half.x + 14.0)
			z = _rng.randf_range(-half.y - 16.0, -half.y - 1.5)
		if ulkona(x, z) < 1.5 or _kameran_tiella(x, z) or lahin_vesi(x, z) < 1.2 or lahin_polku(x, z) < 1.4 or _tyhjassa(x, z, 1.8):
			continue
		var ei := false
		for r: Rect2 in m.get("pois", []):
			ei = ei or r.has_point(Vector2(x, z))
		for p: Dictionary in puut:
			ei = ei or Vector2(p.pos.x - x, p.pos.z - z).length() < 1.7
		if ei:
			continue
		var a := _rng.randf()
		var sp: int = Forest.PINE if a < osuudet.x else (Forest.SPRUCE if a < osuudet.x + osuudet.y else Forest.BIRCH)
		puut.append({"pos": Vector3(x, korkeus(x, z) - 0.08, z), "h": _rng.randf_range(h.x, h.y), "sp": sp})
	if puut.is_empty():
		return
	var f := Forest.new()
	f.name = "Metsa"
	isa.add_child(f)
	f.load_list(puut, int(o.get("siemen", 7)))


func _tupas(x: float, z: float, koko: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(koko), Vector3(x, korkeus(x, z) - 0.015, z))


## Vapaa kasvipaikka: ei polulla, vedessä, talon alla eikä soralaikulla.
func _vapaa(x: float, z: float, vara := 0.05) -> bool:
	if lahin_vesi(x, z) < 0.25 or lahin_polku(x, z) < vara or _tyhjassa(x, z):
		return false
	for l: Array in o.get("laikut", []):
		if l.size() > 3 and l[3]:
			continue
		if ((Vector2(x, z) - (l[0] as Vector2)) / (l[1] as Vector2)).length() < 1.05:
			return false
	return true


func _kasvit(isa: Node3D) -> void:
	var mm: Node3D = Lavaste.Maisema.new()
	mm._rng.seed = _rng.randi()
	var tiheys := float(o.get("ruoho", 5.0))
	var rh := float(o.get("ruoho_h", 0.16))
	var kohdat: Array[Transform3D] = []
	for i in int(half.x * half.y * 4.0 * tiheys):
		var x := _rng.randf_range(-half.x, half.x)
		var z := _rng.randf_range(-half.y, half.y)
		if _vapaa(x, z):
			var k := rh * _rng.randf_range(0.55, 1.4)
			kohdat.append(_tupas(x, z, Vector3(rh * 1.7, k, rh * 1.7)))
	for i in int(o.get("reunaheina", 2600)):  # pitempää heinää reunoilla
		var x := _rng.randf_range(-half.x - 9.0, half.x + 9.0)
		var z := _rng.randf_range(-half.y - 11.0, half.y + 5.0)
		if ulkona(x, z) < 0.2 or not _vapaa(x, z, 0.2) or _k.get_noise_2d(x * 1.5, z * 1.5) < -0.1:
			continue
		var k := _rng.randf_range(0.22, 0.5) * smoothstep(-0.2, 2.5, ulkona(x, z))
		if k > 0.06:
			kohdat.append(_tupas(x, z, Vector3(0.6, k, 0.6)))
	Lavaste._monta(isa, mm._tupas_mesh(), kohdat, B.shader_mat("res://shaders/mini_ruoho.gdshader",
		{"tyvi": o.get("ruoho_tyvi", Color(0.14, 0.23, 0.07)), "karki": o.get("ruoho_karki", Color(0.46, 0.54, 0.23)), "tuuli": 0.05}))
	for q: Array in o.get("kukat", []):
		var a: Rect2 = q[1]
		var kk: Array[Transform3D] = []
		for i in int(q[2]):
			var x := _rng.randf_range(a.position.x, a.end.x)
			var z := _rng.randf_range(a.position.y, a.end.y)
			if _vapaa(x, z, 0.15):
				kk.append(_tupas(x, z, Vector3.ONE * _rng.randf_range(0.65, 1.05)))
		Lavaste._monta(isa, mm._kukka_mesh(q[0]), kk, B.vcol_srgb_mat())
	mm.free()
	var varvut: Array[Transform3D] = []
	for i in int(o.get("varvut", 1500)):
		var x := _rng.randf_range(-half.x - 13.0, half.x + 13.0)
		var z := _rng.randf_range(-half.y - 15.0, half.y + 5.0)
		if ulkona(x, z) < 1.2 or not _vapaa(x, z, 0.5) or _k.get_noise_2d(x * 1.5, z * 1.5) > 0.15:
			continue
		var k := _rng.randf_range(0.8, 1.3)
		varvut.append(_tupas(x, z, Vector3(k, k * _rng.randf_range(0.8, 1.1), k)))
	if not varvut.is_empty():
		var kei: Node3D = Keisari.new()
		kei._rng.seed = 5
		Lavaste._monta(isa, kei._varpu_mesh(), varvut, B.vcol_srgb_mat())
		kei.free()


func _kivet(isa: Node3D) -> void:
	var n := int(o.get("kivet", 24))
	for laji in 3:
		var kohdat: Array[Transform3D] = []
		for i in n / 3:
			var x := _rng.randf_range(-half.x - 10.0, half.x + 10.0)
			var z := _rng.randf_range(-half.y - 14.0, half.y + 4.0)
			var r := _rng.randf_range(0.14, 0.42)
			if ulkona(x, z) < 0.4 or lahin_polku(x, z) < r + 0.1 or _tyhjassa(x, z, 0.5):
				continue
			if (o.get("kivettomat", []) as Array).any(func(q: Rect2) -> bool: return q.has_point(Vector2(x, z))):
				continue
			kohdat.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(r, r * _rng.randf_range(0.6, 0.9), r)), Vector3(x, korkeus(x, z) + r * 0.1, z)))
		if not kohdat.is_empty():
			var mi := Lavaste._monta(isa, B.kivi_mesh(laji, 1.0), kohdat, kivipinta())
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Taivaanranta: tasainen metsämaa verkon ympärillä ja kaksi sahalaitaista metsänreunaa, joiden yllä alkaa taivas.
func _taivaanranta(isa: Node3D) -> void:
	var avoin: Vector2 = o.get("avoin", Vector2.ZERO)
	var selka := float(o.get("selka", 0.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	const N := 720
	for kerros: Array in [[92.0, 11.0, Color(0.105, 0.165, 0.085)], [170.0, 20.0, Color(0.2, 0.28, 0.24)]]:
		var ed := Vector3.ZERO
		var ed_h := 0.0
		for i in N + 1:
			var a := TAU * i / N
			var u := Vector2(sin(a), cos(a))
			var r: float = kerros[0]
			var h: float = float(kerros[1]) * (0.78 + 0.25 * _k.get_noise_2d(u.x * 60.0, u.y * 60.0) + 0.25 * _k.get_noise_2d(u.x * 14.0, u.y * 14.0))
			h *= 1.0 if i % 2 == 0 else rng.randf_range(0.55, 0.85)  # latva ja väli
			if avoin != Vector2.ZERO:
				var t := smoothstep(0.02, 0.2, u.dot(avoin.normalized()))
				if selka <= 0.0 and t > 0.0:
					ed_h = -1.0
					ed = Vector3(u.x * r, 0, u.y * r)
					continue
				if t > 0.0:
					r = lerpf(r, selka + (float(kerros[0]) - 92.0), t)
			var p := Vector3(u.x * r, 0, u.y * r)
			if i > 0 and ed_h >= 0.0:
				var c: Color = kerros[2]
				for q: Array in [[ed, 0.0], [p, 0.0], [p, h], [ed, 0.0], [p, h], [ed, ed_h]]:
					st.set_normal(Vector3(-u.x, 0.9, -u.y).normalized())
					st.set_color(c * (1.0 if float(q[1]) > 0.0 else 0.72))
					st.add_vertex((q[0] as Vector3) + Vector3(0, float(q[1]) - 0.4, 0))
			ed = p
			ed_h = h
	var mi := MeshInstance3D.new()
	mi.name = "Taivaanranta"
	mi.mesh = st.commit()
	var m := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	isa.add_child(mi)
	# Maa verkon reunasta metsänrantaan neljänä kaistaleena (järven puolelta pois).
	var g := ULOTTUVUUS
	for q: Rect2 in [Rect2(-190, -190, 190.0 + g.position.x, 380), Rect2(g.end.x, -190, 190.0 - g.end.x, 380),
			Rect2(g.position.x, -190, g.size.x, 190.0 + g.position.y), Rect2(g.position.x, g.end.y, g.size.x, 190.0 - g.end.y)]:
		if avoin != Vector2.ZERO:
			if avoin.y < 0.0:  # vesi alkaa kohdasta z = ranta
				var ranta := float(o.get("ranta_z", 0.0))
				if q.end.y <= ranta + 0.1:
					continue
				var y0 := maxf(q.position.y, ranta)
				q = Rect2(q.position.x, y0, q.size.x, q.end.y - y0)
		var pl := Lavaste.pinta(isa, q.size, Vector3(q.get_center().x, -0.3, q.get_center().y), METSA[0], METSA[1])
		pl.name = "Metsamaa"


# --- Paikkojen yhteisiä osia ------------------------------------------------------------------------------------------

static func kivipinta(savy := Color(0.5, 0.49, 0.47), sammal := 0.5) -> ShaderMaterial:
	return B.shader_mat("res://shaders/kallio.gdshader", {"savy": savy, "sammal": sammal})


## Luonnonkivi: p = tyven keskikohta, koko = puolikkaat (x, korkeus, z).
static func kivi(isa: Node3D, p: Vector3, koko: Vector3, laji := 0, kierto := 0.0, savy := Color(0.5, 0.49, 0.47), sammal := 0.35) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = B.kivi_mesh(laji, 1.0)
	mi.transform = Transform3D(Basis(Vector3.UP, kierto) * Basis.from_scale(koko), p + Vector3(0, koko.y * 0.55, 0))
	mi.material_override = kivipinta(savy, sammal)
	isa.add_child(mi)
	return mi


## Tie (asfaltti) keskiviivoineen: maaverkon polku antaa pinnan, tästä tulevat katkoviiva ja reunaviivat. Tie kulkee x-suunnassa.
static func tieviivat(isa: Node3D, x0: float, x1: float, z: float, leveys: float) -> void:
	var valk := Color(0.86, 0.85, 0.8)
	var x := x0
	while x < x1:
		B.mesh(isa, B.boxm(Vector3(1.5, 0.008, 0.1)), Vector3(x + 0.75, 0.004, z), valk).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		x += 4.5
	for s: float in [-1.0, 1.0]:
		B.mesh(isa, B.boxm(Vector3(x1 - x0, 0.008, 0.1)), Vector3((x0 + x1) / 2.0, 0.004, z + s * (leveys / 2.0 - 0.18)), valk).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
