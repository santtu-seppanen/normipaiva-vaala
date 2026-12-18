extends CanvasLayer
## Bingoilta City Bingossa (#111 idea 16, Kauppakadun ja Lönnrotinkadun kulma). Puhdas 2D: bingopöydän pinta lähikuvassa
## (kolme korttia, leimasin, kahvikuppi) ja salin numerotaulu pöydän takana, ei hahmoja. Kuuluttaja huutaa numeron
## muutaman sekunnin välein (75 numeroa, sarakkeet B 1–15, I 16–30, N 31–45, G 46–60, O 61–75); pelaaja leimaa sen
## korteistaan ja huutaa BINGO, kun kierroksen kuvio on leimattu, ennen kuin joku salin muista pelaajista ehtii.
##   Kierros 1: yksi rivi (vaaka, pysty tai lävistäjä). Kierros 2: kaksi riviä samalla kortilla.
## Salin muut pelaajat (RIVALS) pelaavat oikeilla korteilla samoista numeroista: kun jonkun kuvio täyttyy, hän huutaa
## pienen viiveen päästä. Numerotaulun lamput näyttävät kaikki huudetut numerot, joten ohi menneen numeron voi leimata
## myöhemmin. Leima on mustetta eikä lähde pois: huutamaton numero ei kelpaa valvojalle, ja väärä huuto nolottaa.
## Ohjaus: liiku ruuduissa (tai hiirellä), E leimaa, Q seuraava kortti, hyppy huutaa BINGO, F / Esc lähtee kesken.
## finished(r): {"quit", "voitot": [bool, bool], "vaarat": int, "kierroksia": int}.

signal finished(r: Dictionary)

const MG := preload("res://scripts/mg_draw.gd")
const HintBar := preload("res://scripts/hint_bar.gd")

const LETTERS := ["B", "I", "N", "G", "O"]
const LETTER_COL := [Color(0.2, 0.42, 0.85), Color(0.85, 0.2, 0.2), Color(0.93, 0.93, 0.9), Color(0.2, 0.65, 0.3), Color(0.95, 0.6, 0.12)]
const CARDS := 3
## Salin muut pelaajat ja heidän korttinsa (yhteensä 6 korttia pelaajan kolmea vastaan: voitto noin joka kolmas kierros).
const RIVALS := [["Eila", 2], ["Raili", 1], ["Martta", 1], ["Veikko", 1], ["Aune", 1]]
const ROUNDS := [
	{"nimi": "Yksi rivi", "rivit": 1, "vali": 2.8, "palkinto": "kahvipaketti ja lenkkimakkara"},
	{"nimi": "Kaksi riviä", "rivit": 2, "vali": 2.5, "palkinto": "K-kaupan ostokortti"},
]
const SHOUT_DELAY := Vector2(1.2, 2.6)  # salin pelaajan huuto kuvion täyttymisestä (s)
const VIEW := Vector2(1280, 720)  # piirron suunnittelukoko: skaalataan ruutuun
const WALL_H := 194.0
const CELL := 60.0
const CARD_W := CELL * 5 + 24.0
const CARD_H := 44.0 + CELL * 5 + 24.0
const CARD_Y := 210.0
const INK := Color(0.82, 0.1, 0.42)

var drunk := 0.0  # humala: numerot ja leimasin huojuvat
var bot := false  # testi: syöte ohjelmasta, kiinteä aika-askel
var seed_i := -1  # >= 0: sama arvonta joka kerta (testi)
var mute := false  # testin simulaatio: ei ääniä

var _rng := RandomNumberGenerator.new()
var _root: Control
var _keys: Control
var _font: Font
var _cards: Array = []  # [kortti][r * 5 + c] = numero
var _stamps: Array = []  # [kortti][r * 5 + c] = leiman ikä sekunteina tai -1
var _jitter: Array = []  # [kortti][i] = Vector3(dx, dy, kierto)
var _rivals: Array = []  # {"nimi", "kortit": [[25]]}
var _order: Array = []
var _n := 0  # huudettuja
var _called := {}
var _call_t := 0.0
var _ball_age := 9.0
var _round := 0
var _phase := "alku"
var _t := 0.0
var _phase_t := 0.0
var _cur := Vector2i(0, 0)  # x = sarake 0–14 (kortti * 5 + sarake), y = rivi
var _rep := {}  # näppäintoisto: toiminto -> aika seuraavaan
var _stamp_anim := 9.0
var _rival_shout := {}  # {"t": float, "nimi": String}
var _winner := ""  # "" = pelaaja
var _voitot: Array = []
var _vaarat := 0
var _story := ""
var _story_t := 0.0
var _shake := 0.0
var _flash := 0.0
var _sparks: Array = []
var _done := false
var _press := {}  # bot: tässä ruudussa painetut toiminnot


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 6
	_font = ThemeDB.fallback_font
	if seed_i >= 0:
		_rng.seed = seed_i
	else:
		_rng.randomize()
	_root = Control.new()
	_root.anchor_right = 1.0
	_root.anchor_bottom = 1.0
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.draw.connect(_draw_root)
	add_child(_root)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_new_round()


# --- Kortit ja arvonta -----------------------------------------------------------------------------------------

## Bingokortti: joka sarakkeessa viisi eri numeroa sarakkeen viidentoista joukosta, nousevassa järjestyksessä.
func _make_card() -> Array:
	var card: Array = []
	card.resize(25)
	for c in 5:
		var pool: Array = range(c * 15 + 1, c * 15 + 16)
		for i in range(pool.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var tmp = pool[i]
			pool[i] = pool[j]
			pool[j] = tmp
		var pick: Array = pool.slice(0, 5)
		pick.sort()
		for r in 5:
			card[r * 5 + c] = pick[r]
	return card


func _new_round() -> void:
	_cards.clear()
	_stamps.clear()
	_jitter.clear()
	for k in CARDS:
		_cards.append(_make_card())
		var st: Array = []
		var ji: Array = []
		for i in 25:
			st.append(-1.0)
			ji.append(Vector3(_rng.randf_range(-4, 4), _rng.randf_range(-4, 4), _rng.randf_range(0, TAU)))
		_stamps.append(st)
		_jitter.append(ji)
	_rivals.clear()
	for rv in RIVALS:
		var cs: Array = []
		for k in int(rv[1]):
			cs.append(_make_card())
		_rivals.append({"nimi": rv[0], "kortit": cs})
	_order = range(1, 76)
	for i in range(_order.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp = _order[i]
		_order[i] = _order[j]
		_order[j] = tmp
	_n = 0
	_called.clear()
	_rival_shout = {}
	_winner = ""
	_ball_age = 9.0
	_set_phase("alku")
	_tell("Kierros %d: %s. Palkintona %s." % [_round + 1, ROUNDS[_round].nimi.to_lower(), ROUNDS[_round].palkinto], 99.0)


func _set_phase(p: String) -> void:
	_phase = p
	_phase_t = 0.0


func _tell(t: String, secs := 4.0) -> void:
	_story = t
	_story_t = secs


## Kortin valmiit rivit (5 vaakaa, 5 pystyä, 2 lävistäjää): kaikki numerot huudettu ja, jos leimat annetaan, leimattu.
func _lines(card: Array, stamps = null) -> Array:
	var out: Array = []
	var sets: Array = []
	for r in 5:
		sets.append([r * 5, r * 5 + 1, r * 5 + 2, r * 5 + 3, r * 5 + 4])
	for c in 5:
		sets.append([c, 5 + c, 10 + c, 15 + c, 20 + c])
	sets.append([0, 6, 12, 18, 24])
	sets.append([4, 8, 12, 16, 20])
	for s in sets:
		var ok := true
		for i in s:
			if not _called.has(card[i]) or (stamps != null and stamps[i] < 0.0):
				ok = false
				break
		if ok:
			out.append(s)
	return out


func _need() -> int:
	return int(ROUNDS[_round].rivit)


## Pelaajan kortti, jolla kierroksen kuvio on leimattu (-1 = ei ole).
func bingo_card() -> int:
	for k in CARDS:
		if _lines(_cards[k], _stamps[k]).size() >= _need():
			return k
	return -1


func _call_next() -> void:
	if _n >= _order.size():
		return
	var num: int = _order[_n]
	_n += 1
	_called[num] = true
	_ball_age = 0.0
	if not mute:
		Sfx.play("pickup", -8.0, 0.9 + 0.04 * ((num - 1) / 15))
	_tell("Kuuluttaja: \"%s %d.\"" % [LETTERS[(num - 1) / 15], num], 3.0)
	if _rival_shout.is_empty():
		for rv in _rivals:
			for card in rv.kortit:
				if _lines(card).size() >= _need():
					var t := _t + _rng.randf_range(SHOUT_DELAY.x, SHOUT_DELAY.y)
					if _rival_shout.is_empty() or t < float(_rival_shout.t):
						_rival_shout = {"t": t, "nimi": rv.nimi}


# --- Testin ja pelin syöte -------------------------------------------------------------------------------------

func phase() -> String:
	return _phase


func round_i() -> int:
	return _round


func called() -> Array:
	return _order.slice(0, _n)


func cards() -> Array:
	return _cards


func cursor() -> Vector2i:
	return _cur


func false_shouts() -> int:
	return _vaarat


## Testi: arvonta alkaa näillä numeroilla (loput entisessä järjestyksessä).
func rig(first: Array) -> void:
	var rest: Array = _order.filter(func(n: int) -> bool: return not n in first)
	_order = first.duplicate() + rest


## Testi: salin pelaajan kortin numerot (kortti 0 = Eilan ensimmäinen).
func rival_card(i: int) -> Array:
	var all: Array = []
	for rv in _rivals:
		all.append_array(rv.kortit)
	return all[i]


## Testi ja Esc: lähde kesken illan.
func quit() -> void:
	_finish(true)


func story() -> String:
	return _story if _story_t > 0.0 else ""


func winner() -> String:
	return _winner


## Testin simulaatio: yksi kierros ilman piirtoa. Täydellinen pelaaja (leimaa kaiken, huutaa heti) voittaa, jos hänen
## kuvionsa täyttyy samalla tai aiemmalla numerolla kuin salin muiden. Palauttaa [voittiko pelaaja, huutoja].
func simulate_round(round_idx: int) -> Array:
	_round = round_idx
	_new_round()
	while _n < 75:
		_call_next()
		stamp_all_called()
		if bingo_card() >= 0:
			return [true, _n]
		if not _rival_shout.is_empty():
			return [false, _n]
	return [false, _n]


func press(action: String) -> void:
	_press[action] = true


func set_cursor(card: int, r: int, c: int) -> void:
	_cur = Vector2i(card * 5 + c, r)


## Leimaa kohdistimen ruudun. Palauttaa true, jos ruutuun tuli leima (ei ollut jo leimattu).
func stamp() -> bool:
	var k := _cur.x / 5
	var i := _cur.y * 5 + _cur.x % 5
	_stamp_anim = 0.0
	if _stamps[k][i] >= 0.0:
		return false
	_stamps[k][i] = 0.0
	Sfx.play("step_wood", -9.0, 1.7)
	var p := _cell_center(k, _cur.y, _cur.x % 5)
	MG.sparks_burst(_sparks, p, INK, 7)
	if not _called.has(_cards[k][i]) and _phase == "peli":
		_tell("Hups: numeroa %d ei ole huudettu. Muste ei lähde pois." % _cards[k][i], 2.5)
	return true


## Testi: leimaa kaikki huudetut numerot pelaajan korteista.
func stamp_all_called() -> void:
	for k in CARDS:
		for i in 25:
			if _called.has(_cards[k][i]) and _stamps[k][i] < 0.0:
				_stamps[k][i] = 0.0


func shout() -> void:
	if _phase != "peli":
		return
	var k := bingo_card()
	if k >= 0:
		_winner = ""
		_rival_shout = {}
		_flash = 1.0
		_shake = 0.6
		Sfx.play("win_small", -4.0)
		for i in 5:
			MG.sparks_burst(_sparks, _card_pos(k) + Vector2(_rng.randf_range(30, CARD_W - 30), _rng.randf_range(40, CARD_H - 30)),
				Color(1.0, 0.85, 0.3), 12)
		_tell("BINGO! Sali hiljenee, ja valvoja tulee tarkistamaan korttisi.", 9.0)
		_set_phase("tarkistus")
		return
	_vaarat += 1
	_shake = 1.0
	Sfx.play("alert", -8.0, 0.8)
	var almost := false
	for c in CARDS:
		if _lines(_cards[c]).size() >= _need():
			almost = true
	if almost:
		_tell("Valvoja: \"Rivi on huudettu, mutta leimat puuttuu. Leimaa ensin.\" Sali naurahtaa.", 3.5)
	else:
		_tell("Valvoja: \"Ei ole bingoa.\" Koko sali kääntyy katsomaan. Kuuluttaja jatkaa.", 3.5)


func _act(action: String) -> bool:
	return _press.has(action) or (not bot and Input.is_action_just_pressed(action))


## Näppäintoisto liikkeelle: ensimmäinen askel heti, sitten viive ja tasainen toisto.
func _step(action: String, delta: float) -> bool:
	if _press.has(action):
		return true
	if bot or not Input.is_action_pressed(action):
		_rep.erase(action)
		return false
	if not _rep.has(action):
		_rep[action] = 0.24
		return true
	_rep[action] -= delta
	if _rep[action] <= 0.0:
		_rep[action] = 0.075
		return true
	return false


func _input(ev: InputEvent) -> void:
	if bot or _done:
		return
	if ev is InputEventMouseMotion or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		var hit := _cell_at(_to_view(ev.position))
		if hit.x >= 0:
			_cur = Vector2i(hit.x * 5 + hit.z, hit.y)
			if ev is InputEventMouseButton and _phase == "peli":
				stamp()


func _process(delta: float) -> void:
	if bot:
		delta = 1.0 / 60.0
	_root.queue_redraw()
	_t += delta
	_phase_t += delta
	_ball_age += delta
	_stamp_anim += delta
	_flash = maxf(0.0, _flash - delta * 1.5)
	_shake = maxf(0.0, _shake - delta * 3.0)
	_story_t -= delta
	MG.sparks_step(_sparks, delta)
	for k in CARDS:
		for i in 25:
			if _stamps[k][i] >= 0.0:
				_stamps[k][i] += delta
	if _done:
		_press.clear()
		return
	if not bot and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		_finish(true)
		return
	var move := "%s %s ruutu   %s leimaa   %s seuraava kortti" % [Settings.pair("left", "right"), Settings.pair("forward", "back"),
		Settings.cap("interact"), Settings.cap("bell")]
	match _phase:
		"alku":
			_keys.set_text("%s aloita kierros   %s lähde" % [Settings.cap("interact"), Settings.cap("mount")])
			if _phase_t > 0.5 and (_act("interact") or (bot and _phase_t > 1.0)):
				_set_phase("peli")
				_call_t = 1.2
				_tell("Kuuluttaja: \"Hyvää iltaa ja onnea peliin. Numerot tulevat.\"", 2.0)
		"peli":
			_keys.set_text("%s   %s huuda BINGO   %s lähde" % [move, Settings.cap("jump"), Settings.cap("mount")])
			_move(delta)
			if _act("interact"):
				stamp()
			if _act("jump"):
				shout()
			if _phase == "peli":
				_call_t -= delta
				if not _rival_shout.is_empty() and _t >= float(_rival_shout.t):
					_winner = String(_rival_shout.nimi)
					Sfx.play("lose", -8.0)
					_tell("Takapöydästä huudetaan: \"BINGO!\" %s nousee seisomaan, ja valvoja kävelee hänen luokseen." % _winner, 9.0)
					_set_phase("tarkistus")
				elif _call_t <= 0.0:
					_call_next()
					_call_t = float(ROUNDS[_round].vali)
		"tarkistus":
			_keys.set_text("")
			if _phase_t > 2.4:
				_voitot.append(_winner == "")
				if _winner == "":
					Sfx.play("win", -5.0)
					_tell("Valvoja: \"Oikein on. Bingo pöydässä kuusi!\" Voitit: %s." % ROUNDS[_round].palkinto, 99.0)
				else:
					_tell("Valvoja: \"Oikein on.\" %s voitti: %s. Sinulta jäi %s." % [_winner, ROUNDS[_round].palkinto, _missing_text()], 99.0)
				_set_phase("tulos")
		"tulos":
			var last := _round + 1 >= ROUNDS.size()
			_keys.set_text("%s %s" % [Settings.cap("interact"), "illan tulos" if last else "seuraava kierros"])
			if _phase_t > 0.6 and (_act("interact") or (bot and _phase_t > 1.2)):
				if last:
					var n := _voitot.count(true)
					_tell(["Ilta on ohi. Tällä kertaa onni oli muiden pöydissä.", "Ilta on ohi: yksi voitto kainalossa.",
						"Ilta on ohi: molemmat kierrokset sinulle. Sali mulkoilee."][n], 99.0)
					_set_phase("loppu")
				else:
					_round += 1
					_new_round()
		"loppu":
			_keys.set_text("%s takaisin kadulle" % Settings.cap("interact"))
			if _phase_t > 0.6 and (_act("interact") or (bot and _phase_t > 1.2)):
				_finish(false)
	_press.clear()


## Paljonko pelaajan parhaasta kortista puuttui (häviön kerronta).
func _missing_text() -> String:
	var best := 99
	for k in CARDS:
		var sets: Array = []
		for r in 5:
			sets.append([r * 5, r * 5 + 1, r * 5 + 2, r * 5 + 3, r * 5 + 4])
		for c in 5:
			sets.append([c, 5 + c, 10 + c, 15 + c, 20 + c])
		sets.append([0, 6, 12, 18, 24])
		sets.append([4, 8, 12, 16, 20])
		var miss: Array = []
		for s in sets:
			var m := 0
			for i in s:
				if not _called.has(_cards[k][i]):
					m += 1
			miss.append(m)
		miss.sort()
		var total := 0
		for j in _need():
			total += int(miss[j])
		best = mini(best, total)
	if best <= 0:
		return "huuto väliin, vaikka kuvio oli jo huudettu"
	return "yksi numero vaille" if best == 1 else "%d numeroa vaille" % best


func _move(delta: float) -> void:
	var d := Vector2i.ZERO
	if _step("left", delta):
		d.x -= 1
	if _step("right", delta):
		d.x += 1
	if _step("forward", delta):
		d.y -= 1
	if _step("back", delta):
		d.y += 1
	if _act("bell"):
		d.x += 5
	if d != Vector2i.ZERO:
		_cur = Vector2i(posmod(_cur.x + d.x, CARDS * 5), posmod(_cur.y + d.y, 5))


func _finish(quit: bool) -> void:
	if _done:
		return
	_done = true
	_keys.set_text("")
	finished.emit({"quit": quit, "voitot": _voitot.duplicate(), "vaarat": _vaarat, "kierroksia": _voitot.size()})
	queue_free()


# --- Piirto ----------------------------------------------------------------------------------------------------

func _scale() -> float:
	var sz := _root.size
	return minf(sz.x / VIEW.x, sz.y / VIEW.y)


func _origin() -> Vector2:
	return (_root.size - VIEW * _scale()) / 2.0


func _to_view(p: Vector2) -> Vector2:
	return (p - _origin()) / _scale()


## Ruutukoordinaatti (px) suunnittelukoon pisteelle: testin mittaukset.
func to_screen(p: Vector2) -> Vector2:
	return _origin() + p * _scale()


func _card_pos(k: int) -> Vector2:
	var gap := 26.0
	var x0 := (VIEW.x - (CARD_W * CARDS + gap * (CARDS - 1))) / 2.0
	return Vector2(x0 + k * (CARD_W + gap), CARD_Y)


func _cell_rect(k: int, r: int, c: int) -> Rect2:
	return Rect2(_card_pos(k) + Vector2(12.0 + c * CELL, 44.0 + r * CELL), Vector2(CELL, CELL))


func _cell_center(k: int, r: int, c: int) -> Vector2:
	return _cell_rect(k, r, c).get_center()


## Ruudun keskipiste ruudulla (px): testi.
func cell_screen(k: int, r: int, c: int) -> Vector2:
	return to_screen(_cell_center(k, r, c))


func cell_px() -> float:
	return CELL * _scale()


## Suunnittelukoon pisteen ruutu: Vector3i(kortti, rivi, sarake) tai (-1, 0, 0).
func _cell_at(p: Vector2) -> Vector3i:
	for k in CARDS:
		for r in 5:
			for c in 5:
				if _cell_rect(k, r, c).has_point(p):
					return Vector3i(k, r, c)
	return Vector3i(-1, 0, 0)


func _text(p: Vector2, t: String, size: int, col: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_root.draw_string(_font, p, t, align, width, size, col)


func _text_c(c: Vector2, t: String, size: int, col: Color, outline := Color(0, 0, 0, 0)) -> void:
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := c + Vector2(-w / 2.0, size * 0.36)
	if outline.a > 0.0:
		_root.draw_string_outline(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, outline)
	_root.draw_string(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw_root() -> void:
	var sz := _root.size
	_root.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.1, 0.08, 0.07))
	var sh := Vector2(sin(_t * 47.0), cos(_t * 39.0)) * _shake * 5.0
	_root.draw_set_transform(_origin() + sh * _scale(), 0.0, Vector2(_scale(), _scale()))
	_draw_wall()
	_draw_table()
	for k in CARDS:
		_draw_card(k)
	_draw_cursor()
	MG.sparks_draw(_root, _sparks)
	_draw_story()
	if _flash > 0.0:
		_root.draw_rect(Rect2(Vector2.ZERO, VIEW), Color(1.0, 0.9, 0.5, 0.35 * _flash))
		_text_c(Vector2(VIEW.x / 2.0, 380.0), "BINGO!", 150, Color(1.0, 0.85, 0.2, minf(1.0, _flash * 2.0)), Color(0.3, 0.1, 0.05, _flash))
	_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Salin seinä pöydän takana: paneeli, kierroksen kyltti, viimeksi huudettu pallo ja numerotaulu lamppuineen.
func _draw_wall() -> void:
	MG.grad_rect(_root, Rect2(0, 0, VIEW.x, WALL_H), Color(0.3, 0.42, 0.4), Color(0.2, 0.3, 0.29))
	for i in 17:  # paneelin pystysaumat
		_root.draw_line(Vector2(i * 80.0, 0), Vector2(i * 80.0, WALL_H), Color(0, 0, 0, 0.12), 2.0)
	MG.grad_rect(_root, Rect2(0, WALL_H - 16.0, VIEW.x, 16.0), Color(0.36, 0.22, 0.12), Color(0.22, 0.13, 0.07))  # jalkalista
	var rd: Dictionary = ROUNDS[_round]
	MG.sign(_root, Rect2(24, 14, 330, 34), "KIERROS %d / %d: %s" % [_round + 1, ROUNDS.size(), String(rd.nimi).to_upper()],
		Color(0.14, 0.2, 0.5), Color(0.97, 0.97, 0.95), 19, Color(0.85, 0.82, 0.7))
	# Viimeksi huudettu pallo isona ja kolme edellistä pienempinä.
	var bc := Vector2(118, 116)
	MG.box(_root, Rect2(28, 58, 322, 116), Color(0.1, 0.1, 0.12), 10, 4, Color(0.55, 0.55, 0.5), 3)
	if _n > 0:
		var num: int = _order[_n - 1]
		var pop := 1.0 + 0.25 * maxf(0.0, 1.0 - _ball_age / 0.25)
		_draw_ball(bc, 50.0 * pop, num)
		for j in 3:
			if _n - 2 - j >= 0:
				_draw_ball(Vector2(214 + j * 46, 138), 19.0, _order[_n - 2 - j])
	else:
		_root.draw_arc(bc, 48.0, 0, TAU, 40, Color(0.4, 0.4, 0.42), 3.0, true)
		_text_c(bc, "?", 54, Color(0.5, 0.5, 0.52))
	_text(Vector2(190, 92), "Huudettu %d / 75" % _n, 18, Color(0.85, 0.85, 0.8))
	# Numerotaulu: viisi riviä (B, I, N, G, O) ja viisitoista lamppua rivissä.
	var br := Rect2(382, 12, 874, 164)
	MG.box(_root, br, Color(0.08, 0.08, 0.1), 8, 5, Color(0.6, 0.58, 0.5), 4)
	var lw := (br.size.x - 64.0) / 15.0
	var lh := (br.size.y - 16.0) / 5.0
	for r in 5:
		var ly := br.position.y + 8.0 + lh * (r + 0.5)
		_root.draw_circle(Vector2(br.position.x + 28.0, ly), 13.0, LETTER_COL[r])
		_text_c(Vector2(br.position.x + 28.0, ly), LETTERS[r], 19, Color(0.05, 0.05, 0.08))
		for c in 15:
			var num := r * 15 + c + 1
			var lc := Vector2(br.position.x + 52.0 + lw * (c + 0.5), ly)
			var on := _called.has(num)
			var newest: bool = _n > 0 and _order[_n - 1] == num
			if on:
				MG.glow(_root, lc, 22.0 if newest else 17.0, Color(1.0, 0.85, 0.3, 0.9))
			_root.draw_circle(lc, 13.5, Color(1.0, 0.9, 0.45) if on else Color(0.2, 0.2, 0.22))
			_root.draw_arc(lc, 13.5, 0, TAU, 24, Color(0, 0, 0, 0.6), 1.5, true)
			if newest:
				_root.draw_arc(lc, 16.0, 0, TAU, 24, Color(1, 1, 1, 0.5 + 0.5 * sin(_t * 9.0)), 2.5, true)
			_text_c(lc, str(num), 15, Color(0.1, 0.08, 0.02) if on else Color(0.45, 0.45, 0.48))


func _draw_ball(c: Vector2, rad: float, num: int) -> void:
	var li := (num - 1) / 15
	MG.ball(_root, c, rad, LETTER_COL[li], 0.4)
	_root.draw_circle(c, rad * 0.62, Color(0.98, 0.98, 0.95))
	_root.draw_arc(c, rad * 0.62, 0, TAU, 28, Color(0, 0, 0, 0.5), 1.5, true)
	_text_c(c + Vector2(0, -rad * 0.26), LETTERS[li], int(rad * 0.34), Color(0.1, 0.1, 0.12))
	_text_c(c + Vector2(0, rad * 0.14), str(num), int(rad * 0.56), Color(0.08, 0.08, 0.1))


## Bingopöytä: vaalea laminaattipuu, reunalista, kahvikuppi ja korttivihkon kansi.
func _draw_table() -> void:
	MG.wood(_root, Rect2(0, WALL_H, VIEW.x, VIEW.y - WALL_H), Color(0.72, 0.56, 0.36), 88.0, 7)
	MG.grad_rect(_root, Rect2(0, WALL_H, VIEW.x, 26.0), Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.0))  # seinän varjo
	# Kahvikuppi lautasella oikeassa reunassa (ylhäältä).
	var cc := Vector2(VIEW.x - 44.0, 470.0)
	_root.draw_circle(cc + Vector2(3, 5), 40.0, Color(0, 0, 0, 0.3))
	_root.draw_circle(cc, 40.0, Color(0.93, 0.92, 0.88))
	_root.draw_arc(cc, 40.0, 0, TAU, 40, MG.OUTLINE, 2.0, true)
	_root.draw_arc(cc, 30.0, 0, TAU, 36, Color(0.3, 0.45, 0.7), 2.0, true)
	_root.draw_circle(cc, 24.0, Color(0.97, 0.96, 0.93))
	_root.draw_arc(cc, 24.0, 0, TAU, 36, MG.OUTLINE, 2.0, true)
	_root.draw_circle(cc, 19.0, Color(0.26, 0.15, 0.08))
	_root.draw_arc(cc, 13.0, -2.4, -1.2, 10, Color(0.6, 0.45, 0.3, 0.8), 3.0, true)
	_root.draw_line(cc + Vector2(-22, -8), cc + Vector2(-40, -18), Color(0.93, 0.92, 0.88), 9.0, true)  # korva
	_root.draw_line(cc + Vector2(-22, -8), cc + Vector2(-40, -18), MG.OUTLINE, 1.5, true)
	# Korttivihkon kansi vasemmassa reunassa.
	var vr := Rect2(-34.0, 396.0, 84.0, 118.0)
	_root.draw_rect(Rect2(vr.position + Vector2(4, 6), vr.size), Color(0, 0, 0, 0.3))
	MG.grad_rect(_root, vr, Color(0.95, 0.82, 0.2), Color(0.85, 0.7, 0.12))
	_root.draw_rect(vr, MG.OUTLINE, false, 2.0)
	_root.draw_set_transform(_origin() + Vector2(34.0, 506.0) * _scale(), -PI / 2.0, Vector2(_scale(), _scale()))
	_text(Vector2.ZERO, "CITY BINGO", 17, Color(0.15, 0.2, 0.6))
	_root.draw_set_transform(_origin(), 0.0, Vector2(_scale(), _scale()))


func _draw_card(k: int) -> void:
	var p := _card_pos(k)
	var r := Rect2(p, Vector2(CARD_W, CARD_H))
	var has := _phase == "peli" and _lines(_cards[k], _stamps[k]).size() >= _need()
	_root.draw_rect(Rect2(p + Vector2(5, 7), r.size), Color(0, 0, 0, 0.32))
	MG.grad_rect(_root, r, Color(0.99, 0.97, 0.9), Color(0.93, 0.9, 0.8))
	_root.draw_rect(r, MG.OUTLINE, false, 2.0)
	if has:  # kuvio leimattu: reunus hehkuu, nyt pitää huutaa
		_root.draw_rect(r.grow(4.0), Color(1.0, 0.8, 0.2, 0.55 + 0.45 * sin(_t * 10.0)), false, 6.0)
	for c in 5:  # otsikon kirjaimet sarakkeiden päällä
		var hr := Rect2(p + Vector2(12.0 + c * CELL + 3.0, 7.0), Vector2(CELL - 6.0, 32.0))
		MG.box(_root, hr, LETTER_COL[c], 6, 0, MG.OUTLINE, 2)
		_text_c(hr.get_center(), LETTERS[c], 24, Color(0.06, 0.06, 0.1) if c == 2 else Color(1, 1, 1), Color(0, 0, 0, 0.0))
	var done: Array = _lines(_cards[k], _stamps[k]) if _phase in ["tarkistus", "tulos", "loppu"] and _winner == "" else []
	for rr in 5:
		for c in 5:
			var cr := _cell_rect(k, rr, c)
			var i := rr * 5 + c
			_root.draw_rect(cr, Color(1, 1, 1, 0.55) if (rr + c) % 2 == 0 else Color(0.96, 0.94, 0.86, 0.55))
			_root.draw_rect(cr, Color(0.25, 0.22, 0.2), false, 1.5)
			var wob := Vector2(sin(_t * 2.3 + i), cos(_t * 1.9 + i * 0.7)) * drunk * 5.0
			_text_c(cr.get_center() + wob, str(_cards[k][i]), 30, Color(0.1, 0.1, 0.14))
			var age: float = _stamps[k][i]
			if age >= 0.0:
				var j: Vector3 = _jitter[k][i]
				var sc := 1.0 + 0.5 * maxf(0.0, 1.0 - age / 0.12)
				var sp := cr.get_center() + Vector2(j.x, j.y)
				var ink := INK if _called.has(_cards[k][i]) or _phase == "peli" else Color(0.5, 0.45, 0.48)
				_root.draw_circle(sp, 24.0 * sc, Color(ink.r, ink.g, ink.b, 0.5))
				_root.draw_arc(sp, 24.0 * sc, 0, TAU, 28, Color(ink.r * 0.7, ink.g * 0.7, ink.b * 0.7, 0.75), 3.0, true)
				_root.draw_circle(sp + Vector2(cos(j.z), sin(j.z)) * 7.0, 8.0 * sc, Color(ink.r, ink.g, ink.b, 0.25))  # musteen läikkä
	for s in done:  # valvojan hyväksymä rivi: viiva rivin yli
		var a := _cell_center(k, int(s[0]) / 5, int(s[0]) % 5)
		var b := _cell_center(k, int(s[4]) / 5, int(s[4]) % 5)
		var u := clampf((_phase_t if _phase == "tarkistus" else 9.0) / 1.2, 0.0, 1.0)
		_root.draw_line(a, a.lerp(b, u), Color(0.1, 0.5, 0.2, 0.85), 7.0, true)
	_text(p + Vector2(12.0, CARD_H - 7.0), "CITY BINGO Kajaani", 13, Color(0.3, 0.3, 0.45))
	_text(p + Vector2(0, CARD_H - 7.0), "N:o %04d" % (1207 + k * 311 + _round * 97), 13, Color(0.45, 0.3, 0.3), CARD_W - 12.0, HORIZONTAL_ALIGNMENT_RIGHT)


## Kohdistin: ruudun keltainen kehys ja leimasin (bingotussi ylhäältä) ruudun kulmalla; leimatessa se käy ruudun päällä.
func _draw_cursor() -> void:
	if not _phase in ["alku", "peli"]:
		return
	var k := _cur.x / 5
	var cr := _cell_rect(k, _cur.y, _cur.x % 5)
	_root.draw_rect(cr.grow(2.0), Color(1.0, 0.85, 0.15, 0.75 + 0.25 * sin(_t * 7.0)), false, 4.0)
	var u := clampf(_stamp_anim / 0.16, 0.0, 1.0)
	var rest := cr.get_center() + Vector2(27, 29) + Vector2(sin(_t * 1.7), cos(_t * 2.1)) * drunk * 9.0
	var at := cr.get_center().lerp(rest, u)
	_root.draw_circle(at + Vector2(5, 8) * (0.4 + 0.6 * u), 17.0, Color(0, 0, 0, 0.3))
	_root.draw_circle(at, 17.0, INK.darkened(0.35))
	_root.draw_circle(at, 14.5, INK)
	_root.draw_circle(at, 9.0, Color(0.96, 0.94, 0.9))  # huopakärjen kaulus
	_root.draw_circle(at, 6.0, INK.lightened(0.15))
	_root.draw_circle(at + Vector2(-6, -7), 3.5, Color(1, 1, 1, 0.6))
	_root.draw_arc(at, 17.0, 0, TAU, 28, MG.OUTLINE, 2.0, true)


## Kerronta laatikossa korttien alla (kuuluttajan numerot, valvoja, salin tapahtumat).
func _draw_story() -> void:
	if _story == "" or _story_t <= 0.0:
		return
	var r := Rect2(150, CARD_Y + CARD_H + 16.0, VIEW.x - 300.0, 54.0)
	MG.box(_root, r, Color(0.1, 0.09, 0.08, 0.9), 10, 4, Color(0.85, 0.8, 0.65), 2)
	var size := 22
	while size > 15 and _font.get_string_size(_story, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > r.size.x - 30.0:
		size -= 1
	_text_c(r.get_center(), _story, size, Color(0.97, 0.95, 0.88))
