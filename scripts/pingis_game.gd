extends Node3D
## Pihapingis Santtua vastaan mökin nurmella sivulta kuvattuna. Ei pöytää: isoilla puumailoilla lyödään palloa ilmassa
## pelaajalta toiselle, ja se, jonka puolelle pallo putoaa maahan, häviää erän (ROUND). Kaksi erävoittoa voittaa ottelun.
## Pallo nopeutuu rallin pidetessä. Liikkeet laskee pingis_pelaaja.gd pallon oikeasta radasta (docs/pihapingis.md): lyönti
## valitaan pallon paikan mukaan (kämmen, rysty, kauhaisu matalalta, lyönti pään yltä), ja maila osuu palloon oikeasti.
## A/D liiku, W hyppy, J lyönti, K smash (kova, vain korkeasta pallosta), eteen/taakse lyödessä pitkä/lyhyt pallo.
## Ohi vastustajan ulottuvilta (ULOS!) lyönyt häviää erän itse.
## main.gd luo solmun kaukana kartan ulkopuolella ja kuuntelee finished(won, me, santtu); kutsuja poistaa solmun.
## Esc lopettaa kesken (V-345): luovutti = true ja finished(false, ...), tila palautuu kutsujan käsittelijässä.

signal finished(won: bool, my_rounds: int, santtu_rounds: int)

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Pelaaja := preload("res://scripts/pingis_pelaaja.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")

const R := Pelaaja.PALLO_R  # pallo on näkyvyyden vuoksi vähän oikeaa isompi
const G := Pelaaja.G
const VASTUS := 0.02  # ilmanvastus (1/m): kova lyönti hidastuu lennossa
const HZ := Pelaaja.HZ  # radan näytteitä sekunnissa
const HIT_Y := 1.12  # korkeus, jolle tavallinen lyönti tähdätään
const WALK := Pelaaja.NOPEUS
const X_MIN := 0.8  # kummankin pelaajan etäisyys keskilinjasta vähintään
const X_MAX := 5.6  # ja enintään
const KUPLA_LEV := 0.165  # puhekuplan leveyden puolikas ja vara (osuus kameran etäisyydestä, build.gd BUBBLE_WIDTH)
const X_ULOS := 6.2  # tätä kauemmas maahan lyöty pallo on ulkona
const X_ALKU := 2.7
const ROUNDS_TO_WIN := 2
const HIT_WORDS := ["PLOK!", "PONK!", "TÖK!", "PLÄK!", "KLONK!"]
const SANTTU_INTRO := ["Pihapingis on mun laji. Vuokraisäntä voittaa aina!", "Tällä nurmella ei oo vielä kukaan voittanu.",
	"Katotaan, mitä kaupunkilainen osaa.", "Häviäjä lämmittää saunan!"]
const SANTTU_ROUND_WIN := ["Heh, kotikenttäetu!", "Se kuulu vuokraan!", "Viides vuosi vuokraisäntänä, eikä pihapeleissä hävitä.",
	"Mitäs nyt?"]
const SANTTU_ROUND_LOSE := ["Perkele!", "Tuuripallo.", "No huh.", "Aurinko paisto silmiin!", "Mäntyyn osu, eikö?"]
const SANTTU_WIN := ["Pihapingismestari Neittävältä!", "Tuu uuestaan, harjottelet vähän."]
const SANTTU_LOSE := ["Hyvä peli. Sää saat kahvit.", "Ensi kerralla mää voitan, oikeesti."]

## Vastustaja ja paikka (Santtu mökin pihalla; #143:n koulun piha jäi poistetusta kylästä, venue = "koulu" ei käytössä).
var opp_name := "SANTTU"
var opp_title := "pihapingismestari"
var opp_look := {}  # tyhjä = Mokki.SANTTU_LOOK
var opp_skill := 1.0  # 1 = Santtu; pienempi = hitaampi ja virheherkempi
var opp_lines := {}  # intro / round_win / round_lose / win / lose -> repliikkilista (tyhjä = Santun omat)
var venue := "mokki"  # "mokki" | "koulu"
var _phase := "intro"  # intro | serve | syotto | rally | point | over | done
var luovutti := false  # Esc kesken ottelun (main.gd ei anna tuloksen tiloja)
var _t := 0.0
var _rounds := [0, 0]  # erävoitot [pelaaja, Santtu]
var _round := 1
var _server := 0  # 0 = pelaaja, 1 = Santtu (erän hävinnyt syöttää seuraavaksi)

## Pelaajat: 0 = pelaaja vasemmalla (katse +X), 1 = Santtu oikealla (katse -X).
var _pl: Array = []  # {pel (pingis_pelaaja.gd), body, bubble, say_t}
var _ball := Vector3(0, 1.3, 0)
var _vel := Vector3.ZERO
var _rata := PackedVector3Array()  # pallon lento maahan asti, HZ näytettä sekunnissa
var _rata_t := 0.0
var _held := true  # syöttäjä pitää palloa
var _last := -1  # viimeksi lyönyt
var _rally := 0
var _serve_t := 0.0
var _serve_ai_t := 0.0
var _heitto := Vector3.ZERO  # syötön pallon irtoamispaikka
var _serve_v := Vector3.ZERO
var botti := false  # testit: tietokone pelaa myös pelaajan puolesta
## Tietokoneen (Santtu ja testibotti) päätökset pallosta: {x, tapa, huti, reaktio, hetki}
var _ai := [{}, {}]
var _trail: Array[MeshInstance3D] = []
var _trail_i := 0

var _ball_node: MeshInstance3D
var _shadow: MeshInstance3D
var _cam: Camera3D
var _prev_cam: Camera3D
var _layer: CanvasLayer
var _stars: Array[Label] = []
var _round_label: Label
var _rally_label: Label
var _announce: Label
var _help: Control  # ohjeet näppäinhattuina (hint_bar.gd)
var _effects: Array = []
var _shake := 0.0


func _ready() -> void:
	add_to_group("esc_lopettaa")  # menu.gd: Esc lopettaa pelin eikä avaa taukovalikkoa
	Touch.set_extra([[KEY_J, "Lyönti"], [KEY_K, "Smash"]])
	_build_stage()
	_pl.append(_make_player(Looks.player(), -X_ALKU, 1.0, true))
	_pl.append(_make_player(Mokki.SANTTU_LOOK if opp_look.is_empty() else opp_look, X_ALKU, -1.0, false))
	_ball_node = MeshInstance3D.new()
	_ball_node.mesh = B.sphere(R, 12)
	_ball_node.material_override = B.unshaded(Color(1.0, 0.40, 0.06))  # oranssi erottuu taivaasta, ikkunoista, nurmesta ja kummankin paidasta
	add_child(_ball_node)
	_shadow = MeshInstance3D.new()
	_shadow.mesh = B.cyl(R * 1.3, R * 1.3, 0.002, 12)
	_shadow.material_override = B.unshaded(Color(0, 0, 0, 0.45))
	add_child(_shadow)
	for i in 6:
		var tr := MeshInstance3D.new()
		tr.mesh = B.sphere(R * (0.9 - i * 0.1), 8)
		tr.material_override = B.unshaded(Color(1.0, 0.55, 0.2, 0.40 - i * 0.06))
		tr.visible = false
		add_child(tr)
		_trail.append(tr)
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	_cam.position = Vector3(0, 1.7, 7.4)
	_cam.look_at(global_position + Vector3(0, 1.3, 0), Vector3.UP)
	_cam.current = true
	_build_hud()
	_start_round_intro()
	_say(1, _line("intro", SANTTU_INTRO))


func _make_player(look: Dictionary, x: float, facing: float, cap: bool) -> Dictionary:
	var body := Looks.make(self, look)
	if cap:
		Looks.add_cap(body)
	var pel: RefCounted = Pelaaja.new(body, x, facing, Color(0.85, 0.72, 0.5) if facing > 0.0 else Color(0.2, 0.45, 0.75))
	pel.x_raja = Vector2(-X_MAX, -X_MIN) if facing > 0.0 else Vector2(X_MIN, X_MAX)
	pel.askel_cb = func(kovuus: float) -> void:
		Sfx.play("askel_nurmi", lerpf(-24.0, -9.0, clampf(kovuus, 0.0, 1.0)), randf_range(0.95, 1.08))
	# Kapea kuvakulma (fov 40) suurentaa vakiokokoista kuplaa: pienennetään samaan kokoon kuin muualla pelissä.
	var bubble := B.bubble(self, Vector3(x, 2.2, 0), Color.WHITE, 0.5)
	return {"pel": pel, "body": body, "bubble": bubble, "say_t": 0.0}


# --- Kulku ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	match _phase:
		"intro":
			_kavele_paikoille()
			if _t > 1.3 and (_announce.text.begins_with("ROUND") or _announce.text.begins_with("FINAL")):
				_announce.text = "SERVE!"
				Sfx.play("alert", 0.0, 1.2)
			if _t > 2.0:
				_announce.text = ""
				_start_serve()
		"serve", "syotto", "rally":
			if botti:
				_ohjaa_kone(0, delta)
			else:
				_control_player()
			_ohjaa_kone(1, delta)
		"point":
			for i in 2:
				_pl[i].pel.kohde_v = 0.0
			if _t > 2.4:
				if _rounds.max() >= ROUNDS_TO_WIN:
					_end_game()
				else:
					_round += 1
					_start_round_intro()
		"over":
			if _t > 3.6:
				_finish()
	if _phase == "syotto":
		_step_serve(delta)
	elif not _held:
		_step_ball(delta)
	for i in 2:
		_update_player(i, delta)
	if _held:
		_ball = _pl[_server].pel.pallon_paikka()
	_ball_node.position = _ball
	_shadow.position = Vector3(_ball.x, 0.006, _ball.z)
	_update_trail()
	_update_effects(delta)
	_update_camera(delta)


## Esc: kesken ottelun luovutus, lopputuloksen aikana tuloksen ohitus.
func _input(ev: InputEvent) -> void:
	if _phase == "done" or not (ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_ESCAPE):
		return
	get_viewport().set_input_as_handled()
	luovutti = _phase != "over"
	_finish()


func _finish() -> void:
	_phase = "done"
	remove_from_group("esc_lopettaa")
	if _prev_cam != null and is_instance_valid(_prev_cam):
		_prev_cam.current = true
	_layer.visible = false
	Touch.set_extra([])
	finished.emit(not luovutti and _rounds[0] > _rounds[1], _rounds[0], _rounds[1])


func _start_round_intro() -> void:
	_phase = "intro"
	_t = 0.0
	_announce.text = "ROUND %d" % _round if _round < 3 else "FINAL ROUND"
	_round_label.text = "ERÄ %d" % _round
	_rally_label.text = ""
	_held = true
	_last = -1
	_rata = PackedVector3Array()
	_vel = Vector3.ZERO
	for i in 2:
		_pl[i].pel.vaihda_tila("valmis")
		_pl[i].pel.ei_odota()
		_pl[i].pel.ota_pallo(i == _server)
	Sfx.play("alert", -2.0, 0.8)


## Erien välissä pelaajat palaavat omin jaloin paikoilleen.
func _kavele_paikoille() -> void:
	for i in 2:
		var p: RefCounted = _pl[i].pel
		p.kohde_v = clampf((-X_ALKU if i == 0 else X_ALKU) - p.juuri.x, -0.45, 0.45) * 5.0


func _start_serve() -> void:
	_phase = "serve"
	_t = 0.0
	_rally = 0
	_ai = [{}, {}]
	_serve_ai_t = randf_range(0.9, 1.6)
	_help.set_text(_help_text(_server == 0))


func _help_text(syotto := false) -> String:
	return "%s %s   %s smash (korkeasta pallosta)   %s hyppy   eteen/taakse + lyönti: pitkä/lyhyt   [Esc] lopeta" % [
		Settings.cap("punch"), "syötä" if syotto else "lyönti", Settings.cap("kick"), Settings.cap("forward")]


func _line(key: String, fallback: Array) -> String:
	var pool: Array = opp_lines.get(key, fallback)
	return pool.pick_random()


func _end_game() -> void:
	_phase = "over"
	_t = 0.0
	var won: bool = _rounds[0] > _rounds[1]
	_announce.text = "SÄÄ VOITTI!" if won else "%s VOITTI!" % opp_name
	_say(1, _line("lose" if won else "win", SANTTU_LOSE if won else SANTTU_WIN))
	_pl[0 if won else 1].pel.vaihda_tila("voitto")
	_pl[1 if won else 0].pel.vaihda_tila("suru")
	_ilme(0 if won else 1, "nauru", 3.4)
	_ilme(1 if won else 0, "surullinen", 3.4)
	Sfx.palaute("voitto" if won else "havio")
	_help.set_text("")


# --- Ohjaus ---------------------------------------------------------------------------

func _control_player() -> void:
	var p: RefCounted = _pl[0].pel
	var move := Input.get_axis("left", "right")
	p.kohde_v = move * WALK
	if _phase == "serve" and _server == 0:
		p.kohde_v *= 0.5  # pallo kädessä kävellään
	if Input.is_action_just_pressed("forward") and _phase == "rally":
		p.hyppaa()
	if p.lyomassa():
		return
	var kind := ""
	if Input.is_action_just_pressed("punch"):
		kind = "normal"
	elif Input.is_action_just_pressed("kick"):
		kind = "smash"
	if kind != "":
		if _phase == "serve" and _server == 0 and _held:
			_serve(0)
		elif _phase == "rally":
			_swing(0, kind, move)


## Tietokone (Santtu): laskee, missä pallo on lyöntikorkeudella, juoksee sinne ja lyö oikealla hetkellä (joskus huitaisten ohi).
## Korkeasta pallosta joskus smash. Syöttää itse vuorollaan.
func _ohjaa_kone(i: int, delta: float) -> void:
	var p: RefCounted = _pl[i].pel
	var dir: float = p.suunta
	p.kohde_v = 0.0
	if _phase == "serve" and _server == i and _held:
		_serve_ai_t -= delta
		if _serve_ai_t <= 0.0:
			_serve(i)
		return
	var taito := opp_skill if i == 1 else 1.0
	if _phase == "rally" and _last == 1 - i and not _ai[i].is_empty():
		var a: Dictionary = _ai[i]
		a.reaktio = float(a.reaktio) - delta
		if a.reaktio > 0.0:
			return
		if not p.lyomassa():
			var dx: float = float(a.x) - p.juuri.x
			p.kohde_v = clampf(dx * 7.0, -WALK, WALK) * 0.97 * taito
			var plan: Dictionary = p.suunnittele(a.tapa == "smash", _rata, _rata_t)
			if plan.osuu and float(plan.aika) <= float(a.hetki):
				if a.huti:
					# Huti: maila ohittaa pallon ylä- tai alapuolelta.
					plan.piste += Vector3(0, 0.34 if float(plan.h) < 1.2 else -0.36, 0)
					plan.osuu = false
					p.lyo(plan, Vector3(dir, 0.15, 0), 0.2)
					Sfx.play("whoosh", -8.0, 1.2)
				else:
					_swing(i, a.tapa, randf_range(-1.0, 1.0) * dir, plan)
	elif _phase in ["serve", "syotto", "rally"] and not p.lyomassa():
		# Lyönnin jälkeen takaisin keskelle omaa puolta.
		p.kohde_v = clampf((-dir * (X_ALKU + 0.2) - p.juuri.x) * 2.0, -2.0, 2.0) * taito


## Mitä tietokone tekee tälle pallolle (päätetään kerran, kun vastustaja on lyönyt).
func _paata(i: int) -> void:
	var p: RefCounted = _pl[i].pel
	var taito := opp_skill if i == 1 else 1.0
	var huippu := 0.0
	for k in range(0, _rata.size(), 8):
		huippu = maxf(huippu, _rata[k].y)
	var tapa := "normal"
	var x: float = _land_x(HIT_Y) - p.suunta * 0.48
	if huippu > 2.0 and randf() < 0.4 * taito:
		var xs: float = _land_x(1.98) - p.suunta * 0.34
		if absf(xs) > X_MIN + 0.3 and absf(xs - p.juuri.x) < 1.6:
			tapa = "smash"
			x = xs
	# Pitkä ralli, kova pallo ja pitkät juoksut lisäävät huteja.
	var lento := _rata.size() / HZ
	var matka: float = absf(x - p.juuri.x)
	var huti := randf() < 0.04 + _rally * 0.011 + (0.18 if lento < 0.68 else 0.0) + maxf(0.0, matka - 1.8) * 0.08 + (1.0 - taito) * 0.6
	_ai[i] = {"x": x, "tapa": tapa, "huti": huti and not (botti and i == 0), "reaktio": randf_range(0.10, 0.18), "hetki": randf_range(0.24, 0.30)}


## Pallon x, kun se laskeutuu korkeudelle h (laskevalla kaarella).
func _land_x(h: float) -> float:
	for k in range(int(_rata_t * HZ) + 1, _rata.size()):
		if _rata[k].y <= h and _rata[k].y < _rata[k - 1].y:
			return _rata[k].x
	return _ball.x


# --- Lyönnit --------------------------------------------------------------------------

## Lyönti: pelaaja valitsee kohtaamispisteen pallon radalta, ja pallon menosuunta päätetään heti, jotta lavan voi kääntää
## siihen. aim: liikesuunta maailmassa (eteen = pitkä, taakse = lyhyt).
func _swing(i: int, kind: String, aim: float, valmis := {}) -> void:
	var p: RefCounted = _pl[i].pel
	var plan: Dictionary = valmis if not valmis.is_empty() else p.suunnittele(kind == "smash", _rata, _rata_t)
	var isku: bool = kind == "smash"
	var ylhaalta: bool = plan.laji == "yla"
	Sfx.play("whoosh", -4.0 if isku else -10.0, 1.0 if isku else 1.4)
	if not plan.osuu or _last == i or _phase != "rally":
		plan.osuu = false
		p.lyo(plan, Vector3(p.suunta, 0.12, 0), 0.6 if isku else 0.1)
		return
	var eteen: float = clampf(aim * p.suunta, -1.0, 1.0)
	var laatu := float(plan.laatu)
	var dist := 2.9 + eteen * 1.2
	# Pallo nopeutuu rallin pidetessä.
	var lento := maxf(0.64, 1.02 - _rally * 0.025) * randf_range(0.94, 1.05)
	var err := 0.05 + laatu * laatu * 0.45
	var korkeus := HIT_Y
	if isku:
		dist += 0.7
		lento = 0.50
		korkeus = 0.85
		err = (0.10 + laatu * 0.35) * (1.0 if ylhaalta else 2.8)
	plan["ulos"] = _tahtaa(i, plan.piste, dist, lento, korkeus, err)
	plan["isku"] = isku
	p.lyo(plan, _lavan_suunta(p.suunta, plan.ulos, _tulonopeus(float(plan.aika)), ylhaalta), 1.0 if isku else 0.15)


## Lapa puolittaa tulevan ja lähtevän pallon suunnan; ei kuitenkaan käänny yli 50° menosuunnasta.
func _lavan_suunta(dir: float, ulos: Vector3, sisaan: Vector3, ylhaalta: bool) -> Vector3:
	var n := (ulos * 1.25 - sisaan).normalized()
	n.y = clampf(n.y, -0.55, 0.35 if ylhaalta else 0.72)
	n.x = dir * maxf(absf(n.x), 0.6)
	return n.normalized()


func _tulonopeus(aika: float) -> Vector3:
	var k := clampi(roundi((_rata_t + aika) * HZ), 1, _rata.size() - 1)
	return (_rata[k] - _rata[k - 1]) * HZ


## Lähtönopeus, jolla pallo on vastustajan puolella etäisyydellä dist keskilinjasta korkeudella h ajassa lento; err heittää
## kohdetta ja kaarta. Sivusuunnassa vuoroin vastustajan kämmenelle ja rystylle.
func _tahtaa(i: int, mista: Vector3, dist: float, lento: float, h: float, err: float) -> Vector3:
	var dir: float = _pl[i].pel.suunta
	var vast: RefCounted = _pl[1 - i].pel
	var sivu := randf_range(0.28, 0.5) if randf() < 0.6 else randf_range(-0.42, -0.24)
	var kohde := Vector3(dir * (dist + randf_range(-1.0, 1.0) * err * 2.5), h, vast.suunta * sivu)
	var v := (kohde - mista) / lento + Vector3(0, G * lento / 2.0, 0)
	for k in 4:  # ilmanvastus: haarukoidaan
		var r := _lenna(mista, v, lento)
		v += (kohde - r[r.size() - 1]) / lento
	return v + Vector3(0, randf_range(-1.0, 1.0) * err * 1.2, 0)


## Pallon lento pisteestä p nopeudella v0 maahan asti (tai ajan kesto).
func _lenna(p: Vector3, v0: Vector3, kesto := 4.0) -> PackedVector3Array:
	var out := PackedVector3Array([p])
	var dt := 1.0 / HZ
	for k in roundi(kesto * HZ):
		v0 += (Vector3(0, -G, 0) - v0 * v0.length() * VASTUS) * dt
		p += v0 * dt
		out.append(p)
		if kesto > 3.0 and p.y <= R:
			break
	return out


func _serve(i: int) -> void:
	if _phase != "serve":
		return
	_phase = "syotto"
	_t = 0.0
	_serve_t = 0.0
	_last = -1
	var p: RefCounted = _pl[i].pel
	p.kohde_v = 0.0
	_serve_v = _tahtaa(i, p.syottopiste(), randf_range(2.5, 3.2), 1.05, HIT_Y, 0.05)
	p.syota(_lavan_suunta(p.suunta, _serve_v, Vector3(0, -1.5, 0), false))
	p._l["ulos"] = _serve_v
	p._l["isku"] = false
	_help.set_text(_help_text())


## Syötön heitto: pallo irtoaa kädestä ja nousee osumapisteen kautta.
func _step_serve(delta: float) -> void:
	_serve_t += delta
	var p: RefCounted = _pl[_server].pel
	if _serve_t < Pelaaja.HEITTO_T:
		return
	if _held:
		_held = false
		_heitto = p.pallon_paikka()
		p.ota_pallo(false)
	var kesto := Pelaaja.SYOTTO_T - Pelaaja.HEITTO_T
	var t := minf(_serve_t - Pelaaja.HEITTO_T, kesto)
	var v0: Vector3 = (p.syottopiste_l() - _heitto) / kesto + Vector3(0, G * kesto / 2.0, 0)
	_ball = _heitto + v0 * t - Vector3(0, G * t * t / 2.0, 0)
	_vel = v0 - Vector3(0, G * t, 0)


## Maila kohtaa pallon: pallo lähtee kohtaamispisteestä suunniteltuun suuntaan.
func _osuma(i: int, yli: float) -> void:
	var p: RefCounted = _pl[i].pel
	var plan: Dictionary = p._l
	_phase = "rally"
	_held = false
	_last = i
	_rally += 1
	_vel = plan.ulos
	_rata = _lenna(plan.piste, _vel)
	_rata_t = yli
	_ball = _rata[mini(int(yli * HZ), _rata.size() - 1)]
	_rally_label.text = "RALLI %d" % _rally if _rally >= 2 else ""
	Sfx.play("pingis", 2.0 if plan.isku else 0.0, randf_range(0.97, 1.03) * (1.12 if plan.isku else 1.0))
	if plan.isku:
		_effect("SMASH!", _ball + Vector3(0, 0.75, 0.2), Color(1.0, 0.45, 0.1), 0.95)
		Sfx.play("punch_heavy", -6.0, 1.5)
		_shake = 0.25
		_ilme(i, "vihainen", 0.7)
	elif randf() < 0.35:
		_effect(HIT_WORDS.pick_random(), Vector3(_ball.x, maxf(_ball.y + 0.35, 2.15), 0.2), Color(1, 0.9, 0.3), 0.7)
	p.ei_odota()
	_pl[1 - i].pel.havahdu()
	_paata(1 - i)


func _update_player(i: int, delta: float) -> void:
	var p: Dictionary = _pl[i]
	var pel: RefCounted = p.pel
	if _phase == "rally" and _last == 1 - i and not _rata.is_empty():
		pel.odota(_rata, _rata_t)
	elif _phase != "rally" or _last == i:
		pel.ei_odota()
	pel.katse = _ball if _phase in ["rally", "point", "syotto"] or _server == i else _pl[1 - i].pel.juuri + Vector3(0, 1.55, 0)
	pel.paivita(delta)
	var yli: float = pel.osuma_nyt()
	if yli >= 0.0 and _phase in ["rally", "syotto"]:
		_osuma(i, yli)
	# Kupla puhujan yllä, mutta niin, ettei se rajaudu ruudun reunaan.
	var reuna := _cam.position.z * (tan(deg_to_rad(_cam.fov / 2.0)) * get_viewport().get_visible_rect().size.aspect() - KUPLA_LEV)
	(p.bubble as Label3D).position = Vector3(clampf(pel.juuri.x, _cam.position.x - reuna, _cam.position.x + reuna), 2.2 + pel.y, 0)
	if p.say_t > 0.0:
		p.say_t -= delta
		if p.say_t <= 0.0:
			(p.bubble as Label3D).text = ""


# --- Pallo ja erät -------------------------------------------------------------------

func _step_ball(delta: float) -> void:
	if not _rata.is_empty():
		_rata_t += delta
		var k := int(_rata_t * HZ)
		if k < _rata.size() - 1:
			_ball = _rata[k].lerp(_rata[k + 1], _rata_t * HZ - k)
			_vel = (_rata[k + 1] - _rata[k]) * HZ
			return
		_ball = _rata[_rata.size() - 1]
		_rata = PackedVector3Array()
	else:
		_vel.y -= G * delta
		_ball += _vel * delta
	if _ball.y - R > 0.0:
		return
	# Nurmelle: vaimea pomppu ja vieritys.
	_ball.y = R
	var isku := absf(_vel.y)
	_vel.y = -_vel.y * 0.42 if isku > 0.5 else 0.0
	var kitka := 0.6 if isku > 0.5 else exp(-2.2 * delta)
	_vel.x *= kitka
	_vel.z *= kitka
	if isku > 1.0:
		Sfx.play("pingis", -10.0, 0.7)
	if _phase != "rally":
		return
	# Erän häviää se, jonka puolelle pallo putosi; ulos (kauas yli) tai omalle puolelle lyönyt häviää itse.
	var side := 0 if _ball.x < 0.0 else 1
	var why := "PUDOTUS!"
	var loser := side
	if absf(_ball.x) > X_ULOS and side != _last:
		loser = _last
		why = "ULOS!"
	elif side == _last:
		why = "LYHYT!"
	_round_over(1 - loser, why)


func _round_over(winner: int, why: String) -> void:
	_rounds[winner] += 1
	_phase = "point"
	_t = 0.0
	_server = 1 - winner
	_stars[winner].text = "★".repeat(_rounds[winner])
	_announce.text = "%s  %s VOITTAA ERÄN" % [why, "SÄÄ" if winner == 0 else opp_name]
	Sfx.play("punch_heavy", -4.0, 0.8)
	Sfx.palaute("onnistuminen" if winner == 0 else "virhe")
	_pl[winner].pel.vaihda_tila("ilo")
	_pl[1 - winner].pel.vaihda_tila("suru")
	_ilme(winner, "nauru", 2.2)
	_ilme(1 - winner, ["surullinen", "vihainen"].pick_random(), 2.2)
	_say(1, _line("round_lose" if winner == 0 else "round_win", SANTTU_ROUND_LOSE if winner == 0 else SANTTU_ROUND_WIN))
	if _rally >= 8:
		_effect("%d LYÖNNIN RALLI!" % _rally, Vector3(0, 1.3, 0.3), Color(1.0, 0.8, 0.2), 1.2)


func _ilme(i: int, nimi: String, kesto: float) -> void:
	var n: Node = (_pl[i].body as Node3D).get_node_or_null("Ilmeet")
	if n != null:
		n.call("hetki", nimi, kesto)


func _say(i: int, text: String) -> void:
	var p: Dictionary = _pl[i]
	(p.bubble as Label3D).text = text
	p.say_t = 2.4
	if i == 1:
		Sfx.babble(p.body, "kassa", text)


# --- Efektit ja kamera --------------------------------------------------------------------

func _update_trail() -> void:
	var fast := _vel.length() > 7.0 and not _held
	_trail_i = (_trail_i + 1) % 2
	if _trail_i == 0:
		for k in range(_trail.size() - 1, 0, -1):
			_trail[k].position = _trail[k - 1].position
			_trail[k].visible = _trail[k - 1].visible
		_trail[0].position = _ball_node.position
		_trail[0].visible = fast


func _effect(text: String, pos: Vector3, col: Color, size: float) -> void:
	var l := B.label(self, text, pos, int(44 * size), col, true)
	l.outline_size = 12
	_effects.append([l, 0.0])


func _update_effects(delta: float) -> void:
	for e in _effects.duplicate():
		var l: Label3D = e[0]
		e[1] += delta
		var t: float = e[1]
		l.position.y += delta * 1.0
		l.scale = Vector3.ONE * (1.0 + t * 0.4)
		l.modulate.a = 1.0 - smoothstep(0.25, 0.7, t)
		l.outline_modulate.a = l.modulate.a
		if t > 0.7:
			l.queue_free()
			_effects.erase(e)


## Kamera sivulta: rajaus lasketaan niin, että molemmat pelaajat mahtuvat juuri kuvaan, joten liikkeet näkyvät isoina.
func _update_camera(delta: float) -> void:
	var a: float = _pl[0].pel.juuri.x
	var b: float = _pl[1].pel.juuri.x
	var koko := get_viewport().get_visible_rect().size
	var puoli := (b - a) / 2.0 + 1.55
	var z := clampf(puoli / (tan(deg_to_rad(_cam.fov / 2.0)) * koko.x / maxf(koko.y, 1.0)), 5.6, 11.0)
	var target := Vector3((a + b) / 2.0, 1.75, z)
	_cam.position = _cam.position.lerp(target, 1.0 - exp(-4.0 * delta))
	_shake = maxf(0.0, _shake - delta)
	var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.12
	_cam.position += off
	_cam.look_at(global_position + Vector3(_cam.position.x, 1.42, 0) + off, Vector3.UP)


# --- Näyttämö ja HUD ------------------------------------------------------------------------

## Mökin nurmi iltapäivällä: keskiraja köytenä maassa, mäntyjä, tumma pystylautamökki ja järvi taustalla.
func _build_stage() -> void:
	var grass := B.shader_mat("res://shaders/ground.gdshader", {
		"color_a": Color(0.3, 0.42, 0.18), "color_b": Color(0.45, 0.52, 0.26)})
	var lawn := B.box(self, Vector3(120, 0.2, 120), Vector3(0, -0.1, -30), Color.WHITE, false) as MeshInstance3D
	lawn.material_override = grass
	# Keskiraja: valkoinen köysi maassa ja reunatapit.
	B.box(self, Vector3(0.04, 0.02, 3.0), Vector3(0, 0.01, 0), Color(0.95, 0.95, 0.9), false)
	for sx in [-X_ULOS, X_ULOS]:
		B.mesh(self, B.cyl(0.03, 0.03, 0.35, 6), Vector3(sx, 0.17, -0.8), Color(0.9, 0.5, 0.1))
	if venue == "koulu":
		_build_school_backdrop()
		return
	# Mökki taustalla: tumma pystylauta, peltikatto ja ikkunat.
	var wall := Color(0.24, 0.15, 0.09)
	B.box(self, Vector3(9.4, 2.6, 5.0), Vector3(-3.0, 1.3, -12.0), wall, false)
	for i in 20:
		B.box(self, Vector3(0.03, 2.6, 0.02), Vector3(-7.5 + i * 0.47, 1.3, -9.49), wall.lightened(0.14), false)
	var roof := PrismMesh.new()
	roof.size = Vector3(6.0, 1.2, 10.4)
	B.mesh(self, roof, Vector3(-3.0, 3.2, -12.0), Color(0.2, 0.2, 0.22), Vector3(0, 90, 0))
	for wx in [-5.5, -2.0, 0.8]:
		B.box(self, Vector3(1.2, 1.0, 0.05), Vector3(wx, 1.5, -9.47), Color(0.75, 0.82, 0.85), false)
		B.box(self, Vector3(1.3, 1.1, 0.04), Vector3(wx, 1.5, -9.48), Color(0.94, 0.94, 0.9), false)
	# Järvi ja vastaranta.
	B.box(self, Vector3(120, 0.05, 30), Vector3(0, 0.02, -40), Color(0.25, 0.38, 0.45), false)
	for i in 30:
		var x := -40.0 + i * 2.8 + randf_range(-0.8, 0.8)
		var s := randf_range(0.8, 1.3)
		B.mesh(self, B.cyl(0.05, 0.12, 3.0 * s, 6), Vector3(x, 1.5 * s, -56), Color(0.35, 0.25, 0.16))
		B.mesh(self, B.cyl(0.02, 1.1 * s, 3.4 * s, 7), Vector3(x, 4.2 * s, -56), Color(0.14, 0.25, 0.13))
	# Männyt pihan reunoilla.
	for tp in [Vector2(-9.5, -5.0), Vector2(8.5, -6.0), Vector2(11.0, -2.5), Vector2(-12.0, -1.5), Vector2(4.5, -14.0)]:
		B.mesh(self, B.cyl(0.18, 0.28, 7.0, 8), Vector3(tp.x, 3.5, tp.y), Color(0.4, 0.27, 0.16))
		for k in 3:
			B.mesh(self, B.cyl(0.03, 1.4 - k * 0.3, 2.0, 8), Vector3(tp.x, 5.2 + k * 1.2, tp.y), Color(0.15, 0.27, 0.14))


## Koulun piha (#143): tiilinen koulurakennus taustalla, verkkoaita ja jalkapallomaali, ei järveä.
func _build_school_backdrop() -> void:
	var brick := Color(0.62, 0.3, 0.2)
	B.box(self, Vector3(22.0, 4.6, 5.0), Vector3(-2.0, 2.3, -13.0), brick, false)
	for i in 28:
		B.box(self, Vector3(0.03, 4.6, 0.02), Vector3(-12.5 + i * 0.8, 2.3, -10.49), brick.darkened(0.12), false)
	B.box(self, Vector3(22.4, 0.3, 5.4), Vector3(-2.0, 4.75, -13.0), Color(0.2, 0.2, 0.22), false)
	for wx in range(-11, 8, 3):
		B.box(self, Vector3(1.6, 1.5, 0.05), Vector3(float(wx), 2.6, -10.47), Color(0.94, 0.94, 0.9), false)
		B.box(self, Vector3(1.4, 1.3, 0.06), Vector3(float(wx), 2.6, -10.48), Color(0.4, 0.55, 0.65), false)
	B.box(self, Vector3(2.4, 2.4, 0.08), Vector3(5.5, 1.3, -10.46), Color(0.3, 0.2, 0.12), false)  # ovi
	var sign := B.sign_plate(self, "VAALAN KOULU", Color(0.96, 0.94, 0.88), Color(0.15, 0.2, 0.4), 0.4, 48, Color(0.15, 0.2, 0.4), "funkis", {"laji": Kyltit.EMALI})
	sign.position = Vector3(-2.0, 3.9, -10.44)
	# Verkkoaita tuolla puolen pihaa ja jalkapallomaali.
	for i in 20:
		B.mesh(self, B.cyl(0.03, 0.03, 1.8, 6), Vector3(-14.0 + i * 1.5, 0.9, -7.5), Color(0.45, 0.47, 0.5))
	B.box(self, Vector3(30.0, 1.6, 0.02), Vector3(0.0, 0.9, -7.5), Color(0.6, 0.62, 0.65, 0.35), false)
	for gx in [-9.0, -5.0]:
		B.mesh(self, B.cyl(0.06, 0.06, 2.0, 8), Vector3(gx, 1.0, -6.0), Color.WHITE)
	B.box(self, Vector3(4.0, 0.08, 0.08), Vector3(-7.0, 2.0, -6.0), Color.WHITE, false)


func _build_hud() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)
	for left in [true, false]:
		var l := _big_label(root, 30)
		l.text = "SÄÄ" if left else ("%s – %s" % [opp_name, opp_title] if opp_title != "" else opp_name)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT
		l.anchor_left = 0.0 if left else 0.5
		l.anchor_right = 0.5 if left else 1.0
		l.offset_left = 34 if left else 90
		l.offset_right = -90 if left else -34
		l.offset_top = 20
		l.offset_bottom = 60
		# Erävoitot tähtinä nimen alla kuten Street Fighterissa.
		var st := _big_label(root, 34)
		st.add_theme_color_override("font_color", Color(1.0, 0.8, 0.1))
		st.horizontal_alignment = l.horizontal_alignment
		st.anchor_left = l.anchor_left
		st.anchor_right = l.anchor_right
		st.offset_left = l.offset_left
		st.offset_right = l.offset_right
		st.offset_top = 60
		st.offset_bottom = 100
		_stars.append(st)
	_round_label = _big_label(root, 40)
	_round_label.anchor_left = 0.5
	_round_label.anchor_right = 0.5
	_round_label.offset_left = -110
	_round_label.offset_right = 110
	_round_label.offset_top = 14
	_round_label.offset_bottom = 66
	_rally_label = _big_label(root, 26)
	_rally_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
	_rally_label.anchor_left = 0.5
	_rally_label.anchor_right = 0.5
	_rally_label.offset_left = -110
	_rally_label.offset_right = 110
	_rally_label.offset_top = 66
	_rally_label.offset_bottom = 100
	_announce = _big_label(root, 56)  # ylhäällä: pelaajat ja puhekupla jäävät näkyviin
	_announce.anchor_right = 1.0
	_announce.anchor_top = 0.0
	_announce.anchor_bottom = 0.0
	_announce.offset_top = 104
	_announce.offset_bottom = 176
	_announce.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	_announce.add_theme_color_override("font_outline_color", Color(0.5, 0.05, 0.0))
	_announce.add_theme_constant_override("outline_size", 20)
	_help = preload("res://scripts/hint_bar.gd").new()  # näppäinohjeet hattuina, näppäimet asetuksista
	_help.compact = true
	_help.centered = true
	root.add_child(_help)


func _big_label(root: Control, size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", maxi(6, size / 5))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return l
