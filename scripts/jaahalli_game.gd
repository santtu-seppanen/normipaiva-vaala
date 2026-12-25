extends Node3D
## Jäänhoitaja Kajaanin jäähallissa (#109 idea 1): Hokin kotiottelun erätauolla pelaaja ajaa jäänhoitokoneen
## kentälle ja hoitaa jään. Oma 3D-lavastus (CLAUDE.md malli 2): kenttä 60 x 30 m (kulmien säde 8,5 m), laidat
## mainoksineen, päätyjen lasit, katsomo -Z-puolella (istuvat katsojat ja Hokin kannattajat banderolleineen),
## vaihtopenkit +Z-puolella, kattoristikot valoineen ja tulostaulu. Kone lähtee +X-päädyn portista ja palaa sinne.
##
## Peli: kaasu ja jarru (forward / back), ohjaus (left / right). Koneen takana oleva hoitolaite (leveys COND_W) tekee
## alleen jäävästä jäästä märän, kiiltävän uuden pinnan (_cov). Laitaan ajaminen kolahtaa ja pysäyttää. Pelaajien
## unohtamat kiekot: hoitolaitteen alle jäänyt kiekko kolahtaa ja jättää raidan; hitaasti kiekon vieressä E heittää
## sen katsomoon. Jäähallin sumu (lämmin ilma kylmän jään päällä) ajelehtii kentän yllä ja peittää jään.
## Erätauko on tiivistetty PAUSE_S sekuntiin; loppu, kun kone ajaa takaisin portista tai aika loppuu (pelaajat
## tulevat jäälle). finished(cover, quit, info): cover = hoidettu osuus kentästä 0–1, info {"bumps", "hits", "tossed",
## "late"}.
##
## Akselit: kenttä x = pituus (portti +X), z = leveys (katsomo -Z). Kone: paikallinen -Z = eteenpäin, kulma _yaw
## (eteenpäin-vektori _fwd()). Esikuva: Kajaanin jäähalli (1989, Kuntokatu 13, 2 372 paikkaa, Hokki 1968);
## sisäkuvaa ei löytynyt, joten halli on 80-luvun suomalaisen jäähallin yleiskuva (V-rivi docs/avoimet-viat.md).

signal finished(cover: float, quit: bool, info: Dictionary)

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Riemu := preload("res://scripts/riemu.gd")

const HX := 30.0  # kentän puolipituus (m)
const HZ := 15.0  # kentän puolileveys
const CR := 8.5  # kulmien säde
const RES := 8  # jääruutuja metrillä
const NX := 480  # 2 * HX * RES
const NZ := 240  # 2 * HZ * RES
const COND_W := 2.3  # hoitolaitteen leveys (oikea kone n. 2,1–2,4 m)
const MACH_L := 4.4
const MAX_V := 6.0  # pelinopeus (oikea kone n. 4 m/s; erätauko on tiivistetty)
const TURN_R := 4.8  # pienin kääntösäde
const PAUSE_S := 190.0  # erätauko pelisekunteina (17 min); hyvä ajo n. 150 s (testin Python-malli)
const PAUSE_MIN := 17.0
const GATE_Z := 2.2  # portin puoliaukko
const BOARD_H := 1.07
const CAM_SEURANTA := 2.5  # 1/s: kuinka nopeasti kamera kääntyy koneen perään
const STAND_Z := -17.2  # katsomon etureuna
const LAMPPU_Y := 9.86  # kentän kattovalaisimien alapinta (rivit z -9, 0 ja 9)
const STEP := 0.05  # fysiikan aliaskel (hitaalla koneella ruutu voi kestää sekunnin)
const FRESH := Color(0.66, 0.76, 0.86)  # märkä uusi jää: tumma, sinertävä, kiiltävä
const SCRAPED := Color(0.93, 0.94, 0.95)  # luistinten raapima jää: himmeä valkoinen
const KAUKO := {"kuka": "kauko", "shirt": Color(0.2, 0.3, 0.55), "pants": Color(0.18, 0.2, 0.28), "shoes": Color(0.1, 0.08, 0.07), "shoe": "nauhakenka",
	"hair": "Hair_Buzzed", "hair_color": Color(0.55, 0.5, 0.45), "height": 1.74, "belly": 0.6}

var drunk := 0.0
var pucks_n := 5
var seed_i := 0  # kiekkojen ja sumun satunnaisuus (testi asettaa)
var bot := false  # testi: ei näppäimistöä, _drive_step kutsutaan testistä

var _cov := PackedByteArray()  # 1 = hoidettu
var _inside := PackedByteArray()  # 1 = kentän sisällä
var _n_inside := 0
var _n_fresh := 0
var _pix := PackedByteArray()  # RGB8 NX * NZ
var _scr := PackedByteArray()  # raavitun jään väri ruuduittain (merkinnät ja naarmut)
var _fre := PackedByteArray()  # uuden jään väri ruuduittain
var _img: Image
var _tex: ImageTexture
var _dirty := false
var _tex_t := 0.0

var _mach: Node3D
var _driver: Node3D
var _beacon: MeshInstance3D
var _pos := Vector2(HX + 3.6, 0.0)
var _yaw := PI / 2.0  # eteenpäin -X (kentälle päin)
var _v := 0.0
var _steer := 0.0
var _prev_l := Vector2.ZERO
var _prev_r := Vector2.ZERO
var _have_prev := false
var _stall := 0.0
var _bumps := 0
var _hits := 0
var _tossed := 0
var _bump_cd := 0.0

var _pucks: Array = []  # [{node, p: Vector2, alive, fly: t, from, to}]
var _mist: Array = []  # [node, keskipiste Vector2, nopeus Vector2, säde]
var _fans: Array = []
var _katsomo: Array = []  # istuvat katsojat
var _kids: Array = []  # katsojat, joille kiekko lentää (Vector3)
var _clock_lbls: Array = []

var _cam: Camera3D
var _prev_cam: Camera3D
var _cam_d := 9.0
var _cam_h := 6.5
var _cam_yaw := PI / 2.0
var _cam_y := 6.5  # kameran korkeus liukuu: tulostaulun väistö ei saa hypäyttää kuvaa
var _cam_vy := 0.0  # liu'un nopeus (m/s): pehmeä lähtö ja pysähdys
var _shake := 0.0

var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _map: TextureRect
var _t := 0.0
var _phase := "ajo"  # ajo, loppu
var _left_garage := false
var _say := ""
var _say_t := 0.0
var _chant_t := 6.0
var _late := false
var _ended := false


func _ready() -> void:
	add_to_group("esc_lopettaa")
	seed(seed_i if seed_i != 0 else int(Time.get_ticks_usec()))
	_build_ice()
	_build_hall()
	_build_boards()
	_build_stands()
	_build_benches()
	_build_scoreboard()
	_build_machine()
	_build_pucks()
	_build_mist()
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_cam.far = 400.0
	add_child(_cam)
	_cam.current = true
	_place_machine()
	_frame_cam()
	_cam_yaw = _yaw
	_aim_cam(1.0)
	_build_hud()
	_say = "Jäänhoitaja Kauko: \"Erätauko on %d minuuttia. Kehä laitoja pitkin ja sitten sisemmät kierrokset. Raitaa ei saa jäädä, eikä laitaan.\"" % int(PAUSE_MIN)
	_say_t = 6.0
	Sfx.play("horn", -8.0, 0.8)
	_engine = Sfx.loop_on(_mach, "jaakone", -6.0)


var _engine: AudioStreamPlayer3D


# --- Jää -----------------------------------------------------------------------------------------------------------

func _cell_xz(i: int, j: int) -> Vector2:
	return Vector2(-HX + (i + 0.5) / RES, -HZ + (j + 0.5) / RES)


## Kentän sisällä (pyöristetty suorakaide), inset = varmuusväli reunasta.
static func inside_rink(p: Vector2, inset := 0.0) -> bool:
	var qx := absf(p.x) - (HX - CR)
	var qz := absf(p.y) - (HZ - CR)
	if qx <= 0.0 or qz <= 0.0:
		return absf(p.x) <= HX - inset and absf(p.y) <= HZ - inset
	return Vector2(qx, qz).length() <= CR - inset


## Jään merkinnät (punainen keskiviiva ja maaliviivat, siniset siniviivat, aloitusympyrät ja -pisteet, maalialueet)
## ja luistinten naarmut lasketaan kerran ruuduittain kahteen väritaulukkoon: raavittu ja uusi.
func _build_ice() -> void:
	var n := NX * NZ
	_cov.resize(n)
	_inside.resize(n)
	_pix.resize(n * 3)
	_scr.resize(n * 3)
	_fre.resize(n * 3)
	var scratch := PackedFloat32Array()
	scratch.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Luistinten jäljet: kaarevia vetoja enimmäkseen pituussuuntaan; laidoilla ja maalien edessä enemmän lunta.
	for k in 1400:
		var p := Vector2(rng.randf_range(-HX, HX), rng.randf_range(-HZ, HZ))
		var a := rng.randfn(0.0, 0.6) + (PI if rng.randf() < 0.5 else 0.0)
		var L := rng.randf_range(1.5, 7.0)
		var bend := rng.randf_range(-0.25, 0.25)
		var dark := rng.randf_range(0.06, 0.16)
		var steps := int(L * RES)
		for s in steps:
			a += bend / RES
			p += Vector2(cos(a), sin(a)) / RES
			var i := int((p.x + HX) * RES)
			var j := int((p.y + HZ) * RES)
			if i >= 0 and i < NX and j >= 0 and j < NZ:
				scratch[j * NX + i] = minf(scratch[j * NX + i] + dark, 0.35)
	for j in NZ:
		for i in NX:
			var q := j * NX + i
			var p := _cell_xz(i, j)
			var ins := inside_rink(p)
			_inside[q] = 1 if ins else 0
			if ins:
				_n_inside += 1
			var mark := _marking(p)
			var sc: Color
			var fr: Color
			if not ins:
				sc = Color(0.32, 0.32, 0.33)
				fr = sc
			else:
				var snow := clampf(1.0 - (minf(HX - absf(p.x), HZ - absf(p.y))) / 2.5, 0.0, 1.0) * 0.5
				sc = SCRAPED.darkened(scratch[q]).lerp(Color(0.98, 0.98, 0.99), snow)
				fr = FRESH.lightened(rng.randf_range(0.0, 0.04))
				if mark.a > 0.0:
					sc = sc.lerp(mark, mark.a * 0.5)  # lumi peittää merkinnät osin
					fr = fr.lerp(mark, mark.a)
			_scr[q * 3] = sc.r8
			_scr[q * 3 + 1] = sc.g8
			_scr[q * 3 + 2] = sc.b8
			_fre[q * 3] = fr.r8
			_fre[q * 3 + 1] = fr.g8
			_fre[q * 3 + 2] = fr.b8
	_pix = _scr.duplicate()
	_img = Image.create_from_data(NX, NZ, false, Image.FORMAT_RGB8, _pix)
	_tex = ImageTexture.create_from_image(_img)
	var ice := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(HX * 2.0, HZ * 2.0)
	ice.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex
	m.roughness = 0.12
	m.metallic_specular = 0.9
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	ice.material_override = m
	add_child(ice)


## Merkinnän väri kohdassa p (a = 0: ei merkintää). Mitat 60 m:n kentältä: maaliviiva 4 m päädystä, siniviivat 8,8 m
## keskeltä, aloitusympyrät r 4,5 m (päätyalueilla 6 m maaliviivasta, 7 m sivuun).
func _marking(p: Vector2) -> Color:
	var red := Color(0.8, 0.12, 0.12, 1.0)
	var blue := Color(0.12, 0.25, 0.7, 1.0)
	var ax := absf(p.x)
	var az := absf(p.y)
	if absf(ax - 8.8) < 0.15:
		return blue
	if ax < 0.15:
		return red
	if absf(ax - (HX - 4.0)) < 0.05 and inside_rink(p, 0.05):
		return red
	# Maalialue: puoliympyrä maaliviivan edessä, vaaleansininen ja punainen reuna.
	var gc := Vector2(signf(p.x) * (HX - 4.0), 0.0)
	var dg := p.distance_to(gc)
	if ax < HX - 4.0 and dg < 1.83:
		return red if dg > 1.78 else Color(0.55, 0.75, 0.95, 0.8)
	var dc := p.length()
	if absf(dc - 4.5) < 0.05 or dc < 0.15:
		return blue
	for c: Vector2 in [Vector2(HX - 10.0, 7.0), Vector2(8.8 - 1.5, 7.0)]:
		var d := Vector2(ax, az).distance_to(c)
		if d < 0.3:
			return red
		if c.x > 10.0 and absf(d - 4.5) < 0.05:
			return red
	return Color(0, 0, 0, 0)


## Hoitolaitteen kaistale edellisestä paikasta nykyiseen: ruudut hoidetuiksi.
func _paint(l0: Vector2, r0: Vector2, l1: Vector2, r1: Vector2) -> void:
	var move := maxf(l0.distance_to(l1), r0.distance_to(r1))
	var ns := int(ceil(move * RES * 1.4)) + 1
	var nw := int(ceil(COND_W * RES * 1.4)) + 1
	for a in ns + 1:
		var t := float(a) / ns
		var l := l0.lerp(l1, t)
		var r := r0.lerp(r1, t)
		for b in nw + 1:
			var p := l.lerp(r, float(b) / nw)
			var i := int((p.x + HX) * RES)
			var j := int((p.y + HZ) * RES)
			if i < 0 or i >= NX or j < 0 or j >= NZ:
				continue
			var q := j * NX + i
			if _inside[q] == 0 or _cov[q] == 1:
				continue
			_cov[q] = 1
			_n_fresh += 1
			_pix[q * 3] = _fre[q * 3]
			_pix[q * 3 + 1] = _fre[q * 3 + 1]
			_pix[q * 3 + 2] = _fre[q * 3 + 2]
			_dirty = true


## Raidan jättävä kolahdus: ympyrä takaisin raavituksi.
func _scuff(c: Vector2, rad: float) -> void:
	for j in range(maxi(0, int((c.y - rad + HZ) * RES)), mini(NZ, int((c.y + rad + HZ) * RES) + 1)):
		for i in range(maxi(0, int((c.x - rad + HX) * RES)), mini(NX, int((c.x + rad + HX) * RES) + 1)):
			var q := j * NX + i
			if _cov[q] == 1 and _cell_xz(i, j).distance_to(c) < rad:
				_cov[q] = 0
				_n_fresh -= 1
				_pix[q * 3] = _scr[q * 3]
				_pix[q * 3 + 1] = _scr[q * 3 + 1]
				_pix[q * 3 + 2] = _scr[q * 3 + 2]
				_dirty = true


func cover() -> float:
	return float(_n_fresh) / maxf(1.0, float(_n_inside))


func _flush_tex() -> void:
	if not _dirty:
		return
	_dirty = false
	_img.set_data(NX, NZ, false, Image.FORMAT_RGB8, _pix)
	_tex.update(_img)


# --- Halli ---------------------------------------------------------------------------------------------------------

func _build_hall() -> void:
	var concrete := Color(0.5, 0.5, 0.52)
	B.mesh(self, B.boxm(Vector3(92, 0.2, 64)), Vector3(8, -0.11, -3), concrete)
	var wall := Color(0.62, 0.66, 0.7)  # profiilipelti sisäpuolelta
	var top := 12.0
	# Itäpäädyssä konetalli: seinä kauempana, jotta koneen takana oleva kamera mahtuu halliin (HALL_X).
	for w: Array in [[Vector3(92, top, 0.3), Vector3(8, top / 2.0, -35)], [Vector3(92, top, 0.3), Vector3(8, top / 2.0, 29)],
			[Vector3(0.3, top, 64), Vector3(-38, top / 2.0, -3)], [Vector3(0.3, top, 64), Vector3(54, top / 2.0, -3)]]:
		B.mesh(self, B.boxm(w[0]), w[1], wall)
	# Profiilipellin pystyurat seinissä (varjoviivat).
	for k in 44:
		var x := -37.0 + k * 2.1
		B.mesh(self, B.boxm(Vector3(0.08, top, 0.05)), Vector3(x, top / 2.0, 28.82), wall.darkened(0.12))
	B.mesh(self, B.boxm(Vector3(92, 0.3, 64)), Vector3(8, top + 0.15, -3), Color(0.28, 0.29, 0.31))
	# Kattoristikot poikittain 6 m välein: ala- ja yläpaarre, pystysauvat ja vinosauvat.
	var steel := Color(0.36, 0.38, 0.42)
	for k in 14:
		var x := -36.0 + k * 6.5
		B.mesh(self, B.boxm(Vector3(0.18, 0.2, 63)), Vector3(x, top - 1.6, -3), steel)
		B.mesh(self, B.boxm(Vector3(0.18, 0.2, 63)), Vector3(x, top - 0.1, -3), steel)
		for s in 22:
			var z := -34.0 + s * 3.0
			B.mesh(self, B.boxm(Vector3(0.08, 1.5, 0.08)), Vector3(x, top - 0.85, z), steel)
			B.tube(self, Vector3(x, top - 1.6, z), Vector3(x, top - 0.1, z + 1.5), 0.035, steel)
	# Valaisinrivit kentän yllä: kirkkaat kupuvalaisimet ja muutama valo (ei varjoja).
	var lamp := B.unshaded(Color(1.0, 0.97, 0.88))
	for gx in 7:
		for gz in 3:
			var p := Vector3(-24.0 + gx * 8.0, LAMPPU_Y + 0.24, -9.0 + gz * 9.0)
			var shade := B.mesh(self, B.cyl(0.25, 0.5, 0.4, 12), p, Color(0.3, 0.3, 0.32))
			shade.position = p
			var bulb := MeshInstance3D.new()
			bulb.mesh = B.cyl(0.42, 0.42, 0.04, 12)
			bulb.material_override = lamp
			bulb.position = p - Vector3(0, 0.22, 0)
			add_child(bulb)
	for gx in 4:
		for gz in 2:
			var l := OmniLight3D.new()
			l.position = Vector3(-24.0 + gx * 16.0, 9.0, -6.0 + gz * 12.0)
			l.omni_range = 34.0
			l.light_energy = 1.3
			l.light_color = Color(1.0, 0.97, 0.9)
			add_child(l)
	var sl := OmniLight3D.new()  # katsomon valo
	sl.position = Vector3(0, 9.0, -25.0)
	sl.omni_range = 26.0
	sl.light_energy = 0.8
	add_child(sl)
	# Koneen kaista portilta talliin: matala kaiteellinen kuja ja portaali JÄÄNHOITO-kyltteineen (ei kattoa, jotta
	# koneen takana oleva kamera näkee koneen); talli itäseinässä (nostoovi auki).
	B.mesh(self, B.boxm(Vector3(22.0, 0.2, 7.0)), Vector3(HX + 11.0, -0.095, 0), Color(0.42, 0.42, 0.44))  # pinta jään tasossa: kone ja Kauko
	for s: float in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(8.0, 1.1, 0.2)), Vector3(HX + 4.5, 0.55, s * 3.6), Color(0.55, 0.58, 0.6))
		B.mesh(self, B.boxm(Vector3(0.25, 3.4, 0.25)), Vector3(HX + 0.9, 1.7, s * 2.9), Color(0.15, 0.3, 0.65))
	B.mesh(self, B.boxm(Vector3(0.3, 0.3, 6.1)), Vector3(HX + 0.9, 3.5, 0), Color(0.15, 0.3, 0.65))
	var gs := B.sign_plate(self, "JÄÄNHOITO", Color(0.15, 0.25, 0.55), Color(0.97, 0.97, 0.95), 0.4, 70, Color(0.97, 0.97, 0.95), "virallinen", {"laji": Kyltit.EMALI})
	gs.position = Vector3(HX + 0.72, 3.5, 0)
	gs.rotation.y = -PI / 2.0
	B.mesh(self, B.boxm(Vector3(0.3, 5.0, 7.0)), Vector3(53.7, 2.5, 0), Color(0.16, 0.16, 0.18))  # tallin aukko
	# Maalit nostettu pois jäältä portin viereen (erätauolla).
	for s: float in [-1.0, 1.0]:
		_goal(Vector3(HX + 1.4, 0, s * 5.2), s)


func _goal(at: Vector3, side: float) -> void:
	var red := Color(0.82, 0.1, 0.1)
	var g := Node3D.new()
	g.position = at
	g.rotation.y = side * PI / 2.0
	add_child(g)
	for x: float in [-0.915, 0.915]:
		B.tube(g, Vector3(x, 0, 0), Vector3(x, 1.22, 0), 0.03, red)
	B.tube(g, Vector3(-0.915, 1.22, 0), Vector3(0.915, 1.22, 0), 0.03, red)
	B.tube(g, Vector3(-0.915, 0.02, 0), Vector3(-0.6, 0.02, 0.9), 0.02, Color(0.9, 0.9, 0.9))
	B.tube(g, Vector3(0.915, 0.02, 0), Vector3(0.6, 0.02, 0.9), 0.02, Color(0.9, 0.9, 0.9))
	var net := MeshInstance3D.new()
	net.mesh = B.boxm(Vector3(1.8, 1.15, 0.85))
	var nm := StandardMaterial3D.new()
	nm.albedo_color = Color(0.95, 0.95, 0.95, 0.35)
	nm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	net.material_override = nm
	net.position = Vector3(0, 0.6, 0.45)
	g.add_child(net)


## Laidat pyöristetyn suorakaiteen kehällä: valkoinen laita, keltainen potkulista, sininen kaidelista; päädyissä ja
## katsomon edessä lasit. Portin kohdalla aukko. Mainoskyltit pitkien sivujen laitoihin (kenttään päin).
func _build_boards() -> void:
	var pts := _perimeter(0.0)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.85, 0.92, 0.98, 0.14)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	for k in pts.size():
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[(k + 1) % pts.size()]
		var m := (a + b) / 2.0
		if m.x > HX - 0.5 and absf(m.y) < GATE_Z:
			continue
		var L := a.distance_to(b) + 0.02
		var d := (b - a) / maxf(0.001, a.distance_to(b))
		var yaw := atan2(-d.y, d.x)
		var out := Vector2(d.y, -d.x)  # ulospäin (kehä kiertää vastapäivään ylhäältä)
		if out.dot(m) < 0.0:
			out = -out
		var c := m + out * 0.08
		var parts: Array = [[0.2, 0.1, Color(0.95, 0.78, 0.15)], [BOARD_H - 0.2, 0.2 + (BOARD_H - 0.2) / 2.0, Color(0.97, 0.97, 0.96)]]
		for pt: Array in parts:
			var mi := B.mesh(self, B.boxm(Vector3(L, pt[0], 0.16)), Vector3(c.x, pt[1], c.y), pt[2])
			mi.rotation.y = yaw
		var cap := B.mesh(self, B.boxm(Vector3(L, 0.06, 0.26)), Vector3(c.x, BOARD_H + 0.03, c.y), Color(0.15, 0.3, 0.65))
		cap.rotation.y = yaw
		var bench_side := m.y > HZ - 0.3 and absf(m.x) < 14.0
		if not bench_side:
			var gm := MeshInstance3D.new()
			gm.mesh = B.boxm(Vector3(L, 1.8, 0.03))
			gm.material_override = glass
			gm.position = Vector3(c.x, BOARD_H + 0.95, c.y)
			gm.rotation.y = yaw
			add_child(gm)
	# Mainokset (90-luvun Kajaani; Mantan Grilli ja Pitkä Taneli ovat pelin paikkoja).
	var ads := ["KAINUUN SANOMAT", "KAJAANI OY", "MANTAN GRILLI", "HOKKI", "KAJAANIN KAUPUNKI", "PITKÄ TANELI", "KAINUUN SANOMAT", "HOKKI"]
	var cols := [Color(0.1, 0.2, 0.5), Color(0.75, 0.1, 0.1), Color(0.95, 0.8, 0.1), Color(0.1, 0.1, 0.1)]
	for k in ads.size():
		var side := -1.0 if k % 2 == 0 else 1.0
		var x := -18.0 + floorf(k / 2.0) * 12.0
		var fg := Color(0.98, 0.98, 0.96) if k % 4 != 2 else Color(0.15, 0.1, 0.05)
		var plate := B.sign_plate(self, ads[k], cols[k % 4], fg, 0.5, 64, Color(0.97, 0.97, 0.96), "lihava", {"ruuvit": 0.0})
		plate.position = Vector3(x, 0.62, side * (HZ - 0.02))
		plate.rotation.y = 0.0 if side < 0.0 else PI


## Kentän kehä vastapäivään (pyöristetyt kulmat), inset sisäänpäin.
func _perimeter(inset: float) -> Array:
	var out: Array = []
	var r := CR - inset
	var cx := HX - CR
	var cz := HZ - CR
	for q: Array in [[Vector2(cx, cz), 0.0], [Vector2(-cx, cz), PI / 2.0], [Vector2(-cx, -cz), PI], [Vector2(cx, -cz), PI * 1.5]]:
		var c: Vector2 = q[0]
		for s in 13:
			var a: float = q[1] + s * (PI / 2.0) / 12.0
			out.append(c + Vector2(cos(a), sin(a)) * r)
	# Pitkät suorat osat pilkotaan 2 m paloiksi (portin aukko ja lasit).
	var dense: Array = []
	for k in out.size():
		var a: Vector2 = out[k]
		var b: Vector2 = out[(k + 1) % out.size()]
		var n := maxi(1, int(a.distance_to(b) / 2.0))
		for s in n:
			dense.append(a.lerp(b, float(s) / n))
	return dense


## Katsomo -Z-puolella: 9 porrasta (0,8 m syvä, 0,42 m nousu), puupenkit, kaide, portaat ja katsojat. Hokin
## kannattajat seisovat itäkulmassa banderollin takana.
func _build_stands() -> void:
	var rows := 9
	var conc := Color(0.6, 0.6, 0.6)
	var wood := Color(0.62, 0.45, 0.28)
	for r in rows:
		var y := 1.3 + r * 0.42
		var z := STAND_Z - r * 0.8
		B.mesh(self, B.boxm(Vector3(56, y, 0.8)), Vector3(0, y / 2.0, z - 0.4), conc.darkened(0.04 * (r % 2)))
		for s: float in [-1.0, 1.0]:
			for k in 2:
				var x0 := s * (4.0 + k * 13.0)
				B.mesh(self, B.boxm(Vector3(10.5, 0.06, 0.32)), Vector3(x0 + s * 5.5, y + 0.42, z - 0.5), wood)
				for leg: float in [-4.5, 0.0, 4.5]:
					B.mesh(self, B.boxm(Vector3(0.06, 0.42, 0.06)), Vector3(x0 + s * 5.5 + leg, y + 0.21, z - 0.5), Color(0.25, 0.25, 0.27))
	B.mesh(self, B.boxm(Vector3(56, 0.06, 0.06)), Vector3(0, 2.3, STAND_Z + 0.05), Color(0.15, 0.3, 0.65))  # kaide
	for k in 28:
		B.mesh(self, B.boxm(Vector3(0.04, 1.0, 0.04)), Vector3(-27.0 + k * 2.0, 1.8, STAND_Z + 0.05), Color(0.2, 0.2, 0.22))
	var top := 1.3 + rows * 0.42
	B.mesh(self, B.boxm(Vector3(56, 3.0, 0.3)), Vector3(0, top + 1.5, STAND_Z - rows * 0.8 - 0.2), Color(0.5, 0.55, 0.62))
	# Katsojat (Looks-hahmot) istumassa penkeillä kasvot kentälle (+Z).
	var shirts := [Color(0.7, 0.15, 0.15), Color(0.2, 0.3, 0.6), Color(0.85, 0.85, 0.8), Color(0.25, 0.45, 0.3), Color(0.55, 0.4, 0.25),
		Color(0.15, 0.15, 0.17), Color(0.6, 0.6, 0.65), Color(0.8, 0.6, 0.2)]
	var hairs := ["Hair_Buzzed", "Hair_SimpleParted", "Hair_Long", "Hair_Buns"]
	var spots := [[-15.0, 0], [-14.2, 0], [-9.0, 1], [-6.5, 2], [-5.7, 2], [-17.5, 3], [6.0, 0], [6.8, 0], [9.5, 1], [12.0, 3],
		[12.8, 3], [17.0, 2], [-20.0, 1], [20.5, 4], [-1.0 + 6.0, 5], [-11.0, 4]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in spots.size():
		var sp: Array = spots[k]
		var r: int = sp[1]
		var look := {"shirt": shirts[k % shirts.size()], "pants": Color(0.2, 0.22, 0.3).lightened(rng.randf() * 0.2), "shoes": Color(0.12, 0.1, 0.09),
			"hair": hairs[k % hairs.size()], "hair_color": Color(0.15, 0.1, 0.06).lightened(rng.randf() * 0.6),
			"height": rng.randf_range(1.5, 1.85), "belly": rng.randf_range(0.0, 0.7)}
		var c := Looks.make(self, look)
		c.play("Sitting_Talking" if k % 5 == 0 else "Sitting_Idle", 0.0)
		c.anim.advance(rng.randf_range(0.0, 2.0))
		var y := 1.3 + r * 0.42
		var z := STAND_Z - r * 0.8 - 0.5
		Pose.seat(c, Vector3(0, 0, 1), Vector3(sp[0], y + 0.45, z))
		Pose.feet_to_floor(c, y, Vector3(0, 0, 1))
		_katsomo.append(c)
		if look.height < 1.6:
			_kids.append(c.position + Vector3(0, 1.0, 0))
	# Kannattajat: seisovat ylimmällä rivillä itäpäädyssä, banderolli kaiteessa.
	for k in 5:
		var r := 6 + (k % 2)
		var y := 1.3 + r * 0.42
		var c := Looks.make(self, {"shirt": Color(0.12, 0.25, 0.6) if k % 2 == 0 else Color(0.95, 0.95, 0.95), "pants": Color(0.15, 0.17, 0.25),
			"shoes": Color(0.95, 0.95, 0.95), "shoe": "lenkkari", "hair": "Hair_Buzzed", "hair_color": Color(0.5, 0.35, 0.2), "height": 1.75})
		c.position = Vector3(18.5 + k * 0.9, y, STAND_Z - r * 0.8 - 0.11)  # pohkeet irti penkin reunasta
		c.rotation.y = PI  # kasvot +Z
		c.play("Idle", 0.0)
		c.anim.advance(k * 0.4)
		_fans.append(c)
	var ban := B.sign_plate(self, "HOKKI – KAINUUN YLPEYS", Color(0.12, 0.25, 0.6), Color(0.98, 0.98, 0.96), 0.6,
			90, Color(0.98, 0.98, 0.96), "lihava", {"laji": Kyltit.KANGAS, "ruuvit": 0.0})
	ban.position = Vector3(20.5, 1.95, STAND_Z + 0.12)
	if _kids.is_empty():
		_kids.append(Vector3(-15.0, 2.3, STAND_Z - 0.5))


## Vaihtopenkit, jäähyaitio ja toimitsijat +Z-puolella laitojen takana; Kauko seisoo portilla.
func _build_benches() -> void:
	var wood := Color(0.55, 0.4, 0.25)
	B.mesh(self, B.boxm(Vector3(30, 0.15, 3.0)), Vector3(0, 0.1, HZ + 1.7), Color(0.25, 0.27, 0.3))  # kumimatto
	for s: float in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(8.0, 0.45, 0.45)), Vector3(s * 8.0, 0.45, HZ + 2.4), wood)
		B.mesh(self, B.boxm(Vector3(8.0, 1.2, 0.1)), Vector3(s * 8.0, 0.6, HZ + 2.9), Color(0.85, 0.85, 0.82))
	var tm := B.sign_plate(self, "TOIMITSIJAT", Color(0.15, 0.15, 0.17), Color(0.98, 0.9, 0.3), 0.35, 60, Color(0.98, 0.9, 0.3), "virallinen", {"laji": Kyltit.EMALI})
	tm.position = Vector3(0, 2.0, HZ + 3.0)
	tm.rotation.y = PI
	var tolppa_x: float = float(tm.get_meta("width")) * 0.5 - 0.12
	for s: float in [-1.0, 1.0]:  # tolpat matolta kyltin yläreunaan, kyltin selkä niissä kiinni
		B.mesh(self, B.boxm(Vector3(0.05, 2.0, 0.05)), Vector3(s * tolppa_x, 1.17, HZ + 3.05), Color(0.3, 0.31, 0.34))
	B.mesh(self, B.boxm(Vector3(4.0, 1.1, 1.2)), Vector3(0, 0.55, HZ + 2.3), Color(0.8, 0.8, 0.78))
	var kauko := Looks.make(self, KAUKO)
	kauko.position = Vector3(HX + 1.6, 0, GATE_Z + 0.85)  # kujan kaiteen (z 3,5) sisäpuolella
	kauko.rotation.y = B.yaw_to(Vector3(-1, 0, -0.6))
	kauko.play("Idle", 0.0)


func _build_scoreboard() -> void:
	var cube := Node3D.new()
	cube.position = Vector3(0, 8.6, 0)
	add_child(cube)
	B.mesh(cube, B.boxm(Vector3(3.6, 2.2, 3.6)), Vector3.ZERO, Color(0.1, 0.1, 0.12))
	B.tube(cube, Vector3(0, 1.1, 0), Vector3(0, 3.5, 0), 0.05, Color(0.3, 0.3, 0.32))
	for k in 4:
		var a := k * PI / 2.0
		var f := Node3D.new()
		f.rotation.y = a
		cube.add_child(f)
		var sc := B.sign_plate(f, "HOKKI 3 – 2 VIERAS", Color(0.05, 0.05, 0.06), Color(0.98, 0.75, 0.2), 0.45,
				70, Color(0.2, 0.2, 0.22), "naytto", {"ruuvit": 0.0, "kuluma": 0.1, "hehku": 1})
		sc.position = Vector3(0, 0.5, 1.82)
		var ck := B.sign_plate(f, "ERÄTAUKO 17:00", Color(0.05, 0.05, 0.06), Color(0.95, 0.25, 0.2), 0.45, 70, Color(0.2, 0.2, 0.22), "naytto", {"ruuvit": 0.0, "kuluma": 0.1, "hehku": 1})
		ck.position = Vector3(0, -0.45, 1.82)
		for l in ck.find_children("*", "Label3D", true, false):
			_clock_lbls.append(l)


# --- Kone ----------------------------------------------------------------------------------------------------------

## Jäänhoitokone: valkoinen runko ja lumisäiliö sinisin raidoin, kuljettajan istuin vasemmalla edessä, ratti, pyörät,
## hoitolaite takana (teräväkärkinen höylä ja vetoliina) ja oranssi vilkku. Eteenpäin -Z.
func _build_machine() -> void:
	_mach = Node3D.new()
	add_child(_mach)
	var white := Color(0.94, 0.94, 0.92)
	var blue := Color(0.15, 0.3, 0.65)
	B.mesh(_mach, B.boxm(Vector3(2.0, 0.5, 3.6)), Vector3(0, 0.5, -0.1), white.darkened(0.1))
	B.mesh(_mach, B.boxm(Vector3(2.04, 1.1, 2.3)), Vector3(0, 1.3, 0.55), white)  # lumisäiliö
	B.mesh(_mach, B.boxm(Vector3(2.08, 0.16, 2.34)), Vector3(0, 1.45, 0.55), blue)
	B.mesh(_mach, B.boxm(Vector3(2.08, 0.06, 2.34)), Vector3(0, 1.85, 0.55), blue.darkened(0.2))
	# Keula: vasemmalla avoin jalkatila (x -0,9…-0,1), sen edessä etulevy ja reunassa matala kylki; oikea puoli umpinainen.
	B.mesh(_mach, B.boxm(Vector3(1.1, 0.55, 0.9)), Vector3(0.45, 0.95, -1.5), white)
	B.mesh(_mach, B.boxm(Vector3(0.9, 0.55, 0.28)), Vector3(-0.55, 0.95, -1.81), white)
	B.mesh(_mach, B.boxm(Vector3(0.06, 0.3, 0.62)), Vector3(-0.97, 0.825, -1.36), white)
	B.mesh(_mach, B.boxm(Vector3(1.9, 0.08, 0.4)), Vector3(0, 0.72, -1.98), Color(0.2, 0.2, 0.22))  # puskuri
	for s: float in [-0.7, 0.7]:
		var hl := MeshInstance3D.new()
		hl.mesh = B.cyl(0.09, 0.09, 0.05, 12)
		hl.material_override = B.unshaded(Color(1, 0.97, 0.8))
		hl.position = Vector3(s, 0.95, -1.96)
		hl.rotation.x = PI / 2.0
		_mach.add_child(hl)
	# Istuin (+ selkänoja) vasemmalla edessä keulan takana.
	var seat_c := Vector3(-0.5, 1.22, -0.93)  # selkänojan takapinta lumisäiliön etuseinässä (z -0,6)
	B.mesh(_mach, B.boxm(Vector3(0.5, 0.12, 0.48)), seat_c, Color(0.12, 0.12, 0.14))
	B.mesh(_mach, B.boxm(Vector3(0.5, 0.55, 0.1)), seat_c + Vector3(0, 0.33, 0.27), Color(0.12, 0.12, 0.14))
	B.mesh(_mach, B.boxm(Vector3(0.6, 0.5, 0.5)), Vector3(-0.5, 0.95, -0.85), Color(0.3, 0.3, 0.32))  # istuimen jalka
	B.mesh(_mach, B.boxm(Vector3(0.84, 0.1, 0.62)), Vector3(-0.52, 0.78, -1.36), Color(0.25, 0.25, 0.27))  # jalkatilan lattia
	for wx: float in [-1.02, 1.02]:
		for wz: float in [-1.25, 1.2]:
			var w := B.mesh(_mach, B.cyl(0.32, 0.32, 0.22, 16), Vector3(wx, 0.32, wz), Color(0.08, 0.08, 0.08), Vector3(0, 0, 90))
			w.position = Vector3(wx, 0.32, wz)
			B.mesh(_mach, B.cyl(0.14, 0.14, 0.24, 10), Vector3(wx, 0.32, wz), Color(0.75, 0.75, 0.78), Vector3(0, 0, 90))
	# Hoitolaite takana: harmaa kotelo, höylä ja tummansininen märkä vetoliina jäällä.
	B.mesh(_mach, B.boxm(Vector3(COND_W, 0.42, 0.62)), Vector3(0, 0.36, 2.05), Color(0.55, 0.57, 0.6))
	B.mesh(_mach, B.boxm(Vector3(COND_W + 0.04, 0.06, 0.66)), Vector3(0, 0.6, 2.05), blue)
	B.mesh(_mach, B.boxm(Vector3(COND_W, 0.025, 0.4)), Vector3(0, 0.015, 2.55), Color(0.1, 0.16, 0.35))
	for s: float in [-1.0, 1.0]:
		var pl := B.sign_plate(_mach, "KAJAANIN JÄÄHALLI", blue, Color(0.98, 0.98, 0.96), 0.3, 48, white, "lihava", {"ruuvit": 0.0})
		pl.position = Vector3(s * 1.04, 1.1, 0.55)
		pl.rotation.y = s * PI / 2.0
	_beacon = MeshInstance3D.new()
	_beacon.mesh = B.sphere(0.12, 10)
	_beacon.material_override = B.unshaded(Color(1.0, 0.55, 0.05))
	_beacon.position = Vector3(0.6, 2.0, -0.4)
	_mach.add_child(_beacon)
	# Kuljettaja: pelaajan hahmo ja lippis Driving-asennossa; ratti hahmon käsien kohdalle.
	_driver = Looks.make(_mach, Looks.player())
	Looks.add_cap(_driver)
	_driver.play("Driving", 0.0)
	Pose.seat(_driver, Vector3(0, 0, -1), seat_c + Vector3(0, 0.06, 0.02))
	Pose.feet_to_floor(_driver, 0.83, Vector3(0, 0, -1))
	var hl0: Vector3 = _driver.transform * _driver.bone_position("hand_l")
	var hr0: Vector3 = _driver.transform * _driver.bone_position("hand_r")
	var wc := (hl0 + hr0) / 2.0
	var wheel := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.15
	tm.outer_radius = 0.19
	wheel.mesh = tm
	wheel.material_override = B.mat(Color(0.1, 0.1, 0.1))
	wheel.position = wc + Vector3(0, -0.03, -0.04)
	wheel.rotation.x = deg_to_rad(55.0)
	wheel.set_meta("pehmea", true)  # kädet puristavat rattia: kehä on tarkoituksella kourassa
	_mach.add_child(wheel)
	B.tube(_mach, wheel.position, Vector3(wc.x, 1.0, -1.68), 0.03, Color(0.2, 0.2, 0.22))


func _fwd() -> Vector2:
	return Vector2(-sin(_yaw), -cos(_yaw))


func _place_machine() -> void:
	_mach.position = Vector3(_pos.x, 0, _pos.y)
	_mach.rotation.y = _yaw


## Hoitolaitteen vasen ja oikea pää (jään tasossa) nykyisestä paikasta.
func _cond_ends(p: Vector2, yaw: float) -> Array:
	var f := Vector2(-sin(yaw), -cos(yaw))
	var side := Vector2(-f.y, f.x)
	var c := p - f * 2.5
	return [c + side * COND_W / 2.0, c - side * COND_W / 2.0]


## Koneen kulmat (törmäystarkistus).
func _corners(p: Vector2, yaw: float) -> Array:
	var f := Vector2(-sin(yaw), -cos(yaw))
	var side := Vector2(-f.y, f.x)
	var out: Array = []
	for a: float in [-2.05, 2.7]:
		for b: float in [-1.12, 1.12]:
			out.append(p + f * -a + side * b)
	return out


func _valid(p: Vector2) -> bool:
	if inside_rink(p, 0.08):
		return true
	return p.x > HX - 1.0 and absf(p.y) < GATE_Z - 0.1 and p.x < HX + 7.5


## Yksi fysiikan askel: kaasu -1..1, ohjaus -1..1. Testi kutsuu suoraan (bot).
func _drive_step(dt: float, throttle: float, steer: float) -> void:
	if _stall > 0.0:
		_stall -= dt
		_v = 0.0
		return
	var target := throttle * MAX_V if throttle >= 0.0 else throttle * MAX_V * 0.4
	var acc := 2.2 if absf(target) > absf(_v) else 4.5
	_v = move_toward(_v, target, acc * dt)
	_steer = move_toward(_steer, steer, 2.5 * dt)
	var curv := _steer / TURN_R
	var ny := _yaw + _v * curv * dt
	var np := _pos + Vector2(-sin(ny), -cos(ny)) * _v * dt
	var ok := true
	for c: Vector2 in _corners(np, ny):
		if not _valid(c):
			ok = false
			break
	if not ok:
		if absf(_v) > 1.2 and _bump_cd <= 0.0:
			_bumps += 1
			_shake = minf(1.0, absf(_v) / MAX_V + 0.3)
			_bump_cd = 1.0
			Sfx.play("punch_heavy", -4.0, 0.7)
			_tell("KOLAHDUS! Kone ottaa laitaan. Katsomosta huudetaan: \"Ratti on se pyöreä!\"", 2.5)
		_v = -_v * 0.15
		return
	_pos = np
	_yaw = ny
	var ends := _cond_ends(_pos, _yaw)
	if _v > 0.25 and _have_prev:
		_paint(_prev_l, _prev_r, ends[0], ends[1])
	_prev_l = ends[0]
	_prev_r = ends[1]
	_have_prev = true
	if inside_rink(_pos, 0.0):
		_left_garage = true
	_check_pucks()


# --- Kiekot ja sumu ------------------------------------------------------------------------------------------------

func _build_pucks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i + 3
	for k in pucks_n:
		var p := Vector2(rng.randf_range(-HX + 5.0, HX - 8.0), rng.randf_range(-HZ + 3.0, HZ - 3.0))
		var n := MeshInstance3D.new()
		n.mesh = B.cyl(0.06, 0.06, 0.04, 16)  # vähän oikeaa (7,6 cm) isompi, jotta erottuu kamerasta
		n.material_override = B.mat(Color(0.05, 0.05, 0.05))
		n.position = Vector3(p.x, 0.02, p.y)
		add_child(n)
		_pucks.append({"node": n, "p": p, "alive": true, "fly": -1.0, "from": Vector3.ZERO, "to": Vector3.ZERO})


## Kiekko hoitolaitteen alla tai koneen keulan edessä vauhdissa: kolahdus ja raita. Vieressä hiljaa: heittovihje.
func _check_pucks() -> void:
	var f := _fwd()
	var side := Vector2(-f.y, f.x)
	for pk: Dictionary in _pucks:
		if not pk.alive:
			continue
		var d: Vector2 = pk.p - _pos
		var along := d.dot(f)
		var across := d.dot(side)
		if absf(across) < 1.1 and along < 2.1 and along > -2.9 and absf(_v) > 0.6:
			# Kiekko jää hoitolaitteen ruuviin: kone pysähtyy, kiekko kaivetaan pois ja jäljelle jää raita.
			pk.alive = false
			(pk.node as Node3D).visible = false
			_hits += 1
			_shake = 0.7
			_stall = 1.5
			Sfx.play("rattle_hard", -2.0, 0.8)
			_scuff(_pos - f * 3.2, 1.3)
			_tell("KOLAHDUS! Kiekko jäi hoitolaitteen ruuviin. Kaivat sen pois, ja jäähän jäi raita.", 2.8)


func _near_puck() -> Dictionary:
	for pk: Dictionary in _pucks:
		if pk.alive and (pk.p as Vector2).distance_to(_pos) < 2.6 and absf(_v) < 0.9:
			return pk
	return {}


func _toss(pk: Dictionary) -> void:
	pk.alive = false
	pk.fly = 0.0
	pk.from = (pk.node as Node3D).position
	pk.to = _kids[_tossed % _kids.size()]
	_tossed += 1
	_driver.play("Interact", 0.1)
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		if is_instance_valid(_driver):
			_driver.play("Driving", 0.2))
	Sfx.play("whoosh", -6.0)
	Sfx.play("aplodit_sali", -6.0)
	_tell("Heität kiekon katsomoon. Pikkupoika nappaa sen, ja katsomo taputtaa!", 3.0)


func _build_mist() -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.75))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.albedo_texture = gt
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.93, 0.95, 0.97, 0.85)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i + 5
	for k in 3:
		var c := Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(-8.0, 8.0))
		var v := Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.2, 0.2))
		var rad := rng.randf_range(4.0, 6.5)
		var node := Node3D.new()
		add_child(node)
		for l in 4:
			var q := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(rad * 2.0, rad * 2.0) * (1.0 - l * 0.12)
			q.mesh = pm
			q.material_override = m
			q.position = Vector3(rng.randf_range(-0.6, 0.6), 0.12 + l * 0.32, rng.randf_range(-0.6, 0.6))
			node.add_child(q)
		_mist.append([node, c, v, rad])


# --- Kamera, HUD ja kulku ------------------------------------------------------------------------------------------

## Rajaus laskemalla: kone (4,4 m) noin 230 px pitkänä ja ruudun alaosassa (y 0,66), eteen jää näkyviin
## mahdollisimman paljon (katse 10 m eteen). Kamera 35–60 astetta ylhäältä.
func _frame_cam() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	var f3 := Vector3(_fwd().x, 0, _fwd().y)
	var c := Vector3(_pos.x, 0.6, _pos.y)
	var best := INF
	for hi in 14:
		for di in 14:
			var h := 3.0 + hi * 0.6
			var d := 4.0 + di * 0.7
			var tilt := rad_to_deg(atan2(h, d + 10.0))
			if tilt < 22.0 or tilt > 60.0:
				continue
			_cam.look_at_from_position(to_global(c - f3 * d + Vector3.UP * h), to_global(c + f3 * 10.0))
			var a := _cam.unproject_position(to_global(c - f3 * 2.2))
			var b := _cam.unproject_position(to_global(c + f3 * 2.2))
			var mid := (a + b) / 2.0
			var err := absf(mid.y / size.y - 0.66) + absf(a.distance_to(b) - 230.0) / 230.0
			if err < best:
				best = err
				_cam_d = d
				_cam_h = h


func _aim_cam(k: float) -> void:
	_cam_yaw = lerp_angle(_cam_yaw, _yaw, k)
	var f3 := Vector3(-sin(_cam_yaw), 0, -cos(_cam_yaw))
	var c := Vector3(_pos.x, 0.6, _pos.y)
	var sh := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * 0.12
	var eye := c - f3 * _cam_d + Vector3.UP * _cam_h
	# Kamera pysyy hallin sisällä (seinät, katto) ja katsomon yläpuolella.
	eye.x = clampf(eye.x, -37.0, 53.0)
	eye.z = clampf(eye.z, -33.5, 28.0)
	var katsomo := 1.3 + (STAND_Z - eye.z) / 0.8 * 0.42 + 3.0 if eye.z < STAND_Z else 0.0
	# Kentän yllä kamera jää valaisimien alle (muuten valaisin peittää kuvan), katsomon yllä se saa nousta ristikoiden alle.
	var katto := lerpf(LAMPPU_Y - 0.66, 10.0, clampf((absf(eye.z) - 11.0) / 4.0, 0.0, 1.0))
	eye.y = minf(maxf(eye.y, katsomo), katto)
	# Keskellä kattoa roikkuva tulostaulu (y 7,5–9,7) ei saa tulla kameran eteen: korkein paikka, josta näkyy ohi, haetaan
	# puolittamalla ja kamera liukuu siihen (alas nopeasti, ylös hitaasti). 0,25 m:n portaat ruutu kerrallaan nykivät.
	var look := c + f3 * 10.0
	# Laatikko on taulua 3 m leveämpi joka suuntaan: väistö alkaa ennen kuin taulu ehtii kuvaan.
	var sb := AABB(Vector3(-5.2, 7.0, -5.2), Vector3(10.4, 3.1, 10.4))
	var peittaa := func(y: float) -> bool:
		var e := Vector3(eye.x, y, eye.z)
		return sb.has_point(e) or sb.intersects_segment(e, look) != null
	if eye.y > 3.0 and peittaa.call(eye.y):
		var ala := 3.0
		var yla := eye.y
		for i in 9:
			var puoli := (ala + yla) / 2.0
			if peittaa.call(puoli):
				yla = puoli
			else:
				ala = puoli
		eye.y = ala
	if k >= 1.0:
		_cam_y = eye.y
		_cam_vy = 0.0
	else:  # kriittisesti vaimennettu jousi: nopeus muuttuu tasaisesti, joten kuva ei nykäise väistön alkaessa
		var w := 6.0 * k / CAM_SEURANTA
		var e := exp(-w)
		var ero := _cam_y - eye.y
		var tmp := (_cam_vy + 6.0 * ero) * k / CAM_SEURANTA
		_cam_vy = (_cam_vy - 6.0 * tmp) * e
		_cam_y = eye.y + (ero + tmp) * e
	eye.y = minf(maxf(_cam_y, katsomo), katto)
	_cam.look_at_from_position(to_global(eye) + sh, to_global(look))


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	_hud.add_child(_hud_c)
	_map = TextureRect.new()
	_map.texture = _tex
	_map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map.stretch_mode = TextureRect.STRETCH_SCALE
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_map)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)


func _map_rect() -> Rect2:
	var s := _hud_c.size
	var w := 300.0
	return Rect2(s.x - w - 24.0, s.y - w * 0.5 - 70.0, w, w * 0.5)


func _tell(t: String, secs: float) -> void:
	_say = t
	_say_t = secs


func _process(delta: float) -> void:
	if _ended:
		return
	_t += delta
	_say_t -= delta
	_shake = maxf(0.0, _shake - delta * 2.5)
	_bump_cd -= delta
	if not bot and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		_end(true)
		return
	if not bot and _phase == "ajo":
		var thr := Input.get_axis("back", "forward")
		var st := Input.get_axis("right", "left") + sin(_t * 2.3) * drunk * 0.35
		var left := delta
		while left > 0.0:
			var dt := minf(STEP, left)
			_drive_step(dt, thr, st)
			left -= dt
		var pk := _near_puck()
		if not pk.is_empty() and Input.is_action_just_pressed("interact"):
			_toss(pk)
	_tick(delta)


## Yhteinen kulku (myös testissä): sumu, lentävät kiekot, kannattajat, tulostaulun kello, vilkku, kamera ja loppu.
func _tick(delta: float) -> void:
	_place_machine()
	for ms: Array in _mist:
		var c: Vector2 = ms[1] + ms[2] * delta
		if absf(c.x) > HX - 6.0:
			ms[2].x = -ms[2].x
		if absf(c.y) > HZ - 5.0:
			ms[2].y = -ms[2].y
		ms[1] = c
		(ms[0] as Node3D).position = Vector3(c.x, 0, c.y)
		(ms[0] as Node3D).rotation.y += delta * 0.05
	for pk: Dictionary in _pucks:
		if pk.fly >= 0.0:
			pk.fly = minf(1.0, pk.fly + delta * 0.9)
			var k: float = pk.fly
			(pk.node as Node3D).position = (pk.from as Vector3).lerp(pk.to, k) + Vector3.UP * sin(k * PI) * 5.0
			if k >= 1.0:
				pk.fly = -2.0
				(pk.node as Node3D).visible = false
	_chant_t -= delta
	if _chant_t <= 0.0:
		_chant_t = randf_range(12.0, 18.0)
		for i in _fans.size():
			(_fans[i] as Node3D).call("play", "Jump", 0.1)
		get_tree().create_timer(1.6).timeout.connect(func() -> void:
			for fn in _fans:
				if is_instance_valid(fn):
					fn.play("Idle", 0.3))
		if _say_t <= 0.0:
			_tell(["Katsomosta: \"HOK-KI! HOK-KI! HOK-KI!\"", "Kannattajat laulavat: \"Kainuun ylpeys, sininen ja valkoinen!\"",
				"Katsomosta: \"Jäänhoitaja, jäänhoitaja!\" Joku taputtaa tahtia."].pick_random(), 2.5)
	var rem := maxf(0.0, PAUSE_MIN * 60.0 * (1.0 - _t / PAUSE_S))
	var txt := "ERÄTAUKO %02d:%02d" % [int(rem / 60.0), int(rem) % 60]
	for l: Label3D in _clock_lbls:
		l.text = txt
	_beacon.visible = fmod(_t, 0.8) < 0.4
	if _engine != null:
		_engine.pitch_scale = 0.88 + absf(_v) / MAX_V * 0.24
	_tex_t += delta
	if _tex_t > 0.12:
		_tex_t = 0.0
		_flush_tex()
	_aim_cam(minf(1.0, delta * CAM_SEURANTA))
	if _phase == "ajo":
		Sfx.aika(PAUSE_S - _t)
		if _left_garage and _pos.x > HX + 1.6:
			_finish(false)
		elif _t >= PAUSE_S:
			_late = true
			_finish(false)
	var pk := _near_puck()
	if _phase == "ajo" and not pk.is_empty():
		_keys.set_text("%s heitä kiekko katsomoon   %s kaasu / jarru   %s ohjaa   %s lopeta" % [Settings.cap("interact"),
			Settings.pair("forward", "back"), Settings.pair("left", "right"), Settings.cap("mount")])
	else:
		_keys.set_text("%s kaasu / jarru   %s ohjaa   %s lopeta" % [Settings.pair("forward", "back"), Settings.pair("left", "right"),
			Settings.cap("mount")])
	var mr := _map_rect()
	_map.position = mr.position
	_map.size = mr.size
	_hud_c.queue_redraw()


func _finish(quit: bool) -> void:
	_phase = "loppu"
	_flush_tex()
	var c := cover()
	var grade := "Peilijää! Kauko nostaa peukun." if c >= 0.96 else ("Hyvä jää. Pari pientä raitaa." if c >= 0.88 else \
		("Aukkoja jäi. Pelaajat kompastelevat lumikasoihin." if c >= 0.7 else "Kirjava jää. Tuomari pudistaa päätään."))
	if _late:
		grade = "Erätauko loppui kesken! Pelaajat odottavat portilla ja yleisö viheltää. " + grade
		Sfx.palaute("havio")
	else:
		if c >= 0.88:
			_chant_t = 99.0  # kannatushuuto ei keskeytä
			Riemu.juhli(self, _fans + _katsomo, 3 if c >= 0.96 else 2, 3.4, false)
			Sfx.play("aplodit_sali", -6.0)
		Sfx.palaute("onnistuminen" if c >= 0.88 else "havio")
		Sfx.play("horn", -8.0, 0.8)
	_tell("Jäästä hoidettu %d %%. %s" % [roundi(c * 100.0), grade], 99.0)
	if bot:
		return
	get_tree().create_timer(3.2).timeout.connect(_end.bind(quit))


func _end(quit: bool) -> void:
	if _ended:
		return
	_ended = true
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	if _engine != null:
		_engine.stop()
	finished.emit(cover(), quit and _phase == "ajo", {"bumps": _bumps, "hits": _hits, "tossed": _tossed, "late": _late,
		"started": _left_garage})
	queue_free()


func _draw_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var rem := maxf(0.0, PAUSE_MIN * 60.0 * (1.0 - _t / PAUSE_S))
	var w := 660.0
	MG.box(ci, Rect2((s.x - w) / 2.0, 14, w, 44), Color(0.08, 0.07, 0.06, 0.8), 8)
	ci.draw_string(ThemeDB.fallback_font, Vector2((s.x - w) / 2.0, 44), "JÄÄNHOITO · erätauko %02d:%02d · jäästä hoidettu %d %% · kolahduksia %d" % [
		int(rem / 60.0), int(rem) % 60, roundi(cover() * 100.0), _bumps + _hits], HORIZONTAL_ALIGNMENT_CENTER, w, 19, Color(1, 0.97, 0.9))
	# Pienoiskartta: hoidettu jää tummana, kone ja kiekot (käyttöliittymä, ei pelimaailmaa).
	var mr := _map_rect()
	MG.box(ci, mr.grow(8), Color(0.08, 0.07, 0.06, 0.8), 8)
	var mp := mr.position + Vector2((_pos.x + HX) / (2.0 * HX), (_pos.y + HZ) / (2.0 * HZ)) * mr.size
	var f := _fwd()
	ci.draw_line(mp, mp + Vector2(f.x, f.y) * 12.0, Color(1, 0.6, 0.1), 3.0)
	ci.draw_circle(mp, 5.0, Color(1, 0.6, 0.1))
	for pk: Dictionary in _pucks:
		if pk.alive:
			var pp := mr.position + Vector2((pk.p.x + HX) / (2.0 * HX), (pk.p.y + HZ) / (2.0 * HZ)) * mr.size
			ci.draw_circle(pp, 3.0, Color(0.05, 0.05, 0.05))
	ci.draw_string(ThemeDB.fallback_font, mr.position + Vector2(0, -14), "KENTTÄ (tumma = hoidettu)", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.97, 0.9))
	# Kiekkojen merkit ruudulla: pieni kiekko erottuu renkaasta (käyttöliittymä).
	for pk: Dictionary in _pucks:
		if not pk.alive:
			continue
		var wp := to_global(Vector3(pk.p.x, 0.02, pk.p.y))
		if _cam.is_position_behind(wp):
			continue
		var sp := _cam.unproject_position(wp)
		if Rect2(Vector2.ZERO, s).has_point(sp):
			ci.draw_arc(sp, 16.0, 0, TAU, 20, Color(1, 0.85, 0.2, 0.9), 2.5)
	if _say_t > 0.0:
		var bw := 760.0
		MG.box(ci, Rect2((s.x - bw) / 2.0, 72, bw, 56), Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(ThemeDB.fallback_font, Vector2((s.x - bw) / 2.0 + 14, 106), _say, HORIZONTAL_ALIGNMENT_CENTER, bw - 28, 18,
			Color(0.2, 0.14, 0.08))
