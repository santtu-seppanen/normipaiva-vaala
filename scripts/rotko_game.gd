extends Node3D
## Hiidenportin rotko (#250 P13): kiipeily rotkon oikealla seinällä (hiidenportti_seina.gd, retki_hiidenportti.gd). Peli on
## paikan lapsi seinän kehyksessä: +X kuvassa oikealle, +Y ylös, +Z seinästä rotkoon päin. Retkeilijä varmistaa köydellä alhaalta ja huutelee.
## Kädet siirtyvät vuorotellen otteesta toiseen. Otetta painetaan, rengas sulkeutuu, ja kun näppäin päästetään renkaan osuessa
## otteeseen, ote on luja. Heikko ote kuluttaa enemmän ja alkaa lipsua. Kapea lista kuluttaa voimia, punertava kivi irtoaa.
## Kahvasta voi ravistella toista kättä (voimat palautuvat osaksi), hyllyllä ne palautuvat kokonaan. Pudotessa köysi pitää,
## ja retkeilijä laskee edelliselle hyllylle. Humala (drunk 0..1) kaventaa renkaan osumaa ja nopeuttaa lipsumista.
## finished(top: bool, falls: int): päästiinkö ylös, putoamiset.

signal finished(top: bool, falls: int)

const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Contact := preload("res://scripts/contact.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")
const Riemu := preload("res://scripts/riemu.gd")
const Huutelu := preload("res://scripts/huutelu.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const Seina := preload("res://scripts/hiidenportti_seina.gd")

const KIVI := Color(0.13, 0.12, 0.11)
const KERMA := Color(0.97, 0.94, 0.86)
const KULTA := Color(0.72, 0.58, 0.32)
const KOYSI := Color(0.82, 0.24, 0.36)
const ASKEL := 1.0 / 60.0

const KUROTUS_S := 0.5  # käsi otteelta otteelle; rengas sulkeutuu samassa ajassa
const IKKUNA := 0.11  # lujan otteen aikaikkuna kahden puolen (s)
const VARA := 0.14  # näin kauan renkaan sulkeuduttua ehtii vielä päästää
const YLETYS := Vector2(0.98, 0.95)  # siirtyvä käsi paikallaan pysyvästä: sivulle ja ylös (m)
const ALAS := 0.6
const RISTI := 0.16  # kädet saavat mennä ristiin enintään näin paljon
const HYLLYLTA := Vector2(1.05, 2.15)  # hyllyllä seisoen ulottuvat otteet: alin ja ylin korkeus
const ROIKKU := 1.9  # ylemmän käden korkeus jalkojen yllä
const VARTALO_Z := 0.42  # hahmon juuri seinän tasosta
const NILKKA_Z := 0.2  # nilkka seinän pinnasta, varpaat kiinni
const KULU_KASI := [0.011, 0.03, 0.02, 0.012]  # voimia sekunnissa käsiotetta kohti (KAHVA, LISTA, IRTO, REUNA)
const KULU_SIIRTO := 0.08
const HEIKKO_K := 2.6  # heikon otteen kulutuksen kerroin
const LIPSU_S := [2.4, 1.7, 2.2, 9.0]
const IRTO_S := 1.5
const RAVISTUS := 0.17
const RAVISTUS_MAX := 0.85
const MANTTELI_S := 1.25
const PUTOUS_S := 2.0

const VYO := Vector3(0.212, 0.216, -0.034)  # valjaiden vyön puoliakselit ja keskikohta lantioluusta (z), mitattu hupparin pinnasta

const HUUDOT := {
	"alku": [["", "Köysi kireällä, anna mennä!"], ["", "Minä varmistan. Rauhassa vaan!"]],
	"luja": [["", "Noin sitä pittää!"], ["", "Hyvä ote!"], ["", "Näyttää ihan apinalta!"]],
	"heikko": [["", "Se lipsuu! Vaihda ote!"], ["", "Purista kunnolla, sormet irtoaa!"]],
	"irto": [["", "Punertava on irti, älä jää siihen!"], ["", "Varo, se kivi elää!"]],
	"voimat": [["", "Etsi kahva ja ravista kättä!"], ["", "Kädet hapoilla? Ravista välillä!"]],
	"hylly": [["", "Huilaa siinä, ei täällä kiire oo."], ["", "Hyllyllä saa hengittää!"]],
	"putosi": [["", "Pitää! Köysi pitää!"], ["", "Hups! Minä lasken sinut hyllylle."], ["", "Ei hättää, minä nappasin!"]],
	"yksikasi": [["", "Toinen käsi kiinni, äkkiä!"], ["", "Hae toiselle kädelle ote!"]],
	"puoliväli": [["", "Älä kato alas!"], ["", "Lampi näkkyy jo hyvin sieltä, vai?"]],
	"huippu": [["", "Ylhäällä ollaan! Komiaa!"], ["", "No niin! Mitä sieltä näkkyy?"]],
}

var drunk := 0.0
var bot := false  # peli pelaa itse (testi, video)
var taito := 0.8  # botin osuus lujista otteista
var nopea := false  # simulointi: ei ääniä eikä hahmoja
var testi := false  # testi ohjaa: syötettä ei lueta

var _seina: Node3D
var _rt: Node3D
var _otteet: Array[Dictionary] = []
var _vaihe := "alku"  # alku, hylly, seina, mantteli, putoaa, huippu
var _t := 0.0
var _aika := 0.0
var _hylly := 0
var _x := 0.0  # paikka hyllyllä
var _kadet := {"_l": -1, "_r": -1}
var _luja := {"_l": true, "_r": true}
var _ika := {"_l": 0.0, "_r": 0.0}
var _kurotus := {}  # {lr, i, t, mista: Vector3, painettu, luja}
var _ravistaa := false
var _voimat := 1.0
var _putoamisia := 0
var _putous := {}
var _osoitettu := -1
var _tulos := false
var _loppunut := false
var _viesti := ""
var _viesti_t := 0.0
var _merkki := ""  # LUJA / HEIKKO otteen vieressä
var _merkki_t := 0.0
var _merkki_p := Vector3.ZERO
var _tilasto := {"siirrot": 0, "lujat": 0, "lipsut": 0, "irronneet": 0, "aika": 0.0, "ravistus": 0.0}
var _rng := RandomNumberGenerator.new()
var _bot_t := 0.0
var _bot_mieti := 0.9  # botti miettii otteiden välissä kuten ihminen (s)
var _neuvo_t := 0.0

# Näkymä
var _me: Node3D
var _juuri := Vector3.ZERO
var _yaw := 0.0
var _ranne := {"_l": Vector3.ZERO, "_r": Vector3.ZERO}
var _jalka := {"_l": Vector3.ZERO, "_r": Vector3.ZERO}
var _jalka_u := {"_l": 1.0, "_r": 1.0}
var _jalka_a := {"_l": Vector3.ZERO, "_r": Vector3.ZERO}
var _katse := 0.0
var _cam: Camera3D
var _cam_y := 1.6
var _huippu_u := 0.0
var _koysi: Array[MeshInstance3D] = []
var _opas_koysi: Array[MeshInstance3D] = []
var _ui: CanvasLayer
var _root: Control
var _keys: Control
var _huutelu := Huutelu.new()
var _hiiri := Vector2(640, 360)
var _nappain := false  # valinta näppäimillä, ei hiirellä
var _palat: Array = []  # putoavat irtokivet: {n, v, w}


func _init() -> void:
	_rng.randomize()


func _ready() -> void:
	add_to_group("esc_lopettaa")
	_rt = get_parent()
	_seina = _rt if nopea else _rt.seina
	_otteet = _seina.otteet
	_nollaa_kivet()
	if nopea:
		set_process(false)
		return
	transform = _seina.transform
	_rt.peli(true)
	CamCtl.free_mouse = true
	_me = Looks.make(self, Looks.player())
	Looks.add_cap(_me)
	_me.play("Idle", 0.0)
	_juuri = _hylly_paikka()
	_tee_koysi()
	_valjaat()
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_cam.far = 3000.0
	add_child(_cam)
	_cam.make_current()
	var valo := OmniLight3D.new()  # rotko on varjossa: pehmeä lisävalo seuraa kiipeäjää
	valo.name = "Lisavalo"
	valo.light_color = Color(1.0, 0.95, 0.87)
	valo.light_energy = 1.5
	valo.omni_range = 9.0
	valo.light_specular = 0.1
	_cam.add_child(valo)
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_piirra)
	_root.gui_input.connect(_hiirella)
	_ui.add_child(_root)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	_ui.add_child(_keys)
	_huutelu.rivit = HUUDOT
	_huutelu.yla_raja = 78.0
	_huutelu.huutelijat = [{"nimi": "Retkeilijä", "paikka": _rt.opas_suu()}]
	_sano("Paina otetta ja päästä irti, kun rengas osuu siihen", 5.0)
	_huutelu.huuda("alku")
	_nayta(1.0)


func _exit_tree() -> void:
	if nopea:
		return
	CamCtl.free_mouse = false
	if is_instance_valid(_seina):
		_nollaa_kivet()
	if is_instance_valid(_rt) and _rt.is_inside_tree():
		_rt.peli(false)


func _nollaa_kivet() -> void:
	for i in _otteet.size():
		_otteet[i].poissa = false
		_seina.nayta_kivi(i, true)


func _lopeta() -> void:
	if _loppunut:
		return
	_loppunut = true
	finished.emit(_tulos, _putoamisia)
	queue_free()


func _sano(t: String, s := 2.0) -> void:
	_viesti = t
	_viesti_t = s


func _aani(n: String, db := 0.0, kork := 1.0) -> void:
	if not nopea:
		Sfx.play(n, db, kork)


func _huuda(laji: String, tod := 1.0, tarkea := false) -> void:
	if not nopea:
		_huutelu.huuda(laji, tod, tarkea)


# --- Syöte ----------------------------------------------------------------------------------------------------------

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		_lopeta()
		get_viewport().set_input_as_handled()


func _hiirella(ev: InputEvent) -> void:
	if testi or bot:
		return
	if ev is InputEventMouseMotion:
		_hiiri = ev.position
		_nappain = false
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_hiiri = ev.position
		_nappain = false
		if not ev.pressed:
			paasta()
		elif _vaihe == "huippu":
			if _t > 2.5:
				_lopeta()
		else:
			_osoitettu = _lahin(_hiiri)
			paina(_osoitettu)


func _nappaimet() -> void:
	if Input.is_action_just_pressed("mount") and _aika > 0.4:
		_lopeta()
		return
	if _vaihe == "huippu":
		if _t > 2.5 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")):
			_lopeta()
		return
	for n: Array in [["left", Vector2(-1, 0)], ["right", Vector2(1, 0)], ["forward", Vector2(0, 1)], ["back", Vector2(0, -1)]]:
		if Input.is_action_just_pressed(n[0]):
			_nappain = true
			_valitse(n[1])
	if _nappain and _aika > 0.4:
		if Input.is_action_just_pressed("interact"):
			paina(_osoitettu)
		elif Input.is_action_just_released("interact"):
			paasta()
	_ravistaa = Input.is_action_pressed("jump") and _voi_ravistaa()


## Näppäinvalinta: lähin ulottuvilla oleva ote painetussa suunnassa nykyisestä valinnasta.
func _valitse(d: Vector2) -> void:
	var ehdot := ulottuvat()
	if ehdot.is_empty():
		_osoitettu = -1
		return
	var p: Vector3 = _otteet[_osoitettu].p if _osoitettu in ehdot else _keski()
	var paras := -1
	var pv := INF
	for i: int in ehdot:
		if i == _osoitettu:
			continue
		var q: Vector3 = _otteet[i].p
		var e := Vector2(q.x - p.x, q.y - p.y)
		var pit := e.dot(d)
		if pit <= 0.02:
			continue
		var v := pit + absf(e.dot(d.orthogonal())) * 1.8
		if v < pv:
			pv = v
			paras = i
	if paras >= 0:
		_osoitettu = paras


func _keski() -> Vector3:
	var s := Vector3.ZERO
	var n := 0
	for lr: String in _kadet:
		if _kadet[lr] >= 0:
			s += _otteet[_kadet[lr]].p
			n += 1
	return s / n if n > 0 else Vector3(_x, _hylly * Seina.JAKSO + 1.4, 0)


func _lahin(at: Vector2) -> int:
	var paras := -1
	var pd := 52.0
	for i: int in ulottuvat():
		var d := _ruutu(_otteet[i].p).distance_to(at)
		if d < pd:
			pd = d
			paras = i
	return paras


func _ruutu(p: Vector3) -> Vector2:
	var w := to_global(p)
	return Vector2(-999, -999) if _cam.is_position_behind(w) else _cam.unproject_position(w)


# --- Säännöt --------------------------------------------------------------------------------------------------------

## Ulottuuko käsi lr otteeseen i, kun toinen käsi pysyy paikallaan (tai seistään hyllyllä)?
func ulottuu(lr: String, i: int) -> bool:
	var o := _otteet[i]
	if o.poissa or _kadet._l == i or _kadet._r == i:
		return false
	var muu := "_r" if lr == "_l" else "_l"
	var s := 1.0 if lr == "_r" else -1.0
	var p: Vector3 = o.p
	var toinen: int = _kadet[muu]
	if _vaihe == "hylly":
		var h := p.y - _hylly * Seina.JAKSO
		if int(o.jakso) != _hylly or o.laji == Seina.REUNA or h < HYLLYLTA.x or h > HYLLYLTA.y or absf(p.x - _x) > 1.0:
			return false
		if toinen < 0:
			return true
	elif toinen < 0:
		return false  # yhden käden varassa vain vapaa käsi voi liikkua
	var q: Vector3 = _otteet[toinen].p
	var d := p - q
	return absf(d.x) <= YLETYS.x and d.y <= YLETYS.y and d.y >= -ALAS and d.x * s >= -RISTI and Vector2(d.x, d.y).length() > 0.2


## Otteeseen siirtyvä käsi: se, joka ulottuu, ei mene ristiin ja on alempana. "" = ei ulotu.
func kasi(i: int) -> String:
	var paras := ""
	var pv := INF
	for lr: String in ["_l", "_r"]:
		if not ulottuu(lr, i):
			continue
		var s := 1.0 if lr == "_r" else -1.0
		var p: Vector3 = _otteet[i].p
		var v := 0.0
		var oma: int = _kadet[lr]
		if oma >= 0:
			v += (_otteet[oma].p.y - p.y) * -0.2 + _otteet[oma].p.distance_to(p) * 0.4 + _otteet[oma].p.y * 0.5
		else:
			v += -0.6 + absf(p.x - (_x + s * 0.25)) * 0.8
		var muu: int = _kadet["_r" if lr == "_l" else "_l"]
		if muu >= 0:
			v += maxf(0.0, -(p.x - _otteet[muu].p.x) * s) * 3.0
		if v < pv:
			pv = v
			paras = lr
	return paras


func ulottuvat() -> Array:
	var out := []
	if _vaihe in ["hylly", "seina"] and _kurotus.is_empty():
		for i in _otteet.size():
			if absf(_otteet[i].p.y - _hylly * Seina.JAKSO) < Seina.JAKSO + 0.1 and kasi(i) != "":
				out.append(i)
	return out


func paina(i: int) -> void:
	if i < 0 or not _kurotus.is_empty() or not _vaihe in ["hylly", "seina"]:
		return
	var lr := kasi(i)
	if lr == "":
		return
	_ravistaa = false
	_kurotus = {"lr": lr, "i": i, "t": 0.0, "mista": _ranne[lr], "painettu": true, "luja": false}
	_tilasto.siirrot += 1
	_aani("cloth", -16.0, 1.2)


## Näppäin ylös: luja ote, jos rengas on juuri osunut.
func paasta() -> void:
	if _kurotus.is_empty() or not _kurotus.painettu:
		return
	_kurotus.painettu = false
	var ikk := IKKUNA * (1.0 - 0.5 * drunk) * (0.8 if _otteet[_kurotus.i].laji == Seina.LISTA else 1.0)
	_kurotus.luja = _kurotus.t >= KUROTUS_S - ikk and _kurotus.t <= KUROTUS_S + VARA


func _voi_ravistaa() -> bool:
	return _vapaa_ravistus() != ""


## Käsi, jota voi ravistella: toinen pitää lujasti kahvasta. "" = ei voi.
func _vapaa_ravistus() -> String:
	if _vaihe != "seina" or not _kurotus.is_empty() or _kadet._l < 0 or _kadet._r < 0:
		return ""
	var paras := ""
	for lr: String in ["_l", "_r"]:
		var muu := "_r" if lr == "_l" else "_l"
		if _luja[muu] and _otteet[_kadet[muu]].laji == Seina.KAHVA:
			if paras == "" or not _luja[lr] or _otteet[_kadet[lr]].laji != Seina.KAHVA:
				paras = lr
	return paras


# --- Kulku ----------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _loppunut:
		return
	delta = minf(delta, 0.05)
	_viesti_t = maxf(0.0, _viesti_t - delta)
	_merkki_t = maxf(0.0, _merkki_t - delta)
	_huutelu.askel(delta)
	if not testi and not bot:
		_nappaimet()
		if _loppunut:
			return
	kulje(delta)
	_nayta(delta)
	_root.queue_redraw()


func kulje(delta: float) -> void:
	var n := maxi(1, roundi(delta / ASKEL))
	for k in n:
		_askella(delta / n)


func _askella(dt: float) -> void:
	_t += dt
	_aika += dt
	if bot:
		_botti(dt)
	match _vaihe:
		"alku":
			if _t > 0.9:
				_vaiheeseen("hylly")
		"hylly":
			_tilasto.aika += dt
			_kurota(dt)
			if _vaihe == "hylly" and _kadet._l < 0 and _kadet._r < 0:
				_voimat = minf(1.0, _voimat + dt * 0.45)
		"seina":
			_tilasto.aika += dt
			_roikkuu(dt)
		"mantteli":
			if _t > MANTTELI_S:
				_hylly += 1
				_x = clampf(_x, -0.9, 0.9)
				if _hylly >= Seina.JAKSOJA:
					_tulos = true
					_vaiheeseen("huippu")
					_huipulla()
				else:
					_vaiheeseen("hylly")
					_sano("Hylly. Voimat palautuvat.", 2.0)
					_huuda("hylly")
		"putoaa":
			if _t > PUTOUS_S:
				_vaiheeseen("hylly")


func _vaiheeseen(v: String) -> void:
	_vaihe = v
	_t = 0.0
	_bot_t = 0.0
	if v == "hylly" or v == "huippu":
		_kadet = {"_l": -1, "_r": -1}
		_kurotus = {}
		_ravistaa = false


func _kurota(dt: float) -> void:
	if _kurotus.is_empty():
		return
	_kurotus.t += dt
	if _kurotus.t < KUROTUS_S or (_kurotus.painettu and _kurotus.t < KUROTUS_S + VARA):
		return
	var lr: String = _kurotus.lr
	var i: int = _kurotus.i
	var luja: bool = _kurotus.luja
	_kurotus = {}
	var o := _otteet[i]
	_kadet[lr] = i
	_luja[lr] = luja or o.laji == Seina.REUNA
	_ika[lr] = 0.0
	_voimat -= KULU_SIIRTO * (1.0 if _luja[lr] else HEIKKO_K)
	_merkki = "LUJA" if _luja[lr] else "HEIKKO"
	_merkki_t = 0.8
	_merkki_p = o.p
	if _luja[lr]:
		_tilasto.lujat += 1
	_aani("askel_sora", -8.0 if _luja[lr] else -13.0, 1.5)
	if not nopea:
		Roiskeet.polly3d(self, o.p + Vector3(0, -0.02, 0.05), Color(0.95, 0.94, 0.9, 0.6) if _luja[lr] else Color(0.55, 0.5, 0.45, 0.8), 9, 0.7, 0.02)
	if o.laji == Seina.IRTO:
		_huuda("irto", 1.0, true)
		_aani("askel_sora", -4.0, 0.8)
	elif _luja[lr]:
		_huuda("luja", 0.22)
	else:
		_huuda("heikko", 0.6)
	if o.laji == Seina.REUNA:
		_x = clampf(_keski().x, -1.0, 1.0)
		_vaiheeseen("mantteli")
		_aani("grunt", -8.0)
		return
	if _vaihe == "hylly" and _kadet._l >= 0 and _kadet._r >= 0:
		_vaihe = "seina"
		_t = 0.0
		if _hylly == 1:
			_huuda("puoliväli", 0.7)


func _roikkuu(dt: float) -> void:
	_kurota(dt)
	if _vaihe != "seina":
		return
	var vapaa := _vapaa_ravistus() if _ravistaa else ""
	if vapaa == "":
		_ravistaa = false
	var kiinni := 0
	for lr: String in ["_l", "_r"]:
		var i: int = _kadet[lr]
		if i < 0 or (not _kurotus.is_empty() and _kurotus.lr == lr):
			continue
		kiinni += 1
		var o := _otteet[i]
		if lr == vapaa:
			_ika[lr] = 0.0
			continue
		_voimat -= dt * KULU_KASI[o.laji] * (1.0 if _luja[lr] else HEIKKO_K) * (1.0 + 0.6 * drunk)
		_ika[lr] += dt
		if o.laji == Seina.IRTO and _ika[lr] > IRTO_S:
			_murru(i, lr)
			return
		if not _luja[lr] and _ika[lr] > LIPSU_S[o.laji] * (1.0 - 0.4 * drunk):
			_tilasto.lipsut += 1
			_irti(lr, "Käsi lipesi!")
			return
	if vapaa != "":
		_voimat = minf(maxf(_voimat, RAVISTUS_MAX), _voimat + dt * RAVISTUS)
		_tilasto.ravistus += dt
	elif kiinni < 2 and _kurotus.is_empty():
		_voimat -= dt * 0.13
	if _voimat < 0.35:
		_neuvo_t -= dt
		if _neuvo_t <= 0.0:
			_neuvo_t = 9.0
			_huuda("voimat", 1.0, true)
	if _voimat <= 0.0:
		_putoa("Voimat loppuivat!")


func _murru(i: int, lr: String) -> void:
	_otteet[i].poissa = true
	_tilasto.irronneet += 1
	_seina.nayta_kivi(i, false)
	_aani("isku", -5.0, 0.7)
	_aani("askel_sora", -2.0, 0.7)
	if not nopea:
		var o := _otteet[i]
		var n := MeshInstance3D.new()
		n.mesh = o.kivi.mesh
		n.material_override = o.kivi.material_override
		n.position = o.p
		add_child(n)
		_palat.append({"n": n, "v": Vector3(_rng.randf_range(-0.4, 0.4), 0.2, 1.3), "w": Vector3(3, 1, 4)})
		Roiskeet.polly3d(self, o.p + Vector3(0, -0.05, 0.08), Color(0.6, 0.42, 0.33, 0.9), 26, 1.3, 0.035)
	_irti(lr, "Kivi irtosi!")


## Käsi irtoaa: toisen varaan, tai köyteen, jos toista ei ole.
func _irti(lr: String, syy: String) -> void:
	var muu := "_r" if lr == "_l" else "_l"
	if _vaihe == "hylly":
		_kadet[lr] = -1
		return
	var pitaa: bool = _kadet[muu] >= 0 and (_kurotus.is_empty() or _kurotus.lr != muu)
	if not pitaa:
		_putoa(syy)
		return
	_kadet[lr] = -1
	_voimat -= 0.08
	_sano(syy + " Hae uusi ote!", 1.8)
	_aani("grunt", -5.0, 1.1)
	_huuda("yksikasi", 1.0, true)


func _putoa(syy: String) -> void:
	_putoamisia += 1
	_putous = {"alku": _juuri, "x": clampf(_juuri.x, -0.9, 0.9)}
	_x = _putous.x
	_vaiheeseen("putoaa")
	_kadet = {"_l": -1, "_r": -1}
	_kurotus = {}
	_ravistaa = false
	_voimat = 0.55
	_sano("%s Köysi pitää." % syy, 2.4)
	_aani("groan", -4.0, 1.1)
	_aani("whoosh", -6.0)
	_huuda("putosi", 1.0, true)


func _huipulla() -> void:
	if nopea:
		return
	_sano("", 0.0)
	_huuda("huippu", 1.0, true)
	Sfx.palaute("onnistuminen")
	_aani("korppi", -8.0)
	Riemu.juhli(self, [_me], Riemu.HUIPPU if _putoamisia == 0 else Riemu.HYVA, 3.4, false)


# --- Reitti ja botti ------------------------------------------------------------------------------------------------

## Seuraava ote: lyhin reitti hyllyn reunaan leveyshaulla käsien tiloista. valta_irto: irtokivet jätetään pois.
func reitti(valta_irto := true) -> int:
	var alku := [int(_kadet._l), int(_kadet._r)]
	var tallessa := _kadet.duplicate()
	var vaihe0 := _vaihe
	var jono := [[alku, -1]]
	var nahty := {str(alku): true}
	var tulos := -1
	while not jono.is_empty() and tulos < 0:
		var s: Array = jono.pop_front()
		_kadet = {"_l": s[0][0], "_r": s[0][1]}
		_vaihe = "seina" if s[0][0] >= 0 and s[0][1] >= 0 else vaihe0
		for i in _otteet.size():
			var o := _otteet[i]
			if int(o.jakso) != _hylly or (valta_irto and o.laji == Seina.IRTO):
				continue
			var lr := kasi(i)
			if lr == "":
				continue
			var eka: int = i if int(s[1]) < 0 else int(s[1])
			if o.laji == Seina.REUNA:
				tulos = eka
				break
			var uusi: Array = (s[0] as Array).duplicate()
			uusi[0 if lr == "_l" else 1] = i
			if not nahty.has(str(uusi)):
				nahty[str(uusi)] = true
				jono.append([uusi, eka])
	_kadet = tallessa
	_vaihe = vaihe0
	return tulos


func _botti(dt: float) -> void:
	if not _vaihe in ["hylly", "seina"]:
		return
	_bot_t += dt
	if not _kurotus.is_empty():
		if _kurotus.painettu and _kurotus.t >= float(_kurotus.get("paasto", KUROTUS_S)):
			paasta()
		return
	if _vaihe == "hylly" and _kadet._l < 0 and _kadet._r < 0 and (_voimat < 0.97 or _bot_t < 0.7):
		return
	# Vähissä voimissa ravistellaan, jos se on mahdollista.
	if _vaihe == "seina" and _voi_ravistaa() and (_voimat < 0.4 or (_ravistaa and _voimat < 0.7)):
		_ravistaa = true
		_bot_t = 0.0
		return
	_ravistaa = false
	if _bot_t < _bot_mieti:
		return
	var i := reitti()
	if i < 0:
		i = reitti(false)
	if i < 0:
		return
	paina(i)
	_osoitettu = i
	if not _kurotus.is_empty():
		_kurotus.paasto = KUROTUS_S + (_rng.randf_range(-0.03, 0.06) if _rng.randf() < taito else -0.25)
	_bot_t = 0.0
	_bot_mieti = _rng.randf_range(0.6, 1.5)


## n nousua ilman kuvaa: tulos tasapainotestille.
static func simuloi(seina: Node3D, n: int, siemen: int, osuus: float, humala := 0.0) -> Dictionary:
	var skripti: GDScript = load("res://scripts/rotko_game.gd")
	var out := {"ylos": 0, "putoamisia": 0, "aika": 0.0, "siirrot": 0, "lipsut": 0, "ravistus": 0.0, "ehjana": 0}
	for k in n:
		var g: Node3D = skripti.new()
		g.nopea = true
		g.bot = true
		g.taito = osuus
		g.drunk = humala
		seina.add_child(g)
		g._rng.seed = siemen + k
		var t := 0.0
		while t < 400.0 and g._vaihe != "huippu":
			g._askella(ASKEL)
			t += ASKEL
		out.ylos += 1 if g._vaihe == "huippu" else 0
		out.ehjana += 1 if g._vaihe == "huippu" and g._putoamisia == 0 else 0
		out.putoamisia += g._putoamisia
		out.aika += t
		out.siirrot += g._tilasto.siirrot
		out.lipsut += g._tilasto.lipsut
		out.ravistus += g._tilasto.ravistus
		g.free()
	return out


# --- Näkymä ---------------------------------------------------------------------------------------------------------

func _hylly_paikka() -> Vector3:
	if _hylly == 0:
		return Vector3(_x, 0.0, VARTALO_Z)
	return Vector3(_x, _hylly * Seina.JAKSO, Seina.taso(_hylly - 1) - 0.31)


## Hahmon juuri seinällä käsien otteista.
func _seinalla() -> Vector3:
	var ys := []
	var xs := []
	for lr: String in ["_l", "_r"]:
		var i: int = _kadet[lr]
		if not _kurotus.is_empty() and _kurotus.lr == lr:
			i = _kurotus.i if _kurotus.t > KUROTUS_S * 0.25 else i
		if i >= 0:
			ys.append(_otteet[i].p.y)
			xs.append(_otteet[i].p.x + (0.0 if xs.size() > 0 else 0.0))
	var k := mini(_hylly, Seina.JAKSOJA - 1)
	if ys.is_empty():
		return _hylly_paikka()
	var y: float = ys.max() - ROIKKU
	var x: float = (float(xs.max()) + float(xs.min())) / 2.0
	if ys.size() == 1:
		y -= 0.06
		x += -0.14 if _kadet._r >= 0 else 0.14
		x += 0.05 * sin(_aika * 2.6)
	return Vector3(x, maxf(y, _hylly * Seina.JAKSO), Seina.taso(k) + VARTALO_Z)


func _nayta(delta: float) -> void:
	if nopea:
		return
	var tahti := 1.0 - exp(-delta * 8.0)
	match _vaihe:
		"alku", "hylly":
			var koh := _hylly_paikka()
			if _kadet._l >= 0 or _kadet._r >= 0:
				koh = _seinalla()
				koh.y = _hylly * Seina.JAKSO
				koh.z = _hylly_paikka().z
			_juuri = _juuri.lerp(koh, tahti)
		"seina":
			_juuri = _juuri.lerp(_seinalla(), tahti)
		"mantteli":
			_juuri = _mantteli_juuri(delta)
		"putoaa":
			_juuri = _putous_juuri()
		"huippu":
			_juuri = _juuri.lerp(Vector3(_x, Seina.HUIPPU, Seina.taso(2) - 0.5), tahti)
	_me.position = _juuri + Vector3(0, 0.008 * sin(_aika * 1.9) if _vaihe == "seina" else 0.0, 0)
	var kaannos := -2.3 if _vaihe == "huippu" and _t > 0.25 else 0.0
	_yaw = lerp_angle(_yaw, kaannos, 1.0 - exp(-delta * 5.0))
	_me.rotation.y = _yaw
	_raajat(delta)
	_paivita_koysi()
	_kivet(delta)
	_kamera(delta)
	var ohje := "[Hiiri] paina otetta, päästä renkaan osuessa   %s ravista kättä   %s lopeta" % [Settings.cap("jump"), Settings.cap("mount")]
	if _nappain:
		ohje = "[%s|%s,%s,%s] valitse ote   %s paina ja päästä renkaan osuessa   %s ravista kättä   %s lopeta" % [Settings.action_key("forward"), Settings.action_key("left"),
			Settings.action_key("back"), Settings.action_key("right"), Settings.cap("interact"), Settings.cap("jump"), Settings.cap("mount")]
	if _vaihe == "huippu":
		ohje = "%s valmis" % Settings.cap("interact")
	_keys.set_text(ohje)
	if not _nappain and not testi and not bot and _kurotus.is_empty():
		_osoitettu = _lahin(_hiiri)


## Punnerrus hyllylle: ensin ylös reunan yli käsien varassa, sitten sisään ja seisomaan.
func _mantteli_juuri(delta: float) -> Vector3:
	var y1 := (_hylly + 1) * Seina.JAKSO
	var u := clampf(_t / MANTTELI_S, 0.0, 1.0)
	var ylos := smoothstep(0.0, 0.62, u)
	var sisaan := smoothstep(0.5, 0.95, u)
	var z0 := Seina.taso(_hylly) + VARTALO_Z
	var z1 := Seina.taso(_hylly) - (0.31 if _hylly < Seina.JAKSOJA - 1 else 0.5)
	var y := lerpf(y1 - ROIKKU, y1 - 0.42, ylos)
	y = lerpf(y, y1, smoothstep(0.55, 1.0, u))
	var koh := Vector3(lerpf(_juuri.x, _x, 1.0 - exp(-delta * 6.0)), y, lerpf(z0 - 0.06 * ylos, z1, sisaan))
	return _juuri.lerp(koh, 1.0 - exp(-delta * 16.0))


## Putoaminen köyteen: lyhyt pudotus, köyden jousto ja lasku hyllylle.
func _putous_juuri() -> Vector3:
	var a: Vector3 = _putous.alku
	var loppu := _hylly_paikka()
	var ulos := Seina.taso(mini(_hylly, 2)) + 0.62
	var pudotus := minf(1.0, maxf(0.0, a.y - loppu.y - 0.05))
	if _t < 0.42:
		var u := _t / 0.42
		return Vector3(a.x, a.y - pudotus * u * u, lerpf(a.z, ulos, sin(u * PI / 2.0)))
	var v := clampf((_t - 0.42) / (PUTOUS_S - 0.62), 0.0, 1.0)
	var jousto := 0.13 * exp(-(_t - 0.42) * 4.0) * sin((_t - 0.42) * 14.0) * minf(1.0, pudotus * 2.0)
	var y := lerpf(a.y - pudotus, loppu.y, v * v * (3.0 - 2.0 * v)) + jousto
	var z := lerpf(ulos, loppu.z, smoothstep(0.75, 1.0, v))
	if _hylly > 0:  # hyllyn reunan yli vasta sen yläpuolella
		y = maxf(y, loppu.y)
	return Vector3(lerpf(a.x, loppu.x, v) + 0.07 * sin(_t * 4.0) * (1.0 - v), y, z)


func _raajat(delta: float) -> void:
	var inv: Transform3D = _me.transform.affine_inverse()
	var seinalla := _vaihe in ["seina", "mantteli"]
	_me.play("Jump" if _vaihe == "putoaa" and _t < 0.5 else "Idle", 0.18)
	var vapaa := _vapaa_ravistus() if _ravistaa else ""
	# Katse seuraavaan otteeseen tai ylös.
	var kohde := 0.0
	if _vaihe in ["hylly", "seina"]:
		kohde = 0.32
		if _osoitettu >= 0:
			kohde = clampf((_otteet[_osoitettu].p.y - _juuri.y - 1.6) * 0.9, -0.1, 0.5)
	_katse = lerpf(_katse, kohde, 1.0 - exp(-delta * 6.0))
	_me.set_override("Head", Vector3.RIGHT, _katse)
	for lr: String in ["_l", "_r"]:
		_kasivarsi(lr, delta, inv, vapaa)
		if seinalla:
			_saari(lr, delta, inv)
		else:
			_me.clear_ik_chain("leg" + lr)
			_jalka[lr] = Vector3.INF


func _kasivarsi(lr: String, delta: float, inv: Transform3D, vapaa: String) -> void:
	var s := 1.0 if lr == "_r" else -1.0
	var i: int = _kadet[lr]
	var kohti := Vector3.INF
	var kurottaa: bool = not _kurotus.is_empty() and _kurotus.lr == lr
	if kurottaa:
		var u: float = smoothstep(0.0, 1.0, clampf(_kurotus.t / KUROTUS_S, 0.0, 1.0))
		var a: Vector3 = _kurotus.mista
		var b := _ranne_otteessa(_kurotus.i)
		kohti = a.lerp(b, u) + Vector3(0, 0, 0.13 * sin(u * PI))
		_ranne[lr] = kohti
	elif lr == vapaa:
		kohti = _juuri + Vector3(s * 0.36 + 0.03 * sin(_aika * 23.0), 0.88 + 0.03 * sin(_aika * 27.0), 0.12)
		_ranne[lr] = (_ranne[lr] as Vector3).lerp(kohti, 1.0 - exp(-delta * 10.0))
	elif i >= 0:
		kohti = _ranne_otteessa(i)
		var v := (1.0 - _voimat) * 0.006
		kohti += Vector3(sin(_aika * 37.0 + s), cos(_aika * 41.0), 0) * v
		if not _luja[lr]:
			kohti.y -= 0.03 * clampf(_ika[lr] / LIPSU_S[_otteet[i].laji], 0.0, 1.0)
		_ranne[lr] = (_ranne[lr] as Vector3).lerp(kohti, 1.0 - exp(-delta * 18.0))
	if _vaihe == "mantteli":
		# Kädet hyllyn reunalla, kunnes vartalo on niiden päällä.
		var u := _t / MANTTELI_S
		if u > 0.72:
			_me.clear_ik_chain("arm" + lr)
			return
		var r := Vector3(_x + s * 0.27, (_hylly + 1) * Seina.JAKSO - 0.03, Seina.taso(_hylly) + 0.02)
		r = r.lerp(Vector3(_x + s * 0.3, (_hylly + 1) * Seina.JAKSO + 0.045, Seina.taso(_hylly) - 0.12), smoothstep(0.3, 0.5, u))
		_ranne[lr] = (_ranne[lr] as Vector3).lerp(r, 1.0 - exp(-delta * 14.0))
		kohti = _ranne[lr]
		_me.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * _ranne[lr], inv * (_juuri + Vector3(s * 0.9, 1.0, 0.35)))
		var alas := smoothstep(0.3, 0.5, u)
		_me.set_ik_orient("arm" + lr, Pose.palm_basis(_me, lr, Vector3(-s * 0.15, 1.0 - alas, -0.35 - alas).normalized(), Vector3(0, -0.2 - alas, -1.0 + alas).normalized()), 1.0)
		return
	if kohti == Vector3.INF:
		_me.clear_ik_chain("arm" + lr)
		_ranne[lr] = _me.transform * (_me.bone_position("hand" + lr) as Vector3)
		return
	_me.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * _ranne[lr], inv * (_juuri + Vector3(s * 0.8, 0.95, 0.3)))
	if lr != vapaa:
		_me.set_ik_orient("arm" + lr, Pose.palm_basis(_me, lr, Vector3(-s * 0.1, 1.0, -0.35), Vector3(0, -0.2, -1)), 1.0)


## Ranteen paikka: sormet otteen yläreunan yli, kämmen sen etupintaa vasten.
func _ranne_otteessa(i: int) -> Vector3:
	var o := _otteet[i]
	return (o.p as Vector3) + Vector3(0, [-0.085, -0.07, -0.085, -0.075][o.laji], [0.055, 0.055, 0.055, 0.05][o.laji])


## Jalka hakee tukea seinästä: se pysyy paikallaan, kunnes vartalo on noussut, ja astuu sitten uuteen kohtaan.
func _saari(lr: String, delta: float, inv: Transform3D) -> void:
	var s := 1.0 if lr == "_r" else -1.0
	var k := mini(_hylly, Seina.JAKSOJA - 1)
	var ylh := 0.0
	if _kadet._l >= 0 and _kadet._r >= 0:  # vastakkainen jalka ylempänä kuin käsi
		ylh = 0.14 * s * signf(_otteet[_kadet._l].p.y - _otteet[_kadet._r].p.y)
	var ihanne := Vector3(_juuri.x + s * 0.17, _juuri.y + 0.24 + ylh, 0)
	if _vaihe == "mantteli":
		var u := _t / MANTTELI_S
		var raja := 0.42 if lr == "_r" else 0.62
		if u > raja:
			# Jalka reunan yli hyllylle.
			var v := smoothstep(raja, raja + 0.25, u)
			var y1 := (_hylly + 1) * Seina.JAKSO
			var z1 := Seina.taso(_hylly) - (0.27 if _hylly < Seina.JAKSOJA - 1 else 0.46)
			var a: Vector3 = _jalka[lr]
			var b := Vector3(_x + s * 0.12, y1 + 0.085, z1)
			var p := a.lerp(b, v) + Vector3(0, 0.3 * sin(v * PI), 0.16 * sin(v * PI))
			_aseta_jalka(lr, p, inv, 0.0)
			return
	if (_jalka[lr] as Vector3) == Vector3.INF:
		_jalka[lr] = _me.transform * (_me.bone_position("foot" + lr) as Vector3)
		_jalka_a[lr] = _jalka[lr]
		_jalka_u[lr] = 1.0
	var muu := "_r" if lr == "_l" else "_l"
	if _jalka_u[lr] >= 1.0:
		var ero := Vector2(ihanne.x - _jalka[lr].x, ihanne.y - _jalka[lr].y)
		if (ero.y > 0.24 or ero.y < -0.2 or absf(ero.x) > 0.2) and _jalka_u[muu] >= 1.0:
			_jalka_a[lr] = _jalka[lr]
			_jalka_u[lr] = 0.0
			_aani("askel_sora", -22.0, 1.2)
		elif ero.length() > 0.62:
			_jalka_a[lr] = _jalka[lr]
			_jalka_u[lr] = 0.0
	var tuki := ihanne + Vector3(0, 0.1, 0)
	if ihanne.y < _hylly * Seina.JAKSO + 0.12:  # aivan alhaalla jalka on vielä hyllyllä
		tuki.y = _hylly * Seina.JAKSO + 0.085
		tuki.z = Seina.taso(k) + VARTALO_Z - 0.06
	else:
		tuki.z = _varvas_z(tuki.x, tuki.y) + NILKKA_Z
	if _jalka_u[lr] < 1.0:
		_jalka_u[lr] = minf(1.0, _jalka_u[lr] + delta / 0.2)
		var v: float = smoothstep(0.0, 1.0, _jalka_u[lr])
		_jalka[lr] = (_jalka_a[lr] as Vector3).lerp(tuki, v) + Vector3(0, 0.03, 0.09) * sin(v * PI)
	_aseta_jalka(lr, _jalka[lr], inv, 0.22)


## Seinän pinta varpaiden kohdalla (uloin kohta jalkaterän leveydeltä).
func _varvas_z(x: float, y: float) -> float:
	var z := -INF
	for d: Vector2 in [Vector2.ZERO, Vector2(0.05, 0), Vector2(-0.05, 0), Vector2(0, -0.06), Vector2(0, 0.05)]:
		z = maxf(z, _seina.pinta_z(x + d.x, y + d.y))
	return z


func _aseta_jalka(lr: String, p: Vector3, inv: Transform3D, nosto: float) -> void:
	var s := 1.0 if lr == "_r" else -1.0
	_me.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, inv * p, inv * Vector3(p.x + s * 0.42, p.y + 0.6, p.z - 0.05))
	_me.set_ik_orient("leg" + lr, Basis(Vector3.UP, -s * 0.22) * Basis(Vector3.RIGHT, nosto) * Contact.foot_basis(_me, lr, true), 1.0)


# --- Köysi, valjaat ja kivet ----------------------------------------------------------------------------------------

func _tee_koysi() -> void:
	for lista: Array in [_koysi, _opas_koysi]:
		for k in 14:
			var mi := B.mesh(self, B.cyl(0.0075, 0.0075, 1.0, 6), Vector3.ZERO, KOYSI if lista == _koysi else KOYSI.darkened(0.12))
			lista.append(mi)


func _valjaat() -> void:
	# Kiipeilyvaljaat hupparin päällä: vyö, reisilenkit ja sulkurengas, josta köysi lähtee.
	var oranssi := Color(0.88, 0.42, 0.1)
	for k in 3:
		var mi := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.86
		tm.outer_radius = 1.0
		tm.rings = 32
		tm.ring_segments = 8
		mi.mesh = tm
		mi.material_override = B.mat(oranssi if k == 0 else Color(0.16, 0.16, 0.18))
		mi.name = "Valjaat%d" % k
		mi.set_meta("pehmea", true)  # hihna painuu vaatteeseen
		mi.scale = Vector3(VYO.x, 0.42, VYO.y) if k == 0 else Vector3(0.126, 0.3, 0.12)
		var alle := Node3D.new()
		alle.add_child(mi)
		if k == 0:
			_me.attach("pelvis", alle, Vector3(0, 0.075, VYO.z))
		else:
			mi.rotation_degrees = Vector3(0, 0, 12.0 if k == 1 else -12.0)
			_me.attach("thigh_r" if k == 1 else "thigh_l", alle, Vector3(0.018 if k == 1 else -0.018, -0.12, -0.015))


func _jana(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.002:
		mi.visible = false
		return
	mi.visible = true
	var y := d / l
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, y * l, x.cross(y)), (a + b) / 2.0)


func _lanka(lista: Array[MeshInstance3D], a: Vector3, b: Vector3, roikuu: float) -> void:
	var n := lista.size()
	var ed := a
	for k in n:
		var u := float(k + 1) / n
		var p := a.lerp(b, u) + Vector3(0, -roikuu * 4.0 * u * (1.0 - u), 0)
		_jana(lista[k], ed, p)
		ed = p


## Kireä köysi vyöltä ankkuriin: se taittuu hyllyjen reunojen yli eikä mene kallion läpi.
func _kireana(a: Vector3) -> void:
	var pts := [a]
	for k in Seina.JAKSOJA - 1:
		var y := (k + 1) * Seina.JAKSO
		var ed: Vector3 = pts[-1]
		if ed.y > y - 0.05:
			continue
		var p := ed.lerp(Seina.RENGAS, (y - ed.y) / (Seina.RENGAS.y - ed.y))
		if p.z < Seina.taso(k) + 0.02:
			pts.append(Vector3(p.x, y, Seina.taso(k) + 0.02))
	pts.append(Seina.RENGAS)
	for i in _koysi.size():
		if i < pts.size() - 1:
			_jana(_koysi[i], pts[i], pts[i + 1])
		else:
			_koysi[i].visible = false


func _paivita_koysi() -> void:
	var vyo := _me.transform * Vector3(0, 0.99, -0.16)
	if _vaihe == "huippu" or (_vaihe == "mantteli" and _hylly == Seina.JAKSOJA - 1 and _t > 0.5):
		_lanka(_koysi, vyo, Seina.RENGAS + Vector3(0, 0.22, 0.02), 0.06)
	else:
		_kireana(vyo)
	var kadet: Vector3 = to_local(_rt.opas_kadet())
	_lanka(_opas_koysi, kadet, Seina.RENGAS + Vector3(0.03, 0, 0.02), 0.12)


func _kivet(delta: float) -> void:
	for p: Dictionary in _palat.duplicate():
		var n: MeshInstance3D = p.n
		p.v.y -= 9.8 * delta
		n.position += p.v * delta
		n.rotation += (p.w as Vector3) * delta
		if n.position.y < 0.1 and p.v.y < 0.0:
			if p.v.y < -2.0:
				_aani("isku", -8.0, 0.6)
				Roiskeet.polly3d(self, Vector3(n.position.x, 0.06, n.position.z), Color(0.6, 0.55, 0.48, 0.8), 16, 1.2, 0.04)
			p.v = Vector3(p.v.x * 0.4, -p.v.y * 0.22, p.v.z * 0.4)
			p.w *= 0.4
			n.position.y = 0.1
			if absf(p.v.y) < 0.4:
				_palat.erase(p)


# --- Kamera ---------------------------------------------------------------------------------------------------------

## Kiipeäjä kuvan keskellä vähän alempana, seuraavat otteet yllä; oikealla näkyy rotkon perä ja lampi. Huipulla kamera
## kiertää hahmon taakse ja maisema aukeaa.
func _kamera(delta: float) -> void:
	var y := _juuri.y + 1.62
	if _vaihe == "putoaa":
		y = maxf(y, _hylly * Seina.JAKSO + 1.62)
	_cam_y = lerpf(_cam_y, y, 1.0 - exp(-delta * 3.2))
	var k := clampf(_cam_y / Seina.JAKSO - 0.45, 0.0, 2.0)
	var z0 := -Seina.HYLLY_SYV * k
	var a := Vector3(-2.05 + 0.06 * sin(_aika * 0.35), _cam_y + 0.35, z0 + 4.75)
	var b := Vector3(0.28, _cam_y + 0.12, z0)
	var fov := 41.0
	if _vaihe == "huippu":
		_huippu_u = minf(1.0, _huippu_u + delta / 3.0)
		var u := _huippu_u * _huippu_u * (3.0 - 2.0 * _huippu_u)
		var kaari := Vector3(-3.4, Seina.HUIPPU + 2.5, 1.6)
		var a2 := Vector3(_x - 2.5, Seina.HUIPPU + 2.15, Seina.taso(2) + 0.35)
		a = a.lerp(kaari, u).lerp(kaari.lerp(a2, u), u)
		b = b.lerp(Vector3(_x + 4.4, Seina.HUIPPU - 0.75, Seina.taso(2) + 1.3), u)
		fov = lerpf(fov, 54.0, u)
	_cam.fov = fov
	_cam.look_at_from_position(to_global(a), to_global(b), Vector3.UP)
	if drunk > 0.02 and _vaihe != "huippu":
		_cam.rotate_object_local(Vector3.FORWARD, 0.035 * drunk * sin(_aika * 0.9))


# --- Piirto ---------------------------------------------------------------------------------------------------------

func _piirra() -> void:
	var c := _root
	var w := c.size.x
	var f := ThemeDB.fallback_font
	if _vaihe in ["hylly", "seina"]:
		_piirra_otteet(c)
	# Voimat ja korkeus.
	var esteet: Array[Rect2] = []
	if _vaihe != "huippu":
		var r := Rect2(w - 316, 16, 292, 62)
		MG.sign(c, r, "", KIVI, KERMA, 18, KULTA)
		c.draw_string(f, r.position + Vector2(16, 25), "VOIMAT", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, KERMA)
		c.draw_string(f, r.position + Vector2(0, 25), "%.1f / %.1f m" % [maxf(0.0, _juuri.y), Seina.HUIPPU], HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 17, Color(KERMA, 0.8))
		var p := Rect2(r.position + Vector2(16, 35), Vector2(r.size.x - 32, 14))
		MG.box(c, p.grow(2), Color(0.05, 0.05, 0.05), 5)
		var vari := Color(0.45, 0.78, 0.36) if _voimat > 0.4 else (Color(0.95, 0.72, 0.25) if _voimat > 0.2 else Color(0.92, 0.32, 0.22))
		if _voimat > 0.01:
			MG.box(c, Rect2(p.position, Vector2(p.size.x * clampf(_voimat, 0.0, 1.0), p.size.y)), vari.lightened(0.25) if _ravistaa else vari, 4)
		if _putoamisia > 0:
			MG.sign(c, Rect2(24, 16, 210, 40), "PUTOAMISIA %d" % _putoamisia, KIVI, KERMA, 19, KULTA)
	if _viesti_t > 0.0:
		var l := f.get_string_size(_viesti, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 56.0
		var r := Rect2(w / 2.0 - l / 2.0, 18, l, 46)
		if r.end.x > w - 330:
			r.position.x = w - 336 - l
		esteet.append(r)
		MG.sign(c, r, _viesti, KERMA, KIVI, 23, KULTA)
	if _vaihe == "huippu" and _t > 1.6:
		var r := Rect2(w / 2.0 - 250, 26, 500, 104)
		esteet.append(r)
		MG.sign(c, r, "YLHÄÄLLÄ!\n" + ("Ei yhtään putoamista" if _putoamisia == 0 else "Putoamisia %d" % _putoamisia), KIVI, Color(1, 0.93, 0.6), 34, KULTA)
	if _merkki_t > 0.0 and _vaihe != "huippu":
		var at := _ruutu(_merkki_p) + Vector2(-60, -34 - 26 * (0.8 - _merkki_t))
		var a := clampf(_merkki_t * 3.0, 0.0, 1.0)
		c.draw_string_outline(f, at, _merkki, HORIZONTAL_ALIGNMENT_CENTER, 120, 20, 7, Color(0.06, 0.05, 0.04, 0.85 * a))
		c.draw_string(f, at, _merkki, HORIZONTAL_ALIGNMENT_CENTER, 120, 20, Color(Color(0.65, 0.95, 0.5) if _merkki == "LUJA" else Color(1.0, 0.72, 0.4), a))
	var hahmo := Huutelu.este(_cam, [to_global(_juuri), to_global(_juuri + Vector3(0, 2.0, 0))], 60.0, c.size)
	esteet.append(hahmo)
	var opas: Vector3 = to_local(_rt.opas_suu())
	if _ruutu(opas).y < c.size.y:
		esteet.append(Huutelu.este(_cam, [to_global(opas + Vector3(0, 0.25, 0)), to_global(opas - Vector3(0, 1.0, 0))], 45.0, c.size))
	elif _vaihe != "huippu":  # retkeilijä jäi alas vasemmalle: huuto kuuluu sieltä, ei kiipeäjän oikealta puolelta
		esteet.append(Rect2(hahmo.position.x, 0, c.size.x - hahmo.position.x, c.size.y))
	for i: int in ulottuvat():
		esteet.append(Rect2(_ruutu(_otteet[i].p) - Vector2(40, 40), Vector2(80, 80)))
	if not _kurotus.is_empty():
		esteet.append(Rect2(_ruutu(_otteet[_kurotus.i].p) - Vector2(80, 80), Vector2(160, 160)))
	var nokka := Callable()
	if _vaihe != "huippu" and _ruutu(opas).y >= c.size.y - 70.0:
		nokka = func(_k: Vector2) -> Vector2: return Vector2(_ruutu(opas).x, c.size.y - 60.0)  # suoraan alas, ei kiipeäjään päin
	_huutelu.piirra(c, _cam, esteet, _vaihe, nokka)


func _piirra_otteet(c: Control) -> void:
	for i: int in ulottuvat():
		var o := _otteet[i]
		var p := _ruutu((o.p as Vector3) + Vector3(0, -0.06, 0))
		var vari: Color = [Color(1.0, 0.96, 0.72), Color(1.0, 0.86, 0.5), Color(1.0, 0.45, 0.3), Color(0.7, 0.95, 0.6)][o.laji]
		var valittu := i == _osoitettu
		c.draw_arc(p, 25.0 if valittu else 21.0, 0.0, TAU, 40, Color(0.05, 0.04, 0.03, 0.55), 6.0 if valittu else 4.0, true)
		c.draw_arc(p, 25.0 if valittu else 21.0, 0.0, TAU, 40, Color(vari, 1.0 if valittu else 0.7), 3.5 if valittu else 2.0, true)
	if _kurotus.is_empty():
		# Heikko tai irtoava ote: kaari hupenee käden ympärillä.
		for lr: String in ["_l", "_r"]:
			var i: int = _kadet[lr]
			if i < 0 or _vaihe != "seina":
				continue
			var laji: int = _otteet[i].laji
			var raja: float = IRTO_S if laji == Seina.IRTO else (0.0 if _luja[lr] else LIPSU_S[laji] * (1.0 - 0.4 * drunk))
			if raja > 0.0:
				var u := clampf(1.0 - _ika[lr] / raja, 0.0, 1.0)
				var p := _ruutu((_otteet[i].p as Vector3) + Vector3(0, -0.06, 0))
				c.draw_arc(p, 31.0, -PI / 2.0, -PI / 2.0 + TAU * u, 40, Color(0.05, 0.04, 0.03, 0.6), 9.0, true)
				c.draw_arc(p, 31.0, -PI / 2.0, -PI / 2.0 + TAU * u, 40, Color(1.0, 0.35 + 0.4 * u, 0.2), 5.0, true)
		return
	# Kurotus: rengas sulkeutuu otteeseen; vihreä kehä on lujan otteen kohta.
	var o := _otteet[_kurotus.i]
	if o.laji == Seina.REUNA:
		return
	var p := _ruutu((o.p as Vector3) + Vector3(0, -0.06, 0))
	if drunk > 0.02:
		p += Vector2(sin(_aika * 7.0), cos(_aika * 5.3)) * 7.0 * drunk
	var u: float = _kurotus.t / KUROTUS_S
	c.draw_arc(p, 25.0, 0.0, TAU, 40, Color(0.05, 0.04, 0.03, 0.5), 11.0, true)
	c.draw_arc(p, 25.0, 0.0, TAU, 40, Color(0.5, 0.9, 0.4, 0.95), 6.0, true)
	var r := maxf(18.0, lerpf(92.0, 25.0, u))
	var vari := Color(1, 1, 1, 0.95) if _kurotus.painettu else Color(1, 1, 1, 0.35)
	c.draw_arc(p, r, 0.0, TAU, 56, Color(0.05, 0.04, 0.03, 0.45 * vari.a), 7.0, true)
	c.draw_arc(p, r, 0.0, TAU, 56, vari, 4.0, true)
