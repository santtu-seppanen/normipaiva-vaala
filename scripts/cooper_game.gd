extends Node3D
## Cooperin testi Hoikankankaan Prikaatinkentän juoksuradalla (#111 idea 18). Pelataan pelimaailmassa: solmu lisätään
## radan solmun (retki_varuskunta.gd track.root, +X = kentän pituussuunta) lapseksi, joten rata, valo ja kenttä tulevat
## pelistä. Pelaaja juoksee 1. radalla vastapäivään (sisäkaarre vasemmalla), kolme varusmiestä vauhtimalleina ja vääpeli
## lähtöviivalla pilleineen. 12 minuuttia tiivistetään 90 sekuntiin (TS).
##
## Malli: kriittinen nopeus (vs, "kunto") ja sen yläpuolinen varasto (HAPPI_M metriä, Morton–Monod-tyyppinen malli):
## yli vs juostessa varasto kuluu, alle palautuu puolella nopeudella. Tyhjä varasto = hapot: minuutti hölkkää ja kunto
## laskee 4 % loppujuoksuksi. Paras tulos tulee tasaisella vauhdilla, joka käyttää varaston juuri loppuun (mittarin vihreä
## kaista: vs + jäljellä oleva varasto / jäljellä oleva aika), ja pienellä loppukirillä; liian kova alku kostautuu.
## W/S kiristää ja hellittää tavoitevauhtia, F lopettaa (keskeytys).
##
## finished(result): {"m": matka (m), "grade": arvosana, "quit": bool}.

signal finished(result: Dictionary)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Riemu := preload("res://scripts/riemu.gd")

const TEST_S := 720.0  # 12 min
const TS := 6.0  # pelisekuntia reaalisekunnissa (12 min = 2 min)
const HAPPI_M := 200.0  # anaerobinen varasto metreinä (arvio, tyypillisesti 150–250 m)
const V_MIN := 1.5
const V_MAX := 6.5
const ACC := 0.35  # m/s pelisekunnissa (vauhti ei muutu hetkessä)
const PACE_RATE := 0.8  # tavoitevauhdin muutos m/s reaalisekunnissa, kun W/S pohjassa
## Puolustusvoimien luokitus (miehet): kiitettävä ≥ 3000 m, hyvä ≥ 2700 m, välttävä alle n. 2450, heikko < 2200 m.
## Tyydyttävän alaraja 2450 on arvio (V-179).
const GRADES := [[3000.0, "Kiitettävä"], [2700.0, "Hyvä"], [2450.0, "Tyydyttävä"], [2200.0, "Välttävä"], [0.0, "Heikko"]]
## Vauhtimallit: nimi, rata (0 = 1. rata), tavoitematka, ja alkukiri (kerroin ensimmäiselle 90 s:lle).
const PACERS := [["Tikkanen", 2, 2450.0, 1.12], ["Huttunen", 3, 2750.0, 1.04], ["Pelkonen", 0, 3080.0, 1.0]]  # pelaaja radalla 1
const VAAPELI := ["Taas mennään! Tasaista vauhtia!", "Ei lähetä liian lujaa, alokkaat!", "Puolivälissä! Pitäkää vauhti!",
	"Kolme minuuttia jäljellä!", "Viimenen minuutti! Kaikki peliin!"]

var track := {}  # retki_varuskunta.gd track
var vs := 3.45  # kriittinen nopeus (m/s): main asettaa kunnosta ja humalasta
var bot := false  # testi: tavoitevauhti bot_pace-muuttujasta
var bot_pace := 3.5
var bot_quit := false

var _t := 0.0  # pelisekunnit
var _s := 0.0  # matka (m) 1. radan keskilinjaa pitkin
var _v := 0.0
var _pace := 3.6
var _happi := HAPPI_M
var _hapot_t := 0.0  # hapot: pakko hidastaa (pelisekunteja)
var _hapot_n := 0
var _fatigue := 1.0  # hapot laskevat kuntoa loppujuoksuksi
var _phase := "lahto"  # lahto | juoksu | loppu
var _lahto_t := 2.5
var _end_t := 0.0
var _ended := false
var _lap := 0
var _cam_p := Vector3.INF
var _step_t := 0.0
var _say := ""
var _say_t := 0.0
var _said := {}

var _me: Node3D
var _pacers: Array = []  # [{"ch", "lane", "v", "s"}]
var _vaapeli: Node3D
var _bubble: Label3D
var _cam: Camera3D
var _prev_cam: Camera3D
var _hud: CanvasLayer
var _ui: Control
var _keys: Control


func _ready() -> void:
	_me = Looks.make(self, Looks.player())
	Looks.add_cap(_me)  # sama päähine kuin ulkona (V-756)
	_place(_me, 0.0, 1, Vector3.ZERO)
	_me.play("Idle", 0.0)
	var green := {"shirt": Color(0.4, 0.42, 0.32), "pants": Color(0.29, 0.31, 0.23), "shoes": Color(0.92, 0.92, 0.9),
		"skin": Color(0.93, 0.78, 0.68), "hair": "Hair_Buzzed", "height": 1.78}
	var shirts := [Color(0.85, 0.85, 0.82), Color(0.4, 0.42, 0.32), Color(0.85, 0.85, 0.82)]
	var hairs := [Color(0.45, 0.35, 0.22), Color(0.15, 0.12, 0.1), Color(0.8, 0.65, 0.4)]
	for i in PACERS.size():
		var look := green.duplicate()
		look.shirt = shirts[i]  # verkkari: armeijan vihreä tai valkoinen t-paita
		look.hair_color = hairs[i]
		look.height = 1.74 + i * 0.05
		var ch := Looks.make(self, look)
		var pc: Array = PACERS[i]
		_pacers.append({"ch": ch, "lane": int(pc[1]), "v": 0.0, "s": 0.0, "goal": float(pc[2]), "kick": float(pc[3])})
		_place(ch, _pacers[i].s, _pacers[i].lane, Vector3.ZERO)
		ch.play("Idle", 0.0)
	# Vääpeli lähtöviivan ulkopuolella kasvot rataan päin (-Z), M62-asu ja baretti.
	_vaapeli = Looks.make(self, {"shirt": Color(0.36, 0.38, 0.28), "pants": Color(0.29, 0.31, 0.23), "shoes": Color(0.08, 0.08, 0.08),
		"skin": Color(0.9, 0.74, 0.62), "hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.3, 0.25), "height": 1.84})
	var S: float = track.S
	var R: float = track.R
	_vaapeli.position = Vector3(-S / 2.0 + 2.0, 0.06, float(track.get("out", R + 7.0)) + 1.6)  # radan ulkopuolella
	_vaapeli.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	_vaapeli.play("Idle_Talking", 0.0)
	Looks.add_beret(_vaapeli, Color(0.2, 0.31, 0.16))
	# Vääpeli huutaa ajat ja varoitukset radan toiselle puolelle (n. 120 m): kupla ilman etäisyysrajaa (B.BUBBLE_RANGE).
	_bubble = B.bubble(self, _vaapeli.position + Vector3(0, 2.25, 0), Color.WHITE, 0.9, true, 0.0)
	_bubble.text = ""
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 60.0
	_cam.far = 900.0
	add_child(_cam)
	_cam.current = true
	_update_cam(1.0)
	_build_hud()
	_vaapeli_say("Cooperin testi! Kaksitoista minuuttia, niin pitkälle kuin pääsee. Paikoillenne...", 2.5)


# --- Rata ----------------------------------------------------------------------------------------------------------

## Piste 1. radan keskilinjalla matkan s kohdalla (radan solmun koordinaatit). Lähtö kotisuoran alusta (+Z-puoli,
## kulku +X), vastapäivään: kaarteet keskipisteiden (±S/2, 0) ympäri. lane siirtää ulommalle radalle.
func track_pos(s: float, lane := 0) -> Vector3:
	var S: float = track.S
	var R: float = track.R + lane * float(track.lane)
	var P := 2.0 * S + 2.0 * PI * float(track.R)
	s = fposmod(s, P)
	var arc := PI * float(track.R)
	if s < S:
		return Vector3(-S / 2.0 + s, 0.06, R)
	s -= S
	if s < arc:
		var th := s / float(track.R)
		return Vector3(S / 2.0 + R * sin(th), 0.06, R * cos(th))
	s -= arc
	if s < S:
		return Vector3(S / 2.0 - s, 0.06, -R)
	s -= S
	var th2 := s / float(track.R)
	return Vector3(-S / 2.0 - R * sin(th2), 0.06, -R * cos(th2))


func lap_len() -> float:
	return 2.0 * float(track.S) + 2.0 * PI * float(track.R)


func _heading(s: float, lane := 0) -> Vector3:
	return (track_pos(s + 0.5, lane) - track_pos(s - 0.5, lane)).normalized()


func _place(ch: Node3D, s: float, lane: int, _off: Vector3) -> void:
	ch.position = track_pos(s, lane)
	ch.rotation.y = B.yaw_to(_heading(s, lane))


# --- Kulku ---------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _ended:
		return
	_say_t -= delta
	if _say_t <= 0.0:
		_bubble.text = ""
	if not bot and Lopetus.pyydetty(_phase != "loppu") or bot and bot_quit:
		_finish(_phase != "loppu")
		return
	match _phase:
		"lahto":
			_lahto_t -= delta
			if _lahto_t <= 0.0:
				_phase = "juoksu"
				Sfx.play("alert", -4.0, 1.6)  # pilli
				_vaapeli_say("HEP! Menkää!", 1.5)
		"juoksu":
			var dt := delta * TS
			var steps := maxi(1, ceili(dt / 0.5))
			for i in steps:
				_run_step(dt / steps)
				if _t >= TEST_S:
					break
			if _t >= TEST_S:
				_phase = "loppu"
				_end_t = 0.0
				_v = 0.0
				Sfx.play("alert", -2.0, 1.6)
				_me.play("Idle", 0.4)
				for pc in _pacers:
					pc.ch.play("Idle", 0.4)
				var g := grade(_s)
				_vaapeli_say("PILLI! Seis! %d metriä, %s." % [roundi(_s), g.to_lower()], 6.0)
				_loppurivi()
				if _s >= 2200.0:  # muut juoksijat taputtavat, hyvästä tuloksesta kunnolla
					Riemu.juhli(self, [_me] + _pacers.map(func(pc: Dictionary) -> Node3D: return pc.ch), 3 if _s >= 2700.0 else 1, 4.0)
				Sfx.palaute("voitto" if _s >= 2700.0 else "onnistuminen" if _s >= 2200.0 else "havio")
		"loppu":
			_end_t += delta
			_tick_loppurivi()
			if _end_t > 5.0:
				_finish(false)
				return
	_update_cam(delta)
	_ui.queue_redraw()
	_keys.set_text("%s tai [Rulla] kiristä / hellitä   %s lopeta" % [Settings.pair("forward", "back"), Lopetus.cap()])


## Pillin jälkeen kamera leikkaa juoksijan eteen, ja muut kävelevät hänen viereensä omilta radoiltaan.
func _loppurivi() -> void:
	_cam_p = Vector3.INF
	_me.rotation.y = B.yaw_to(_heading(_s, 1))
	for i in _pacers.size():
		_pacers[i].ch.play("Walk", 0.2)


func _tick_loppurivi() -> void:
	var f := _heading(_s, 1)
	var out := f.cross(Vector3.UP).normalized()
	for i in _pacers.size():
		var pc: Dictionary = _pacers[i]
		var maali: Vector3 = _me.position + out * ([-1.15, 1.05, 1.95][i] as float) - f * ([0.7, 0.5, 1.5][i] as float)
		var matka := maxf(0.0, 2.6 - _end_t * 1.5)  # kävely 1,5 m/s takaa paikalle
		pc.ch.position = maali - f * matka
		pc.ch.rotation.y = B.yaw_to(f)
		if matka <= 0.0 and pc.ch.current() == "Walk":
			pc.ch.play("Idle", 0.3)


func _run_step(dt: float) -> void:
	# Tavoitevauhti: W/S (reaaliajassa) tai testin bot_pace.
	if bot:
		_pace = clampf(bot_pace, V_MIN, V_MAX)
	else:
		var inp := clampf(Input.get_axis("back", "forward") + Syote.rullan_veto(), -1.0, 1.0)
		_pace = clampf(_pace + inp * PACE_RATE * dt / TS, V_MIN, V_MAX)
	var want := _pace
	var ve := vs * _fatigue
	if _hapot_t > 0.0:
		_hapot_t -= dt
		want = minf(want, ve * 0.6)
	_v = move_toward(_v, want, ACC * dt * (2.5 if _v < 2.0 else 1.0))
	# Varasto: yli vs kuluu, alle palautuu.
	if _v > ve:
		_happi -= (_v - ve) * dt
	else:
		_happi = minf(HAPPI_M, _happi + (ve - _v) * 0.5 * dt)
	if _happi <= 0.0:
		_happi = 0.0
		if _hapot_t <= 0.0:
			_hapot_t = 60.0
			_fatigue *= 0.96
			_hapot_n += 1
			Sfx.play("pant", -4.0)
			_vaapeli_say("Hapoilla jo! Hölkkää vähän ja jatka!", 2.5)
	_s += _v * dt
	_t += dt
	var lap := int(_s / lap_len())
	if lap > _lap:
		_lap = lap
		_vaapeli_say("%d kierrosta! Aikaa kulunut %d.%02d." % [_lap, int(_t / 60.0), int(_t) % 60], 2.5)
	for k in [[60.0, 1], [360.0, 2], [540.0, 3], [660.0, 4]]:
		if _t >= k[0] and not _said.has(k[1]):
			_said[k[1]] = true
			_vaapeli_say(VAAPELI[k[1]], 2.5)
	_place(_me, _s, 1, Vector3.ZERO)
	# Animaatio vähän nopeammin kuin oikea vauhti: aika on tiivistetty, ja muuten askel liukuisi.
	_me.play("Sprint" if _v > 2.6 else "Walk", 0.2, _v / 6.0 * 2.0 if _v > 2.6 else _v / 1.6 * 2.0)
	_step_t += _v * dt
	if _step_t > 6.0:  # askelääniä harvemmin, koska aika on tiivistetty
		_step_t = 0.0
		Sfx.play("step_grass", -16.0, randf_range(0.9, 1.1))
	# Vauhtimallit: tasainen vauhti tavoitematkasta, alkukiri ja loppukiri.
	for pc in _pacers:
		var base: float = (float(pc.goal) - 30.0) / TEST_S
		var k := float(pc.kick) if _t < 90.0 else (1.0 - (float(pc.kick) - 1.0) * 90.0 / (TEST_S - 150.0)) if _t < TEST_S - 60.0 else 1.04
		pc.v = move_toward(float(pc.v), base * k, ACC * dt)
		pc.s = float(pc.s) + float(pc.v) * dt
		_place(pc.ch, pc.s, pc.lane, Vector3.ZERO)
		pc.ch.play("Sprint", 0.2, float(pc.v) / 6.0 * 2.0)


## Tasainen vauhti, joka käyttää varaston juuri loppuun (mittarin vihreä kaista).
func even_pace() -> float:
	return clampf(vs * _fatigue + _happi / maxf(TEST_S - _t, 30.0), V_MIN, V_MAX)


static func grade(m: float) -> String:
	for g in GRADES:
		if m >= float(g[0]):
			return String(g[1])
	return "Heikko"


func _vaapeli_say(t: String, secs: float) -> void:
	_bubble.text = t
	_say = t
	_say_t = secs


func _finish(quit: bool) -> void:
	if _ended:
		return
	_ended = true
	if _prev_cam != null and is_instance_valid(_prev_cam):
		_prev_cam.current = true
	finished.emit({"m": _s, "grade": grade(_s), "quit": quit, "hapot": _hapot_n})
	queue_free()


# --- Kamera ----------------------------------------------------------------------------------------------------------

## Seurantakamera radan ulkopuolelta viistosti takaa: juoksija vasemmalla kolmanneksella, tuleva rata ja edellä
## juoksevat edessä. Testi tarkistaa juoksijan koon (vähintään 180 px pitkä) ja paikan ruudulla.
func _update_cam(delta: float) -> void:
	var p := _me.position
	var f := _heading(_s, 1)
	var out := f.cross(Vector3.UP).normalized()  # oikea = radan ulkopuoli (sisäkaarre vasemmalla)
	var eye := p - f * 4.2 + out * 2.6 + Vector3(0, 2.0, 0)
	if _phase == "loppu":
		eye = p + f * (3.9 - minf(_end_t, 3.0) * 0.12) + out * 1.0 + Vector3(0, 1.55, 0)
	# Juoksun aikana kamera kulkee juoksijan mukana (tiivistetty aika: viive jättäisi juoksijan pieneksi kauas), lopussa liukuu.
	_cam_p = _cam_p.lerp(eye, minf(delta * 2.0, 1.0)) if _phase == "loppu" and _cam_p != Vector3.INF else eye
	_cam.global_position = to_global(_cam_p)
	_cam.look_at(to_global(p + out * 0.25 + Vector3(0, 1.0, 0) if _phase == "loppu" else p + f * 2.5 + out * 0.6 + Vector3(0, 1.05, 0)))


# --- Käyttöliittymä --------------------------------------------------------------------------------------------------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	_hud.add_child(_ui)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)


func _draw_ui() -> void:
	var ci := _ui
	var sz := ci.size
	var font := ThemeDB.fallback_font
	var left := maxf(0.0, TEST_S - _t)
	var w := 700.0
	MG.box(ci, Rect2((sz.x - w) / 2.0, 14, w, 44), Color(0.08, 0.07, 0.06, 0.8), 8)
	ci.draw_string(font, Vector2((sz.x - w) / 2.0, 44), "COOPERIN TESTI · aikaa %d.%02d · matka %d m · kierros %d" % [
		int(left / 60.0), int(left) % 60, roundi(_s), _lap + 1], HORIZONTAL_ALIGNMENT_CENTER, w, 21, Color(1, 0.97, 0.9))
	if _phase != "loppu":
		_draw_mittarit(ci, sz, font)
	if _phase == "loppu":
		var bw := 560.0
		var bp := Vector2((sz.x - bw) / 2.0, sz.y - 176.0)  # alhaalla: kasvot ja kädet näkyvät
		MG.box(ci, Rect2(bp, Vector2(bw, 96)), Color(0.96, 0.92, 0.8, 0.95), 8, 0, Color(0.35, 0.25, 0.15), 3)
		ci.draw_string(font, bp + Vector2(20, 40), "12 minuuttia: %d metriä" % roundi(_s), HORIZONTAL_ALIGNMENT_LEFT, bw - 40, 26, Color(0.12, 0.08, 0.05))
		ci.draw_string(font, bp + Vector2(20, 76), "Arvosana: %s" % grade(_s), HORIZONTAL_ALIGNMENT_LEFT, bw - 40, 22, Color(0.35, 0.22, 0.1))


func _draw_mittarit(ci: Control, sz: Vector2, font: Font) -> void:
	# Vauhtimittari: tavoite (ohut), oikea vauhti (paksu) ja kestävän vauhdin kaista (vihreä), arvioitu loppumatka.
	var mr := Rect2(sz.x - 344, sz.y - 190, 320, 120)
	MG.box(ci, mr, Color(0.08, 0.07, 0.06, 0.8), 8)
	var bar := Rect2(mr.position + Vector2(16, 42), Vector2(mr.size.x - 32, 16))
	ci.draw_string(font, mr.position + Vector2(16, 28), "vauhti %.1f km/h" % (_v * 3.6), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	ci.draw_rect(bar, Color(0.25, 0.25, 0.27))
	var xv := func(v: float) -> float: return bar.position.x + clampf((v - V_MIN) / (V_MAX - V_MIN), 0.0, 1.0) * bar.size.x
	var ve := even_pace()
	ci.draw_rect(Rect2(xv.call(ve - 0.25), bar.position.y, xv.call(ve + 0.05) - xv.call(ve - 0.25), bar.size.y), Color(0.3, 0.75, 0.35))
	ci.draw_rect(Rect2(xv.call(ve + 0.05), bar.position.y, bar.end.x - xv.call(ve + 0.05), bar.size.y), Color(0.75, 0.3, 0.25, 0.7))
	ci.draw_line(Vector2(xv.call(_pace), bar.position.y - 5), Vector2(xv.call(_pace), bar.end.y + 5), Color(1, 1, 1, 0.8), 2.0)
	ci.draw_rect(Rect2(xv.call(_v) - 3, bar.position.y - 3, 6, bar.size.y + 6), Color(1, 0.85, 0.2))
	# Happi: varasto palkkina.
	var hb := Rect2(mr.position + Vector2(16, 86), Vector2(mr.size.x - 32, 14))
	ci.draw_string(font, mr.position + Vector2(16, 80), "hapot" if _hapot_t > 0.0 else "happi", HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
		Color(1, 0.5, 0.4) if _hapot_t > 0.0 else Color.WHITE)
	ci.draw_rect(hb, Color(0.25, 0.25, 0.27))
	var hf := _happi / HAPPI_M
	ci.draw_rect(Rect2(hb.position, Vector2(hb.size.x * hf, hb.size.y)), Color(0.3, 0.6, 0.95) if hf > 0.25 else Color(0.95, 0.4, 0.3))


## Testi.
func state() -> Dictionary:
	return {"t": _t, "s": _s, "v": _v, "happi": _happi, "hapot": _hapot_n, "phase": _phase, "lap": _lap}
