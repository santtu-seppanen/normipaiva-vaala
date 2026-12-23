extends "res://scripts/rikos/osa.gd"
## Spraymaalarit linnan raunioilla (#71): kaksi teiniä (Jani ja Tiina-Mari, keksittyjä) spraymaalaa Kajaanin linnan
## etelämuurin ulkopintaan (kajaani.gd LINNA_WALLS, muuri v −10,3, paksuus 2,6) puolivalmista tägiä "KAJAANI ROC" ja
## sydäntä "J+T". Paikalla iltapäivisin klo 15–20 joka toinen päivä, kunnes asia on hoidettu. Linnasaaren nurmella
## penkillä (n. 22 m muurista, raunioita kohti) istuu Hilma-mummo pullapussin ja termarin kanssa (klo 10–19) ja antaa
## tehtävän: mene sanomaan niille, että lopettavat. Teineille neljä tapaa: asiallinen, "poliisi tulee!" (spraypullo jää
## maahan), "mummo käski" (Hilma on Janin mummo) tai "saanko kokeilla?" (maine −1, Hilma ei anna pullaa).
## Palkkio Hilmalta: pulla ja kahvi (nälkä, mielihyvä, kerran maine +1) ja toinen pulla mukaan. Tägi on decal muurin
## pinnassa, ja kaupunki pesee sen pois: seuraavana päivänä haalistunut, sitten poissa.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")

const LINNA_C := Vector2(-279.9, -1030.3)  # kajaani.gd: linnan kehys (u kaakkoon, v koilliseen)
const LINNA_AX := Vector2(0.83612, 0.54854)
const LINNA_AY := Vector2(0.54854, -0.83612)
const SEINA_V := -11.6  # etelämuurin ulkopinta (v −10,3 − 2,6 / 2)
const TAGI_U := -2.0
const AUKI := Vector2(15 * 60, 20 * 60)
const HILMA_AUKI := Vector2(10 * 60, 19 * 60)
const NAKYY_R := 220.0
const PUHE_R := 2.6
const MAINE := 1.0
const SPRAY_COL := Color(0.95, 0.25, 0.65)
const MAALAUS_U := -6.5  # salaisen maalauksen kohta muurissa (tasainen kohta tägin vasemmalla)
const SprayGame := preload("res://scripts/spray_game.gd")
const HILMA_EKA := "Kahtokee nyt tuota! Ne pentelit töhrii meijän linnaa. Messeniuskin istu siellä vankina kakskymmentä " + \
	"vuotta, eikä hää kirjottanu seiniin mittään. Kirjotti Ruotsin historian paperille, niinku kunnon ihminen."
const HILMA_HELLO := ["Päivää päivää. Istu vaikka hetkeksi.", "No, sieltä se nuori tulee. Pullaa on, jos on asiaa.",
	"Linna se vaan seisoo. Neljäsataa vuotta, ja vieläkin seisoo."]
const HILMA_RAUHA := ["Linna on rauhassa tänään. Kahvi maistuu paremmalta, kun kukaan ei töhri.",
	"Sie olet kunnon nuori. Ota toinenki pulla.", "Ne pojat ja tytöt on ihan hyviä, kunhan joku sanoo."]
const TEINI_HELLO := ["Mitä sää tuijotat? Tää on taidetta.", "Ei oo kiellettyä. Eikö? No ei ainakaan kukaan oo sanonu.",
	"Kato, siistiä eikö? Kohta on valmista."]

var tehtava := false  # Hilma antoi tehtävän
var ratkaisu := ""  # "asia", "poliisi", "mummo", "kokeilu" (teinit lähteneet tai pelaaja liittyi)
var ratkaisu_day := -1
var palkittu := false
var tagi_day := -1  # ensimmäinen päivä, jona tägi muurissa
var pullo_maassa := false
var pullo_repussa := false
var kahvi_day := -1  # päivä, jona kahvit juotiin: Hilma torkkuu penkillä loppupäivän (#76)
var herannyt_day := -1  # Hilma heräsi ja näki maalaajan: hereillä loppupäivän
var maalattu := false  # mulkku linnan muurissa (legenda)
var kiinni := 0
var mulkku_pts: PackedInt32Array = []
var mulkku_drips: PackedInt32Array = []

var _root: Node3D
var _teinit: Array = []  # [Jani, Tiina-Mari]
var _cans: Array = []
var _spray: CPUParticles3D
var _hilma: Node3D
var _hkupla: Label3D
var _tkupla: Label3D
var _decal: Decal
var _pullo: Node3D
var _lahto := -1.0  # teinien poistumisen kulunut aika (s), −1 = paikallaan
var _t := 0.0
var _sfx_t := 0.0
var _bench: Node3D
var _mulkku: Decal
var _peli: Node3D
var _kahvit_kaynnissa := false
var _kahvi_me: Node3D  # istuva pelaaja välianimaatiossa (testin läpimenotarkistus)


func _init() -> void:
	talkers = ["hilma", "teinit"]


static func lk(u: float, v: float) -> Vector2:
	return LINNA_C + LINNA_AX * u + LINNA_AY * v


func spray_paiva() -> bool:
	return game.day % 2 == 1


func teinit_paikalla() -> bool:
	if ratkaisu == "":
		return spray_paiva() and game._between(game.clock_min, AUKI)
	if ratkaisu_day != game.day:
		return false
	if ratkaisu == "kokeilu":  # pelaaja liittyi porukkaan: maalaavat loppuillan
		return game._between(game.clock_min, AUKI)
	return _lahto >= 0.0 and _lahto < 9.0  # kävelevät (tai juoksevat) pois


func hilma_paikalla() -> bool:
	return game._between(game.clock_min, HILMA_AUKI)


## Kahvien jälkeen Hilma torkkuu penkillä (paikalla, mutta ei näe), ellei herännyt maalaajaan.
func hilma_torkkuu() -> bool:
	return hilma_paikalla() and kahvi_day == game.day and herannyt_day != game.day


func _rakenna(k: Node3D) -> void:
	_root = Node3D.new()
	_root.name = "Spraymaalarit"
	k.add_child(_root)
	var fwd3 := Vector3(LINNA_AY.x, 0, LINNA_AY.y)  # kohti muuria (+v)
	# Tägi: decal muurin ulkopintaan. Teksti piirretään SubViewportissa kerran tekstuuriksi.
	var tex := _tagi_tekstuuri()
	_decal = Decal.new()
	var c := lk(TAGI_U, SEINA_V)
	var gy: float = k.h(c.x, c.y)
	_decal.position = Vector3(c.x, gy + 1.55, c.y)
	var xax := Vector3(LINNA_AX.x, 0, LINNA_AX.y)  # tekstin x oikealle katsojalta (u kasvaa)
	var yax := -fwd3  # decal heijastaa −Y:n suuntaan eli muuriin
	_decal.basis = Basis(xax, yax, xax.cross(yax))
	_decal.size = Vector3(3.4, 0.9, 1.5)
	_tagi_kuvaksi(tex)
	_decal.cull_mask = 1
	_root.add_child(_decal)
	# Teinit: Jani maalaa (Interact), Tiina-Mari ravistaa purkkia vieressä.
	var looks := [
		{"kuka": "jani", "shirt": Color(0.2, 0.22, 0.3), "pants": Color(0.25, 0.3, 0.45), "jeans": true, "shoes": Color(0.92, 0.92, 0.9),
			"shoe": "lenkkari", "hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.25, 0.15), "height": 1.72},
		{"kuka": "tiina_mari", "model": "female", "shirt": Color(0.55, 0.2, 0.45), "pants": Color(0.12, 0.12, 0.14), "shoes": Color(0.1, 0.1, 0.1),
			"shoe": "lenkkari", "hair": "Hair_Long", "hair_color": Color(0.15, 0.1, 0.08), "height": 1.64},
	]
	var spots := [Vector2(TAGI_U - 0.2, SEINA_V - 0.85), Vector2(TAGI_U + 2.3, SEINA_V - 1.8)]
	for i in 2:
		var ch := Looks.make(_root, looks[i])
		var p := lk(spots[i].x, spots[i].y)
		ch.position = Vector3(p.x, k.h(p.x, p.y), p.y)
		ch.rotation.y = B.yaw_to(fwd3 if i == 0 else (fwd3 - Vector3(LINNA_AX.x, 0, LINNA_AX.y) * 0.8))
		ch.play("Idle", 0.0)
		var can := _purkki(SPRAY_COL if i == 0 else Color(0.2, 0.55, 0.95))
		ch.attach("hand_r", can, Vector3(0, -0.05, 0.03))
		_cans.append(can)
		_teinit.append(ch)
	var pipo := Node3D.new()  # Janin pipo
	B.mesh(pipo, B.sphere(0.115, 12), Vector3(0, 0.0, 0), Color(0.1, 0.1, 0.12)).scale = Vector3(1.0, 0.85, 1.05)
	B.mesh(pipo, B.cyl(0.118, 0.118, 0.05, 14), Vector3(0, -0.06, 0), Color(0.85, 0.15, 0.15))
	Looks.tuck_hair_if_hair(_teinit[0])  # V-132 b
	Looks.attach_head(_teinit[0], pipo, Vector3(0, 0.13, -0.005))
	_tkupla = B.bubble(_teinit[0], Vector3(0, 2.0, 0), Color.WHITE, 0.7)
	_spray = CPUParticles3D.new()
	_spray.amount = 40
	_spray.lifetime = 0.35
	_spray.direction = Vector3(0, 0, -1)
	_spray.spread = 8.0
	_spray.initial_velocity_min = 2.0
	_spray.initial_velocity_max = 3.0
	_spray.gravity = Vector3.ZERO
	_spray.scale_amount_min = 0.03
	_spray.scale_amount_max = 0.06
	var pm := SphereMesh.new()
	pm.radius = 0.5
	pm.height = 1.0
	_spray.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(SPRAY_COL.r, SPRAY_COL.g, SPRAY_COL.b, 0.55)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spray.material_override = sm
	_root.add_child(_spray)
	# Pudonnut spraypullo (poliisi-huijauksen jälkeen).
	_pullo = _purkki(SPRAY_COL)
	_pullo.rotation.z = PI / 2.0
	var pp := lk(TAGI_U + 0.8, SEINA_V - 1.6)
	_pullo.position = Vector3(pp.x, k.h(pp.x, pp.y) + 0.035, pp.y)
	_pullo.visible = false
	_root.add_child(_pullo)
	# Hilma penkillä linnasaaren nurmella, kasvot raunioita kohti.
	# Hilma linnasaaren nurmella penkillä, n. 25 m muurista etelään: etsitään kehältä kuiva ja tasainen kohta.
	var lp := lk(TAGI_U, SEINA_V - 24.0)
	var best := INF
	for r: float in [22.0, 26.0, 30.0, 18.0, 34.0]:
		for a in 24:
			var ang := -PI / 2.0 + (a - 12) * PI / 24.0  # etelän puolella (−v)
			var q := lk(TAGI_U + cos(ang) * r, SEINA_V + sin(ang) * r)
			var slope := absf(k.h(q.x + 1.0, q.y) - k.h(q.x - 1.0, q.y)) + absf(k.h(q.x, q.y + 1.0) - k.h(q.x, q.y - 1.0))
			var wet := false
			for dd: Vector2 in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2), Vector2.ZERO]:
				wet = wet or k.is_water(q.x + dd.x, q.y + dd.y)
			if not wet and slope < 0.5 and absf(a - 12) + r * 0.1 < best:
				best = absf(a - 12) + r * 0.1
				lp = q
		if best < INF:
			break
	var face := (lk(TAGI_U, SEINA_V) - lp).normalized()
	var bench := Node3D.new()
	_bench = bench
	_root.add_child(bench)
	bench.position = Vector3(lp.x, k.h(lp.x, lp.y), lp.y)
	bench.rotation.y = B.yaw_to(Vector3(-face.x, 0, -face.y))  # penkin +Z (etupuoli) raunioita kohti
	k._bench(bench, Vector3.ZERO, 0.0)
	var bb := StaticBody3D.new()
	bench.add_child(bb)
	bb.add_child(B.box_shape(Vector3(1.8, 0.47, 0.5), Vector3(0, 0.235, -0.05)))
	var look: Dictionary = (Looks.MUMMOT[1] as Dictionary).duplicate()
	look["shirt"] = Color(0.42, 0.3, 0.5)  # liila villatakki
	look["kuka"] = "hilma"  # kasvot (ilmeet.gd)
	_hilma = Looks.make(bench, look)
	# Harmaa permanentti kuten kaupan edustan mummoilla (mummot.gd): add_perm peittää nyt myös päälaen (V-129 e, V-132 e).
	Looks.add_perm(_hilma, look.perm, float(look.get("height", 1.8)) / 1.8)
	_hilma.play("Sitting_Idle", 0.0)
	Pose.seat(_hilma, Vector3(0, 0, 1), Vector3(-0.3, 0.48, 0.0))
	Pose.feet_to_floor(_hilma, 0.0, Vector3(0, 0, 1))
	_hkupla = B.bubble(_hilma, Vector3(0, 1.55, 0), Color.WHITE, 0.7)
	# Pullapussi penkin oikeassa päässä (vieraan paikka keskellä vapaana) ja termari Hilman oikealla puolella.
	var bag := B.mesh(bench, B.boxm(Vector3(0.22, 0.24, 0.13)), Vector3(0.72, 0.6, 0.0), Color(0.78, 0.66, 0.45))
	bag.rotation.y = 0.3
	B.mesh(bench, B.boxm(Vector3(0.22, 0.04, 0.13)), Vector3(0.72, 0.735, 0.0), Color(0.72, 0.6, 0.4), Vector3(8, 17, 0))
	B.mesh(bench, B.cyl(0.05, 0.05, 0.3, 10), Vector3(-0.74, 0.63, -0.05), Color(0.15, 0.3, 0.6))
	B.mesh(bench, B.cyl(0.04, 0.05, 0.06, 10), Vector3(-0.74, 0.81, -0.05), Color(0.85, 0.85, 0.85))
	for i in 2:
		var pu := B.mesh(bench, B.sphere(0.05, 8), Vector3(0.69 + i * 0.07, 0.75 + i * 0.02, 0.06), Color(0.82, 0.58, 0.3))
		pu.scale = Vector3(1.2, 0.6, 1.0)
	# Salainen maalaus (pysyvä), jos tehty.
	_mulkku = Decal.new()
	var mc := lk(MAALAUS_U, SEINA_V)
	_mulkku.position = Vector3(mc.x, k.h(mc.x, mc.y) + SprayGame.MID_Y, mc.y)
	_mulkku.basis = _decal.basis
	_mulkku.size = Vector3(SprayGame.SIZE.x, 0.9, SprayGame.SIZE.y)
	_root.add_child(_mulkku)
	_paivita_mulkku()


func _paivita_mulkku() -> void:
	if _mulkku == null:
		return
	_mulkku.visible = maalattu
	if maalattu and _mulkku.texture_albedo == null:
		_mulkku.texture_albedo = ImageTexture.create_from_image(SprayGame.render(mulkku_pts, mulkku_drips))


## Spraypurkki: lieriö, valkoinen olka, musta suutin ja värillinen korkki/raita.
func _purkki(col: Color) -> Node3D:
	var n := Node3D.new()
	B.mesh(n, B.cyl(0.032, 0.032, 0.17, 12), Vector3.ZERO, Color(0.85, 0.86, 0.88))
	B.mesh(n, B.cyl(0.033, 0.033, 0.09, 12), Vector3(0, -0.01, 0), col)
	B.mesh(n, B.cyl(0.02, 0.031, 0.03, 12), Vector3(0, 0.1, 0), Color(0.88, 0.88, 0.9))
	B.mesh(n, B.cyl(0.009, 0.009, 0.02, 8), Vector3(0, 0.124, 0), Color(0.1, 0.1, 0.1))
	return n


## Tägin tekstuuri: kuplakirjaimet "KAJAANI ROC" (kesken), mustat ääriviivat, valumat ja sydän "J+T".
## Decal ei hyväksy ViewportTexturea: odotetaan piirto ja kopioidaan kuvaksi.
func _tagi_kuvaksi(tex: ViewportTexture) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if _decal == null or not is_instance_valid(_decal):
		return
	_decal.texture_albedo = ImageTexture.create_from_image(tex.get_image())


func _tagi_tekstuuri() -> ViewportTexture:
	var vp := SubViewport.new()
	vp.size = Vector2i(680, 300)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cv := Control.new()
	cv.size = Vector2(680, 300)
	cv.draw.connect(func() -> void:
		var f := ThemeDB.fallback_font
		var txt := "KAJAANI ROC"
		var x := 24.0
		for i in txt.length():
			var ch := txt[i]
			var y := 120.0 + sin(i * 1.3) * 8.0
			cv.draw_string_outline(f, Vector2(x, y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 92, 18, Color(0.05, 0.05, 0.08))
			cv.draw_string(f, Vector2(x, y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 92, SPRAY_COL if i % 2 == 0 else SPRAY_COL.lightened(0.25))
			if i % 3 == 1:  # valuma
				cv.draw_line(Vector2(x + 22, y + 8), Vector2(x + 22, y + 30 + (i % 4) * 9), SPRAY_COL.darkened(0.1), 5.0)
			x += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 92).x + 6.0
		# Sydän (vähän vino) ja J+T sisällä.
		var c := Vector2(470, 220)
		var pts := PackedVector2Array()
		for k in 40:
			var t := k * TAU / 40.0
			pts.append(c + Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) * 4.2)
		pts.append(pts[0])
		cv.draw_polyline(pts, Color(0.2, 0.55, 0.95), 9.0)
		cv.draw_string(f, c + Vector2(-48, 20), "J+T", HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Color(0.2, 0.55, 0.95))
		cv.draw_line(c + Vector2(-80, 64), c + Vector2(-82, 90), Color(0.2, 0.55, 0.95), 5.0))
	vp.add_child(cv)
	_root.add_child(vp)
	return vp.get_texture()


func tick_kajaani(e: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null or not k.built:
		return
	if _root == null or not is_instance_valid(_root):
		_rakenna(k)
	var w: Node3D = k.walker
	var wp: Vector3 = k.mopo.position if k.riding else w.position
	var c := lk(0.0, -20.0)
	var near := Vector2(wp.x - c.x, wp.z - c.y).length() < NAKYY_R
	_root.visible = near
	if not near:
		return
	var dt: float = game.get_process_delta_time()
	_t += dt
	var d: int = game.day
	var paikalla := teinit_paikalla()
	if paikalla and tagi_day < 0:
		tagi_day = d
	# Tägi: näkyy maalauspäivästä; ratkaisun jälkeisenä päivänä haalistunut, sitten pesty.
	var alpha := 0.0
	if tagi_day >= 0 and d >= tagi_day:
		alpha = 1.0
		if ratkaisu != "" and d > ratkaisu_day:
			alpha = 0.4 if d == ratkaisu_day + 1 else 0.0
	_decal.visible = alpha > 0.0
	_decal.modulate = Color(1, 1, 1, alpha)
	# Teinit: maalaus tai poistuminen.
	for ch: Node3D in _teinit:
		ch.visible = paikalla
	var jani: Node3D = _teinit[0]
	_spray.emitting = paikalla and _lahto < 0.0
	if _spray.emitting:
		# Käsi ylös muuria kohti (hahmon avaruus, −Z eteen, +X oikealle) ja heilutus puolelta toiselle kuin maalatessa.
		var hand := Vector3(0.18 + sin(_t * 2.3) * 0.16, 1.38 + sin(_t * 1.1) * 0.08, -0.5)
		jani.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", hand, Vector3(0.6, 1.1, 0.1))
		var can: Node3D = _cans[0]
		_spray.global_position = can.global_position + Vector3(0, 0.11, 0)
		var into := Vector3(LINNA_AY.x, 0, LINNA_AY.y)
		_spray.global_basis = Basis.looking_at(k.global_basis * into, Vector3.UP)
		_sfx_t -= dt
		if _sfx_t <= 0.0:
			_sfx_t = randf_range(1.6, 2.6)
			Sfx.play_at(_spray.global_position, "spray" if randf() < 0.7 else "rattle", -8.0)
	if _lahto >= 0.0:
		_lahto += dt
		var away := Vector3(-LINNA_AY.x, 0, -LINNA_AY.y) * 0.4 + Vector3(-LINNA_AX.x, 0, -LINNA_AX.y)
		for ch: Node3D in _teinit:
			if ch.get_meta("anim", "") != "Walk":
				ch.set_meta("anim", "Walk")
				ch.clear_ik()
				ch.play("Sprint" if ratkaisu == "poliisi" else "Walk", 0.2)
				ch.rotation.y = B.yaw_to(away)
			ch.position += away.normalized() * dt * (4.5 if ratkaisu == "poliisi" else 1.3)
			ch.position.y = k.h(ch.position.x, ch.position.z)
	_pullo.visible = pullo_maassa
	_hilma.visible = hilma_paikalla() or _kahvit_kaynnissa
	if hilma_torkkuu() and not _kahvit_kaynnissa:
		_hkupla.text = "Zzz..." if fmod(_t, 4.0) < 3.0 else ""
	elif _hkupla.text != "" and fmod(_t, 7.0) < dt and not _kahvit_kaynnissa:  # välianimaation repliikki pysyy
		_hkupla.text = ""
	if _peli != null or _kahvit_kaynnissa:
		return
	if paikalla and ratkaisu == "" and fmod(_t, 9.0) < dt and _hilma.visible:
		_hkupla.text = ["Pentelit!", "Hyi olkoon!", "Linnaan asti!"].pick_random()
	if game._talk_box.is_open() or k.riding or game._hint.text != "":
		return
	if pullo_maassa and Vector2(wp.x - _pullo.position.x, wp.z - _pullo.position.z).length() < 1.4:
		game._hint.text = "%s Nosta spraypullo" % Settings.cap("interact")
		if e and Engine.get_process_frames() != game._talk_end_frame:
			pullo_maassa = false
			pullo_repussa = true
			Sfx.play("rattle", -6.0)
			game._show_message("Spraypullo, pinkki. Kuula kalisee. Puolet jäljellä.", 3.0)
		return
	var mp := lk(MAALAUS_U, SEINA_V - 0.8)
	if not maalattu and pullo_repussa and Vector2(wp.x - mp.x, wp.z - mp.y).length() < 1.6:
		if hilma_paikalla() and not hilma_torkkuu():
			game._hint.text = "Hilma istuu penkillä hereillä ja katsoo tänne. Ei nyt."
			return
		game._hint.text = "%s Maalaa salaa muuriin" % Settings.cap("interact")
		if e and Engine.get_process_frames() != game._talk_end_frame:
			maalaa()
		return
	if _hilma.visible and not hilma_torkkuu() and Vector2(wp.x - _hilma.global_position.x + k.global_position.x, wp.z - _hilma.global_position.z + k.global_position.z).length() < PUHE_R:
		game._talk_hint("hilma", _hilma, true)
		return
	if paikalla and _lahto < 0.0 and Vector2(wp.x - jani.position.x, wp.z - jani.position.z).length() < PUHE_R + 0.6:
		game._talk_hint("teinit", jani, true)


func lahde(miten: String) -> void:
	ratkaisu = miten
	ratkaisu_day = game.day
	if miten != "kokeilu":
		_lahto = 0.0
	if miten == "poliisi":
		pullo_maassa = true


# --- Puhe ----------------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	match who:
		"hilma":
			game.tilat.first("spray_hilma", 0.1)
			if ratkaisu != "" and ratkaisu != "kokeilu" and palkittu:
				return HILMA_RAUHA.pick_random()
			if teinit_paikalla() and ratkaisu == "" and not tehtava:
				return HILMA_EKA
			return HILMA_HELLO.pick_random()
		"teinit":
			(_teinit[0] as Node3D).play("Idle_Talking", 0.3)
			return TEINI_HELLO.pick_random()
	return ""


func options(who: String, o: Array) -> void:
	match who:
		"hilma":
			var paikalla := teinit_paikalla() and ratkaisu == ""
			if paikalla and not tehtava:
				o.append(game._opt("sp_tehtava", "Mää voin käydä sanomassa niille", true, "", true))
			if ratkaisu != "" and not palkittu:
				o.append(game._opt("sp_kerro", "Ne lopetti", ratkaisu != "kokeilu", "Hilma näki, että sinä maalasit itse", true))
			o.append(game._opt("sp_linna", "Kertokaa linnasta"))
		"teinit":
			if ratkaisu != "":
				return  # asia on jo ratkaistu: toista ratkaisua (ja Hilman palkintoa kokeilun jälkeen) ei voi valita
			o.append(game._opt("sp_asia", "Tää on 1600-luvun linna. Lopettakaa.", true, "", true))
			o.append(game._opt("sp_poliisi", "Poliisi tulee!"))
			if tehtava:
				o.append(game._opt("sp_mummo", "Mummo tuolla penkillä käski lopettaa"))
			o.append(game._opt("sp_kokeilu", "Saanko mää kokeilla?"))


func choose(id: String) -> bool:
	if not id.begins_with("sp_"):
		return false
	if id in ["sp_asia", "sp_poliisi", "sp_mummo", "sp_kokeilu"] and ratkaisu != "":
		return true
	match id:
		"sp_tehtava":
			tehtava = true
			game.tilat.first("spray_tehtava", 0.1)
			game._talk_box.reply("Mene sie sanomaan niille. Minä en jaksa kävellä sinne asti, polvet ei kestä portaita. " +
				"Pullaa on tuliaisiksi, kun tuut takasin.", game._talk_options(), "Tehtävä: käske teinit lopettamaan (raunioiden etelämuuri).")
		"sp_linna":
			game._talk_box.reply("Kerrotaan, että linnaa rakennettiin kakskymmentä vuotta, ja venäläiset räjäytti sen isonvihan aikaan. " +
				"Minä kävin siellä koululaisena retkellä. Silloin ei kukaan töhriny. Opettaja olis vetäny korvasta.", game._talk_options(), "")
		"sp_kerro":
			if ratkaisu == "kokeilu":
				game._talk_box.reply("Kyllä minä näin! Sie maalasit itekin! Ei tipu pullaa semmosille.", game._talk_options(), "")
				return true
			palkittu = true
			game._eat(0.25)
			game.food["pulla"] = int(game.food.get("pulla", 0)) + 1
			game.mielihyva = clampf(game.mielihyva + 3.0, 0.0, 100.0)
			var info := "Korvapuusti ja termarikahvi. Toinen pulla repussa."
			if game.tilat.first("spray_pulla", 0.4):
				game.maine = clampf(game.maine + MAINE, 0.0, 100.0)
				info += " Maine +1."
			Sfx.palaute("onnistuminen")
			game._talk_box.close()
			kahvit.call_deferred(info)
		"sp_asia":
			lahde("asia")
			game._talk_box.reply("Jani: \"Joo joo... mennään Kauppakadulle.\" Tiina-Mari mutisee jotain linnoista ja painaa purkin taskuun.",
				game._talk_options(), "Teinit lähtevät. Kerro Hilmalle.")
		"sp_poliisi":
			lahde("poliisi")
			game._talk_box.reply("\"POLIISI?!\" Purkit kalisee, ja teinit pinkovat sillalle. Yksi spraypullo jää nurmelle.",
				game._talk_options(), "Teinit pakenivat. Kerro Hilmalle.")
		"sp_mummo":
			lahde("mummo")
			game._talk_box.reply("Jani: \"Ai Hilma? Se on mun mummo.\" Jani punastuu korviaan myöten. \"...Älä kerro sille, että mää olin " +
				"tässä.\" Kerrot kuitenkin.", game._talk_options(), "Teinit lähtevät nolona. Kerro Hilmalle.")
		"sp_kokeilu":
			lahde("kokeilu")
			pullo_repussa = true
			var info := "Sait spraypullon."
			if game.tilat.first("spray_kokeilu", 0.0):
				game.maine = clampf(game.maine - MAINE, 0.0, 100.0)
				info += " Maine −1. Hilma näki kaiken penkiltä."
			Sfx.play("rattle", -6.0)
			game._talk_box.reply("Tiina-Mari: \"No ota. Pinkki on paras.\" Kirjoitat C:n ROC:n perään. Penkiltä kuuluu huuto.",
				game._talk_options(), info)
	return true


# --- Kahvit (välianimaatio) ja salainen maalaus (#76) ----------------------------------------------------------------

const KAHVI_REPLIIKIT := {"asia": "Sanoit suoraan. Niin pitääki.", "poliisi": "Poliisi! Hih, kylläpä juoksivat.",
	"mummo": "Vai Jani se oli. Minun Jani! No, sille minä soitan vielä illalla."}


## Pelaaja istuu Hilman viereen, Hilma kaataa termarista kahvit ja tarjoaa korvapuustin, juttelee ja torkahtaa. Kamera
## penkin edessä; lopuksi kamera kääntyy muuria kohti (spraypullo). Kävelijä piilossa, oma istuva hahmo penkillä.
func kahvit(info := "") -> void:
	var k: Node3D = game.kajaani
	if _kahvit_kaynnissa or _bench == null:
		return
	_kahvit_kaynnissa = true
	kahvi_day = game.day
	k.walker.controls_enabled = false
	k.walker.visible = false
	k.busy = true
	game._hud.visible = false
	var me := Looks.make(_bench, Looks.player())
	me.play("Sitting_Idle", 0.0)
	Pose.seat(me, Vector3(0, 0, 1), Vector3(0.3, 0.48, 0.0))
	Pose.feet_to_floor(me, 0.0, Vector3(0, 0, 1))
	_kahvi_me = me
	var mkupla := B.bubble(me, Vector3(0, 1.55, 0), Color.WHITE, 0.7)
	var kuppi := func(parent: Node3D, bone: String) -> Node3D:
		var c := Node3D.new()
		B.mesh(c, B.cyl(0.04, 0.032, 0.07, 12), Vector3.ZERO, Color(0.85, 0.85, 0.85))  # termarin kuppi
		B.mesh(c, B.cyl(0.036, 0.036, 0.004, 12), Vector3(0, 0.03, 0), Color(0.25, 0.14, 0.07))  # kahvi
		(parent as Node3D).attach(bone, c, Vector3(0, -0.04, 0.05))
		return c
	var hk: Node3D = kuppi.call(_hilma, "hand_r")
	var mk: Node3D = kuppi.call(me, "hand_r")
	var pulla := Node3D.new()
	B.mesh(pulla, B.sphere(0.045, 10), Vector3.ZERO, Color(0.8, 0.55, 0.28)).scale = Vector3(1.3, 0.6, 1.1)
	B.mesh(pulla, B.sphere(0.02, 6), Vector3(0, 0.02, 0), Color(0.6, 0.35, 0.15)).scale = Vector3(1.4, 0.5, 1.0)
	me.attach("hand_l", pulla, Vector3(0, -0.05, 0.04))
	var cam := Camera3D.new()
	cam.fov = 45.0
	cam.far = 2000.0
	_root.add_child(cam)
	var prev: Camera3D = game.get_viewport().get_camera_3d()
	cam.current = true
	var fade := CanvasLayer.new()
	fade.layer = 20
	var cr := ColorRect.new()
	cr.color = Color(0, 0, 0, 1)
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.add_child(cr)
	game.add_child(fade)
	var bt: Transform3D = _bench.transform
	var front: Vector3 = bt.basis.z
	var side: Vector3 = bt.basis.x
	var mid: Vector3 = bt.origin + Vector3(0, 0.85, 0)
	var wall := lk(MAALAUS_U, SEINA_V)
	var wall3 := Vector3(wall.x, k.h(wall.x, wall.y) + 1.4, wall.y)
	var vuorot := [
		[0.0, "hilma", "Istu tähän viereen. Kahvi on vielä kuumaa, termari pittää."],
		[3.2, "me", "Kiitos."],
		[5.0, "hilma", "Korvapuusti on Pekka Heikkisen leipomosta. Ota, ota."],
		[8.2, "hilma", KAHVI_REPLIIKIT.get(ratkaisu, "Kiitos, nuori.")],
		[11.4, "hilma", "Pittää vähän... levätä silmiä... ihan hetki vaan..."],
		[14.2, "hilma", "Zzz..."],
		[15.8, "me", "..."],
	]
	var t := 0.0
	var vi := 0
	var dur := 19.5
	while t < dur:
		var dt: float = game.get_process_delta_time()
		t += dt
		cr.color.a = clampf(1.0 - t / 0.8, 0.0, 1.0) if t < 2.0 else clampf((t - (dur - 0.9)) / 0.9, 0.0, 1.0)
		while vi < vuorot.size() and t >= float(vuorot[vi][0]):
			var who: String = vuorot[vi][1]
			_hkupla.text = vuorot[vi][2] if who == "hilma" else ""
			mkupla.text = vuorot[vi][2] if who == "me" else ""
			vi += 1
		hk.visible = t < 14.0  # Hilma laskee kupin syliin ja torkahtaa
		pulla.visible = t < 9.5
		if t < 15.5:
			var a := t / 15.5
			var pos: Vector3 = mid + front * lerpf(2.8, 2.0, a) + side * lerpf(0.9, 0.4, a) + Vector3(0, lerpf(0.5, 0.35, a), 0)
			cam.look_at_from_position(_root.to_global(pos), _root.to_global(mid + Vector3(0, -0.05, 0)))
		else:
			# Pelaajan katse: kamera kääntyy muuria kohti.
			var b := clampf((t - 15.5) / 2.0, 0.0, 1.0)
			var from: Vector3 = mid + front * 2.0 + side * 0.4 + Vector3(0, 0.35, 0)
			var to := (mid - Vector3(0, 0.05, 0)).lerp(wall3, b * b * (3.0 - 2.0 * b))
			cam.look_at_from_position(_root.to_global(from.lerp(bt.origin + side * 0.8 + front * 0.15 + Vector3(0, 1.6, 0), b)), _root.to_global(to))
		await game.get_tree().process_frame
	if not pullo_repussa:
		pullo_maassa = true  # teineiltä jäänyt purkki nurmella muurin vieressä
	_pullo.visible = pullo_maassa
	mkupla.text = ""
	me.queue_free()
	hk.queue_free()
	cam.queue_free()
	if prev != null and is_instance_valid(prev):
		prev.current = true
	var w: Node3D = k.walker
	var sp: Vector3 = bt.origin + front * 1.2 + side * 0.5
	w.position = Vector3(sp.x, k.h(sp.x, sp.z) + 0.2, sp.z)
	w.rotation.y = B.yaw_to(wall3 - sp)
	w.visible = true
	w.controls_enabled = true
	k.busy = false
	k.block_interact()
	game._hud.visible = true
	_kahvit_kaynnissa = false
	var create := create_fade_out(fade, cr)
	create.call()
	game._show_message(("%s " % info if info != "" else "") + "Hilma torkahti penkille. " +
		("Repussa kalisee spraypullo" if pullo_repussa else "Muurin vieressä nurmella on teineiltä jäänyt spraypullo") +
		", ja linnan muurissa on vielä tyhjää tilaa...", 6.0)


func create_fade_out(fade: CanvasLayer, cr: ColorRect) -> Callable:
	return func() -> void:
		var tw := fade.create_tween()
		tw.tween_property(cr, "color:a", 0.0, 0.8)
		tw.tween_callback(fade.queue_free)


## Salainen maalaus: minipeli muurin edessä (spray_game.gd).
func maalaa() -> void:
	var k: Node3D = game.kajaani
	if _peli != null or maalattu:
		return
	var g: Node3D = SprayGame.new()
	var c := lk(MAALAUS_U, SEINA_V)
	g.wall_c = Vector3(c.x, k.h(c.x, c.y), c.y)
	var mp := lk(MAALAUS_U, SEINA_V - 0.7)
	g.wall_c.y = k.h(mp.x, mp.y)
	g.xax = Vector3(LINNA_AX.x, 0, LINNA_AX.y)
	g.out = Vector3(-LINNA_AY.x, 0, -LINNA_AY.y)
	g.hilma_on = hilma_torkkuu()
	g.drunk = game.tilat.value("humala")
	g.finished.connect(_maalattu)
	k.walker.controls_enabled = false
	k.walker.visible = false
	k.busy = true
	game._hud.visible = false
	CamCtl.free_mouse = true
	game.tilat.first("spray_maalaus", 0.0)
	_peli = g
	_root.add_child(g)


func _maalattu(ok: bool, r: Dictionary) -> void:
	_peli = null
	var k: Node3D = game.kajaani
	k.walker.visible = true
	k.walker.controls_enabled = true
	k.busy = false
	k.block_interact()
	game._hud.visible = true
	CamCtl.free_mouse = false
	if r.kiinni:
		kiinni += 1
		herannyt_day = game.day
		var t := "Hilma heräsi ja näki kaiken. Häpeä polttaa korvissa."
		if game.tilat.first("spray_kiinni", 0.0):
			game.maine = clampf(game.maine - MAINE, 0.0, 100.0)
			t += " Maine −1."
		_hkupla.text = "Hävetkää!"
		game._show_message(t + " Hilma on nyt hereillä: yritä joskus, kun penkki on tyhjä.", 5.0)
		return
	if not ok:
		game._show_message("Taideteos jäi kesken. Liitujälki odottaa muurissa.", 3.0)
		return
	maalattu = true
	mulkku_pts = r.pisteet
	mulkku_drips = r.valumat
	_mulkku.texture_albedo = null
	_paivita_mulkku()
	game.mielihyva = clampf(game.mielihyva + 6.0, 0.0, 100.0)
	game._advance_clock(15.0)
	var t := "Legendaarinen hetki: Kajaanin linnan muurissa on nyt mulkku (sotkua %d %%). Mielihyvä +6." % int(r.sotku * 100.0)
	game.tilat.first("spray_mulkku", 0.5)
	game._show_message(t, 6.0)
	game._ending("linnan_mulkku")


func tavarat() -> Array:
	if pullo_repussa:
		return [["spray", "Spraypullo", "Pinkki, puoliksi täynnä. Kuula kalisee."]]
	return []


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_spray", "tila", {"tehtava": 1 if tehtava else 0, "ratkaisu": ratkaisu, "ratkaisu_day": ratkaisu_day,
		"palkittu": 1 if palkittu else 0, "tagi_day": tagi_day, "pullo_maassa": 1 if pullo_maassa else 0,
		"pullo_repussa": 1 if pullo_repussa else 0, "kahvi_day": kahvi_day, "herannyt_day": herannyt_day,
		"maalattu": 1 if maalattu else 0, "kiinni": kiinni})
	cfg.set_value("rikos_spray", "mulkku", [mulkku_pts, mulkku_drips])


func load_from(cfg: ConfigFile) -> void:
	var d: Dictionary = cfg.get_value("rikos_spray", "tila", {})
	tehtava = int(d.get("tehtava", 0)) == 1
	ratkaisu = str(d.get("ratkaisu", ""))
	ratkaisu_day = int(d.get("ratkaisu_day", -1))
	palkittu = int(d.get("palkittu", 0)) == 1
	tagi_day = int(d.get("tagi_day", -1))
	pullo_maassa = int(d.get("pullo_maassa", 0)) == 1
	pullo_repussa = int(d.get("pullo_repussa", 0)) == 1
	kahvi_day = int(d.get("kahvi_day", -1))
	herannyt_day = int(d.get("herannyt_day", -1))
	maalattu = int(d.get("maalattu", 0)) == 1
	kiinni = int(d.get("kiinni", 0))
	var m: Array = cfg.get_value("rikos_spray", "mulkku", [PackedInt32Array(), PackedInt32Array()])
	mulkku_pts = m[0]
	mulkku_drips = m[1]
	if _mulkku != null:
		_mulkku.texture_albedo = null
	_paivita_mulkku()


# --- Testi: --scene=spray -------------------------------------------------------------------------------------------

var _vikoja := 0


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA spray: " + t)


func _tf(n: int) -> void:
	for i in n:
		await game.get_tree().process_frame


func _kuva(suffix: String) -> void:
	var path := "user://spray%s.png" % suffix
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			path = a.substr(7).replace(".png", "%s.png" % suffix)
	await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png(path)
	print("SPRAY kuva " + path)


func _lahikuva(suffix: String, from: Vector3, at: Vector3, fov := 45.0) -> void:
	var prev: Camera3D = game.get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.far = 3000.0
	game.add_child(cam)
	cam.fov = fov
	cam.look_at_from_position(from, at)
	cam.make_current()
	await _tf(4)
	await _kuva(suffix)
	cam.queue_free()
	if prev != null:
		prev.make_current()


func _siirra(at_local: Vector3, look_local: Vector3) -> void:
	var k: Node3D = game.kajaani
	var w: Node3D = k.walker
	w.position = Vector3(at_local.x, k.h(at_local.x, at_local.z) + 0.3, at_local.z)
	var d := look_local - at_local
	d.y = 0.0
	w.rotation.y = B.yaw_to(d)
	w.velocity = Vector3.ZERO
	for i in 8:
		await game.get_tree().physics_frame
	await _tf(3)


func _nollaa() -> void:
	tehtava = false
	ratkaisu = ""
	ratkaisu_day = -1
	palkittu = false
	tagi_day = -1
	pullo_maassa = false
	pullo_repussa = false
	_lahto = -1.0
	if not _teinit.is_empty():
		var k: Node3D = game.kajaani
		var spots := [Vector2(TAGI_U - 0.2, SEINA_V - 0.85), Vector2(TAGI_U + 2.3, SEINA_V - 1.8)]
		var fwd3 := Vector3(LINNA_AY.x, 0, LINNA_AY.y)
		for i in 2:
			var ch: Node3D = _teinit[i]
			var p := lk(spots[i].x, spots[i].y)
			ch.position = Vector3(p.x, k.h(p.x, p.y), p.y)
			ch.rotation.y = B.yaw_to(fwd3 if i == 0 else (fwd3 - Vector3(LINNA_AX.x, 0, LINNA_AX.y) * 0.8))
			ch.set_meta("anim", "")
			ch.play("Idle", 0.0)


func testi(_arg: String) -> void:
	_vikoja = 0
	maalattu = false
	kahvi_day = -1
	herannyt_day = -1
	kiinni = 0
	for f in ["spray_hilma", "spray_tehtava", "spray_pulla", "spray_kokeilu", "spray_kiinni", "spray_mulkku"]:
		game.tilat.firsts.erase(f)
	var tw := 0
	while (game.cutscene.busy or game.state != "ulkona") and tw < 600:
		await game.get_tree().process_frame
		tw += 1
	game.day = 3  # pariton: maalauspäivä
	game.clock_min = 16.0 * 60.0
	game._ensure_kajaani()
	game.kajaani.ensure_built()
	game._enter_kajaani()
	await _tf(30)
	var k: Node3D = game.kajaani
	_nollaa()
	var tp := lk(TAGI_U, SEINA_V - 6.0)
	await _siirra(Vector3(tp.x, 0, tp.y), Vector3(lk(TAGI_U, SEINA_V).x, 0, lk(TAGI_U, SEINA_V).y))
	await _tf(20)
	if _root == null:
		_vika("ei rakennettu")
		return
	if not teinit_paikalla():
		_vika("teinit eivät ole paikalla to klo 16")
	var hp: Vector3 = k.to_local(_hilma.global_position)
	var jp: Vector3 = (_teinit[0] as Node3D).position
	await _tf(10)
	print("SPRAY Hilma %s (vesi %s), Jani %s (vesi %s), etäisyys %.0f m" % [hp.round(), k.is_water(hp.x, hp.z), jp.round(),
		k.is_water(jp.x, jp.z), Vector2(hp.x - jp.x, hp.z - jp.z).length()])
	if k.is_water(hp.x, hp.z) or k.is_water(jp.x, jp.z):
		_vika("hahmo vedessä")
	var wall := k.to_global(Vector3(lk(TAGI_U, SEINA_V).x, k.h(lk(TAGI_U, SEINA_V).x, lk(TAGI_U, SEINA_V).y) + 1.5, lk(TAGI_U, SEINA_V).y))
	var outv := k.global_basis * Vector3(-LINNA_AY.x, 0, -LINNA_AY.y)
	var side := k.global_basis * Vector3(LINNA_AX.x, 0, LINNA_AX.y)
	await _lahikuva("_01_teinit", wall + outv * 6.5 + side * 3.5 + Vector3(0, 0.3, 0), wall + outv * 1.0 - Vector3(0, 0.3, 0), 55.0)
	await _lahikuva("_02_tagi", wall + outv * 4.5 - side * 0.6, wall, 50.0)
	var jg: Vector3 = (_teinit[0] as Node3D).global_position
	await _lahikuva("_03_lahikuva", jg + outv * 1.6 - side * 1.2 + Vector3(0, 1.6, 0), jg + Vector3(0, 1.3, 0) - outv * 0.5, 50.0)
	var hg := _hilma.global_position
	var hf := (_hilma.get_parent() as Node3D).global_basis.z
	await _lahikuva("_04_hilma", hg + hf * 2.8 + Vector3(0, 1.3, 0) + (_hilma.get_parent() as Node3D).global_basis.x * 1.0, hg + Vector3(0, 0.7, 0), 45.0)
	await _lahikuva("_05_hilma_ylhaalta", hg + hf * 0.6 + Vector3(0, 3.0, 0), hg + Vector3(0, 0.4, 0), 50.0)
	await _lahikuva("_06_maisema", hg + hf * -3.0 + Vector3(0, 3.0, 0), wall, 50.0)
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var lapi := 0
	for ch: Node3D in _teinit + [_hilma]:
		lapi += Asento.solids(ch, k, 2.0)
	if lapi > 0:
		_vika("läpimenoja %d" % lapi)
	# Kulku: Hilma antaa tehtävän, neljä ratkaisua (nollaus välissä), palkkio.
	var hl: Vector3 = k.to_local(hg + hf * 1.2)
	await _siirra(hl, k.to_local(hg))
	await _tf(4)
	print("SPRAY vihje Hilman luona '%s'" % game._hint.text)
	game._talk_open("hilma", _hilma)
	await _tf(4)
	game._talk_choose("sp_tehtava")
	await _tf(2)
	game._talk_box.close()
	if not tehtava:
		_vika("tehtävää ei saatu")
	for miten in ["kokeilu", "asia", "poliisi", "mummo"]:
		var keep_t := tehtava
		_nollaa()
		tehtava = keep_t
		game.tilat.firsts.erase("spray_pulla")
		var maine0: float = game.maine
		await _siirra(jp + Vector3(-LINNA_AY.x, 0, -LINNA_AY.y) * 1.8, jp)
		await _tf(4)
		game._talk_open("teinit", _teinit[0])
		await _tf(3)
		game._talk_choose("sp_" + miten)
		await _tf(3)
		game._talk_box.close()
		await _tf(80)
		if miten == "poliisi":
			if not pullo_maassa:
				_vika("pullo ei jäänyt maahan")
			await _lahikuva("_08_pullo", _pullo.global_position + outv * 2.0 + Vector3(0, 1.2, 0), _pullo.global_position, 45.0)
			await _siirra(_pullo.position + Vector3(0.5, 0, 0.3), _pullo.position)
			await _tf(4)
			print("SPRAY pullovihje '%s'" % game._hint.text)
			if not game._hint.text.contains("spraypullo"):
				_vika("pullon nostovihje puuttuu")
		if miten == "asia":
			await _lahikuva("_07_lahtevat", wall + outv * 7.0 + side * 4.0 + Vector3(0, 1.2, 0), wall + outv * 2.0 - side * 3.0 - Vector3(0, 0.8, 0), 60.0)
		if miten != "kokeilu" and (_teinit[0] as Node3D).visible and _lahto < 9.0:
			pass
		await _siirra(hl, k.to_local(hg))
		game._talk_open("hilma", _hilma)
		await _tf(3)
		game._talk_choose("sp_kerro")
		await _tf(3)
		game._talk_box.close()
		if miten != "kokeilu":
			# Kahvit-välianimaatio: kuvat ensimmäisestä, muut odotetaan loppuun.
			var tt := 0.0
			var shots := {1.5: "_10_kahvit_alku", 6.0: "_11_kahvit_pulla", 12.0: "_12_kahvit_torkku", 17.3: "_13_kahvit_muuri"} if miten == "asia" else {}
			while (_kahvit_kaynnissa or tt < 0.5) and tt < 30.0:
				for at: float in shots.keys():
					if tt < at and tt + game.get_process_delta_time() >= at:
						await _kuva(shots[at])
						if at == 6.0:
							var Asento2: GDScript = load("res://tools/testit/asento.gd")
							var lp2: int = Asento2.solids(_kahvi_me, game.kajaani, 2.0) + Asento2.solids(_hilma, game.kajaani, 2.0)
							print("SPRAY kahvit läpimenot %d" % lp2)
							if lp2 > 0:
								_vika("kahvit: läpimenoja %d" % lp2)
				tt += game.get_process_delta_time()
				await game.get_tree().process_frame
			if _kahvit_kaynnissa or not hilma_torkkuu():
				_vika("%s: kahvit eivät päättyneet tai Hilma ei torku" % miten)
		print("SPRAY %s -> palkittu %s, maine %.0f -> %.0f" % [miten, palkittu, maine0, game.maine])
		if miten == "kokeilu" and (palkittu or game.maine != maxf(0.0, maine0 - MAINE)):  # uusi peli alkaa maineesta 0
			_vika("kokeilu: palkinto tai maine väärin")
		if miten != "kokeilu" and not palkittu:
			_vika("%s: pullaa ei saatu" % miten)
		if miten == "asia" and game.maine != maine0 + MAINE:
			_vika("ensimmäinen pulla ei antanut mainetta")
	var bx := (_hilma.get_parent() as Node3D).global_basis.x
	_hkupla.text = "Ota toinenki pulla!"
	await _lahikuva("_09_palkkio", hg + hf * 2.2 - bx * 2.2 + Vector3(0, 1.4, 0), hg + Vector3(0, 0.8, 0), 50.0)
	# Salainen maalaus: Hilma torkkuu, purkki repussa, vihje muurilla, minipeli, kiinnijäänti ja valmis teos.
	pullo_maassa = false
	pullo_repussa = true
	var mpv := lk(MAALAUS_U, SEINA_V - 1.0)
	var mw := lk(MAALAUS_U, SEINA_V)
	await _siirra(Vector3(mpv.x, 0, mpv.y), Vector3(mw.x, 0, mw.y))
	await _tf(4)
	print("SPRAY maalausvihje '%s'" % game._hint.text)
	if not game._hint.text.contains("Maalaa"):
		_vika("maalauksen vihje puuttuu")
	maalaa()
	await _tf(10)
	var g: Node3D = _peli
	g.test_spraying = true
	g.test_hilma_katsoo()
	await _tf(6)
	await _kuva("_14_kiinni")
	var wk := 0
	while _peli != null and wk < 400:
		await game.get_tree().process_frame
		wk += 1
	if _peli != null or kiinni != 1 or hilma_torkkuu():
		_vika("kiinnijäänti ei toiminut (kiinni %d)" % kiinni)
	await _tf(4)
	print("SPRAY kiinni: vihje '%s'" % game._hint.text)
	herannyt_day = -1  # Hilma torkahtaa uudestaan (testi)
	maalaa()
	await _tf(10)
	g = _peli
	await _kuva("_15_maalaus_alku")
	await g.test_trace(0.45)
	await _tf(3)
	await _kuva("_16_maalaus_puoli")
	await g.test_trace(1.0)
	var wt := 0
	while _peli != null and wt < 600:
		if wt == 40:
			await _kuva("_17_maalaus_valmis")
		await game.get_tree().process_frame
		wt += 1
	await _tf(5)
	print("SPRAY maalattu %s, pisteitä %d, valumia %d, legenda %s" % [maalattu, mulkku_pts.size() / 2, mulkku_drips.size() / 3,
		game.endings.counts.has("linnan_mulkku")])
	if not maalattu or mulkku_pts.size() < 40:
		_vika("maalaus ei valmistunut")
	var wg := k.to_global(Vector3(mw.x, k.h(mw.x, mw.y) + 1.45, mw.y))
	await _lahikuva("_18_mulkku", wg + outv * 4.5 + side * 1.2 + Vector3(0, 0.2, 0), wg, 50.0)
	await _lahikuva("_19_mulkku_kaukaa", wg + outv * 9.0 + Vector3(0, 1.6, 0), wg + side * 1.5, 55.0)
	# Tägi haalistuu seuraavana päivänä ja on pesty sitä seuraavana.
	game.day += 1
	await _tf(3)
	var a1: float = _decal.modulate.a
	game.day += 1
	await _tf(3)
	print("SPRAY tägi: haalistunut %.2f, pesty näkyy %s" % [a1, _decal.visible])
	if a1 > 0.6 or _decal.visible:
		_vika("tägi ei haalistu tai pesty")
	var cfg := ConfigFile.new()
	save_to(cfg)
	ratkaisu = ""
	load_from(cfg)
	maalattu = false
	mulkku_pts = PackedInt32Array()
	load_from(cfg)
	if ratkaisu != "mummo" or not maalattu or mulkku_pts.size() < 40 or not _mulkku.visible:
		_vika("tallennus ei säilynyt")
	print("SPRAY valmis, vikoja %d" % _vikoja)
