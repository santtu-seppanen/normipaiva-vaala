extends Node3D
## Hiidenportti, Sotkamo (retket.gd "hiidenportti"): taskukohtaus kuten retki_kuhmo.gd. Kävely player_walker.gd:llä.
## Takana kalliorotko: portin läpi näkyy lampi, ja sisällä vasemmalla on kiipeilyseinä (hiidenportti_seina.gd). Portilla [E] aloittaa
## kiipeilyn (rotko_game.gd), jossa retkeilijä varmistaa köydellä. Retkeilijä kertoo rotkosta,
## infokyltti polun alussa. Paikka ja tiedot "sanotaan"-muodossa, tarkistettava; rotko on tyylitelty.
## Paikallinen -Z = rotko (takaseinä), +Z = polku ja kamera. Retkeilijä katsoo +Z:aan. Ei istuvia hahmoja.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const RetkiMaasto := preload("res://scripts/retki_maasto.gd")
const Keisari := preload("res://scripts/keisarin_maisema.gd")
const Lavaste := preload("res://scripts/alkulavaste.gd")
const E := preload("res://scripts/retki_esineet.gd")

const S := preload("res://scripts/sisustus.gd")
const Forest := preload("res://scripts/forest.gd")
const HALF := Vector2(8.0, 6.0)
const TILT := -25.0
const Seina := preload("res://scripts/hiidenportti_seina.gd")
const KORKEUS_V := 10.7  # vasemman seinämän kansi (kiipeilyseinän huippu 10,8)
const KORKEUS_O := 8.0
const SEINA := Vector3(-2.2, 0, -12.2)  # kiipeilyseinän etupinnan alareunan keskikohta; seinä katsoo +X:ään (rotkoon)
const OPAS := Vector3(-3.6, 0, -0.2)
const VARMISTAJA := Vector3(-1.95, 0, 1.15)  # retkeilijän paikka kiipeilyn ajan, seinän kehyksessä

signal exited
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var spot := ""
var legenda: RefCounted
var spots := {
	"ovi": [Vector3(6.4, 0, 4.8), "[E] Ulos: taksille takaisin lähtöpaikkaan"],
	"opas": [Vector3(-3.6, 0, 1.0), "[E] Juttele retkeilijän kanssa"],
	"kyltti": [Vector3(4.6, 0, 2.2), "[E] Lue infokyltti"],
	"kiipea": [Vector3(0.0, 0, -2.2), "[E] Kiipeä rotkon seinää"],
}
var _enter_frame := -1
var _guide: Node3D
var seina: Node3D  # hiidenportti_seina.gd
var _bubble: Label3D
var _bubble_t := 0.0
const BUBBLE_AT := Vector3(-5.6, 0.4, 2.4)  # retkeilijän vasemmalla lattialla, ei hahmon päällä
const BUBBLE_FAR := 4.5
const GUIDE_LINES := ["Hiidenportti on rotkolaakso, sanotaan. Seinät nousevat jyrkkinä ja alhaalla on viileää.",
	"Minulla on köysi. Mene portista sisään, niin varmistan sinut seinälle.",
	"Punertava ote on löysä, älä roiku siinä. Köysi pitää, mutta putoaminen nolottaa.",
	"Kunnolla ylös pääsee, kun muistaa levätä hyllyillä. Kunto loppuu kesken, jos hosuu."]
var _line := 0


func _ready() -> void:
	_build()
	walker = Walker.new()
	walker.alusta = "forest"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF.x + 0.6, -HALF.y + 2.6, HALF.x * 2.0 - 1.2, HALF.y * 2.0 - 3.0)]
	add_child(walker)
	RetkiMaasto.kamera(walker)


func enter() -> void:
	active = true
	_enter_frame = Engine.get_process_frames()
	walker.position = spots.ovi[0] + Vector3(-2.6, 0, -0.9)
	walker.rotation.y = B.yaw_to(Vector3(-1, 0, -1))
	walker.visible = true
	walker.activate()


func leave() -> void:
	active = false
	walker.controls_enabled = false


## Kiipeily alkaa tai loppuu: kävelijä piiloon ja retkeilijä varmistajaksi seinän juurelle, köysi käsissään.
func peli(on: bool) -> void:
	_bubble.text = ""
	_bubble_t = 0.0
	walker.visible = not on
	_guide.play("Idle", 0.0)
	if not on:
		_guide.position = OPAS
		_guide.rotation.y = B.yaw_to(Vector3(0, 0, 1))
		for c in ["arm_l", "arm_r"]:
			_guide.clear_ik_chain(c)
		_guide.clear_overrides()
		return
	_guide.position = SEINA + Vector3(VARMISTAJA.z, 0, -VARMISTAJA.x)
	_guide.rotation.y = B.yaw_to(Vector3(-0.8, 0, -1))
	for lr: Array in [["_l", -1.0, Vector3(-0.05, 1.2, -0.33)], ["_r", 1.0, Vector3(0.12, 0.97, -0.27)]]:
		_guide.set_ik("arm" + lr[0], "upperarm" + lr[0], "lowerarm" + lr[0], "hand" + lr[0], lr[2], Vector3(lr[1] * 0.5, 0.85, 0.1))
	_guide.set_override("Head", Vector3.RIGHT, 0.45)


func opas_suu() -> Vector3:
	return _guide.global_position + Vector3(0, 1.6, 0)


## Köysi retkeilijän ylemmässä kädessä (maailma).
func opas_kadet() -> Vector3:
	return _guide.to_global(Vector3(-0.02, 1.22, -0.43))


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(text: String, t := 3.6) -> void:
	_bubble.text = text
	_bubble_t = t
	_guide.play("Idle_Talking", 0.2)


func next_line() -> String:
	_line = (_line + 1) % GUIDE_LINES.size()
	return GUIDE_LINES[_line]


func _process(delta: float) -> void:
	_bubble_t -= delta
	if _bubble.text != "" and (_bubble_t <= 0.0 or (active and walker.position.distance_to(_guide.position) > BUBBLE_FAR)):
		_bubble.text = ""
		_guide.play("Idle", 0.3)
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	var p := walker.position
	var best := ""
	var bd := 1.8
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	hint = ""
	spot = best
	if best == "":
		return
	hint = spots[best][1]
	if best == "kiipea" and legenda != null and legenda.nousuja > 0:
		hint = "[E] Kiipeä rotkon seinää (nousuja %d)" % legenda.nousuja
	if not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit()
	else:
		acted.emit(best)


# --- Rakennus -------------------------------------------------------------------------------

func _solid(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return B.solid(self, size, pos, col)


## Puut kallioiden kansilla ja rotkon pohjalla: [x, z, korkeus, laji, tyven y].
func _reunapuut() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var t := []
	for i in 22:  # vasen kansi; kiipeilyseinän ylätasanne jää avoimeksi
		var p := Vector2(rng.randf_range(-22.0, -6.4), rng.randf_range(-16.0, -8.6))
		if p.x > -9.4 and p.y < -8.6:
			p.x -= 5.0
		t.append([p.x, p.y, rng.randf_range(5.0, 9.5), Forest.SPRUCE if i % 3 > 0 else Forest.PINE, KORKEUS_V + 0.1])
	for i in 26:  # oikea kansi
		t.append([rng.randf_range(10.6, 24.0), rng.randf_range(-32.0, -7.4), rng.randf_range(5.0, 9.0), Forest.PINE if i % 3 > 0 else Forest.SPRUCE, KORKEUS_O + 0.1])
	for i in 24:  # lammen perä: koivuja ja kuusia rinteessä
		t.append([rng.randf_range(-10.0, 9.0), rng.randf_range(-42.0, -36.6), rng.randf_range(4.5, 9.0), [Forest.BIRCH, Forest.SPRUCE, Forest.BIRCH, Forest.PINE][i % 4], 0.0])
	for p: Vector2 in [Vector2(5.2, -17.0), Vector2(5.9, -19.8), Vector2(-5.6, -18.6)]:  # rotkon pohjan nuoret kuuset
		t.append([p.x, p.y, rng.randf_range(2.2, 3.6), Forest.SPRUCE, 0.0])
	t.append([SEINA.x + Seina.PUU.z, SEINA.z - Seina.PUU.x, 6.2, Forest.PINE, Seina.HUIPPU])  # köyden ankkuripuu
	return t


## Rotkon sisus: portin takana seinämät etääntyvät ja pohjalla on tumma lampi, josta puro laskee portille (esikuva:
## Hiidenportin valokuvat vuosilta 1920 ja 1965). Vasemmasta seinästä työntyy kiipeilyseinä.
func _rotko() -> void:
	E.kallio(self, PackedVector2Array([Vector2(-26.0, -5.4), Vector2(-9.0, -3.7), Vector2(-2.3, -3.2), Vector2(-1.8, -5.0), Vector2(-1.8, -7.8), Vector2(-3.5, -10.2), Vector2(-3.5, -15.0), Vector2(-7.5, -20.5), Vector2(-10.0, -37.0)]),
		KORKEUS_V, 11, 1.2)
	_kansi([Vector2(-26.0, -8.3), Vector2(-9.0, -6.6), Vector2(-4.9, -6.1), Vector2(-4.8, -8.2), Vector2(-6.5, -10.9), Vector2(-6.5, -16.4), Vector2(-10.4, -22.4), Vector2(-13.0, -37.0), Vector2(-26.0, -37.0)], KORKEUS_V, Rect2(-15.0, -30.0, 11.0, 22.0))
	E.kallio(self, PackedVector2Array([Vector2(8.6, -37.0), Vector2(7.0, -20.0), Vector2(6.6, -11.4), Vector2(2.8, -8.8), Vector2(2.1, -7.0), Vector2(2.1, -3.2), Vector2(9.0, -3.9), Vector2(26.0, -5.0)]),
		KORKEUS_O, 23, 0.8, Color(0.47, 0.46, 0.45))
	_kansi([Vector2(4.4, -6.0), Vector2(9.0, -6.3), Vector2(26.0, -7.4), Vector2(26.0, -37.0), Vector2(11.0, -37.0), Vector2(9.4, -20.0), Vector2(9.0, -12.4), Vector2(5.4, -7.6), Vector2(4.4, -7.0)], KORKEUS_O, Rect2(4.4, -30.0, 13.0, 23.0))
	E.kallio(self, PackedVector2Array([Vector2(-14.0, -44.0), Vector2(14.0, -44.6)]), 5.0, 37, 8.0, Color(0.44, 0.44, 0.44))
	E.este(self, Vector3(24.0, 11.0, 4.0), Vector3(-14.0, 5.5, -5.2))
	E.este(self, Vector3(24.0, 8.0, 4.0), Vector3(14.0, 4.0, -5.2))
	seina = Seina.new()
	seina.name = "Kiipeilyseina"
	seina.position = SEINA
	seina.rotation.y = PI / 2.0
	add_child(seina)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in 74:  # louhikko seinämien juurella ja lammen rannalla
		var z := rng.randf_range(-34.0, -4.6)
		var r := rng.randf_range(0.2, 0.62) * (1.3 if z < -17.6 else 1.0)
		var x := rng.randf_range(1.7, 2.3) + clampf(-z - 8.6, 0.0, 3.0) * 1.4 + maxf(0.0, -z - 20.0) * 0.1 if i % 3 > 0 else -1.7 - clampf(-z - 7.8, 0.0, 2.0) * 0.8 - maxf(0.0, -z - 15.4) * 0.4 + rng.randf_range(-0.2, 0.6)
		x = minf(x, 7.2)
		if x < 0.0 and z > -14.8 and z < -8.6 or (z > -5.4 and absf(x) < 1.4):
			continue  # kiipeilyseinän edusta ja portin kulku auki
		RetkiMaasto.kivi(self, Vector3(x, -0.1, z), Vector3(r * 1.1, r * 0.8, r), i % 3, i * 1.3, Color(0.46, 0.45, 0.44), 0.7)
	for i in 14:
		var r := rng.randf_range(0.18, 0.45)
		RetkiMaasto.kivi(self, Vector3((1.0 if i % 2 == 0 else -1.0) * rng.randf_range(2.9, 7.6), -0.06, -2.95 + rng.randf_range(-0.2, 0.25)), Vector3(r * 1.2, r * 0.75, r), i % 3, i * 0.9, Color(0.48, 0.47, 0.46), 0.6)
	# Pitkospuut portilta kiipeilyseinän juurelle: kaksi veistettyä lankkua aluspuiden päällä.
	var reitti := [Vector3(-0.1, 0, -4.05), Vector3(0.05, 0, -6.9), Vector3(-0.35, 0, -10.0)]
	for i in 2:
		var a: Vector3 = reitti[i]
		var b: Vector3 = reitti[i + 1]
		var n := E.juuri(self, "Pitkospuut", (a + b) / 2.0, atan2(a.x - b.x, a.z - b.z))
		var l := a.distance_to(b)
		for sx: float in [-0.14, 0.14]:
			S.puu(n, Vector3(0.22, 0.06, l + 0.12), Vector3(sx, 0.13 + 0.004 * i, 0.03 * signf(sx)), Color(0.52, 0.47, 0.4).darkened(0.06 * i))
		for z: float in [-l * 0.36, l * 0.36]:
			S.puu(n, Vector3(0.72, 0.1, 0.13), Vector3(0, 0.05, z), Color(0.36, 0.3, 0.24))


## Kallion metsäinen kansi seinämien takana (näkyy vain ylhäältä kiipeilyseinältä): metsänpohja ja varvut. Reuna jää seinämän
## oman kannen alle; varpuja on vain rotkon puolella, kauempaa niitä ei erota.
func _kansi(raja: Array, y: float, varvut: Rect2) -> void:
	var pts := PackedVector2Array(raja)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var c0 := PackedFloat32Array()
	var a: Color = (RetkiMaasto.METSA[0] as Color).srgb_to_linear()
	var b: Color = (RetkiMaasto.METSA[1] as Color).srgb_to_linear()
	for k in Geometry2D.triangulate_polygon(pts):
		v.append(Vector3(pts[k].x, y, pts[k].y))
		n.append(Vector3.UP)
		c.append(a)
		c0.append_array([b.r, b.g, b.b, 0.05])
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_CUSTOM0] = c0
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mi := MeshInstance3D.new()
	mi.name = "Kansi"
	mi.mesh = am
	mi.material_override = B.shader_mat("res://shaders/ground_blend.gdshader", {"bump": 0.4})
	add_child(mi)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(varvut.position.x * 10.0) + 900
	var kohdat: Array[Transform3D] = []
	for i in 1100:
		var p := Vector2(rng.randf_range(varvut.position.x, varvut.end.x), rng.randf_range(varvut.position.y, varvut.end.y))
		if Geometry2D.is_point_in_polygon(p, pts) and sin(p.x * 1.7) + sin(p.y * 1.3 + p.x) > -0.7:
			var k := rng.randf_range(0.8, 1.5)
			kohdat.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k, k * rng.randf_range(0.8, 1.2), k)), Vector3(p.x, y, p.y)))
	var kei: Node3D = Keisari.new()
	kei._rng.seed = 5
	Lavaste._monta(self, kei._varpu_mesh(), kohdat, B.vcol_srgb_mat())
	kei.free()


func _build() -> void:
	# Kuusimetsän polku päättyy rotkon suulle: kaksi pystysuoraa kallioseinämää, joiden välistä näkyy rotkon lampi.
	RetkiMaasto.luo(self, HALF, {"siemen": 29, "polut": [[[Vector2(12, 7.0), Vector2(6.4, 4.8), Vector2(2.4, 2.6), Vector2(0, 0.4), Vector2(0, -3.0)], 1.5, RetkiMaasto.POLKU],
			[[Vector2(-4.4, 1.0), Vector2(-1.8, 1.0), Vector2(0.4, 0.2)], 1.0, RetkiMaasto.POLKU]],
		"laikut": [[Vector2(1.5, -13.6), Vector2(6.4, 11.6), RetkiMaasto.SORA]], "tasainen": [Rect2(-30, -44, 60, 41)],
		"vedet": [{"alue": Rect2(-7.4, -35.4, 14.6, 18.4), "y": -0.12, "syv": 1.3, "ranta": 1.2, "mutka": 0.9, "pyoristys": 3.4, "syva": Color(0.02, 0.028, 0.03), "lapi": 0.12, "aallokko": 0.16, "pohja": RetkiMaasto.SORA},
			{"alue": Rect2(1.0, -18.4, 0.75, 14.8), "y": -0.1, "syv": 0.3, "ranta": 0.4, "mutka": 0.35, "pyoristys": 0.35, "syva": Color(0.05, 0.07, 0.06), "lapi": 0.4, "aallokko": 0.4, "pohja": RetkiMaasto.SORA}],
		"tyhjat": [Rect2(-1.2, -4.4, 2.4, 1.8), Rect2(-2.4, -14.8, 3.0, 10.8)],
		"metsa": {"n": 120, "osuudet": Vector3(0.35, 0.55, 0.1), "h": Vector2(7, 13), "pois": [Rect2(-26, -47, 52, 45)]},
		"puut": _reunapuut(), "ruoho": 7.0, "ruoho_h": 0.12, "kivet": 30, "varvut": 2200})
	_rotko()
	# Katselutasanne rotkon suulla: lankkukansi ja kaide, josta kiipeämään lähdetään.
	for i in 9:
		S.puu(self, Vector3(2.0, 0.045, 0.15), Vector3(0, 0.2, -3.95 + i * 0.16), Color(0.5, 0.43, 0.34).darkened(0.06 * (i % 3)))
	for sx: float in [-0.9, 0.9]:
		S.puu(self, Vector3(0.1, 0.16, 1.45), Vector3(sx, 0.1, -3.3), Color(0.4, 0.33, 0.25))
		S.puu(self, Vector3(0.08, 1.05, 0.08), Vector3(sx, 0.7, -3.95), Color(0.46, 0.38, 0.29))
	for y: float in [0.7, 1.18]:
		S.puu(self, Vector3(2.0, 0.09, 0.04), Vector3(0, y, -3.9), Color(0.48, 0.4, 0.3))
	# Kyltit (kallistettu kameraa kohti, iso fontti).
	var bg := Color(0.2, 0.14, 0.09)
	var fg := Color(0.98, 0.92, 0.75)
	var edge := Color(0.7, 0.55, 0.35)
	var t1 := B.sign_plate(self, "HIIDENPORTTI", bg, fg, 0.34, 72, edge, "funkis", {"laji": Kyltit.PUU, "yksi": true})
	t1.position = Vector3(0, 3.0, -2.6)  # portti polun yllä, tolpat lepolavan (x ±1,0) sivuilla
	t1.rotation_degrees.x = TILT
	Kyltit.jaloille(t1, 0.0, true, 0.44)
	var info := B.sign_plate(self, "SOTKAMO\nRotkolaakso\njyrkät seinämät", bg, fg, 0.34, 62, edge, "funkis", {"laji": Kyltit.PUU, "yksi": true, "otsikko": true})
	info.position = Vector3(4.6, 1.5, 1.1)  # polun oikealla puolella: ei pelaajan ja kameran välissä
	info.rotation_degrees.x = -35.0
	Kyltit.jaloille(info)
	E.kyltti_este(self, info)
	# Retkeilijä (katsoo +Z:aan).
	_guide = Looks.make(self, {"shirt": Color(0.75, 0.3, 0.2), "pants": Color(0.22, 0.25, 0.35),
		"shoes": Color(0.12, 0.1, 0.08), "shoe": "saapas", "hair": "Hair_SimpleParted", "hair_color": Color(0.55, 0.4, 0.2), "height": 1.74})
	_guide.position = OPAS
	_guide.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_guide.play("Idle", 0.0)
	_bubble = B.bubble(self, BUBBLE_AT, Color.WHITE, 0.9)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 4.0, 1.0)
	lamp.light_color = Color(1.0, 0.95, 0.85)
	lamp.light_energy = 1.0
	lamp.omni_range = 12.0
	add_child(lamp)
