extends Node3D
## Suihku kaksin Kajaanin kämpän kylpyhuoneessa (main.gd _talo_suihku, loppu 6): samat säännöt kuin mökin suihkussa (suihku_game.gd),
## mutta vesi riittää kerralla vain yhdelle. Suihkuverhon yläosa on kirkas (kasvot, hartiat ja kädet) ja alaosa maitomainen: läpi erottuu vain epätarkka varjo.
##
## Kohdat: sankarin koko keho (tukka, hartiat, selkä ja jalat: jaloille kyykistytään ammeeseen) ja Helenan tukka ja hartiat. Valitse [W/S] ja saippuoi pitämällä [E] pohjassa; saippua ei tartu
## siihen, joka on suihkun alla. [Välilyönti] vaihtaa vuoroa. Kohta on pesty, kun se on ollut vaahdossa ja huuhdeltu.
## Lämpö [A/D]: Helena tykkää kuumasta ja sankari haaleasta, ja molemmat viihtyvät vain kapealla alueella (YHTEINEN). Naapurin
## hana vie välillä lämpimän veden. F / Esc lopettaa.
## Testikuvat: testi_ohjaus = tila asetetaan suoraan (_valittu, _hankaa, _vuoro_kohde, _saato); autopilot pelaa loppuun.

const Looks := preload("res://scripts/looks.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const Kylpyhuone := preload("res://scripts/helena_kohtaukset.gd")

signal finished(result: Dictionary)

const KOHDAT := [
	{"id": "oma_tukka", "nimi": "oma tukka", "kuka": "me", "osa": "tukka"},
	{"id": "helenan_tukka", "nimi": "Helenan tukka", "kuka": "he", "osa": "tukka"},
	{"id": "omat_hartiat", "nimi": "omat hartiat", "kuka": "me", "osa": "hartiat"},
	{"id": "oma_selka", "nimi": "oma selkä", "kuka": "me", "osa": "selka"},
	{"id": "omat_jalat", "nimi": "omat jalat", "kuka": "me", "osa": "jalat"},  # kyykkyyn ammeeseen
	{"id": "helenan_hartiat", "nimi": "Helenan hartiat", "kuka": "he", "osa": "hartiat"},
]
const ALLA_X := 0.05
const SIVU := 0.47  # sivussa seisovan etäisyys suihkusta
const SYV := -0.58
const MALLI_KESTO := 3.2  # Helenan malliesimerkki uuteen kohtaan (s)
const MALLIT := {"tukka": "Kato, näin. Sormenpäillä, ei kynsillä.", "hartiat": "Näin, pyörivin liikkein kaulasta olkapäälle.",
	"selka": "Kyynärpää ylös ja käsi hartian yli. Näin.", "jalat": "Kyykkyyn ja varpaanvälit. Sitä mää en näytä, mää kaadun."}
const KULMA := 1.12  # vartalo toiseen päin (rad kamerasta poispäin); pää kääntyy hieman kameraan
const SAIPPUA := 0.6
const HUUHTELU := 0.55
const PESTY := 0.8
const SANKARI := Vector2(33.0, 39.5)  # mukava lämpö (°C)
const HELENA := Vector2(37.0, 44.0)
const YHTEINEN := Vector2(37.0, 39.5)
const VIIVE := 1.1
const NAAPURI_VALI := Vector2(11.0, 17.0)

const LINES := {
	"alku": [["he", "Mahuttaanko tänne kaks? Mahuttaan."], ["me", "Tää on mun puoli."], ["he", "Siirry vähän, mää en saa yhtään vettä."]],
	"vuoro_he": [["he", "No niin, mun vuoro."], ["me", "Tää oli mun puoli."], ["he", "Tässä ei oo puolia. Tää on meiän suihku."]],
	"vuoro_me": [["me", "Nyt mää."], ["he", "Viis sekuntia, sitte vaihetaan."]],
	"he_kylma": [["he", "Hyi, tää on jääkylmää! Lämpimämmälle."], ["he", "Ooksää ikinä käyny lämpimässä suihkussa?"]],
	"me_kuuma": [["me", "Au! Tällähän keittää kananmunia."], ["me", "Kuumaa! Saunassaki on viileempää."]],
	"naapuri": [["me", "Kylmä! Kuka avas hanan?"], ["he", "Naapuri tiskaa. Tervetuloa kerrostaloon."]],
	"helenan_tukka": [["he", "Tuosta. Vähän vasemmalta."], ["he", "Sulla on hyvät kädet. Kampaamoon vaan."]],
	"helenan_hartiat": [["he", "Ahh. Koko viikko seisty kampaamossa."]],
	"oma_tukka": [["he", "Sun tukka haisee vieläki savusaunalta. Hyvällä tavalla."]],
	"omat_hartiat": [["he", "Korvantaustat kans."]],
	"oma_selka": [["he", "Kurota vähän. Melekein."], ["me", "Ei ihmisen käsiä oo tähän tehty."]],
	"omat_jalat": [["he", "Mihin sää katosit?"], ["me", "Varpaanväleihin."]],
	"saippua": [["he", "Ei se vaaho suihkun alla. Vaiheta ensin vuoroa."]],
	"valmis": [["he", "Puhtaita ollaan. Kuka keittää kahvit?"]],
}

var player_look: Dictionary = {}
var autopilot := false
var testi_ohjaus := false
var kylmaa_sanottu := 0
var kuumaa_sanottu := 0

var _cam: Camera3D
var _prev_cam: Camera3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _fade: ColorRect
var _h := {}  # "me", "he" -> hahmo
var _kupla: Label3D
var _kupla_t := 0.0
var _jono: Array = []
var _sanottu := {}
var _phase := "alku"
var _t := 0.0
var _peli_t := 0.0
var _ended := false
var _saato := 0.5
var _vesi_t := 24.0
var _olo := {"me": 0.5, "he": 0.5}  # 0 jäässä .. 1 palaa, mukava keskellä
var _naapuri := 0.0
var _naapuri_t := 12.0
var _valittu := 0
var _vaahto: Array = []
var _max: Array = []
var _pesty: Array = []
var _kyykky := 0.0
var _malli := ""  # kohta, josta Helena näyttää mallia
var _malli_t := 0.0
var _naytetty := {}
var _vuoro := 1.0  # 0 = sankari suihkun alla, 1 = Helena
var _vuoro_kohde := 1.0
var _tulija: Node3D  # Helena pyyhkeessä ennen suihkua (_tulo)
var _verho: Node3D
var _pyyhe: Node3D
var _hankaa := false
var _hankaa_t := 0.0
var _saippua_t := 0.0
var _vaahdot: Array = []
var _virta: CPUParticles3D
var _hoyryt: Array = []
var _aani: AudioStreamPlayer3D
var _ap_t := 0.0


func _ready() -> void:
	add_to_group("esc_lopettaa")
	_prev_cam = get_viewport().get_camera_3d()
	Kylpyhuone.kylpyhuone(self)
	for k: String in ["me", "he"]:
		var look: Dictionary = (player_look if not player_look.is_empty() else Looks.player()) if k == "me" else Cutscene.HELENA
		look = look.duplicate(true)
		look.erase("cap")
		var c := Looks.make(self, Kylpyhuone.markana(Cutscene.sauna_look(look)))
		c.play("Idle", 0.0)
		_h[k] = c
	for o: Dictionary in KOHDAT:
		_vaahto.append(0.0)
		_max.append(0.0)
		_pesty.append(false)
		_vaahdot.append(_vaahtoa(_h[o.kuka], o.osa))
	var v: Dictionary = Kylpyhuone.vesi(self)
	_virta = v.virta
	_hoyryt = v.hoyryt
	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.fov = 40.0
	add_child(_cam)
	# Vinosti ylhäältä oikealta kuten yhden hengen suihkussa (suihku_game.gd _rajaa); verho on kameran ja ammeen välissä.
	_cam.look_at_from_position(to_global(Vector3(0.88, 1.8, 1.85)), to_global(Vector3(-0.12, 1.4, -0.5)), Vector3.UP)
	_cam.current = true
	_alusta_tulo()
	_kupla = B.bubble(self, Vector3.ZERO, Color.WHITE, 0.55, false)
	_kupla.no_depth_test = true
	_build_hud()
	_vesi_t = _sekoitus()
	_naapuri_t = randf_range(NAAPURI_VALI.x, NAAPURI_VALI.y)
	_asento(0.0)
	Sfx.play("hana_auki", -4.0)
	_aani = Sfx.loop_on(self, "hana_vesi", -7.0)


## Vaahto luussa pieninä kuplina: tukassa päälaen mukaan, hartioilla kummallakin puolella.
func _vaahtoa(c: Node3D, osa: String) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.97, 0.98, 1.0)
	mat.roughness = 0.35
	mat.rim_enabled = true
	mat.rim = 0.4
	if osa == "jalat":  # verhon takana: ei näy
		return out
	for p: Array in {"tukka": [["Head", Vector3(0, 0.2, 0.02)]], "selka": [["spine_03", Vector3(0, 0.12, 0.13)]],
			"hartiat": [["clavicle_l", Vector3(-0.11, 0.035, 0.0)], ["clavicle_r", Vector3(0.11, 0.035, 0.0)]]}[osa]:
		var n := Node3D.new()
		for i in (70 if osa == "tukka" else 30):
			var a := rng.randf() * TAU
			var r := rng.randf_range(0.01, 0.075 if osa == "tukka" else 0.05)
			var y := -r * r * 3.5 + rng.randf_range(-0.008, 0.012)
			var s := B.mesh(n, B.sphere(rng.randf_range(0.007, 0.017), 8), Vector3(cos(a) * r, y, sin(a) * r * 1.1), Color.WHITE)
			s.material_override = mat
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.set_meta("pehmea", true)
		c.attach(p[0], n, p[1])
		n.visible = false
		out.append(n)
	return out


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
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_fade)


func _ast(bar: Rect2, t: float) -> float:
	return bar.position.x + bar.size.x * clampf((t - 12.0) / 42.0, 0.0, 1.0)


func _draw_hud() -> void:
	if _phase != "pesu":
		return
	var ci := _hud_c
	var f := ThemeDB.fallback_font
	var vaalea := Color(1, 0.97, 0.9)
	var r := Rect2(16, 14, 270, 134 + KOHDAT.size() * 28)
	MG.box(ci, r, Color(0.08, 0.07, 0.06, 0.82), 8)
	ci.draw_string(f, r.position + Vector2(14, 26), "SUIHKU KAKSIN", HORIZONTAL_ALIGNMENT_LEFT, 220, 18, vaalea)
	var bar := Rect2(r.position.x + 14, r.position.y + 40, r.size.x - 28, 14)
	ci.draw_rect(bar, Color(0.2, 0.35, 0.75))
	var kx := _ast(bar, HELENA.y)
	ci.draw_rect(Rect2(kx, bar.position.y, bar.end.x - kx, bar.size.y), Color(0.85, 0.25, 0.15))
	ci.draw_rect(Rect2(_ast(bar, YHTEINEN.x), bar.position.y, _ast(bar, YHTEINEN.y) - _ast(bar, YHTEINEN.x), bar.size.y), Color(0.3, 0.78, 0.35))
	ci.draw_rect(Rect2(_ast(bar, _vesi_t) - 3, bar.position.y - 4, 6, bar.size.y + 8), Color.WHITE)
	ci.draw_string(f, Vector2(bar.position.x, bar.end.y + 20), "vesi %d °C" % roundi(_vesi_t), HORIZONTAL_ALIGNMENT_LEFT, 160, 15, vaalea)
	var y := bar.end.y + 30
	for i in KOHDAT.size():
		var rivi := Rect2(r.position.x + 10, y + i * 28, r.size.x - 20, 25)
		if i == _valittu:
			MG.box(ci, rivi, Color(0.95, 0.85, 0.45, 0.25), 5, 0, Color(0.95, 0.85, 0.45), 2)
		ci.draw_string(f, rivi.position + Vector2(8, 18), ("✓ " if _pesty[i] else "   ") + str(KOHDAT[i].nimi), HORIZONTAL_ALIGNMENT_LEFT, 160, 16,
			Color(0.55, 0.92, 0.55) if _pesty[i] else vaalea)
		var pr := Rect2(rivi.position.x + 168, rivi.position.y + 8, 72, 9)
		ci.draw_rect(pr, Color(0.2, 0.2, 0.2))
		ci.draw_rect(Rect2(pr.position, Vector2(pr.size.x * float(_vaahto[i]), pr.size.y)), Color(0.95, 0.95, 0.98))
		ci.draw_rect(Rect2(pr.position.x + pr.size.x * PESTY - 1, pr.position.y - 2, 2, pr.size.y + 4), Color(0.9, 0.75, 0.3))
	y += KOHDAT.size() * 28 + 10
	for k: Array in [["me", "sankari"], ["he", "Helena"]]:
		var o := Rect2(r.position.x + 78, y, r.size.x - 96, 8)
		ci.draw_string(f, Vector2(r.position.x + 14, y + 10), k[1], HORIZONTAL_ALIGNMENT_LEFT, 70, 14, vaalea)
		ci.draw_rect(o, Color(0.25, 0.45, 0.85))
		ci.draw_rect(Rect2(o.position.x + o.size.x * 0.3, o.position.y, o.size.x * 0.4, o.size.y), Color(0.3, 0.75, 0.35))
		ci.draw_rect(Rect2(o.position.x + o.size.x * 0.7, o.position.y, o.size.x * 0.3, o.size.y), Color(0.85, 0.3, 0.2))
		ci.draw_rect(Rect2(o.position.x + o.size.x * float(_olo[k[0]]) - 2, o.position.y - 3, 4, o.size.y + 6), Color.WHITE)
		y += 18


# --- Helenan tulo ---------------------------------------------------------------------------------------------------------

const TULO_KESTO := 4.3
const PYYHE := Color(0.95, 0.8, 0.35)
const VERHO_AUKI := 0.46  # verhon leveys alussa (osuus): sankarin puoli on jo kiinni


## Helena kävelee pyyhkeessä ammeen viereen, astuu ammeeseen, vetää verhon eteen, kyykistyy hetkeksi ja heittää pyyhkeen tangolle.
func _alusta_tulo() -> void:
	_verho = find_child("Suihkuverho", true, false)
	_tulija = Looks.make(self, Cutscene.sauna_look(Cutscene.HELENA))
	Looks.add_towel_wrap(_tulija, PYYHE, false)
	_tulija.play("Walk", 0.0)
	_h.he.visible = false
	_pyyhe = Node3D.new()
	add_child(_pyyhe)
	var mat := Kylpyhuone._frotee(PYYHE)
	for z: float in [0.035, 0.085]:
		var mi := MeshInstance3D.new()
		mi.mesh = B.boxm(Vector3(0.34, 0.3 if z > 0.05 else 0.2, 0.012))
		mi.position = Vector3(0, -0.15 if z > 0.05 else -0.1, z)
		mi.material_override = mat
		_pyyhe.add_child(mi)
	_pyyhe.position = Vector3(-0.86, 2.075, 0.0)
	_pyyhe.visible = false
	_tulo(0.0)


func _verho_leveys(w: float) -> void:
	if _verho != null:
		_verho.scale.x = w
		_verho.position.x = 1.12 - 1.12 * w  # oikea reuna paikallaan


func _tulo(t: float) -> void:
	var alku := Vector3(-0.72, 0, 1.25)
	var reuna := Vector3(-0.66, 0, 0.52)
	var amme := Vector3(ALLA_X - 0.3, 0, SYV + 0.02)
	_verho_leveys(lerpf(VERHO_AUKI, 1.0, smoothstep(2.0, 2.9, t)))
	if t < 1.2:
		_tulija.position = alku.lerp(reuna, clampf(t / 1.2, 0.0, 1.0))
		_tulija.rotation.y = B.yaw_to(reuna - alku)
	elif t < 2.1:
		var u := smoothstep(1.2, 2.1, t)
		if _tulija.current() != "Idle":
			_tulija.play("Idle", 0.25)
		_tulija.position = reuna.lerp(amme, u) + Vector3(0, 0.34 * sin(u * PI), 0)
	elif t < 2.9:  # vetää verhon: käsi verhon reunassa
		_tulija.position = amme
		_tulija.rotation.y = lerp_angle(_tulija.rotation.y, PI + 0.3, 0.2)
		var reunassa := Vector3(1.12 - 2.24 * _verho.scale.x + 0.05, 1.5, 0.02)
		_tulija.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", _tulija.to_local(to_global(reunassa)), Vector3(0.5, 1.1, -0.2))
	elif t < 3.5:  # kyykkyyn verhon maitomaisen osan taakse
		_tulija.clear_ik_chain("arm_r")
		_tulija.position = amme - Vector3(0, 0.62 * smoothstep(2.9, 3.4, t), 0)
	elif _tulija.visible:
		_tulija.visible = false
		_h.he.visible = true
		_pyyhe.visible = true
		Sfx.play("cloth", -8.0)
	if t >= 3.5:
		_nousu = 1.0 - smoothstep(3.5, 4.1, t)


var _nousu := 0.0  # Helena kyykyssä (1) heti pyyhkeen heiton jälkeen


# --- Puhe ---------------------------------------------------------------------------------------------------------------

## Repliikit jonoon: laji "vuoropuhelu" (koko lista peräkkäin) tai yksi vuorollaan. Sama laji enintään vali sekunnin välein.
func _puhu(laji: String, kaikki := false, vali := 7.0) -> void:
	if _peli_t - float(_sanottu.get(laji, -99.0)) < vali or not LINES.has(laji):
		return
	_sanottu[laji] = _peli_t
	var l: Array = LINES[laji]
	if kaikki:
		_jono.append_array(l)
	elif _jono.is_empty():
		var i: int = _sanottu.get(laji + "_i", 0)
		_sanottu[laji + "_i"] = i + 1
		_jono.append(l[i % l.size()])


func _puhe(delta: float) -> void:
	_kupla_t -= delta
	if _kupla_t <= 0.0:
		if _jono.is_empty():
			_kupla.text = ""
		else:
			var r: Array = _jono.pop_front()
			_kupla.text = r[1]
			_kupla.set_meta("kuka", r[0])
			_kupla_t = maxf(2.0, str(r[1]).length() * 0.06 + 0.8)
			Sfx.speak("helena" if r[0] == "he" else "pelaaja", r[1], _h[r[0]])
	if _kupla.text != "":
		var c: Node3D = _h[_kupla.get_meta("kuka")]
		_kupla.position = Vector3(c.position.x + 0.04, c.bone_position("Head").y + 0.27, c.position.z)  # kyykyssäkin samalla korkeudella


# --- Peli ---------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _ended:
		return
	_t += delta
	_hud_c.queue_redraw()
	if _phase != "loppu" and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		_lopetus()
	match _phase:
		"alku":
			_fade.color.a = clampf(1.0 - (_t - 0.9) / 0.35, 0.0, 1.0)
			_tulo(_t - 1.2)
			if _t - 1.2 > TULO_KESTO:
				_phase = "pesu"
				_puhu("alku", true)
		"pesu":
			_peli_t += delta
			_ohjaus(delta)
			_lampo(delta)
			_pesu(delta)
			if not testi_ohjaus and _pesty.count(true) == KOHDAT.size():
				_jono.clear()
				_puhu("valmis", false, 0.0)
				_lopetus()
		"loppu":
			if _t > 2.4:
				_fade.color.a = clampf((_t - 2.4) / 0.5, 0.0, 1.0)
			if _t > 3.0:
				_valmis()
				return
	_puhe(delta)
	_asento(delta)


func _ohjaus(delta: float) -> void:
	_keys.set_text("%s kohta   %s pidä: saippuoi   %s vaihda vuoroa   %s lämpö   %s lopeta" % [Settings.pair("forward", "back"),
		Settings.cap("interact"), Settings.cap("brake"), Settings.pair("left", "right"), Settings.cap("mount")])
	if testi_ohjaus:
		return
	if autopilot:
		_autopilot(delta)
		return
	if Input.is_action_just_pressed("forward"):
		_valittu = (_valittu + KOHDAT.size() - 1) % KOHDAT.size()
	if Input.is_action_just_pressed("back"):
		_valittu = (_valittu + 1) % KOHDAT.size()
	if Input.is_action_just_pressed("brake"):
		_vaihda()
	_saato = clampf(_saato + Input.get_axis("left", "right") * 0.3 * delta, 0.0, 1.0)
	_hankaa = Input.is_action_pressed("interact")


func _vaihda() -> void:
	_vuoro_kohde = 1.0 - _vuoro_kohde
	Sfx.play("roiske", -14.0, 1.2)
	_puhu("vuoro_he" if _vuoro_kohde > 0.5 else "vuoro_me", false, 4.0)


## Testien botti: saippuoi sen, joka on sivussa, vaihtaa vuoron ja pitää lämmön yhteisellä alueella.
func _autopilot(delta: float) -> void:
	_saato = clampf(_saato + clampf((38.2 - _vesi_t) * 0.02, -0.3, 0.3) * delta * 3.0, 0.0, 1.0)
	_ap_t += delta
	var sivussa := "he" if _vuoro_kohde < 0.5 else "me"
	_hankaa = false
	for i in KOHDAT.size():
		if KOHDAT[i].kuka == sivussa and not _pesty[i] and float(_max[i]) < PESTY + 0.05:
			_valittu = i
			_hankaa = absf(_vuoro - _vuoro_kohde) < 0.1
			_ap_t = 0.0
			return
	if _ap_t > 2.2:
		_ap_t = 0.0
		_vaihda()


func _sekoitus() -> float:
	return lerpf(12.0, 54.0, _saato)


func _lampo(delta: float) -> void:
	_naapuri_t -= delta
	if _naapuri_t <= 0.0:
		if KOHDAT[_valittu].id == "omat_jalat" and _hankaa:  # "Mihin sää katosit?" ei jää naapurin alle
			_naapuri_t = 3.0
			return
		_naapuri = 19.0
		_naapuri_t = randf_range(NAAPURI_VALI.x, NAAPURI_VALI.y)
		_jono.clear()
		_puhu("naapuri", true, 0.0)
	_naapuri = maxf(0.0, _naapuri - 5.5 * delta)
	_vesi_t += (_sekoitus() - _naapuri - _vesi_t) * (1.0 - exp(-delta / (0.35 if _naapuri > 12.0 else VIIVE)))
	for k: String in ["me", "he"]:
		var alue := SANKARI if k == "me" else HELENA
		var alla := (1.0 - _vuoro) if k == "me" else _vuoro
		var tunto := clampf(0.5 + (_vesi_t - (alue.x + alue.y) / 2.0) / (alue.y - alue.x) * 0.4, 0.0, 1.0)
		var kohde := lerpf(0.4, tunto, alla)
		_olo[k] += (kohde - float(_olo[k])) * (1.0 - exp(-delta / (0.6 if alla > 0.5 else 3.0)))
	if _naapuri <= 0.0 and float(_olo.he) < 0.28 and _vuoro > 0.5:
		if _peli_t - float(_sanottu.get("he_kylma", -99.0)) >= 7.0:
			kylmaa_sanottu += 1
		_puhu("he_kylma")
	if float(_olo.me) > 0.72 and _vuoro < 0.5:
		if _peli_t - float(_sanottu.get("me_kuuma", -99.0)) >= 7.0:
			kuumaa_sanottu += 1
		_puhu("me_kuuma")
	for h: CPUParticles3D in _hoyryt:
		h.emitting = _vesi_t > 34.0


func _pesu(delta: float) -> void:
	# Helena näyttää ensin mallia itsellään, kun kohta valitaan ensimmäisen kerran; pelaaja voi aloittaa heti.
	var osa: String = KOHDAT[_valittu].osa
	if not _naytetty.has(osa) and not autopilot and (_jono.is_empty() or testi_ohjaus):
		_naytetty[osa] = true
		_malli = osa
		_malli_t = MALLI_KESTO
		_jono.append(["he", MALLIT[osa]])
	_malli_t = maxf(0.0, _malli_t - delta)
	_vuoro += (_vuoro_kohde - _vuoro) * (1.0 - exp(-delta * 4.5))
	var o: Dictionary = KOHDAT[_valittu]
	var alla := (1.0 - _vuoro) if o.kuka == "me" else _vuoro
	if _hankaa:
		_hankaa_t += delta
		if alla < 0.4:
			_vaahto[_valittu] = minf(float(_vaahto[_valittu]) + SAIPPUA * delta, 1.0)
			_max[_valittu] = maxf(float(_max[_valittu]), float(_vaahto[_valittu]))
			if _hankaa_t > 0.6:
				_puhu(o.id, o.osa in ["selka", "jalat"], 14.0)
		else:
			_saippua_t += delta
			if _saippua_t > 1.0:
				_saippua_t = 0.0
				_puhu("saippua", false, 9.0)
	else:
		_hankaa_t = 0.0
	for i in KOHDAT.size():
		var a := (1.0 - _vuoro) if KOHDAT[i].kuka == "me" else _vuoro
		if a > 0.6:
			_vaahto[i] = maxf(float(_vaahto[i]) - HUUHTELU * delta * a, 0.0)
			if float(_max[i]) >= PESTY and float(_vaahto[i]) <= 0.02 and not _pesty[i]:
				_pesty[i] = true
				Sfx.palaute("onnistuminen", -10.0)


# --- Hahmot -------------------------------------------------------------------------------------------------------------

## Sankari oikealla, Helena vasemmalla, kasvokkain. Suihkun alla oleva seisoo keskellä ja toinen sivussa.
func _asento(delta: float) -> void:
	var me: Node3D = _h.me
	var he: Node3D = _h.he
	me.position = Vector3(lerpf(ALLA_X + 0.02, ALLA_X + SIVU, _vuoro), 0, SYV)
	he.position = Vector3(lerpf(ALLA_X - SIVU, ALLA_X - 0.02, _vuoro), 0, SYV + 0.02)
	var jalat: bool = _hankaa and _phase == "pesu" and KOHDAT[_valittu].id == "omat_jalat"
	_kyykky = move_toward(_kyykky, 1.0 if jalat else 0.0, delta * 2.2)
	me.position.y = -0.52 * smoothstep(0.0, 1.0, _kyykky)
	me.set_override("spine_01", Vector3.RIGHT, -0.5 * _kyykky)
	me.rotation.y = PI - KULMA
	he.rotation.y = PI + KULMA
	he.position.y = -0.62 * _nousu
	for k: String in ["me", "he"]:
		var c: Node3D = _h[k]
		var s := 1.0 if k == "me" else -1.0
		c.set_override("neck_01", Vector3.UP, s * 0.2)
		c.set_override("Head", Vector3.UP, s * 0.2)
		var olo: float = _olo[k]
		var hytina := sin(_t * 55.0) * 0.004 if olo < 0.24 else 0.0
		c.position.x += hytina
		var ilme := "hymy"
		if _naapuri > 8.0:
			ilme = "yllattynyt" if k == "me" else "hymy"
		elif olo < 0.26:
			ilme = "surullinen"
		elif olo > 0.74:
			ilme = "tuska"
		Kylpyhuone.ilme(c, ilme)
	for i in KOHDAT.size():
		for n: Node3D in _vaahdot[i]:
			var v: float = _vaahto[i]
			n.visible = v > 0.03
			n.scale = Vector3.ONE * lerpf(0.45, 1.1, v)
	_kadet()


## Sankarin kädet pesevät valittua kohtaa (oma tai Helenan tukka tai hartiat) pienin pyörivin liikkein.
func _kadet() -> void:
	_helenan_malli()
	var me: Node3D = _h.me
	if not _hankaa or _phase != "pesu":
		for lr: String in ["_l", "_r"]:
			me.clear_ik_chain("arm" + lr)
			me.set_open_hand(lr, 0.0)
		return
	var o: Dictionary = KOHDAT[_valittu]
	var c: Node3D = _h[o.kuka]
	if o.osa == "jalat":
		for lr: String in ["_l", "_r"]:
			me.clear_ik_chain("arm" + lr)
		return
	if o.osa == "selka":  # oikea käsi hartian yli lapojen väliin, vasen alhaalla
		var k: Vector3 = me.bone_position("upperarm_r") + Vector3(-0.07, 0.03, 0.1) + Vector3(sin(_hankaa_t * 8.0), cos(_hankaa_t * 8.0), 0) * 0.014
		me.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", k, me.bone_position("upperarm_r") + Vector3(0.25, 0.4, -0.35))
		me.clear_ik_chain("arm_l")
		return
	var tf := me.transform.affine_inverse() * c.transform
	for lr: String in ["_l", "_r"]:
		var sx := -1.0 if lr == "_l" else 1.0
		# Toisen hahmon vasen on sankarin oikealla (kasvokkain).
		var cx := sx if o.kuka == "me" else -sx
		var p := Vector3(cos(_hankaa_t * 8.0 + sx), sin(_hankaa_t * 8.0 + sx), 0) * 0.014
		var kohta: Vector3
		if o.osa == "tukka":
			kohta = c.bone_position("Head") + Vector3(cx * 0.115, 0.11, 0.05) + p
		else:
			kohta = c.bone_position("upperarm_l" if cx < 0.0 else "upperarm_r") + Vector3(cx * 0.03, 0.075, -0.02) + p
		if o.kuka == "me" and o.osa == "hartiat":  # kädet ristiin omille hartioille
			kohta = c.bone_position("upperarm_r" if sx < 0.0 else "upperarm_l") + Vector3(sx * 0.04, 0.05, -0.1) + p
		kohta = tf * kohta
		me.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, kohta, me.bone_position("upperarm" + lr) + Vector3(sx * 0.45, -0.35, -0.15))
		me.set_open_hand(lr, 0.6)


## Helena näyttää itsellään, miten valittu kohta pestään (kädet näkyvät verhon kirkkaassa yläosassa).
func _helenan_malli() -> void:
	var he: Node3D = _h.he
	if _malli_t <= 0.0 or _malli == "jalat" or _phase != "pesu" or (_hankaa and KOHDAT[_valittu].kuka == "he"):
		for lr: String in ["_l", "_r"]:
			he.clear_ik_chain("arm" + lr)
			he.set_open_hand(lr, 0.0)
		return
	var t := MALLI_KESTO - _malli_t
	for lr: String in ["_l", "_r"]:
		var sx := -1.0 if lr == "_l" else 1.0
		var p := Vector3(cos(t * 7.0 + sx), sin(t * 7.0 + sx), 0) * 0.014
		var olka: Vector3 = he.bone_position("upperarm" + lr)
		match _malli:
			"tukka":
				he.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, he.bone_position("Head") + Vector3(sx * 0.115, 0.1, 0.04) + p, olka + Vector3(sx * 0.45, 0.1, -0.2))
			"hartiat":
				var toinen: Vector3 = he.bone_position("upperarm_r" if sx < 0.0 else "upperarm_l")
				he.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, toinen + Vector3(sx * 0.04, 0.05, -0.1) + p, olka + Vector3(sx * 0.3, -0.35, -0.3))
			"selka":
				if sx > 0.0:  # kameran puoleinen (vasen) käsi
					he.clear_ik_chain("arm_r")
				else:
					he.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", olka + Vector3(0.06, 0.05, 0.1) + p, olka + Vector3(-0.2, 0.5, -0.35))
		he.set_open_hand(lr, 0.6)


# --- Loppu --------------------------------------------------------------------------------------------------------------

func _lopetus() -> void:
	if _phase == "loppu":
		return
	_phase = "loppu"
	_t = 0.0
	_hankaa = false
	_keys.set_text("")
	_virta.emitting = false
	if _aani != null:
		_aani.stop()
	Sfx.play("hana_kiinni", -4.0)


func tulos() -> Dictionary:
	return {"pesty": _pesty.count(true), "kaikki": _pesty.count(true) == KOHDAT.size(), "kylma": kylmaa_sanottu, "kuuma": kuumaa_sanottu, "aika": _peli_t}


func _valmis() -> void:
	if _ended:
		return
	_ended = true
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	var r := tulos()
	if r.pesty > 0:
		Sfx.palaute("onnistuminen" if r.kaikki else "virhe", -4.0)
	finished.emit(r)
	queue_free()
