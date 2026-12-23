extends Node3D
## Video: pelin päänaiset, Titty Twisterin tanssija ja amatööri-illan esiintyjä (pelaaja) sulkeisissa omissa vaatteissaan
## (ei maastopukuja; tanssijalla ja amatöörillä peittävä esiintymisasu, ei lavan strippiasua).
## Varuskunnan oikea sulkeiskenttä ja kersantti, liikkeet scripts/sulkeis.gd ja sulkeis_osasto.gd. Ajo:
##   tools/testit/aja.sh --video scene sulkeiset --naiset      (video; alku- ja loppuruutu lokissa: VIDEO ALKU / VIDEO LOPPU)
##   tools/testit/aja.sh --kiintea scene sulkeiset --naiset    (vain kuvat <shot>_ns_*.png)
## Liiketyyli ("viehkea") on päällä vain ennen järjestymistä: sulkeisissa asento ja marssi ovat kaikilla samat.

const Looks := preload("res://scripts/looks.gd")
const Sotilas := preload("res://scripts/sotilas.gd")
const Sulkeis := preload("res://scripts/sulkeis.gd")
const Osasto := preload("res://scripts/sulkeis_osasto.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Baari := preload("res://scripts/kajaani_baari_interior.gd")
const MG := preload("res://scripts/mg_draw.gd")
const AmatooriAsu := preload("res://scripts/amatoori_asu.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

const NIMET := ["Sinikka", "Katja", "Amatööri", "Helena", "Tanssija", "Minttu"]
const AMATOORI := 2
const ALKU := Vector3(5.2, 0, -1.5)  # suuntamiehen paikka rivissä (kasvot +Z)
const ASKEL := 0.64

var main: Node3D
var _os: RefCounted
var _sul: Array = []
var _ihmiset: Array = []
var _kersantti: Node3D
var _sul_k: RefCounted
var _cam: Camera3D
var _ui: Control
var _kello := 0.0
var _say := ""
var _nimi := ""
var _otsikko := ""
var _musta := 1.0
var _musta_kohde := 0.0
var _kuvaus := Callable()  # kameran paikka ja kohde ajan funktiona: func(t) -> [paikka, kohde, fov]
var _kuvaus_t := 0.0
var _vikoja := 0


## Tanssijan peittävä esiintymisasu lavan strippiasun tilalla: kiiltävä musta yläosa ja mustat housut (hänen lavavärinsä),
## omat mustat sandaalit, tukka, meikki ja korvarenkaat.
static func tanssijan_asu() -> Dictionary:
	var l: Dictionary = Baari.STRIPPARI_LOOK.duplicate(true)
	for k in ["string_bikini", "tupsut"]:
		l.erase(k)
	l.merge({"mpfb_shirt": "short", "mpfb_pants": "long", "shine": 0.4}, true)
	return l


## Amatööri: talon nahkaliivi, koppalakki ja pilottilasit (amatoori_asu.gd), mutta alla pelaajan nahkaliiviasun farkut, vyö ja bootsit.
static func amatoorin_asu() -> Dictionary:
	var l := Looks.player("nahkaliivi")
	l.merge({"mpfb_shirt": "none", "mpfb_pants": "long"}, true)
	return l


static func _pue_amatoori(c: Node3D) -> void:
	AmatooriAsu.add_lakki(c)
	Looks.add_pilotit(c, AmatooriAsu.KROMI, AmatooriAsu.LINSSI)
	var mitat: Dictionary = AmatooriAsu._landmarks(c)
	var liivi: ArrayMesh = AmatooriAsu._vest_mesh(c.body_mi.mesh, mitat, AmatooriAsu._smooth_weights(c.body_mi.mesh, mitat))
	AmatooriAsu._materials(liivi, true)
	AmatooriAsu._skinned(c, "Nahkaliivi", liivi)


func run() -> void:
	main.retki_int.walker.controls_enabled = false
	main.retki_int.walker.visible = false
	main.state = "minigame"
	main._hud.visible = false
	main._hint.text = ""
	var juuri: Node3D = main.retki_int.sulkeis_root
	reparent(juuri, false)
	transform = Transform3D.IDENTITY
	for l: Dictionary in [Looks.SINIKKA, Looks.KATJA, amatoorin_asu(), Cutscene.HELENA, tanssijan_asu(), Looks.MINTTU]:
		_ihmiset.append(Looks.make(self, l))
	_pue_amatoori(_ihmiset[AMATOORI])
	_kersantti = Looks.make(self, Sotilas.look({"skin": Color(0.92, 0.75, 0.64), "hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.22, 0.15),
		"height": 1.84, "belly": 0.2}))
	Sotilas.dress(_kersantti, false, false)
	Looks.add_beret(_kersantti, Color(0.2, 0.31, 0.16))
	_kersantti.position = Vector3(ALKU.x + 2.2, 0, 2.6)
	_kersantti.rotation.y = 0.0  # kasvot -Z = riviin
	_sul_k = Sulkeis.new(_kersantti)
	_sul_k.asento(true)
	_cam = Camera3D.new()
	_cam.far = 800.0
	add_child(_cam)
	_cam.current = true
	var cl := CanvasLayer.new()
	cl.layer = 60
	add_child(cl)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.draw.connect(_piirra)
	cl.add_child(_ui)
	# Ennen järjestymistä: seisoskelevat ryhmissä omalla tyylillään.
	var paikat := [Vector3(4.9, 0, -4.0), Vector3(6.0, 0, -4.4), Vector3(7.0, 0, -3.5), Vector3(7.9, 0, -4.5), Vector3(8.8, 0, -3.6), Vector3(9.8, 0, -4.2)]
	var suunnat := [-2.2, 2.4, -2.5, 2.3, -2.6, 2.2]
	for i in 6:
		var c: Node3D = _ihmiset[i]
		c.position = paikat[i]
		c.rotation.y = suunnat[i]
		c.play("Idle")
		_ilme(i, "hymy", 0.7)
	_aja_kamera(func(t: float) -> Array: return [Vector3(4.6 + t * 0.25, 1.75, 0.6), Vector3(7.2, 1.0, -4.0), 46.0])
	await _odota(1.2)
	print("VIDEO ALKU ruutu %d" % Engine.get_process_frames())
	_musta_kohde = 0.0
	_otsikko = "Normipäivä: naiset sulkeisissa"
	await _odota(0.7)
	_musta = 1.0
	await _odota(2.6)
	await _snap("00_alku")
	_otsikko = ""
	_sano("Mitäs seisoskelua tämä on? Riviin – JÄRJESTY!")
	await _odota(1.7)
	for c: Node3D in _ihmiset:
		c.set_tyyli("")
		_sul.append(Sulkeis.new(c, {"aani": _sul.size() in [0, 3], "askel": ASKEL}))
	for i in 6:
		_ilme(i, "neutraali")
	_os = Osasto.new(_sul, {"askel": ASKEL})
	_os.jarjesty("rivi", ALKU, PI)
	_aja_kamera(func(t: float) -> Array: return [Vector3(3.4 + t * 0.35, 1.9, 4.2), Vector3(7.3, 0.95, -2.0), 44.0])
	await _odota(1.3)
	_sano("")
	await _snap("01_jarjesty")
	await _kunnes(_lepaa)
	await _odota(0.5)
	await _snap("02_rivi")
	_kaske("", "LEPO!", func(s: RefCounted) -> void: s.lepo())
	await _odota(1.4)
	_sano("")
	# Esittely: kamera kulkee rivin ohi kasvojen korkeudella.
	for i in 6:
		_ilme(i, ["hymy", "epaluulo", "yllattynyt", "hymy", "hymy", "hymy"][i], [0.8, 0.45, 0.5, 0.6, 0.9, 0.8][i])
	var x0: float = _ihmiset[0].position.x
	_aja_kamera(func(t: float) -> Array:
		var x := x0 - 0.15 + clampf((t - 0.3) * 0.62, 0.0, 4.7)
		return [Vector3(x - 0.2, 1.64, ALKU.z + 1.4), Vector3(x, 1.58, ALKU.z), 33.0])
	for i in 6:
		await _kunnes(func() -> bool: return (_kuvaus_t - 0.3) * 0.62 - 0.15 > i * Osasto.VALI - 0.36)
		_nimi = NIMET[i]
		await _odota(0.55)
		await _snap("03_esittely_%d" % i)
	await _odota(0.8)
	_nimi = ""
	for i in 6:
		_ilme(i, "neutraali")
	_aja_kamera(func(t: float) -> Array: return [Vector3(3.6, 1.8, 4.6), Vector3(7.2, 0.95, -1.2), 42.0])
	await _kaske_ja("", "ASENTO!", func(s: RefCounted) -> void: s.asento())
	await _snap("04_asento")
	await _odota(0.7)
	# Käännös: amatööri kääntyy ensin väärin.
	_os.kaannetty("oik")
	_kaske("KÄÄNNÖS OIKEAAN –", "PÄIN!", Callable())
	await _odota(1.0)
	for i in 6:
		(_sul[i] as RefCounted).kaannos(PI * 0.5 if i == AMATOORI else -PI * 0.5)
	await _odota(0.8)
	await _snap("05_vaarin")
	_sano("AMATÖÖRI! Se TOINEN oikea!")
	_ilme(AMATOORI, "yllattynyt")
	await _odota(1.1)
	(_sul[AMATOORI] as RefCounted).kaannos(PI)
	await _odota(1.2)
	_os.paivita_kehys()
	var v: Vector3 = _os.kehys * (_os.paikka(AMATOORI) as Vector3) - (_ihmiset[AMATOORI] as Node3D).position
	v.y = 0.0
	(_sul[AMATOORI] as RefCounted).siirry(v)
	await _odota(0.8)
	_sano("")
	_ilme(AMATOORI, "neutraali")
	# Marssi, juoksu ja kaarto.
	_kersantti.position = Vector3(-0.4, 0, 3.6)
	_kersantti.rotation.y = _yaw_kohti(_kersantti.position, _os.keskipaikka())
	_sul_k = Sulkeis.new(_kersantti)
	_sul_k.asento(true)
	_aja_kamera(func(_t: float) -> Array:
		var c: Vector3 = _os.keskipaikka()
		return [c + Vector3(-5.4, 1.75, 4.0), c + Vector3(-0.2, 0.95, 0), 42.0])
	await _odota(0.5)
	await _kaske_ja("TAHDISSA –", "MARS!", Callable(), func() -> void: _os.mars())
	await _odota(1.6)
	await _snap("06_marssi")
	await _kaske_ja("JUOKSUUN –", "MARS!", Callable(), func() -> void: _os.juoksuun())
	await _odota(1.6)
	await _snap("07_juoksu")
	await _kaske_ja("KÄYNTIIN –", "MARS!", Callable(), func() -> void: _os.kayntiin())
	await _kunnes(func() -> bool: return _sul[5].tila == "mars" and _sul[0].tila == "mars")
	_aja_kamera(func(_t: float) -> Array:  # sisäkaarteen etuviistosta: osasto kääntyy kameraa kohti
		var c: Vector3 = _os.keskipaikka()
		return [c + Vector3(-4.6, 2.1, 5.4), c + Vector3(-0.2, 0.9, 0.2), 42.0])
	await _kaske_ja("KAARTO VASEMPAAN –", "MARS!", Callable(), func() -> void: _os.kaarto(1.0))
	await _odota(1.5)
	await _snap("08_kaarto")
	await _odota(1.4)
	await _snap("09_kaarto")
	await _kunnes(func() -> bool: return _os.puolin_askelin())
	await _kaske_ja("", "ETEEN – PÄIN!", Callable(), func() -> void: _os.eteenpain())
	await _kunnes(func() -> bool: return _os.suorassa() and not _os.puolin_askelin())
	await _odota(0.5)
	await _snap("10_eteen")
	await _kaske_ja("OSASTO –", "SEIS!", Callable(), func() -> void: _os.seis())
	await _kunnes(_lepaa)
	_os.kaannetty("vas")
	await _kaske_ja("KÄÄNNÖS VASEMPAAN –", "PÄIN!", func(s: RefCounted) -> void: s.kaannos(PI * 0.5))
	await _kunnes(_lepaa)
	_os.paivita_kehys()
	# Loppu: rivi kasvot +X:ään, kersantti eteen.
	var k: Vector3 = _os.keskipaikka()
	_kersantti.position = k + Vector3(2.2, 0, 3.4)
	_kersantti.rotation.y = _yaw_kohti(_kersantti.position, k)
	_sul_k = Sulkeis.new(_kersantti)
	_sul_k.asento(true)
	_aja_kamera(func(t: float) -> Array: return [k + Vector3(5.8 - t * 0.08, 1.75, -2.6), k + Vector3(0, 0.95, 0.5), 47.0])
	await _odota(0.4)
	await _kaske_ja("", "OJENNUS!", Callable(), func() -> void: _os.ojennus())
	await _odota(1.6)
	await _snap("11_ojennus")
	await _kaske_ja("KATSE ETEEN –", "PÄIN!", Callable(), func() -> void: _os.katse_eteen())
	await _odota(0.8)
	await _kaske_ja("", "LEPO!", func(s: RefCounted) -> void: s.lepo())
	for i in 6:
		_ilme(i, "hymy", 0.9)
	_sano("Hyvä ryhmä! Kantapäät kopisi kuin yksi nainen. Ja amatööri.")
	await _odota(1.8)
	await _snap("12_loppu")
	await _odota(1.8)
	_musta_kohde = 1.0
	_sano("")
	await _odota(1.0)
	print("VIDEO LOPPU ruutu %d" % Engine.get_process_frames())
	print("NAISET SULKEISISSA vikoja: %d" % _vikoja)


# --- Apu ------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_kello += delta
	_kuvaus_t += delta
	_musta = move_toward(_musta, _musta_kohde, delta * 1.6)
	if _os != null:
		_os.paivita(delta)
	if _sul_k != null:
		_sul_k.paivita(delta)
	if _kuvaus.is_valid():
		var k: Array = _kuvaus.call(_kuvaus_t)
		_cam.fov = k[2]
		_cam.look_at_from_position(to_global(k[0]), to_global(k[1]))
	if _ui != null:
		_ui.queue_redraw()


func _aja_kamera(f: Callable) -> void:
	_kuvaus = f
	_kuvaus_t = 0.0


func _lepaa() -> bool:
	return _os.levossa() and not _os._ele_kesken()


func _odota(s: float) -> void:
	var t := _kello + s
	while _kello < t:
		await _ruutu()


func _kunnes(ehto: Callable, enint := 20.0) -> void:
	var t := _kello + enint
	while not ehto.call():
		if _kello > t:
			_vikoja += 1
			print("TESTI VIKA naiset_sulkeiset: odotus ei päättynyt (sanottu viimeksi \"%s\")" % _say)
			return
		await _ruutu()


func _ruutu() -> void:
	if main._journal.visible:
		main._journal.toggle()
	await get_tree().process_frame


## Käsky: valmistava osa, sekunnin päästä toimeenpano-osa ja liike (jokaiselle liike tai koko osastolle osasto).
func _kaske(valmis: String, toimi: String, liike: Callable, osasto := Callable()) -> void:
	if valmis != "":
		_sano(valmis)
		await _odota(1.0)
	_sano((valmis + " " + toimi).strip_edges())
	if liike.is_valid():
		for i in 6:
			_viive(0.03 * float((i * 2) % 5), liike.bind(_sul[i]))
	if osasto.is_valid():
		osasto.call()


func _kaske_ja(valmis: String, toimi: String, liike: Callable, osasto := Callable()) -> void:
	await _kaske(valmis, toimi, liike, osasto)
	var t := _say
	await _odota(1.0)
	_pois(t)


func _viive(s: float, f: Callable) -> void:
	await _odota(s)
	f.call()


## Kupla jää näkyviin vielä hetkeksi, ellei uusi käsky ehdi ensin.
func _pois(t: String) -> void:
	await _odota(0.7)
	if _say == t:
		_say = ""


func _sano(t: String) -> void:
	_say = t


func _ilme(i: int, nimi: String, voima := 1.0) -> void:
	if _ihmiset[i].ilmeet != null:
		_ihmiset[i].ilmeet.aseta(nimi, voima)


static func _yaw_kohti(mista: Vector3, minne: Vector3) -> float:
	return atan2(-(minne.x - mista.x), -(minne.z - mista.z))


## Kuva vaiheesta (kaappaus ei näy videossa).
func _snap(nimi: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await Ruutu.kuva(self, a.substr(7).replace(".png", "_ns_" + nimi + ".png"))
			print("kuva ", nimi)


func _piirra() -> void:
	var s := _ui.size
	var k := s.y / 720.0
	var font := ThemeDB.fallback_font
	if _say != "" and _kersantti != null:
		# Kupla kersantin pään päällä; kun hän ei ole kuvassa, käsky kuvan alareunassa.
		var paa := to_global(_kersantti.position + Vector3(0, 2.02, 0))
		var fs := int(24 * k)
		var w := font.get_string_size(_say, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 34 * k
		var nakyy := not _cam.is_position_behind(paa)
		var tip := _cam.unproject_position(paa) if nakyy else Vector2.ZERO
		nakyy = nakyy and tip.x > 0.0 and tip.x < s.x and tip.y > 60.0 * k and tip.y < s.y
		var br := Rect2((s.x - w) * 0.5, s.y - 96 * k, w, 50 * k)
		if nakyy:
			br.position = Vector2(clampf(tip.x - w * 0.5, 10 * k, s.x - w - 10 * k), maxf(10 * k, tip.y - 82 * k))
			var b := Vector2(clampf(tip.x, br.position.x + 18 * k, br.end.x - 18 * k), br.end.y - 2 * k)
			_ui.draw_colored_polygon(PackedVector2Array([b + Vector2(-10 * k, 0), b + Vector2(10 * k, 0), tip]), Color.WHITE)
		MG.box(_ui, br, Color.WHITE, int(12 * k), int(3 * k), Color(0.12, 0.1, 0.08), 2)
		_ui.draw_string(font, br.position + Vector2(17 * k, 34 * k), _say, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.12, 0.1, 0.08))
	if _nimi != "":
		var fs := int(34 * k)
		var w := font.get_string_size(_nimi, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 48 * k
		var r := Rect2((s.x - w) * 0.5, s.y - 112 * k, w, 62 * k)
		MG.box(_ui, r, Color(0.07, 0.08, 0.06, 0.85), int(10 * k), int(4 * k), Color(0.75, 0.72, 0.5), 2)
		_ui.draw_string(font, r.position + Vector2(24, 43) * k, _nimi, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.92, 0.65))
	if _otsikko != "":
		var fs := int(46 * k)
		var w := font.get_string_size(_otsikko, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 60 * k
		var r := Rect2((s.x - w) * 0.5, 60 * k, w, 82 * k)
		MG.box(_ui, r, Color(0.07, 0.08, 0.06, 0.85), int(12 * k), int(5 * k), Color(0.75, 0.72, 0.5), 2)
		_ui.draw_string(font, r.position + Vector2(30, 57) * k, _otsikko, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.92, 0.65))
	if _musta > 0.0:
		_ui.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, _musta))
