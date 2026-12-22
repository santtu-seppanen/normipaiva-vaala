extends Node3D
## Lintubongaus Sahanrannan luontopolun päässä Vaalassa (#111 idea 7). Pelaaja seisoo rannalla Oulujärven edessä
## kiikari kaulassa. Järvelle ilmestyy lintu kerrallaan (kuikka, kalalokki, kalatiira, telkkäpari, harvoin kalasääski):
## ensin kuuluu ääni (lintu_*.ogg ja tekstitys suunnan kera), sitten lintu etsitään katseella (hiiri tai suuntanäppäimet),
## kiikari nostetaan silmille (hyppy-näppäin pohjassa) ja lintu pidetään keskellä, kunnes kuva tarkentuu. Tarkentunut
## lintu kirjataan muistikirjaan valitsemalla laji kolmesta (vasen/oikea ja toiminto). Kuusi lintua, sitten muistikirjan
## sivu. Esc tai pyörän selkään -näppäin lopettaa kesken.
## Vaala-kehyksen lapsi kuten muikku_game.gd: koordinaatit ovat Vaalan; vesi vaala.water_y, vesiruutu vaala.code_at.
## finished(r): {"nahdyt", "oikein": [lajit], "vaarin", "saaksi", "kesken"}.

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")

## Lajit: nimi, ääni (tekstitys), tuntomerkki (väärän valinnan jälkeen), koko (siipiväli tai pituus m).
const LAJIT := {
	"kuikka": {"nimi": "Kuikka", "aani": "kuu-ik-kaa… pitkä, surumielinen ulvonta", "merkki":
		"kuikka uiskentelee ja sukeltaa: harmaa pää, musta kurkku ja ruudullinen selkä", "koko": 0.75},
	"lokki": {"nimi": "Kalalokki", "aani": "kii-kii-kiiä, kirkas ja nasaali", "merkki":
		"kalalokki liitää kaartaen: valkoinen, harmaat siivet ja mustat kärjet", "koko": 1.1},
	"tiira": {"nimi": "Kalatiira", "aani": "kirri-kirri-kriää, raspi", "merkki":
		"kalatiira lepattaa paikallaan ja syöksyy: musta päälaki, punainen nokka, haarapyrstö", "koko": 0.8},
	"telkka": {"nimi": "Telkkä", "aani": "vi-vi-vi… siivet viheltävät", "merkki":
		"telkkä lentää matalalla parina: koiraalla musta pää ja valkoinen poskitäplä", "koko": 0.75},
	"saaksi": {"nimi": "Kalasääski", "aani": "kjip kjip kjip, terävä vihellys", "merkki":
		"kalasääski kaartaa korkealla: ruskea selkä, valkoinen vatsa, kulmikkaat siivet", "koko": 1.6},
}
const TAVALLISET := ["kuikka", "lokki", "tiira", "telkka"]
const LINTUJA := 6
const ELINAIKA := 42.0        # s: lintu on näkyvillä enintään näin kauan
const VALI := Vector2(3.0, 6.0)  # s: seuraavan linnun ääni edellisen jälkeen
const FOV_NORMAALI := 62.0
const FOV_KIIKARI := 7.5      # 8x kiikari
const TARKENNUS := 1.2        # s keskellä kiikaria
const KESKI_RAJA := 0.9       # astetta: linnun keskipisteen etäisyys näkymän keskeltä (+ linnun kulmakoko / 2)
const SENS := 0.0028

var vaala: Object
var spot := Vector3.ZERO      # seisomapaikka rannalla (Vaalan kehys, maan pinta)
var look_dir := Vector3(0, 0, 1)  # järvelle päin (vaakasuora)
var seed_day := 1
var drunk := 0.0
var bot := false              # testi: ei näppäimiä; katse aim_at()/aseta_katse(), kiikari kiikari_bot, valinta valitse()

var kiikari_bot := false
var _cam: Camera3D
var _kiikari: Node3D          # 3D-kiikari kameran edessä
var _yaw := 0.0
var _pitch := 0.0
var _yaw0 := 0.0
var _zoom := 0.0
var _t := 0.0
var _state := "katse"         # katse | kirja | loppu | end
var _jono: Array = []         # tulevat lajit
var _lintu: Dictionary = {}   # nykyinen: {laji, node, parts, t, pos, tila, ...}
var _odota := 2.0
var _tark := 0.0
var _valinnat: Array = []
var _valittu := 0
var _r := {"nahdyt": 0, "oikein": [], "vaarin": 0, "saaksi": false, "kesken": false}
var _rng := RandomNumberGenerator.new()
var _ui: CanvasLayer
var _hint: Control
var _msg: Label
var _sub: Label
var _count: Label
var _msg_t := 0.0
var _sub_t := 0.0
var _vignette: Control
var _ring: Control
var _kirja: Control
var _kirja_rivit: Label
var _kirja_otsikko: Label
var _kirja_valinta: Label
var _kirja_lajit: Array[Label] = []
var _nuoli: Label
var _aani: AudioStreamPlayer3D
var _amb: AudioStreamPlayer3D


func _ready() -> void:
	_rng.seed = hash("lintu-%d" % seed_day)
	_yaw0 = atan2(-look_dir.x, -look_dir.z)
	_yaw = _yaw0
	_pitch = 0.05
	_cam = Camera3D.new()
	_cam.fov = FOV_NORMAALI
	_cam.far = 1500.0
	add_child(_cam)
	_cam.current = true
	_build_kiikari()
	_build_ui()
	# Kuusi lintua: neljä tavallista lajia ainakin kerran, kalasääski kolmasosalla päivistä viimeisenä.
	var lajit: Array = TAVALLISET.duplicate()
	while lajit.size() < LINTUJA - 1:
		lajit.append(TAVALLISET[_rng.randi_range(0, TAVALLISET.size() - 1)])
	for i in range(lajit.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp = lajit[i]
		lajit[i] = lajit[j]
		lajit[j] = tmp
	lajit.append("saaksi" if _rng.randf() < 0.34 else TAVALLISET[_rng.randi_range(0, TAVALLISET.size() - 1)])
	_jono = lajit
	_amb = Sfx.loop_on(self, "tausta_ranta_1", -8.0)
	if _amb != null:
		_amb.position = spot + look_dir * 6.0
	if not bot:
		CamCtl.need_mouse = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_say("Sahanrannan kärki. Järveltä kuuluu ääniä: kuuntele, etsi lintu ja nosta kiikari silmille.", 4.5)
	_update_cam(0.0)


func _exit_tree() -> void:
	CamCtl.need_mouse = false


# ---------- Ohjaus ----------

func _unhandled_input(event: InputEvent) -> void:
	if bot or get_tree().paused:
		return
	if event.is_action_pressed("ui_cancel") and _state in ["katse", "kirja"]:
		get_viewport().set_input_as_handled()
		quit()
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _state == "katse":
		var sens: float = SENS * Settings.get_v("mouse_sens") * lerpf(1.0, 0.15, _zoom)
		var inv := -1.0 if Settings.get_v("invert_y") else 1.0
		_katso(-event.relative.x * sens, -event.relative.y * inv * sens)


func _katso(dy: float, dp: float) -> void:
	_yaw = clampf(wrapf(_yaw + dy - _yaw0, -PI, PI), -1.6, 1.6) + _yaw0
	_pitch = clampf(_pitch + dp, -0.25, 0.9)


func _process(delta: float) -> void:
	_t += delta
	_msg_t -= delta
	_sub_t -= delta
	_msg.visible = _msg_t > 0.0
	_sub.visible = _sub_t > 0.0 and _state == "katse"
	match _state:
		"katse":
			if not bot:
				var kx := Input.get_axis("right", "left")
				var ky := Input.get_axis("back", "forward")
				var k := delta * lerpf(1.1, 0.14, _zoom)
				_katso(kx * k, ky * k * 0.7)
				if Input.is_action_just_pressed("mount"):
					quit()
					return
			var nosta: bool = kiikari_bot if bot else Input.is_action_pressed("jump")
			_zoom = move_toward(_zoom, 1.0 if nosta else 0.0, delta * 4.0)
			_lintu_tick(delta)
			_tarkennus(delta)
		"kirja":
			_zoom = move_toward(_zoom, 0.0, delta * 4.0)
			_lintu_tick(delta)
			if not bot:
				if Input.is_action_just_pressed("left"):
					_valitse_siirto(-1)
				elif Input.is_action_just_pressed("right"):
					_valitse_siirto(1)
				elif Input.is_action_just_pressed("interact"):
					valitse(_valittu)
		"loppu":
			_zoom = move_toward(_zoom, 0.0, delta * 4.0)
			if _t > 0.0 and (bot or Input.is_action_just_pressed("interact")):
				_lopeta()
	_update_cam(delta)
	_paivita_ui()


func _update_cam(_delta: float) -> void:
	var eye := spot + Vector3(0, 1.62, 0)
	var sway := Vector2(sin(_t * 1.3) * 0.004, sin(_t * 0.9 + 1.0) * 0.003) * (1.0 + drunk * 6.0) * lerpf(1.0, 0.35, _zoom)
	_cam.position = eye
	_cam.rotation = Vector3(_pitch + sway.y, _yaw + sway.x, 0)
	_cam.fov = lerpf(FOV_NORMAALI, FOV_KIIKARI, ease(_zoom, 2.4))
	_kiikari.position = Vector3(lerpf(0.06, 0.0, _zoom), lerpf(-0.17, -0.02, _zoom), lerpf(-0.36, -0.07, _zoom))
	_kiikari.rotation = Vector3(lerpf(-0.3, 0.0, _zoom), lerpf(0.15, 0.0, _zoom), 0)
	_kiikari.visible = _zoom < 0.92


# ---------- Linnut ----------

func _lintu_tick(delta: float) -> void:
	if _lintu.is_empty():
		if _state != "katse":
			return
		_odota -= delta
		if _odota <= 0.0:
			if _jono.is_empty():
				_loppu()
			else:
				_tuo(_jono.pop_front())
		return
	var L := _lintu
	L.t += delta
	_liiku(L, delta)
	if L.t > ELINAIKA and _state == "katse" and not L.get("lahtee", false):
		L.lahtee = true
		L.lahto_t = 0.0
		_say("%s katosi näkyvistä." % ("Lintu" if not L.tunnistettu else LAJIT[L.laji].nimi), 2.5)
	if L.get("lahtee", false):
		L.lahto_t += delta
		if L.lahto_t > 4.0:
			L.node.queue_free()
			_lintu = {}
			_tark = 0.0
			_odota = _rng.randf_range(VALI.x, VALI.y)


## Uusi lintu järvelle: paikka avoveden päältä katsesektorista, ääni ja tekstitys.
func _tuo(laji: String) -> void:
	_r.nahdyt += 1
	var keski := _vesipaikka(35.0, 95.0)
	var node := Node3D.new()
	add_child(node)
	var parts := _rakenna(node, laji)
	var L := {"laji": laji, "node": node, "parts": parts, "t": 0.0, "keski": keski, "pos": keski, "tunnistettu": false,
		"vaihe": _rng.randf() * TAU, "suunta": 1.0 if _rng.randf() < 0.5 else -1.0, "sukellus": 0.0, "pinnalla": true,
		"syoksy": -1.0, "seuraava": _rng.randf_range(8.0, 14.0), "lahtee": false, "lahto_t": 0.0, "r": 10.0, "korkeus": 0.0,
		"sk_fwd": look_dir, "ty_fwd": look_dir, "te_fwd": look_dir, "alku": keski}
	match laji:
		"kuikka":
			L.pos = keski
		"lokki":
			L.r = _rng.randf_range(16.0, 26.0)
			L.korkeus = _rng.randf_range(7.0, 12.0)
		"tiira":
			L.r = _rng.randf_range(10.0, 16.0)
			L.korkeus = 4.5
		"telkka":
			# Pari lentää sivulta sisään ja laskeutuu.
			var sivu: Vector3 = Vector3(look_dir.z, 0, -look_dir.x) * L.suunta
			L.alku = keski - sivu * 70.0
			L.pos = L.alku
		"saaksi":
			L.r = 34.0
			L.korkeus = _rng.randf_range(26.0, 32.0)
	_lintu = L
	_liiku(L, 0.0)
	_aani = Sfx.play_on(node, "lintu_" + laji, -2.0 if laji != "telkka" else -6.0, _rng.randf_range(0.95, 1.05))
	if _aani != null:
		_aani.unit_size = 40.0
		_aani.max_distance = 600.0
	var suunta := _suunta_sanana(L.pos)
	_sub.text = "%s kuuluu: «%s»" % [suunta, LAJIT[laji].aani]
	_sub_t = 6.0


## Avovesipiste katsesektorista (järvelle päin ±60°), vähintään 12 m rannasta.
func _vesipaikka(dmin: float, dmax: float) -> Vector3:
	for _k in 60:
		var a := _rng.randf_range(-1.05, 1.05)
		var d := look_dir.rotated(Vector3.UP, a) * _rng.randf_range(dmin, dmax)
		var p := spot + d
		var ok := true
		for c in [Vector3.ZERO, Vector3(12, 0, 0), Vector3(-12, 0, 0), Vector3(0, 0, 12), Vector3(0, 0, -12)]:
			if not _vesi(p + c):
				ok = false
				break
		if ok:
			p.y = _wy(p)
			return p
	var q := spot + look_dir * 60.0
	q.y = _wy(q)
	return q


func _vesi(p: Vector3) -> bool:
	return vaala == null or vaala.code_at(p.x, p.z) == vaala.WATER


func _wy(p: Vector3) -> float:
	return vaala.water_y(p.x, p.z) if vaala != null else spot.y - 1.0


func _suunta_sanana(p: Vector3) -> String:
	var d := (p - spot)
	var a := wrapf(atan2(-d.x, -d.z) - _yaw0, -PI, PI)
	if a > 0.5:
		return "Vasemmalta"
	if a < -0.5:
		return "Oikealta"
	return "Suoraan edestä"


## Linnun liike lajin mukaan; siivet ja kallistus.
func _liiku(L: Dictionary, delta: float) -> void:
	var n: Node3D = L.node
	var p: Vector3 = L.pos
	var fwd := Vector3(0, 0, 1)
	var flap := 0.0     # siipien kulma (rad)
	var bank := 0.0
	var lahtee: bool = L.get("lahtee", false)
	match L.laji:
		"kuikka":
			# Ui hitaasti, sukeltaa välillä ja nousee pintaan toisaalle. Lähtiessä sukeltaa eikä nouse.
			L.seuraava -= delta
			if L.pinnalla:
				var dir := look_dir.rotated(Vector3.UP, sin(L.t * 0.07 + L.vaihe) * 1.4 + PI * 0.5 * L.suunta)
				var np: Vector3 = p + dir * 0.45 * delta
				if _vesi(np + dir * 6.0):
					p = np
				else:
					L.suunta = -L.suunta
				fwd = dir
				p.y = _wy(p) - 0.05 + sin(L.t * 1.7) * 0.012
				if L.seuraava <= 0.0 or lahtee:
					L.pinnalla = false
					L.sukellus = 0.0
					L.sk_fwd = fwd
			else:
				L.sukellus += delta
				fwd = L.sk_fwd
				p.y = _wy(p) - minf(L.sukellus * 0.9, 1.2)
				if L.sukellus > 6.0 and not lahtee:
					var uusi: Vector3 = p + fwd * 14.0
					if _vesi(uusi):
						p = uusi
					L.pinnalla = true
					L.seuraava = _rng.randf_range(9.0, 15.0)
					p.y = _wy(p)
			n.visible = L.pinnalla or L.sukellus < 1.0
		"lokki":
			# Liitää kaarta; muutama hidas räpytys välillä.
			var w: float = 7.0 / L.r
			L.vaihe += w * delta * L.suunta
			var c: Vector3 = L.keski
			p = c + Vector3(cos(L.vaihe), 0, sin(L.vaihe)) * L.r
			p.y = _wy(c) + L.korkeus + sin(L.t * 0.5) * 1.5 + (L.lahto_t * 6.0 if lahtee else 0.0)
			fwd = Vector3(-sin(L.vaihe), 0, cos(L.vaihe)) * L.suunta
			var lyo := fmod(L.t, 5.0) < 1.2
			flap = sin(L.t * 9.0) * 0.55 if lyo else 0.08
			bank = -0.35 * L.suunta
		"tiira":
			# Lentää edestakaisin, lepattaa paikallaan ja syöksyy veteen.
			var c: Vector3 = L.keski
			L.seuraava -= delta
			if L.syoksy >= 0.0:
				L.syoksy += delta
				var k: float = L.syoksy
				var yy: float = L.korkeus * (1.0 - smoothstep(0.0, 0.5, k)) if k < 0.7 else L.korkeus * smoothstep(0.9, 2.2, k)
				p.y = _wy(p) + maxf(yy, 0.05)
				flap = 0.1 if k < 0.6 else sin(L.t * 22.0) * 0.7
				fwd = L.ty_fwd
				if k > 2.4:
					L.syoksy = -1.0
					L.seuraava = _rng.randf_range(6.0, 10.0)
			elif L.seuraava < 2.0 and not lahtee:
				# Lepatus paikallaan.
				fwd = L.ty_fwd if L.has("ty_fwd") else look_dir
				flap = sin(L.t * 24.0) * 0.8
				p.y = _wy(p) + L.korkeus + sin(L.t * 3.0) * 0.1
				if L.seuraava <= 0.0:
					L.syoksy = 0.0
			else:
				L.vaihe += 5.0 / L.r * delta * L.suunta
				p = c + Vector3(cos(L.vaihe), 0, sin(L.vaihe) * 0.5) * L.r
				p.y = _wy(c) + L.korkeus + sin(L.t * 1.3) * 0.5 + (L.lahto_t * 5.0 if lahtee else 0.0)
				fwd = Vector3(-sin(L.vaihe), 0, cos(L.vaihe) * 0.5).normalized() * L.suunta
				L.ty_fwd = fwd
				flap = sin(L.t * 14.0) * 0.6
				bank = -0.25 * L.suunta
		"telkka":
			# Pari lentää matalalla sisään, laskeutuu ja ui. Lähtiessä nousee siivet vihellellen.
			var c: Vector3 = L.keski
			if lahtee:
				p += L.te_fwd * 13.0 * delta
				p.y = _wy(c) + minf(L.lahto_t * 2.0, 6.0)
				fwd = L.te_fwd
				flap = sin(L.t * 26.0) * 0.7
			elif L.t < 5.5:
				var k: float = L.t / 5.5
				var a: Vector3 = L.alku
				p = a.lerp(c, smoothstep(0.0, 1.0, k))
				p.y = _wy(c) + 1.6 * (1.0 - smoothstep(0.75, 1.0, k))
				fwd = (c - a).normalized()
				L.te_fwd = fwd
				flap = sin(L.t * 26.0) * 0.7 if k < 0.85 else 0.9
			else:
				fwd = L.te_fwd.rotated(Vector3.UP, sin(L.t * 0.1) * 0.8)
				var np: Vector3 = p + fwd * 0.35 * delta
				if _vesi(np + fwd * 6.0):
					p = np
				p.y = _wy(p) - 0.01
				flap = 0.0
		"saaksi":
			# Kaartaa korkealla hitaasti, lähtiessä liukuu pois.
			var w: float = 6.0 / L.r
			L.vaihe += w * delta * L.suunta
			var c: Vector3 = L.keski
			p = c + Vector3(cos(L.vaihe), 0, sin(L.vaihe)) * L.r
			p.y = _wy(c) + L.korkeus + (L.lahto_t * 4.0 if lahtee else 0.0)
			if lahtee:
				p += look_dir * L.lahto_t * 10.0
			fwd = Vector3(-sin(L.vaihe), 0, cos(L.vaihe)) * L.suunta
			flap = sin(L.t * 5.0) * 0.4 if fmod(L.t, 6.0) < 1.5 else 0.12
			bank = -0.3 * L.suunta
	L.pos = p
	n.position = p
	if fwd.length() > 0.01:
		n.basis = Basis.looking_at(-fwd.normalized(), Vector3.UP) * Basis(Vector3(0, 0, 1), bank)
	for wname in ["WingL", "WingR"]:
		for part: Node3D in L.parts.get(wname, []):
			var s := 1.0 if wname == "WingL" else -1.0
			part.rotation.z = s * flap


# ---------- Tarkennus ja muistikirja ----------

## Linnun kulmaetäisyys näkymän keskeltä (astetta) ja kulmakoko.
func _kulma(L: Dictionary) -> Vector2:
	var eye := _cam.global_position
	var to: Vector3 = (L.node as Node3D).global_position - eye
	var fwd := -_cam.global_basis.z
	var ang := rad_to_deg(fwd.angle_to(to))
	var koko := rad_to_deg(atan2(float(LAJIT[L.laji].koko), to.length()))
	return Vector2(ang, koko)


func _tarkennus(delta: float) -> void:
	if _lintu.is_empty() or _lintu.get("lahtee", false) or not (_lintu.node as Node3D).visible:
		_tark = maxf(0.0, _tark - delta)
		return
	var k := _kulma(_lintu)
	var keskella := _zoom > 0.9 and k.x < KESKI_RAJA + k.y * 0.5
	if keskella:
		_tark += delta
		if _tark >= TARKENNUS:
			_avaa_kirja()
	else:
		_tark = maxf(0.0, _tark - delta * 1.5)


func _avaa_kirja() -> void:
	_tark = 0.0
	_state = "kirja"
	var oikea: String = _lintu.laji
	var muut: Array = LAJIT.keys().filter(func(x): return x != oikea)
	_valinnat = [oikea]
	while _valinnat.size() < 3:
		var m: String = muut[_rng.randi_range(0, muut.size() - 1)]
		if not m in _valinnat:
			_valinnat.append(m)
	for i in range(2, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp = _valinnat[i]
		_valinnat[i] = _valinnat[j]
		_valinnat[j] = tmp
	_valittu = 0
	Sfx.play("paperi", -5.0)
	_paivita_kirja()


func _valitse_siirto(d: int) -> void:
	_valittu = posmod(_valittu + d, _valinnat.size())
	Sfx.play("pickup", -14.0, 1.4)
	_paivita_kirja()


## Muistikirjaan merkintä (testi kutsuu suoraan).
func valitse(i: int) -> void:
	if _state != "kirja":
		return
	var oikea: String = _lintu.laji
	var v: String = _valinnat[clampi(i, 0, _valinnat.size() - 1)]
	_lintu.tunnistettu = true
	if v == oikea:
		if not oikea in _r.oikein:
			_r.oikein.append(oikea)
		if oikea == "saaksi":
			_r.saaksi = true
		Sfx.palaute("onnistuminen")
		_say("Muistikirjaan: %s ✓" % LAJIT[oikea].nimi + (" Harvinainen näky Oulujärvellä!" if oikea == "saaksi" else ""), 3.5)
	else:
		_r.vaarin += 1
		Sfx.palaute("virhe", -4.0)
		_say("Pyyhit merkinnän: se oli %s." % LAJIT[oikea].merkki, 5.0)
	_state = "katse"
	_paivita_kirja()
	_lintu.lahtee = true
	_lintu.lahto_t = 0.0


func _loppu() -> void:
	_state = "loppu"
	_t = -1.5  # hetki ennen kuin toiminto sulkee
	_paivita_kirja()
	Sfx.play("paperi", -5.0)


func _lopeta() -> void:
	if _state == "end":
		return
	_state = "end"
	if not bot:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	finished.emit(_r.duplicate(true))


## Testi ja Esc: lopetus kesken.
func quit() -> void:
	if _state == "end":
		return
	_r.kesken = _state != "loppu"
	_lopeta()


# ---------- Mallit ----------

## Lintu "katse +Z": vartalo, pää, nokka, siivet (WingL/WingR: lista osia, jotka kääntyvät z:n ympäri), pyrstö.
func _rakenna(root: Node3D, laji: String) -> Dictionary:
	var parts := {"WingL": [], "WingR": []}
	match laji:
		"kuikka":
			var tumma := Color(0.08, 0.09, 0.1)
			B.mesh(root, B.sphere(0.5, 14), Vector3(0, 0.0, 0), tumma).scale = Vector3(0.26, 0.16, 0.72)
			B.mesh(root, B.sphere(0.5, 10), Vector3(0, -0.05, -0.02), Color(0.92, 0.92, 0.9)).scale = Vector3(0.24, 0.1, 0.5)
			for k in 10:  # ruutukuvio: valkoiset täplät selässä
				for s in [-1.0, 1.0]:
					B.mesh(root, B.boxm(Vector3(0.025, 0.012, 0.03)), Vector3(s * (0.05 + (k % 2) * 0.03), 0.075, -0.2 + k * 0.035),
						Color(0.92, 0.92, 0.9))
			B.mesh(root, B.cyl(0.045, 0.06, 0.2, 8), Vector3(0, 0.1, 0.27), Color(0.05, 0.05, 0.06), Vector3(-35, 0, 0))
			B.mesh(root, B.sphere(0.065, 10), Vector3(0, 0.19, 0.33), Color(0.45, 0.47, 0.5))
			B.mesh(root, B.boxm(Vector3(0.022, 0.02, 0.09)), Vector3(0, 0.18, 0.42), Color(0.1, 0.1, 0.1))
			for s in [-1.0, 1.0]:
				B.mesh(root, B.sphere(0.012, 6), Vector3(s * 0.045, 0.2, 0.36), Color(0.6, 0.1, 0.08))
				B.mesh(root, B.boxm(Vector3(0.008, 0.07, 0.02)), Vector3(s * 0.05, 0.12, 0.26), Color(0.9, 0.9, 0.9), Vector3(-30, 0, 0))
		"lokki":
			_lentaja(root, parts, Color(0.96, 0.96, 0.95), Color(0.62, 0.66, 0.7), Color(0.08, 0.08, 0.09), 0.55, 0.42,
				Color(0.85, 0.82, 0.25), 0.07, false, false)
		"tiira":
			_lentaja(root, parts, Color(0.97, 0.97, 0.97), Color(0.78, 0.8, 0.83), Color(0.25, 0.25, 0.27), 0.4, 0.32,
				Color(0.85, 0.12, 0.08), 0.06, true, true)
		"telkka":
			for i in 2:  # pari: koiras ja naaras rinnakkain
				var b := Node3D.new()
				b.position = Vector3(0.9 * (i * 2 - 1), 0, -0.6 * i)
				root.add_child(b)
				var koiras := i == 0
				var keho := Color(0.95, 0.95, 0.93) if koiras else Color(0.5, 0.52, 0.55)
				var paa := Color(0.04, 0.1, 0.08) if koiras else Color(0.42, 0.25, 0.14)
				B.mesh(b, B.sphere(0.5, 12), Vector3.ZERO, keho).scale = Vector3(0.22, 0.17, 0.42)
				B.mesh(b, B.sphere(0.5, 10), Vector3(0, 0.05, -0.05), Color(0.08, 0.08, 0.09)).scale = Vector3(0.14, 0.08, 0.32)
				B.mesh(b, B.sphere(0.085, 10), Vector3(0, 0.12, 0.2), paa).scale = Vector3(0.9, 1.15, 1.0)
				B.mesh(b, B.boxm(Vector3(0.03, 0.025, 0.05)), Vector3(0, 0.1, 0.29), Color(0.12, 0.12, 0.12))
				for s in [-1.0, 1.0]:
					if koiras:
						B.mesh(b, B.sphere(0.022, 6), Vector3(s * 0.07, 0.1, 0.25), Color(0.98, 0.98, 0.97))
					B.mesh(b, B.sphere(0.012, 6), Vector3(s * 0.06, 0.15, 0.24), Color(0.95, 0.8, 0.15))
					var piv := Node3D.new()
					piv.name = "WingL" if s < 0.0 else "WingR"
					piv.position = Vector3(s * 0.08, 0.06, 0.02)
					b.add_child(piv)
					B.mesh(piv, B.sphere(0.5, 10), Vector3(s * 0.19, 0, 0), Color(0.1, 0.1, 0.11)).scale = Vector3(0.38, 0.03, 0.17)
					B.mesh(piv, B.boxm(Vector3(0.14, 0.035, 0.07)), Vector3(s * 0.12, 0.005, 0.0), Color(0.97, 0.97, 0.96))
					parts[piv.name].append(piv)
		"saaksi":
			_lentaja(root, parts, Color(0.96, 0.95, 0.92), Color(0.32, 0.23, 0.15), Color(0.2, 0.15, 0.1), 0.8, 0.62,
				Color(0.15, 0.15, 0.15), 0.08, false, false, true)
	return parts


## Lentävä lintu: kapea vartalo, kaksiosaiset siivet (taittuva kärki), pää ja pyrstö.
func _lentaja(root: Node3D, parts: Dictionary, vatsa: Color, selka: Color, karki: Color, puoli: float, pituus: float,
		nokka: Color, paa_r: float, musta_lakki: bool, haarapyrsto: bool, kulmikas := false) -> void:
	B.mesh(root, B.sphere(0.5, 12), Vector3.ZERO, vatsa).scale = Vector3(pituus * 0.32, pituus * 0.3, pituus)
	B.mesh(root, B.sphere(0.5, 10), Vector3(0, pituus * 0.06, -pituus * 0.05), selka).scale = Vector3(pituus * 0.26, pituus * 0.2, pituus * 0.8)
	var paa := B.mesh(root, B.sphere(paa_r, 10), Vector3(0, pituus * 0.08, pituus * 0.5), vatsa)
	if musta_lakki:
		B.mesh(root, B.sphere(paa_r * 1.02, 10), Vector3(0, pituus * 0.08 + paa_r * 0.35, pituus * 0.5 - paa_r * 0.1),
			Color(0.05, 0.05, 0.06)).scale = Vector3(1.0, 0.55, 1.1)
	if kulmikas:  # sääksen tumma silmäjuova
		for s in [-1.0, 1.0]:
			B.mesh(root, B.boxm(Vector3(0.01, paa_r * 0.35, paa_r * 1.4)), Vector3(s * paa_r * 0.92, pituus * 0.08, pituus * 0.47),
				Color(0.2, 0.14, 0.09))
	paa.name = "Paa"
	B.mesh(root, B.cyl(0.0, paa_r * 0.35, paa_r * 1.3, 6), Vector3(0, pituus * 0.07, pituus * 0.5 + paa_r * 1.2), nokka,
		Vector3(90, 0, 0))
	# Pyrstö
	if haarapyrsto:
		for s in [-1.0, 1.0]:
			B.mesh(root, B.boxm(Vector3(0.025, 0.01, pituus * 0.7)), Vector3(s * 0.05, 0, -pituus * 0.75), vatsa, Vector3(0, s * 14.0, 0))
	else:
		B.mesh(root, B.boxm(Vector3(pituus * 0.3, 0.015, pituus * 0.35)), Vector3(0, 0, -pituus * 0.6), selka.lightened(0.15) if not kulmikas else selka)
	# Siivet: tasomaiset ääriviivat (x ulos, z eteen, yksikkönä puolikas siipiväli ja siiven leveys), yläpinta ja alapinta
	# erikseen 4 mm:n välein, jotta ylhäältä näkyy selkä ja alhaalta vatsapuoli. Kärjet ja sääksen ranneläiskät omina.
	var c := puoli * (0.36 if not kulmikas else 0.42)
	var muoto: Array
	var karki_m: Array
	var lauta: Array = []
	if kulmikas:  # kalasääski: pitkä, ranne edessä ja kulmassa ("M"-siluetti)
		muoto = [Vector2(0, 0.5), Vector2(0.45, 0.62), Vector2(0.72, 0.25), Vector2(1.0, 0.0), Vector2(0.96, -0.32),
			Vector2(0.58, -0.35), Vector2(0.4, -0.6), Vector2(0, -0.5)]
		karki_m = [Vector2(0.8, 0.15), Vector2(1.0, 0.0), Vector2(0.96, -0.32), Vector2(0.78, -0.33)]
		lauta = [Vector2(0.38, 0.5), Vector2(0.5, 0.55), Vector2(0.56, 0.3), Vector2(0.42, 0.28)]  # tumma ranneläiskä
	elif haarapyrsto:  # kalatiira: kapea, taaksepäin viisto
		muoto = [Vector2(0, 0.45), Vector2(0.5, 0.32), Vector2(1.0, -0.5), Vector2(0.55, -0.22), Vector2(0, -0.5)]
		karki_m = [Vector2(0.72, -0.02), Vector2(1.0, -0.5), Vector2(0.8, -0.38)]
	else:  # kalalokki: pitkä ja suippo, mustat kärjet
		muoto = [Vector2(0, 0.5), Vector2(0.45, 0.45), Vector2(0.75, 0.25), Vector2(1.0, -0.1), Vector2(0.7, -0.35),
			Vector2(0.4, -0.5), Vector2(0, -0.5)]
		karki_m = [Vector2(0.76, 0.24), Vector2(1.0, -0.1), Vector2(0.82, -0.3), Vector2(0.74, -0.05)]
	for s in [-1.0, 1.0]:
		var piv := Node3D.new()
		piv.name = "WingL" if s < 0.0 else "WingR"
		piv.position = Vector3(s * pituus * 0.12, pituus * 0.08, pituus * 0.08)
		root.add_child(piv)
		var sk := Vector2(s * puoli, c)
		_taso(piv, muoto, sk, 0.002, selka)
		_taso(piv, muoto, sk, -0.002, vatsa if kulmikas else selka.lightened(0.25))
		_taso(piv, karki_m, sk, 0.004, karki)
		_taso(piv, karki_m, sk, -0.004, karki)
		if not lauta.is_empty():
			_taso(piv, lauta, sk, -0.004, Color(0.22, 0.16, 0.1))
		parts[piv.name].append(piv)


## Tasainen monikulmio xz-tasossa (pisteet kerrottuna sk:lla, korkeus y), molemmin puolin näkyvä.
func _taso(parent: Node3D, pts: Array, sk: Vector2, y: float, col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var keski := Vector2.ZERO
	for q: Vector2 in pts:
		keski += q
	keski /= pts.size()
	var n := Vector3.UP if y >= 0.0 else Vector3.DOWN
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		for q: Vector2 in [keski, a, b]:
			st.set_normal(n)
			st.add_vertex(Vector3(q.x * sk.x, y, q.y * sk.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m: StandardMaterial3D = B.mat(col).duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	parent.add_child(mi)


# ---------- Kiikari ja käyttöliittymä ----------

func _build_kiikari() -> void:
	_kiikari = Node3D.new()
	_cam.add_child(_kiikari)
	var musta := Color(0.08, 0.08, 0.09)
	var kumi := Color(0.16, 0.2, 0.14)
	for s in [-1.0, 1.0]:
		B.mesh(_kiikari, B.cyl(0.024, 0.024, 0.13, 14), Vector3(s * 0.034, 0, -0.02), kumi, Vector3(90, 0, 0))
		B.mesh(_kiikari, B.cyl(0.027, 0.027, 0.025, 14), Vector3(s * 0.034, 0, -0.09), musta, Vector3(90, 0, 0))
		var lasi := B.mesh(_kiikari, B.cyl(0.021, 0.021, 0.004, 14), Vector3(s * 0.034, 0, -0.103), Color(0.25, 0.35, 0.45), Vector3(90, 0, 0))
		var lm: StandardMaterial3D = B.mat(Color(0.25, 0.35, 0.45)).duplicate()
		lm.metallic = 0.8
		lm.roughness = 0.05
		lasi.material_override = lm
		B.mesh(_kiikari, B.cyl(0.017, 0.017, 0.03, 12), Vector3(s * 0.034, 0, 0.055), musta, Vector3(90, 0, 0))
		# Kädet: kämmen ja sormet putken ympärillä (hihan suu näkyy alhaalla).
		B.mesh(_kiikari, B.sphere(0.5, 10), Vector3(s * 0.05, -0.012, 0.0), Color(0.86, 0.66, 0.52)).scale = Vector3(0.05, 0.045, 0.09)
		for f in 3:
			B.mesh(_kiikari, B.cyl(0.0075, 0.0075, 0.05, 6), Vector3(s * (0.03 - 0.004 * f), 0.02, -0.035 + f * 0.022),
				Color(0.84, 0.64, 0.5), Vector3(0, 0, 90 * s))
		B.mesh(_kiikari, B.cyl(0.04, 0.045, 0.12, 10), Vector3(s * 0.07, -0.06, 0.07), Color(0.18, 0.28, 0.5), Vector3(70, 0, s * 20))
	B.mesh(_kiikari, B.cyl(0.008, 0.008, 0.05, 8), Vector3(0, 0.0, 0.0), musta, Vector3(0, 0, 90))
	B.mesh(_kiikari, B.cyl(0.011, 0.011, 0.018, 12), Vector3(0, 0.014, -0.01), Color(0.25, 0.25, 0.26), Vector3(90, 0, 0))


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 15
	add_child(_ui)
	_vignette = Control.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.draw.connect(_piirra_kiikari)
	_ui.add_child(_vignette)
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_piirra_rengas)
	_ui.add_child(_ring)
	_kirja = Control.new()
	_kirja.set_anchors_preset(Control.PRESET_FULL_RECT)
	_kirja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kirja.draw.connect(_piirra_kirja)
	_kirja.visible = false
	_ui.add_child(_kirja)
	_kirja_otsikko = _kirja_label(30, Color(0.18, 0.2, 0.35))
	_kirja_rivit = _kirja_label(24, Color(0.15, 0.17, 0.3))
	_kirja_valinta = _kirja_label(28, Color(0.12, 0.14, 0.28))
	for i in 3:
		_kirja_lajit.append(_kirja_label(28, Color(0.12, 0.14, 0.28)))
	_hint = preload("res://scripts/hint_bar.gd").new()
	_hint.compact = true
	_hint.centered = true
	_ui.add_child(_hint)
	_msg = B.ui_label(_ui, Vector2(0, 90), 28, HORIZONTAL_ALIGNMENT_CENTER)
	_sub = B.ui_label(_ui, Vector2(0, 140), 26, HORIZONTAL_ALIGNMENT_CENTER)
	_sub.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	_count = B.ui_label(_ui, Vector2(0, 20), 26, HORIZONTAL_ALIGNMENT_RIGHT)
	_nuoli = B.ui_label(_ui, Vector2(0, 0), 44, HORIZONTAL_ALIGNMENT_CENTER)
	_nuoli.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6, 0.85))
	_nuoli.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_nuoli.add_theme_constant_override("outline_size", 6)


func _kirja_label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kirja.add_child(l)
	return l


## Kiikarin näkymä: kaksi limittäistä pyöreää aukkoa, muu musta, reunassa pehmeä varjo.
func _piirra_kiikari() -> void:
	var a := ease(_zoom, 2.0)
	if a < 0.02:
		return
	var sz := _vignette.size
	var r := sz.y * 0.47
	var c1 := Vector2(sz.x * 0.5 - r * 0.38, sz.y * 0.5)
	var c2 := Vector2(sz.x * 0.5 + r * 0.38, sz.y * 0.5)
	var musta := Color(0.0, 0.0, 0.0, a)
	# Musta ruudukko pikseleittäin olisi raskas: piirretään renkaat paksuna viivana ja reunat suorakaiteina.
	var step := 6.0
	var y := 0.0
	while y < sz.y:
		var yy := y + step * 0.5
		var spans: Array = []
		for c in [c1, c2]:
			var dy: float = yy - c.y
			if absf(dy) < r:
				var w := sqrt(r * r - dy * dy)
				spans.append(Vector2(c.x - w, c.x + w))
		if spans.is_empty():
			draw_rect_safe(Rect2(0, y, sz.x, step), musta)
		else:
			var x0: float = spans[0].x
			var x1: float = spans[0].y
			for s in spans:
				x0 = minf(x0, s.x)
				x1 = maxf(x1, s.y)
			draw_rect_safe(Rect2(0, y, x0, step), musta)
			draw_rect_safe(Rect2(x1, y, sz.x - x1, step), musta)
		y += step
	for ci in 2:
		var c: Vector2 = [c1, c2][ci]
		var muu: Vector2 = [c2, c1][ci]
		for k in 6:
			var rr := r - k * 5.0
			var pts := PackedVector2Array()
			for i in 97:
				var q := c + Vector2.from_angle(TAU * i / 96.0) * rr
				if q.distance_to(muu) > r:
					pts.append(q)
				elif pts.size() > 1:
					_vignette.draw_polyline(pts, Color(0, 0, 0, a * (0.5 - k * 0.08)), 6.0)
					pts = PackedVector2Array()
				else:
					pts = PackedVector2Array()
			if pts.size() > 1:
				_vignette.draw_polyline(pts, Color(0, 0, 0, a * (0.5 - k * 0.08)), 6.0)


func draw_rect_safe(rc: Rect2, col: Color) -> void:
	if rc.size.x > 0.5:
		_vignette.draw_rect(rc, col)


## Tarkennusrengas kiikarin keskellä: täyttyy, kun lintu pysyy keskellä.
func _piirra_rengas() -> void:
	if _zoom < 0.9 or _state != "katse":
		return
	var c := _ring.size * 0.5
	var r := _ring.size.y * 0.06
	_ring.draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.25), 2.0)
	if _tark > 0.0:
		_ring.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(_tark / TARKENNUS, 0.0, 1.0), 48, Color(1.0, 0.92, 0.5, 0.9), 4.0)


## Muistikirja: ruutupaperi, spiraali ylhäällä, sinikynäinen käsiala.
func _piirra_kirja() -> void:
	var sz := _kirja.size
	var w := minf(sz.x * 0.46, 620.0)
	var h := sz.y * 0.62
	var rc := Rect2(sz.x * 0.5 - w * 0.5, sz.y * 0.25, w, h)
	_kirja.draw_rect(Rect2(rc.position + Vector2(10, 12), rc.size), Color(0, 0, 0, 0.35))  # varjo
	_kirja.draw_rect(rc, Color(0.97, 0.95, 0.86))
	_kirja.draw_rect(Rect2(rc.position, Vector2(rc.size.x, 8)), Color(1.0, 1.0, 0.94))
	_kirja.draw_rect(Rect2(rc.position + Vector2(0, rc.size.y - 10), Vector2(rc.size.x, 10)), Color(0.88, 0.85, 0.74))
	var gy := rc.position.y + 46.0
	while gy < rc.end.y - 10.0:
		_kirja.draw_line(Vector2(rc.position.x + 8, gy), Vector2(rc.end.x - 8, gy), Color(0.55, 0.7, 0.85, 0.45), 1.0)
		gy += 32.0
	_kirja.draw_line(Vector2(rc.position.x + 62, rc.position.y + 20), Vector2(rc.position.x + 62, rc.end.y - 10), Color(0.85, 0.35, 0.35, 0.6), 1.5)
	var sx := rc.position.x + 24.0
	while sx < rc.end.x - 16.0:
		_kirja.draw_arc(Vector2(sx, rc.position.y + 2), 9.0, PI * 1.05, TAU * 0.98, 12, Color(0.35, 0.36, 0.4), 3.0)
		_kirja.draw_circle(Vector2(sx, rc.position.y + 14), 4.0, Color(0.25, 0.25, 0.26))
		sx += 30.0
	_kirja_otsikko.position = rc.position + Vector2(76, 22)
	_kirja_otsikko.size = Vector2(w - 96, 40)
	_kirja_rivit.position = rc.position + Vector2(76, 70)
	_kirja_rivit.size = Vector2(w - 96, h * 0.45)
	_kirja_valinta.position = rc.position + Vector2(76, h * 0.62)
	_kirja_valinta.size = Vector2(w - 96, h * 0.34)
	var lw := (w - 96.0) / 3.0
	for i in _kirja_lajit.size():
		var lb := _kirja_lajit[i]
		lb.position = rc.position + Vector2(76.0 + lw * i, h * 0.62)
		lb.size = Vector2(lw, 40)
		lb.autowrap_mode = TextServer.AUTOWRAP_OFF
	if _state == "kirja":
		# Valittu laji alleviivattuna kuin kynällä, sanan levyisenä.
		var lb := _kirja_lajit[_valittu]
		var tw := lb.get_theme_font("font").get_string_size(lb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		var x0 := lb.position.x
		var yv := lb.position.y + 40.0
		var p := Vector2(x0, yv)
		for k in 8:
			var q := Vector2(x0 + tw * (k + 1) / 8.0, yv + sin(k * 1.7) * 1.5)
			_kirja.draw_line(p, q, Color(0.15, 0.2, 0.55, 0.9), 2.5)
			p = q


func _paivita_kirja() -> void:
	_kirja.visible = _state in ["kirja", "loppu"]
	if _state == "kirja":
		_kirja_otsikko.text = "Havainto %d / %d" % [_r.nahdyt, LINTUJA]
		var L := _lintu
		_kirja_rivit.text = "Paikka: Sahanranta, Oulujärvi\nÄäni: «%s»\nLaji?" % LAJIT[L.laji].aani
		for i in _kirja_lajit.size():
			_kirja_lajit[i].text = LAJIT[_valinnat[i]].nimi if i < _valinnat.size() else ""
		_kirja_valinta.text = ""
	elif _state == "loppu":
		_kirja_otsikko.text = "Sahanranta, päivä %d" % seed_day
		var rivit: Array = []
		for l in _r.oikein:
			rivit.append("✓ %s" % LAJIT[l].nimi)
		if rivit.is_empty():
			rivit.append("(ei varmoja havaintoja)")
		_kirja_rivit.text = "\n".join(rivit)
		for lb in _kirja_lajit:
			lb.text = ""
		_kirja_valinta.text = "Lajeja %d, havaintoja %d, pyyhittyjä %d" % [_r.oikein.size(), _r.nahdyt, _r.vaarin]
	_kirja.queue_redraw()


func _paivita_ui() -> void:
	_vignette.queue_redraw()
	_ring.queue_redraw()
	_count.text = "Lajeja %d   ·   havainto %d / %d  " % [_r.oikein.size(), _r.nahdyt, LINTUJA]
	match _state:
		"katse":
			_hint.set_text("%s katse   %s kiikari (pohjassa)   %s lopeta" % [Settings.pair("left", "right"), Settings.cap("jump"),
				Settings.cap("mount")])
		"kirja":
			_hint.set_text("%s laji   %s merkitse" % [Settings.pair("left", "right"), Settings.cap("interact")])
		"loppu":
			_hint.set_text("%s sulje muistikirja" % Settings.cap("interact"))
	# Suuntanuoli ruudun reunassa, kun lintu on näkymän ulkopuolella (vain ilman kiikaria).
	_nuoli.visible = false
	if _state == "katse" and not _lintu.is_empty() and _zoom < 0.3 and not _lintu.get("lahtee", false):
		var gp: Vector3 = (_lintu.node as Node3D).global_position
		var vp := get_viewport().get_visible_rect().size
		var onscreen := not _cam.is_position_behind(gp)
		var sp := _cam.unproject_position(gp) if onscreen else Vector2(-1, -1)
		if not onscreen or sp.x < 0 or sp.x > vp.x or sp.y < 0 or sp.y > vp.y:
			var loc := _cam.global_transform.affine_inverse() * gp
			var vasen := loc.x < 0.0
			_nuoli.visible = true
			_nuoli.text = "◀" if vasen else "▶"
			_nuoli.position = Vector2(30.0 if vasen else vp.x - 80.0, vp.y * 0.5 - 30.0)
			_nuoli.size = Vector2(50, 60)


func _say(text: String, t := 2.5) -> void:
	_msg.text = text
	_msg_t = t


# ---------- Testi ----------

func state() -> Dictionary:
	return {"state": _state, "lintu": _lintu, "tark": _tark, "zoom": _zoom, "r": _r, "jono": _jono, "valinnat": _valinnat,
		"yaw": _yaw, "pitch": _pitch}


## Testi: katse suoraan pisteeseen (Vaalan kehyksessä).
func aim_at(p: Vector3) -> void:
	var eye := spot + Vector3(0, 1.62, 0)
	var d := p - eye
	_yaw = atan2(-d.x, -d.z)
	_pitch = atan2(d.y, Vector2(d.x, d.z).length())


## Testi: seuraava lintu heti (laji valinnainen).
func tuo_heti(laji := "") -> void:
	if not _lintu.is_empty():
		(_lintu.node as Node3D).queue_free()
		_lintu = {}
	if laji != "":
		_jono.erase(laji)
		_jono.push_front(laji)
	_odota = 0.0
