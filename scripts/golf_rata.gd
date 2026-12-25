extends Node3D
## Golfrata maailmassa (golf_game.gd pelaa, rikos/porukka_golf.gd rakentaa Neittävälle): väylät, griinit, tiit, liput ja
## kyltit oikean maaston päälle sekä pallon fysiikan tarvitsema maa (golf_fysiikka.gd): korkeus, pinta, vesi, puut ja seinät.
## Solmu on isännän (mokki.gd tai vaala.gd) lapsi origossa, joten kaikki paikat ovat isännän paikallisia koordinaatteja.
##
## Korkeus: maasto luetaan kerran ruudukkoon (sama kolmiointi kuin maastoverkossa). Griini ja tii ovat tasanteita (maastoon
## sovitettu taso, reunat loiventuvat maastoon), väylä kulkee LIFT maaston yllä. Pallo, jalat ja verkot lukevat saman maa():n.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Mallit := preload("res://scripts/golf_mallit.gd")
const Pelto := preload("res://scripts/kaisua_pelto.gd")
const Leiri := preload("res://scripts/laavu_porukka.gd")

const LIFT := 0.05
const RUUTU := 2.0  # korkeusruudukko = maastoverkon kärkiväli
const REUNA := 46.0  # ruudukko ulottuu näin kauas väylästä
const TII_R := 1.7

## Neittävä Golf: kolme reikää Kaisuan kesantopelloilla (OSM 1074850766 ja 1074850767, mokin paikallinen kehys), välissä oikea
## lampi (OSM 1074446610) ja kolmannella navetan nurkka. Par 11.
const NEITTAVA := {"nimi": "Neittävä Golf", "vapaat": [[Vector2(-420.5, 400.5), 2.6]], "vaylat": [
	{"nimi": "Kesanto", "par": 3, "tii": Vector2(-430, 397), "kuppi": Vector2(-524, 378), "linja": [Vector2(-462, 391), Vector2(-500, 383)],
		"leveys": 15.0, "griini": 7.5},
	{"nimi": "Lammen yli", "par": 4, "tii": Vector2(-538, 396), "kuppi": Vector2(-676, 364), "linja": [Vector2(-642, 371)],
		"leveys": 15.0, "griini": 7.5, "alku": Vector2(-630, 374)},
	{"nimi": "Navetan nurkka", "par": 4, "tii": Vector2(-706, 408), "kuppi": Vector2(-512, 297),
		"linja": [Vector2(-660, 378), Vector2(-608, 349), Vector2(-556, 334), Vector2(-528, 313)], "leveys": 14.0, "griini": 7.5},
]}

var data: Dictionary
var nyt := 0  # pelattava väylä
var kuppi := Vector3.ZERO
var puuruudut := {}  # nykyisen väylän puut: Vector2i(4 m) -> [Vector4(x, y, z, pituus)]
var metsat: Array = []  # forest.gd-solmut
var ohita: Array = []  # RID:t, joihin pallo ei osu (hahmot)
var tuuli := Vector3.ZERO
var pinta_ulko := Callable()  # (x, z) -> pinnan nimi väylän ulkopuolella; tyhjä = raffi pellolla, muuten metsä
var _maa0: Callable
var _vesi0: Callable
var _pelto: Callable
var _ruudukot: Array = []  # väylittäin {o: Vector2, nx, nz, h: PackedFloat32Array, vesi: PackedByteArray}
var _tasanteet: Array = []  # väylittäin [{c, r, a, bx, bz}, ...] (griini, tii)
var _linjat: Array = []  # väylittäin pehmennetty keskilinja [PackedVector2Array]
var _viirit: Array = []


## maa(x, z) -> y maastoverkossa, vesi(x, z) -> vedenpinnan y tai -INF, pelto(Vector2) -> bool.
func setup(d: Dictionary, maa_fn: Callable, vesi_fn := Callable(), pelto_fn := Callable(), metsa: Array = []) -> void:
	data = d
	_maa0 = maa_fn
	_vesi0 = vesi_fn
	_pelto = pelto_fn
	metsat = metsa
	for i in vaylia():
		_linjat.append(_pehmenna(i))
		_ruudukot.append(_lue_maasto(i))
		_tasanteet.append(_tee_tasanteet(i))
	valitse(0)


## Sama kuin setup, mutta väylä ruutua kohden (maaston luku noin 70 ms väylältä): peli ei jää jumiin.
func setup_vaiheittain(d: Dictionary, maa_fn: Callable, vesi_fn: Callable, pelto_fn: Callable, metsa: Array) -> void:
	data = d
	_maa0 = maa_fn
	_vesi0 = vesi_fn
	_pelto = pelto_fn
	metsat = metsa
	for i in vaylia():
		_linjat.append(_pehmenna(i))
		_ruudukot.append(_lue_maasto(i))
		await get_tree().process_frame
		_tasanteet.append(_tee_tasanteet(i))
		await get_tree().process_frame
	valitse(0)


func vaylia() -> int:
	return (data.vaylat as Array).size()


func vayla(i := -1) -> Dictionary:
	return data.vaylat[nyt if i < 0 else i]


func par_yht() -> int:
	var s := 0
	for v: Dictionary in data.vaylat:
		s += int(v.par)
	return s


func valitse(i: int) -> void:
	nyt = i
	var k: Vector2 = vayla().kuppi
	kuppi = Vector3(k.x, maa(k.x, k.y), k.y)
	puuruudut.clear()
	var g: Dictionary = _ruudukot[i]
	var kesk := Vector2(g.o) + Vector2(g.nx - 1, g.nz - 1) * RUUTU * 0.5
	var sade := Vector2(g.nx, g.nz).length() * RUUTU * 0.5
	for f: Node3D in metsat:
		if not is_instance_valid(f) or not f.has_method("trunks_near"):
			continue
		for t: Vector4 in f.trunks_near(to_global(Vector3(kesk.x, 0, kesk.y)), sade, 2.5):
			var l := to_local(Vector3(t.x, t.y, t.z))
			var u := Vector4(l.x, l.y, l.z, t.w)
			var ulottuma := minf(t.w * 0.11, 1.9)
			for a in range(floori((l.x - ulottuma) / 4.0), floori((l.x + ulottuma) / 4.0) + 1):
				for b in range(floori((l.z - ulottuma) / 4.0), floori((l.z + ulottuma) / 4.0) + 1):
					puuruudut.get_or_add(Vector2i(a, b), []).append(u)


func tii_paikka(i := -1) -> Vector3:
	var t: Vector2 = vayla(i).tii
	return Vector3(t.x, maa(t.x, t.y), t.y)


## Väylän pituus keskilinjaa pitkin (m).
func pituus(i := -1) -> float:
	var v := vayla(i)
	var s := 0.0
	var p: Vector2 = v.tii
	for q: Vector2 in (v.linja as Array) + [v.kuppi]:
		s += p.distance_to(q)
		p = q
	return s


## Lyöntisuunnan kohde pisteestä p: kuppi, jos se on lähellä tai suoraan näkyvissä, muuten keskilinjan mutka.
func kohde(p: Vector3, yli: float) -> Vector3:
	var v := vayla()
	var q := Vector2(p.x, p.z)
	var k: Vector2 = v.kuppi
	if q.distance_to(k) <= yli or not bool(v.get("mutka", (v.linja as Array).size() > 2)):
		return kuppi
	# Kauimmainen keskilinjan piste, jonne maila yltää.
	var l: PackedVector2Array = _linjat[nyt]
	for i in range(l.size() - 1, -1, -1):
		if q.distance_to(l[i]) <= yli and l[i].distance_to(k) < q.distance_to(k):
			return Vector3(l[i].x, maa(l[i].x, l[i].y), l[i].y)
	return kuppi


# --- Maa fysiikalle ---------------------------------------------------------------------------------------------------

func maa(x: float, z: float) -> float:
	var g: Dictionary = _ruudukot[nyt]
	var fx: float = (x - g.o.x) / RUUTU
	var fz: float = (z - g.o.y) / RUUTU
	var i := floori(fx)
	var j := floori(fz)
	var y: float
	if i < 0 or j < 0 or i >= g.nx - 1 or j >= g.nz - 1:
		y = _maa0.call(x, z)
	else:
		fx -= i
		fz -= j
		var h: PackedFloat32Array = g.h
		var k: int = j * g.nx + i
		var a := h[k]
		var c := h[k + g.nx + 1]
		if fx > fz:  # kolmion lävistäjä (0,0)-(1,1) kuten maastoverkossa
			y = a + (h[k + 1] - a) * fx + (c - h[k + 1]) * fz
		else:
			y = a + (h[k + g.nx] - a) * fz + (c - h[k + g.nx]) * fx
	y += LIFT * _peitto(x, z)
	for t: Dictionary in _tasanteet[nyt]:
		var d := Vector2(x - t.c.x, z - t.c.y).length()
		if d < t.r * 1.25:
			y = lerpf(y, t.a + t.bx * (x - t.c.x) + t.bz * (z - t.c.y), 1.0 - smoothstep(t.r, t.r * 1.25, d))
	return y


## Väylän peitto 0..1: LIFT-nosto loivenee metrin matkalla reunan yli, ettei reunassa ole porrasta.
func _peitto(x: float, z: float) -> float:
	return 1.0 - smoothstep(0.0, 1.2, vayla_sd(Vector2(x, z)))


func vesi(x: float, z: float) -> float:
	if not _vesi0.is_valid():
		return -INF
	var g: Dictionary = _ruudukot[nyt]
	var i := floori((x - g.o.x) / RUUTU)
	var j := floori((z - g.o.y) / RUUTU)
	if i < 0 or j < 0 or i >= g.nx or j >= g.nz or g.vesi[j * g.nx + i] > 0:
		return _vesi0.call(x, z)
	return -INF


func pinta(x: float, z: float) -> String:
	var p := Vector2(x, z)
	var v := vayla()
	if p.distance_to(v.kuppi) < v.griini:
		return "griini"
	if p.distance_to(v.tii) < TII_R:
		return "tii"
	if vayla_sd(p) < 0.0:
		return v.get("vaylapinta", "vayla")
	if pinta_ulko.is_valid():
		return pinta_ulko.call(x, z)
	return "raffi" if _pelto.is_valid() and _pelto.call(p) else "metsa"


## Etumerkillinen etäisyys väylän reunaan (alle 0 = väylällä).
func vayla_sd(p: Vector2, i := -1) -> float:
	var l: PackedVector2Array = _linjat[nyt if i < 0 else i]
	var d := INF
	for k in l.size() - 1:
		d = minf(d, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, l[k], l[k + 1])))
	return sqrt(d) - float(vayla(i).leveys) * 0.5


## Rakennuksen seinä pallon tiellä (fysiikkamaailman staattiset kappaleet, ei maastoa).
func este(a: Vector3, b: Vector3) -> Dictionary:
	if not is_inside_tree() or a.distance_squared_to(b) < 0.0001:
		return {}
	var q := PhysicsRayQueryParameters3D.create(to_global(a), to_global(b))
	q.exclude = ohita
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty() or absf((r.normal as Vector3).y) > 0.6:  # myös maaston kolmio alapuolelta
		return {}  # maasto ja tasaiset pinnat hoitaa korkeusmalli
	var o: Object = r.collider
	return {"position": to_local(r.position), "normal": (global_basis.inverse() * (r.normal as Vector3)).normalized(),
		"mika": String((o as Node).name) if o is Node else "", "solmu": o}


# --- Maaston luku ja tasanteet ----------------------------------------------------------------------------------------

func _pehmenna(i: int) -> PackedVector2Array:
	var v: Dictionary = data.vaylat[i]
	var pts := PackedVector2Array([v.get("alku", (v.tii as Vector2).lerp((v.linja as Array)[0] if not (v.linja as Array).is_empty() else v.kuppi, 0.12))])
	for q: Vector2 in v.linja:
		if q.distance_to(pts[-1]) > 1.0:
			pts.append(q)
	pts.append(v.kuppi)
	for kierros in 2:  # Chaikin: mutkat pyöristyvät
		var u := PackedVector2Array([pts[0]])
		for k in pts.size() - 1:
			u.append(pts[k].lerp(pts[k + 1], 0.25))
			u.append(pts[k].lerp(pts[k + 1], 0.75))
		u.append(pts[-1])
		pts = u
	return pts


func _lue_maasto(i: int) -> Dictionary:
	var v: Dictionary = data.vaylat[i]
	var bb := Rect2(v.tii, Vector2.ZERO).expand(v.kuppi)
	for q: Vector2 in v.linja:
		bb = bb.expand(q)
	bb = bb.grow(REUNA)
	var o := (bb.position / RUUTU).floor() * RUUTU
	var nx := int(ceil(bb.size.x / RUUTU)) + 2
	var nz := int(ceil(bb.size.y / RUUTU)) + 2
	var h := PackedFloat32Array()
	h.resize(nx * nz)
	var w := PackedByteArray()
	w.resize(nx * nz)
	for j in nz:
		for k in nx:
			h[j * nx + k] = _maa0.call(o.x + k * RUUTU, o.y + j * RUUTU)
	if _vesi0.is_valid():
		for j in nz:
			for k in nx:
				if float(_vesi0.call(o.x + k * RUUTU, o.y + j * RUUTU)) > -1000.0:
					for dj in range(-1, 2):  # naapuriruudut: rantaviiva kysytään tarkasti
						for dk in range(-1, 2):
							if j + dj >= 0 and k + dk >= 0 and j + dj < nz and k + dk < nx:
								w[(j + dj) * nx + k + dk] = 1
	return {"o": o, "nx": nx, "nz": nz, "h": h, "vesi": w}


## Taso maastoon pienimmän neliösumman mukaan; nostetaan niin, ettei maasto puhkaise sitä.
func _tee_tasanteet(i: int) -> Array:
	var v: Dictionary = data.vaylat[i]
	var ulos: Array = []
	for e: Array in [[v.kuppi, float(v.griini), 1.0], [v.tii, TII_R, 0.0]]:
		var c: Vector2 = e[0]
		var r: float = e[1]
		var n := 0
		var sh := 0.0
		var sxx := 0.0
		var sxh := 0.0
		var szh := 0.0
		for a in range(-6, 7):
			for b in range(-6, 7):
				var d := Vector2(a, b) / 6.0 * r
				if d.length() <= r:
					var h: float = _maa0.call(c.x + d.x, c.y + d.y)
					n += 1
					sh += h
					sxx += d.x * d.x
					sxh += d.x * h
					szh += d.y * h
		var kerroin: float = e[2]  # tii on vaakasuora
		var bx := clampf(sxh / sxx, -0.035, 0.035) * kerroin
		var bz := clampf(szh / sxx, -0.035, 0.035) * kerroin
		var ylos := -INF
		for a in range(-6, 7):
			for b in range(-6, 7):
				var d := Vector2(a, b) / 6.0 * r
				if d.length() <= r:
					ylos = maxf(ylos, float(_maa0.call(c.x + d.x, c.y + d.y)) - bx * d.x - bz * d.y)
		ulos.append({"c": c, "r": r, "a": ylos + 0.03, "bx": bx, "bz": bz})
	return ulos


# --- Näkyvä rata ------------------------------------------------------------------------------------------------------

## Rakentaa näkyvän radan (väylät, griinit, liput, tiit ja pitkän heinän).
func rakenna() -> void:
	var ennen := nyt
	for i in vaylia():
		nyt = i
		_vaylaverkko(i)
		_griini(i)
		_tii(i)
		_raffi(i)
	nyt = ennen


## Sama osa kerrallaan ruutujen välissä.
func rakenna_vaiheittain() -> void:
	for i in vaylia():
		for f: Callable in [_vaylaverkko, _griini, _tii, _raffi]:
			var ennen := nyt
			nyt = i
			f.call(i)
			nyt = ennen
			await get_tree().process_frame


## Talkoiden niitto (golf_kohtaus.gd): ykkösväylästä on leikattu kaista-rajan vasen puoli ja kaistasta matka asti.
## kaikki = muutkin väylät, griinit, liput ja tiit näkyvissä (false: vain kesken oleva ykkönen).
func niitto(asti: float, kaista: float, _kaikki: bool) -> void:
	var m: ShaderMaterial = (get_node("Vayla1") as MeshInstance3D).material_override
	m.set_shader_parameter("asti", 1e6 if is_inf(asti) else asti)
	m.set_shader_parameter("kaista", 1e6 if is_inf(kaista) else kaista)
	for i in vaylia():
		for n: String in ["Griini", "Lippu", "Tiivarusteet", "Tii"]:
			var e := get_node_or_null("%s%d" % [n, i + 1])
			if e != null:
				(e as Node3D).visible = _kaikki or n == "Griini"


## Piste ja suunta keskilinjalla matkan s päässä alusta: [Vector2, Vector2].
static func pisteessa(l: PackedVector2Array, s: float) -> Array:
	for i in l.size() - 1:
		var d := l[i].distance_to(l[i + 1])
		if s <= d or i == l.size() - 2:
			return [l[i].lerp(l[i + 1], s / maxf(d, 0.001)), (l[i + 1] - l[i]).normalized()]
		s -= d
	return [l[-1], Vector2.RIGHT]


## Kävelypinta leikatulle nurmelle (pinnat ovat hieman maaston yllä). Pallo ei osu tähän: este() ohittaa loivat pinnat.
func _tormays(mi: MeshInstance3D) -> void:
	var body := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = mi.mesh.create_trimesh_shape()
	body.add_child(c)
	mi.add_child(body)


func _mat(laji: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/golf_nurmi.gdshader")
	m.set_shader_parameter("laji", laji)
	return m


## Väylä nauhana keskilinjaa pitkin: leikkuuraidat ajosuuntaan, reuna rispaantuu varjostimessa (UV.x -1..1).
func _vaylaverkko(i: int) -> void:
	var l: PackedVector2Array = _linjat[i]
	var lev := float(vayla(i).leveys) * 0.5
	# Tasavälein 1,5 m.
	var pts := PackedVector2Array([l[0]])
	var jaljella := 1.5
	for k in l.size() - 1:
		var a := l[k]
		var d := a.distance_to(l[k + 1])
		while d >= jaljella:
			a = a.move_toward(l[k + 1], jaljella)
			pts.append(a)
			d -= jaljella
			jaljella = 1.5
		jaljella -= d
	while pts.size() > 3 and pts[-1].distance_to(vayla(i).kuppi) < float(vayla(i).griini) * 0.75:
		pts.remove_at(pts.size() - 1)  # väylä loppuu griinin alle
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const POIKKI := 11
	var n := pts.size()
	for k in n:
		var t := (pts[mini(k + 1, n - 1)] - pts[maxi(k - 1, 0)]).normalized()
		var s := Vector2(-t.y, t.x)
		var paa := minf(float(k), float(n - 1 - k)) * 1.5 / lev  # päät pyöreiksi
		var w := lev * sqrt(1.0 - pow(1.0 - clampf(paa, 0.0, 1.0), 2.0)) if paa < 1.0 else lev
		for q in POIKKI:
			var u := lerpf(-1.0, 1.0, float(q) / (POIKKI - 1))
			var p := pts[k] + s * u * maxf(w, 0.05)
			st.set_uv(Vector2(u, k * 1.5))
			st.set_uv2(Vector2(u * w, 0))
			st.set_normal(_normaali(p))
			st.add_vertex(Vector3(p.x, maa(p.x, p.y), p.y))
	for k in n - 1:
		for q in POIKKI - 1:
			var a := k * POIKKI + q
			for e in [a, a + POIKKI, a + 1, a + 1, a + POIKKI, a + POIKKI + 1]:
				st.add_index(e)
	var mi := MeshInstance3D.new()
	mi.name = "Vayla%d" % (i + 1)
	mi.mesh = _oikein_pain(st.commit())
	mi.material_override = _mat(0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_tormays(mi)


func _normaali(p: Vector2) -> Vector3:
	const D := 0.6
	return Vector3(maa(p.x - D, p.y) - maa(p.x + D, p.y), 2.0 * D, maa(p.x, p.y - D) - maa(p.x, p.y + D)).normalized()


## Kolmiot ylöspäin (Godotissa etupuoli myötäpäivään): käännetään kierto, jos ensimmäinen kolmio katsoo alas.
static func _oikein_pain(m: ArrayMesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var s := 0.0
	for t in range(0, mini(ix.size(), 600), 3):
		s += (v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]]).y
	if s > 0.0:
		for t in range(0, ix.size(), 3):
			var x := ix[t + 1]
			ix[t + 1] = ix[t + 2]
			ix[t + 2] = x
		a[Mesh.ARRAY_INDEX] = ix
		var u := ArrayMesh.new()
		u.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return u
	return m


func _kiekko(c: Vector2, r: float, laji: float, nimi: String, nosto := 0.004) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var renkaita := maxi(int(r / 0.7), 3)
	const S := 40
	for k in renkaita + 1:
		var rr := r * 1.2 * float(k) / renkaita
		for q in S:
			var a := TAU * q / S
			var p := c + Vector2(cos(a), sin(a)) * rr
			st.set_uv(Vector2(rr / r, a))
			st.set_uv2(p - c)
			st.set_normal(_normaali(p))
			st.add_vertex(Vector3(p.x, maa(p.x, p.y) + nosto, p.y))
	for k in renkaita:
		for q in S:
			var a := k * S + q
			var b := k * S + (q + 1) % S
			for e in [a, b, a + S, b, b + S, a + S]:
				st.add_index(e)
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = _oikein_pain(st.commit())
	mi.material_override = _mat(laji)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_tormays(mi)
	return mi


func _griini(i: int) -> void:
	var v := vayla(i)
	var c: Vector2 = v.kuppi
	_kiekko(c, v.griini, 1.0, "Griini%d" % (i + 1), 0.008)
	var y := maa(c.x, c.y) + 0.008
	var k := Mallit.kuppi()
	k.position = Vector3(c.x, y, c.y)
	add_child(k)
	var lippu := Mallit.lippu(i + 1, [Color(0.95, 0.42, 0.08), Color(0.85, 0.15, 0.12), Color(0.16, 0.3, 0.7)][i % 3])
	lippu.name = "Lippu%d" % (i + 1)
	lippu.position = Vector3(c.x, y - 0.02, c.y)
	add_child(lippu)
	_viirit.append(lippu.get_node("Viiri"))


func lippu(i := -1) -> Node3D:
	return get_node_or_null("Lippu%d" % ((nyt if i < 0 else i) + 1))


## Tii: leikattu läntti, räsymatto pallon alla, tyhjät tölkit tiimerkkeinä ja väyläkyltti tolpassa.
func _tii(i: int) -> void:
	var v := vayla(i)
	var c: Vector2 = v.tii
	var d2 := (_linjat[i][0] as Vector2) - c
	var d := Vector3(d2.x, 0, d2.y).normalized()
	_kiekko(c, TII_R, 2.0, "Tii%d" % (i + 1), 0.006)
	var y := maa(c.x, c.y)
	var kehys := Node3D.new()
	kehys.name = "Tiivarusteet%d" % (i + 1)
	add_child(kehys)
	kehys.transform = Transform3D(Basis.looking_at(d, Vector3.UP), Vector3(c.x, y, c.y))  # -Z = lyöntisuunta
	var matto := MeshInstance3D.new()
	matto.name = "Rasymatto"
	matto.mesh = B.boxm(Vector3(0.62, 0.012, 1.3))
	matto.material_override = _mat(3.0)
	matto.position = Vector3(0, 0.0075, 0.1)
	kehys.add_child(matto)
	for s: float in [-1.0, 1.0]:
		var t: Node3D = Leiri.sandels()
		t.position = Vector3(s * 1.15, 0.0, -0.7)
		kehys.add_child(t)
	var tolppa := B.sign_pole(kehys, Vector3(-1.9, -0.05, -0.9), 1.35)
	var kyltti: Node3D = B.sign_plate(tolppa, "%d  %s\nPAR %d · %d m" % [i + 1, String(v.nimi).to_upper(), v.par, roundi(pituus(i))],
		Color(0.5, 0.36, 0.22), Color(0.97, 0.93, 0.82), 0.42, 40, Color(0.33, 0.22, 0.12), "funkis", {"laji": Kyltit.PUU, "otsikko": true})
	kyltti.position = Vector3(0, 1.12, 0.055)  # levy tolpan etupuolella
	tolppa.rotation.y = 0.35  # teksti (+Z) tiille päin


## Pitkä heinä väylän ja griinin ympärillä (MultiMesh, väylittäin): tihein reunassa, harvenee ulospäin.
func _raffi(i: int) -> void:
	if not _pelto.is_valid():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + i
	var v := vayla(i)
	var paikat: Array = []
	var l: PackedVector2Array = _linjat[i]
	var bb := Rect2(l[0], Vector2.ZERO)
	for p in l:
		bb = bb.expand(p)
	bb = bb.expand(v.tii).grow(26.0)
	var n := int(bb.get_area() * 1.7)
	for k in n:
		var p := bb.position + Vector2(rng.randf(), rng.randf()) * bb.size
		var d := vayla_sd(p, i)
		if d < 0.15 or d > 20.0 or rng.randf() < d / 24.0:
			continue
		if p.distance_to(v.tii) < TII_R * 1.25 + 0.3 or p.distance_to(v.kuppi) < float(v.griini) * 1.12 or not _pelto.call(p):
			continue
		if _vapaa(p) or _lahella_muuta(p, i) or (_vesi0.is_valid() and float(_vesi0.call(p.x, p.y)) > -1000.0):
			continue
		var k2 := lerpf(0.22, 0.5, clampf(d / 5.0, 0.0, 1.0)) * rng.randf_range(0.75, 1.3)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(0.5, 0.8), k2, rng.randf_range(0.5, 0.8)))
		paikat.append(Transform3D(b, Vector3(p.x, maa(p.x, p.y) - 0.02, p.y)))
	if paikat.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Pelto.tuft_mesh()
	mm.instance_count = paikat.size()
	for k in paikat.size():
		mm.set_instance_transform(k, paikat[k])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Raffi%d" % (i + 1)
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/golf_raffi.gdshader")
	m.set_shader_parameter("korsi", Pelto.atlas())
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 170.0
	add_child(mi)


## Radan rakennusten kohta (data "vapaat" [[paikka, säde]], esim. klubitalo): heinä ei kasva lattian läpi.
func _vapaa(p: Vector2) -> bool:
	for v: Array in data.get("vapaat", []):
		if p.distance_to(v[0]) < v[1]:
			return true
	return false


## Toisen väylän leikattu alue: raffia ei kasvateta naapurin griinille.
func _lahella_muuta(p: Vector2, i: int) -> bool:
	for k in vaylia():
		if k != i and (vayla_sd(p, k) < 0.2 or p.distance_to(vayla(k).tii) < TII_R * 1.3):
			return true
	return false


## Viirit tuuleen (peli kutsuu, kun tuuli vaihtuu; muuten loiva heilunta).
func _process(_dt: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var s := atan2(-tuuli.z, tuuli.x) if tuuli.length() > 0.2 else 0.6
	for k in _viirit.size():
		var v: Node3D = _viirit[k]
		if is_instance_valid(v):
			v.rotation.y = s + sin(t * 1.7 + k) * 0.18 + sin(t * 4.1 + k * 2.0) * 0.06
			v.rotation.z = -0.5 * clampf(1.0 - tuuli.length() / 3.0, 0.0, 1.0)
