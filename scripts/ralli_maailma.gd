extends Node3D
## Kartan jatko Vaalasta Jaalankaan rallia varten (ralli_game.gd): 14 km reitti torilta Asematietä, Vaalantietä ja valtatietä 22
## Ravintola Ihmeen pihaan. Kehys on sama kuin Vaalan 1:1-kartassa (vaala.gd, origo mökin osoitepisteessä, x itään, z etelään),
## joten pelin kylä jatkuu kartan reunalta tähän maastoon. Aineisto assets/ralli (tools/kartta/ralli.py): MML:n korkeusmalli ja
## maastotietokanta, OSM:n tieverkko, laserkeilattu metsä. Pellot, suot ja vedet maankäyttökoodeina kuten vaala.gd:ssä.
##
## Reitti r[i] = [x, y, z, puolileveys] 4 m välein. Tien poikkileikkaus on sama verkossa (_tie) ja ajopinnassa (pinta).

const B := preload("res://scripts/build.gd")
const Forest := preload("res://scripts/forest.gd")
const Ihme := preload("res://scripts/ralli_ihme.gd")
const Kappeli := preload("res://scripts/ralli_kappeli.gd")

const DIR := "res://assets/ralli/"
enum { FOREST, FIELD, BOG, WATER, YARD, SHOULDER, ROAD, RAIL }
const LOHKO := 32  # maastolohkon ruudut
const VAALAN_TIE_LOPPU := 157  # reitin näyte, johon pelin Vaalantie päättyy (tie.json): siitä eteenpäin tie on tämän solmun
const VAALA_REUNA := 22.0  # oma maasto alkaa näin paljon Vaalan ruudukon reunan sisäpuolelta
const PIENNAR := 1.3
const OJA := 4.2
const TIE_YLOS := 0.06  # asfaltti pohjan päällä (keskellä)
const PAL := {
	FOREST: [Color(0.28, 0.32, 0.17), Color(0.5, 0.48, 0.32), 0.0], FIELD: [Color(0.45, 0.5, 0.25), Color(0.6, 0.62, 0.32), 0.0],
	BOG: [Color(0.3, 0.33, 0.14), Color(0.48, 0.45, 0.21), 0.0], WATER: [Color(0.3, 0.3, 0.22), Color(0.42, 0.4, 0.3), 0.3],
	YARD: [Color(0.3, 0.42, 0.18), Color(0.42, 0.52, 0.24), 0.2], SHOULDER: [Color(0.42, 0.42, 0.28), Color(0.55, 0.52, 0.38), 0.7],
	ROAD: [Color(0.5, 0.46, 0.38), Color(0.62, 0.58, 0.48), 1.0], RAIL: [Color(0.35, 0.33, 0.3), Color(0.5, 0.47, 0.42), 1.0]}

var vaala: Node3D  # Vaalan maailma (vaala.gd) samassa kehyksessä tai null
var r: Array = []
var step := 4.0
var oma_alku := 0  # reitin ensimmäinen näyte, jossa tie on tämän solmun (muualla vaala.gd:n katu)
var jarvi := 122.7
var ihme := Vector2.ZERO
var ihme_solmu: Node3D
var talot: Array = []  # törmäys: [keskipiste, pitkä akseli, puolipituus, puolileveys]
var metsa: Node3D
var nimet: Array = []

var _nx := 0
var _nz := 0
var _x0 := 0.0
var _z0 := 0.0
var _c := 5.0
var _h := PackedFloat32Array()
var _codes := PackedByteArray()
var _near := PackedByteArray()
var _fnx := 0
var _fnz := 0
var _fx0 := 0.0
var _fz0 := 0.0
var _fc := 64.0
var _f := PackedFloat32Array()
var _fcodes := PackedByteArray()
var _data := {}
var _lohkot: Array = []  # [ci, cj] -> verkon taulukot (säikeissä)
var _tulos: Array = []
var _sivut := PackedVector3Array()  # reitin sivuvektorit


## Data muistiin (voi ajaa säikeessä).
func lataa() -> bool:
	var f := FileAccess.open(DIR + "maasto.bin", FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "RAL1":
		push_warning("Rallin kartta puuttuu: aja tools/kartta/ralli.py")
		return false
	_nx = f.get_32()
	_nz = f.get_32()
	_x0 = f.get_float()
	_z0 = f.get_float()
	_c = f.get_float()
	_fnx = f.get_32()
	_fnz = f.get_32()
	_fx0 = f.get_float()
	_fz0 = f.get_float()
	_fc = f.get_float()
	var pohja := f.get_float()
	var koot: Array[int] = []
	for i in 5:
		koot.append(f.get_32())
	var osa := func(i: int, raaka: int) -> PackedByteArray:
		return f.get_buffer(koot[i]).decompress(raaka, FileAccess.COMPRESSION_DEFLATE)
	_h = _pura(osa.call(0, _nx * _nz * 2), _nx, _nz, pohja)
	_codes = osa.call(1, _nx * _nz)
	_near = osa.call(2, _nx * _nz)
	_f = _pura(osa.call(3, _fnx * _fnz * 2), _fnx, _fnz, pohja)
	_fcodes = osa.call(4, _fnx * _fnz)
	_data = JSON.parse_string(FileAccess.get_file_as_string(DIR + "kartta.json"))
	r = _data.reitti
	step = _data.step
	jarvi = _data.jarvi
	ihme = Vector2(_data.ihme[0], _data.ihme[1])
	nimet = _data.nimet
	_sivut.resize(r.size())
	for i in r.size():
		var a: Array = r[maxi(i - 1, 0)]
		var b: Array = r[mini(i + 1, r.size() - 1)]
		var d := Vector2(b[0] - a[0], b[2] - a[2]).normalized()
		_sivut[i] = Vector3(-d.y, 0, d.x)  # oikealle ajosuunnassa
	if vaala != null:
		oma_alku = VAALAN_TIE_LOPPU
		# Vaalan ruudukon puolella tie nostetaan kylän maaston päälle (ruudukossa ei ole tätä tietä), reunan jälkeen ero häipyy.
		var nosto := PackedFloat32Array()
		nosto.resize(r.size())
		var ero := 0.0
		for i in range(oma_alku, mini(oma_alku + 220, r.size())):
			if vaalassa(r[i][0], r[i][2], 2.0):
				var y := -INF
				for s: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
					var q := _sivut[i] * s * (float(r[i][3]) + 0.4)
					y = maxf(y, vaala.h(float(r[i][0]) + q.x, float(r[i][2]) + q.z))
				ero = y + 0.05 - float(r[i][1])
				nosto[i] = ero
			else:
				ero = move_toward(ero, 0.0, 0.02)
				nosto[i] = ero
		for i in range(oma_alku, mini(oma_alku + 220, r.size())):
			var ka := 0.0
			var n := 0
			for k in range(maxi(i - 4, oma_alku), mini(i + 5, r.size())):
				ka = maxf(ka, nosto[k]) if k in [i - 1, i, i + 1] else ka
				n += 1
			r[i][1] += ka
		if B.diag():
			print("RALLI oma tie alkaa näytteestä %d (%.0f m)" % [oma_alku, oma_alku * step])
	return true


static func _pura(b: PackedByteArray, nx: int, nz: int, pohja: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(nx * nz)
	var q := 0
	for j in nz:
		var v := 0
		for i in nx:
			v += b.decode_s16(q * 2)
			out[q] = pohja + v * 0.02
			q += 1
	return out


func vaalassa(x: float, z: float, reuna := 0.0) -> bool:
	return vaala != null and x > vaala._x0 + reuna and z > vaala._z0 + reuna and x < vaala._x0 + (vaala._nx - 1) * vaala._cell - reuna \
		and z < vaala._z0 + (vaala._nz - 1) * vaala._cell - reuna


## Maaston korkeus (ei tien pinta).
func h(x: float, z: float) -> float:
	if vaalassa(x, z):
		return vaala.h(x, z)
	return _oma_h(x, z)


func _oma_h(x: float, z: float) -> float:
	var fx := (x - _x0) / _c
	var fz := (z - _z0) / _c
	var i := int(fx)
	var j := int(fz)
	if fx < 0.0 or fz < 0.0 or i >= _nx - 1 or j >= _nz - 1 or _near[j * _nx + i] == 0:
		return _kauko_h(x, z)
	var u := fx - i
	var v := fz - j
	var q := j * _nx + i
	if u + v <= 1.0:
		return _h[q] + (_h[q + 1] - _h[q]) * u + (_h[q + _nx] - _h[q]) * v
	return _h[q + _nx + 1] + (_h[q + _nx] - _h[q + _nx + 1]) * (1.0 - u) + (_h[q + 1] - _h[q + _nx + 1]) * (1.0 - v)


func _kauko_h(x: float, z: float) -> float:
	var fx := clampf((x - _fx0) / _fc, 0.0, _fnx - 1.001)
	var fz := clampf((z - _fz0) / _fc, 0.0, _fnz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var q := j * _fnx + i
	return lerpf(lerpf(_f[q], _f[q + 1], fx - i), lerpf(_f[q + _fnx], _f[q + _fnx + 1], fx - i), fz - j)


func koodi(x: float, z: float) -> int:
	if vaalassa(x, z):
		return vaala.code_at(x, z)
	var i := int(roundf((x - _x0) / _c))
	var j := int(roundf((z - _z0) / _c))
	return _codes[j * _nx + i] if i >= 0 and j >= 0 and i < _nx and j < _nz else FOREST


## Lähin reitin kohta vihjeen ympäriltä (haku säteellä n näytettä; n = 0 koko reitti): [indeksi desimaalina, sivuero m (+ oikealla)].
func reitilla(p: Vector3, vihje: int, n := 25) -> Array:
	var a := maxi(vihje - n, 0) if n > 0 else 0
	var b := mini(vihje + n, r.size() - 1) if n > 0 else r.size() - 1
	var bi := a
	var bd := INF
	for i in range(a, b + 1):
		var d := (p.x - float(r[i][0])) ** 2 + (p.z - float(r[i][2])) ** 2
		if d < bd:
			bd = d
			bi = i
	var s := _sivut[bi]
	var dx: float = p.x - float(r[bi][0])
	var dz: float = p.z - float(r[bi][2])
	return [clampf(bi + (dx * s.z - dz * s.x) / step, 0.0, r.size() - 1.0), dx * s.x + dz * s.z]


func kohta(f: float) -> Vector3:
	var i := clampi(int(f), 0, r.size() - 2)
	var u := clampf(f - i, 0.0, 1.0)
	return Vector3(lerpf(r[i][0], r[i + 1][0], u), lerpf(r[i][1], r[i + 1][1], u), lerpf(r[i][2], r[i + 1][2], u))


func suunta(f: float) -> Vector3:
	var s := _sivut[clampi(roundi(f), 0, r.size() - 1)]
	return Vector3(s.z, 0, -s.x)


func sivu(f: float) -> Vector3:
	return _sivut[clampi(roundi(f), 0, r.size() - 1)]


## Ajopinta: [korkeus, laji]. Laji: 0 asfaltti, 1 sora (piennar, sivutie), 2 nurmi ja pelto, 3 metsä ja suo, 4 vesi.
func pinta(p: Vector3, rk: Array) -> Array:
	var hw: float = r[int(rk[0])][3]
	var d := absf(rk[1])
	if vaalassa(p.x, p.z, VAALA_REUNA) and (rk[0] < oma_alku or d > hw + OJA):
		var y: float = vaala.h(p.x, p.z) + 0.07
		if d < hw + 0.8:
			return [y, 0]
		match int(vaala.drive_code(Vector3(p.x, y, p.z))):
			ROAD:
				return [y, 0]
			SHOULDER, RAIL:
				return [y, 1]
			FOREST, BOG:
				return [y, 3]
			WATER:
				return [y, 4]
		return [y, 2]
	var ty: float = kohta(rk[0]).y
	if d < hw:
		return [ty + TIE_YLOS * (1.0 - d / hw), 0]
	if d < hw + PIENNAR:
		return [ty - 0.06 * (d - hw) / PIENNAR, 1]
	if d < hw + OJA:
		return [maxf(ty - lerpf(0.06, 0.52, (d - hw - PIENNAR) / (OJA - PIENNAR)), h(p.x, p.z)), 2]
	var y2 := _oma_h(p.x, p.z)
	var k := koodi(p.x, p.z)
	return [y2, 4 if k == WATER else (3 if k in [FOREST, BOG] else (1 if k in [ROAD, RAIL] else 2))]


# --- Rakennus -------------------------------------------------------------------------------------------------------

## Vaiheet: [nimi, funktio]; kutsuja ajaa ne latausruudun takana.
func vaiheet() -> Array:
	return [["Maasto", _maasto_laske], ["Maasto", _maasto], ["Kaukomaasto", _kaukomaasto], ["Valtatie 22", _tie], ["Sivutiet", _sivutiet],
		["Talot", _rakenna_talot], ["Metsä", _metsa], ["Tienvarsi", _tienvarsi], ["Jaalangan Ihme", _ihme], ["Hautausmaa", _kappeli]]


func _maasto_laske() -> void:
	_lohkot.clear()
	for cj in range(0, _nz - 1, LOHKO):
		for ci in range(0, _nx - 1, LOHKO):
			var on := false
			for j in range(cj, mini(cj + LOHKO, _nz - 1) + 1, 8):
				for i in range(ci, mini(ci + LOHKO, _nx - 1) + 1, 8):
					on = on or _near[j * _nx + i] != 0
			if on:
				_lohkot.append([ci, cj])
	_tulos.resize(_lohkot.size())
	var lin := {}
	for c in PAL:
		lin[c] = [(PAL[c][0] as Color).srgb_to_linear(), (PAL[c][1] as Color).srgb_to_linear(), PAL[c][2]]
	var id := WorkerThreadPool.add_group_task(_lohko.bind(lin), _lohkot.size())
	WorkerThreadPool.wait_for_group_task_completion(id)


func _lohko(n: int, lin: Dictionary) -> void:
	var ci: int = _lohkot[n][0]
	var cj: int = _lohkot[n][1]
	var w := mini(LOHKO, _nx - 1 - ci) + 1
	var d := mini(LOHKO, _nz - 1 - cj) + 1
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var co := PackedColorArray()
	var cu := PackedFloat32Array()
	var ix := PackedInt32Array()
	v.resize(w * d)
	no.resize(w * d)
	co.resize(w * d)
	cu.resize(w * d * 4)
	for j in d:
		for i in w:
			var gi := ci + i
			var gj := cj + j
			var q := gj * _nx + gi
			var k := j * w + i
			var y := _h[q]
			var x := _x0 + gi * _c
			var z := _z0 + gj * _c
			if _codes[q] == WATER:
				y = minf(y, jarvi - 1.2) if y < jarvi + 1.0 else y - 0.6
			v[k] = Vector3(x, y, z)
			no[k] = Vector3(_h[maxi(q - 1, 0)] - _h[mini(q + 1, _h.size() - 1)], 2.0 * _c, _h[maxi(q - _nx, 0)] - _h[mini(q + _nx, _h.size() - 1)]).normalized()
			var e: Array = lin[_codes[q]]
			co[k] = e[0]
			cu[k * 4] = (e[1] as Color).r
			cu[k * 4 + 1] = (e[1] as Color).g
			cu[k * 4 + 2] = (e[1] as Color).b
			cu[k * 4 + 3] = e[2]
			if i < w - 1 and j < d - 1 and _near[q] != 0 and _near[q + 1] != 0 and _near[q + _nx] != 0 and _near[q + _nx + 1] != 0 \
					and not (vaalassa(x, z, VAALA_REUNA) and vaalassa(x + _c, z + _c, VAALA_REUNA)):
				ix.append_array([k, k + 1, k + w, k + 1, k + w + 1, k + w])
	_tulos[n] = null if ix.is_empty() else [v, no, co, cu, ix]


func _maasto() -> void:
	var mat := B.shader_mat("res://shaders/ground_blend.gdshader")
	for t: Variant in _tulos:
		if t == null:
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = t[0]
		arr[Mesh.ARRAY_NORMAL] = t[1]
		arr[Mesh.ARRAY_COLOR] = t[2]
		arr[Mesh.ARRAY_CUSTOM0] = t[3]
		arr[Mesh.ARRAY_INDEX] = t[4]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = mat
		mi.visibility_range_end = 1200.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_tulos.clear()


## Kaukomaasto 64 m ruuduin: metsä nostettu latvuston korkeudelle (puut on tehty vain 170 m:n päähän tiestä), tarkan maaston
## kohdalla painettu alle. Järvi yhtenä tasona.
func _kaukomaasto() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var y := func(i: int, j: int) -> float:
		var q := j * _fnx + i
		var x := _fx0 + i * _fc
		var z := _fz0 + j * _fc
		var gi := int((x - _x0) / _c)
		var gj := int((z - _z0) / _c)
		var lahella := false
		for dj in [-13, 0, 13]:
			for di in [-13, 0, 13]:
				var a: int = gi + di
				var b: int = gj + dj
				lahella = lahella or (a >= 0 and b >= 0 and a < _nx and b < _nz and _near[b * _nx + a] != 0)
		if lahella:
			return _f[q] - 7.0
		if _fcodes[q] == WATER or _f[q] < jarvi + 0.15:
			return _f[q] - 2.0
		return _f[q] + (11.0 if _fcodes[q] == FOREST else 0.0)
	var ys := PackedFloat32Array()
	for j in _fnz:
		for i in _fnx:
			ys.append(y.call(i, j))
	for j in _fnz - 1:
		for i in _fnx - 1:
			var x := _fx0 + i * _fc
			var z := _fz0 + j * _fc
			if vaalassa(x, z, 40.0) and vaalassa(x + _fc, z + _fc, 40.0):
				continue
			for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var q := (j + o.y) * _fnx + i + o.x
				var c: int = _fcodes[q]
				st.set_color(Color(0.13, 0.2, 0.11) if c == FOREST else (PAL[c][0] as Color))
				st.add_vertex(Vector3(x + o.x * _fc, ys[q], z + o.y * _fc))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true  # värit sRGB:nä: sama sävy työpöydällä ja selaimessa (OpenGL)
	m.roughness = 1.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# Oulujärvi.
	var vesi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	var ita: float = _fx0 + _fnx * _fc
	var alku := 9100.0
	pm.size = Vector2(ita - alku, _fnz * _fc)
	vesi.mesh = pm
	vesi.position = Vector3((ita + alku) / 2.0, jarvi - 0.05, _fz0 + _fnz * _fc / 2.0)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.16, 0.27, 0.36)
	wm.roughness = 0.12
	wm.metallic = 0.3
	vesi.material_override = wm
	add_child(vesi)


## Nauha reitin suuntaan: rivit [sivuero, korkeusero] vasemmalta oikealle.
func _nauha(rivit: Callable, i0: int, i1: int, mat: Material, joka := Callable()) -> void:
	const PALA := 60
	var a := i0
	while a < i1:
		var b := mini(a + PALA, i1)
		var v := PackedVector3Array()
		var no := PackedVector3Array()
		var ix := PackedInt32Array()
		for i in range(a, b + 1):
			var rv: Array = rivit.call(i)
			var s := _sivut[i]
			for k in rv.size():
				v.append(Vector3(r[i][0], r[i][1], r[i][2]) + s * float(rv[k][0]) + Vector3(0, rv[k][1], 0))
				var e: Array = rv[mini(k + 1, rv.size() - 1)]
				var w: Array = rv[maxi(k - 1, 0)]
				var kal := (float(e[1]) - float(w[1])) / maxf(float(e[0]) - float(w[0]), 0.01)
				no.append((Vector3.UP - s * kal).normalized())
			if i < b and (not joka.is_valid() or joka.call(i)):
				var n: int = rv.size()
				var q := (i - a) * n
				for k in n - 1:
					ix.append_array([q + k, q + n + k, q + k + 1, q + k + 1, q + n + k, q + n + k + 1])
		if not ix.is_empty():
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = no
			arr[Mesh.ARRAY_INDEX] = ix
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var mi := MeshInstance3D.new()
			mi.mesh = am
			mi.material_override = mat
			mi.visibility_range_end = 1200.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
		a = b


static func _pohja(a: Color, b: Color, k: float, sc: float, bump := 0.6, ro := 0.95) -> Material:
	return B.shader_mat("res://shaders/ground.gdshader", {"color_a": a, "color_b": b, "scale": k, "fine_scale": sc, "bump": bump, "roughness_v": ro})


func _tie() -> void:
	var i1 := r.size() - 1
	var asf: Material = vaala._surf_mat("asphalt") if vaala != null else B.mat(Color(0.2, 0.2, 0.21))
	var sora: Material = vaala._surf_mat("shoulder") if vaala != null else B.mat(Color(0.5, 0.48, 0.43))
	var luiska := _pohja(Color(0.36, 0.4, 0.2), Color(0.52, 0.52, 0.3), 0.06, 0.9)
	var maali := B.mat(Color(0.9, 0.9, 0.86))
	var kelta := B.mat(Color(0.93, 0.72, 0.12))
	_nauha(func(i: int) -> Array:
		var w: float = r[i][3]
		return [[-w, 0.0], [0.0, TIE_YLOS], [w, 0.0]], oma_alku, i1, asf)
	for sg: float in [-1.0, 1.0]:
		_nauha(func(i: int) -> Array:
			var w: float = r[i][3]
			var rv := [[sg * w, 0.0], [sg * (w + PIENNAR), -0.06]]
			if sg < 0.0:
				rv.reverse()
			return rv, oma_alku, i1, sora)
		_nauha(func(i: int) -> Array:
			var w: float = r[i][3]
			var rv := [[sg * (w + PIENNAR), -0.06], [sg * (w + OJA), -0.52]]
			if sg < 0.0:
				rv.reverse()
			return rv, oma_alku, i1, luiska)
		_nauha(func(i: int) -> Array:  # reunaviiva
			var c: float = sg * (float(r[i][3]) - 0.55)
			return [[c - 0.06, 0.022], [c + 0.06, 0.022]], oma_alku, i1, maali)
	# Keskiviiva: 3 m viiva ja 9 m väli (joka kolmas näyte); mutkissa ja harjoilla keltainen sulkuviiva.
	_nauha(func(_i: int) -> Array: return [[-0.06, TIE_YLOS + 0.015], [0.06, TIE_YLOS + 0.015]], oma_alku, i1, maali, func(i: int) -> bool: return i % 3 == 0)
	_nauha(func(_i: int) -> Array: return [[0.16, TIE_YLOS + 0.013], [0.27, TIE_YLOS + 0.013]], oma_alku, i1, kelta, func(i: int) -> bool: return absf(kaarevuus(i)) > 1.0 / 420.0)


## Kaarevuus (1/m, + oikealle) näytteen ympärillä.
func kaarevuus(i: int, n := 4) -> float:
	var a := suunta(i - n)
	var b := suunta(i + n)
	return -Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z)) / (2.0 * n * step) * -1.0


func _sivutiet() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for t: Dictionary in _data.tiet:
		var w := 2.6 if int(t.lk) < 12140 else (1.9 if int(t.lk) < 12200 else (1.5 if int(t.lk) < 12300 else 0.7))
		var pts := PackedVector2Array()
		for k in t.pts.size() - 1:
			var a := Vector2(t.pts[k][0], t.pts[k][1])
			var b := Vector2(t.pts[k + 1][0], t.pts[k + 1][1])
			var m := maxi(1, int(a.distance_to(b) / 4.0))
			for q in m:
				pts.append(a.lerp(b, float(q) / m))
		pts.append(Vector2(t.pts[-1][0], t.pts[-1][1]))
		for k in pts.size() - 1:
			if vaalassa(pts[k].x, pts[k].y, VAALA_REUNA):
				continue
			var d0 := (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized().orthogonal() * w
			var d1 := (pts[mini(k + 2, pts.size() - 1)] - pts[k]).normalized().orthogonal() * w
			var y := func(p: Vector2) -> Vector3: return Vector3(p.x, _oma_h(p.x, p.y) + 0.07, p.y)
			var q0: Vector3 = y.call(pts[k] - d0)
			var c0: Vector3 = y.call(pts[k]) + Vector3(0, 0.04, 0)
			var q1: Vector3 = y.call(pts[k] + d0)
			var q2: Vector3 = y.call(pts[k + 1] - d1)
			var c1: Vector3 = y.call(pts[k + 1]) + Vector3(0, 0.04, 0)
			var q3: Vector3 = y.call(pts[k + 1] + d1)
			for v: Vector3 in [q0, c0, q2, c0, c1, q2, c0, q1, c1, q1, q3, c1]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
			n += 1
	if n == 0:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m: Material = vaala._surf_mat("gravel") if vaala != null else B.mat(Color(0.58, 0.52, 0.41))
	if m is StandardMaterial3D or m is ShaderMaterial:
		mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# --- Talot -----------------------------------------------------------------------------------------------------------

## Pienin ympäröivä suorakaide: [keskipiste, pitkä akseli, puolipituus, puolileveys].
static func _obb(p: PackedVector2Array) -> Array:
	var best := []
	var ba := INF
	for k in p.size():
		var u := (p[(k + 1) % p.size()] - p[k])
		if u.length() < 0.5:
			continue
		u = u.normalized()
		var v := u.orthogonal()
		var lo := Vector2(INF, INF)
		var hi := -lo
		for q in p:
			var w := Vector2(q.dot(u), q.dot(v))
			lo = lo.min(w)
			hi = hi.max(w)
		var s := hi - lo
		if s.x * s.y < ba:
			ba = s.x * s.y
			var c := (lo + hi) / 2.0
			best = [u * c.x + v * c.y, u if s.x >= s.y else v, maxf(s.x, s.y) / 2.0, minf(s.x, s.y) / 2.0]
	return best


func _rakenna_talot() -> void:
	var bt := B.Batch.new()
	var rng := RandomNumberGenerator.new()
	for t: Dictionary in _data.talot:
		var p := PackedVector2Array()
		for q: Array in t.pts:
			p.append(Vector2(q[0], q[1]))
		var o := _obb(p)
		if o.is_empty():
			continue
		var c: Vector2 = o[0]
		talot.append(o)
		if c.distance_to(ihme + Vector2(15, -6)) < 14.0:
			continue  # ravintola: ralli_ihme.gd
		if Kappeli.kohdalla(c):
			continue  # hautausmaan kappeli ja sen siipi: ralli_kappeli.gd
		rng.seed = hash(Vector2i(c * 10.0))
		_talo(bt, o, float(t.h), t.laji, rng)
	if bt.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = bt.commit()
	mi.material_override = B.vcol_srgb_mat()
	add_child(mi)


func _talo(bt: B.Batch, o: Array, kork: float, laji: String, rng: RandomNumberGenerator) -> void:
	var c: Vector2 = o[0]
	var u: Vector2 = o[1]
	var l: float = o[2] * 2.0
	var d: float = o[3] * 2.0
	var y0 := INF
	var y1 := -INF
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			var q := c + u * a * float(o[2]) + u.orthogonal() * b * float(o[3])
			y0 = minf(y0, _oma_h(q.x, q.y))
			y1 = maxf(y1, _oma_h(q.x, q.y))
	var puna := Color(0.5, 0.13, 0.1)
	var vari: Color = [puna, puna, Color(0.86, 0.74, 0.42), Color(0.88, 0.86, 0.8), Color(0.62, 0.68, 0.6), Color(0.6, 0.38, 0.28)][rng.randi() % 6]
	if laji == "shed":
		vari = [puna, puna.darkened(0.15), Color(0.42, 0.38, 0.33)][rng.randi() % 3]
	elif laji == "big":
		vari = [Color(0.7, 0.68, 0.62), Color(0.62, 0.3, 0.22), Color(0.55, 0.57, 0.6)][rng.randi() % 3]
	var katto: Color = [Color(0.2, 0.2, 0.22), Color(0.42, 0.17, 0.14), Color(0.33, 0.34, 0.35)][rng.randi() % 3]
	var harja := kork if kork > 2.2 else (5.2 if laji == "house" else 3.6)
	var kul := deg_to_rad(24.0 if laji != "big" else 14.0)
	var seina := maxf(harja - tan(kul) * d / 2.0, harja * 0.55)
	var bs := Basis(Vector3(u.x, 0, u.y), Vector3.UP, Vector3(-u.y, 0, u.x))
	var xf := Transform3D(bs, Vector3(c.x, y1 + 0.1, c.y))
	bt.add(B.boxm(Vector3(l, y1 - y0 + 0.9, d)), xf * Transform3D(Basis(), Vector3(0, -(y1 - y0 + 0.9) / 2.0 + 0.25, 0)), Color(0.5, 0.49, 0.47))
	bt.add(B.boxm(Vector3(l, seina, d)), xf * Transform3D(Basis(), Vector3(0, seina / 2.0 + 0.2, 0)), vari)
	var pr := PrismMesh.new()
	pr.size = Vector3(d, harja - seina, l)
	bt.add(pr, xf * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, (harja + seina) / 2.0 + 0.2, 0)), vari)
	var a := atan2(harja - seina, d / 2.0)
	var pit := d / 2.0 / cos(a) + 0.5
	for sg: float in [-1.0, 1.0]:
		bt.add(B.boxm(Vector3(l + 0.9, 0.12, pit)), xf * Transform3D(Basis(Vector3.RIGHT, sg * a),
			Vector3(0, harja + 0.27 - sin(a) * pit / 2.0, sg * cos(a) * pit / 2.0)), katto)
		if laji in ["house", "cottage", "big"]:
			var n := maxi(1, int(l / 3.2))
			for k in n:
				var x := -l / 2.0 + l * (k + 0.5) / n
				bt.add(B.boxm(Vector3(1.3, 1.2, 0.05)), xf * Transform3D(Basis(), Vector3(x, 1.65, sg * (d / 2.0 + 0.02))), Color(0.92, 0.92, 0.9))
				bt.add(B.boxm(Vector3(1.05, 0.95, 0.06)), xf * Transform3D(Basis(), Vector3(x, 1.65, sg * (d / 2.0 + 0.03))), Color(0.16, 0.2, 0.25))
	if laji == "house":
		bt.add(B.boxm(Vector3(0.6, 1.1, 0.6)), xf * Transform3D(Basis(), Vector3(l * 0.15, harja + 0.5, 0)), Color(0.5, 0.3, 0.24))
	elif laji == "shed":
		bt.add(B.boxm(Vector3(minf(2.2, l * 0.5), 2.0, 0.05)), xf * Transform3D(Basis(), Vector3(0, 1.15, d / 2.0 + 0.03)), vari.darkened(0.35))


func _metsa() -> void:
	metsa = Forest.new()
	add_child(metsa)
	_raivaa_vaala(true)
	metsa.load_data(DIR + "puut.bin", {"aukiot": [[ihme + Vector2(5, -32), 24.0], [ihme + Vector2(16, -22), 16.0]]})


## Vaalan omasta metsästä (vaala.gd forest) pois puut, jotka ovat rallin tiellä tai tämän kartan alueella; palautus lopuksi.
var _vaalan_puut := PackedFloat32Array()


func _raivaa_vaala(on: bool) -> void:
	if vaala == null or vaala.forest == null or vaala.forest.data_a.is_empty():
		return
	var f: Node3D = vaala.forest
	if on:
		_vaalan_puut = f.data_a.duplicate()
		var kohdat := {}
		for i in range(oma_alku - 6, mini(oma_alku + 400, r.size())):
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					var k := Vector2i(int(float(r[i][0]) / 12.0) + dx, int(float(r[i][2]) / 12.0) + dz)
					if not kohdat.has(k):
						kohdat[k] = []
					kohdat[k].append(i)
		for i in f.data_a.size() / 4:
			var x: float = f.data_a[i * 4]
			var z: float = f.data_a[i * 4 + 2]
			var pois: bool = not vaalassa(x, z) and x > vaala._x0 + 1500.0
			if not pois:
				for k: int in kohdat.get(Vector2i(int(x / 12.0), int(z / 12.0)), []):
					if Vector2(x - float(r[k][0]), z - float(r[k][2])).length() < float(r[k][3]) + 4.6:
						pois = true
						break
			if pois:
				f.data_a[i * 4 + 1] = -1000.0
				f.data_a[i * 4 + 3] = 0.0
	elif _vaalan_puut.is_empty():
		return
	else:
		f.data_a = _vaalan_puut
	var img: Image = f._tex_a.get_image()
	f._tex_a.update(Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBAF, f.data_a.to_byte_array()))


func _exit_tree() -> void:
	_raivaa_vaala(false)


## Pystypuut (yli 3,5 m) pisteen lähellä: [[x, z, pituus]].
func puut(p: Vector3, sade: float) -> Array:
	var out := []
	if metsa == null:
		return out
	var nc: float = metsa.near_chunk
	var i := floori((p.x - metsa.origin.x) / nc)
	var j := floori((p.z - metsa.origin.y) / nc)
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var a := i + di
			var b := j + dj
			if a < 0 or b < 0 or a >= metsa.nnx or b >= metsa.nnz:
				continue
			for sp in 4:
				var t: int = ((b * metsa.nnx + a) * 5 + sp) * 2
				for k in range(metsa.near_tab[t], metsa.near_tab[t] + metsa.near_tab[t + 1]):
					var x: float = metsa.data_a[k * 4]
					var z: float = metsa.data_a[k * 4 + 2]
					if metsa.data_a[k * 4 + 3] > 3.5 and absf(x - p.x) < sade and absf(z - p.z) < sade:
						out.append([x, z, metsa.data_a[k * 4 + 3]])
	return out


## Reunapaalut 50 m välein, kilometritolpat, nopeusrajoitus- ja paikannimikyltit.
func _tienvarsi() -> void:
	var paalut: Array[Transform3D] = []
	for i in range(oma_alku + 4, r.size() - 20, 12):
		for sg: float in [-1.0, 1.0]:
			var p := kohta(i) + sivu(i) * sg * (float(r[i][3]) + 1.7)
			p.y = float(r[i][1]) - 0.12
			paalut.append(Transform3D(Basis(Vector3.UP, atan2(suunta(i).x, suunta(i).z)), p))
	var bt := B.Batch.new()
	bt.add(B.cyl(0.05, 0.05, 1.0, 8), Transform3D(Basis(), Vector3(0, 0.5, 0)), Color(0.93, 0.93, 0.92))
	bt.add(B.cyl(0.052, 0.052, 0.2, 8), Transform3D(Basis(), Vector3(0, 0.78, 0)), Color(0.08, 0.08, 0.08))
	bt.add(B.boxm(Vector3(0.05, 0.1, 0.112)), Transform3D(Basis(), Vector3(0, 0.78, 0)), Color(0.95, 0.95, 0.9))
	var mesh := bt.commit()
	const ERA := 40
	for a in range(0, paalut.size(), ERA):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		var n := mini(ERA, paalut.size() - a)
		var o := paalut[a].origin
		mm.instance_count = n
		for k in n:
			mm.set_instance_transform(k, Transform3D(paalut[a + k].basis, paalut[a + k].origin - o))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = o
		mi.material_override = B.vcol_srgb_mat()
		mi.visibility_range_end = 1500.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	for k: Array in [[520 + 14, "22", Color(0.75, 0.08, 0.1), Color.WHITE, 0.5], [560, "KAJAANI 80\nJAALANKA 11", Color(0.05, 0.3, 0.62), Color.WHITE, 0.9],
			[1560, "KAJAANI 76\nJAALANKA 7", Color(0.05, 0.3, 0.62), Color.WHITE, 0.9], [r.size() - 330, "JAALANKA", Color(0.96, 0.96, 0.96), Color(0.05, 0.05, 0.05), 0.5],
			[r.size() - 120, "IHME 500 m\nKAHVILA · RAVINTOLA", Color(0.05, 0.3, 0.62), Color.WHITE, 0.9]]:
		kyltti(int(k[0]), 1.0, k[1], k[2], k[3], k[4])


func kyltti(i: int, sg: float, teksti: String, bg: Color, fg: Color, kork: float, korkeus := 2.4) -> Node3D:
	if i <= oma_alku or i >= r.size():
		return null
	var n := Node3D.new()
	add_child(n)
	n.position = kohta(i) + sivu(i) * sg * (float(r[i][3]) + 3.2)
	n.position.y = h(n.position.x, n.position.z)
	var d := suunta(i)
	n.rotation.y = atan2(-d.x, -d.z)
	var s := B.sign_plate(n, teksti, bg, fg, kork, 60)
	s.position = Vector3(0, korkeus, 0.05)
	for x: float in [-0.5, 0.5]:
		B.mesh(n, B.cyl(0.04, 0.04, korkeus + 0.4, 8), Vector3(x, (korkeus + 0.4) / 2.0 - 0.2, 0), Color(0.6, 0.61, 0.63))
	return n


func _kappeli() -> void:
	Kappeli.rakenna(self, _oma_h, vaala._surf_mat("gravel") if vaala != null else B.mat(Color(0.58, 0.52, 0.41)))


func _ihme() -> void:
	ihme_solmu = Ihme.rakenna(self, ihme, _oma_h)
	# Asfalttipiha tien ja ravintolan välissä (OSM:n parkkialue).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bs := ihme_solmu.basis
	for i in 14:
		for j in 13:
			var g0 := bs * Vector3(-28.5 + i * 3.0, 0, 29.5 + j * 3.0)
			var lahin := reitilla(Vector3(ihme.x + g0.x, 0, ihme.y + g0.z), r.size() - 30, 40)
			if absf(lahin[1]) < float(r[int(lahin[0])][3]) + 0.5 or (j > 6 and (i < 4 or i > 9)):
				continue  # piha päättyy tiehen; kauempana vain ajoliittymän leveys
			var v := []
			for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var g := bs * Vector3(-30.0 + (i + o.x) * 3.0, 0, 28.0 + (j + o.y) * 3.0)
				var x := ihme.x + g.x
				var z := ihme.y + g.z
				v.append(Vector3(x, _oma_h(x, z) + 0.1 + (0.35 * smoothstep(6.0, 12.0, j) if j > 6 else 0.0), z))
			for t: int in [0, 3, 1, 1, 3, 2]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v[t])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m: Material = vaala._surf_mat("asphalt") if vaala != null else B.mat(Color(0.2, 0.2, 0.21))
	mi.material_override = m
	add_child(mi)
