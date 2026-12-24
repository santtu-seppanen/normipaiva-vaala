extends "res://scripts/loyly_game.gd"
## Klonkku Katjan saunassa (kolmiomittauksen iltakiva, K-18 ja rivo): Tero ja Timo istuvat alasti ylälauteella, ja heidän
## kulkusensa (kivespussit) roikkuvat lauteen raosta (yksi lauta puuttuu, "klonkkurako") lauteiden alle. Pelaaja makaa
## selällään lauteiden alla, jalat pilkottavat alalauteen alta, ja soittaa kulkusilla Ukko Nooaa kuin kellopeliä: kevyt
## napautus kapulalla oikeaan kivekseen tahdissa. Penis jää lauteen päälle raon eteen. Neljä säveltä vasemmalta oikealle:
## Teron oikea C ja vasen D (basso), Timon oikea E ja vasen F (diskantti). Kolme kierrosta, joka kerta nopeammin; Katja
## lyö tahtia kauhalla alalauteeseen. Pojat ovat leikissä mukana omasta tahdostaan ja nojaavat käsillään lauteeseen.
## Sama sauna kuin löylykisassa (loyly_game.gd: huone, lauteet, kiuas, Katja ja kauha), siksi peritty. Fysiikka:
## Character.gen_reunat (raon reunat) päästää pussin roikkumaan raosta, Character.gen_isku napauttaa.
## Huoneen akselit: +Z = lauteilta ovelle päin (istujien etu), +X = kiukaalta oikealle, y = lattiasta ylös.

const Pose := preload("res://scripts/pose.gd")
const MG := preload("res://scripts/mg_draw.gd")

const MEN_X := [0.95, 1.95]  # Tero, Timo (lantion x): metri väliä, pelaaja makaa lauteiden alla välissä
## Klonkkurako ylälauteessa (z): rimat 6 cm 7 cm:n välein, yksi puuttuu ja kaksi etummaista on siirretty 4 cm eteen.
const GAP := Vector2(0.345, 0.465)
const ROOT_Z := 0.44  # pussin tyvi raon etuosan kohdalle: penis (tyvi 3,5 cm edempänä) jää raon etulaudalle
const POLVET := 0.35  # pojat istuvat polvet erillään (rad, kierto pystyakselin ympäri): sääret eivät peitä kulkusia
const LIE_X := 1.45  # pelaaja makaa selällään lauteiden alla poikien välissä pää takaseinää kohti
const HEAD_Z := 0.06  # pelaajan päälaki takaseinän edessä
const LANE_ACTIONS := ["left", "back", "forward", "right"]  # nuolinäppäinten tapaan ← ↓ ↑ → (asetuksista)
const LANE_NOTES := ["C", "D", "E", "F"]
const LANE_OWNER := ["Tero O", "Tero V", "Timo O", "Timo V"]  # oikea / vasen kives (ruudulla vasemmalta oikealle)
const LANE_HZ := [523.25, 587.33, 659.26, 698.46]  # C5 D5 E5 F5
## Ukko Nooa (kansanlaulu): "Uk-ko Noo-a, uk-ko Noo-a o-li kun-non mies" = [isku, kaista], viimeinen puolinuotti.
## Kierroksella säe soitetaan kahdesti (32 iskua).
const SAE := [[0, 0], [1, 0], [2, 0], [3, 2], [4, 1], [5, 1], [6, 1], [7, 3], [8, 2], [9, 2], [10, 1], [11, 1], [12, 0]]
const SAE_ISKUT := 16
const ROUND_BPM := [84.0, 104.0, 124.0]
const COUNT_IN := 4
const WIN_PERFECT := 0.07  # osumaikkunat (s)
const WIN_GOOD := 0.15
const PASS := 0.7  # osumatarkkuus, jolla Klonkku on voitettu
const FLICK := 0.2  # napautuksen kesto (s): kapula kulkuseen ja takaisin
const KICK := 1.8  # napautuksen nopeus (m/s) pussin kärjessä
const STICK_LEN := 0.3  # kapula: varsi otteesta nuppiin (m)
const STICK_KNOB := 0.014

var drunk := 0.0  # humala: napautuksen ajoitus heittelee (main.gd _hand_shake)

var _round := 0
var _clock := 0.0  # kierroksen aika (s), negatiivinen laskennan aikana
var _notes: Array = []  # {"t", "lane", "st" (0 odottaa, 1 osui, 2 ohi), "q"}
var _sum := 0.0
var _total := 0
var _wrong := 0
var _round_q: Array = []
var _fit_frames := 0
var _fitted := false
var _tips: Array = [Vector3.ZERO, Vector3.ZERO]  # kivesten keskikohta huoneessa (pussin alaosa: kamera ja napautus)
var _sticks: Array = []  # kapulat (origo otteessa, -Z nuppiin)
var _hand_t := [9.0, 9.0]  # vasen käsi soittaa Teroa, oikea Timoa: aika napautuksesta
var _hand_lane := [0, 2]
var _jolt := [0.0, 0.0]  # pojan säpsähdys väärästä pallosta
var _press_flash := [0.0, 0.0, 0.0, 0.0]
var _feedback := ""
var _feedback_t := 0.0
var _feedback_col := Color.WHITE
var _last_beat := -99
var _ladle_base := Vector3.ZERO
var _step_y := 0.5  # alalauteen pinta (_seat_people)
var _slats: Array = []  # ylälauteen lautojen keskikohdat (z, huoneessa), _bench
var _cam_play: Transform3D
var _cam_fov := 40.0  # soiton kamera (_frame_cam); alussa yleiskuva (_establish)
var _sparks: Array = []
var _players: Array = []
var _pi := 0
var _quit := false
static var _bells: Array = []
var hits_log: Array = []  # testi: [kaista, laatu, pussin kärjen nopeus 0,1 s jälkeen]


func _ready() -> void:
	layer = 6
	add_to_group("esc_lopettaa")
	_rng.randomize()
	_build()
	for i in 8:
		var a := AudioStreamPlayer.new()
		a.bus = "SFX"
		add_child(a)
		_players.append(a)
	_ui = Control.new()
	_ui.anchor_right = 1.0
	_ui.anchor_bottom = 1.0
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	add_child(_ui)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_ladle_base = _ladle_rest
	for m in 2:
		_sticks.append(_make_stick())
	_story = "Klonkku! Pojat istuvat klonkkuraon päällä, ja kulkuset roikkuvat lauteen alle. Makaat lauteiden alla: napauta kapulalla oikeaa kulkusta tahdissa."
	_say(3, _line("alku", "Klonkku! Ukko Nooa kulkusilla."))
	_phase = "alku"
	_t = 0.0


# --- Sauna: klonkkurako ja pilarit ----------------------------------------------------------------------------------

## Ylälaude raolla (GAP) ja ilman etulistaa (lauteen alle näkyy edestä). Ensimmäinen lauta, joka alkaisi raon kohdalta,
## puuttuu, ja sen edessä olevat (kaksi) siirretään 4 cm eteen: rako on täsmälleen GAP (sama kuin fysiikan gen_reunat).
## Laudat _slats (z). Lisälautaa eteen ei voi laittaa: se menisi istujien pohkeisiin (polvitaive n. z 0,67–0,75).
## Alalaude kuten löylykisassa: pelaaja makaa sen alla, jalat ulkona.
func _bench(y: float, z0: float, depth: float) -> void:
	if y != BENCH_TOP:
		super(y, z0, depth)
		return
	var n := floori(depth / 0.07)
	var skipped := false
	_slats.clear()
	for i in n:
		var z := z0 + 0.035 + i * 0.07
		if skipped:
			z += 0.04
		elif z - 0.03 >= GAP.x - 0.001:
			skipped = true  # puuttuva lauta: klonkkurako
			continue
		_slats.append(z)
		B.mesh(_room, B.boxm(Vector3(ROOM.x - 0.08, 0.035, 0.06)), Vector3(ROOM.x / 2.0, y - 0.018, z),
			Color(0.86, 0.7, 0.48).darkened(0.04 * (i % 2)))
	var d: float = _slats[-1] + 0.03 - z0
	for x: float in [0.25, ROOM.x - 0.25]:  # poikkipuut rimojen alla pilarien kohdalla
		B.mesh(_room, B.boxm(Vector3(0.05, 0.06, d)), Vector3(x, y - 0.065, z0 + d / 2.0), Color(0.7, 0.52, 0.32))


func _post_xs() -> Array:
	return [0.25, ROOM.x - 0.25]


# --- Istujat ------------------------------------------------------------------------------------------------------

## Pojat ylälauteelle: lantio niin, että pussin tyvi on raon kohdalla (ROOT_Z), kädet lauteella lantion sivuilla.
## Pelaaja selälleen lauteiden alle: seisova asento (Idle) käännettynä makuulle, pää takaseinää kohti (-Z), kasvot ylös.
## Palauttaa alalauteen korkeuden poikien jalkojen alle (kuten löylykisassa).
func _seat_people() -> float:
	var low := 9.0
	var pl := Looks.make(_room, _nude_look(people[0].look))
	pl.play("Idle", 0.0)
	pl.anim.advance(0.01)
	# Hahmon +Y (pää) -> huoneen -Z, hahmon etu (-Z) -> ylös: kasvot kattoon. Hahmon oikea (+X) -> huoneen -X.
	pl.basis = Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0))
	var head: Vector3 = pl.basis * pl.bone_position("Head")
	var back: Vector3 = pl.basis * pl.bone_position("spine_02")
	pl.position = Vector3(LIE_X - head.x, 0.13 - back.y, HEAD_Z + 0.12 - head.z)
	_chars.append(pl)
	_sitters.append({"pain": 0.0, "out": false})
	var towel_cols := [Color(0.25, 0.45, 0.75), Color(0.85, 0.3, 0.2)]
	for s in [1, 2]:
		var c := Looks.make(_room, _nude_look(people[s].look))
		c.rotation.y = PI  # etu +Z
		c.play("Sitting_Idle", 0.0)
		c.anim.advance(0.01)
		c.set_override("thigh_l", Vector3.UP, POLVET)  # kuten Cutscene.sauna_polvet, leveämmin
		c.set_override("thigh_r", Vector3.UP, -POLVET)
		var pel: Vector3 = c.basis * c.bone_position("pelvis")
		c.position = Vector3(MEN_X[s - 1] - pel.x, BENCH_TOP + 0.1 - pel.y, 0.3 - pel.z)
		var root := _gen_root(c)
		if root.is_finite():
			c.position.z += ROOT_Z - root.z
		c.set("gen_reunat", [Plane(Vector3(0, 0, 1), _room.global_position.z + GAP.x),
			Plane(Vector3(0, 0, -1), -(_room.global_position.z + GAP.y))])
		c.set("gen_reunat_penis", false)  # penis lepää raon etulaudalla eikä valu rakoon
		_hands_on_bench(c)
		_chars.append(c)
		_sitters.append({"pain": 0.0, "out": false})
		for f in ["ball_l", "ball_r", "foot_l", "foot_r"]:
			low = minf(low, c.to_global(c.bone_position(f)).y - _room.global_position.y)
		var tw := MeshInstance3D.new()  # istuinpyyhe raon takana (alasti pyyhkeen päällä)
		tw.mesh = B.boxm(Vector3(0.48, 0.012, GAP.x - 0.04))
		tw.material_override = B.mat(towel_cols[s - 1])
		tw.position = Vector3(MEN_X[s - 1], BENCH_TOP + 0.006, (GAP.x - 0.04) / 2.0 + 0.01)
		_room.add_child(tw)
		_towels.append(tw)
	_step_y = clampf(low - 0.03, 0.35, BENCH_TOP - 0.3)
	return _step_y


## Pussin tyven paikka huoneessa luurangosta (ennen simulointia): ketjun ensimmäisen luun alku.
func _gen_root(c: Node3D) -> Vector3:
	var ch = c.get("_gen_chains")
	if ch == null or (ch as Array).size() < 2:
		return Vector3.INF
	var sk: Skeleton3D = c.skeleton
	var bones: PackedInt32Array = (ch[1] as Dictionary).bones
	return _room.to_local(sk.global_transform * sk.get_bone_global_pose(bones[0]).origin)


## Kädet lauteelle lantion sivuille (nojaa hieman taaksepäin, kädet pois haarasta): kämmen alas, sormet eteen (+Z).
func _hands_on_bench(c: Node3D) -> void:
	var inv := c.transform.affine_inverse()
	var pel := _room.to_local(c.to_global(c.bone_position("pelvis")))
	for lr in ["_l", "_r"]:
		var sx := 1.0 if lr == "_l" else -1.0  # hahmon vasen on huoneen +X (kasvot +Z)
		var hand := Vector3(pel.x + sx * 0.27, BENCH_TOP + 0.035, pel.z - 0.06)
		var pole := hand + Vector3(sx * 0.2, 0.25, -0.35)
		c.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * hand, inv * pole)
		var fingers := c.global_basis.inverse() * Vector3(0, 0, 1)
		c.set_ik_orient("arm" + lr, Pose.palm_down(fingers, lr == "_l"), 1.0)


func _scrotum(s: int) -> Array:
	var c: Node3D = _chars[s]
	var ch = c.get("_gen_chains")
	if ch == null or (ch as Array).size() < 2:
		return []
	return (ch[1] as Dictionary).get("p", PackedVector3Array())


func _update_tips() -> void:
	for i in 2:
		var p: Array = _scrotum(i + 1)
		if p.size() > 2:
			_tips[i] = _room.to_local(p[p.size() - 1]).lerp(_room.to_local(p[p.size() - 2]), 0.5)


## Kellopelin kapula: koivuvarsi, tumma ote ja punainen huopanuppi. Origo otteessa, varsi -Z:n suuntaan nuppiin.
func _make_stick() -> Node3D:
	var s := Node3D.new()
	_room.add_child(s)
	var wood := Color(0.86, 0.72, 0.5)
	var shaft := MeshInstance3D.new()
	shaft.mesh = B.cyl(0.0045, 0.006, STICK_LEN + 0.06, 8)
	shaft.material_override = B.mat(wood)
	shaft.rotation.x = -PI / 2.0  # sylinterin y -> -Z
	shaft.position = Vector3(0, 0, -(STICK_LEN + 0.06) / 2.0 + 0.06)
	s.add_child(shaft)
	B.mesh(s, B.cyl(0.0085, 0.0085, 0.08, 8), Vector3(0, 0, 0.02), wood.darkened(0.45), Vector3(PI / 2.0, 0, 0))  # ote
	var knob := MeshInstance3D.new()
	knob.mesh = B.sphere(STICK_KNOB, 12)
	var km := StandardMaterial3D.new()
	km.albedo_color = Color(0.78, 0.16, 0.12)
	km.roughness = 0.95  # huopa
	knob.material_override = km
	knob.position = Vector3(0, 0, -STICK_LEN)
	s.add_child(knob)
	Room.set_layers(s)
	return s


# --- Kamera -------------------------------------------------------------------------------------------------------

## Kamera saunan etuosasta matalalta kapealla kuvakulmalla, katse lauteiden väliin: kulkuset ruudun keskikorkeudelle,
## vasen kolmannekselle ja oikea kahdelle kolmannekselle, vähintään 45 px. Kaukaa katsottuna poikien sisemmät sääret
## jäävät kulkusten väliin ja ulommat niiden ulkopuolelle. Näkölinja kulkusen yläpäähän kulkee ylälauteen etureunan
## alta ja alapäähän alalauteen yli, eivätkä sääret osu kulkusten päälle (projisoitu etäisyys). Projisoitu, ei arvattu.
func _frame_cam() -> void:
	var vs := get_viewport().get_visible_rect().size
	var a: Vector3 = _tips[0]
	var b: Vector3 = _tips[1]
	var mid := (a + b) * 0.5
	var block: Array = []  # [piste, säde m]
	for s in [1, 2]:
		var c: Node3D = _chars[s]
		for bn in ["calf_l", "calf_r", "foot_l", "foot_r"]:
			block.append([_room.to_local(c.to_global(c.bone_position(bn))), 0.07])
	var front: float = _slats[-1] + 0.03  # etummaisen laudan etureuna
	var under := BENCH_TOP - 0.035 - 0.01
	var low_top := _step_y + 0.02
	var best := INF
	var best_t := _cam.transform
	var best_fov := 40.0
	for fi in 4:
		for hi in 10:
			for di in 8:
				for li in 5:
					_cam.fov = 30.0 + fi * 5.0
					var eye := Vector3(mid.x, 0.42 + hi * 0.03, minf(1.6 + di * 0.1, ROOM.z - 0.08))
					var look := mid + Vector3(0, -0.1 + li * 0.05, 0)
					_cam.transform = Transform3D(Basis.looking_at(look - eye, Vector3.UP), eye)
					var pa := _cam.unproject_position(_room.to_global(a))
					var pb := _cam.unproject_position(_room.to_global(b))
					var size := _cam.unproject_position(_room.to_global(a + Vector3(0.07, 0, 0))).distance_to(pa)
					var err := absf((pa.y + pb.y) * 0.5 / vs.y - 0.5) + absf(pa.x / vs.x - 0.28) + absf(pb.x / vs.x - 0.72)
					err += maxf(0.0, 50.0 - size) * 0.03
					var top_y: float = maxf(a.y, b.y)  # kulkusen keskikohta (yläosa jää raon etulaudan taakse joka tapauksessa)
					var bot_y: float = minf(a.y, b.y) - 0.035
					for ze: float in [GAP.y, front]:  # raon etulaudan takareuna (sitova alhaalta katsottaessa) ja etureuna
						var y_edge := eye.y + (top_y - eye.y) * (eye.z - ze) / (eye.z - a.z)
						err += maxf(0.0, y_edge - under) * 20.0  # ylälaude peittäisi kulkusen
					for zl: float in [BENCH_D, BENCH_D + 0.42]:
						var y_low := eye.y + (bot_y - eye.y) * (eye.z - zl) / (eye.z - a.z)
						err += maxf(0.0, low_top - y_low) * 20.0  # alalaude peittäisi alaosan
					for bl: Array in block:
						var bp: Vector3 = bl[0]
						if bp.z < a.z or (bp - eye).length() > (a - eye).length():
							continue
						var pp := _cam.unproject_position(_room.to_global(bp))
						var rpx := _cam.unproject_position(_room.to_global(bp + _cam.transform.basis.x * float(bl[1]))).distance_to(pp)
						for tp: Vector2 in [pa, pb]:
							err += maxf(0.0, rpx + 30.0 - pp.distance_to(tp)) * 0.01
					if err < best:
						best = err
						best_t = _cam.transform
						best_fov = _cam.fov
	_cam.transform = best_t
	_cam.fov = best_fov
	_cam_base = best_t
	_cam_fov = best_fov


# --- Peli ---------------------------------------------------------------------------------------------------------

func _beat_len() -> float:
	return 60.0 / ROUND_BPM[_round]


## Yleiskuva alussa: oikealta edestä yläviistosta, näkyvät pojat lauteella, Katja kauhoineen ja lauteiden alta
## pilkottavat pelaajan jalat. Soitto alkaa soiton kameralla (_cam_play).
func _establish() -> void:
	var eye := Vector3(2.45, 1.45, ROOM.z - 0.1)
	var look := Vector3(1.25, 0.72, 0.55)
	_cam.fov = 58.0
	_cam.transform = Transform3D(Basis.looking_at(look - eye, Vector3.UP), eye)
	_cam_base = _cam.transform


func _start_round() -> void:
	if _cam_play != Transform3D():
		_cam.fov = _cam_fov
		_cam.transform = _cam_play
		_cam_base = _cam_play
	_notes.clear()
	var bl := _beat_len()
	for rep in 2:
		for n: Array in SAE:
			_notes.append({"t": (rep * SAE_ISKUT + int(n[0])) * bl, "lane": int(n[1]), "st": 0, "q": 0.0})
	_clock = -COUNT_IN * bl
	_last_beat = -99
	_phase = "soitto"
	_t = 0.0
	_story = "Kierros %d/3: Ukko Nooa, %d iskua minuutissa." % [_round + 1, roundi(ROUND_BPM[_round])]


func _process(delta: float) -> void:
	_t += delta
	for s in 4:
		_bubble_t[s] -= delta
		if _bubble_t[s] <= 0.0:
			_bubbles[s] = ""
	_feedback_t -= delta
	for i in 4:
		_press_flash[i] = maxf(0.0, _press_flash[i] - delta * 4.0)
	MG.sparks_step(_sparks, delta)
	# Lopetus kesken pelin (kuten löylykisassa); tulosruudulla mount on jatka, ei luovutus.
	if Input.is_action_just_pressed("mount") and _phase != "loppu" and _phase != "valmis":
		_quit = true
		_finish(_result())
		return
	_update_tips()
	if not _fitted:
		_fit_frames += 1
		if _fit_frames == 5:  # simulointi asettunut: kamera rajataan kulkusiin, alussa yleiskuva
			_fitted = true
			_frame_cam()
			_cam_play = _cam.transform
			_establish()
	match _phase:
		"alku":
			if _fitted and (_t > 5.0 or (_t > 1.2 and _pressed())):  # pelikamera rajattu ensin (_fit_frames)
				_round = 0
				_start_round()
		"soitto":
			_play_round(delta)
		"tauko":
			if _t > 3.2:
				_round += 1
				_start_round()
		"loppu":
			if _t > 1.5 and (_pressed() or Input.is_action_just_pressed("mount") or (auto and _t > 4.0)):
				_finish(_result())
				return
	_animate(delta)
	_update_keys()
	_ui.queue_redraw()


func _play_round(delta: float) -> void:
	_clock += delta
	var bl := _beat_len()
	var beat := floori(_clock / bl + 0.0001)
	if beat != _last_beat:
		_last_beat = beat
		_on_beat(beat)
	if auto:
		for nt: Dictionary in _notes:
			if nt.st == 0 and _clock >= float(nt.t) - 0.008:
				press(int(nt.lane))
	else:
		for i in 4:
			if Input.is_action_just_pressed(LANE_ACTIONS[i]):
				press(i)
	for nt: Dictionary in _notes:
		if nt.st == 0 and _clock > float(nt.t) + WIN_GOOD:
			nt.st = 2
			_total += 1
			_show_feedback("Ohi", Color(0.75, 0.75, 0.75))
			if _rng.randf() < 0.3:
				_say(3, _line("huti", "Tahtiin, tahtiin!"))
	var end_t: float = float(_notes[_notes.size() - 1].t) + bl * 2.5
	if _clock > end_t:
		var hit := 0.0
		for nt: Dictionary in _notes:
			hit += float(nt.q)
		_round_q.append(hit / _notes.size())
		if _round < ROUND_BPM.size() - 1:
			_phase = "tauko"
			_t = 0.0
			_story = "Kierros %d: %d %% puhtaasti. Seuraava nopeammin!" % [_round + 1, roundi(_round_q[-1] * 100.0)]
			_say(3, _line("kierros", "Uudestaan ja nopeammin!"))
		else:
			_end_game()


## Iskulla: Katjan kauha kopauttaa alalautaa (tahti), laskennassa Katja laskee ääneen.
func _on_beat(beat: int) -> void:
	_play_stream(_knock(), -8.0 if beat % 4 == 0 else -13.0)
	if beat < 0:
		var nums := ["Yks", "kaks", "yks kaks", "kol!"]
		_say(3, nums[clampi(beat + COUNT_IN, 0, 3)])


## Napautus kaistalle (myös testi ja automaatti): lähin odottava nuotti ikkunan sisällä. Väärä kaista = väärä pallo.
func press(lane: int) -> void:
	if _phase != "soitto":
		return
	var at := _clock + (_rng.randf_range(-1.0, 1.0) * drunk * 0.06 if drunk > 0.0 else 0.0)
	var man := 0 if lane < 2 else 1
	_flick(man, lane)
	var best: Dictionary = {}
	var best_d := INF
	for nt: Dictionary in _notes:
		if nt.st != 0:
			continue
		var d := absf(float(nt.t) - at)
		if d < best_d:
			best_d = d
			best = nt
	_press_flash[lane] = 1.0
	if best.is_empty() or best_d > WIN_GOOD:
		_play_stream(_bell(lane), -10.0, 0.97)  # irtonäpäys: soi hiljaa, ei pisteitä
		return
	if int(best.lane) != lane:
		best.st = 2
		_total += 1
		_wrong += 1
		_jolt[man] = 0.45
		_play_stream(_bell(lane), -6.0, 0.94)
		Sfx.play("grunt", -8.0, 1.15 if man == 1 else 0.95)
		_show_feedback("Väärä pallo!", Color(1.0, 0.45, 0.35))
		_say(1 + man, _line("vaara_" + ("tero" if man == 0 else "timo"), "Väärä pallo!"))
		return
	var q := 1.0 if best_d <= WIN_PERFECT else 0.6
	best.st = 1
	best.q = q
	_sum += q
	_total += 1
	_play_stream(_bell(lane), -2.0 if q == 1.0 else -5.0)
	_show_feedback("Puhdas!" if q == 1.0 else "Hyvä", Color(1.0, 0.86, 0.35) if q == 1.0 else Color(0.8, 0.95, 0.7))
	if q == 1.0 and _rng.randf() < 0.12:
		_say(3, _line("osuma", "Kling klong!"))
	elif _rng.randf() < 0.07:
		_say(1 + man, _line("kommentti_" + ("tero" if man == 0 else "timo"), "Hmm!"))


func _flick(man: int, lane: int) -> void:
	_hand_t[man] = 0.0
	_hand_lane[man] = lane
	var c: Node3D = _chars[1 + man]
	# Kives ruudun vasemmalla puolella (huoneen -X) napautetaan alta sivulta keskelle päin: pussi heilahtaa sivulle ja ylös.
	var side := -1.0 if lane % 2 == 0 else 1.0
	c.call("gen_isku", 1, Vector3(-side * KICK, KICK * 0.2, 0.0))  # alta sivulta keskelle päin (vähän ylös: ei hyppää laudalle)
	var at: Vector3 = _room.to_global(_tips[man] + Vector3(side * 0.032, -0.012, 0.0))
	MG.sparks_burst(_sparks, _cam.unproject_position(at), Color(1.0, 0.9, 0.5), 10)


func _show_feedback(text: String, col: Color) -> void:
	_feedback = text
	_feedback_t = 0.7
	_feedback_col = col


func _end_game() -> void:
	_phase = "loppu"
	_t = 0.0
	for s in 4:  # loppusanat yksin (Katjan ja poikien kuplat osuisivat päällekkäin ruudun yläreunassa)
		_bubbles[s] = ""
	_sparks.clear()  # kipinät ovat ruudun koordinaateissa: yleiskuvassa ne jäisivät väärään paikkaan
	if _cam_play != Transform3D():  # loppukuva: yleiskuva, kaikki näkyvät
		_establish()
	var acc := _accuracy()
	var win := acc >= PASS
	Sfx.palaute("voitto" if win else "havio")
	if win:
		var vaarat := "eikä yhtään väärää palloa" if _wrong == 0 else "ja väärää palloa napautit %d kertaa" % _wrong
		_story = "Ukko Nooa soi! %d %% puhtaasti, %s. Kulkuset kiittävät." % [roundi(acc * 100.0), vaarat]
		_say(3, _line("voitto", "Ukko Nooa oli kunnon mies, ja niin oot säkin!"))
	else:
		_story = "%d %% puhtaasti (voittoon %d %%). Väärä pallo %d kertaa: pojat peittävät kulkusensa." % [roundi(acc * 100.0),
			roundi(PASS * 100.0), _wrong]
		_say(3, _line("havio", "Ukko Nooa itkee."))


func _accuracy() -> float:
	var n := SAE.size() * 2 * ROUND_BPM.size()
	return clampf((_sum - 0.15 * _wrong) / n, 0.0, 1.0)


## Puhtaus tähän asti (yläpalkki): ratkaistut nuotit, ei koko pelin nuotteja, ettei täydellinen alku näytä hylätyltä.
func _accuracy_now() -> float:
	return clampf((_sum - 0.15 * _wrong) / maxf(1.0, _total), 0.0, 1.0) if _total > 0 else 0.0


func _result() -> Dictionary:
	return {"kiva": "klonkku", "voitto": _phase == "loppu" and _accuracy() >= PASS, "luovutti": _quit,
		"tarkkuus": _accuracy(), "vaarat": _wrong, "kierrokset": _round_q}


func _pressed() -> bool:
	return Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")


# --- Animaatio ----------------------------------------------------------------------------------------------------

func _animate(delta: float) -> void:
	# Katja lyö tahtia: kauhan kuppi alalautaan iskulla, ylhäällä iskujen välissä.
	var lift := 0.0
	if _phase == "soitto":
		var f := fposmod(_clock / _beat_len(), 1.0)
		lift = 0.1 * sin(PI * f)
	_ladle_rest = _ladle_base + Vector3(0, lift, 0)
	_place_ladle(0.0)
	# Pojat: säpsähdys väärästä pallosta, muuten pieni nyökkäys tahtiin.
	for m in 2:
		var c: Node3D = _chars[1 + m]
		_jolt[m] = maxf(0.0, _jolt[m] - delta)
		var j: float = _jolt[m] / 0.45
		var nod := 0.0
		if _phase == "soitto" and _clock > 0.0:
			nod = 0.06 * sin(TAU * _clock / _beat_len() * 0.5)
		c.set_override("spine_02", Vector3.RIGHT, -0.18 * j * sin(j * PI * 3.0))
		Room.nod(c, nod - 0.15 * j)
	_animate_hands(delta)


## Pelaajan kädet ja kapulat: pelaaja makaa selällään, oikea käsi (huoneen -X) soittaa Teroa, vasen Timoa. Kapulan
## nuppi odottaa kiveksen ulkosivun alla ja napauttaa (FLICK) kivestä alta sivulta; varsi jatkaa käsivarren linjaa.
func _animate_hands(delta: float) -> void:
	var pl: Node3D = _chars[0]
	var inv := pl.transform.affine_inverse()
	for m in 2:
		_hand_t[m] += delta
		var lr := "_r" if m == 0 else "_l"
		var out := -1.0 if m == 0 else 1.0  # käden puoli huoneen x:ssä
		var tp: Vector3 = _tips[m]
		var side := -1.0 if _hand_lane[m] % 2 == 0 else 1.0
		var ready := tp + Vector3(side * 0.05, -0.06, 0.0)
		var touch := tp + Vector3(side * 0.032, -0.012, 0.0)
		var u: float = clampf(_hand_t[m] / FLICK, 0.0, 1.0)
		var k := sin(u * PI) if u < 1.0 else 0.0
		var knob := ready.lerp(touch, k)
		var sh := _room.to_local(pl.to_global(pl.bone_position("upperarm" + lr)))
		var dir := (knob - sh).normalized()
		var hand := knob - dir * (STICK_LEN + 0.07)
		var elbow := hand + Vector3(out * 0.3, -0.25, 0.15)
		pl.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * hand, inv * elbow)  # huoneen avaruudessa
		var fingers := pl.global_basis.inverse() * dir
		var into := pl.global_basis.inverse() * Vector3(-out, 0, 0)  # kämmen kohti keskilinjaa, peukalo ylös
		pl.set_ik_orient("arm" + lr, Pose.palm_on(fingers, into, lr == "_l"), 1.0)
		# Kapula kämmenen keskelle sen mukaan, mihin käsi IK:lla päätyi (kuten löylykauha): ote ranteesta kämmenen verran.
		var wr := _room.to_local(pl.to_global(pl.bone_position("hand" + lr)))
		var el := _room.to_local(pl.to_global(pl.bone_position("lowerarm" + lr)))
		var grip := wr + (wr - el).normalized() * 0.07
		var st: Node3D = _sticks[m]
		st.position = grip
		if knob.distance_to(grip) > 0.05:
			st.look_at(_room.to_global(knob), Vector3.UP if absf((knob - grip).normalized().y) < 0.95 else Vector3.BACK)
		st.scale = Vector3.ONE * clampf(grip.distance_to(knob) / STICK_LEN, 0.8, 1.25)


# --- Äänet --------------------------------------------------------------------------------------------------------

func _play_stream(st: AudioStream, db: float, pitch := 1.0) -> void:
	if st == null or _players.is_empty():
		return
	var a: AudioStreamPlayer = _players[_pi]
	_pi = (_pi + 1) % _players.size()
	a.stream = st
	a.volume_db = db
	a.pitch_scale = pitch
	a.play()


## Kulkusen kilahdus kaistan sävelellä: kellon epäharmoniset osasävelet (2,76 ja 5,4) nopealla vaimenemisella ja pieni
## pehmeä tömähdys alussa (kives ei ole messinkiä).
static func _bell(lane: int) -> AudioStreamWAV:
	if _bells.size() == 4:
		return _bells[lane]
	_bells.clear()
	var rate := 22050
	for l in 4:
		var f0: float = LANE_HZ[l]
		var dur := 1.1
		var n := int(dur * rate)
		var data := PackedByteArray()
		data.resize(n * 2)
		for i in n:
			var t := float(i) / rate
			var v := 0.55 * sin(TAU * f0 * t) * exp(-t * 3.2)
			v += 0.25 * sin(TAU * f0 * 2.76 * t) * exp(-t * 7.0)
			v += 0.12 * sin(TAU * f0 * 5.4 * t) * exp(-t * 14.0)
			v += 0.3 * sin(TAU * 140.0 * t) * exp(-t * 40.0)  # tömähdys
			v *= minf(1.0, t / 0.002) * clampf((dur - t) / 0.05, 0.0, 1.0) * 0.6
			data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = rate
		w.data = data
		_bells.append(w)
	return _bells[lane]


static var _knock_st: AudioStreamWAV
## Kauhan kopautus lautaan: lyhyt puinen napsahdus (vaimeneva 900 Hz + kohina).
static func _knock() -> AudioStreamWAV:
	if _knock_st != null:
		return _knock_st
	var rate := 22050
	var n := int(0.12 * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var seed_v := 12345
	for i in n:
		var t := float(i) / rate
		seed_v = (seed_v * 1103515245 + 12345) & 0x7fffffff
		var noise := float(seed_v % 2000) / 1000.0 - 1.0
		var v := (0.6 * sin(TAU * 900.0 * t) + 0.3 * sin(TAU * 1700.0 * t) + 0.25 * noise) * exp(-t * 55.0)
		data.encode_s16(i * 2, int(clampf(v * 0.7, -1.0, 1.0) * 32000.0))
	_knock_st = AudioStreamWAV.new()
	_knock_st.format = AudioStreamWAV.FORMAT_16_BITS
	_knock_st.mix_rate = rate
	_knock_st.data = data
	return _knock_st


# --- Käyttöliittymä -----------------------------------------------------------------------------------------------

func _update_keys() -> void:
	match _phase:
		"soitto":
			_keys.set_text("%s %s %s %s soita kulkusta   %s lopeta" % [Settings.cap(LANE_ACTIONS[0]), Settings.cap(LANE_ACTIONS[1]),
				Settings.cap(LANE_ACTIONS[2]), Settings.cap(LANE_ACTIONS[3]), Settings.cap("mount")])
		"alku":
			_keys.set_text("%s jatka   %s lopeta" % [Settings.cap("interact"), Settings.cap("mount")])
		"loppu":
			_keys.set_text("%s jatka" % Settings.cap("interact"))
		_:
			_keys.set_text("%s lopeta" % Settings.cap("mount"))


func _draw_ui() -> void:
	var vs := _ui.size
	var font := ThemeDB.fallback_font
	var acc_txt := "%d %%" % roundi((_accuracy() if _phase == "loppu" else _accuracy_now()) * 100.0) if _total > 0 else "–"
	var top := "KLONKKU   Kierros %d/3   Ukko Nooa   Puhtaasti %s" % [_round + 1, acc_txt]
	Room.box(_ui, Rect2(vs.x / 2.0 - 380, 14, 760, 40), Color(0, 0, 0, 0.55))
	_ui.draw_string(font, Vector2(vs.x / 2.0 - 370, 42), top, HORIZONTAL_ALIGNMENT_CENTER, 740, 20, Color.WHITE)
	if _story != "":
		var th := font.get_multiline_string_size(_story, HORIZONTAL_ALIGNMENT_LEFT, 768, 18).y  # laatikko tekstin mukaan
		var r := Rect2(vs.x / 2.0 - 400, 62, 800, maxf(44.0, th + 18.0))
		Room.box(_ui, r)
		_ui.draw_multiline_string(font, r.position + Vector2(16, 25), _story, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 32, 18, -1,
			Color(1.0, 0.92, 0.75))
	for s in 4:
		Room.bubble(_ui, _cam, _chars[s], _bubbles[s], 130.0, 240.0)
	MG.sparks_draw(_ui, _sparks)
	if _phase == "soitto" or _phase == "tauko":
		_draw_lanes(vs, font)
	if _phase == "soitto" and _clock < 0.0:
		var n := clampi(ceili(-_clock / _beat_len()), 1, COUNT_IN)
		_ui.draw_string(font, Vector2(0, vs.y * 0.42), str(n), HORIZONTAL_ALIGNMENT_CENTER, vs.x, 96, Color(1, 0.95, 0.8))


## Nuottikaistat alhaalla: neljä saraketta (C D E F), kulkuset putoavat osumaviivalle, alla näppäin ja kenen kives.
func _draw_lanes(vs: Vector2, font: Font) -> void:
	var w := 440.0
	var h := 190.0
	var r := Rect2(vs.x / 2.0 - w / 2.0, vs.y - h - 52.0, w, h)
	Room.box(_ui, r, Color(0.06, 0.04, 0.03, 0.78))
	var col_w := w / 4.0
	var hit_y := r.end.y - 52.0
	var ahead := 1.8  # s näkyvissä ennen osumaa
	var lane_cols := [Color(0.95, 0.55, 0.25), Color(0.95, 0.75, 0.3), Color(0.55, 0.8, 0.95), Color(0.45, 0.6, 1.0)]
	for i in 4:
		var x0 := r.position.x + i * col_w
		_ui.draw_rect(Rect2(x0 + 4, r.position.y + 4, col_w - 8, hit_y - r.position.y - 4), Color(1, 1, 1, 0.04 + 0.12 * _press_flash[i]))
		var cx := x0 + col_w / 2.0
		_ui.draw_circle(Vector2(cx, hit_y), 17.0, Color(lane_cols[i], 0.35 + 0.5 * _press_flash[i]))
		_ui.draw_arc(Vector2(cx, hit_y), 17.0, 0, TAU, 24, Color(1, 1, 1, 0.6), 2.0)
		_ui.draw_string(font, Vector2(x0, r.end.y - 28), "%s %s" % [Settings.cap(LANE_ACTIONS[i]), LANE_NOTES[i]], HORIZONTAL_ALIGNMENT_CENTER, col_w, 16, Color.WHITE)
		_ui.draw_string(font, Vector2(x0, r.end.y - 9), LANE_OWNER[i], HORIZONTAL_ALIGNMENT_CENTER, col_w, 13, Color(1, 0.9, 0.75, 0.8))
	_ui.draw_line(Vector2(r.position.x + 6, hit_y), Vector2(r.end.x - 6, hit_y), Color(1, 1, 1, 0.35), 2.0)
	if _phase == "soitto":
		for nt: Dictionary in _notes:
			var dt := float(nt.t) - _clock
			if dt > ahead or dt < -0.3 or int(nt.st) == 1:
				continue
			var y := hit_y - (dt / ahead) * (hit_y - r.position.y - 14.0)
			var cx2 := r.position.x + (int(nt.lane) + 0.5) * col_w
			_kulkunen(Vector2(cx2, y), 13.0, lane_cols[int(nt.lane)], int(nt.st) == 2)
	if _feedback_t > 0.0:
		_ui.draw_string(font, Vector2(r.position.x, r.position.y - 10), _feedback, HORIZONTAL_ALIGNMENT_CENTER, w, 26,
			Color(_feedback_col, clampf(_feedback_t / 0.3, 0.0, 1.0)))


## Kulkunen nuottina: kultainen pallo, tumma rako alhaalla ja ripustuslenkki ylhäällä.
func _kulkunen(c: Vector2, rad: float, tint: Color, missed: bool) -> void:
	var gold := Color(0.95, 0.78, 0.3).lerp(tint, 0.35)
	if missed:
		gold = Color(0.45, 0.42, 0.4)
	_ui.draw_arc(c + Vector2(0, -rad - 2), 4.0, 0, TAU, 12, gold.darkened(0.3), 2.0)
	MG.ball(_ui, c, rad, gold, 0.6)
	_ui.draw_line(c + Vector2(-rad * 0.55, rad * 0.35), c + Vector2(rad * 0.55, rad * 0.35), Color(0.25, 0.15, 0.05), 2.5)
	_ui.draw_circle(c + Vector2(0, rad * 0.35), 2.5, Color(0.2, 0.12, 0.04))


# --- Testi (tools/testit/klonkku_kuvat.gd) -------------------------------------------------------------------------

func test_target() -> Array:
	return [_room.to_global(_tips[0]), 0.04]


func test_closeup(i := 0) -> void:
	var p: Vector3 = _tips[i] + Vector3(0, 0.03, 0)
	var eye := p + Vector3(0.12, 0.12, 0.42)
	_cam_base = Transform3D(Basis.looking_at(p - eye, Vector3.UP), eye)
	_cam.transform = _cam_base
