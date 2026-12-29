extends Node3D
## Hoikankankaan varuskunta (Kainuun prikaati, Prikaatintie 97) 90-luvulla: retkikartta, jonne mennään taksilla
## Kajaanin aseman tolpalta (main.gd _varuskunta_taksi); taksi odottaa portin pysäkillä. Kaikki OSM-pohjilta (assets/kajaani/varuskunta.json,
## tools/kartta/varuskunta.py) Kajaanin kartan kehyksessä 1:1: tämän solmun paikallinen piste = Kajaanin kehys - CENTER.
## Pääportti ja vartiosto Prikaatintiellä, kasarmit puolikuun kehässä, keskusryhmä (Hoikanhovi, Sotilaskoti, Heikinhalli)
## ja Lippukenttä, Prikaatinkenttä juoksuratoineen. KASARMI 1:n (Pioneeri- ja viestikasarmi, lähin portista) takana etelässä
## OSM:n metsäkortteli on raivattu takakentäksi: sillä kertausharjoituksen teltta, sulkeiskenttä (E -> main.gd _start_sulkeiset)
## ja ampumarata 300 m (E -> main.gd _start_ammunta), taulut taustavallin edessä. KASARMI 1:n takaseinällä kolme porraskäytävää;
## keskimmäisestä tupaan (kasarmi_interior.gd: punkat ja pinkat). Kävely on_foot.gd:llä (world = self), maasto korkeusmallista
## (harju, 35 m korkeuseroa).
## Rajapinta kuten muut retkikohteet (retket.gd): exited, acted(kind), walker, hint, busy, spot, enter(), leave(),
## block_interact().

const B := preload("res://scripts/build.gd")
const Piha := preload("res://scripts/pihaesineet.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Merkit := preload("res://scripts/liikennemerkit.gd")
const Looks := preload("res://scripts/looks.gd")
const Sulkeis := preload("res://scripts/sulkeis.gd")
const SulkeisOsasto := preload("res://scripts/sulkeis_osasto.gd")
const Sotilas := preload("res://scripts/sotilas.gd")
const OnFoot := preload("res://scripts/on_foot.gd")
const Ampumarata := preload("res://scripts/ampumarata.gd")
const KasarmiInterior := preload("res://scripts/kasarmi_interior.gd")
const Forest := preload("res://scripts/forest.gd")

const DATA := "res://assets/kajaani/varuskunta.json"
const CENTER := Vector2(-1240.0, 2350.0)  # Kajaanin kehyksessä; paikallinen origo
const PLAY := Rect2(-1700.0, 1850.0, 920.0, 1000.0)  # kävelyalue Kajaanin kehyksessä
const GATE := Vector2(-1103.0, 2010.0)  # pääportin puomi (OSM 582193174)
const STOP := Vector2(-1008.0, 1998.0)  # pysäkki "Kainuun Prikaati, pääportti"
const GUARDHOUSE_ID := 647264972  # Pääportin vartiosto
## Portin aukko OSM:n aitalinjalla (way, joka alkaa vartioston kulmasta ja ylittää ajoradat porttien 14121494607, 582193174 ja
## pyörätien portin 6079590220 kohdalta): vartioston kulmasta A pyörätien taakse B. Aukko on suljettu (puomi, verkkoportti ja
## näkymätön este); sisään ja ulos pääsee vain vartiomiehen kautta (pass_gate).
const GAP_A := Vector2(-1112.1, 2002.2)
const GAP_B := Vector2(-1098.0, 2017.2)
const FENCE_H := 2.1  # verkkoaidan korkeus (piikkilangat päälle 2,3 m asti)
const NAMES := {  # 90-luvun kyltit (OSM-nimet; Pioneeri- ja viestipataljoona tuli vasta 1998, joten sen kasarmi on "KASARMI 1")
	150785216: "KASARMI 1", 150785277: "TYKISTÖKASARMI", 150785260: "JÄÄKÄRIKOMPPANIA", 150785256: "HUOLTOKASARMI",
	150785238: "SOTILASKOTI", 150785252: "VARUSKUNTARAVINTOLA HOIKANHOVI", 150785231: "HEIKINHALLI",
	150785259: "TERVEYSASEMA", 150785257: "PALOASEMA", 150785219: "VARUSVARASTO", 647264972: "PÄÄPORTTI · VARTIOSTO",
}
## KASARMI 1 ja sen takakenttä (OSM-metsäalue 647265061 KASARMI 1:n etelänpuolella, raivattu kentäksi). Ampumapaikka
## (300 m linja) ja radan suunta Kajaanin kehyksessä: suunta 28° itäkaakkoon valittiin laskemalla (rakennuksista vähintään
## 44 m koko 300 m:n matkalla; tools/kartta/LUEMINUT.md). Rata ylittää yhden huoltotien (puomit) ja polkuja (jätetty pois).
const KASARMI1_ID := 150785216
const TAKAKENTTA_ID := 647265061
const RATA_AT := Vector2(-1410.0, 2266.0)
const RATA_ANG := 28.0  # astetta x-akselilta z:aan (Kajaanin kehys: x itään, z etelään)
const RATA_M := 300.0
const RATA_HALF := 17.0  # raivatun radan puolileveys
const SULKEIS_AT := Vector2(-1372.0, 2218.0)  # takakentän pohjoisosa, KASARMI 1:n takaseinän edessä
const TELTTA_AT := Vector2(-1452.0, 2292.0)  # takakentän länsilaita, ampujien takana
const ESIKUNTA_ID := 150785249  # esikunta (Osmo Lappo 1969): betonirunko ja tummat lasit
const KESKUS := [150785238, 150785252, 150785231, 150785259]  # sotilaskoti, ruokala, urheilutalo ja sairaala: punatiiltä
const BRICK := Color(0.5, 0.24, 0.18)
const CONCRETE := Color(0.66, 0.65, 0.62)
const RAYSTAS := Color(0.24, 0.15, 0.12)  # kasarmien leveä räystäslauta ja syöksytorvet
const LEVY := Color(0.86, 0.86, 0.82)  # kasarmien vaaleat levyt ikkunoiden välissä
## Kasarmin nauhaikkunat valokuvista 1968 (SA-kuva, Manninen 2023 s. 1 ja 330): 3 m:n jako, ikkuna ja vaalea levy vuorotellen.
const NAUHA_ALA := 0.9
const NAUHA_H := 1.5
const NAUHA_JAKO := 3.0
const NAUHA_IKKUNA := 2.0

signal exited
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var spot := ""
var spots := {}  # id -> [paikka (paikallinen), vihje, säde]
var sotku_door := Vector3.INF  # sotilaskodin sivuovi (sotku-paikka), testi
var data := {}
var rata := Vector3.ZERO  # ampumapaikan (300 m) keskus, paikallinen
var rata_at := RATA_AT  # sama Kajaanin kehyksessä
var rata_dir := Vector2(cos(deg_to_rad(RATA_ANG)), sin(deg_to_rad(RATA_ANG)))  # ampumasuunta (Kajaanin kehys)
var rata_len := RATA_M
var rata_clear := 0.0  # radan keskilinjan pienin etäisyys rakennuksiin (testi)
var kentta_at := Vector2.ZERO  # takakentän keskipiste (Kajaanin kehys)
var kentta_poly := PackedVector2Array()  # takakentän reuna (Kajaanin kehys)
var vala_root: Node3D  # valatilaisuuden rivistön paikka Lippukentällä (vala_game.gd lisätään tämän lapseksi): +Z lipputankoihin päin
var sulkeis_root: Node3D  # sulkeiskenttä (sulkeiset_game.gd lisätään tämän lapseksi): +X rivin suunta, +Z kouluttajaan päin
var kasarmi_doors: Array = []  # KASARMI 1:n takaseinän porraskäytävät [paikka Kajaanin kehyksessä, ulos]
var kasarmi_int: Node3D  # tupa (kasarmi_interior.gd)
var in_kasarmi := false
var _out_walker: CharacterBody3D  # ulkona kävelijä tuvassa käynnin ajan
var teltta := Vector3.ZERO  # yöpymistelttä (paikallinen)
var teltta_dir := Vector2(0, 1)  # teltan aukon suunta (Kajaanin kehys)
var sign_wall := Vector2.ZERO  # KAINUUN PRIKAATI -muuri (Kajaanin kehys)
var sign_out := Vector2.ZERO  # muurin tekstipuoli: ei puita edessä 18 m:n matkalla
var guard: Node3D
var guard_sul: RefCounted  # vartiomiehen asennot (sulkeis.gd): lepo, asento kun tulija on lähellä
var gate_out := Vector2.ZERO  # aidan normaali portilla ulospäin (pysäkille)
var _fence_lines: Array[PackedVector2Array] = []  # avoimet aitalinjat (sisäpuolen pariteettitesti)
var _fence_grid := {}  # 8 m ruutu -> [[a, b]] aidan palat (puut eivät kasva aitaan, etäisyys aitaan)
var _enter_frame := -1
var _gx0 := 0.0
var _gz0 := 0.0
var _cell := 8.0
var _nx := 0
var _nz := 0
var _h := PackedFloat32Array()
var _code := PackedByteArray()  # 0 kangas, 1 nurmi, 2 metsä, 3 asfaltti, 4 kenttä
var _road_grid := {}  # 40 m ruutu -> [[a, b, puolileveys]]
var _blocked := {}  # 8 m ruudut, joissa talo (puut eivät kasva)
var _last_ok := Vector3.INF
var _was_enabled := false
var _walls: SurfaceTool
var _wall_faces := PackedVector3Array()
var _win: Array[Transform3D] = []
var _win_koko: Array[Vector3] = []  # ikkunan leveys, korkeus ja laji (IK_*), sama järjestys kuin _win
var _putket: Array[Transform3D] = []  # kasarmien syöksytorvet
var metsa: Node3D  # forest.gd (testi)
var _doors: Array[Transform3D] = []
var _askelmat: Array[Transform3D] = []  # ovien betoniportaat (yksikkölaatikon muunnokset)


func _ready() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var g: Array = data.grid
	_gx0 = g[0]
	_gz0 = g[1]
	_cell = g[2]
	_nx = int(g[3])
	_nz = int(g[4])
	_h = PackedFloat32Array(data.h)
	_code.resize(_nx * _nz)
	_classify()
	_build_terrain()
	_build_roads()
	_build_buildings()
	_build_fields()
	_build_gate()
	_build_fence()
	_build_rata()
	_build_sulkeiskentta()
	_build_teltta()
	_build_trees()
	kasarmi_int = KasarmiInterior.new()
	kasarmi_int.position = Vector3(4000.0, 0.0, 0.0)  # erillinen tasku kartan ulkopuolella
	add_child(kasarmi_int)
	walker = OnFoot.new()
	walker.world = self
	walker.controls_enabled = false
	add_child(walker)


# --- Koordinaatit ja maasto -------------------------------------------------------------------------------------

## Kajaanin kehyksen piste -> paikallinen (maan tasolla).
func kp(k: Vector2, up := 0.0) -> Vector3:
	return Vector3(k.x - CENTER.x, hk(k.x, k.y) + up, k.y - CENTER.y)


## Maanpinta Kajaanin kehyksessä (bilineaarinen 8 m ruudukosta).
func hk(x: float, z: float) -> float:
	var fx := clampf((x - _gx0) / _cell, 0.0, _nx - 1.001)
	var fz := clampf((z - _gz0) / _cell, 0.0, _nz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var a := _h[j * _nx + i] * (1.0 - tx) + _h[j * _nx + i + 1] * tx
	var b := _h[(j + 1) * _nx + i] * (1.0 - tx) + _h[(j + 1) * _nx + i + 1] * tx
	return a * (1.0 - tz) + b * tz


## Maanpinta paikallisessa kehyksessä.
func h(x: float, z: float) -> float:
	return hk(x + CENTER.x, z + CENTER.y)


static func _pts(arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in arr:
		out.append(Vector2(q[0], q[1]))
	return out


## Maankäyttö ruudukon pisteisiin ja kenttien tasaus (Prikaatinkenttä, Lippukenttä, kasarmikentät: OSM-alue
## tasataan keskikorkeuteensa, jottei rata ja asfaltti jää rinteessä maan alle).
func _classify() -> void:
	for ar: Dictionary in data.areas:  # KASARMI 1:n takakenttä: metsäkortteli raivattu ja tasattu kentäksi
		if int(ar.id) == TAKAKENTTA_ID:
			ar.kind = "pitch"
			ar.name = "KASARMI 1:n takakenttä"
			var c := Vector2.ZERO
			for q in ar.pts:
				c += Vector2(q[0], q[1])
				kentta_poly.append(Vector2(q[0], q[1]))
			kentta_at = c / ar.pts.size()
	var order := {"forest": 2, "grass": 1, "parking": 3, "square": 3, "pitch": 4, "water": 1}
	for kind: String in ["forest", "grass", "parking", "square", "pitch"]:
		for ar: Dictionary in data.areas:
			if ar.kind != kind:
				continue
			var poly := _pts(ar.pts)
			var lo := Vector2(INF, INF)
			var hi := -lo
			for q in poly:
				lo = lo.min(q)
				hi = hi.max(q)
			var cells: Array[int] = []
			var sum := 0.0
			for j in range(maxi(0, floori((lo.y - _gz0) / _cell)), mini(_nz, ceili((hi.y - _gz0) / _cell) + 1)):
				for i in range(maxi(0, floori((lo.x - _gx0) / _cell)), mini(_nx, ceili((hi.x - _gx0) / _cell) + 1)):
					if Geometry2D.is_point_in_polygon(Vector2(_gx0 + i * _cell, _gz0 + j * _cell), poly):
						_code[j * _nx + i] = order[kind]
						cells.append(j * _nx + i)
						sum += _h[j * _nx + i]
			if kind in ["pitch", "square"] and cells.size() > 0:
				var mean := sum / cells.size()
				# Prikaatinkenttä: tasataan koko suorakulmio (OBB + 6 m), johon 400 m:n rata piirretään (_build_fields);
				# pelkkä OSM-alue jätti kotisuoran ulkoradat rinteen alle.
				if String(ar.name).to_lower().contains("prikaatinkenttä"):
					var o := _obb(poly)
					var half: Vector2 = o.size / 2.0 + Vector2(6.0, 6.0)
					for j in range(maxi(0, floori((lo.y - 20.0 - _gz0) / _cell)), mini(_nz, ceili((hi.y + 20.0 - _gz0) / _cell) + 1)):
						for i in range(maxi(0, floori((lo.x - 20.0 - _gx0) / _cell)), mini(_nx, ceili((hi.x + 20.0 - _gx0) / _cell) + 1)):
							var d := Vector2(_gx0 + i * _cell, _gz0 + j * _cell) - (o.center as Vector2)
							if absf(d.dot(o.ax)) <= half.x and absf(d.dot(o.ay)) <= half.y and not (j * _nx + i) in cells:
								cells.append(j * _nx + i)
								_code[j * _nx + i] = order[kind]
				for c in cells:
					_h[c] = mean
				# Reunaruudut puoliväliin, ettei kentän reunaan jää porrasta.
				for c in cells:
					for d in [-1, 1, -_nx, _nx]:
						var n: int = c + d
						if n >= 0 and n < _h.size() and not n in cells:
							_h[n] = lerpf(_h[n], mean, 0.5)


func _build_terrain() -> void:
	# Maankäytön värit kuten kajaani.gd: [väri a, väri b, sorapintaisuus]. Kangas on kuivaa jäkäläistä mäntykangasta.
	var pal := [
		[Color(0.32, 0.33, 0.2), Color(0.5, 0.47, 0.33), 0.05],  # kangas
		[Color(0.33, 0.47, 0.2), Color(0.45, 0.56, 0.26), 0.1],  # nurmi
		[Color(0.27, 0.32, 0.17), Color(0.46, 0.45, 0.3), 0.0],  # metsä
		[Color(0.24, 0.24, 0.25), Color(0.33, 0.33, 0.34), 1.0],  # asfaltti
		[Color(0.31, 0.45, 0.18), Color(0.42, 0.54, 0.25), 0.1],  # kenttä
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var faces := PackedVector3Array()
	var vp := func(i: int, j: int) -> Vector3:
		return Vector3(_gx0 + i * _cell - CENTER.x, _h[j * _nx + i], _gz0 + j * _cell - CENTER.y)
	for j in _nz:
		for i in _nx:
			var c: Array = pal[_code[j * _nx + i]]
			var cb := (c[1] as Color).srgb_to_linear()
			st.set_color((c[0] as Color).srgb_to_linear())
			st.set_custom(0, Color(cb.r, cb.g, cb.b, c[2]))
			st.add_vertex(vp.call(i, j))
	for j in _nz - 1:
		for i in _nx - 1:
			var v := j * _nx + i
			for k: int in [v, v + 1, v + 1 + _nx, v, v + 1 + _nx, v + _nx]:
				st.add_index(k)
				faces.append(vp.call(k % _nx, k / _nx))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.shader_mat("res://shaders/ground_blend.gdshader", {"bump": 0.2})
	add_child(mi)
	_collider(faces)


## Maapinnan materiaali (ground.gdshader): asfaltti, sora, nurmi, tartan tai hiekka samoin kuin Kajaanin kaduilla.
static func _pinta(laji: String) -> Material:
	var p: Array = {
		"asfaltti": [Color(0.19, 0.19, 0.2), Color(0.29, 0.29, 0.3), 0.05, 2.5, 0.25, 0.8],
		"sora": [Color(0.53, 0.47, 0.37), Color(0.64, 0.57, 0.45), 0.08, 1.1, 0.7, 0.95],
		"nurmi": [Color(0.25, 0.42, 0.15), Color(0.34, 0.51, 0.2), 0.03, 1.5, 0.4, 0.95],
		"niitty": [Color(0.33, 0.4, 0.19), Color(0.47, 0.51, 0.27), 0.05, 1.2, 0.6, 0.95],
		"tartan": [Color(0.5, 0.24, 0.18), Color(0.6, 0.31, 0.23), 0.08, 2.5, 0.2, 0.9],
		"hiekka": [Ampumarata.SAND.darkened(0.12), Ampumarata.SAND.lightened(0.02), 0.35, 2.6, 0.5, 0.95],
	}[laji]
	return B.shader_mat("res://shaders/ground.gdshader", {"color_a": p[0], "color_b": p[1], "scale": p[2], "fine_scale": p[3],
		"bump": p[4], "roughness_v": p[5], "stripes": 0.0})


func _collider(faces: PackedVector3Array) -> void:
	var body := StaticBody3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


# --- Tiet --------------------------------------------------------------------------------------------------------

func _build_roads() -> void:
	var asphalt := SurfaceTool.new()
	asphalt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sand := SurfaceTool.new()
	sand.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts: Array = []
	for r: Dictionary in data.roads:
		var foot0: bool = int(r.foot) == 1
		if foot0 or String(r.type) in ["path", "footway", "track"]:
			for part in _outside_rata(_pts(r.pts)):  # rata on raivattu polkujen päälle
				parts.append([part, float(r.w) / 2.0, foot0])
		else:
			parts.append([_pts(r.pts), float(r.w) / 2.0, foot0])
	for pr: Array in parts:
		var pts: PackedVector2Array = pr[0]
		var half: float = pr[1]
		var foot: bool = pr[2]
		_ribbon(sand if foot else asphalt, pts, half, 0.05 if foot else 0.08)
		for i in pts.size() - 1:
			var key := Vector2i(floori(pts[i].x / 40.0), floori(pts[i].y / 40.0))
			for dj in range(-1, 2):
				for di in range(-1, 2):
					var k2 := key + Vector2i(di, dj)
					if not _road_grid.has(k2):
						_road_grid[k2] = []
					_road_grid[k2].append([pts[i], pts[i + 1], half, foot])
	for pair in [[asphalt, "asfaltti"], [sand, "sora"]]:
		var st: SurfaceTool = pair[0]
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _pinta(pair[1])
		add_child(mi)


## Polun osat radan käytävän ulkopuolella (näytteistys 2 m välein, käytävän pisteet katkaisevat viivan).
func _outside_rata(pts: PackedVector2Array) -> Array:
	var out: Array = []
	var cur := PackedVector2Array()
	for i in pts.size() - 1:
		var n := maxi(1, int(pts[i].distance_to(pts[i + 1]) / 2.0))
		for k in n + (1 if i == pts.size() - 2 else 0):
			var q := pts[i].lerp(pts[i + 1], float(k) / n)
			if on_rata(q, 2.0):
				if cur.size() >= 2:
					out.append(cur)
				cur = PackedVector2Array()
			else:
				cur.append(q)
	if cur.size() >= 2:
		out.append(cur)
	return out


## Onko piste (Kajaanin kehys) ampumaradan raivatulla käytävällä (ampumapaikan takaa taustavallin taakse).
func on_rata(k: Vector2, margin := 0.0) -> bool:
	var d := k - RATA_AT
	var t := d.dot(rata_dir)
	var s := absf(d.dot(rata_dir.orthogonal()))
	return t > -14.0 - margin and t < RATA_M + 24.0 + margin and s < RATA_HALF + margin


## Nauha maaston päälle: viiva Kajaanin kehyksessä, 3 m välein näytteistetty, reunat maanpinnan mukaan.
func _ribbon(st: SurfaceTool, pts: PackedVector2Array, half: float, lift: float) -> void:
	var line := PackedVector2Array()
	for i in pts.size() - 1:
		var n := maxi(1, int(pts[i].distance_to(pts[i + 1]) / 3.0))
		for k in n:
			line.append(pts[i].lerp(pts[i + 1], float(k) / n))
	line.append(pts[pts.size() - 1])
	if line.size() < 2:
		return
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	for i in line.size():
		var d := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var o := d.orthogonal() * half
		var l := kp(line[i] + o, lift)
		var r := kp(line[i] - o, lift)
		l.y = maxf(l.y, hk(line[i].x, line[i].y) + lift)
		r.y = maxf(r.y, hk(line[i].x, line[i].y) + lift)
		if i > 0:
			for v in [prev_l, l, r, prev_l, r, prev_r]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
		prev_l = l
		prev_r = r


## Kadun pinta pisteessä (Kajaanin kehys): 2 = katu, 1 = polku, 0 = ei.
func _road_at(p: Vector2) -> int:
	var best := 0
	for s: Array in _road_grid.get(Vector2i(floori(p.x / 40.0), floori(p.y / 40.0)), []):
		if Geometry2D.get_closest_point_to_segment(p, s[0], s[1]).distance_to(p) < float(s[2]):
			if not s[3]:
				return 2
			best = 1
	return best


func surface_at(gp: Vector3) -> String:
	var p := to_local(gp)
	var k := Vector2(p.x + CENTER.x, p.z + CENTER.y)
	var r := _road_at(k)
	if r == 2:
		return "asphalt"
	if r == 1:
		return "gravel"
	var i := clampi(roundi((k.x - _gx0) / _cell), 0, _nx - 1)
	var j := clampi(roundi((k.y - _gz0) / _cell), 0, _nz - 1)
	return ["gravel", "grass", "forest", "asphalt", "grass"][_code[j * _nx + i]]


func speed_factor(gp: Vector3, _who := "") -> float:
	return 0.85 if surface_at(gp) == "forest" else 1.0


# --- Rakennukset -------------------------------------------------------------------------------------------------

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		st.add_vertex(v)


## Kasarmit ja muut OSM-pohjilta: 1959–71 punatiiltä ja betonia (Puurunen 2017), tasakatot ja nauhaikkunat. Seinät ja katot
## samoilla varjostimilla kuin Kajaanin talot (facade, roof: verteksivärin alfa = materiaali). Kasarmin ulkoasu on vuoden 1968
## valokuvista: tummanruskea leveä räystäs, vaaleat levyt nauhaikkunoiden välissä, syöksytorvet, ikkunattomat tiilipäädyt.
## Kerrokset OSM:stä (kasarmit 3), muuten tyypin mukaan; katokset (carport) pylväiden päällä.
func _build_buildings() -> void:
	_walls = SurfaceTool.new()
	_walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	_walls.set_smooth_group(-1)
	var roofs := SurfaceTool.new()
	roofs.begin(Mesh.PRIMITIVE_TRIANGLES)
	roofs.set_smooth_group(-1)
	for bd: Dictionary in data.buildings:
		var pts := _pts(bd.pts)
		var id := int(bd.id)
		var c := Vector2.ZERO
		for q in pts:
			c += q
		c /= pts.size()
		if not PLAY.grow(60.0).has_point(c):
			continue
		var area := 0.0
		for i in pts.size():
			area += pts[i].x * pts[(i + 1) % pts.size()].y - pts[(i + 1) % pts.size()].x * pts[i].y
		area = absf(area) / 2.0
		if area < 15.0:
			continue
		var base := INF
		var ylin := -INF
		for q in pts:
			base = minf(base, hk(q.x, q.y))
			ylin = maxf(ylin, hk(q.x, q.y))
			_blocked[Vector2i(floori(q.x / 8.0), floori(q.y / 8.0))] = true
		for gx in range(floori((c.x - 20.0) / 8.0), floori((c.x + 20.0) / 8.0) + 1):
			for gz in range(floori((c.y - 20.0) / 8.0), floori((c.y + 20.0) / 8.0) + 1):
				if Geometry2D.is_point_in_polygon(Vector2(gx * 8.0 + 4.0, gz * 8.0 + 4.0), pts):
					_blocked[Vector2i(gx, gz)] = true
		var loc := PackedVector2Array()
		for q in pts:
			loc.append(q - CENTER)
		# Maa seinän vierellä koko matkalta, ei vain kulmista. Seinä ja sokkeli jatkuvat alas alimpaan maahan (jalka).
		var maa := _maa_ymparilla(loc)
		var jalka := minf(base, maa.x) - 0.3
		base = maxf(base, ylin - 1.5) - 0.3  # autokatokset; muiden lattia: _lattia
		var type: String = bd.type
		var lv := int(float(bd.levels))
		if lv <= 0:
			lv = 3 if type in ["military", "barracks"] else (1 if type in ["carport", "garage", "sports_hall", "fire_station"] or area < 200.0 else 2)
		var storey := 3.1
		if type == "sports_hall":
			storey = 8.5
		elif type in ["garage", "fire_station"] or bd.name.contains("halli"):
			storey = 5.5
		if type != "carport":
			base = maa.y + 0.1 - 0.3
		var top := base + 0.3 + lv * storey + 0.4
		# Korkeus ja kattomuoto MML:n laserkeilauksesta 2020 (tools/kartta/varuskunta_laser.py): räystäs ez, harja rz.
		var ridge_y := 0.0
		if bd.has("ez") and type != "carport":
			var wall_h := float(bd.ez) - maa.x
			if wall_h >= 2.4 and wall_h <= 40.0:
				top = float(bd.ez)
				var la := _lattia(maa, top, storey, int(float(bd.levels)))
				lv = la[1]
				base = float(la[0]) - 0.3
				storey = (top - base - 0.7) / float(lv)
				if str(bd.get("lroof", "flat")) in ["gable", "hip"] and float(bd.rz) - top >= 0.9:
					var ob := _obb(loc)
					var osz: Vector2 = ob.size
					if _poly_area(loc) >= 0.8 * osz.x * osz.y:  # suorakulmainen pohja: harjakatto; muu pohja tasakatolla
						ridge_y = float(bd.rz)
		if type == "carport":
			for q in loc:
				var pituus := base + 4.3 - h(q.x, q.y) + 0.1  # pylväs omalta maaltaan katokseen
				B.mesh(self, B.boxm(Vector3(0.25, pituus, 0.25)), Vector3(q.x, base + 4.3 - pituus / 2.0, q.y), CONCRETE)
			_flat(roofs, loc, base + 4.4, Color(0.38, 0.4, 0.4, 1.0))
			continue
		var r := float(absi(hash(id)) % 100) / 100.0
		var kasarmi := type in ["military", "barracks"]
		var tiili := kasarmi or id in KESKUS or (r < 0.75 and id != ESIKUNTA_ID)
		var col := Color(BRICK, 0.5) if tiili else Color(CONCRETE, 0.0)
		_walls.set_color(col)
		for i in loc.size():
			var a := loc[i]
			var b := loc[(i + 1) % loc.size()]
			var A := Vector3(a.x, jalka, a.y)
			var Bv := Vector3(b.x, jalka, b.y)
			var C := Vector3(b.x, top, b.y)
			var D := Vector3(a.x, top, a.y)
			_quad(_walls, A, Bv, C, D)
			_wall_faces.append_array([A, Bv, C, A, C, D])
		# Betoninen sokkeli ja räystäslauta: kasarmeissa leveä ja tummanruskea (valokuvat 1968), muissa betonia.
		for i in loc.size():
			var a := loc[i]
			var b := loc[(i + 1) % loc.size()]
			var o := (b - a).normalized().orthogonal() * 0.06
			if Geometry2D.is_point_in_polygon((a + b) / 2.0 + o * 5.0, loc):
				o = -o
			# Sokkeli porrastuu maan mukaan: ylärinteessä se on 30 cm maasta, muualla lattian tasossa.
			var paloja := maxi(1, roundi(a.distance_to(b) / 3.0))
			_walls.set_color(Color(CONCRETE, 0.25))
			for j in paloja:
				var s0 := a.lerp(b, float(j) / paloja) + o
				var s1 := a.lerp(b, float(j + 1) / paloja) + o
				var yla := maxf(base + 0.9, base + 0.9 + ceilf((maxf(h(s0.x, s0.y), h(s1.x, s1.y)) + 0.3 - base - 0.9) / 0.3) * 0.3)
				_quad(_walls, Vector3(s0.x, jalka, s0.y), Vector3(s1.x, jalka, s1.y), Vector3(s1.x, yla, s1.y), Vector3(s0.x, yla, s0.y))
			var rl := top - (0.75 if kasarmi else 0.5)
			_walls.set_color(Color(RAYSTAS, 0.75) if kasarmi else Color(CONCRETE, 0.25))
			_quad(_walls, Vector3(a.x + o.x, rl, a.y + o.y), Vector3(b.x + o.x, rl, b.y + o.y),
				Vector3(b.x + o.x, top, b.y + o.y), Vector3(a.x + o.x, top, a.y + o.y))
		if ridge_y > 0.0:
			_gable(roofs, loc, top, ridge_y, int(bd.get("lridge", 0)), Color(0.27, 0.26, 0.26, 0.0 if kasarmi else 1.0),
				Color(RAYSTAS, 0.75) if kasarmi else col)
		else:
			_flat(roofs, loc, top, Color(0.26, 0.26, 0.27, 0.0))
		if kasarmi:
			_piiput(loc, top, ridge_y)
		var w0 := _win.size()
		var p0 := _putket.size()
		_windows(loc, base + 0.3, lv, storey, type, id, top)
		if id == KASARMI1_ID:
			_kasarmi1(loc, base + 0.3, top, storey, w0, p0)
		var door := _door(loc, base + 0.3)
		var ovi_y: float = door[2]
		for j in range(_win.size() - 1, w0 - 1, -1):  # ikkunat oven ja katoksen kohdalta pois
			var wp := _win[j].origin
			var puoli := _win_koko[j] / 2.0
			if Vector2(wp.x - door[0].x, wp.z - door[0].y).length() < puoli.x + 0.7 and wp.y + puoli.y > ovi_y and wp.y - puoli.y < ovi_y + 2.75:
				_ikkuna_pois(j)
		_putket_ovilta(p0, door[0])
		if NAMES.has(id):
			var m: Vector2 = door[0]
			var out: Vector2 = door[1]
			var plate := B.sign_plate(self, NAMES[id], Color(0.95, 0.95, 0.92), Color(0.12, 0.2, 0.12), 0.6, 110, Color(0.2, 0.3, 0.2), "virallinen", {"yksi": true, "laji": Kyltit.EMALI})
			var ph: float = float(plate.get_meta("height"))
			# Oven katoksen (2,6–2,9 m) ja 2. kerroksen ikkunoiden (alareuna y0 + kerros + 1,1) väliin, hallissa ikkunan yläpuolelle; matalassa
			# talossa räystään alle. Ikkunat: _windows.
			var halli := type in ["sports_hall", "garage", "fire_station"] or storey > 5.0
			var py := base + 0.3 + (storey * 0.62 + 0.75 + ph / 2.0 if halli else (storey / 2.0 + 1.85 if lv > 1 else 4.0))
			if ovi_y > base + 0.45 and lv > 1:  # ylärinteen maan tasoon nostettu ovi: kyltti seuraavaan ikkunaväliin
				py += storey
			plate.position = Vector3(m.x, minf(py, top - ph / 2.0 - 0.08), m.y)
			# Levyn takapinta (paksuus 3 cm) 5 mm seinästä; räystäslista on 6 cm seinää ulompana.
			plate.position += Vector3(out.x, 0, out.y) * (0.08 if plate.position.y + ph / 2.0 > top - 0.5 else 0.02)
			plate.rotation.y = atan2(out.x, out.y)
			var at := m + out * 2.2
			if id == 150785238:
				spots["sotilaskoti"] = [Vector3(at.x, h(at.x, at.y), at.y), "[E] Sotilaskoti: munkkikahvit (2 mk)", 2.6]
				# Sivuovi samalla seinällä: sisaret tarvitsevat apua linjastolle (sotku_game.gd, #111 idea 19).
				var side := m + out.orthogonal() * 5.0 + out * 2.2
				if Geometry2D.is_point_in_polygon(side - out * 2.6, loc):
					side = m - out.orthogonal() * 5.0 + out * 2.2
				spots["sotku"] = [Vector3(side.x, h(side.x, side.y), side.y), "[E] Sotilaskodin sivuovi: sisaret kaipaa apua linjastolle", 2.2]
				sotku_door = Vector3(side.x, h(side.x, side.y), side.y)
			elif id == 150785252:
				spots["hoikanhovi"] = [Vector3(at.x, h(at.x, at.y), at.y), "[E] Hoikanhovi: varuskuntaravintola", 2.6]
	for pair: Array in [[roofs, "res://shaders/roof.gdshader"], [_walls, "res://shaders/facade.gdshader"]]:
		var st: SurfaceTool = pair[0]
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = B.shader_mat(pair[1])
		add_child(mi)
	_collider(_wall_faces)
	_piirra_ikkunat()
	var dm := ArrayMesh.new()
	for part: Array in [[Vector3(1.3, 2.3, 0.06), Vector3(0, 1.15, 0), Color(0.85, 0.85, 0.82)], [Vector3(1.1, 2.15, 0.1), Vector3(0, 1.08, 0), Color(0.32, 0.22, 0.13)],
			[Vector3(2.0, 0.12, 1.2), Vector3(0, 2.6, 0.55), Color(0.3, 0.3, 0.31)], [Vector3(1.8, 0.2, 1.1), Vector3(0, -0.1, 0.5), CONCRETE]]:
		var st := SurfaceTool.new()
		st.append_from(B.Verkot.kuori(B.boxm(part[0])), 0, Transform3D(Basis(), part[1]))
		st.commit(dm)
		dm.surface_set_material(dm.get_surface_count() - 1, B.mat(part[2]))
	_mm(dm, _doors, Color.WHITE, -1.0)
	var askelma := BoxMesh.new()
	askelma.size = Vector3.ONE
	askelma.material = B.mat(CONCRETE)
	_mm(askelma, _askelmat, Color.WHITE, -1.0)
	_mm_ruudut(B.boxm(Vector3.ONE), _putket, B.mat(RAYSTAS), 300.0)


## KASARMI 1:n takaseinä (takakentän puoli): kolme porraskäytävää A, B ja C. Kullakin ovi katoksineen ja porrasaskelmineen
## (sama ovimalli kuin muilla taloilla), porraskäytävän pystyikkunanauha, ovivalaisin ja kirjainkyltti. Ikkunat oven
## kohdalta pois. Keskimmäinen ovi vie tupaan (kohde "kasarmi"). 60-luvun kasarmien tapaan (Puurunen 2017); oven paikat
## arvio, laserista seinän korkeus.
func _kasarmi1(loc: PackedVector2Array, lattia: float, top: float, storey: float, w0: int, p0: int) -> void:
	var cands: Array = []
	for i in loc.size():
		var a := loc[i]
		var b := loc[(i + 1) % loc.size()]
		var L := a.distance_to(b)
		if L < 15.0:
			continue
		var mid := (a + b) / 2.0
		var o := (b - a).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon(mid + o * 0.3, loc):
			o = -o
		if o.dot(kentta_at - CENTER - mid) <= 0.0:
			continue  # ei takakentän puolella
		cands.append([mid, o, L])
	if cands.is_empty():
		return
	var axis := (cands[-1][0] as Vector2 - cands[0][0] as Vector2).normalized()
	cands.sort_custom(func(p: Array, q: Array) -> bool: return (p[0] as Vector2).dot(axis) < (q[0] as Vector2).dot(axis))
	var pick: Array = [cands[0], cands[cands.size() / 2], cands[-1]] if cands.size() >= 3 else cands
	for k in pick.size():
		var m: Vector2 = pick[k][0]
		var out: Vector2 = pick[k][1]
		var y0 := _oven_taso(m, out, lattia)
		_portaat(m, out, y0)
		_doors.append(Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(m.x, y0, m.y) + Vector3(out.x, 0, out.y) * 0.04))
		var yaw := atan2(out.x, out.y)
		_putket_ovilta(p0, m)
		for j in range(_win.size() - 1, w0 - 1, -1):  # ikkunat oven ja porrasikkunan kohdalta pois
			var wp := _win[j].origin
			if Vector2(wp.x - m.x, wp.z - m.y).length() < _win_koko[j].x / 2.0 + 0.65:
				_ikkuna_pois(j)
		# Porraskäytävän pystyikkunanauha (lasi) oven yläpuolella räystääseen.
		if top - y0 - 3.6 > 1.0:
			var gl := B.mesh(self, B.boxm(Vector3(1.2, top - y0 - 3.6, 0.06)), Vector3(m.x, (y0 + 3.2 + top - 0.4) / 2.0, m.y) + Vector3(out.x, 0, out.y) * 0.05,
				Color(0.16, 0.2, 0.26))
			gl.rotation.y = yaw
		for f in range(1, 4):  # välipohjien vaakapuitteet
			var fy := lattia + f * storey + 0.1
			if fy < y0 + 3.3 or fy > top - 0.6:
				continue
			var fr := B.mesh(self, B.boxm(Vector3(1.26, 0.12, 0.08)), Vector3(m.x, fy, m.y) + Vector3(out.x, 0, out.y) * 0.07, CONCRETE)
			fr.rotation.y = yaw
		var lamp := B.mesh(self, B.boxm(Vector3(0.25, 0.25, 0.14)), Vector3(m.x, y0 + 2.95, m.y) + Vector3(out.x, 0, out.y) * 0.12 + Vector3(out.orthogonal().x, 0, out.orthogonal().y) * 1.25,
			Color(0.95, 0.93, 0.8))
		lamp.rotation.y = yaw
		var letter := B.sign_plate(self, ["A", "B", "C"][k], Color(0.95, 0.95, 0.92), Color(0.12, 0.2, 0.12), 0.4, 90, Color(0.2, 0.3, 0.2), "virallinen", {"yksi": true, "laji": Kyltit.EMALI})
		letter.position = Vector3(m.x, y0 + 3.25, m.y) + Vector3(out.x, 0, out.y) * 0.02 - Vector3(out.orthogonal().x, 0, out.orthogonal().y) * 1.25
		letter.rotation.y = yaw
		kasarmi_doors.append([m + CENTER, out])
		if k == pick.size() / 2:
			var at := m + out * 2.0
			spots["kasarmi"] = [Vector3(at.x, h(at.x, at.y), at.y), "[E] KASARMI 1, porras B: tupaan (punkat ja pinkat)", 2.2]
			var kyl := B.sign_plate(self, "KASARMI 1", Color(0.95, 0.95, 0.92), Color(0.12, 0.2, 0.12), 0.6, 110, Color(0.2, 0.3, 0.2), "virallinen", {"yksi": true, "laji": Kyltit.EMALI})
			# Porrasikkunan ja lampun (1,25 m sivussa) viereen ikkunarivien väliin.
			var ko := out.orthogonal() * (1.55 + float(kyl.get_meta("width")) / 2.0)
			kyl.position = Vector3(m.x + ko.x, lattia + storey * (0.5 if y0 < lattia + 0.45 else 1.5) + 1.65, m.y + ko.y) + Vector3(out.x, 0, out.y) * 0.02
			kyl.rotation.y = yaw


static func _poly_area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].x * p[(i + 1) % p.size()].y - p[(i + 1) % p.size()].x * p[i].y
	return absf(a) / 2.0


## Harjakatto suorakulmaiselle pohjalle: räystäs y, harja ridge; ridge_ax 0 = harja pisimmän seinän suuntaan (laser), 1 = poikki.
## Räystäs ulkonee 0,45 m, päädyt umpinaisia (kolmio seinävärillä).
func _gable(roofs: SurfaceTool, loc: PackedVector2Array, y: float, ridge: float, ridge_ax: int, col: Color, wall_col: Color) -> void:
	var ob := _obb(loc)
	var ax: Vector2 = ob.ax if ridge_ax == 0 else (ob.ay as Vector2)
	var ay: Vector2 = (ob.ay as Vector2) if ridge_ax == 0 else -(ob.ax as Vector2)
	var sz: Vector2 = ob.size
	var hl := (sz.x if ridge_ax == 0 else sz.y) / 2.0
	var hw := (sz.y if ridge_ax == 0 else sz.x) / 2.0
	var c: Vector2 = ob.center
	var drop := (ridge - y) / maxf(hw, 0.5) * 0.45
	var p := func(u: float, v: float, yy: float) -> Vector3:
		var q := c + ax * u + ay * v
		return Vector3(q.x, yy, q.y)
	roofs.set_color(col)
	_quad(roofs, p.call(-hl - 0.3, -hw - 0.45, y - drop), p.call(hl + 0.3, -hw - 0.45, y - drop), p.call(hl + 0.3, 0.0, ridge), p.call(-hl - 0.3, 0.0, ridge))
	_quad(roofs, p.call(-hl - 0.3, hw + 0.45, y - drop), p.call(-hl - 0.3, 0.0, ridge), p.call(hl + 0.3, 0.0, ridge), p.call(hl + 0.3, hw + 0.45, y - drop))
	_walls.set_color(wall_col)
	for sgn: float in [-1.0, 1.0]:
		for v in [p.call(sgn * hl, -hw, y), p.call(sgn * hl, hw, y), p.call(sgn * hl, 0.0, ridge)]:
			_walls.add_vertex(v)
		for v in [p.call(sgn * hl, hw, y), p.call(sgn * hl, -hw, y), p.call(sgn * hl, 0.0, ridge)]:
			_walls.add_vertex(v)


func _flat(st: SurfaceTool, loc: PackedVector2Array, y: float, col: Color) -> void:
	var tris := Geometry2D.triangulate_polygon(loc)
	st.set_color(col)
	for ix in tris:
		st.add_vertex(Vector3(loc[ix].x, y, loc[ix].y))


enum { IK_TAVALLINEN, IK_KASARMI, IK_ESIKUNTA }
const IKKUNA_MAASTA := 0.35  # ikkunan alareuna vähintään näin ylhäällä maasta (sokkeli on 0,3–0,6 m)


## Maanpinta talon seinien vierellä [alin, ylin] 2 m:n välein ja 0,8 m seinästä kumpaankin suuntaan.
func _maa_ymparilla(loc: PackedVector2Array) -> Vector2:
	var v := Vector2(INF, -INF)
	for i in loc.size():
		var a := loc[i]
		var b := loc[(i + 1) % loc.size()]
		var n := maxi(1, int(a.distance_to(b) / 2.0))
		var o := (b - a).normalized().orthogonal() * 0.8
		for k in n + 1:
			for s: float in [-1.0, 1.0]:
				var q := a.lerp(b, float(k) / n) + o * s
				var y := h(q.x, q.y)
				v = Vector2(minf(v.x, y), maxf(v.y, y))
	return v


## Ylin maa aukon edessä: q seinässä, dir seinän suunta, puoli = aukon puolileveys.
func _maa_edessa(q: Vector2, dir: Vector2, out: Vector2, puoli: float) -> float:
	var y := -INF
	for u: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for d: float in [0.1, 0.6]:
			var p := q + dir * (puoli * u) + out * d
			y = maxf(y, h(p.x, p.y))
	return y


## Alin lattia ja kerrosluku [y, kerroksia], kun räystään korkeus tunnetaan (laser). maa = alin ja ylin maa seinän vierellä. Lattia on
## ylärinteen maan yläpuolella, jos kerrokset mahtuvat siitä räystääseen (alarinteessä korkea sokkeli). Muuten talo on rinnetalo:
## alin kerros on alarinteen maan tasossa ja ylärinteessä osin maan sisällä (kasarmit: 3 kerrosta alarinteeseen, 2 ylärinteeseen).
func _lattia(maa: Vector2, top: float, kerros: float, osm: int) -> Array:
	var katto := top - 0.4
	var kuiva := maa.y + 0.1
	if kerros > 5.0:  # halli: yksi korkea tila
		var y := minf(kuiva, katto - 2.6)
		return [y, maxi(1, roundi((katto - y) / kerros))]
	var n := osm if osm > 0 else maxi(1, roundi((katto - maa.x - 0.2) / kerros))
	if (katto - kuiva) / n >= 2.6:
		return [kuiva, n]
	if osm <= 0 and n > 1 and maa.y - maa.x < 1.2:  # loiva rinne: ei kellaria, vaan kerros vähemmän
		return [kuiva, n - 1]
	return [maxf(maa.x + 0.2, katto - n * (kerros + 0.3)), n]


## Ikkunat. Kasarmeissa nauha pitkillä sivuilla (NAUHA_*: ikkuna ja vaalea levy vuorotellen, joka toisessa välissä syöksytorvi) ja
## päädyt umpitiiltä; esikunnassa leveät tummat lasit betonipilarien väleissä; muissa harvempi rivi.
func _windows(loc: PackedVector2Array, y0: float, levels: int, storey: float, type: String, id: int, top: float) -> void:
	var kasarmi := type in ["military", "barracks"]
	var pitka: Vector2 = _obb(loc).ax
	for i in loc.size():
		var a := loc[i]
		var b := loc[(i + 1) % loc.size()]
		var L := a.distance_to(b)
		if L < 5.0:
			continue
		var dir := (b - a) / L
		var out := dir.orthogonal()
		if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.3, loc):
			out = -out
		if kasarmi and absf(dir.dot(pitka)) < 0.7:
			continue  # pääty
		var hall := type in ["sports_hall", "garage", "fire_station"] or storey > 5.0
		var koko := Vector3(2.2, 1.3 if hall else 1.0, IK_TAVALLINEN)
		var n := int(L / 3.2)
		var kesk := storey * 0.62 if hall else 1.6
		if kasarmi:
			n = roundi(L / NAUHA_JAKO)
			koko = Vector3(NAUHA_IKKUNA, NAUHA_H, IK_KASARMI)
			kesk = NAUHA_ALA + NAUHA_H / 2.0
		elif id == ESIKUNTA_ID:
			n = roundi(L / 6.2)
			koko = Vector3(L / n - 0.45, 2.3, IK_ESIKUNTA)
			kesk = 1.55
		var bas := Basis(Vector3.UP, atan2(out.x, out.y))
		for lv in levels:
			for k in n:
				var q := a + dir * (L * (k + 0.5) / n) + out * 0.03
				var y := y0 + lv * storey + kesk
				# Rinteessä alin kerros on osin maan sisällä: ikkunasta jää maan päällinen osa (matala kellari-ikkuna) tai ei mitään.
				var ala := _maa_edessa(q, dir, out, koko.x / 2.0) + IKKUNA_MAASTA
				var tama := koko
				if y - koko.y / 2.0 < ala:
					tama.y = floorf((y + koko.y / 2.0 - ala) / 0.25) * 0.25
					if tama.y < 0.5:
						continue
					y += (koko.y - tama.y) / 2.0
				_win.append(Transform3D(bas, Vector3(q.x, y, q.y)))
				_win_koko.append(tama)
				if kasarmi and tama.y == koko.y:  # vaalea levynauha ikkunoiden takana
					var ya := y0 + lv * storey + NAUHA_ALA
					var c := a + dir * maxf(L * float(k) / n, 0.35) + out * 0.025
					var d := a + dir * minf(L * float(k + 1) / n, L - 0.35) + out * 0.025
					_walls.set_color(Color(LEVY, 0.75))
					_quad(_walls, Vector3(c.x, ya, c.y), Vector3(d.x, ya, d.y), Vector3(d.x, ya + NAUHA_H, d.y), Vector3(c.x, ya + NAUHA_H, c.y))
		# Kellari-ikkunat korkeaan sokkeliin (alarinne), joka toiseen väliin. Sokkeli on 6 cm seinää ulompana.
		for k in range(0, n, 2):
			var q := a + dir * (L * (k + 0.5) / n) + out * 0.09
			var koko_k := Vector3(1.4, 0.6, IK_TAVALLINEN)
			if y0 - 0.75 - _maa_edessa(q, dir, out, 0.7) >= 0.5:
				_win.append(Transform3D(bas, Vector3(q.x, y0 - 0.45, q.y)))
				_win_koko.append(koko_k)
		if kasarmi:
			for k in range(1, n, 2):
				var q := a + dir * (L * float(k) / n) + out * 0.08
				var ala := h(q.x, q.y) - 0.1
				var yla := top - 0.6
				_putket.append(Transform3D(bas * Basis.from_scale(Vector3(0.12, yla - ala, 0.12)), Vector3(q.x, (yla + ala) / 2.0, q.y)))


func _ikkuna_pois(j: int) -> void:
	_win.remove_at(j)
	_win_koko.remove_at(j)


## Syöksytorvet pois oven ja sen kylttien kohdalta (kyltti enintään 4 m sivussa).
func _putket_ovilta(alku: int, ovi: Vector2) -> void:
	for j in range(_putket.size() - 1, alku - 1, -1):
		if Vector2(_putket[j].origin.x - ovi.x, _putket[j].origin.z - ovi.y).length() < 4.6:
			_putket.remove_at(j)


## Kasarmin tiiliset hormit räystään takana 15 m:n välein kummallakin lappeella (valokuva 1968).
func _piiput(loc: PackedVector2Array, y: float, ridge: float) -> void:
	var ob := _obb(loc)
	var sz: Vector2 = ob.size
	var n := int(sz.x / 15.0)
	var bas := Basis(Vector3.UP, atan2(ob.ay.x, ob.ay.y))
	for k in n:
		for sgn: float in [-1.0, 1.0]:
			var q: Vector2 = ob.center + ob.ax * (sz.x * ((k + 0.5) / n - 0.5)) + ob.ay * sgn * sz.y * 0.34
			if not Geometry2D.is_point_in_polygon(q, loc):
				continue
			var pohja := y + (maxf(ridge - y, 0.0)) * 0.32
			for osa: Array in [[Vector3(1.1, 1.3, 0.8), 0.45, Color(BRICK, 0.5)], [Vector3(1.24, 0.1, 0.94), 1.15, Color(RAYSTAS, 0.25)]]:
				_laatikko(Transform3D(bas, Vector3(q.x, pohja + osa[1], q.y)), osa[0], osa[2])


## Laatikko seinämeshiin (facade.gdshader: tiili, betoni tai lauta värin alfasta).
func _laatikko(xf: Transform3D, koko: Vector3, vari: Color) -> void:
	_walls.set_color(vari)
	for v: Vector3 in B.boxm(koko).get_faces():
		_walls.add_vertex(xf * v)


## Ikkunat multimesheinä: puite ja lasi näkyvät kaukaa, ruudunpuitteet vain läheltä (Kajaanin talojen tapaan).
func _piirra_ikkunat() -> void:
	var lasi := StandardMaterial3D.new()
	lasi.albedo_color = Color(0.1, 0.14, 0.2)
	lasi.metallic = 0.7
	lasi.roughness = 0.08
	var lajit := {}
	for i in _win.size():
		var k := _win_koko[i].snapped(Vector3(0.05, 0.05, 1.0))
		if not lajit.has(k):
			var uusi: Array[Transform3D] = []
			lajit[k] = uusi
		lajit[k].append(_win[i])
	for k: Vector3 in lajit:
		var puite := B.mat(RAYSTAS.darkened(0.4) if int(k.z) == IK_ESIKUNTA else Color(0.93, 0.93, 0.9))
		_mm_ruudut(B.boxm(Vector3(k.x, k.y, 0.06)), lajit[k], puite, 500.0)
		_mm_ruudut(B.boxm(Vector3(k.x - 0.14, k.y - 0.14, 0.08)), lajit[k], lasi, 0.0)
		_mm_ruudut(_ruudut(k), lajit[k], puite, 170.0)


## Ruudunpuitteet: tavallisessa ikkunassa keskipuite ja tuuletusruutu, kasarmin nauhassa neljä kapeaa ruutua ja kahdessa keskimmäisessä
## matala tuuletusruutu alhaalla (valokuva 1968), esikunnassa neljä leveää ruutua ja tumma umpiosa alareunassa. Vesipelti alla.
static func _ruudut(k: Vector3) -> ArrayMesh:
	var osat: Array = [[Vector3(k.x + 0.1, 0.05, 0.16), Vector3(0, -k.y / 2.0 - 0.01, 0.05)]]
	if int(k.z) == IK_TAVALLINEN:
		osat.append([Vector3(0.07, k.y - 0.1, 0.11), Vector3(k.x * 0.17, 0, 0)])
		osat.append([Vector3(k.x * 0.33, 0.06, 0.11), Vector3(k.x * 0.335, k.y * 0.17, 0)])
	else:
		for i in [-1, 0, 1]:
			osat.append([Vector3(0.07, k.y - 0.1, 0.11), Vector3(k.x * 0.25 * i, 0, 0)])
		if int(k.z) == IK_KASARMI:
			osat.append([Vector3(k.x * 0.5, 0.06, 0.11), Vector3(0, -k.y * 0.24, 0)])
		else:
			osat.append([Vector3(k.x - 0.1, 0.7, 0.1), Vector3(0, -k.y / 2.0 + 0.4, 0)])
	var st := SurfaceTool.new()
	for o: Array in osat:
		st.append_from(B.Verkot.kuori(B.boxm(o[0])), 0, Transform3D(Basis(), o[1]))
	return st.commit()


const MM_RUUTU := 120.0  # näkyvyysetäisyys mitataan ruudun keskeltä (kajaani.gd _multimesh)

func _mm_ruudut(mesh: Mesh, xfs: Array[Transform3D], m: Material, vis: float) -> void:
	var ruudut := {}
	for xf in xfs:
		var k := Vector2i(floori(xf.origin.x / MM_RUUTU), floori(xf.origin.z / MM_RUUTU))
		if not ruudut.has(k):
			ruudut[k] = []
		ruudut[k].append(xf)
	for k: Vector2i in ruudut:
		var o := Vector3((k.x + 0.5) * MM_RUUTU, 0, (k.y + 0.5) * MM_RUUTU)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = ruudut[k].size()
		for i in ruudut[k].size():
			mm.set_instance_transform(i, (ruudut[k][i] as Transform3D).translated(-o))
		var mmi := MultiMeshInstance3D.new()
		mmi.position = o
		mmi.multimesh = mm
		mmi.material_override = m
		if vis > 0.0:
			mmi.visibility_range_end = vis + MM_RUUTU * 0.7
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


func _door(loc: PackedVector2Array, y0: float) -> Array:
	var best := 0
	var bd := INF
	for i in loc.size():
		var a := loc[i]
		var b := loc[(i + 1) % loc.size()]
		if a.distance_to(b) < 3.0:
			continue
		var mid := (a + b) / 2.0
		var o := (b - a).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon(mid + o * 0.3, loc):
			o = -o
		var d := 50.0
		for s: Array in _road_grid.get(Vector2i(floori((mid.x + CENTER.x) / 40.0), floori((mid.y + CENTER.y) / 40.0)), []):
			d = minf(d, Geometry2D.get_closest_point_to_segment(mid + o * 2.0 + CENTER, s[0], s[1]).distance_to(mid + o * 2.0 + CENTER))
		if d < bd:
			bd = d
			best = i
	var a2 := loc[best]
	var b2 := loc[(best + 1) % loc.size()]
	var m := (a2 + b2) / 2.0
	var out := (b2 - a2).normalized().orthogonal()
	if Geometry2D.is_point_in_polygon(m + out * 0.3, loc):
		out = -out
	# Jyrkässä rinteessä ovi on maan tasossa (kellarikerros tai ylärinne), loivassa portaiden päässä (_portaat).
	y0 = _oven_taso(m, out, y0)
	_doors.append(Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(m.x, y0, m.y) + Vector3(out.x, 0, out.y) * 0.04))
	_portaat(m, out, y0)
	return [m, out, y0]


## Betoniportaat ovelta maahan (V-735): rinteessä talon lattia on ylärinteen tasossa, joten alarinteen ovi jää maan
## yläpuolelle. Tasanne on oven laatan (dm, ulottuu 1,05 m seinästä) alla maahan asti, ja askelmat laskevat siitä ulospäin,
## kunnes maa tulee vastaan. Törmäys on luiska askelmien nokkien kautta.
const OVI_KORKEIN := 2.2  # m maasta: tätä ylempänä ovi siirtyy maan tasoon
const PORRAS_LAATTA := 1.05
const PORRAS_ETENEMA := 0.3
const PORRAS_NOUSU := 0.16

## Kynnyksen korkeus: lattia, tai maan taso, jos lattia on maan sisällä (ylärinne) tai yli OVI_KORKEIN maasta (kellarikerros).
func _oven_taso(m: Vector2, out: Vector2, lattia: float) -> float:
	var maa := _maa_edessa(m, out.orthogonal(), out, 0.65)
	if lattia - maa > OVI_KORKEIN:
		return maa + 0.2
	return maxf(lattia, maa + 0.04)


func _portaat(m: Vector2, out: Vector2, y0: float) -> void:
	var maa := func(d: float) -> float: return h(m.x + out.x * d, m.y + out.y * d)
	if y0 - float(maa.call(PORRAS_LAATTA)) < 0.24:
		return  # laatta (20 cm) riittää maahan
	var bas := Basis(Vector3.UP, atan2(out.x, out.y))
	var pala := func(d0: float, d1: float, yla: float, lev: float) -> void:
		var ala := minf(float(maa.call(d0)), float(maa.call(d1))) - 0.25
		var c := m + out * (d0 + d1) / 2.0
		_askelmat.append(Transform3D(bas * Basis.from_scale(Vector3(lev, yla - ala, d1 - d0)), Vector3(c.x, (yla + ala) / 2.0, c.y)))
	pala.call(0.0, PORRAS_LAATTA, y0 - 0.19, 1.8)
	var n := 0
	while n < 24 and y0 - (n + 1) * PORRAS_NOUSU > float(maa.call(PORRAS_LAATTA + (n + 0.5) * PORRAS_ETENEMA)) + 0.03:
		pala.call(PORRAS_LAATTA + n * PORRAS_ETENEMA, PORRAS_LAATTA + (n + 1) * PORRAS_ETENEMA, y0 - (n + 1) * PORRAS_NOUSU, 1.8)
		n += 1
	var loppu := PORRAS_LAATTA + n * PORRAS_ETENEMA
	var sivu := out.orthogonal() * 0.9
	var q := func(d: float, k: float, y: float) -> Vector3:
		return Vector3(m.x + out.x * d + sivu.x * k, y, m.y + out.y * d + sivu.y * k)
	var y1: float = maa.call(loppu + 0.15)
	for t: Array in [[0.0, y0, PORRAS_LAATTA, y0], [PORRAS_LAATTA, y0, loppu + 0.15, y1]]:  # tasanne ja luiska
		var a: Vector3 = q.call(t[0], -1.0, t[1])
		var b: Vector3 = q.call(t[0], 1.0, t[1])
		var c2: Vector3 = q.call(t[2], 1.0, t[3])
		var d2: Vector3 = q.call(t[2], -1.0, t[3])
		_wall_faces.append_array([a, b, c2, a, c2, d2])
	for k: float in [-1.0, 1.0]:  # kyljet
		var a: Vector3 = q.call(0.0, k, y0)
		var b: Vector3 = q.call(PORRAS_LAATTA, k, y0)
		var c2: Vector3 = q.call(loppu + 0.15, k, y1)
		var alas := Vector3(0, y0 - y1 + 1.0, 0)
		_wall_faces.append_array([a, b, b - alas, a, b - alas, a - alas, b, c2, b - alas])


func _mm(mesh: Mesh, xfs: Array[Transform3D], col: Color, metal: float) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if metal >= 0.0:
		var m := B.mat(col).duplicate() as StandardMaterial3D
		m.metallic = metal
		m.roughness = 0.1
		mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


# --- Kentät: Prikaatinkenttä (juoksurata ja nurmi), Lippukenttä lipputankoineen ------------------------------------

func _area(name_part: String, kind: String) -> PackedVector2Array:
	for ar: Dictionary in data.areas:
		if ar.kind == kind and String(ar.name).contains(name_part):
			return _pts(ar.pts)
	return PackedVector2Array()


static func _obb(pts: PackedVector2Array) -> Dictionary:
	var best := {}
	var ba := INF
	for i in pts.size():
		var ax := (pts[(i + 1) % pts.size()] - pts[i]).normalized()
		var ay := ax.orthogonal()
		var lo := Vector2(INF, INF)
		var hi := -lo
		for q in pts:
			var u := Vector2(q.dot(ax), q.dot(ay))
			lo = lo.min(u)
			hi = hi.max(u)
		var s := hi - lo
		if s.x * s.y < ba:
			ba = s.x * s.y
			var c := (lo + hi) / 2.0
			if s.x < s.y:
				best = {"center": ax * c.x + ay * c.y, "ax": ay, "ay": -ax, "size": Vector2(s.y, s.x)}
			else:
				best = {"center": ax * c.x + ay * c.y, "ax": ax, "ay": ay, "size": s}
	return best


var pitch_obb := {}
## Juoksurata Cooperin testiä varten (cooper_game.gd): "root" (kentän solmu, +X pituussuunta), "S" suoran pituus,
## "R" 1. radan mittalinjan säde (sisäreuna R − 0,3), "lane" ratojen leveys ja "out" radan ulkoreunan säde.
var track := {}


func _build_fields() -> void:
	var pitch := _area("prikaatinkenttä", "pitch")
	if pitch.size() >= 3:
		var o := _obb(pitch)
		pitch_obb = o
		var c: Vector2 = o.center
		var ax: Vector2 = o.ax
		var ay: Vector2 = o.ay
		var sz: Vector2 = o.size
		var y := hk(c.x, c.y)
		var root := Node3D.new()
		root.position = Vector3(c.x - CENTER.x, y, c.y - CENTER.y)
		root.rotation.y = -atan2(ax.y, ax.x)  # +X kentän pituussuunta
		add_child(root)
		# Juoksurata (punaruskea tartan) ja nurmi: ovaali = suorakulmio + puolikaaret. Vakiomittainen 400 m:n rata
		# (sisäsäde 36,5 m, suorat 84,39 m, kuusi 1,22 m:n rataa), jos se mahtuu kentälle; muuten kentän kokoinen.
		var L: float = sz.x * 0.94
		var W: float = sz.y * 0.94
		var lanes := 6
		var ri := 36.5
		var straight := 84.39
		if 2.0 * (ri + lanes * 1.22) > W or straight + 2.0 * (ri + lanes * 1.22) > L:
			ri = W / 2.0 - 7.0
			straight = maxf(L - W, 1.0)
		var r := ri + lanes * 1.22
		_oval(root, straight, r, 0.06, "tartan")
		_oval(root, straight, ri, 0.08, "nurmi")
		for k in lanes + 1:  # ratojen valkoiset viivat
			_oval_line(root, straight, ri + k * 1.22, 0.1)
		B.mesh(root, B.boxm(Vector3(0.12, 0.02, ri * 2.0)), Vector3(0, 0.1, 0), Color(0.95, 0.95, 0.92))  # keskiviiva
		# Mittalinja 0,3 m sisäreunasta: vakioradalla kierros 400,0 m.
		track = {"root": root, "S": straight, "R": ri + 0.3, "lane": 1.22, "out": r}  # out = radan ulkoreuna
		# Cooperin testin lähtöpaikka: kotisuoran alku radan ulkopuolella (vääpeli seisoo siinä testin aikana).
		var cs: Vector3 = root.transform * Vector3(-straight / 2.0 + 2.0, 0, r + 2.2)
		spots["cooper"] = [kp(Vector2(cs.x + CENTER.x, cs.z + CENTER.y)), "[E] Cooperin testi: 12 min juoksu (arkisin klo 8–16)", 2.6]
		var sign := B.sign_plate(self, "PRIKAATINKENTTÄ", Color(0.95, 0.95, 0.92), Color(0.12, 0.2, 0.12), 0.6, 110, Color(0.2, 0.3, 0.2), "virallinen", {"yksi": true, "laji": Kyltit.EMALI})
		var sp := c - ay * (W / 2.0 + 4.0)
		_post_sign(sign, sp, -ay)
	var lip := _area("Lippukenttä", "square")
	if lip.size() >= 3:
		var lc := Vector2.ZERO
		for q in lip:
			lc += q
		lc /= lip.size()
		var tris := Geometry2D.triangulate_polygon(lip)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ix in tris:
			st.set_normal(Vector3.UP)
			st.add_vertex(kp(lip[ix], 0.1))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _pinta("asfaltti")
		add_child(mi)
		for k in 3:
			_flagpole(lc + Vector2(-6.0 + k * 6.0, 0))
		# Valatilaisuuden paikka (vala_game.gd, #111 idea 17): rivistö 12 m lipputangoista kentän avoimella puolella
		# (Kajaanin kehyksen +Z), kasvot tankoihin. vala_root: +X rivin suunta, +Z eteen (tankoihin päin).
		vala_root = Node3D.new()
		vala_root.position = kp(lc + Vector2(0, 12.0), 0.1)
		vala_root.rotation.y = PI
		add_child(vala_root)
		spots["vala"] = [kp(lc + Vector2(10.0, 13.0)), "[E] Valatilaisuus: riviin Lippukentälle (pe–la klo 12–15)", 3.0]
		var vplate := B.sign_plate(self, "VALATILAISUUS PE JA LA KLO 12", Color(0.95, 0.95, 0.92), Color(0.12, 0.2, 0.12), 0.36, 80, Color(0.2, 0.3, 0.2), "virallinen", {"yksi": true, "laji": Kyltit.EMALI})
		_post_sign(vplate, lc + Vector2(12.5, 13.0), Vector2(-1, 0))


func _oval(root: Node3D, straight: float, r: float, y: float, pinta: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := PackedVector3Array()
	for k in 33:
		var a := -PI / 2.0 + PI * k / 32.0
		ring.append(Vector3(straight / 2.0 + cos(a) * r, y, sin(a) * r))
	for k in 33:
		var a := PI / 2.0 + PI * k / 32.0
		ring.append(Vector3(-straight / 2.0 + cos(a) * r, y, sin(a) * r))
	for i in ring.size():
		for v in [Vector3(0, y, 0), ring[i], ring[(i + 1) % ring.size()]]:  # myötäpäivään ylhäältä = etupinta
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _pinta(pinta)
	root.add_child(mi)


func _oval_line(root: Node3D, straight: float, r: float, y: float) -> void:
	var prev := Vector3.INF
	var pts: Array[Vector3] = []
	for k in 33:
		var a := -PI / 2.0 + PI * k / 32.0
		pts.append(Vector3(straight / 2.0 + cos(a) * r, y, sin(a) * r))
	for k in 33:
		var a := PI / 2.0 + PI * k / 32.0
		pts.append(Vector3(-straight / 2.0 + cos(a) * r, y, sin(a) * r))
	pts.append(pts[0])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in pts:
		if prev != Vector3.INF:
			var o := (p - prev).normalized().cross(Vector3.UP) * 0.05
			for v in [prev - o, p - o, p + o, prev - o, p + o, prev + o]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
		prev = p
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := B.mat(Color(0.95, 0.95, 0.92))
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	root.add_child(mi)


## Kyltti kahden tolpan päällä, levy hieman taakse kallistettuna (luettava kävelijän kamerasta). face = lukusuunta.
func _post_sign(plate: Node3D, at: Vector2, face: Vector2) -> void:
	var w: float = float(plate.get_meta("width"))
	var y := hk(at.x, at.y)
	var yaw := atan2(face.x, face.y)
	plate.position = kp(at, 2.3)
	plate.rotation = Vector3(-0.12, yaw, 0)
	var side := face.orthogonal() * w * 0.36
	Kyltit.jaloille(plate, minf(kp(at + side).y, kp(at - side).y) - 0.1, false)  # putket levyn takana, rinteessä alempaan maahan asti
	var body := StaticBody3D.new()
	body.position = kp(at, 1.2)
	body.rotation.y = yaw
	body.add_child(B.box_shape(Vector3(w, 2.4, 0.2)))
	add_child(body)


func _flagpole(k: Vector2) -> void:
	var p := kp(k)
	B.mesh(self, B.cyl(0.05, 0.08, 12.0, 8), p + Vector3(0, 6.0, 0), Color(0.92, 0.92, 0.9))
	B.mesh(self, B.sphere(0.1, 8), p + Vector3(0, 12.05, 0), Color(0.85, 0.7, 0.3))
	# Suomen lippu: valkoinen kangas ja sininen risti (risti tankoon päin, mittasuhteet 18:11).
	var f := Node3D.new()
	f.position = p + Vector3(0.95, 11.2, 0)
	add_child(f)
	B.mesh(f, B.boxm(Vector3(1.8, 1.1, 0.02)), Vector3.ZERO, Color(0.97, 0.97, 0.97))
	B.mesh(f, B.boxm(Vector3(1.8, 0.3, 0.03)), Vector3.ZERO, Color(0.0, 0.21, 0.5))
	B.mesh(f, B.boxm(Vector3(0.3, 1.1, 0.03)), Vector3(-0.25, 0, 0), Color(0.0, 0.21, 0.5))


# --- Pääportti: KAINUUN PRIKAATI -kyltti, vartiopuomi, vartiokoppi ja vartiomies, pysäkki ------------------------

func _road_dir_at(k: Vector2) -> Vector2:
	var best := INF
	var dir := Vector2(0, 1)
	for s: Array in _road_grid.get(Vector2i(floori(k.x / 40.0), floori(k.y / 40.0)), []):
		if s[3]:
			continue
		var q := Geometry2D.get_closest_point_to_segment(k, s[0], s[1])
		if q.distance_to(k) < best:
			best = q.distance_to(k)
			dir = ((s[1] as Vector2) - (s[0] as Vector2)).normalized()
	return dir


## Puna-valkoinen puomi: tolppa (vastapaino) post-kohdassa, puomi suuntaan along, tukipukki päässä.
func _boom(post: Vector2, along: Vector2, length: float) -> void:
	var n := int(length / Piha.PUOMI_OSA)
	var tyvi := kp(post)
	var paa := kp(post + along * (0.05 + n * Piha.PUOMI_OSA - 0.30))
	var puomi := Piha.puomi(n, snappedf(paa.y - tyvi.y, 0.01))
	puomi.position = tyvi
	puomi.rotation.y = atan2(-along.y, along.x)  # paikallinen +X = along
	add_child(puomi)
	var este := StaticBody3D.new()
	este.add_child(B.box_shape(Vector3(0.48, 1.2, 0.42), Vector3(0, 0.6, 0)))
	puomi.add_child(este)


func _build_gate() -> void:
	var dir := _road_dir_at(GATE)  # Prikaatintien suunta portilla, ulospäin (pysäkille ja Kajaaniin päin)
	if dir.dot(STOP - GATE) < 0.0:
		dir = -dir
	var across := dir.orthogonal()
	# Aukko kiinni koko leveydeltä (vartioston kulmasta pyörätien taakse): kulku vain vartiomiehen kautta (pass_gate).
	var gu := (GAP_B - GAP_A).normalized()
	gate_out = gu.orthogonal()
	if gate_out.dot(STOP - GAP_A) < 0.0:
		gate_out = -gate_out
	var gl := GAP_A.distance_to(GAP_B)
	var stop := StaticBody3D.new()
	stop.position = kp((GAP_A + GAP_B) / 2.0, 1.2)
	stop.rotation.y = atan2(gate_out.x, gate_out.y)
	stop.add_child(B.box_shape(Vector3(gl, 4.0, 0.5)))
	add_child(stop)
	# Kaksi puomia (OSM: Pääportti - Saapuva ja - Poistuva) aidan linjalla: vartioston päästä ja pyörätien portin vierestä
	# keskelle, yhdessä ne sulkevat ajoradat.
	_boom(GAP_A + gu * 1.0, gu, 7.4)
	_boom(GAP_A + gu * 15.8, -gu, 7.2)
	# Pyörätien verkkoportti aukon B-päässä (kiinni) tolppineen.
	var pg := GAP_B - gu * 2.0
	var pgate := Node3D.new()
	pgate.position = kp(pg)
	pgate.rotation.y = atan2(gate_out.x, gate_out.y)
	add_child(pgate)
	for sx: float in [-2.0, 2.0]:
		B.mesh(pgate, B.cyl(0.06, 0.06, 2.3, 8), Vector3(sx, 1.15, 0), Color(0.55, 0.57, 0.56))
	B.mesh(pgate, B.boxm(Vector3(3.8, 0.05, 0.05)), Vector3(0, 1.95, 0), Color(0.55, 0.57, 0.56))
	B.mesh(pgate, B.boxm(Vector3(3.8, 0.05, 0.05)), Vector3(0, 0.15, 0), Color(0.55, 0.57, 0.56))
	var net := MeshInstance3D.new()
	var nq := QuadMesh.new()
	nq.size = Vector2(3.8, 1.8)
	net.mesh = nq
	net.position = Vector3(0, 1.05, 0)
	net.material_override = _net_mat(3.8, 1.8)
	pgate.add_child(net)
	var ps := B.sign_plate(self, "PÄÄPORTTI\nSEIS · STOP", Color(0.97, 0.97, 0.95), Color(0.75, 0.08, 0.08), 0.5, 80, Color(0.75, 0.08, 0.08), "lihava", {"yksi": true, "laji": Kyltit.EMALI, "otsikko": true})
	var psx := 5.5  # tien viereen: molemmat tolpat (levyn leveys) ajoradan ulkopuolelle
	while psx < 14.0 and range(-2, 3).any(func(i: int) -> bool: return _road_at(GATE + dir * 14.0 + across * (psx + i * 0.25 * float(ps.get_meta("width")))) == 2):
		psx += 0.5
	_post_sign(ps, GATE + dir * 14.0 + across * psx, dir)
	# KAINUUN PRIKAATI tiilimuurissa tien varressa portin ulkopuolella (kadulta tultaessa luettava, fontti 150).
	var wx := 8.0  # muuri (7 m) ajoradan ja polkujen ulkopuolelle
	while wx < 24.0 and range(-4, 5).any(func(i: int) -> bool: return _road_at(GATE + dir * 14.0 - across * (wx + i)) != 0):
		wx += 0.5
	var wall_at := GATE + dir * 14.0 - across * wx
	sign_wall = wall_at
	sign_out = dir
	var wy := atan2(dir.x, dir.y)
	var wall := StaticBody3D.new()
	wall.position = kp(wall_at, 0.9)
	wall.rotation.y = wy
	add_child(wall)
	B.mesh(wall, B.boxm(Vector3(7.0, 1.8, 0.6)), Vector3.ZERO, BRICK)
	B.mesh(wall, B.boxm(Vector3(7.2, 0.15, 0.7)), Vector3(0, 0.95, 0), CONCRETE)
	wall.add_child(B.box_shape(Vector3(7.0, 1.8, 0.6)))
	# Vihreä levy ja messinkikirjaimet muurin pinnassa.
	var kp_sign := Node3D.new()
	kp_sign.name = "PrikaatinKyltti"
	wall.add_child(kp_sign)
	kp_sign.position = Vector3(0, 0.05, 0.3)
	var kirj := Kyltit.irtokirjaimet(kp_sign, "KAINUUN PRIKAATI", Color(0.95, 0.80, 0.42), 0.44, {"metalli": true, "syv": 0.05, "rako": 0.01, "kisko": false})
	kirj.position.z = 0.05
	Kyltit.pohjalevy(kp_sign, Vector2(float(kirj.get_meta("width")) + 0.6, 0.95), Color(0.1, 0.25, 0.15), Color(0.85, 0.75, 0.4))
	# Vartiomies vartioston vieressä portin aukossa aidan ulkopuolella, kasvot tulijaan päin (ulos, gate_out).
	var gp := GAP_A + gu * 1.8 + gate_out * 1.0  # aukon vartioston päässä, aidan ulkopuolella
	guard = Looks.make(self, Sotilas.look({"skin": Color(0.93, 0.78, 0.68), "hair": "Hair_Buzzed", "hair_color": Color(0.45, 0.35, 0.22), "height": 1.8}))
	Sotilas.dress(guard, false, false)  # maastopuku ja maihinnousukengät kuten kentän sotilailla
	guard.position = kp(gp)
	guard.rotation.y = atan2(gate_out.x, gate_out.y) + PI  # hahmo katsoo oletuksena -Z:aan: kasvot ulos
	# Baretti (vihreä, M62-asu) ja rynnäkkökivääri olalla.
	Looks.add_beret(guard, Color(0.2, 0.31, 0.16))
	# Vartiomies seisoo levossa (Sulkeisjärjestysopas 2.2: vasen jalka jalkaterän mitan sivulla), kivääri hihnasta
	# oikealla olalla (2.5, kuva 3), ja ottaa asennon (2.1) ja katsoo tulijaan, kun tämä on lähellä (_process). Kättä hän ei vie
	# lakkiin: oikea käsi pitää hihnaa.
	guard_sul = Sulkeis.new(guard)
	guard_sul.asento(true)
	guard_sul.ota_ase("olalla")
	guard_sul.lepo(true)
	spots["vartija"] = [kp(GAP_A + gu * 3.4 + gate_out * 2.4), "[E] Vartiomies: sisään portista", 2.2]
	spots["vartija_sisa"] = [kp(GAP_A + gu * 3.4 - gate_out * 2.0), "[E] Vartiomies: ulos portista", 2.2]
	# Pysäkki: sininen linja-autopysäkin kyltti tolpassa ja katos.
	var sd := _road_dir_at(STOP)
	var so := sd.orthogonal() * 5.5
	var sp := STOP + so
	Merkit.pysakki(self, kp(sp, 0.0), Vector3(sd.x, 0, sd.y), "Kainuun prikaati")
	var shelter := Node3D.new()
	shelter.position = kp(sp - sd * 9.0 + so.normalized() * 1.5)
	shelter.rotation.y = atan2(-so.x, -so.y)
	add_child(shelter)
	B.mesh(shelter, B.boxm(Vector3(3.2, 0.1, 1.6)), Vector3(0, 2.3, 0), Color(0.3, 0.3, 0.32))
	B.mesh(shelter, B.boxm(Vector3(3.2, 2.2, 0.05)), Vector3(0, 1.15, -0.75), Color(0.6, 0.7, 0.75))
	for sx: float in [-1.55, 1.55]:
		B.mesh(shelter, B.boxm(Vector3(0.08, 2.3, 1.6)), Vector3(sx, 1.15, 0), Color(0.6, 0.7, 0.75))
	B.mesh(shelter, B.boxm(Vector3(2.4, 0.08, 0.4)), Vector3(0, 0.5, -0.45), Color(0.45, 0.3, 0.18))
	var stop_p := kp(sp + sd * 1.5)
	spots["bussi"] = [stop_p, "[E] Taksi takaisin Kajaanin asemalle (maksettu)", 2.5]


# --- Aita: OSM:n aitalinjat (barrier=fence), verkkoaita piikkilankoineen --------------------------------------------

## Varuskunnan aita OSM:stä (varuskunta.json fences, tyyppi fence): 2,1 m verkkoaita, tolpat enintään 3 m välein ja kaksi
## piikkilankaa. Portin aukko (GAP_A–GAP_B) jätetään pois; sen sulkee _build_gate. Avoimet linjat kiertävät varuskunnan:
## inside_fence laskee sisäpuolen niiden ylityksistä. Törmäys palasta (laatikko). Vain kävelyalueella ja sen lähellä.
func _build_fence() -> void:
	for f: Dictionary in data.get("fences", []):
		if f.type != "fence":
			continue
		var pts := _pts(f.pts)
		if pts.size() >= 2 and pts[0].distance_to(pts[pts.size() - 1]) > 0.5:
			_fence_lines.append(pts)
	var net := SurfaceTool.new()
	net.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wire := SurfaceTool.new()
	wire.begin(Mesh.PRIMITIVE_TRIANGLES)
	var posts: Array[Transform3D] = []
	var body := StaticBody3D.new()
	add_child(body)
	var area := PLAY.grow(60.0)
	for f: Dictionary in data.get("fences", []):
		if f.type != "fence":
			continue
		var pts := _pts(f.pts)
		var u0 := 0.0
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var n := maxi(1, ceili(a.distance_to(b) / 3.0))
			for k in n:
				var p := _off_track(a.lerp(b, float(k) / n))
				var q := _off_track(a.lerp(b, float(k + 1) / n))
				var m := (p + q) / 2.0
				var piece := p.distance_to(q)
				u0 += piece
				if not area.has_point(m) or _gap_dist(m) < 0.8:
					continue
				var hp := hk(p.x, p.y)
				var hq := hk(q.x, q.y)
				var lp := Vector3(p.x - CENTER.x, 0, p.y - CENTER.y)
				var lq := Vector3(q.x - CENTER.x, 0, q.y - CENTER.y)
				var nrm := Vector3(q.y - p.y, 0, -(q.x - p.x)).normalized()
				var c0 := lp + Vector3(0, hp + 0.05, 0)
				var c1 := lq + Vector3(0, hq + 0.05, 0)
				var c2 := lq + Vector3(0, hq + FENCE_H, 0)
				var c3 := lp + Vector3(0, hp + FENCE_H, 0)
				var ua := u0 - piece
				for v: Array in [[c0, Vector2(ua, FENCE_H)], [c1, Vector2(u0, FENCE_H)], [c2, Vector2(u0, 0)], [c0, Vector2(ua, FENCE_H)], [c2, Vector2(u0, 0)], [c3, Vector2(ua, 0)]]:
					net.set_normal(nrm)
					net.set_uv(v[1])
					net.add_vertex(v[0])
				for wy: float in [FENCE_H + 0.1, FENCE_H + 0.25, 0.12]:  # piikkilangat päällä, alalanka maan rajassa
					var w0 := lp + Vector3(0, hp + wy, 0)
					var w1 := lq + Vector3(0, hq + wy, 0)
					var up := Vector3(0, 0.012, 0)
					for v: Vector3 in [w0 - up, w1 - up, w1 + up, w0 - up, w1 + up, w0 + up]:
						wire.set_normal(nrm)
						wire.add_vertex(v)
				posts.append(Transform3D(Basis(), lp + Vector3(0, hp, 0)))
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = Vector3(piece + 0.1, 3.5, 0.3)
				cs.shape = bs
				cs.position = (lp + lq) / 2.0 + Vector3(0, (hp + hq) / 2.0 + 1.2, 0)
				cs.rotation.y = atan2(nrm.x, nrm.z)
				body.add_child(cs)
				var cell := Vector2i(floori(m.x / 8.0), floori(m.y / 8.0))
				for dz in range(-1, 2):
					for dx in range(-1, 2):
						var key := cell + Vector2i(dx, dz)
						if not _fence_grid.has(key):
							_fence_grid[key] = []
						_fence_grid[key].append([p, q])
	var mi := MeshInstance3D.new()
	mi.mesh = net.commit()
	mi.material_override = _net_mat(1.0, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var wm := B.mat(Color(0.42, 0.43, 0.42)).duplicate() as StandardMaterial3D
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var wi := MeshInstance3D.new()
	wi.mesh = wire.commit()
	wi.material_override = wm
	add_child(wi)
	var pm := ArrayMesh.new()
	var pst := SurfaceTool.new()
	pst.append_from(B.Verkot.kuori(B.cyl(0.035, 0.035, FENCE_H + 0.35, 6)), 0, Transform3D(Basis(), Vector3(0, (FENCE_H + 0.35) / 2.0, 0)))
	pst.commit(pm)
	pm.surface_set_material(0, B.mat(Color(0.5, 0.52, 0.51)))
	_mm(pm, posts, Color(), -1.0)  # pinnan oma materiaali (ei kiiltoa)


## Verkkoaidan materiaali: vinoruudukko (5 cm silmä piirtyy tiheänä harmaana, kaukaa harmaa harso). su, sv = metriä tekstuuria kohden.
func _net_mat(su: float, sv: float) -> StandardMaterial3D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 32:
		for x in 32:
			if (x + y) % 8 == 0 or (x - y + 64) % 8 == 0:
				img.set_pixel(x, y, Color(0.62, 0.64, 0.63, 1.0))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.metallic = 0.4
	m.roughness = 0.6
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_scale = Vector3(su / 0.4, sv / 0.4, 1.0)  # 32 px = 0,4 m: silmä 10 cm
	return m


## OSM:n aitalinja kulkee Prikaatinkentän laidalla, mutta pelin juoksuradan ovaali (OSM-alueen suorakulmiosta) ulottuu sen yli:
## ovaalin sisään osuva aidan piste siirretään 1,5 m radan ulkoreunan ulkopuolelle (kenttä jää aidan sisään).
func _off_track(k: Vector2) -> Vector2:
	if pitch_obb.is_empty():
		return k
	var c: Vector2 = pitch_obb.center
	var ax: Vector2 = pitch_obb.ax
	var sz: Vector2 = pitch_obb.size
	var r := sz.y * 0.94 / 2.0
	var half := maxf(sz.x * 0.94 - sz.y * 0.94, 1.0) / 2.0
	var cl := c + ax * clampf((k - c).dot(ax), -half, half)  # lähin piste ovaalin keskiviivalla
	var d := k - cl
	if d.length() >= r + 1.5:
		return k
	return cl + (d.normalized() if d.length() > 0.01 else ax.orthogonal()) * (r + 1.5)


func _gap_dist(k: Vector2) -> float:
	return Geometry2D.get_closest_point_to_segment(k, GAP_A, GAP_B).distance_to(k)


## Onko piste (Kajaanin kehys) aidan sisäpuolella: avoimien aitalinjojen ylitykset itään päin (pariteetti). Linjat kiertävät
## varuskunnan lännestä ja pohjoisesta kävelyalueen ulkopuolelta, joten itäpuolella (pysäkki, Prikaatintie) ylityksiä on 0.
func inside_fence(k: Vector2) -> bool:
	var n := 0
	for line in _fence_lines:
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			if (a.y > k.y) == (b.y > k.y):
				continue
			var x := a.x + (k.y - a.y) / (b.y - a.y) * (b.x - a.x)
			if x > k.x:
				n += 1
	return n % 2 == 1


func fence_dist(k: Vector2) -> float:
	var best := INF
	for line in _fence_lines:
		for i in line.size() - 1:
			best = minf(best, Geometry2D.get_closest_point_to_segment(k, line[i], line[i + 1]).distance_to(k))
	return best


## Vartiomies päästää portin läpi: kävelijä toiselle puolelle aukkoa (sisältä ulos tai ulkoa sisään). Palauttaa true, jos
## mentiin sisään.
func pass_gate() -> bool:
	var p := walker.position
	var k := Vector2(p.x + CENTER.x, p.z + CENTER.y)
	var going_in := not inside_fence(k)
	var gu := (GAP_B - GAP_A).normalized()
	var to := GAP_A + gu * 4.0 + gate_out * (-3.5 if going_in else 3.5)
	walker.position = kp(to, 0.4)
	walker.velocity = Vector3.ZERO
	var look := -gate_out if going_in else gate_out
	walker.rotation.y = atan2(-look.x, -look.y)  # kävelijän eteen on -Z: katse kulkusuuntaan
	_last_ok = walker.position
	block_interact()
	return going_in


## Paikka aidan sisältä (Kajaanin kehys): r_min–r_max keskipisteestä, ei teiden, talojen eikä kenttien päällä, väh. fence_m
## aidasta. Lähin toivottua etäisyyttä want (deterministinen haku 4 m renkain, 36 suuntaa).
func _pick_spot(center: Vector2, r_min: float, r_max: float, clear: float, fence_m: float, want: float, forest := false) -> Vector2:
	var best := Vector2.INF
	var bs := INF
	var r := r_min
	while r <= r_max:
		for j in 36:
			var a := TAU * j / 36.0
			var q := center + Vector2(cos(a), sin(a)) * r
			var score := absf(r - want) + j * 0.001
			if forest and _code_at(q) != 2:
				score += 60.0  # metsän laitaan (puut harvennetaan teltan ympäriltä)
			if score >= bs or not inside_fence(q) or not _free(q, clear) or _on_field(q, clear) or fence_dist(q) < fence_m:
				continue
			best = q
			bs = score
		r += 4.0
	return best


func _code_at(k: Vector2) -> int:
	var i := clampi(roundi((k.x - _gx0) / _cell), 0, _nx - 1)
	var j := clampi(roundi((k.y - _gz0) / _cell), 0, _nz - 1)
	return _code[j * _nx + i]


## Kentät (Prikaatinkenttä, Lippukenttä, kasarmikentät, asfaltti): ruudukon koodi 3 tai 4 tai Prikaatinkentän suorakulmio.
func _on_field(k: Vector2, r: float) -> bool:
	if not pitch_obb.is_empty():
		var d: Vector2 = k - (pitch_obb.center as Vector2)
		var sz: Vector2 = pitch_obb.size
		if absf(d.dot(pitch_obb.ax)) < sz.x / 2.0 + r and absf(d.dot(pitch_obb.ay)) < sz.y / 2.0 + r:
			return true
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var q := k + Vector2(dx, dz) * r * 0.7
			var i := clampi(roundi((q.x - _gx0) / _cell), 0, _nx - 1)
			var j := clampi(roundi((q.y - _gz0) / _cell), 0, _nz - 1)
			if _code[j * _nx + i] >= 3:
				return true
	return false


# --- Ampumarata ja sulkeiskenttä KASARMI 1:n takana ---------------------------------------------------------------

## Ampumarata (rynnäkkökivääriammunta, main.gd _start_ammunta, rk_ammunta_game.gd): ampumapaikat 300, 150 ja 50 metrissä
## (Ampumarata.ampumapaikka), maalialue 300 m:n päässä taustavallin edessä (Ampumarata.maalialue, esikuva käyttäjän kuvasta),
## punainen lippu ja AMPUMARATA-kyltti 300 m:n paikalla, huoltotien ylityksessä puomit ja varoituskyltit molemmin puolin.
## Raivattu käytävä (puut pois, polut pois: _outside_rata) hiekkaa ampumapaikoilla ja maalialueella.
func _build_rata() -> void:
	var dir := rata_dir
	var side := dir.orthogonal()
	rata = kp(RATA_AT)
	var yaw := atan2(-dir.x, -dir.y)  # solmun +Z = ampujiin päin (taaksepäin radalla), -Z = tauluille
	var mk := func(t: float) -> Node3D:
		var n := Node3D.new()
		var k := RATA_AT + dir * t
		n.position = Vector3(k.x - CENTER.x, hk(k.x, k.y), k.y - CENTER.y)
		n.rotation.y = yaw
		add_child(n)
		return n
	var ground_of := func(n: Node3D) -> Callable:
		return func(x: float, z: float) -> float:
			var g := n.to_global(Vector3(x, 0, z))
			var l := to_local(g)
			return h(l.x, l.z) - n.position.y
	for m: float in [300.0, 150.0, 50.0]:
		var ap: Node3D = mk.call(RATA_M - m)
		Ampumarata.ampumapaikka(ap, int(m), ground_of.call(ap))
	var ma: Node3D = mk.call(RATA_M)
	Ampumarata.maalialue(ma, ground_of.call(ma))
	# Nurmikaista taulujen ja ampumapaikkojen välissä (raivattu käytävä).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Ruudukko maan korkeudella (3 m): yksi leveä nauha kulki kuoppien yli, ja paikkojen numerot ja hiekka jäivät sen alle.
	var puoli := Ampumarata.RADAT * Ampumarata.RATA_DX * 0.5 + 3.0
	Ampumarata.maaverkko(st, func(x: float, t: float) -> Vector3: return kp(RATA_AT + dir * t - side * x, 0.04), Rect2(-puoli, -4.0, puoli * 2.0, RATA_M + 6.0), 3.0)
	var gm := MeshInstance3D.new()
	gm.mesh = st.commit()
	gm.material_override = _pinta("niitty")
	add_child(gm)
	# Punainen lippu ja kyltti 300 m:n paikan vasemmalla puolella.
	var w := Ampumarata.RADAT * Ampumarata.RATA_DX * 0.5 + 3.0
	var lp := RATA_AT - side * (w + 1.5) - dir * 3.0
	B.mesh(self, B.cyl(0.04, 0.05, 6.0, 8), kp(lp, 3.0), Color(0.85, 0.85, 0.82))
	var flag := B.mesh(self, B.boxm(Vector3(1.2, 0.8, 0.02)), kp(lp, 5.5) + Vector3(side.x, 0, side.y) * -0.62, Color(0.85, 0.08, 0.06))
	flag.rotation.y = atan2(side.x, side.y) + PI / 2.0
	var sign := B.sign_plate(self, "AMPUMARATA\nPUNAINEN LIPPU: AMMUNTA KÄYNNISSÄ", Color(0.85, 0.08, 0.06), Color(0.98, 0.97, 0.94), 0.34, 64, Color(0.97, 0.96, 0.93), "lihava", {"yksi": true, "otsikko": true})
	_post_sign(sign, RATA_AT - side * (w + 4.5) - dir * 8.0, -dir)
	# Huoltotien ylitys: puomi ja kyltti kummallakin puolella.
	for tt in range(10, int(RATA_M), 2):
		var q := RATA_AT + dir * float(tt)
		if _road_at(q) == 2:
			var road := _road_dir_at(q)
			if road.length() < 0.1:
				road = side
			var reach := (w + 3.0) / maxf(0.3, absf(road.dot(side)))  # tietä pitkin radan reunan yli
			for sd: float in [-1.0, 1.0]:
				var face := road * sd  # radalta poispäin tulijaa kohti
				var pp := q + face * reach
				var across := face.orthogonal()
				_boom(pp - across * 3.2, across, 5.6)  # puomi tien poikki
				var sgn := B.sign_plate(self, "AMPUMARATA – VAARA-ALUE\nKULKU KIELLETTY AMMUNTOJEN AIKANA", Color(0.95, 0.85, 0.1), Color(0.08, 0.08, 0.08), 0.3, 56, Color(0.1, 0.1, 0.1), "lihava", {"yksi": true, "otsikko": true})
				_post_sign(sgn, pp + face * 2.5 + across * 5.0, face)
			break
	var ap300 := RATA_AT + dir * -2.0
	spots["ammunta"] = [kp(ap300), "[E] Ampumarata: rynnäkkökivääriammunta 300 / 150 / 50 m (arkisin klo 8–16)", 2.6]
	# Radan etäisyys rakennuksiin (testi): keskilinjan näytteet 5 m välein.
	rata_clear = INF
	for bd: Dictionary in data.buildings:
		var pts := _pts(bd.pts)
		for tt in range(0, int(RATA_M) + 1, 5):
			var q := RATA_AT + dir * float(tt)
			for i in pts.size():
				rata_clear = minf(rata_clear, Geometry2D.get_closest_point_to_segment(q, pts[i], pts[(i + 1) % pts.size()]).distance_to(q))


## Sulkeiskenttä takakentän pohjoisosassa KASARMI 1:n takaseinän edessä: hiekkapintainen ruutu, rivin merkit (valkoiset
## laatat) ja kouluttajan paikka. sulkeis_root: +X rivin suunta (vasemmalta oikealle rivistä katsoen), +Z kouluttajaan päin;
## rivi seisoo origossa kasvot +Z:aan, selkä kasarmiin. sulkeiset_game.gd lisätään tämän lapseksi.
func _build_sulkeiskentta() -> void:
	var k1 := kp(SULKEIS_AT)
	var to_k := (kentta_at - SULKEIS_AT).normalized()  # kentälle päin (pois kasarmilta)
	sulkeis_root = Node3D.new()
	sulkeis_root.position = k1
	sulkeis_root.rotation.y = atan2(to_k.x, to_k.y)
	add_child(sulkeis_root)
	B.mesh(sulkeis_root, B.boxm(Vector3(22.0, 0.04, 16.0)), Vector3(0, 0.0, 3.0), Ampumarata.SAND).material_override = _pinta("hiekka")
	for i in 8:
		B.mesh(sulkeis_root, B.boxm(Vector3(0.3, 0.03, 0.3)), Vector3((i - 3.5) * SulkeisOsasto.VALI, 0.03, -0.4), Color(0.93, 0.93, 0.9))
	var sign := B.sign_plate(self, "SULKEISKENTTÄ", Color(0.95, 0.95, 0.92), Color(0.12, 0.2, 0.12), 0.5, 90, Color(0.2, 0.3, 0.2), "virallinen", {"yksi": true, "laji": Kyltit.EMALI})
	var sp := SULKEIS_AT + to_k.orthogonal() * 13.0
	_post_sign(sign, sp, to_k)
	var at := SULKEIS_AT + to_k * 9.0
	spots["sulkeiset"] = [kp(at), "[E] Sulkeiset: kersantti komentaa ryhmää (arkisin klo 8–16)", 2.6]


func _free(k: Vector2, r: float) -> bool:
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var q := k + Vector2(dx, dz) * r
			if _blocked.has(Vector2i(floori(q.x / 8.0), floori(q.y / 8.0))) or _road_at(q) > 0:
				return false
	return PLAY.grow(-20.0).has_point(k)


## Majoitus: puolijoukkueteltta (varuskunnassa yövytään teltassa, main.gd _varuskunta_night) KASARMI 1:n takakentän
## länsilaidalla ampujien takana (TELTTA_AT), aukko kentän keskelle päin. Puolustusvoimien puolijoukkueteltta (esikuvat: käyttäjän kuva; Takala 2014, Theseus: Ø 5,0 m,
## korkeus 2,85 m; fi.wikipedia: kahdeksan seinätolppaa ja keskitolppa): kahdeksankulmainen, matalat pystyseinät, katto
## keskitolpan huippuun, kaminan hormi katon läpi huipun vierestä teräsrenkaan kautta, ovikaistale yhdellä sivulla,
## harusnarut ja vaarnat; oliivinvihreä puuvillakangas. Aukko (ovisivu) kentälle päin (+Z). Kohde "teltta" ovella: E nukkuu yön (klo 21 jälkeen), ja
## sammuessa herätään tähän.
const TENT_N := 8
const TENT_R := 2.5     # pohjan kulmien säde (Ø 5,0 m)
const TENT_WALL := 1.05 # pystyseinän korkeus (käyttäjän kuvasta: n. vyötärön korkeus)
const TENT_H := 2.85    # huippu (keskitolppa)
const TENT_PIPE := Vector3(0.0, 0.0, -0.32)  # hormin paikka (kamina keskitolpan takana, ovelta katsoen)


func _build_teltta() -> void:
	var at := TELTTA_AT
	var dir := (kentta_at - at).normalized()  # aukko kentälle päin
	var root := Node3D.new()
	root.position = kp(at)
	root.rotation.y = atan2(dir.x, dir.y)  # +Z = ovisivu
	add_child(root)
	teltta = root.position
	teltta_dir = dir
	var canvas := Color(0.45, 0.5, 0.36)  # oliivinvihreä puuvillakangas (kuvassa haalistunut, vaalea harmaanvihreä)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base: Array[Vector3] = []
	var top: Array[Vector3] = []
	var apex := Vector3(0, TENT_H, 0)
	for i in TENT_N:
		var a := TAU * (i - 0.5) / TENT_N  # kulmat ±22,5°: sivu 0 (kulmien 0 ja 1 välissä) osoittaa +Z:aan
		var d := Vector3(sin(a), 0, cos(a))
		var gy := h(root.position.x + d.x * TENT_R, root.position.z + d.z * TENT_R) - root.position.y
		base.append(d * (TENT_R + 0.08) + Vector3(0, minf(gy, 0.0) - 0.05, 0))
		top.append(d * TENT_R + Vector3(0, TENT_WALL, 0))
	for i in TENT_N:
		var j := (i + 1) % TENT_N
		var shade := 1.0 - 0.06 * ((i * 2) % 3)
		var cw := Color(canvas.r * shade * 0.92, canvas.g * shade * 0.92, canvas.b * shade * 0.92)
		var cr := Color(canvas.r * shade, canvas.g * shade, canvas.b * shade)
		_tri_st(st, base[i], base[j], top[j], cw)
		_tri_st(st, base[i], top[j], top[i], cw)
		_tri_st(st, top[i], top[j], apex, cr)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	root.add_child(mi)
	var seam := canvas.darkened(0.3)
	for i in TENT_N:
		B.tube(root, top[i], apex, 0.025, seam)  # kattosaumat kulmista huippuun
		B.tube(root, top[i], top[(i + 1) % TENT_N], 0.02, seam)  # räystässauma
		# Harusnarut räystäskulmista vaarnoihin.
		var out := Vector3(top[i].x, 0, top[i].z).normalized()
		var peg := out * (TENT_R + 1.4)
		peg.y = h(root.position.x + peg.x, root.position.z + peg.z) - root.position.y
		B.tube(root, top[i] + Vector3(0, -0.05, 0), peg + Vector3(0, 0.12, 0), 0.008, Color(0.82, 0.8, 0.7))
		B.mesh(root, B.cyl(0.02, 0.015, 0.3, 6), peg + Vector3(0, 0.08, 0), Color(0.55, 0.45, 0.3))
	# Ovikaistale sivulla 0 (+Z): tummempi päällekkäinen kangas maasta katon puoliväliin, pystysauma keskellä.
	var mid0 := (top[0] + top[1]) / 2.0
	var midb := (base[0] + base[1]) / 2.0
	var n0 := Vector3(mid0.x, 0, mid0.z).normalized()
	var door := Node3D.new()
	door.position = Vector3(midb.x, 0, midb.z) + n0 * 0.03
	door.rotation.y = atan2(n0.x, n0.z)
	root.add_child(door)
	var slope := atan2(TENT_H - TENT_WALL, mid0.length())
	B.mesh(door, B.boxm(Vector3(1.1, TENT_WALL + 0.05, 0.02)), Vector3(0, TENT_WALL / 2.0, 0), canvas.darkened(0.18))
	var flap := Node3D.new()
	flap.position = Vector3(0, TENT_WALL, 0)
	flap.rotation.x = -slope
	door.add_child(flap)
	B.mesh(flap, B.boxm(Vector3(1.1, 0.5, 0.02)), Vector3(0, 0.25, 0.01), canvas.darkened(0.18))
	B.mesh(door, B.boxm(Vector3(0.03, TENT_WALL, 0.03)), Vector3(0, TENT_WALL / 2.0, 0.015), seam)
	# Keskitolpan pää huipussa ja kaminan hormi (4,5 tuumaa) katon läpi huipun takaa teräsrenkaan kautta.
	B.mesh(root, B.cyl(0.04, 0.05, 0.14, 8), apex + Vector3(0, 0.05, 0), Color(0.4, 0.32, 0.22))
	var apo := TENT_R * cos(PI / TENT_N)
	var roof_ang := atan2(TENT_H - TENT_WALL, apo)
	var py := TENT_H - (TENT_H - TENT_WALL) * TENT_PIPE.length() / apo
	var pipe_col := Color(0.2, 0.17, 0.15)
	B.mesh(root, B.cyl(0.057, 0.057, TENT_H + 0.75 - py, 10), TENT_PIPE + Vector3(0, (py + TENT_H + 0.75) / 2.0, 0), pipe_col)
	B.mesh(root, B.cyl(0.13, 0.13, 0.03, 14), TENT_PIPE + Vector3(0, py + 0.02, 0), Color(0.5, 0.5, 0.48), Vector3(-rad_to_deg(roof_ang), 0, 0))
	B.mesh(root, B.cyl(0.02, 0.12, 0.07, 10), TENT_PIPE + Vector3(0, TENT_H + 0.8, 0), pipe_col)  # kipinähattu
	var body := StaticBody3D.new()
	root.add_child(body)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = TENT_R
	cyl.height = 3.0
	cs.shape = cyl
	cs.position = Vector3(0, 1.5, 0)
	body.add_child(cs)
	var dp := at + dir * (TENT_R + 1.0)
	spots["teltta"] = [kp(dp), "[E] Kipinävuoro ja yö teltassa (klo 21 jälkeen)", 2.2]


func _tri_st(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.dot(Vector3(a.x + b.x + c.x, 0, a.z + b.z + c.z)) < 0.0 and n.y < 0.99:
		n = -n  # ulospäin (kaksipuolinen materiaali: kiertosuunnalla ei väliä)
	st.set_color(col)
	st.set_normal(n)
	for v: Vector3 in [a, b, c]:
		st.add_vertex(v)


## Hahmon paikka ja suunta teltan edessä (herääminen): katse poispäin teltasta.
func teltta_door() -> Array:
	var sp: Vector3 = spots.teltta[0]
	return [sp + Vector3(0, 0.4, 0), atan2(-teltta_dir.x, -teltta_dir.y)]  # kävelijän eteen on -Z


# --- Puut: männikkökangas -----------------------------------------------------------------------------------------

## Hoikankangas on harjun mäntykangasta. Puut (paikka, pituus, latvuksen säde, laji) ovat MML:n laserkeilauksen 2020 latvusmallista
## (tools/kartta/varuskunta_puut.py); jos aineistoa ei ole, satunnainen männikkö. Ei teillä, kentillä eikä talojen päällä.
## Lajit: 0 mänty, 1 kuusi, 2 lehtipuu (alle 3 m pensas). Puut ovat pelin yhteistä metsää (forest.gd, 64 m:n lohkot), ja rungot
## törmäävät kameran lähellä.
func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1959
	var puut: Array = []
	var maara := [0, 0, 0]
	var list: Array = []
	if data.has("trees"):
		list = data.trees
	else:
		for j in _nz:
			for i in _nx:
				var code := _code[j * _nx + i]
				if code >= 3 or code == 1 and rng.randf() < 0.85:
					continue
				if rng.randf() > (0.75 if code == 2 else 0.3):
					continue
				list.append([_gx0 + i * _cell + rng.randf_range(-3.5, 3.5), _gz0 + j * _cell + rng.randf_range(-3.5, 3.5), rng.randf_range(8.0, 13.0), 1.8, 0])
	for t: Array in list:
		var k := Vector2(float(t[0]), float(t[1]))
		if _blocked.has(Vector2i(floori(k.x / 8.0), floori(k.y / 8.0))) or _road_at(k) > 0 or _road_at(k + Vector2(3, 0)) > 0 \
				or _road_at(k - Vector2(3, 0)) > 0:
			continue
		if sign_out != Vector2.ZERO and Geometry2D.get_closest_point_to_segment(k, sign_wall, sign_wall + sign_out * 18.0).distance_to(k) < 5.5:
			continue
		if on_rata(k, 3.0) or _code_at(k) == 4:  # rata ja kentät (myös KASARMI 1:n raivattu takakenttä)
			continue
		if teltta != Vector3.ZERO and Vector2(k.x - CENTER.x - teltta.x, k.y - CENTER.y - teltta.z).length() < TENT_R + 2.5:
			continue
		var near_fence := false
		for seg: Array in _fence_grid.get(Vector2i(floori(k.x / 8.0), floori(k.y / 8.0)), []):
			if Geometry2D.get_closest_point_to_segment(k, seg[0], seg[1]).distance_to(k) < 1.6:
				near_fence = true
				break
		if near_fence:
			continue
		if not pitch_obb.is_empty() and k.distance_to(pitch_obb.center) < (pitch_obb.size as Vector2).x * 0.55 + 4.0:
			continue
		var hh := float(t[2])
		var laji := int(t[4])
		maara[laji] += 1
		puut.append({"pos": kp(k, -0.05), "h": hh, "sp": Forest.BUSH if laji == 2 and hh < 3.0 else [Forest.PINE, Forest.SPRUCE, Forest.BIRCH][laji]})
	metsa = Forest.new()
	metsa.name = "Metsa"
	add_child(metsa)
	metsa.load_list(puut, 1959, 64.0)
	print("VARUSKUNTA puita %d (mänty %d, kuusi %d, lehti %d), taloja %d, ikkunoita %d" % [puut.size(), maara[0], maara[1], maara[2], data.buildings.size(), _win.size()])


# --- Retken rajapinta ---------------------------------------------------------------------------------------------

func enter() -> void:
	active = true
	_enter_frame = Engine.get_process_frames()
	var sp: Vector3 = spots.bussi[0]
	var dir := (kp(GATE) - sp)
	walker.visible = true
	walker.process_mode = Node.PROCESS_MODE_INHERIT
	walker.position = sp + Vector3(0, 0.4, 0)
	walker.rotation.y = atan2(-dir.x, -dir.z)  # kävelijän eteenpäin on -Z: katse portille
	walker.velocity = Vector3.ZERO
	walker.controls_enabled = true
	walker.activate_camera()
	_last_ok = walker.position
	_was_enabled = true


func leave() -> void:
	active = false
	if walker != null:
		walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


## Tupaan KASARMI 1:n keskimmäisestä ovesta: ulkokävelijä piiloon, tuvan kävelijä (player_walker, kamera ylhäältä) ohjattavaksi.
## walker osoittaa tuvan kävelijään käynnin ajan (main.gd _active_walker lukee sen).
func enter_kasarmi() -> void:
	if in_kasarmi:
		return
	in_kasarmi = true
	_out_walker = walker
	_out_walker.controls_enabled = false
	_out_walker.visible = false
	_out_walker.process_mode = Node.PROCESS_MODE_DISABLED
	kasarmi_int.ensure_built()
	walker = kasarmi_int.walker
	kasarmi_int.enter()
	_enter_frame = Engine.get_process_frames()


func leave_kasarmi() -> void:
	if not in_kasarmi:
		return
	in_kasarmi = false
	kasarmi_int.leave()
	walker = _out_walker
	walker.process_mode = Node.PROCESS_MODE_INHERIT
	walker.visible = true
	var sp: Vector3 = spots.kasarmi[0]
	var out: Vector2 = kasarmi_doors[kasarmi_doors.size() / 2][1]
	walker.position = sp + Vector3(0, 0.4, 0)
	walker.rotation.y = atan2(-out.x, -out.y)  # selkä oveen
	walker.velocity = Vector3.ZERO
	walker.controls_enabled = true
	walker.activate_camera()
	_last_ok = walker.position
	_enter_frame = Engine.get_process_frames()


func _process(delta: float) -> void:
	if not active or walker == null:
		return
	if guard_sul != null and not in_kasarmi:
		var lahella := walker.position.distance_to(guard.position) < 4.5
		if lahella != (guard_sul.tila == "asento"):
			if lahella:
				guard_sul.asento()
			else:
				guard_sul.katse_eteen()
				guard_sul.lepo()
		if lahella and not guard_sul.liikkeessa():
			var v := walker.position - guard.position
			var k := wrapf(atan2(-v.x, -v.z) - guard.rotation.y, -PI, PI)
			guard_sul.katse(clampf(k, -1.2, 1.2) if absf(k) < 2.0 else 0.0, 3.0)
		guard_sul.paivita(delta)
	if in_kasarmi:
		hint = kasarmi_int.hint
		spot = kasarmi_int.spot
		if spot != "" and walker.controls_enabled and not busy and Input.is_action_just_pressed("interact") \
				and Engine.get_process_frames() != _enter_frame:
			acted.emit(spot)
		return
	var p := walker.position
	var k := Vector2(p.x + CENTER.x, p.z + CENTER.y)
	if not PLAY.has_point(k):
		walker.position = _last_ok
		walker.velocity = Vector3.ZERO
	elif walker.is_on_floor():
		_last_ok = p
	if p.y < h(p.x, p.z) - 3.0:
		walker.position = Vector3(p.x, h(p.x, p.z) + 0.5, p.z)
	hint = ""
	spot = ""
	# Minipelin (ammunta) jälkeen sen kamera on poistettu: kävelijän kamera takaisin, kun ohjaus palaa.
	if walker.controls_enabled and not _was_enabled:
		walker.activate_camera()
	_was_enabled = walker.controls_enabled
	if busy or not walker.controls_enabled:
		return
	var bd := INF
	for id: String in spots:
		var sp: Array = spots[id]
		var d := Vector2(p.x - (sp[0] as Vector3).x, p.z - (sp[0] as Vector3).z).length()
		if d < float(sp[2]) and d < bd:
			bd = d
			spot = id
	if spot == "":
		return
	hint = str(spots[spot][1])
	if Input.is_action_just_pressed("interact") and Engine.get_process_frames() != _enter_frame:
		if spot == "bussi":
			exited.emit()
		else:
			acted.emit(spot)
