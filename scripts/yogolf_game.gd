extends "res://scripts/golf_game.gd"
## Vaalan yögolf (docs/tarinarunko.md "Laavun porukka", osa B): golf_game.gd:n lyönnit yöllisessä keskustassa. Asfaltilla pallo
## pomppii ja vierii kauas, ja jokainen kolaus herättää kylää: ikkunat, autojen pellit ja täyslyönnit nostavat melua. Kun
## kylä herää, konstaapeli Roivaisen partioauto ajaa ohi: silloin seistään tien laidassa maila kävelykeppinä ja pidetään
## itsensä pystyssä (vatupassi). Horjujalle tulee sakko ja rangaistuslyönti.

const Vehicles := preload("res://scripts/vehicles.gd")
const YoRata := preload("res://scripts/yogolf_rata.gd")
const Ote := preload("res://scripts/ote.gd")

const IKKUNA_Y := Vector2(0.7, 2.7)  # ikkunoiden korkeus maasta (m)
const IKKUNA_V := 7.0  # hitaampi pallo ei riko lasia
const PELTI_V := 4.0
const SAKKO := 60.0
const LASI := 40.0
const PARTIO_V := 6.2  # partioauton vauhti ohi ajaessa (m/s)
const PARTIO_ALKU := 62.0
const PARTIO_LOPPU := 26.0
const SIETO := 0.62  # vatupassin kuplan raja
const EPAILY := 1.15  # s rajan ulkopuolella: auto pysähtyy
const HUUDOT := ["HILJAA SIELLÄ!", "MIKÄ SE OLI?", "MÄÄ SOITAN ROIVAISELLE!", "Kello on YÖ!", "Se oli mummon ikkuna!"]
const YO_JUTUT := {
	"joni": {"avaus": ["Yökenttä. Näin tästä unta. Unessa oli housut.", "Hiljaa ku hiiri. FORE! ...anteeks."],
		"hyva": ["Kato ku se vierii! Asfaltti on maailman paras väylä!", "Kakssataa metriä! Kerranki!"],
		"huono": ["Se oli postilaatikko. Se liikku.", "Tuuli. Yötuuli."], "putti": ["Tekonurmi vie vasempaan."],
		"reika": ["Klonk! Vaalan avoin mestari!"], "muut_hyva": ["%s! Se meni pankin ohi!"], "muut_huono": ["Ei hätää, %s. Se on vaan ikkuna."], "muut_reika": ["Hyvä, %s! Hys!"]},
	"esa": {"avaus": ["Katuvalo häikäsee. Metsässä on parempi pimeä.", "Hiljaa."], "hyva": ["Kissa väisti.", "Meni."],
		"huono": ["Kuulu meijän laavulle asti."], "putti": ["Muovi ei kasva. Se vierii."], "reika": ["Purkissa."],
		"muut_hyva": ["Hyvä. Hiljanen."], "muut_huono": ["Kuuntele. Neljä koiraa heräs.", "Valo syttyi. Toinen kerros."], "muut_reika": ["Hyvin."]},
	"pelaaja": {},
}
const PARTIO_JUTUT := [["Joni", "Me ollaan vaan kävelyllä. Kävelykepit on uudet."], ["Esa", "Kuikka."], ["Joni", "Hengittäkää nenän kautta. Se haistaa."], ["Esa", "Älä kato valoon."]]

var melu := 0.0  # 0 = kylä nukkuu, 1 = Roivainen herätetty
var ikkunoita := 0
var omat_ikkunat := 0
var peltia := 0
var partioita := 0
var kiinni := 0
var sakko := 0.0
var partio_x := 0.0  # vatupassin kupla -1..1
var partio_auto: Node3D
var _px_v := 0.0
var _epaily := 0.0
var _lyonteja := 0
var _hohto: OmniLight3D
var _valaistut: Array = []
var _kepit: Array = []
var _nayta_melu := 0.0
var _partio_alkoi := false


func _ready() -> void:
	tuulta = 1.2
	iso_y = 0.84  # herännyt asukas huutaa osuman yläpuolelta (_asukas)
	super()
	_hohto = OmniLight3D.new()  # fluoripallo: hohtaa vihreänä, joten se löytyy pimeästä
	_hohto.light_color = Color(0.65, 1.0, 0.35)
	_hohto.light_energy = 0.55
	_hohto.omni_range = 1.6
	_pallo.add_child(_hohto)
	for m: Node in _pallo.get_children():
		if m is MeshInstance3D:
			var h := StandardMaterial3D.new()
			h.albedo_color = Color(0.8, 1.0, 0.55)
			h.emission_enabled = true
			h.emission = Color(0.55, 1.0, 0.25)
			h.emission_energy_multiplier = 1.5
			(m as MeshInstance3D).material_override = h


static func pelaaja(p: Dictionary) -> Dictionary:
	var o := p.duplicate(true)
	o["jutut"] = YO_JUTUT.get(p.id, {})
	return o


# --- Vuoro ja kolaukset -----------------------------------------------------------------------------------------------

func _vuoro(p: Dictionary) -> void:
	await super(p)
	if _ohi:
		return
	_lyonteja += 1
	var jaljella := pelaajat.any(func(q: Dictionary) -> bool: return not q.valmis and _etaisyys(q.pallo) > 9.0)
	if jaljella and (melu >= 1.0 or (partioita == 0 and _lyonteja >= 5)):
		await _partio(p)


func _lyonti(p: Dictionary) -> void:
	if _maila != "putti":
		_meteli(0.05 + 0.07 * _voima)
	else:
		_meteli(0.015)
	await super(p)


func _meteli(m: float) -> void:
	melu = clampf(melu + m, 0.0, 1.0)


func _turve(p: Vector3, s: Vector3, k: float) -> void:
	if rata.pinta(p.x, p.z) in ["asfaltti", "tii", "sora"]:  # rauta raapaisee asfalttia: kipinät
		_kipinat(p, (s + Vector3.UP * 0.7).normalized(), 16)
		Sfx.play("kilahdus", -10.0, 1.3)
		return
	super(p, s, k)


func _kipinat(p: Vector3, suunta: Vector3, n: int) -> void:
	_pilvi(p + Vector3.UP * 0.01, n, Color(1.0, 0.75, 0.3), 0.9, suunta, 1.5, 5.0, 30.0, 0.45)
	var c: CPUParticles3D = get_child(get_child_count() - 1)
	c.material_override = B.unshaded(Color(1.0, 0.78, 0.32))


func _tapahtuma(e: Array, p: Dictionary) -> void:
	if e[1] == "maa" and e[4] == "asfaltti":
		_meteli(0.006 * minf(float(e[3]), 10.0))
	if e[1] != "seina":
		super(e, p)
		return
	var q: Vector3 = e[2]
	var gp: Vector3 = rata.to_global(q)
	var v: float = e[3]
	var y: float = q.y - rata.maa(q.x, q.z)
	var auto := String(e[4]).begins_with("YoAuto") if e.size() > 4 else false
	if auto and v > PELTI_V:
		peltia += 1
		_meteli(0.3)
		Sfx.play_at(gp, "vasara_metalli", 2.0, 0.8)
		Sfx.play_at(gp, "horn", -4.0)
		_iso_teksti("KLONG!", 1.2)
		_kipinat(q, Vector3.UP, 12)
		_vilkuta(String(e[4]))
	elif not auto and v > IKKUNA_V and y > IKKUNA_Y.x and y < IKKUNA_Y.y:
		ikkunoita += 1
		omat_ikkunat += 1 if p.get("ihminen", false) else 0
		_meteli(0.45)
		Sfx.play_at(gp, "glass", 3.0)
		_iso_teksti("KLIRR!", 1.4)
		_lasit(q)
		_asukas(q)
	else:
		_meteli(0.1)
		Sfx.play_at(gp, "koputus", 0.0, 0.8)
		_iso_teksti("TUMPS", 0.7)
	if osuma_cb.is_valid():
		osuma_cb.call(e)


func _lasit(q: Vector3) -> void:
	_pilvi(q, 46, Color(0.82, 0.92, 0.98), 2.6, _vaaka(_vuorossa.pallo - q) + Vector3.UP * 0.5, 1.0, 4.2, 48.0, 1.2, B.boxm(Vector3(0.03, 0.024, 0.004)))


## Ikkunaan syttyy valo ja joku huutaa.
func _asukas(q: Vector3) -> void:
	var ulos := _vaaka(_vuorossa.pallo - q)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.45)
	l.light_energy = 2.6
	l.omni_range = 7.0
	add_child(l)
	l.position = q + ulos * 0.7
	_valaistut.append(l)
	var k := B.bubble(self, q + ulos * 0.6 + Vector3.UP * 1.1, Color(1.0, 0.88, 0.7), 2.2)
	k.text = HUUDOT[_rng.randi() % HUUDOT.size()]
	Sfx.speak("muu", k.text)
	Sfx.play_at(rata.to_global(q), "dog", -4.0)
	get_tree().create_timer(4.5, false).timeout.connect(k.queue_free)


func _vilkuta(nimi: String) -> void:
	var a := rata.get_node_or_null(nimi)
	if a == null:
		return
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.1)
	l.omni_range = 5.0
	a.add_child(l)
	l.position = Vector3(0, 1.0, -2.3)
	var tw := create_tween()
	for k in 7:
		tw.tween_property(l, "light_energy", 3.0 if k % 2 == 0 else 0.0, 0.05)
		tw.tween_interval(0.22)
	tw.tween_callback(l.queue_free)


# --- Partioauto -------------------------------------------------------------------------------------------------------

## Kohta tien laidassa pallon luona: [TIEn matka s, puoli, paikka, tien suunta]. Autojen välistä.
func partiopaikka(p: Vector3) -> Dictionary:
	var paras := 0.0
	var d0 := INF
	for k in range(14, 206, 2):
		var t: Array = YoRata.tiella(k)
		var d := Vector2(p.x, p.z).distance_to(t[0])
		var varattu := false
		for a: Array in YoRata.AUTOT:
			varattu = varattu or absf(float(a[2]) - k) < 9.0
		if not varattu and d < d0:
			d0 = d
			paras = k
	var t2: Array = YoRata.tiella(paras)
	var su: Vector2 = t2[1]
	var n := Vector2(-su.y, su.x)
	var q: Vector2 = t2[0] + n * 5.0
	return {"s": paras, "q": Vector3(q.x, rata.maa(q.x, q.y), q.y), "suunta": Vector3(su.x, 0, su.y), "tielle": Vector3(-n.x, 0, -n.y)}


func _partio(viime: Dictionary) -> void:
	partioita += 1
	_vaihe = "partio"
	partio_x = 0.0
	_px_v = 0.0
	_epaily = 0.0
	_partio_alkoi = false
	var pk := partiopaikka(viime.pallo)
	var tielle: Vector3 = pk.tielle
	var tie: Vector3 = pk.suunta
	if _lyo != null:
		_lyo.vapauta()
		_lyo = null
	_pallo.visible = false
	var oma: Dictionary = {}
	var rivi := pelaajat.duplicate()
	rivi.sort_custom(func(a: Dictionary, _b: Dictionary) -> bool: return a.id == "joni")
	for k in rivi.size():
		var p: Dictionary = rivi[k]
		if p.get("ihminen", false):
			oma = p
		var c: Node3D = p.hahmo
		c.visible = true
		c.play("Idle", 0.0)
		var q: Vector3 = pk.q + tie * (1.15 * (k - 1))
		q.y = rata.maa(q.x, q.z)
		c.position = q
		c.rotation = Vector3(0, B.yaw_to(tielle), 0)
		_kepit.append(Ote.hold(c, "_r", Mallit.maila("putti"), Mallit.OTE_R, Vector3.ZERO, {"pysty": 1.0}))
	partio_auto = Node3D.new()
	add_child(partio_auto)
	Vehicles.saab(partio_auto, Color.WHITE, "", true, true)
	Vehicles.kuski(partio_auto, "saab", preload("res://scripts/ratsia.gd").COP)
	for sx: float in [-0.6, 0.6]:
		var v := SpotLight3D.new()
		v.light_color = Color(1.0, 0.93, 0.76)
		v.light_energy = 9.0
		v.spot_range = 34.0
		v.spot_angle = 24.0
		partio_auto.add_child(v)
		v.position = Vector3(sx, 0.62, -2.2)
		v.rotation_degrees = Vector3(-3, 0, 0)
		var lamppu := B.mesh(partio_auto, B.sphere(0.075, 10), Vector3(sx, 0.62, -2.13), Color.WHITE)
		lamppu.material_override = B.unshaded(Color(1.0, 0.96, 0.82))
	# Kamera miesten vieressä tien laidassa: auto lähestyy selän takaa ympyrän suunnasta ja ajaa ohi.
	var kesk: Vector3 = pk.q
	_ck = _kamera_kohta(kesk - tie * 4.3 + tielle * 2.7 + Vector3.UP * 1.45, kesk + tie * 1.6 + tielle * 0.75 + Vector3.UP * 1.0)
	_fov = 52.0
	_leikkaa()
	_iso_teksti("PARTIOAUTO!", 1.4)
	_sano_teksti("Maila kävelykepiksi. Pysy pystyssä, kunnes Roivainen on ohi.", 4.0)
	Sfx.palaute("vaara")
	var s0: float = pk.s
	var s: float = s0 + PARTIO_ALKU
	Sfx.loop_on(partio_auto, "auto_ajo", -2.0)
	var juttu := 0
	var seis := false
	while not _ohi and s > s0 - PARTIO_LOPPU and not seis:
		await get_tree().process_frame
		var dt := get_process_delta_time() * nopeus
		var ero := s - s0
		var v := lerpf(PARTIO_V, 13.0, smoothstep(24.0, 60.0, absf(ero)))
		s -= v * dt
		_auto_tielle(s)
		_partio_alkoi = ero < 46.0
		if _partio_alkoi:
			_tasapaino(dt, ero)
		oma.hahmo.rotation.z = -partio_x * 0.2
		if juttu < 2 and ero < 34.0 - 26.0 * juttu:
			var j: Array = PARTIO_JUTUT[(partioita * 2 + juttu - 2) % PARTIO_JUTUT.size()]
			for p: Dictionary in pelaajat:
				if p.nimi == j[0]:
					_sano(p, j[1], 2.6)
			juttu += 1
		if _epaily > EPAILY and absf(ero) < 30.0:
			seis = true
	if _ohi:
		return
	if seis:
		await _pysaytys(oma, s, s0)
	else:
		_iso_teksti("OHI MENI", 1.2)
		_sano_teksti("Roivainen näki kolme miestä ja kolme kävelykeppiä. Kaikki kunnossa.", 2.4)
		Sfx.palaute("onnistuminen")
		await _odota(1.8)
	oma.hahmo.rotation.z = 0.0
	for c: Dictionary in pelaajat:
		Ote.release(c.hahmo, "_r")
	_kepit.clear()
	partio_auto.queue_free()
	partio_auto = null
	melu = 0.25
	_partio_alkoi = false


## Partioauto TIEn kohdassa s, ajosuunta Siitarille päin, oikea kaista.
func _auto_tielle(s: float) -> void:
	var t: Array = YoRata.tiella(clampf(s, 0.0, 236.0))
	var d: Vector2 = -(t[1] as Vector2)
	var p: Vector2 = t[0] + Vector2(-d.y, d.x) * 1.7
	if s > 236.0:
		p -= d * (s - 236.0)
	partio_auto.position = Vector3(p.x, rata.maa(p.x, p.y) + 0.04, p.y)
	partio_auto.rotation.y = lerp_angle(partio_auto.rotation.y, B.yaw_to(Vector3(d.x, 0, d.y)), 0.2)


## Vatupassi: kupla karkaa keskeltä sitä nopeammin, mitä lähempänä auto on ja mitä enemmän on juotu.
func _tasapaino(dt: float, ero: float) -> void:
	var paine := lerpf(1.0, 0.45, clampf(absf(ero) / 40.0, 0.0, 1.0))
	var ohjaus := Input.get_axis("left", "right")
	if automaatti:
		ohjaus = clampf(-partio_x * 4.0 - _px_v * 1.6, -1.0, 1.0)
	var a := partio_x * 2.1 * paine + (sin(_t * 1.9) * 0.9 + sin(_t * 4.3 + 1.0) * 0.8) * (0.55 + drunk * 0.8) * paine + ohjaus * 3.4
	_px_v = (_px_v + a * dt) * exp(-1.1 * dt)
	partio_x = clampf(partio_x + _px_v * dt, -1.0, 1.0)
	if absf(partio_x) >= 1.0:
		_px_v *= 0.3
	_epaily = _epaily + dt if absf(partio_x) > SIETO else maxf(_epaily - dt * 0.35, 0.0)


func _pysaytys(oma: Dictionary, s: float, _s0: float) -> void:
	kiinni += 1
	sakko += SAKKO
	oma.lyonnit += 1
	var vilkut: Array = Vehicles.police_lights(partio_auto)
	var sini := OmniLight3D.new()
	sini.light_color = Color(0.25, 0.4, 1.0)
	sini.omni_range = 14.0
	partio_auto.add_child(sini)
	sini.position = Vector3(0, 1.9, 0)
	Sfx.palaute("virhe")
	_iso_teksti("SEIS SIINÄ", 1.6)
	var k := B.bubble(partio_auto, Vector3(0, 2.3, 0), Color(0.75, 0.85, 1.0), 1.1)
	k.text = "Miksi kävelykepissä on lapa? Kuuskymppiä."
	Sfx.speak("muu", k.text, "Roivainen")
	_sano_teksti("Sakko %d mk ja yksi rangaistuslyönti." % int(SAKKO), 3.2)
	var t := 0.0
	_ohita = false
	while not _ohi and t < 3.6 and not (_ohita and t > 0.8):
		await get_tree().process_frame
		t += get_process_delta_time() * nopeus
		_auto_tielle(s)
		var pa := fmod(t, 0.5) < 0.25
		for q in vilkut.size():
			(vilkut[q] as MeshInstance3D).material_override = Vehicles.vilkku_mat(pa == (q % 2 == 0))
		sini.light_energy = 4.0 if pa else 0.6
	_ohita = false


func _lisatulos() -> Dictionary:
	return {"ikkunat": ikkunoita, "omat_ikkunat": omat_ikkunat, "pellit": peltia, "partiot": partioita, "kiinni": kiinni,
		"sakko": sakko, "lasit": omat_ikkunat * LASI}


# --- Käyttöliittymä ---------------------------------------------------------------------------------------------------

func _nappaimet() -> void:
	if _vaihe == "partio":
		_keys.set_text("%s pidä tasapaino" % Settings.pair("left", "right"))
		return
	super()


func _draw_hud() -> void:
	if _vaihe == "partio":
		_nayta_teksti(_hud_c, _hud_c.size)
		if _partio_alkoi:
			_piirra_vatupassi(_hud_c, _hud_c.size)
		return
	super()
	if not _kortti and _taulu < 0:
		_piirra_kyla(_hud_c, _hud_c.size)


func _nayta_teksti(ci: CanvasItem, s: Vector2) -> void:
	var f := ThemeDB.fallback_font
	if _teksti_t > 0.0:
		var w := f.get_string_size(_teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 48.0
		var r := Rect2((s.x - w) / 2.0, 22, w, 48)
		MG.box(ci, r, Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(f, r.position + Vector2(24, 32), _teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.2, 0.14, 0.08))
	if _iso_t > 0.0:
		var a := clampf(_iso_t * 3.0, 0.0, 1.0)
		ci.draw_string_outline(f, Vector2(0, s.y * iso_y), _iso, HORIZONTAL_ALIGNMENT_CENTER, s.x, 58, 14, Color(0.15, 0.08, 0.03, a))
		ci.draw_string(f, Vector2(0, s.y * iso_y), _iso, HORIZONTAL_ALIGNMENT_CENTER, s.x, 58, Color(1.0, 0.86, 0.32, a))


## Vatupassi: keltainen runko, lasiputki, vihreä neste ja kupla. Punaiset päät = Roivainen epäilee.
func _piirra_vatupassi(ci: CanvasItem, s: Vector2) -> void:
	var r := Rect2(s.x / 2.0 - 260, s.y - 168, 520, 84)
	var tar := Vector2(sin(_t * 41.0), cos(_t * 37.0)) * 3.0 * clampf(_epaily / EPAILY, 0.0, 1.0)
	r.position += tar
	MG.box(ci, r, Color(0.93, 0.7, 0.12), 8, 6, Color(0.45, 0.3, 0.05), 3)
	ci.draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(r.size.x - 12, 8)), Color(1.0, 0.86, 0.4))
	ci.draw_rect(Rect2(r.position + Vector2(6, r.size.y - 14), Vector2(r.size.x - 12, 8)), Color(0.74, 0.52, 0.06))
	for x: float in [26.0, r.size.x - 26.0]:
		ci.draw_circle(r.position + Vector2(x, r.size.y / 2.0), 9.0, Color(0.5, 0.34, 0.05))
		ci.draw_circle(r.position + Vector2(x, r.size.y / 2.0 + 1), 6.5, Color(0.12, 0.09, 0.03))
	var p := Rect2(r.position + Vector2(54, 22), Vector2(r.size.x - 108, 40))
	MG.box(ci, p, Color(0.62, 0.85, 0.2), 18, 0, Color(0.25, 0.3, 0.1), 3)
	var ux := p.size.x * 0.5
	for e: float in [-1.0, 1.0]:  # punaiset päät
		var a := p.position.x + ux + e * ux * SIETO * 0.86
		var b := p.position.x + ux + e * (ux - 8.0)
		ci.draw_rect(Rect2(minf(a, b), p.position.y + 4, absf(b - a), p.size.y - 8), Color(0.88, 0.2, 0.12, 0.55))
		ci.draw_line(Vector2(p.position.x + ux + e * 34, p.position.y + 2), Vector2(p.position.x + ux + e * 34, p.end.y - 2), Color(0.1, 0.12, 0.05), 3.0)
	var c := Vector2(p.position.x + ux + partio_x * (ux - 34.0), p.position.y + p.size.y * 0.5)
	ci.draw_set_transform(c, 0.0, Vector2(1.75, 1.0))
	ci.draw_circle(Vector2(0, 1), 15.0, Color(0.3, 0.45, 0.08, 0.7))
	ci.draw_circle(Vector2.ZERO, 14.0, Color(0.93, 1.0, 0.72, 0.95))
	ci.draw_circle(Vector2(-4, -5), 4.0, Color(1, 1, 1))
	ci.draw_set_transform(Vector2.ZERO)
	ci.draw_rect(Rect2(p.position + Vector2(14, 5), Vector2(p.size.x - 28, 5)), Color(1, 1, 1, 0.35))
	var e2 := clampf(_epaily / EPAILY, 0.0, 1.0)
	var m := Rect2(r.position + Vector2(0, -22), Vector2(r.size.x, 14))
	MG.box(ci, m, Color(0.1, 0.08, 0.06, 0.8), 6, 0, Color(1, 1, 1, 0.2), 1)
	if e2 > 0.02:
		ci.draw_rect(Rect2(m.position + Vector2(3, 3), Vector2((m.size.x - 6) * e2, m.size.y - 6)), Color(0.35, 0.55, 1.0).lerp(Color(1.0, 0.3, 0.2), e2))
	_kirj(ci, m.position + Vector2(0, -6), "ROIVAISEN EPÄILYS", 15, LUU, m.size.x, HORIZONTAL_ALIGNMENT_CENTER)


## Kylän uni: viisi taloa, joiden ikkunat syttyvät melun mukaan, ja kuu.
func _piirra_kyla(ci: CanvasItem, s: Vector2) -> void:
	_nayta_melu = lerpf(_nayta_melu, melu, 0.08)
	var r := Rect2(s.x - 244, 24 + 14 + 27 * pelaajat.size(), 226, 92)
	MG.box(ci, r, Color(0.1, 0.13, 0.26, 0.93), 8, 4, Color(0.55, 0.6, 0.8, 0.7), 2)
	for k in 9:
		ci.draw_circle(r.position + Vector2(14 + fmod(k * 53.7, 200.0), 9 + fmod(k * 17.3, 26.0)), 1.1, Color(1, 1, 0.9, 0.7))
	var ku := r.position + Vector2(200, 20)
	ci.draw_circle(ku, 10, Color(1.0, 0.95, 0.75))
	ci.draw_circle(ku + Vector2(-5, -3), 9, Color(0.1, 0.13, 0.26))
	ci.draw_rect(Rect2(r.position + Vector2(4, 64), Vector2(r.size.x - 8, 4)), Color(0.2, 0.25, 0.2))
	var varit := [Color(0.56, 0.18, 0.14), Color(0.75, 0.65, 0.36), Color(0.36, 0.42, 0.5), Color(0.62, 0.3, 0.2), Color(0.45, 0.5, 0.38)]
	var ikk := 0
	for k in 5:
		var x := r.position.x + 12 + k * 41.0
		var h: float = [24.0, 30.0, 20.0, 34.0, 25.0][k]
		var y := r.position.y + 64 - h
		ci.draw_rect(Rect2(x, y, 34, h), varit[k])
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 4, y), Vector2(x + 17, y - 13), Vector2(x + 38, y)]), Color(0.16, 0.15, 0.18))
		for q in 2:
			var pa: bool = _nayta_melu * 10.0 > ((ikk * 7) % 10) + 0.5
			ci.draw_rect(Rect2(x + 5 + q * 14, y + 6, 10, 10), Color(1.0, 0.85, 0.35) if pa else Color(0.12, 0.14, 0.2))
			if pa:
				ci.draw_circle(Vector2(x + 10 + q * 14, y + 11), 9.0, Color(1.0, 0.8, 0.3, 0.22))
			ikk += 1
	var t := "Kylä nukkuu" if melu < 0.35 else "Joku kuuntelee" if melu < 0.7 else "Kylä herää!"
	_kirj(ci, r.position + Vector2(0, 85), t, 15, Color(0.85, 0.9, 1.0) if melu < 0.7 else Color(1.0, 0.65, 0.4), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _exit_tree() -> void:
	for l in _valaistut:
		if is_instance_valid(l):
			l.queue_free()
