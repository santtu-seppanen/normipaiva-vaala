extends Node3D
## Helikopterikisa: pelaaja ja vastustajat seisovat alasti laiturilla kasvot järvelle, ja jokainen pyörittää lantiotaan.
## Paapelin laiturilla saunan jälkeen vastassa on Santtu (oletus), Keskimmäisen laiturilla Joni ja Esa (rikos/porukka.gd:
## vastustajat, repliikit, otsikko). Löysät sukuelimet (character.gd _drape_genitals) heiluvat fysiikalla, ja
## temppu mitataan peniksen kärjen liikkeestä (heilahdukset, kierrokset, pysähdys). Viisi temppua jojotemppujen tapaan:
## Heiluri, Tuulilasinpyyhin, Helikopteri, Kahdeksikko ja Torkku (+ tyylipiste Propellista). Kumpikin tekee tempun yhtä
## aikaa; vastustajien lantiota ohjaa tekoäly samalla fysiikalla ja mittauksella. Kukaan ei koske toiseen.
## Pelimaailmassa 3D:nä (main.gd _start_helikopteri lisää tämän mökin lapseksi laiturille, porukka.gd Keskimmäisen laiturille). Kamera laiturin päästä
## järven puolelta, rajaus laskettu (päät ruudun yläreunaan, polvet alareunaan). Ruudun päällä vain käyttöliittymä:
## tilanne, temppukortti, heiluntamittarit (kärjen rata ylhäältä) ja näppäinhatut (hint_bar.gd).
## Akselit: solmun -Z on ranta, +Z järvi; hahmot katsovat järvelle (+Z), kamera on niiden edessä. Hahmon omassa
## kehyksessä (pivot) eteen on -Z ja oikea +X. Rivi solmun X-akselilla: vastustajat vasemmalla (ruudun vasen), pelaaja
## oikealla. finished(me, muut, quit) = loppupisteet (muut vastustajien järjestyksessä).

signal finished(me: int, muut: Array, quit: bool)

const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Riemu := preload("res://scripts/riemu.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")

const AMP := 0.1  # lantion siirtymä (m) täydellä ohjauksella (heiluntatestiä isompi: temput näkyvät)
const TILT := 0.3  # lantion kallistus (rad) täydellä ohjauksella
const HIP_FOLLOW := 12.0  # lantion seuranta ohjaukseen (1/s)
const TEMPPU_AIKA := 8.0
const SEIS_T := 4.5  # Torkku: SEIS-huuto tempun alusta (s)
## Mittarin rajat: kärjen suunnan poikkeama lepoasennosta jänteenä (suhteessa pituuteen; 0,5 = n. 29°).
const A_MIN := 0.45  # heilahdus lasketaan, kun huippu ylittää tämän
const R_MIN := 0.3  # kierroskulma kertyy, kun kärki on näin kaukana kierron keskipisteestä
const KIER_ETEEN := 0.16  # kierron keskipiste lepoasennosta eteen
const A_BIG := 0.35  # Torkku: iso heilunta ennen SEIS-huutoa
const A_STILL := 0.1  # Torkku: pysähtynyt (kärjen heilunnan puolilaajuus 0,45 s:n ikkunassa)
const PROPELLI_HZ := 2.0  # Propelli: lantion kierrosta sekunnissa PROPELLI_AIKA:n ajan (tekoäly enintään 1,3)
const PROPELLI_AIKA := 2.0
const HZ_KIERTO := 1.1  # tekoälyn lantion kierrostahti ympyrätempuissa (penis seuraa ympyrää tätä tahtia)
const VS_C := [Color(0.45, 0.75, 1.0), Color(0.55, 0.92, 0.5)]  # vastustajien värit järjestyksessä
const ME_C := Color(1.0, 0.68, 0.3)
const VALI := 0.74  # hahmojen väli rivissä (m)
const RADAR_W := 205.0  # mittarisarake ruudun reunassa (px): kolmen hengen rajaus pitää hahmot sen sisäpuolella
const TEMPUT := [
	{"id": "heiluri", "nimi": "Heiluri", "ohje": "Lantio eteen ja taakse tasaisessa tahdissa.", "goal": 16, "yks": "heilahdusta"},
	{"id": "pyyhin", "nimi": "Tuulilasinpyyhin", "ohje": "Lantio sivulta sivulle.", "goal": 16, "yks": "heilahdusta"},
	{"id": "helikopteri", "nimi": "Helikopteri", "ohje": "Lantio ympyrää, aina samaan suuntaan.", "goal": 8, "yks": "kierrosta"},
	{"id": "kahdeksikko", "nimi": "Kahdeksikko", "ohje": "Kierros yhteen suuntaan, sitten toiseen, vuorotellen.", "goal": 4,
		"yks": "silmukkaa"},
	{"id": "torkku", "nimi": "Torkku", "ohje": "Iso heilunta, ja SEIS-huudosta pysäytys heti.", "goal": 1, "yks": ""},
]
## Repliikit (Santtu, Paapelin laituri); porukka.gd antaa omansa. Tempun jälkeen puhuu paras vastustaja.
const SANTTU_REPLIIKIT := {
	"alku": "Helikopterikisa! Viisi temppua, joutsenet tuomaroi. Häviäjä hakee kaljat.",
	"voittaa": ["Opettele, poika.", "Siinä näit, miten Paapelissa pyöritetään.", "Isän perintö, ei voi mitään.",
		"Kato ja opi. Ranteesta... siis lantiosta."],
	"haviaa": ["Ookko sää treenannu tätä salaa?", "No nyt kävi tuuri.", "Tuuli oli mulle vastainen.", "Mää annoin tasotusta."],
	"tasan": ["Tasan. Joutsenetkaan ei osaa päättää.", "Tasapeli. Kumpikin heilu ku viimestä päivää."],
	"loppu_voitto": "Myönnetään. Sää oot Paapelin helikopterikuningas. Mää haen kaljat.",
	"loppu_havio": "Paapelin helikopterikuningas puolusti titteliä. Kaljat, kiitos.",
	"loppu_tasan": "Tasapeli. Kumpikin hakee oman kaljansa.",
}


class Esiintyja:
	var nimi := ""
	var ch: Node3D
	var piv: Node3D
	var feet := {}
	var hip := Vector2.ZERO  # x = hahmon oikealle, y = hahmon eteen, -1..1
	var rest := Vector3.DOWN  # kärjen lepo suunta pivotin kehyksessä
	var rest_sum := Vector3.ZERO
	var e_f := Vector3.FORWARD
	var e_s := Vector3.RIGHT
	var d := Vector2.ZERO  # kärjen poikkeama lepoasennosta: x sivulle (oikea), y eteen
	var d_prev := Vector2.ZERO
	var trail := PackedVector2Array()
	var amp_buf: Array = []  # [aika, |d|]
	var count := 0
	var sgn := 0
	var peak := 0.0
	var peak_off := 0.0
	var acc := 0.0
	var phi := 0.0
	var want_dir := 0
	var big := false
	var stop_t := -1.0
	var peak_amp := 0.0
	var turn_ts: Array = []  # kärjen kierrosten ajat viimeiseltä PROPELLI_AIKA:lta (Propelli)
	var hip_acc := 0.0  # lantion kiertokulma yhteensä (rad, itseisarvoin)
	var hip_ph := NAN
	var hip_hist: Array = []  # [aika, hip_acc] viimeiseltä PROPELLI_AIKA:lta
	var ai_pre := false  # Kahdeksikko: tekoälyn lantio jo kääntynyt seuraavaan silmukkaan
	var propelli := false
	var score := 0
	var total := 0
	var ai_amp := 1.0
	var ai_hz := 1.6
	var ai_ph := 0.0
	var sparks: Array = []
	var juhlii := false  # lopputulos: kädet ovat riemulla (riemu.gd)
	var col := ME_C
	var r_max := 0.0
	var lepo_liike := 0.0  # kärjen heilunnan laajuus seistessä paikallaan (intron loppu)
	var liike_min := INF
	var n_all := 0
	var n_r := 0
	var kierto_abs := 0.0
	var huiput: Array = []  # heilahdusten huiput (kalibrointi, tulosrivi)


var player_look: Dictionary = {}
var santtu_look: Dictionary = {}
var vastustajat: Array = []  # [{"nimi", "look"}]; tyhjä = Santtu (santtu_look)
var repliikit: Dictionary = SANTTU_REPLIIKIT
var otsikko := "HELIKOPTERIKISA"
var drunk := 0.0
var autopilot := false  # testi: pelaajan lantiota ohjaa sama tekoäly kuin vastustajien (täysi taito)
var _me: Esiintyja
var _sa: Esiintyja  # ensimmäinen vastustaja (SEIS-huuto ja alkupuhe)
var _vs: Array = []  # vastustajat rivissä vasemmalta
var _xs: Array = []  # hahmojen x rivissä (vastustajat, sitten pelaaja)
var _cam: Camera3D
var _prev_cam: Camera3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _t := 0.0
var _pt := 0.0
var _phase := "intro"
var _ti := 0
var _say := ""
var _say_t := 0.0
var _say_e: Esiintyja
var _info := ""
var _mouse_t := 9.0
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _seis := false
var log_rivit: Array = []  # testiä varten: temppujen tulosrivit
var tulokset: Array = []  # testiä varten: [temppu, pelaajan pisteet, vastustajien pisteet...]


func _ready() -> void:
	add_to_group("esc_lopettaa")
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 50.0
	add_child(_cam)
	_cam.current = true
	if vastustajat.is_empty():
		vastustajat = [{"nimi": "Santtu", "look": santtu_look if not santtu_look.is_empty() else Looks.PLAYER}]
	var n := vastustajat.size() + 1
	for i in n:
		_xs.append((i - (n - 1) / 2.0) * VALI)
	for i in vastustajat.size():
		var v: Dictionary = vastustajat[i]
		var e := _make(v.nimi, v.look, _xs[i])
		e.col = VS_C[i % VS_C.size()]
		_vs.append(e)
	_sa = _vs[0]
	_me = _make("Sää", player_look if not player_look.is_empty() else Looks.player(), _xs[n - 1])
	_frame_cam()
	_cam.look_at_from_position(to_global(_eye), to_global(_look))
	_build_hud()
	_puhu(repliikit.alku, 3.6)


## Kaikki esiintyjät: vastustajat ja pelaaja.
func _kaikki() -> Array:
	return _vs + [_me]


## Hahmo omaan kehykseensä (pivot) kasvot järvelle (+Z): pivotin -Z on hahmon eteen.
func _make(nimi: String, look: Dictionary, x: float) -> Esiintyja:
	var e := Esiintyja.new()
	e.nimi = nimi
	e.piv = Node3D.new()
	e.piv.position = Vector3(x, 0, 0)
	e.piv.rotation.y = PI
	add_child(e.piv)
	e.ch = Looks.make(e.piv, look)
	e.ch.play.call_deferred("Idle", 0.0)
	return e


## Rajaus laskemalla: kokeillaan kameran korkeuksia, etäisyyksiä ja katsepisteitä hahmojen edessä (+Z) ja valitaan se,
## jossa korkein pää osuu ruudun yläreunaan (y 0,07), polvet alareunaan (0,97) ja rivin keskikohta keskelle. Kahdella
## hahmolla penis on noin 70 px. Kolmella keskimmäisen pää olisi temppukortin alla ja reunimmaiset mittarien alla: pää
## kortin alapuolelle (0,30) ja reunimmaisten kyynärpäät mittarisarakkeiden väliin (_radar_c); penis noin 55 px.
func _frame_cam() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	var best := INF
	for hi in 14:
		for di in 16:
			for li in 8:
				var eye := Vector3(0, 0.6 + hi * 0.08, 1.2 + di * 0.13)
				var look := Vector3(0, 0.7 + li * 0.06, 0)
				_cam.look_at_from_position(to_global(eye), to_global(look))
				var err := 0.0
				var ok := true
				var head := INF
				for x: float in _xs:
					for pt: Vector3 in [Vector3(x, 1.9, 0), Vector3(x, 0.48, 0)]:
						if _cam.is_position_behind(to_global(pt)):
							ok = false
					if ok:
						head = minf(head, _cam.unproject_position(to_global(Vector3(x, 1.9, 0))).y)
				if not ok:
					continue
				var knee := _cam.unproject_position(to_global(Vector3(0, 0.48, 0))).y
				var mid := _cam.unproject_position(to_global(Vector3(0, 0.9, 0))).x
				if _xs.size() <= 2:
					err = absf(head / size.y - 0.07) + absf(knee / size.y - 0.97) + absf(mid / size.x - 0.5)
				else:
					# Reunimmaisten kyynärpäät (0,5 m sivuun lantion korkeudella) mittarisarakkeiden väliin.
					var vasen := _cam.unproject_position(to_global(Vector3(_xs[0] - 0.5, 1.05, 0))).x / size.x
					var oikea := _cam.unproject_position(to_global(Vector3(_xs[-1] + 0.5, 1.05, 0))).x / size.x
					err = absf(head / size.y - 0.30) + absf(knee / size.y - 0.97) + absf(mid / size.x - 0.5) \
						+ (maxf(0.0, RADAR_W / size.x - vasen) + maxf(0.0, oikea - 1.0 + RADAR_W / size.x)) * 10.0
				if err < best:
					best = err
					_eye = eye
					_look = look


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	_hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and (ev as InputEventMouseMotion).relative.length() > 1.0:
		_mouse_t = 0.0


func _puhu(s: String, t := 2.6, kuka: Esiintyja = null) -> void:
	_say = s
	_say_t = t
	_say_e = kuka if kuka != null else _sa
	if _say_e != null:
		Ilmeet.repliikki(_say_e.ch, s)


func _temppu() -> Dictionary:
	return TEMPUT[mini(_ti, TEMPUT.size() - 1)]


func _process(delta: float) -> void:
	_t += delta
	_pt += delta
	_say_t -= delta
	_mouse_t += delta
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_end(true)
		return
	var skip := Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact")
	var tid: String = _temppu().id
	var me_t := Vector2.ZERO
	var ai_t := {}  # vastustaja -> lantion ohjaus
	match _phase:
		"intro":
			if _pt > 1.5:
				for e: Esiintyja in _kaikki():
					e.rest_sum += _tip_dir(e)
			if _pt > 3.6 or (skip and _pt > 1.8):
				for e: Esiintyja in _kaikki():
					var lo := Vector2(INF, INF)
					var hi := -lo
					for q: Vector2 in e.trail.slice(-30):
						lo = lo.min(q)
						hi = hi.max(q)
					e.lepo_liike = (hi - lo).length() * 0.5 if e.trail.size() > 5 else 0.0
					_set_rest(e)
				_next_phase("kortti")
		"kortti":
			if _pt > 2.4:
				_start_trick()
		"tee":
			var aika := TEMPPU_AIKA
			if tid == "torkku" and not _seis and _pt >= SEIS_T:
				_seis = true
				_puhu("SEIS!", 1.2)
				Sfx.play("alert", -6.0, 1.2)
			for v: Esiintyja in _vs:
				ai_t[v] = _ai(v, tid, delta)
			me_t = _ai(_me, tid, delta) if autopilot else _player_input()
			for e: Esiintyja in _kaikki():
				_measure(e, tid, delta)
			if _pt >= aika:
				_finish_trick()
		"tulos":
			if _pt > 3.0 or (skip and _pt > 0.8):
				_ti += 1
				if _ti >= TEMPUT.size():
					_final()
				else:
					_next_phase("kortti")
		"loppu":
			if _pt > 4.5 or (skip and _pt > 1.5):
				_end(false)
				return
	for e: Esiintyja in _kaikki():
		if _phase != "tee":
			_measure_idle(e)
		_drive(e, me_t if e == _me else ai_t.get(e, Vector2.ZERO), delta)
		MG.sparks_step(e.sparks, delta)
	_cam.look_at_from_position(to_global(_eye), to_global(_look))
	if _phase == "tee" and not autopilot:
		_keys.set_text("%s %s lantio (tai hiiri)   %s lopeta" % [Settings.pair("left", "right"), Settings.pair("forward", "back"),
			Settings.cap("mount")])
	else:
		_keys.set_text("%s jatka   %s lopeta" % [Settings.cap("jump"), Settings.cap("mount")])
	_hud_c.queue_redraw()


func _next_phase(p: String) -> void:
	_phase = p
	_pt = 0.0


func _start_trick() -> void:
	_seis = false
	for e: Esiintyja in _kaikki():
		e.count = 0
		e.sgn = 0
		e.peak = 0.0
		e.peak_off = 0.0
		e.acc = 0.0
		e.phi = NAN
		e.want_dir = 0
		e.big = false
		e.stop_t = -1.0
		e.peak_amp = 0.0
		e.turn_ts.clear()
		e.hip_acc = 0.0
		e.hip_ph = NAN
		e.hip_hist.clear()
		e.ai_pre = false
		e.propelli = false
		e.score = 0
		e.amp_buf.clear()
		e.r_max = 0.0
		e.liike_min = INF
		e.n_all = 0
		e.n_r = 0
		e.kierto_abs = 0.0
		e.huiput.clear()
		e.ai_ph = 0.0
		# Vastustajan taito vaihtelee tempusta toiseen: voima ja tahti (sivuun resonanssista heilunta jää pienemmäksi).
		e.ai_amp = randf_range(0.55, 1.0) if e != _me else 1.0
		e.ai_hz = (HZ_KIERTO if _temppu().id in ["helikopteri", "kahdeksikko"] else 1.6) * (randf_range(0.85, 1.15) if e != _me else 1.0)
	_next_phase("tee")
	Sfx.play("whoosh", -8.0, 0.9)


## Lantion ohjaus näppäimistä tai hiirestä hahmon kehyksessä. Kamera on hahmojen edessä, joten ruudun oikea on hahmon
## vasen (x peilataan); ylös / eteen-näppäin vie lantiota kameraa kohti (hahmon eteen).
func _player_input() -> Vector2:
	var k := Vector2(Input.get_axis("left", "right"), Input.get_axis("back", "forward"))
	if _mouse_t < 0.6:
		var size := Vector2(get_viewport().get_visible_rect().size)
		var m := (get_viewport().get_mouse_position() - size / 2.0) / (size.y * 0.22)
		k = Vector2(m.x, -m.y).limit_length(1.0)
	k = k.limit_length(1.0)
	if drunk > 0.0:
		k += Vector2(sin(_t * 2.3), cos(_t * 1.7)) * drunk * 0.35
	return Vector2(-k.x, k.y)


## Tekoäly: ihanteellinen lantion liike tempun mukaan (taito ai_amp, tahti ai_hz). Torkussa SEIS-huudon jälkeen lantio
## liikkuu kärjen nopeuden suuntaan, mikä vaimentaa heiluntaa.
func _ai(e: Esiintyja, tid: String, delta: float) -> Vector2:
	var w := TAU * e.ai_hz
	match tid:
		"heiluri":
			e.ai_ph += w * delta
			return Vector2(0, sin(e.ai_ph)) * e.ai_amp
		"pyyhin":
			e.ai_ph += w * delta
			return Vector2(sin(e.ai_ph), 0) * e.ai_amp
		"helikopteri":
			e.ai_ph += w * delta
			return Vector2(cos(e.ai_ph), sin(e.ai_ph)) * e.ai_amp
		"kahdeksikko":
			# ai_ph:n kasvaessa lantio kiertää myötäpäivään ja kärjen kulma (atan2(x, y)) pienenee: suunta = -want_dir.
			var dir := -e.want_dir if e.want_dir != 0 else 1
			# Lantio kääntyy jo, kun penis on kiertänyt silmukasta 3/4 (se jatkaa vauhdillaan loppuun). Hystereesi:
			# ilman sitä lantio kääntyi edestakaisin 0,7 kierroksen kohdalla, eikä silmukka koskaan täyttynyt.
			var osuus := e.acc * e.want_dir / TAU if e.want_dir != 0 else 0.0
			if osuus > 0.75:
				e.ai_pre = true
			elif osuus < 0.35:
				e.ai_pre = false
			if e.ai_pre:
				dir = -dir
			e.ai_ph += w * delta * dir
			return Vector2(cos(e.ai_ph), sin(e.ai_ph)) * e.ai_amp
		"torkku":
			# SEIS-huudon jälkeen lantio pysähtyy keskelle reaktioajan (taidon mukaan 0,15–0,9 s) jälkeen; heiluva
			# penis vaimenee sitten itsestään.
			# Lantio hiljenee 0,4 s:ssa (äkkipysähdys ääriasennosta heilauttaisi penistä lisää).
			var reakt := lerpf(0.9, 0.15, clampf(e.ai_amp, 0.0, 1.0))
			var hiljenee := clampf(1.0 - (_pt - SEIS_T - reakt) / 0.4, 0.0, 1.0) if _seis else 1.0
			e.ai_ph += w * delta
			return Vector2(0, sin(e.ai_ph)) * e.ai_amp * hiljenee
	return Vector2.ZERO


## Lantio ohjaukseen: hahmon paikka siirtyy (jalat paikallaan IK:lla, polvet joustavat), lantio kallistuu liikkeen mukana
## ja selkä vastakkaiseen suuntaan (kuten tools/testit/heilunta.gd). Kädet lanteilla.
func _drive(e: Esiintyja, target: Vector2, delta: float) -> void:
	var ch := e.ch
	if ch.skeleton == null:
		return
	if e.feet.is_empty():
		var zl: Vector3 = ch.transform * ch.bone_position("thigh_l")
		var zr: Vector3 = ch.transform * ch.bone_position("thigh_r")
		var fy: float = minf((ch.transform * ch.bone_position("foot_l")).y, (ch.transform * ch.bone_position("foot_r")).y)
		var zm := (zl.z + zr.z) / 2.0 - 0.04
		e.feet["_l"] = Vector3(zl.x * 1.3, fy, zm)
		e.feet["_r"] = Vector3(zr.x * 1.3, fy, zm)
	e.hip = e.hip.lerp(target.limit_length(1.0), 1.0 - exp(-delta * HIP_FOLLOW))
	ch.position = Vector3(e.hip.x * AMP, -0.03, -e.hip.y * AMP)
	var ax := Vector3(TILT * e.hip.y, 0, TILT * e.hip.x)
	if ax.length() > 0.0001:
		ch.set_override("pelvis", ax.normalized(), ax.length())
		ch.set_override("spine_01", ax.normalized(), -ax.length() * 0.8)
	else:
		ch.set_override("pelvis", Vector3(1, 0, 0), 0.0)
		ch.set_override("spine_01", Vector3(1, 0, 0), 0.0)
	var inv: Transform3D = ch.transform.affine_inverse()
	for lr: String in e.feet:
		var tgt: Vector3 = e.feet[lr]
		var knee: Vector3 = tgt + Vector3(0.15 * (-1.0 if lr == "_l" else 1.0), 0.5, -0.45)  # polvet eteen ja hieman ulos
		ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, inv * tgt, inv * knee)
	if not e.juhlii:
		_kadet_lanteille(e)


## Kädet lanteilla (hahmon kehyksessä: eteen -Z, oikea +X): kämmen lantion sivulla sormet eteen ja alas, kyynärpää
## sivulle ja hieman taakse. Kädet pysyvät poissa haaran edestä.
func _kadet_lanteille(e: Esiintyja) -> void:
	var ch := e.ch
	var pel: Vector3 = ch.bone_position("pelvis")
	for lr: String in ["_l", "_r"]:
		var sgn := -1.0 if lr == "_l" else 1.0
		var p := pel + Vector3(sgn * 0.19, 0.1, 0.0)
		var elbow := p + Vector3(sgn * 0.28, 0.18, 0.12)
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, p, elbow)
		ch.set_ik_orient("arm" + lr, Pose.palm_on(Vector3(0, -0.5, -1).normalized(), Vector3(-sgn, 0, 0), lr == "_l"), 1.0)


## Peniksen (ketju 0) kärjen suunta tyvestä pivotin kehyksessä (yksikkövektori).
func _tip_dir(e: Esiintyja) -> Vector3:
	var chains = e.ch.get("_gen_chains")
	if chains == null or (chains as Array).is_empty():
		return Vector3.DOWN
	var p: PackedVector3Array = (chains as Array)[0].p
	if p.size() < 2:
		return Vector3.DOWN
	var v: Vector3 = e.piv.global_transform.basis.inverse() * (p[p.size() - 1] - p[0])
	return v.normalized() if v.length() > 0.0001 else Vector3.DOWN


func _set_rest(e: Esiintyja) -> void:
	e.rest = e.rest_sum.normalized() if e.rest_sum.length() > 0.01 else Vector3.DOWN
	var f := Vector3(0, 0, -1)
	var r := Vector3(1, 0, 0)
	e.e_f = (f - e.rest * f.dot(e.rest)).normalized()
	e.e_s = (r - e.rest * r.dot(e.rest) - e.e_f * r.dot(e.e_f)).normalized()


func _update_d(e: Esiintyja) -> void:
	var dev := _tip_dir(e) - e.rest
	e.d_prev = e.d
	e.d = Vector2(dev.dot(e.e_s), dev.dot(e.e_f))
	e.trail.append(e.d)
	if e.trail.size() > 50:
		e.trail.remove_at(0)


func _measure_idle(e: Esiintyja) -> void:
	if _phase != "intro" or _pt > 3.0:
		_update_d(e)


## Tempun mittaus kärjen poikkeamasta d (x sivulle, y eteen).
func _measure(e: Esiintyja, tid: String, delta: float) -> void:
	_update_d(e)
	var r := e.d.length()
	e.r_max = maxf(e.r_max, r)
	e.amp_buf.append([_pt, r, e.d])
	while not e.amp_buf.is_empty() and _pt - float(e.amp_buf[0][0]) > 0.45:
		e.amp_buf.remove_at(0)
	var amp := 0.0
	var dmin := Vector2(INF, INF)
	var dmax := -dmin
	for a: Array in e.amp_buf:
		amp = maxf(amp, a[1])
		dmin = dmin.min(a[2])
		dmax = dmax.max(a[2])
	var liike := (dmax - dmin).length() * 0.5  # heilunnan laajuus ikkunassa (staattinen kallistus ei lasketa)
	if _seis:
		e.liike_min = minf(e.liike_min, liike)
	var before := e.count
	match tid:
		"heiluri", "pyyhin":
			var main := e.d.y if tid == "heiluri" else e.d.x
			var off := e.d.x if tid == "heiluri" else e.d.y
			e.peak = maxf(e.peak, absf(main))
			e.peak_off = maxf(e.peak_off, absf(off))
			var s := 0
			if main > 0.05:
				s = 1
			elif main < -0.05:
				s = -1
			if s != 0 and s != e.sgn:
				if e.sgn != 0:
					e.huiput.append(Vector2(snappedf(e.peak, 0.01), snappedf(e.peak_off, 0.01)))
				# Löysä penis heilahtaa aina myös vähän sivuun (vino kaari): sivupoikkeama saa olla 1,4-kertainen.
				if e.sgn != 0 and e.peak >= A_MIN and e.peak_off < e.peak * 1.4:
					e.count += 1
				e.sgn = s
				e.peak = 0.0
				e.peak_off = 0.0
		"helikopteri", "kahdeksikko":
			# Kierto pisteen KIER_ETEEN ympäri: pyörityksessä kärjen rata siirtyy eteen (vartalo ja reidet rajoittavat
			# taakse), joten lepopiste on radan takareunalla. Lähellä keskipistettä kulma ei kerry (R_MIN): rata voi
			# oikaista keskeltä. Heiluntatestin ympyrässä (8,3 lantion kierrosta) tämä laskee 7,4–8,2 kierrosta;
			# lepopisteen ja liukuvan keskiarvon ympäri 0–1,5.
			var rel := e.d - Vector2(0.0, KIER_ETEEN)
			r = rel.length()
			e.n_all += 1
			if r > R_MIN:
				# Kulma päivittyy vain kaukana keskipisteestä: keskeltä oikaiseva rata lasketaan yhtenä (alle 180°:n)
				# hyppynä viimeisestä kaukaisesta pisteestä, ei hukata.
				var ph := atan2(rel.x, rel.y)
				var dphi := 0.0 if is_nan(e.phi) else wrapf(ph - e.phi, -PI, PI)
				e.phi = ph
				e.n_r += 1
				e.kierto_abs += absf(dphi)
				e.acc += dphi
				var c0 := e.count
				if tid == "helikopteri":
					e.count = floori(absf(e.acc) / TAU)
				else:
					if e.want_dir == 0 and absf(e.acc) > PI * 0.5:
						e.want_dir = 1 if e.acc > 0.0 else -1
					if e.want_dir != 0 and e.acc * e.want_dir >= TAU:
						e.count += 1
						e.acc = 0.0
						e.want_dir = -e.want_dir
				if e.count > c0:
					e.turn_ts.append(_pt)
			# Propelli: lantio kiertää yli PROPELLI_HZ kierrosta sekunnissa PROPELLI_AIKA:n ajan, ja kärki laskee siinä
			# ajassa vähintään kolme kierrosta. Kärjen kierrokset tulevat ryöppyinä (rata oikaisee keskeltä), joten
			# nopeus mitataan lantiosta (pelaajan ohjaus); tekoälyn tahti on enintään 1,3 kierrosta/s.
			if e.hip.length() > 0.3:
				var ha := atan2(e.hip.x, e.hip.y)
				e.hip_acc += 0.0 if is_nan(e.hip_ph) else absf(wrapf(ha - e.hip_ph, -PI, PI))
				e.hip_ph = ha
			e.hip_hist.append([_pt, e.hip_acc])
			while _pt - float(e.hip_hist[0][0]) > PROPELLI_AIKA:
				e.hip_hist.remove_at(0)
			while not e.turn_ts.is_empty() and _pt - float(e.turn_ts[0]) > PROPELLI_AIKA:
				e.turn_ts.remove_at(0)
			if _pt - float(e.hip_hist[0][0]) > PROPELLI_AIKA * 0.95:
				var hz := (e.hip_acc - float(e.hip_hist[0][1])) / TAU / PROPELLI_AIKA
				if hz >= PROPELLI_HZ and e.turn_ts.size() >= 3 and not e.propelli:
					e.propelli = true
					if e == _me:
						_info = "PROPELLI! Tyylipiste +1"
		"torkku":
			if not _seis:
				e.peak_amp = maxf(e.peak_amp, amp)
				if amp >= A_BIG:
					e.big = true
			elif e.stop_t < 0.0 and liike < A_STILL and e.amp_buf.size() > 3:
				e.stop_t = _pt - SEIS_T
	if e.count > before:
		var at := _radar_c(e)
		MG.sparks_burst(e.sparks, at + e.d * 50.0, e.col, 8)
		if e == _me:
			Sfx.play("whoosh", -16.0, randf_range(1.1, 1.4))


func _score(e: Esiintyja, t: Dictionary) -> int:
	if t.id == "torkku":
		var base := 0
		if e.stop_t >= 0.0:
			base = clampi(roundi(lerpf(10.0, 1.0, clampf((e.stop_t - 1.4) / 1.2, 0.0, 1.0))), 1, 10)
		if not e.big:  # heilunta jäi pieneksi: pysäyttäminen on helppoa
			base = mini(base, roundi(10.0 * e.peak_amp / A_BIG * 0.5))
		return base
	return clampi(roundi(10.0 * float(e.count) / float(t.goal)), 0, 10)


func _finish_trick() -> void:
	var t := _temppu()
	for e: Esiintyja in _kaikki():
		e.score = _score(e, t)
		e.total += e.score + (1 if e.propelli else 0)
	var osat := ["sää %d (%d%s)" % [_me.score, _me.count, " propelli" if _me.propelli else ""]]
	for v: Esiintyja in _vs:
		osat.append("%s %d (%d%s, taito %.2f tahti %.2f)" % [v.nimi.to_lower(), v.score, v.count, " propelli" if v.propelli else "",
			v.ai_amp, v.ai_hz])
	var rivi := "HELI %s: %s" % [t.id, ", ".join(osat)]
	if t.id == "torkku":
		rivi += " | torkku:"
		for e: Esiintyja in _kaikki():
			rivi += " %s lepoliike %.3f, pienin liike SEIS jälkeen %.3f, stop %.2f s iso %s (huippu %.2f);" % [e.nimi.to_lower(),
				e.lepo_liike, e.liike_min, e.stop_t, e.big, e.peak_amp]
	rivi += " | r_max, kierroskulma (abs, r>R), huiput [pää, sivu]:"
	for e: Esiintyja in _kaikki():
		rivi += " %s %.2f %.1f (%.1f, %d%%) %s;" % [e.nimi.to_lower(), e.r_max, e.acc / TAU, e.kierto_abs / TAU,
			100 * e.n_r / maxi(1, e.n_all), e.huiput.slice(0, 8)]
	log_rivit.append(rivi)
	var tul: Array = [t.id, _me.score]
	for v: Esiintyja in _vs:
		tul.append(v.score)
	tulokset.append(tul)
	print(rivi)
	var paras: Esiintyja = _vs[0]
	for v: Esiintyja in _vs:
		if v.score > paras.score:
			paras = v
	if _me.score > paras.score:
		_puhu(repliikit.haviaa.pick_random(), 2.8, paras)
		Sfx.palaute("onnistuminen")
	elif paras.score > _me.score:
		_puhu(repliikit.voittaa.pick_random(), 2.8, paras)
		Sfx.palaute("virhe")
	else:
		_puhu(repliikit.tasan.pick_random(), 2.8, paras)
	_info = "%s: %s%s" % [t.nimi, _pisteet("score"), "  (Propelli +1)" if _me.propelli else ""]
	_next_phase("tulos")


## "sää 7, Joni 5, Esa 9" (kenttä score tai total).
func _pisteet(kentta: String) -> String:
	var osat := ["sää %d" % _me.get(kentta)]
	for v: Esiintyja in _vs:
		osat.append("%s %d" % [v.nimi, v.get(kentta)])
	return ", ".join(osat)


func _muut() -> Array:
	return _vs.map(func(v: Esiintyja) -> int: return v.total)


func _final() -> void:
	_next_phase("loppu")
	var paras: Esiintyja = _vs[0]
	for v: Esiintyja in _vs:
		if v.total > paras.total:
			paras = v
	if _me.total > paras.total:
		_puhu(repliikit.loppu_voitto, 4.5, paras)
		Sfx.palaute("voitto")
	elif repliikit.has("loppu_paasi") and _me.total > (_muut().min() as int):  # voitti edes yhden (porukka.gd)
		_puhu(repliikit.loppu_paasi, 4.5, paras)
		Sfx.palaute("onnistuminen")
	elif paras.total > _me.total:
		_puhu(repliikit.loppu_havio, 4.5, paras)
		Sfx.palaute("havio")
	else:
		_puhu(repliikit.loppu_tasan, 4.5, paras)
	# Voittaja tuulettaa ja muut taputtavat: kädet pois lanteilta (_kadet_lanteille).
	var voittaja := _me if _me.total >= paras.total else paras
	for e: Esiintyja in _kaikki():
		e.juhlii = true
		e.ch.clear_ik_chain("arm_l")
		e.ch.clear_ik_chain("arm_r")
	Riemu.juhli(self, [voittaja.ch], 3, 4.0)
	Riemu.juhli(self, _kaikki().filter(func(e: Esiintyja) -> bool: return e != voittaja).map(func(e: Esiintyja) -> Node3D: return e.ch), 2, 4.0, false)
	_info = "Loppupisteet: %s" % _pisteet("total")
	print("HELI loppu: %s" % _pisteet("total").to_lower())


func _end(quit: bool) -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	finished.emit(_me.total, _muut(), quit)
	queue_free()


## Mittarit reunoille alas: pelaaja oikealla, vastustajat vasemmalla allekkain (ensimmäinen ylinnä, kuten rivissä
## vasemmalta).
func _radar_c(e: Esiintyja) -> Vector2:
	var s := _hud_c.size if _hud_c != null else Vector2(1280, 720)
	if e == _me:
		return Vector2(s.x - 110.0, s.y - 150.0)
	return Vector2(110.0, s.y - 150.0 - 222.0 * (_vs.size() - 1 - _vs.find(e)))


func _draw_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var font := ThemeDB.fallback_font
	var t := _temppu()
	var head := "%s · %s · %s" % [otsikko, ("temppu %d/%d: %s" % [_ti + 1, TEMPUT.size(), t.nimi])
		if _phase in ["kortti", "tee", "tulos"] else ("alkaa" if _phase == "intro" else "loppu"), _pisteet("total")]
	var hw := maxf(640.0, font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 40.0)
	MG.box(ci, Rect2((s.x - hw) / 2.0, 14, hw, 40), Color(0.08, 0.07, 0.06, 0.8), 8)
	ci.draw_string(font, Vector2((s.x - hw) / 2.0, 41), head, HORIZONTAL_ALIGNMENT_CENTER, hw, 18, Color(1, 0.97, 0.9))
	if _phase == "kortti":
		var r := Rect2((s.x - 520) / 2.0, 70, 520, 118)
		MG.box(ci, r, Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(font, r.position + Vector2(0, 38), t.nimi.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 30,
			Color(0.45, 0.18, 0.08))
		ci.draw_string(font, r.position + Vector2(0, 70), t.ohje, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color(0.2, 0.14, 0.08))
		var goal: String = ("Tavoite: %d %s" % [t.goal, t.yks]) if t.yks != "" else "Tavoite: nopea pysäytys"
		var cnt := 3 - floori(_pt / 0.8)
		ci.draw_string(font, r.position + Vector2(0, 100), "%s    %s" % [goal, str(cnt) + "..." if cnt > 0 else "NYT!"],
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color(0.2, 0.14, 0.08))
	if _phase == "tee":
		var r := Rect2((s.x - 360) / 2.0, 62, 360, 14)
		MG.box(ci, r.grow(3), Color(0.08, 0.07, 0.06, 0.7), 5)
		ci.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(1.0 - _pt / TEMPPU_AIKA, 0.0, 1.0), r.size.y)),
			Color(0.95, 0.8, 0.3))
		if t.id == "torkku":
			var sx := r.position.x + r.size.x * (1.0 - SEIS_T / TEMPPU_AIKA)
			ci.draw_rect(Rect2(sx - 1, r.position.y - 4, 3, r.size.y + 8), Color(0.9, 0.2, 0.15))
	if _phase in ["tulos", "loppu"] and _info != "":
		var w := 520.0
		MG.box(ci, Rect2((s.x - w) / 2.0, 70, w, 46), Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(font, Vector2((s.x - w) / 2.0, 100), _info, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(0.2, 0.14, 0.08))
	elif _phase == "tee" and _info != "" and _me.propelli:
		ci.draw_string(font, Vector2(s.x - 300, s.y - 268), "PROPELLI! +1", HORIZONTAL_ALIGNMENT_CENTER, 380, 22, ME_C)
	for e: Esiintyja in _kaikki():
		_draw_radar(ci, e, t)
	if _say_t > 0.0 and _say != "" and _say_e != null:
		var hp: Vector3 = _say_e.ch.to_global(_say_e.ch.bone_position("Head")) + Vector3(0, 0.02, 0)
		var tail := _cam.unproject_position(hp) + Vector2(-22, 18)  # suun vasen puoli
		# Kupla puhujan pään alle vasemmalle (pää on ruudun yläreunassa), nuoli suuhun. Rivitetty teksti mitataan
		# fontilla; kupla pysyy temppukortin ja tuloslaatikon alapuolella.
		var w := clampf(font.get_string_size(_say, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 40.0, 120.0, 380.0)
		var ts := font.get_multiline_string_size(_say, HORIZONTAL_ALIGNMENT_CENTER, w - 36.0, 20)
		var bh := ts.y + 22.0
		var top_min := 196.0 if _phase == "kortti" else (124.0 if _phase in ["tulos", "loppu"] else 86.0)
		var vasen := RADAR_W + 8.0 if _vs.size() > 1 else 16.0  # kolmen hengen kisassa kupla mittarisarakkeen oikealle puolelle
		var br := Rect2(clampf(tail.x - w + 40.0, vasen, s.x - w - 16.0), clampf(tail.y + 34.0, top_min, s.y - bh - 120.0), w, bh)
		MG.bubble(ci, br, tail, "", 20)
		ci.draw_multiline_string(font, br.position + Vector2(18, 11 + 20 * 0.95), _say, HORIZONTAL_ALIGNMENT_CENTER, w - 36.0, 20,
			-1, Color(0.1, 0.08, 0.06))


## Heiluntamittari: kärjen rata ylhäältä (oma kehys: ylös = hahmon eteen, kamerasta katsottuna peilattuna), tavoite ja
## edistyminen. Vastustajien mittarit vasemmalla (he seisovat ruudun vasemmalla), oma oikealla.
func _draw_radar(ci: CanvasItem, e: Esiintyja, t: Dictionary) -> void:
	var c := _radar_c(e)
	var col := e.col
	var rr := 62.0
	var font := ThemeDB.fallback_font
	MG.box(ci, Rect2(c - Vector2(92, 104), Vector2(184, 212)), Color(0.08, 0.07, 0.06, 0.72), 10)
	ci.draw_circle(c, rr, Color(0.16, 0.2, 0.22, 0.9))
	ci.draw_arc(c, rr, 0, TAU, 40, Color(1, 1, 1, 0.35), 2.0)
	ci.draw_arc(c, rr * A_MIN / 1.2, 0, TAU, 32, Color(1, 1, 1, 0.18), 1.0)
	ci.draw_line(c - Vector2(rr, 0), c + Vector2(rr, 0), Color(1, 1, 1, 0.12))
	ci.draw_line(c - Vector2(0, rr), c + Vector2(0, rr), Color(1, 1, 1, 0.12))
	var k := rr / 1.2
	var prev := Vector2.INF
	for i in e.trail.size():
		var q: Vector2 = e.trail[i]
		var p := c + Vector2(-q.x, -q.y).limit_length(1.25) * k
		if prev != Vector2.INF:
			ci.draw_line(prev, p, Color(col, 0.15 + 0.75 * float(i) / e.trail.size()), 2.5)
		prev = p
	if prev != Vector2.INF:
		MG.ball(ci, prev, 7.0, col, 0.6)
	MG.sparks_draw(ci, e.sparks)
	ci.draw_string(font, c + Vector2(-92, -78), e.nimi.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 184, 18, col)
	var txt := ""
	if _phase == "tee":
		if t.id == "torkku":
			txt = ("pysähtyi %.1f s" % e.stop_t) if e.stop_t >= 0.0 else ("pysäytä!" if _seis else ("iso heilunta!" if not e.big else "iso!"))
		else:
			txt = "%d / %d" % [e.count, t.goal]
	elif _phase in ["tulos", "loppu"]:
		txt = "%d p" % e.score if _phase == "tulos" else "yht. %d" % e.total
	ci.draw_string(font, c + Vector2(-92, 96), txt, HORIZONTAL_ALIGNMENT_CENTER, 184, 18, Color(1, 0.97, 0.9))
