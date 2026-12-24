extends Node3D
## Kainuun Sotilassoittokunnan rumpalina (#111 idea 14, main.gd _start_soittokunta). Pelimaailmassa (CLAUDE.md malli 1):
## lapsi kajaani.gd:n solmulle, koordinaatit Kajaanin kehyksessä (x itään, z etelään). Soittokunta marssii Kauppakatua
## Kauppatorin ohi, kääntyy oikealle Lönnrotinkadulle ja uudelleen oikealle torin laidan kevyen liikenteen väylälle ja
## pysähtyy Pietari Brahen patsaan kohdalle (ROUTE, OSM-katujen pisteet kartta.json:sta).
## Pelaaja on pikkurumpali takarivin keskellä. Rumpurata ruudun alareunassa: vasen kapula = vasen, oikea kapula = oikea,
## lyönti osumaviivalla. Tamburimajuri nostaa sauvan ennen kulmaa: merkkilyönti (toiminto, molemmat kapulat) kulmassa
## kääntää osaston. Lopussa toiminto pysäyttää soittokunnan: osasto ottaa vielä 1–2 askelta ja seisahtuu; tavoite on
## maahan vedetty viiva patsaan kohdalla. Tahtimittari seuraa osumia: hyvällä tahdilla yleisö taputtaa, huonolla rivit
## hajoavat ja soitto on epävireessä.
## Musiikki on tehty tätä peliä varten (oma 16 tahdin marssisävel, syntetisoidut torvet, tuuba ja rummut): ei olemassa
## olevaa marssia.
## Keksittyä: että soittokunta marssi juuri tätä reittiä (julkisia esiintymisiä ei varmistettu), päivä ja kellonaika,
## se että ohikulkija pääsee rumpaliksi, tamburimajurin merkit ja pysäytys rumpalin merkistä. Asu on arvio (harmaa
## lomapuku ja lippalakki): kuvaa soittokunnasta ei löytynyt.
## finished(r): {quit, pisteet, arvosana, tarkkuus, osumat, tarkat, ohi, harha, nuotit, merkit, seis_m, end_pos}.

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")  # nappien sovitus rinnan pintaan (limb_points)
const HintBar := preload("res://scripts/hint_bar.gd")
const Lakit := preload("res://scripts/lakit.gd")
const Riemu := preload("res://scripts/riemu.gd")

const BPM := 116.0
const BEAT := 60.0 / BPM
const STEP := 0.75          # askel metreinä (yksi askel per isku)
const DS := 0.25            # reitin näytteistys
const ROUTE: Array[Vector2] = [Vector2(-146, -440), Vector2(-174, -471), Vector2(-191, -489), Vector2(-209, -510), Vector2(-217, -518),
	Vector2(-210, -524), Vector2(-191, -541), Vector2(-176, -554.5), Vector2(-171, -551), Vector2(-164, -547), Vector2(-156, -544),
	Vector2(-149, -541), Vector2(-124, -523), Vector2(-116, -518), Vector2(-100, -502)]
const K1 := Vector2(-217, -518)       # Kauppakatu x Lönnrotinkatu
const K2 := Vector2(-176, -554.5)     # Lönnrotinkadulta torin laidan väylälle
const STOP_AT := Vector2(-116, -518)  # tamburimajurin pysähtymisviiva (osaston keskikohta on silloin patsaan kohdalla)
const STATUE := Vector2(-109.6, -532.7)
const PUISTO_I := 7                   # ROUTE[7..]: torin laidan kevyen liikenteen väylä (kajaani.gd pitää torin puurivin sen vieressä)
const S0 := 9.5                       # tamburimajurin lähtökohta reitillä (osasto mahtuu taakse)
const ROWS: Array[float] = [-3.0, -4.6, -6.2, -7.8]
const COLS: Array[float] = [-0.9, 0.0, 0.9]
const INSTR := [["trumpetti", "trumpetti", "trumpetti"], ["klarinetti", "klarinetti", "klarinetti"], ["pasuuna", "baritoni", "pasuuna"],
	["tuuba", "rumpu", "bassorumpu"]]
const INTRO_S := 3.2                  # kerronta ennen lähtölaskentaa
const COUNT_IN := 4                   # bassorummun iskut ennen liikkeellelähtöä
const FIRST_NOTE := 8                 # ensimmäinen nuotti (iskua lähdöstä)
const W_OK := 0.13                    # osumaikkuna (s)
const W_TARKKA := 0.055
const STOP_ARM := 14.0                # pysäytys aukeaa, kun viivaan on tämän verran
const STOP_OVER := 8.0                # tämän verran ohi = tamburimajuri pysäyttää itse
const GREY := Color(0.47, 0.5, 0.49)  # harmaa lomapuku (arvio)
const BRASS := Color(0.86, 0.68, 0.24)
## Rumpukuviot: [isku tahdissa, kapula].
const KUVIOT := [
	[[0.0, "l"], [1.0, "r"], [2.0, "l"], [3.0, "r"]],
	[[0.0, "l"], [1.0, "r"], [2.0, "l"], [2.5, "r"], [3.0, "l"]],
	[[0.0, "l"], [0.5, "r"], [1.0, "l"], [2.0, "r"], [2.5, "l"], [3.0, "r"]],
	[[0.0, "l"], [1.0, "r"], [1.5, "l"], [2.0, "r"], [3.0, "l"], [3.5, "r"]],
	[[0.0, "l"]],
]
const JARJESTYS := [0, 2, 1, 3, 0, 2, 3, 4]  # tahtien kuviot alkulämmittelyn jälkeen
## Oma marssisävel (F-duuri): [isku 64 iskun kierrossa, puolisävelaskel F4:stä, kesto iskuina].
const SAVEL := [
	[0, -5, 1], [1, 0, 1], [2, 0, 0.5], [2.5, 2, 0.5], [3, 4, 1], [4, 4, 1], [5, 2, 0.5], [5.5, 0, 0.5], [6, 2, 2],
	[8, 5, 1], [9, 4, 1], [10, 2, 0.5], [10.5, 0, 0.5], [11, -1, 1], [12, 0, 3],
	[16, -5, 1], [17, 0, 1], [18, 0, 0.5], [18.5, 2, 0.5], [19, 4, 1], [20, 7, 1.5], [21.5, 5, 0.5], [22, 4, 1], [23, 2, 1],
	[24, 0, 1], [25, 4, 1], [26, 2, 1], [27, -1, 1], [28, 0, 3],
	[32, -8, 1.5], [33.5, -8, 0.5], [34, -7, 1], [35, -5, 1], [36, -3, 2], [38, -5, 2],
	[40, -7, 1.5], [41.5, -7, 0.5], [42, -5, 1], [43, -3, 1], [44, -5, 3],
	[48, -8, 1.5], [49.5, -8, 0.5], [50, -7, 1], [51, -5, 1], [52, 0, 2], [54, -3, 2],
	[56, -5, 1], [57, -1, 1], [58, 2, 1], [59, -1, 1], [60, 0, 3],
]
const BASSO := [0, -5, -5, 0, 0, 5, -5, 0, 0, 5, 5, 0, 0, 5, -5, 0]  # tuuban pohjasävel tahdeittain (F2:sta)

var bot := false
var auto := false  # testi: ei näppäimistöä eikä bottia, syöte press():llä
var rng := RandomNumberGenerator.new()

var K: Node3D                 # kajaani.gd
var _path := PackedVector2Array()
var _len := 0.0
var _s_k1 := 0.0
var _s_k2 := 0.0
var _s_stop := 0.0
var _b_k1 := 0
var _b_k2 := 0
var _members: Array = []      # {node, row, col, instr, seed, ...}
var _major: Dictionary
var _me: Dictionary
var _crowd: Array = []        # {node, s, clap}
var _cam: Camera3D
var _cam_fix: Array[Vector3] = []
var _cam_pos := Vector3.ZERO
var _cam_tgt := Vector3.ZERO
var _hud_c: Control
var _keys: Control
var _t := 0.0
var _phase := "alku"          # alku, marssi, seis, loppu
var _notes: Array = []        # {b, k, st (0 odottaa, 1 osuma, 2 ohi), q}
var _first_pending := 0
var _tahti := 0.7
var _osumat := 0
var _tarkat := 0
var _ohi := 0
var _harha := 0
var _summa := 0.0
var _arvioitu := 0
var _merkit := 0
var _halt_beat := -1
var _halt_t := 0.0
var _seis_m := 99.0
var _seis_auto := false
var _armed := false
var _hit_l := 9.0             # aika viime lyönnistä (kapulan animaatio)
var _hit_r := 9.0
var _fb := ""
var _fb_t := 0.0
var _fb_col := Color.WHITE
var _narr := ""
var _narr_t := 0.0
var _mace_up := 0.0
var _seq8 := -99999           # viimeksi soitettu kahdeksasosa
var _loppu_t := 0.0
var _loppu_cam := Vector2(INF, 0)  # loppukameran paikka (_vapaa_kulma)
var _done := false
var _cars_hidden: Array = []
var _anim_speed := 1.0
var _pool: Array[AudioStreamPlayer] = []
var _pool_i := 0
var _snd := {}
var _brass_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("esc_lopettaa")
	K = get_parent()
	if rng.seed == 0:
		rng.seed = 1990
	_build_path()
	_build_chart()
	_build_band()
	_build_crowd()
	_build_marks()
	_build_audio()
	# Liikenne pois kulkueen ajaksi (kadut on suljettu marssin ajaksi).
	for c in K.get("cars") if K.get("cars") != null else []:
		if is_instance_valid(c) and c.visible:
			c.visible = false
			c.process_mode = Node.PROCESS_MODE_DISABLED
			_cars_hidden.append(c)
	_cam = Camera3D.new()
	_cam.fov = 55.0
	_cam.far = 900.0
	add_child(_cam)
	_place_all()
	_place_cam(1.0)
	_cam.current = true
	var hud := CanvasLayer.new()
	hud.layer = 8
	add_child(hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	hud.add_child(_hud_c)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	hud.add_child(_keys)
	_say("Rumpali on kuumeessa. Kapellimestari: \"Pidä sinä tahti, niin koko soittokunta pysyy askeleessa.\"", INTRO_S + 1.5)


func _exit_tree() -> void:
	for c in _cars_hidden:
		if is_instance_valid(c):
			c.visible = true
			c.process_mode = Node.PROCESS_MODE_INHERIT


# --- Reitti -----------------------------------------------------------------------------------------------------------

## Kulmat pyöristetään 4 m säteellä (toisen asteen käyrä), sitten tasaväliset näytteet.
func _build_path() -> void:
	var pts: Array[Vector2] = []
	pts.append(ROUTE[0])
	for i in range(1, ROUTE.size() - 1):
		var a: Vector2 = ROUTE[i - 1]
		var v: Vector2 = ROUTE[i]
		var b: Vector2 = ROUTE[i + 1]
		var d := minf(4.0, minf(a.distance_to(v), v.distance_to(b)) * 0.4)
		var p0 := v.move_toward(a, d)
		var p1 := v.move_toward(b, d)
		for k in 7:
			var u := float(k) / 6.0
			pts.append(p0.lerp(v, u).lerp(v.lerp(p1, u), u))
	pts.append(ROUTE[-1])
	_path.clear()
	_path.append(pts[0])
	var need := DS
	var prev := pts[0]
	for i in range(1, pts.size()):
		var p := prev
		var left := p.distance_to(pts[i])
		while left >= need:
			p = p.move_toward(pts[i], need)
			_path.append(p)
			left -= need
			need = DS
		need -= left
		prev = pts[i]
	_len = (_path.size() - 1) * DS
	_s_k1 = _arc_of(K1)
	_s_k2 = _arc_of(K2)
	_s_stop = _arc_of(STOP_AT)
	_b_k1 = roundi((_s_k1 - S0) / STEP)
	_b_k2 = roundi((_s_k2 - S0) / STEP)


func _arc_of(p: Vector2) -> float:
	var best := 0
	var bd := INF
	for i in _path.size():
		var d := _path[i].distance_squared_to(p)
		if d < bd:
			bd = d
			best = i
	return best * DS


func _pos(s: float) -> Vector2:
	if s < 0.0:  # kamera ja takarivi lähdössä: reitti jatkuu suorana taaksepäin
		return _path[0] + (_path[0] - _path[4]).normalized() * -s
	var f := clampf(s / DS, 0.0, float(_path.size() - 1) - 0.001)
	var i := int(f)
	return _path[i].lerp(_path[i + 1], f - i)


func _tan(s: float) -> Vector2:
	var d := _pos(s + 0.9) - _pos(s - 0.9)
	return d.normalized() if d.length() > 0.001 else Vector2(0, -1)


## Reitin piste Kajaanin kehyksessä: s reitillä, lat oikealle (kulkusuunnasta), y maasta.
func frame_point(s: float, lat := 0.0, y := 0.0) -> Vector3:
	var p := _pos(s)
	var t := _tan(s)
	var q := p + Vector2(-t.y, t.x) * lat
	return Vector3(q.x, K.h(q.x, q.y) + 0.02 + y, q.y)


func _yaw(t: Vector2) -> float:
	return atan2(-t.x, -t.y)


func beat() -> float:
	return (_t - INTRO_S) / BEAT - COUNT_IN


func _march_beat() -> float:
	var b := maxf(0.0, beat())
	return minf(b, float(_halt_beat)) if _halt_beat >= 0 else b


func major_s() -> float:
	return S0 + STEP * _march_beat()


# --- Rumpurata --------------------------------------------------------------------------------------------------------

func _build_chart() -> void:
	_notes.clear()
	var last := int((_s_stop + STOP_OVER - S0) / STEP) + 6
	var j := 0
	var base := FIRST_NOTE
	while base < last:
		var kuvio: Array = KUVIOT[0] if j < 4 else KUVIOT[1] if j < 8 else KUVIOT[JARJESTYS[(j - 8) % JARJESTYS.size()]]
		for n: Array in kuvio:
			var b := float(base) + float(n[0])
			if absf(b - _b_k1) < 0.8 or absf(b - _b_k2) < 0.8:
				continue
			_notes.append({"b": b, "k": String(n[1]), "st": 0, "q": 0.0})
		base += 4
		j += 1
	for bk: int in [_b_k1, _b_k2]:
		_notes.append({"b": float(bk), "k": "x", "st": 0, "q": 0.0})
	_notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.b) < float(b.b))


# --- Soittokunta ------------------------------------------------------------------------------------------------------

func _uniform(base: Dictionary) -> Dictionary:
	var out := base.duplicate()
	out.merge({"model": "male", "shirt": GREY, "pants": GREY, "shoes": Color(0.06, 0.05, 0.05), "mpfb_shirt": "long", "mpfb_pants": "long",
		"height": 1.78, "stripes": false}, true)
	out.erase("tracksuit")
	return out


## Messinkiosa: kiiltävä metallipinta (yhteinen materiaali).
func _bm(parent: Node3D, m: Mesh, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	if _brass_mat == null:
		_brass_mat = StandardMaterial3D.new()
		_brass_mat.albedo_color = BRASS
		_brass_mat.metallic = 0.75
		_brass_mat.roughness = 0.32
	var mi := B.mesh(parent, m, pos, BRASS, rot)
	mi.material_override = _brass_mat
	return mi


## Asun yksityiskohdat: musta nahkavyö ja messinkisolki lantiolla, neljä nappia rinnassa.
func _trim(ch: Node3D, belly: float) -> void:
	var belt := Node3D.new()
	var ring := B.mesh(belt, B.cyl(0.172, 0.172, 0.05, 20), Vector3.ZERO, Color(0.07, 0.06, 0.05))
	ring.scale = Vector3(1.0, 1.0, 0.74 + 0.22 * belly)
	ring.position.z = -0.02 - 0.03 * belly
	_bm(belt, B.boxm(Vector3(0.05, 0.04, 0.012)), Vector3(0, 0, -0.15 - 0.07 * belly))
	ch.attach("pelvis", belt, Vector3(0, 0.1, 0))
	# Napit rinnan etupinnalle (V-292 3), kukin sen luun mukana, jolla on pinnan kohdalla suurin paino (alimmat
	# spine_02:n tai spine_01:n), jotta ne eivät Idle- ja marssiasennossa uppoa kankaaseen tai irtoa siitä.
	var luut: Array = []
	var pinta := button_points(ch, luut)
	var sk: Skeleton3D = ch.skeleton
	var isannat := {}  # luu -> [napin isäntä, hahmon kehyksestä isäntään]
	var napit: Array = []
	for k in 4:
		var luu_n: String = luut[k] if pinta.size() == 4 else "spine_03"
		if not isannat.has(luu_n):
			var host := Node3D.new()
			ch.attach(luu_n, host, Vector3.ZERO)
			var luu: Transform3D = (ch.model as Node3D).transform * sk.transform * sk.get_bone_global_pose(sk.find_bone(luu_n))
			isannat[luu_n] = [host, (luu * host.transform).affine_inverse()]
			napit.append(host)
		var p := Vector3(0, 0.12 - k * 0.085, -0.118 - (0.012 + 0.03 * belly) * k)  # varalla (headless): vanha arvio spine_03:sta
		if pinta.size() == 4:
			p = (isannat[luu_n][1] as Transform3D) * pinta[k]
		_bm(isannat[luu_n][0], B.sphere(BUTTON_R, 6), p).set_meta("nappi", k)
	ch.set_meta("napit", napit)


const BUTTON_R := 0.011
const BUTTON_SINK := 0.005  # napin keskipiste näin syvällä pinnan alla: puolet näkyy


## Nappien paikat hahmon kehyksessä: rinnan keskilinjan etumaisin pinta (paidan pöyhennys mukana, -Z = etu) neljällä
## korkeudella spine_03:n mukaan, BUTTON_SINK pinnan sisään. luut (valinnainen): jokaiselle napille pinnan kohdan
## painavin luu. Tyhjä headless-ajossa (ei paistettua verkkoa).
static func button_points(ch: Node3D, luut: Array = []) -> PackedVector3Array:
	var out := PackedVector3Array()
	var w: Array = []
	var pts := Pose.limb_points(ch, ch, ["spine_01", "spine_02", "spine_03"], 1, w, null, true)
	if pts.is_empty():
		return out
	var s3: Vector3 = ch.bone_position("spine_03")
	luut.clear()
	for k in 4:
		var y := s3.y + 0.12 - k * 0.085
		var bi := -1
		for i in pts.size():
			var q := pts[i]
			if absf(q.x) < 0.025 and absf(q.y - y) < 0.02 and (bi < 0 or q.z < pts[bi].z):
				bi = i
		if bi < 0:
			luut.clear()
			return PackedVector3Array()
		out.append(Vector3(0.0, y, pts[bi].z + BUTTON_SINK))
		var paras := "spine_03"
		var pw := -1.0
		var wd: Dictionary = w[bi] if bi < w.size() else {}
		for bn: String in wd:
			if bn in ["spine_01", "spine_02", "spine_03"] and float(wd[bn]) > pw:
				pw = float(wd[bn])
				paras = bn
		luut.append(paras)
	return out


func _arm(ch: Node3D, right: bool, target: Vector3, out := 0.4) -> void:
	var lr := "_r" if right else "_l"
	var sd := 1.0 if right else -1.0
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, target, ch.bone_position("upperarm" + lr) + Vector3(sd * out, -0.4, 0.15))


## Sauva tai kapula kahden pisteen väliin (hahmon paikallisessa kehyksessä).
func _span(mi: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)


func _stick(parent: Node3D, length: float, r: float, col: Color) -> MeshInstance3D:
	return B.mesh(parent, B.cyl(r * 0.8, r, length, 8), Vector3.ZERO, col)


func _equip(m: Dictionary) -> void:
	var ch: Node3D = m.node
	var steel := Color(0.78, 0.8, 0.82)
	match String(m.instr):
		"trumpetti":
			var n := Node3D.new()
			n.position = Vector3(0, 1.585, -0.13)
			ch.add_child(n)
			_bm(n, B.cyl(0.011, 0.011, 0.44, 8), Vector3(0, 0, -0.24), Vector3(90, 0, 0))
			_bm(n, B.cyl(0.011, 0.06, 0.13, 14), Vector3(0, 0, -0.5), Vector3(90, 0, 0))
			B.mesh(n, B.cyl(0.055, 0.055, 0.004, 14), Vector3(0, 0, -0.56), Color(0.3, 0.22, 0.08), Vector3(90, 0, 0))
			_bm(n, B.cyl(0.009, 0.009, 0.24, 8), Vector3(0, -0.05, -0.26), Vector3(90, 0, 0))
			for k in 3:
				_bm(n, B.cyl(0.011, 0.011, 0.075, 8), Vector3(0, -0.015, -0.2 - k * 0.032))
			B.mesh(n, B.cyl(0.014, 0.008, 0.03, 8), Vector3(0, 0, 0.0), steel, Vector3(90, 0, 0))
			_arm(ch, true, Vector3(0.035, 1.6, -0.36), 0.45)
			_arm(ch, false, Vector3(-0.035, 1.55, -0.33), 0.45)
		"klarinetti":
			var a := Vector3(0, 1.575, -0.12)
			var b := Vector3(0, 1.13, -0.36)
			B.tube(ch, a, b, 0.014, Color(0.06, 0.06, 0.07))
			var bell := B.mesh(ch, B.cyl(0.014, 0.034, 0.07, 12), b, Color(0.06, 0.06, 0.07))
			_span(bell, b + (a - b).normalized() * 0.035, b - (a - b).normalized() * 0.035)
			for k in 5:
				B.mesh(ch, B.sphere(0.008, 6), a.lerp(b, 0.25 + k * 0.13) + Vector3(0, 0.006, -0.014), steel)
			_arm(ch, false, a.lerp(b, 0.38) + Vector3(-0.03, 0, 0), 0.3)
			_arm(ch, true, a.lerp(b, 0.72) + Vector3(0.03, 0, 0), 0.3)
		"pasuuna":
			var n := Node3D.new()
			n.position = Vector3(0, 1.585, -0.13)
			ch.add_child(n)
			_bm(n, B.cyl(0.011, 0.011, 0.66, 8), Vector3(-0.1, 0.03, -0.08), Vector3(90, 0, 0))   # runko vasemman olan yli
			_bm(n, B.cyl(0.011, 0.1, 0.2, 16), Vector3(-0.1, 0.03, -0.51), Vector3(90, 0, 0))    # kello eteen
			B.mesh(n, B.cyl(0.092, 0.092, 0.004, 16), Vector3(-0.1, 0.03, -0.605), Color(0.3, 0.22, 0.08), Vector3(90, 0, 0))
			_bm(n, B.cyl(0.011, 0.011, 0.1, 8), Vector3(-0.05, 0.015, 0.25), Vector3(0, 0, 90))  # virityslenkki takana
			_bm(n, B.cyl(0.009, 0.009, 0.36, 8), Vector3(0.0, 0.0, 0.07), Vector3(90, 0, 0))     # suukappaleputki
			var slide := Node3D.new()
			n.add_child(slide)
			for yy: float in [0.0, -0.075]:
				_bm(slide, B.cyl(0.009, 0.009, 0.62, 8), Vector3(0, yy, -0.36), Vector3(90, 0, 0))
			_bm(slide, B.cyl(0.009, 0.009, 0.075, 8), Vector3(0, -0.0375, -0.67))
			_bm(slide, B.cyl(0.008, 0.008, 0.075, 8), Vector3(0, -0.0375, -0.3))
			m["slide"] = slide
			_arm(ch, false, Vector3(-0.04, 1.56, -0.2), 0.4)
		"baritoni", "tuuba":
			# Pystykelloinen torvi rinnan edessä: kello nousee vasemman olan edestä pään viereen (ei kasvojen eteen),
			# runkoputki kiertää alhaalta oikealle venttiileille ja suukappaleputki nousee suulle.
			var big := String(m.instr) == "tuuba"
			var k := 1.3 if big else 1.0
			var rb := 0.115 * k * (1.12 if big else 1.0)
			var bx := -(0.155 + rb)  # kellon reuna jää pään viereen
			var n := Node3D.new()
			n.position = Vector3(0.0, 1.13, -0.25 - (0.03 if big else 0.0))
			ch.add_child(n)
			var top := (1.74 if big else 1.66) - 1.13
			_bm(n, B.cyl(rb, 0.04 * k, 0.34 * k, 18), Vector3(bx, top - 0.17 * k, 0.0))                      # kello
			B.mesh(n, B.cyl(rb - 0.008, rb - 0.008, 0.005, 18), Vector3(bx, top - 0.004, 0.0), Color(0.3, 0.22, 0.08))
			_bm(n, B.cyl(rb + 0.007, rb + 0.007, 0.012, 18), Vector3(bx, top - 0.006, 0.0))                  # kellon reunus
			var low := -0.24 * k
			_bm(n, B.cyl(0.04 * k, 0.036 * k, top - 0.34 * k - low, 10), Vector3(bx, (top - 0.34 * k + low) * 0.5, 0.0))  # runko alas
			var rx := 0.06 * k
			_bm(n, B.cyl(0.036 * k, 0.036 * k, rx - bx, 10), Vector3((bx + rx) * 0.5, low, 0.0), Vector3(0, 0, 90))  # alakaari
			_bm(n, B.sphere(0.04 * k, 8), Vector3(bx, low, 0.0))
			_bm(n, B.sphere(0.04 * k, 8), Vector3(rx, low, 0.0))
			_bm(n, B.cyl(0.026 * k, 0.034 * k, 0.3 * k, 10), Vector3(rx, low + 0.15 * k, 0.0))              # nousuputki oikealla
			for v in 3:
				_bm(n, B.cyl(0.014, 0.014, 0.12, 8), Vector3(-0.045 + v * 0.036, low + 0.3 * k, -0.045))      # venttiilit
				B.mesh(n, B.cyl(0.012, 0.012, 0.012, 8), Vector3(-0.045 + v * 0.036, low + 0.3 * k + 0.07, -0.045), steel)
			_bm(n, B.cyl(0.012, 0.012, 0.13 + rx, 8), Vector3((rx - 0.065) * 0.5, low + 0.3 * k, 0.0), Vector3(0, 0, 90))
			var mouth := Vector3(0, 1.575, -0.12)
			var lead := B.tube(ch, mouth, n.position + Vector3(-0.065, low + 0.3 * k, 0.0), 0.009, BRASS)
			if lead is MeshInstance3D:
				(lead as MeshInstance3D).material_override = _brass_mat
			_arm(ch, false, n.position + Vector3(bx + 0.02, low + 0.14 * k, -0.045 * k), 0.35)
			_arm(ch, true, n.position + Vector3(0.03, low + 0.3 * k + 0.085, -0.06), 0.4)
		"bassorumpu":
			var n := Node3D.new()
			n.position = Vector3(0, 1.1, -0.45)
			ch.add_child(n)
			B.mesh(n, B.cyl(0.34, 0.34, 0.3, 28), Vector3.ZERO, Color(0.14, 0.2, 0.42), Vector3(0, 0, 90))
			for sx: float in [-1.0, 1.0]:
				B.mesh(n, B.cyl(0.335, 0.335, 0.008, 28), Vector3(sx * 0.155, 0, 0), Color(0.94, 0.93, 0.88), Vector3(0, 0, 90))  # kalvo
				B.mesh(n, B.cyl(0.352, 0.352, 0.03, 28), Vector3(sx * 0.13, 0, 0), Color(0.6, 0.42, 0.22), Vector3(0, 0, 90))    # vanne
			B.tube(ch, Vector3(-0.12, 1.47, -0.02), Vector3(-0.1, 1.42, -0.42), 0.012, Color(0.9, 0.9, 0.88))  # kantohihna
			B.tube(ch, Vector3(0.12, 1.47, -0.02), Vector3(0.1, 1.42, -0.42), 0.012, Color(0.9, 0.9, 0.88))
			var mal := Node3D.new()
			ch.add_child(mal)
			m["mallet"] = _stick(mal, 0.3, 0.01, Color(0.55, 0.38, 0.2))
			m["mallet_head"] = B.mesh(ch, B.sphere(0.045, 10), Vector3.ZERO, Color(0.92, 0.9, 0.85))
			_arm(ch, false, Vector3(-0.22, 1.36, -0.45), 0.4)
		"rumpu":
			var n := Node3D.new()
			n.position = Vector3(-0.05, 1.0, -0.33)
			n.rotation_degrees = Vector3(-10, 0, -8)
			ch.add_child(n)
			B.mesh(n, B.cyl(0.175, 0.175, 0.13, 24), Vector3.ZERO, Color(0.16, 0.24, 0.5))
			B.mesh(n, B.cyl(0.17, 0.17, 0.006, 24), Vector3(0, 0.067, 0), Color(0.95, 0.94, 0.9))
			for yy: float in [-0.06, 0.06]:
				B.mesh(n, B.cyl(0.182, 0.182, 0.018, 24), Vector3(0, yy, 0), steel)
			for k in 8:  # kiristysruuvit
				var a := TAU * k / 8.0
				B.mesh(n, B.cyl(0.004, 0.004, 0.12, 5), Vector3(cos(a) * 0.185, 0, sin(a) * 0.185), steel)
			B.tube(ch, Vector3(-0.1, 1.47, 0.0), Vector3(-0.2, 1.06, -0.3), 0.012, Color(0.9, 0.9, 0.88))  # kantohihna vasemmalta olalta
			var st := Node3D.new()
			ch.add_child(st)
			m["drum"] = n
			m["stick_l"] = _stick(st, 0.38, 0.009, Color(0.85, 0.72, 0.5))
			m["stick_r"] = _stick(st, 0.38, 0.009, Color(0.85, 0.72, 0.5))
		"sauva":
			var st := Node3D.new()
			ch.add_child(st)
			m["mace"] = _stick(st, 1.25, 0.019, Color(0.42, 0.26, 0.13))
			m["mace_ball"] = B.mesh(ch, B.sphere(0.065, 12), Vector3.ZERO, steel)
			_arm(ch, false, Vector3(-0.3, 0.95, -0.02), 0.2)


func _build_band() -> void:
	var looks_rng := RandomNumberGenerator.new()
	looks_rng.seed = 414
	var hairs := [Color(0.3, 0.2, 0.1), Color(0.75, 0.65, 0.4), Color(0.2, 0.15, 0.1), Color(0.5, 0.5, 0.48)]
	var mk := func(instr: String, row: float, col: float, base: Dictionary) -> Dictionary:
		var ch := Looks.make(self, _uniform(base))
		Lakit.koppalakki(ch, "soittokunta")
		_trim(ch, float(base.get("belly", 0.3)))
		ch.play("Idle", 0.0)
		ch.anim.advance(looks_rng.randf() * 2.0)
		var m := {"node": ch, "row": row, "col": col, "instr": instr, "seed": looks_rng.randf() * 10.0}
		_equip(m)
		_members.append(m)
		return m
	_major = mk.call("sauva", 0.0, 0.0, {"hair": "Hair_Buzzed", "hair_color": hairs[3], "belly": 0.35})
	for r in ROWS.size():
		for c in COLS.size():
			var instr: String = INSTR[r][c]
			var base := {"hair": "Hair_Buzzed", "hair_color": hairs[looks_rng.randi() % hairs.size()], "belly": looks_rng.randf_range(0.0, 0.45)}
			if instr == "rumpu":
				base = Looks.player()
			var m: Dictionary = mk.call(instr, ROWS[r], COLS[c], base)
			if instr == "rumpu":
				_me = m
	var an: Animation = (_me.node as Node3D).anim.get_animation("Walk_Formal")
	_anim_speed = (an.length / (2.0 * BEAT)) if an != null else 1.0


## Katsojat reitin varrella vuoroin kummallakin puolella; paikka hylätään, jos se on talon sisällä tai vedessä.
func _build_crowd() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var s := S0 + 4.0
	var side := 1.0
	while s < _s_stop + 10.0:
		var name: String = K.street_name(K.to_global(frame_point(s)))
		var lat: float = 6.6 if name == "Lönnrotinkatu" else 5.0 if name == "Kauppakatu" else 3.4
		for tries in 2:
			var p := frame_point(s + r.randf_range(-1.0, 1.0), side * (lat + r.randf_range(0.0, 0.8)))
			# Ei ajoradalle (poikkikadut) eikä kulmien sisäkaarteeseen, jossa osasto kääntyy.
			var free: bool = absf(s - _s_k1) > 9.0 and absf(s - _s_k2) > 7.0 and not K._on_carriageway(Vector2(p.x, p.z), 0.2)
			if free and K._no_building(Vector2(p.x, p.z), 0.8) and not K.is_water(p.x, p.z):
				var ch := Looks.make(self, K._tori_look(r, false))
				ch.position = p
				var c := _pos(s)
				ch.rotation.y = atan2(-(c.x - p.x), -(c.y - p.z))
				ch.play("Idle", 0.0)
				ch.anim.advance(r.randf() * 2.0)
				_crowd.append({"node": ch, "s": s, "clap": false, "ph": r.randf() * 0.08})
				break
			side = -side
		side = -side
		s += r.randf_range(4.0, 6.0)


## Pysähtymisviiva ja kaksi viiriä patsaan kohdalla.
func _build_marks() -> void:
	var t := _tan(_s_stop)
	var mid := frame_point(_s_stop, 0.0, 0.012)
	var line := B.mesh(self, B.boxm(Vector3(3.0, 0.012, 0.16)), mid, Color(0.96, 0.96, 0.94))
	line.rotation.y = _yaw(t)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sd: float in [-1.0, 1.0]:
		var p := frame_point(_s_stop, sd * 2.0)
		B.mesh(self, B.cyl(0.016, 0.022, 2.9, 8), p + Vector3(0, 1.45, 0), Color(0.9, 0.9, 0.92))
		B.mesh(self, B.sphere(0.035, 8), p + Vector3(0, 2.92, 0), BRASS)
		var fl := Node3D.new()  # Suomen lippu viirinä, liehuu reitin suuntaan
		fl.position = p + Vector3(t.x, 0, t.y) * 0.34 + Vector3(0, 2.62, 0)
		fl.rotation.y = atan2(-t.y, t.x) + PI * 0.5
		add_child(fl)
		B.mesh(fl, B.boxm(Vector3(0.64, 0.4, 0.006)), Vector3.ZERO, Color(0.96, 0.96, 0.96))
		B.mesh(fl, B.boxm(Vector3(0.64, 0.11, 0.009)), Vector3.ZERO, Color(0.0, 0.21, 0.5))
		B.mesh(fl, B.boxm(Vector3(0.11, 0.4, 0.009)), Vector3(-0.12, 0, 0), Color(0.0, 0.21, 0.5))


# --- Ääni --------------------------------------------------------------------------------------------------------------

func _wav(pcm: PackedByteArray, rate: int) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = pcm
	return w


func _tone_wav(f0: float, secs: float, harm: Array, decay: float) -> AudioStreamWAV:
	var rate := 11025
	var n := int(secs * rate)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var env := minf(1.0, t / 0.015) * exp(-maxf(0.0, t - 0.12) * decay) * minf(1.0, (secs - t) / 0.03)
		var p := TAU * f0 * t * (1.0 + 0.004 * sin(TAU * 5.5 * t))
		var s := 0.0
		for h in harm.size():
			s += float(harm[h]) * sin(p * (h + 1))
		pcm.encode_s16(i * 2, int(clampf(s * 0.3 * env, -1.0, 1.0) * 32767.0))
	return _wav(pcm, rate)


func _drum_wav(kind: String) -> AudioStreamWAV:
	var rate := 22050
	var secs := 0.24 if kind == "basso" else 0.16
	var n := int(secs * rate)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		var s := 0.0
		match kind:
			"basso":
				ph += TAU * lerpf(95.0, 48.0, minf(1.0, t / 0.12)) / rate
				s = sin(ph) * exp(-t * 16.0) + r.randf_range(-0.2, 0.2) * exp(-t * 90.0)
			"pikku":
				s = r.randf_range(-1.0, 1.0) * exp(-t * 34.0) * 0.8 + 0.35 * sin(TAU * 196.0 * t) * exp(-t * 28.0)
			"reuna":
				s = r.randf_range(-1.0, 1.0) * exp(-t * 110.0) * 0.5 + 0.5 * sin(TAU * 820.0 * t) * exp(-t * 70.0)
			"taputus":
				s = r.randf_range(-1.0, 1.0) * exp(-t * 60.0) * (0.6 + 0.4 * sin(TAU * 1100.0 * t))
		pcm.encode_s16(i * 2, int(clampf(s * 0.7, -1.0, 1.0) * 32767.0))
	return _wav(pcm, rate)


func _build_audio() -> void:
	_snd["torvi"] = _tone_wav(349.23, 0.8, [1.0, 0.75, 0.55, 0.4, 0.22, 0.14], 3.2)
	_snd["tuuba"] = _tone_wav(87.31, 0.6, [1.0, 0.55, 0.3, 0.14], 4.5)
	for k: String in ["basso", "pikku", "reuna", "taputus"]:
		_snd[k] = _drum_wav(k)
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)


func _play(snd: String, db: float, semis := 0.0) -> void:
	var p := _pool[_pool_i]
	_pool_i = (_pool_i + 1) % _pool.size()
	p.stream = _snd[snd]
	p.volume_db = db
	p.pitch_scale = pow(2.0, semis / 12.0)
	p.play()


## Soittokunnan osuus: kahdeksasosien tahdissa sävel, tuuba, bassorumpu ja yleisön taputus.
func _sequence() -> void:
	var b8 := floori(beat() * 2.0)
	if b8 <= _seq8:
		return
	_seq8 = b8
	var b := b8 * 0.5
	var marching := _phase == "marssi" and b >= 0.0 and (_halt_beat < 0 or b < float(_halt_beat))
	var whole := is_equal_approx(b, roundf(b))
	if _phase == "marssi" and b < 0.0 and whole:
		_play("basso", -5.0)  # lähtölaskenta
		return
	if not marching:
		return
	var bad := clampf((0.45 - _tahti) / 0.45, 0.0, 1.0)
	if whole:
		_play("basso", -7.0 if int(b) % 2 == 0 else -11.0)
		var bar := (int(b) / 4) % 16
		if int(b) % 4 == 0:
			_play("tuuba", -8.0, float(BASSO[bar]) + rng.randf_range(-0.5, 0.5) * bad)
		elif int(b) % 4 == 2:
			_play("tuuba", -10.0, float(BASSO[bar]) + 7.0 + rng.randf_range(-0.5, 0.5) * bad)
		if _tahti > 0.55:
			for c: Dictionary in _crowd:
				if bool(c.clap):
					_play("taputus", -21.0, rng.randf_range(-2.0, 2.0))
					break
	var lb := fposmod(b, 64.0)
	for nt: Array in SAVEL:
		if is_equal_approx(float(nt[0]), lb):
			_play("torvi", -10.0, float(nt[1]) + rng.randf_range(-0.7, 0.7) * bad)
			_play("torvi", -15.0, float(nt[1]) - 12.0 + rng.randf_range(-0.7, 0.7) * bad)


# --- Kulku ------------------------------------------------------------------------------------------------------------

func _say(t: String, secs := 4.0) -> void:
	_narr = t
	_narr_t = secs


func _feedback(t: String, col: Color) -> void:
	_fb = t
	_fb_t = 0.5
	_fb_col = col


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_hit_l += delta
	_hit_r += delta
	_fb_t -= delta
	_narr_t -= delta
	if not bot and not auto and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		quit()
		return
	match _phase:
		"alku":
			if _t >= INTRO_S:
				_phase = "marssi"
				_say("Tamburimajuri: \"Eteen – päin!\"", COUNT_IN * BEAT + 1.0)
		"marssi":
			if bot:
				_tick_bot()
			elif not auto:
				for a: String in ["left", "right", "interact"]:
					if Input.is_action_just_pressed(a):
						press(a)
			_tick_notes()
			_tick_route()
		"seis":
			if _t - _halt_t > 3.0:
				_phase = "loppu"
				_loppu_t = 0.0
				_yleiso_juhlii()
				Sfx.palaute("voitto" if grade() == "Kiitettävä" else "onnistuminen")
		"loppu":
			_loppu_t += delta
			if (bot and _loppu_t > 0.8) or (not bot and not auto and _loppu_t > 1.0 and Input.is_action_just_pressed("interact")):
				_end(false)
				return
	_sequence()
	_place_all()
	_place_cam(1.0 - exp(-5.0 * delta))
	_update_keys()
	_hud_c.queue_redraw()


func _tick_notes() -> void:
	var b := beat()
	var lim := W_OK / BEAT
	while _first_pending < _notes.size() and (int(_notes[_first_pending].st) != 0 or float(_notes[_first_pending].b) < b - lim):
		var n: Dictionary = _notes[_first_pending]
		if int(n.st) == 0:
			n.st = 2
			if _halt_beat < 0 or float(n.b) < float(_halt_beat):
				if String(n.k) == "x":
					_say("Merkkilyönti jäi lyömättä: osasto kääntyy kulmassa kuka milloinkin.", 3.5)
					_tahti = maxf(0.0, _tahti - 0.3)
				else:
					_ohi += 1
					_arvioitu += 1
					_tahti = lerpf(_tahti, 0.0, 0.16)
		_first_pending += 1


func _tick_route() -> void:
	var b := beat()
	# Tamburimajurin sauva nousee kahdeksan iskua ennen kulmaa.
	_mace_up = 0.0
	for bk: int in [_b_k1, _b_k2]:
		if b > bk - 8.0 and b < bk + 0.5:
			_mace_up = 1.0
			if b - get_process_delta_time() / BEAT <= bk - 8.0:
				_say("Tamburimajuri nostaa sauvan: merkkilyönti %s kulmassa kääntää osaston." % Settings.cap("interact"), 4.0)
	var s := major_s()
	if not _armed and s > _s_stop - STOP_ARM:
		_armed = true
		_say("Brahen patsas edessä: pysäytä soittokunta viivalle (%s). Osasto ottaa vielä pari askelta." % Settings.cap("interact"), 5.0)
	if _halt_beat < 0 and s >= _s_stop + STOP_OVER:
		_seis_auto = true
		_halt_beat = ceili(b)
		_say("Marssitte patsaan ohi: tamburimajuri pysäytti osaston itse.", 4.0)
	if _halt_beat >= 0 and b >= float(_halt_beat):
		_phase = "seis"
		_halt_t = _t
		_seis_m = 99.0 if _seis_auto else major_s() - _s_stop
		_play("pikku", -3.0)
		_play("basso", -4.0)
		for sm: float in [0.0, 4.0, 7.0, 12.0]:
			_play("torvi", -11.0, sm - 12.0)
		Sfx.play("coin", -30.0)
		if not _seis_auto:
			_say("Seis! %s" % ("Viivalle kuin viivoittimella." if absf(_seis_m) <= 1.0 else "Viivasta jäi %.1f m." % absf(_seis_m)), 3.0)


## Syöte (pelaaja, botti ja testi): left ja right = kapulat, interact = merkkilyönti tai pysäytys.
func press(action: String) -> void:
	if _done or _phase != "marssi":
		return
	var k := "l" if action == "left" else "r" if action == "right" else "x" if action == "interact" else ""
	if k == "":
		return
	var b := beat()
	if k == "l" or k == "x":
		_hit_l = 0.0
	if k == "r" or k == "x":
		_hit_r = 0.0
	var best := -1
	var bd := W_OK / BEAT
	for i in range(_first_pending, _notes.size()):
		var n: Dictionary = _notes[i]
		if float(n.b) > b + bd:
			break
		if int(n.st) == 0 and String(n.k) == k and absf(float(n.b) - b) <= bd:
			bd = absf(float(n.b) - b)
			best = i
	if best < 0:
		if k == "x" and _armed and _halt_beat < 0:
			_halt_beat = floori(b) + 2
			_play("pikku", -3.0)
			_feedback("SEIS-merkki", Color(1.0, 0.88, 0.4))
			return
		if b < float(FIRST_NOTE) - 1.0:
			_play("pikku", -6.0)  # ennen ensimmäistä nuottia saa kokeilla
			return
		_harha += 1
		_tahti = lerpf(_tahti, 0.0, 0.1)
		_play("reuna", -6.0)
		_feedback("Harhalyönti", Color(1.0, 0.5, 0.4))
		return
	var n2: Dictionary = _notes[best]
	n2.st = 1
	var tarkka := bd * BEAT <= W_TARKKA
	n2.q = 1.0 if tarkka else 0.6
	if k == "x":
		_merkit += 1
		_tahti = minf(1.0, _tahti + 0.1)
		_play("pikku", -2.0)
		_play("basso", -5.0)
		_feedback("Merkki!", Color(1.0, 0.88, 0.4))
		return
	_osumat += 1
	_arvioitu += 1
	_summa += float(n2.q)
	if tarkka:
		_tarkat += 1
		_tahti = lerpf(_tahti, 1.0, 0.12)
		_feedback("Tarkka!", Color(0.5, 1.0, 0.6))
	else:
		_tahti = lerpf(_tahti, 0.72, 0.1)
		_feedback("Hyvä", Color(0.95, 0.95, 0.8))
	_play("pikku", -4.0, 0.0 if k == "l" else 1.5)


func _tick_bot() -> void:
	var b := beat()
	# Puoli ruutua ennakkoa (virhe jää puolen ruudun sisään), mutta enintään osumaikkunan verran: yli 2 * W_OK:n ruudussa
	# (testissä time_scale 2:lla pisin ruutu 0,28–0,30 s pelin aikaa) puolikas ylitti ikkunan, ja press() kirjasi vasta
	# ikkunan jälkeen tulevan nuotin harhalyönniksi (V-300). Oikean pelaajan ikkuna ei muutu.
	var lead := minf(get_process_delta_time() * 0.5, W_OK) / BEAT
	for i in range(_first_pending, _notes.size()):
		var n: Dictionary = _notes[i]
		var d := float(n.b) - b  # sama erotus kuin press():n ikkunatarkistuksessa
		if d > lead:
			break
		if int(n.st) == 0 and -d <= W_OK / BEAT:  # ruudun nykäyksessä ohi mennyttä ei lyödä harhaan
			press("left" if n.k == "l" else "right" if n.k == "r" else "interact")
	if _armed and _halt_beat < 0 and floori(b) + 2 >= roundi((_s_stop - S0) / STEP):
		press("interact")


func tarkkuus() -> float:
	return clampf((_summa - 0.3 * _harha) / maxf(1.0, float(_arvioitu)), 0.0, 1.0)


func seis_osuus() -> float:
	if _seis_auto or _halt_beat < 0:
		return 0.0
	var e := absf(_seis_m)
	return 1.0 if e <= 1.0 else 0.5 if e <= 2.5 else 0.0


func pisteet() -> int:
	return roundi(100.0 * (0.7 * tarkkuus() + 0.15 * _merkit / 2.0 + 0.15 * seis_osuus()))


func grade() -> String:
	var p := pisteet()
	return "Kiitettävä" if p >= 85 else "Hyvä" if p >= 65 else "Tyydyttävä" if p >= 45 else "Välttävä"


func result() -> Dictionary:
	return {"quit": false, "pisteet": pisteet(), "arvosana": grade(), "tarkkuus": tarkkuus(), "osumat": _osumat, "tarkat": _tarkat, "ohi": _ohi,
		"harha": _harha, "nuotit": _arvioitu, "merkit": _merkit, "seis_m": _seis_m, "end_pos": (_me.node as Node3D).position}


func _end(q: bool) -> void:
	if _done:
		return
	_done = true
	var r := result()
	r.quit = q
	finished.emit(r)
	queue_free()


func quit() -> void:
	_end(true)


# --- Asettelu ---------------------------------------------------------------------------------------------------------

func _place_all() -> void:
	var b := beat()
	var sm := major_s()
	var moving := _phase == "marssi" and b >= 0.0
	var bad := clampf((0.5 - _tahti) / 0.5, 0.0, 1.0)
	var face := 0.0
	if _phase == "seis" or _phase == "loppu":
		face = clampf((_t - _halt_t - 0.6) / 0.5, 0.0, 1.0)  # käännös patsaaseen päin
	var bf := fposmod(b, 1.0)
	for m: Dictionary in _members:
		var ch: Node3D = m.node
		var sd: float = m.seed
		var s := sm + float(m.row) + bad * 0.35 * sin(_t * 1.1 + sd * 3.0)
		var lat := float(m.col) + bad * 0.3 * sin(_t * 0.8 + sd * 5.0)
		ch.position = frame_point(s, lat)
		var t := _tan(s)
		var yaw := _yaw(t)
		if face > 0.0:
			var p2 := Vector2(ch.position.x, ch.position.z)
			yaw = lerp_angle(yaw, atan2(-(STATUE.x - p2.x), -(STATUE.y - p2.y)), face)
		ch.rotation.y = yaw
		var want := "Walk_Formal" if moving else "Idle"
		if ch.current() != want:
			ch.play(want, 0.2, _anim_speed * (1.0 + bad * 0.08 * sin(sd * 9.0)) if moving else 1.0)
		match String(m.instr):
			"pasuuna":
				var ext := (0.11 + 0.1 * sin(_t * 2.1 + sd)) if moving else 0.03
				(m.slide as Node3D).position.z = -ext
				_arm(ch, true, Vector3(0.0, 1.55, -0.43 - ext), 0.35)
			"bassorumpu":
				var hit := maxf(0.0, 1.0 - bf / 0.3) if (moving or b < 0.0 and _phase == "marssi") else 0.0
				var hand := Vector3(0.4, 1.2, -0.42).lerp(Vector3(0.36, 1.13, -0.45), hit)
				var tip := Vector3(0.36, 1.22, -0.6).lerp(Vector3(0.2, 1.1, -0.45), hit)
				_arm(ch, true, hand, 0.45)
				_span(m.mallet, hand, hand + (tip - hand).normalized() * 0.3)
				(m.mallet_head as Node3D).position = hand + (tip - hand).normalized() * 0.31
			"rumpu":
				var dn: Node3D = m.drum
				var head: Vector3 = dn.transform * Vector3(0, 0.075, 0)
				for right: bool in [false, true]:
					var sgn := 1.0 if right else -1.0
					var age := _hit_r if right else _hit_l
					var hitp := maxf(0.0, 1.0 - age / 0.12)
					var hand := Vector3(sgn * 0.24 - 0.04, 1.16 - 0.04 * hitp, -0.16)
					var tip := head + Vector3(sgn * 0.05, 0.1 * (1.0 - hitp), 0.0)
					_arm(ch, right, hand, 0.35)
					var dir := (tip - hand).normalized()
					_span(m.stick_r if right else m.stick_l, hand - dir * 0.06, hand + dir * 0.32)
			"sauva":
				var up := _mace_up if moving else (1.0 if _phase == "alku" or b < 0.0 else 0.0)
				var hand := Vector3(0.24, 1.22 + 0.05 * sin(bf * TAU), -0.3).lerp(Vector3(0.26, 1.92, -0.12), up)
				var dir := Vector3(-0.25, 1.0, -0.2).normalized().lerp(Vector3.UP, up).normalized()
				_arm(ch, true, hand, 0.4)
				_span(m.mace, hand - dir * 0.35, hand + dir * 0.9)
				(m.mace_ball as Node3D).position = hand + dir * 0.95
	# Yleisö taputtaa lähellä, kun tahti pitää.
	var mid := sm - 4.0
	for c: Dictionary in _crowd:
		var ch: Node3D = c.node
		var near := absf(float(c.s) - mid) < 16.0 and _tahti > 0.55 and (moving or _phase == "seis")
		if near:
			Riemu.taputus(ch, absf(sin(PI * fposmod(b + float(c.ph), 1.0))) if _phase == "marssi" else absf(sin(_t * 9.0 + float(c.ph) * 40.0)))
			c.clap = true
		elif bool(c.clap):
			if _phase != "loppu":  # lopussa kädet ovat riemulla (_yleiso_juhlii)
				Riemu.taputus_pois(ch)
			c.clap = false


## Marssin loppu: torin väki arvosanan mukaan.
func _yleiso_juhlii() -> void:
	var lahella := _crowd.filter(func(c: Dictionary) -> bool: return absf(float(c.s) - major_s()) < 24.0)
	for c: Dictionary in lahella:
		Riemu.taputus_pois(c.node)
	Riemu.juhli(self, lahella.map(func(c: Dictionary) -> Node3D: return c.node), {"Kiitettävä": 3, "Hyvä": 2}.get(grade(), 1), 4.5)


## Loppukameran paikka (matka rivin keskeltä, sivuetäisyys), josta katsoen yksikään runko ei ole rivin edessä.
func _vapaa_kulma(mid: float) -> Vector2:
	var metsa := K.get_node_or_null("KajaaninPuut")
	if metsa == null:
		return Vector2(0, 9)
	var rungot: PackedVector4Array = metsa.trunks_near(to_global(frame_point(mid, 4.0)), 22.0, 2.0)
	var paras := Vector2(0, 9)
	var paras_h := INF
	for ds: float in [0.0, 1.5, -1.5, 3.0, -3.0, 4.5, -4.5, 6.0, -6.0]:
		for lat: float in [9.0, 8.0, 10.0, 7.0, 11.0]:
			var silma := to_global(frame_point(mid + ds, lat))
			var haitta := absf(ds) * 0.12 + absf(lat - 9.0) * 0.15
			for r in rungot:
				var p := Vector2(r.x, r.z)
				var s := Vector2(silma.x, silma.z)
				if p.distance_to(s) < 1.6:  # oksat kameran edessä
					haitta += 4.0
				for sivu: float in [-5.0, -2.5, 0.0, 2.5, 5.0]:  # näkösäteet rivin eri kohtiin
					var m := to_global(frame_point(mid + sivu, 0.0))
					if Geometry2D.get_closest_point_to_segment(p, s, Vector2(m.x, m.z)).distance_to(p) < 0.35:
						haitta += 2.0 - absf(sivu) * 0.2
			if haitta < paras_h:
				paras_h = haitta
				paras = Vector2(ds, lat)
	return paras


func _place_cam(k: float) -> void:
	if _cam_fix.size() == 2:
		_cam.look_at_from_position(to_global(_cam_fix[0]), to_global(_cam_fix[1]))
		return
	var sp := major_s() + float(_me.row)
	if _phase == "seis" or _phase == "loppu":
		# Pysähdyksen jälkeen kamera kiertää torin puolelle: osasto edessä ja Brahen patsas sen takana.
		var mid := major_s() - 3.9
		var k2 := 1.0 - exp(-2.2 * get_process_delta_time()) if k < 1.0 else 1.0
		if _loppu_cam.x == INF:
			_loppu_cam = _vapaa_kulma(mid)
		_cam_pos = _cam_pos.lerp(frame_point(mid + _loppu_cam.x, _loppu_cam.y, 3.1), k2)
		_cam_tgt = _cam_tgt.lerp(frame_point(mid, -4.0, 1.4), k2)
		_cam.look_at_from_position(to_global(_cam_pos), to_global(_cam_tgt))
		return
	# Rumpali ruudun alaosassa rumpuradan yläpuolella (n. 150 px), soittokunta ja katu sen yllä.
	# Torin laidan väylällä puiden alla kamera on matalammalla ja lähempänä (latvukset roikkuvat neljään metriin).
	var park := smoothstep(_s_k2 - 2.0, _s_k2 + 10.0, sp)
	var pos := frame_point(sp - lerpf(6.5, 5.6, park), 0.0, lerpf(4.3, 3.3, park))
	var tgt := frame_point(sp + 4.0, 0.0, 1.0)
	_cam_pos = pos if k >= 1.0 else _cam_pos.lerp(pos, k)
	_cam_tgt = tgt if k >= 1.0 else _cam_tgt.lerp(tgt, k)
	_cam.look_at_from_position(to_global(_cam_pos), to_global(_cam_tgt))


func _update_keys() -> void:
	if not _hud_c.visible:
		_keys.set_text("")
		return
	if _phase == "loppu":
		_keys.set_text("%s jatka" % Settings.cap("interact"))
		return
	_keys.set_text("%s rumpukapulat   %s %s   %s lopeta" % [Settings.pair("left", "right"), Settings.cap("interact"),
		"pysäytä" if _armed else "merkkilyönti", Settings.cap("mount")])


# --- Käyttöliittymä ---------------------------------------------------------------------------------------------------

func _font() -> Font:
	return ThemeDB.fallback_font


func _text(s: String, pos: Vector2, size: int, col: Color, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_hud_c.draw_string(_font(), pos, s, align, w, size, col)


func _panel(r: Rect2, col := Color(0.06, 0.07, 0.09, 0.86), radius := 10, border := Color(1, 1, 1, 0.16)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(2)
	_hud_c.draw_style_box(sb, r)


func _section() -> String:
	var nm: String = K.street_name(K.to_global(frame_point(major_s())))
	return nm if nm == "Kauppakatu" or nm == "Lönnrotinkatu" else "Kauppatori"


## Nuotin pää: rummun kalvo ylhäältä (vanne, kalvo, kiilto).
func _note(c: Vector2, col: Color, r := 13.0) -> void:
	_hud_c.draw_circle(c + Vector2(0, 2), r + 1.0, Color(0, 0, 0, 0.35))
	_hud_c.draw_circle(c, r, col.darkened(0.35))
	_hud_c.draw_circle(c, r - 3.0, col)
	_hud_c.draw_circle(c + Vector2(-3, -3), r * 0.3, col.lightened(0.45))


func _draw_hud() -> void:
	var sz := _hud_c.size
	var cream := Color(0.95, 0.94, 0.88)
	var b := beat()
	# Tila: paikka, tahti ja osumat.
	var sr := Rect2(14, 12, 330, 92)
	_panel(sr)
	_text("SOTILASSOITTOKUNTA · %s" % _section(), sr.position + Vector2(12, 24), 16, Color(1, 0.9, 0.6))
	_text("Tahti", sr.position + Vector2(12, 50), 15, cream)
	var tr := Rect2(sr.position + Vector2(64, 38), Vector2(250, 14))
	_hud_c.draw_rect(tr, Color(0.2, 0.2, 0.22))
	_hud_c.draw_rect(Rect2(tr.position, Vector2(tr.size.x * _tahti, tr.size.y)), Color(0.9, 0.3, 0.25).lerp(Color(0.4, 0.85, 0.45), _tahti))
	_hud_c.draw_line(Vector2(tr.position.x + tr.size.x * 0.55, tr.position.y - 2), Vector2(tr.position.x + tr.size.x * 0.55, tr.end.y + 2), cream, 1.5)
	_text("Osumat %d/%d   harhalyönnit %d   merkit %d/2" % [_osumat, _arvioitu, _harha, _merkit], sr.position + Vector2(12, 78), 14, cream)
	# Pelaajan merkki: pieni kolmio oman rumpalin pään päällä.
	if (_phase == "marssi" or _phase == "alku") and _cam_fix.is_empty():
		var hp := _cam.unproject_position((_me.node as Node3D).global_position + Vector3(0, 2.0, 0))
		_hud_c.draw_colored_polygon(PackedVector2Array([hp + Vector2(-9, -16), hp + Vector2(9, -16), hp + Vector2(0, -2)]), Color(1.0, 0.85, 0.3))
		if _t < INTRO_S + (COUNT_IN + 6) * BEAT:
			_text("SINÄ", hp + Vector2(-40, -22), 15, Color(1.0, 0.9, 0.6), 80, HORIZONTAL_ALIGNMENT_CENTER)
	# Reitin eteneminen.
	var pr := Rect2(sz.x - 300, 16, 284, 10)
	_hud_c.draw_rect(pr, Color(0.1, 0.1, 0.12, 0.8))
	var f := clampf((major_s() - S0) / (_s_stop - S0), 0.0, 1.0)
	_hud_c.draw_rect(Rect2(pr.position, Vector2(pr.size.x * f, pr.size.y)), Color(1.0, 0.85, 0.4))
	for sk: float in [_s_k1, _s_k2]:
		var x := pr.position.x + pr.size.x * (sk - S0) / (_s_stop - S0)
		_hud_c.draw_line(Vector2(x, pr.position.y - 3), Vector2(x, pr.end.y + 3), cream, 2.0)
	_text("kulma", Vector2(pr.position.x + pr.size.x * (_s_k1 - S0) / (_s_stop - S0) - 20, pr.end.y + 18), 12, cream)
	_text("patsas", Vector2(pr.end.x - 36, pr.end.y + 18), 12, cream)
	if _narr_t > 0.0 and _narr != "" and _phase != "loppu":
		var nw := minf(sz.x - 60.0, _font().get_string_size(_narr, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 44.0)
		var nr := Rect2((sz.x - nw) * 0.5, 112, nw, 40)
		_panel(nr, Color(0.06, 0.07, 0.09, 0.9), 8, Color(1.0, 0.9, 0.6))
		_text(_narr, nr.position + Vector2(0, 27), 19, cream, nw, HORIZONTAL_ALIGNMENT_CENTER)
	if _phase == "marssi":
		# Rumpurata: osumaviiva vasemmalla, nuotit tulevat oikealta.
		var hw := Rect2(sz.x * 0.5 - 390.0, sz.y - 172.0, 780.0, 104.0)
		_panel(hw, Color(0.05, 0.06, 0.08, 0.9), 12)
		var hx := hw.position.x + 150.0
		var pps := 235.0
		var yl := hw.position.y + 34.0
		var yr := hw.position.y + 74.0
		for y: float in [yl, yr]:
			_hud_c.draw_line(Vector2(hw.position.x + 60, y), Vector2(hw.end.x - 10, y), Color(1, 1, 1, 0.14), 2.0)
		# Iskuviivat (tahdin alku vahvempi).
		var b0 := ceili(b - 0.4)
		for bi in range(b0, b0 + 7):
			var x := hx + (bi - b) * BEAT * pps
			if x > hx - 40.0 and x < hw.end.x - 8.0 and bi >= 0:
				_hud_c.draw_line(Vector2(x, hw.position.y + 12), Vector2(x, hw.end.y - 10), Color(1, 1, 1, 0.3 if bi % 4 == 0 else 0.1), 2.0 if bi % 4 == 0 else 1.0)
		_hud_c.draw_line(Vector2(hx, hw.position.y + 8), Vector2(hx, hw.end.y - 8), Color(1, 1, 1, 0.9), 3.0)
		var pulse := maxf(0.0, 1.0 - fposmod(b, 1.0) * 3.0) if b >= 0.0 else 0.0
		for y: float in [yl, yr]:
			_hud_c.draw_arc(Vector2(hx, y), 15.0 + pulse * 3.0, 0.0, TAU, 24, Color(1, 1, 1, 0.75), 2.0)
		_text(Settings.cap("left"), Vector2(hw.position.x + 12, yl + 6), 16, Color(1.0, 0.7, 0.4))
		_text(Settings.cap("right"), Vector2(hw.position.x + 12, yr + 6), 16, Color(0.55, 0.8, 1.0))
		for i in range(maxi(0, _first_pending - 6), _notes.size()):
			var n: Dictionary = _notes[i]
			var x := hx + (float(n.b) - b) * BEAT * pps
			if x > hw.end.x - 14.0:
				break
			if x < hw.position.x + 66.0 or int(n.st) == 1:
				continue
			if _halt_beat >= 0 and float(n.b) >= float(_halt_beat):
				break
			var fade := 0.35 if int(n.st) == 2 else 1.0
			match String(n.k):
				"l":
					_note(Vector2(x, yl), Color(1.0, 0.6, 0.25, fade))
				"r":
					_note(Vector2(x, yr), Color(0.4, 0.7, 1.0, fade))
				"x":
					var xr := Rect2(x - 13, yl - 15, 26, yr - yl + 30)
					_panel(xr, Color(1.0, 0.85, 0.3, fade), 12, Color(0.4, 0.3, 0.05))
					_text("MERKKI %s" % Settings.cap("interact"), Vector2(x - 60, hw.position.y - 6), 14, Color(1.0, 0.88, 0.4), 120, HORIZONTAL_ALIGNMENT_CENTER)
		if _fb_t > 0.0:
			_text(_fb, Vector2(hx - 70, hw.position.y - 10), 18, _fb_col, 140, HORIZONTAL_ALIGNMENT_CENTER)
		if b < 0.0 and _t >= INTRO_S:
			_text(str(COUNT_IN + floori(b) + 1), Vector2(0, sz.y * 0.42), 72, Color(1, 0.9, 0.6), sz.x, HORIZONTAL_ALIGNMENT_CENTER)
		if _armed and _halt_beat < 0:
			var d := _s_stop - major_s()
			var dr := Rect2(sz.x * 0.5 - 170.0, hw.position.y - 62.0, 340.0, 40.0)
			_panel(dr, Color(0.25, 0.18, 0.04, 0.94), 8, Color(1.0, 0.85, 0.3))
			_text("PYSÄYTÄ %s · viivaan %.1f m" % [Settings.cap("interact"), d] if d >= 0.0 else "PYSÄYTÄ %s · viivan ohi %.1f m" % [Settings.cap("interact"), -d],
				dr.position + Vector2(0, 27), 18, Color(1.0, 0.92, 0.6), dr.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if _phase == "loppu":
		var cw := 640.0
		var er := Rect2((sz.x - cw) * 0.5, sz.y - 230.0 - 66.0, cw, 230.0)  # nurmen päällä: rivi ja yleisö näkyvät
		_panel(er, Color(0.05, 0.06, 0.08, 0.94))
		_text("MARSSI TORILLE: %s" % grade().to_upper(), er.position + Vector2(0, 42), 24, Color(1, 0.9, 0.6), cw, HORIZONTAL_ALIGNMENT_CENTER)
		var seis := "tamburimajuri pysäytti (ohi viivan)" if _seis_auto else "%.1f m viivasta" % absf(_seis_m)
		var rows: Array[String] = ["Lyönnit: osumia %d/%d, joista tarkkoja %d, harhalyöntejä %d" % [_osumat, _arvioitu, _tarkat, _harha],
			"Merkkilyönnit kulmissa %d/2 · pysäytys: %s" % [_merkit, seis], "Pisteet %d / 100" % pisteet(), "",
			"Kapellimestari: \"Torikahvit ja munkki on soittokunnan piikkiin.\""]
		for i in rows.size():
			_text(rows[i], er.position + Vector2(0, 84 + i * 30.0), 17, Color(0.9, 0.9, 0.9) if i < 3 else Color(0.75, 0.85, 1.0), cw, HORIZONTAL_ALIGNMENT_CENTER)


# --- Testi ------------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	return {"t": _t, "phase": _phase, "beat": beat(), "s": major_s(), "tahti": _tahti, "osumat": _osumat, "tarkat": _tarkat, "ohi": _ohi, "harha": _harha,
		"nuotit": _arvioitu, "merkit": _merkit, "armed": _armed, "halt": _halt_beat, "seis_m": _seis_m, "mace": _mace_up, "section": _section(),
		"clap": _crowd.filter(func(c: Dictionary) -> bool: return bool(c.clap)).size()}


func route() -> Dictionary:
	return {"len": _len, "k1": _s_k1, "k2": _s_k2, "stop": _s_stop, "b_k1": _b_k1, "b_k2": _b_k2, "notes": _notes.size(), "crowd": _crowd.size()}


## Seuraava lyömätön nuotti (tai tyhjä).
func next_note() -> Dictionary:
	for i in range(_first_pending, _notes.size()):
		if int(_notes[i].st) == 0:
			return _notes[i]
	return {}


func me() -> Node3D:
	return _me.node


## Testi: lopputaulun kuittaus.
func press_end() -> void:
	if _phase == "loppu":
		_end(false)


func major() -> Node3D:
	return _major.node


func members() -> Array:
	return _members


func crowd() -> Array:
	return _crowd


func cam() -> Camera3D:
	return _cam


func set_hud(v: bool) -> void:
	_hud_c.visible = v


func set_cam(pos := Vector3.ZERO, target := Vector3.ZERO) -> void:
	_cam_fix.clear()
	if pos != target:
		_cam_fix.append(pos)
		_cam_fix.append(target)


func set_tahti(v: float) -> void:
	_tahti = v


func skip_to_beat(b: float) -> void:
	_t = INTRO_S + (b + COUNT_IN) * BEAT
	_seq8 = floori(b * 2.0)
	while _first_pending < _notes.size() and float(_notes[_first_pending].b) < b - 0.01:
		_notes[_first_pending].st = 3  # ohitettu testissä: ei arvioida
		_first_pending += 1


func px(n: Node3D) -> float:
	return _cam.unproject_position(n.global_position).distance_to(_cam.unproject_position(n.global_position + Vector3(0, 1.75, 0)))


func screen_points() -> Dictionary:
	var out := {"rumpali": _cam.unproject_position((_me.node as Node3D).global_position + Vector3(0, 1.0, 0)),
		"majuri": _cam.unproject_position((_major.node as Node3D).global_position + Vector3(0, 1.0, 0))}
	for m: Dictionary in _members:
		if float(m.row) == ROWS[0] and float(m.col) != 0.0:
			out["eturivi_%s" % ("v" if float(m.col) < 0.0 else "o")] = _cam.unproject_position((m.node as Node3D).global_position + Vector3(0, 1.0, 0))
	return out
