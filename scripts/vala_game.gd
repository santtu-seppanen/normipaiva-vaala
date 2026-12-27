extends Node3D
## Valatilaisuus Hoikankankaan Lippukentällä (#111 idea 17, main.gd _start_vala). Pelataan pelimaailmassa (CLAUDE.md malli 1):
## solmu lisätään retki_varuskunta.gd vala_root:iin, joten kenttä, lipputangot, kasarmit ja valo tulevat pelistä.
## Kehys: +X rivin suunta, +Z eteen (lipputankoihin ja komentajaan päin); rivistö seisoo origossa kasvot +Z:aan.
## Kaksi seitsemän miehen riviä maastopuvuissa (pelaaja eturivissä viides vasemmalta), komentaja puhujanpöntössä, valan
## esilukija, lippuvartio Suomen lipun kanssa ja omaiset katsomossa rivistön takana (Reiska mukana).
## Kulku: (1) ASENTO-komento ja komentajan tervehtiminen (KATSE OIKEAAN – PÄIN, komentaja vie käden lakkiin, KATSE ETEEN –
## PÄIN), (2) komentajan puhe: pysy asennossa tuulenpuuskissa (vasen/oikea korjaa huojuntaa, mittari
## alhaalla) ja pidätä nauru, kun vierustoveri kuiskii (taakse-näppäin), (3) LAKKI – PÄÄSTÄ ja vala: esilukija lukee säkeen ja joukko toistaa,
## toiminto pidetään pohjassa vain joukon vuorolla, (4) LAKKI – PÄÄHÄN, KÄÄNNÖS VASEMPAAN – PÄIN ja TAHDISSA – MARS (osasto marssii
## kenttälounaalle +X:ään, poispäin lippuvartiosta).
## Komentojen muoto ja vastausaika kuten sulkeiset_game.gd (valmistava osa, toimeenpano-osa, 1,3 s).
## Asennot Sulkeisjärjestysoppaan mukaan moduulista sulkeis.gd (docs/sulkeisjarjestys.md): rivistö levossa ja asennossa,
## käännös kantapäällä, tahtimarssi lähtöaskelineen ja pysähdys; komentaja, esilukija ja lippuvartio seisovat asennossa
## (lipunkantajan oikea käsi tangossa). Rivit pituusjärjestyksessä (pisin rivin oikealla sivustalla).
## Valan sanoja ei näytetä ensimmäistä säettä lukuun ottamatta: 90-luvun sanamuotoa ei ole tarkistettu.
## Keksittyä: että kertausharjoituksen osasto seisoo valajoukon jatkona ja toistaa valan, puheen sisältö, henkilöt,
## komentojen järjestys tilaisuudessa, tuuli- ja naurumekaniikka ja katsomo. Esikuva: valatilaisuudessa on valaparaati,
## kenttähartaus, kalustoesittely ja kenttälounas ja omaiset ovat paikalla (fi.wikipedia Sotilasvala).
## finished(r): {"quit", "pisteet", "grade", "asento", "vala", "ok", "tapahtumia", "horjahdukset"}.

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Sotilas := preload("res://scripts/sotilas.gd")
const MG := preload("res://scripts/mg_draw.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const Sulkeis := preload("res://scripts/sulkeis.gd")
const Ote := preload("res://scripts/ote.gd")
const Riemu := preload("res://scripts/riemu.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")

const COLS := 7
const ROWS := 2
const ME := 4           # pelaajan paikka eturivissä (0 = rivin -X-pää)
const PELKONEN := 3     # vierustoveri, joka kuiskii
const DX := 0.95
const DZ := 1.25
const IKKUNA := 1.3     # vastausaika toimeenpano-osasta (s)
const PUHE_S := 28.0
const VYOHYKE := 0.35   # huojunnan sallittu alue (|sway|)
const NAURU_S := 1.5
const ARMO := 0.25      # säkeen alusta ei pisteytetä (reaktioaika)
const SAKEET: Array[float] = [2.2, 2.0, 2.4, 1.9, 2.3, 2.0, 2.4, 2.1]
const KOMENTAJA := Vector3(-2.6, 0, 5.2)
const ESILUKIJA := Vector3(-4.1, 0, 4.7)
const LIPPU := Vector3(-5.3, 0, -0.8)  # lippuvartio rivistön -X-sivustalla, kasvot rivistöön (+X); marssi lähtee +X:ään
const TANKO_R := 0.02  # lipputangon säde otteen kohdalla (m)
const TANKO_ULOTTUMA := 0.66  # otteen etäisyys olkapäästä käsivarren mitasta: kyynärvarsi vaakasuorassa
const TANKO_OTE := {"oblique": 0.0, "sivuava": true}  # tanko suoraan kämmenen poikki (pysty tanko, vaakasuora kyynärvarsi), sormet yhdessä
const TANKO_KYYNARPAA := Vector3(0.35, 0.6, 0.8)  # IK:n pole hahmon avaruudessa: kyynärpää alas ja taakse kylkeen, ei sivulle
const STEP := 0.66  # marssin askel (m), koko osastolla sama
const MARSSI_M := 3.3  # tämän matkan jälkeen osasto pysäytetään (askel vasemmalla, oikea viereen)
## Rivin pituudet oikealta sivustalta (sarake 0) vasemmalle; pelaaja (sarake ME) 1,80.
const PITUUDET := [1.87, 1.85, 1.84, 1.82, 1.80, 1.78, 1.75]
const PUHE: Array[String] = ["Alokkaat! Tänään te vannotte sotilasvalan isänmaan lipun edessä.",
	"Kainuun mies ei ole koskaan kysynyt, onko keli sopiva.",
	"Vala ei ole sanoja. Se on lupaus niille, jotka seisovat vieressänne.",
	"Ja omaisille: kiitos, että lähetitte poikanne Hoikankankaalle."]
const KUISKAUS: Array[String] = ["Psst. Everstin lakissa on linnunkakka.", "Kato, mun äiti vilkuttaa. Sillä on eväskori mukana."]
const REISKA := {"kuka": "reiska", "shirt": Color(0.2, 0.3, 0.5), "pants": Color(0.2, 0.3, 0.5), "shoes": Color(0.2, 0.15, 0.1), "shoe": "saapas",
	"hair": "Hair_Buzzed", "hair_color": Color(0.5, 0.35, 0.2), "beard": true, "height": 1.78, "belly": 0.5}  # rikos/getaway.gd REISKA_LOOK

var drunk := 0.0
var auto := false  # testi: syöte press(), set_axis() ja set_voice()
var bot := false   # pelaa itse (testin läpipeluu)
var rng := RandomNumberGenerator.new()

var phase := "alku"  # alku | komento | puhe | vala | marssi | loppu
var sway := 0.0
var sway_v := 0.0
var wind := 0.0
var ok := 0            # onnistuneet tapahtumat (komennot ja naurun pidätykset)
var tapahtumia := 0
var horjahdukset := 0
var huudot_vaarin := 0  # säkeet, joissa pelaaja huusi esilukijan päälle
var _people: Array = []  # [rivi][sarake] litistettynä: i = r * COLS + c
var _sul: Array = []  # Sulkeis per rivistön sotilas (sama järjestys kuin _people)
var _muut: Array = []  # Sulkeis: komentaja, esilukija ja lippuvartio
var _komentaja: Node3D
var _esilukija: Node3D
var _kantaja: Node3D
var _flag: Node3D
var _katsojat: Array = []
var _dust: CPUParticles3D
var _cam: Camera3D
var _prev_cam: Camera3D
var _cam_d := 12.0
var _cam_nyt := 0.0  # tasattu etäisyys ja katselupiste
var _cam_kohde := Vector3.INF
var _cam_fix: Array[Vector3] = []
var _hud: CanvasLayer
var _ui: Control
var _keys: Control
var _t := 0.0
var _seq: Array = []
var _say := ""
var _say_t := 0.0
var _say_who: Node3D
var _note := ""
var _note_t := 0.0
var _note_col := Color(0.95, 0.94, 0.88)
var _flash := 0.0
var _flash_col := Color.WHITE
var _shake := 0.0
var _ended := false
var _cmd := {}          # {valm, toim, key, move, tila, t, answered, next}
var _asento_t := 0.0
var _asento_ok := 0.0
var _gust_t := 0.0
var _gust := 0.0
var _puhe_t := 0.0
var _giggle := {}       # {t, line}
var _segs: Array = []   # [{who: "e"|"j", t0, t1, i}]
var _vala_t := 0.0
var _vala_total := 0.0
var _vala_ok := 0.0
var _voice := false
var _ext_voice := false
var _ext_axis := 0.0
var _seg_now := -1
var _seg_bad := false
var _marssii := false
var _snd: Array[AudioStreamPlayer] = []  # [esilukija, joukko, oma]
var _loppu_t := 0.0


func _ready() -> void:
	if rng.seed == 0:
		rng.randomize()
	_build_people()
	_build_props()
	_build_audio()
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 46.0
	_cam.far = 900.0
	add_child(_cam)
	_cam.current = true
	_build_hud()
	_narrate("Kertausharjoituksen osasto seisoo valajoukon jatkona. Tee, mitä komennetaan.", 4.0)
	_after(3.6, func() -> void: _command("", "ASENTO!", "interact", "asento", _begin_tervehdys))


# --- Lavastus -------------------------------------------------------------------------------------------------------

static func _x(c: int) -> float:
	return (c - (COLS - 1) * 0.5) * DX


func _soldier(base: Dictionary, helmet := false) -> Node3D:
	var ch := Looks.make(self, Sotilas.look(base))
	Sotilas.dress(ch, helmet, false)
	return ch


func _build_people() -> void:
	for r in ROWS:
		for c in COLS:
			var i := r * COLS + c
			var base := {"skin": Color(1.0, 0.86, 0.76).lerp(Color(0.9, 0.72, 0.6), float(i % 3) / 2.0), "hair": "Hair_Buzzed",
				"hair_color": [Color(0.45, 0.35, 0.22), Color(0.15, 0.12, 0.1), Color(0.8, 0.65, 0.4)][i % 3], "height": float(PITUUDET[c]) - 0.005 * r,
				"belly": float((i * 3) % 4) * 0.2}
			if i == ME:
				base = {"skin": Color(1.0, 0.92, 0.84), "hair": "Hair_Buzzed", "hair_color": Looks.PLAYER_HAIR, "height": 1.8, "belly": 0.75,
					"sag": 1.0}
				base.merge(Looks.PLAYER_PARTA, true)
			var ch := _soldier(base)
			var lakki := Sotilas.cap(ch)
			ch.position = Vector3(_x(c), 0, -r * DZ)
			ch.rotation.y = PI  # kasvot +Z (komentajaan ja lippuihin)
			_people.append(ch)
			var su := Sulkeis.new(ch, {"aani": i == ME, "askel": STEP})
			su.lakki = lakki
			su.lepo(true)
			_sul.append(su)
	# Komentaja (eversti) puhujanpöntössä ja valan esilukija: maastopuku ja baretti, kasvot -Z (rivistöön).
	_komentaja = _soldier({"kuka": "komentaja", "skin": Color(0.92, 0.75, 0.64), "hair": "Hair_Buzzed", "iakas": true, "hair_color": Color(0.6, 0.6, 0.58), "height": 1.82, "belly": 0.45})
	Looks.add_beret(_komentaja, Color(0.2, 0.31, 0.16))
	_komentaja.position = KOMENTAJA
	_esilukija = _soldier({"kuka": "esilukija", "skin": Color(0.95, 0.8, 0.7), "hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.22, 0.15), "height": 1.78, "belly": 0.15})
	Looks.add_beret(_esilukija, Color(0.2, 0.31, 0.16))
	_esilukija.position = ESILUKIJA
	for ch: Node3D in [_komentaja, _esilukija]:
		var su := Sulkeis.new(ch)
		su.asento(true)
		_muut.append(su)
	# Lippuvartio: lipunkantaja ja kaksi vartijaa kypärät päässä.
	for k in 3:
		var g := _soldier({"skin": Color(0.96, 0.82, 0.72), "hair": "Hair_Buzzed", "hair_color": Color(0.25, 0.18, 0.12), "height": 1.84, "belly": 0.1}, true)
		g.position = LIPPU + Vector3(-0.35 if k != 1 else 0.0, 0, (k - 1) * 0.95)
		g.rotation.y = -PI / 2.0  # kasvot +X (rivistöön)
		if k == 1:
			_kantaja = g
		# Lippuvartio asennossa; lipunkantajan oikea käsi on tangossa (_build_props), vasen sivulla.
		var su := Sulkeis.new(g, {"kadet": "l" if k == 1 else "lr"})
		su.asento(true)
		_muut.append(su)
	# Omaiset katsomossa rivistön takana (kaksi porrasta), Reiska sinisessä haalarissa eturivin päässä.
	var vari := [Color(0.85, 0.3, 0.3), Color(0.3, 0.45, 0.75), Color(0.92, 0.88, 0.6), Color(0.45, 0.7, 0.5), Color(0.9, 0.9, 0.88), Color(0.6, 0.4, 0.65),
		Color(0.8, 0.55, 0.3)]
	var krng := RandomNumberGenerator.new()
	krng.seed = 1917
	for k in 11:
		var tier := 0 if k < 6 else 1
		var kx := (-3.6 + k * 1.45) if tier == 0 else (-2.9 + (k - 6) * 1.45)
		var look := {"shirt": vari[krng.randi() % vari.size()], "pants": [Color(0.2, 0.25, 0.45), Color(0.72, 0.7, 0.6), Color(0.28, 0.28, 0.3)][krng.randi() % 3],
			"hair": ["Hair_SimpleParted", "Hair_Long", "Hair_Buns", "Hair_Buzzed"][krng.randi() % 4],
			"hair_color": [Color(0.3, 0.2, 0.1), Color(0.75, 0.75, 0.72), Color(0.85, 0.75, 0.45), Color(0.15, 0.12, 0.1)][krng.randi() % 4],
			"height": krng.randf_range(1.56, 1.84), "belly": krng.randf_range(0.1, 0.7)}
		if krng.randf() < 0.6:
			look["model"] = "female"
		if k == 5:
			look = REISKA
		var c := Looks.make(self, look)
		c.position = Vector3(kx, 0.35 + tier * 0.35, -6.0 - tier * 1.0)
		c.rotation.y = PI + krng.randf_range(-0.15, 0.15)
		c.play("Idle_Talking" if k % 4 == 1 else "Idle", 0.0)
		c.anim.advance(krng.randf_range(0.0, 2.0))
		_katsojat.append(c)


func _build_props() -> void:
	var wood := Color(0.5, 0.36, 0.22)
	# Puhujanpönttö komentajan edessä (rivistön puolella) ja sen etulevyssä kyltti.
	var pp := KOMENTAJA + Vector3(0, 0, -0.62)
	B.mesh(self, B.boxm(Vector3(0.74, 1.08, 0.46)), pp + Vector3(0, 0.54, 0), wood)
	B.mesh(self, B.boxm(Vector3(0.82, 0.05, 0.56)), pp + Vector3(0, 1.1, 0.02), wood.darkened(0.2), Vector3(-12, 0, 0))
	B.mesh(self, B.boxm(Vector3(0.8, 0.08, 0.52)), pp + Vector3(0, 0.04, 0), wood.darkened(0.3))
	var plate := B.sign_plate(self, "KAINUUN PRIKAATI", Color(0.16, 0.24, 0.14), Color(0.95, 0.9, 0.6), 0.3, 44, Color(0.95, 0.9, 0.6), "antiikva", {"laji": Kyltit.PUU})
	Kyltit.skaalaa(plate, 0.2 / float(plate.get_meta("height")))
	plate.position = pp + Vector3(0, 0.72, -0.24)
	plate.rotation.y = PI  # teksti rivistöön päin (-Z)
	# Mikrofoni esilukijalle.
	var mp := ESILUKIJA + Vector3(0, 0, -0.45)
	B.mesh(self, B.cyl(0.012, 0.012, 1.45, 6), mp + Vector3(0, 0.725, 0), Color(0.2, 0.2, 0.22))
	B.mesh(self, B.cyl(0.14, 0.16, 0.03, 12), mp + Vector3(0, 0.015, 0), Color(0.15, 0.15, 0.16))
	B.mesh(self, B.sphere(0.035, 8), mp + Vector3(0, 1.47, 0), Color(0.3, 0.3, 0.32))
	# Suomen lippu salossa: tanko kantajan oikealla puolella maassa, oikea käsi tangossa (hahmon oikea = +X, kun kasvot -Z).
	var sp: Vector3 = _kantaja.transform * Vector3(0.3, 0, -0.16)
	B.mesh(self, B.cyl(0.018, 0.022, 2.9, 8), sp + Vector3(0, 1.45, 0), Color(0.85, 0.82, 0.74))
	B.mesh(self, B.sphere(0.04, 8), sp + Vector3(0, 2.92, 0), Color(0.85, 0.7, 0.3))
	_flag = Node3D.new()
	_flag.position = sp + Vector3(0, 2.38, 0)
	add_child(_flag)
	# Kangas liehuu tangosta -X:ään (poispäin rivistöstä); risti tangon puolella.
	B.mesh(_flag, B.boxm(Vector3(1.3, 0.8, 0.012)), Vector3(-0.66, 0, 0), Color(0.97, 0.97, 0.97))
	B.mesh(_flag, B.boxm(Vector3(1.3, 0.22, 0.016)), Vector3(-0.66, 0, 0), Color(0.0, 0.21, 0.5))
	B.mesh(_flag, B.boxm(Vector3(0.22, 0.8, 0.016)), Vector3(-0.48, 0, 0), Color(0.0, 0.21, 0.5))
	# Oikea käsi tangossa voimaotteella (ote.gd): käsi tangon ulkosivulla, kämmen tankoa vasten vasemmalle (-X), sormet
	# tangon etupuolen ympäri (-Z = hahmon etu) ja peukalo takaa. Otteen korkeus lasketaan käsivarren mitasta (ulottuma
	# TANKO_ULOTTUMA × olkavarsi + kyynärvarsi): kyynärpää pysyy kyljessä (TANKO_KYYNARPAA) ja kyynärvarsi on vaakasuorassa,
	# jolloin ranne ei taivu sivulle (mitattu 0°) ja koukistuu kämmenen puolelle 21° (raja 80°). Arvot on haettu kokeella
	# (16 yhdistelmää korkeutta, otteen vinoutta ja kyynärpään suuntaa): näillä nivelrajoja ei tarvita (NIVEL_LOKI=1).
	var inv := _kantaja.transform.affine_inverse()
	var tanko: Vector3 = inv * sp
	var olka: Vector3 = _kantaja.bone_position("upperarm_r")
	var kyyn: Vector3 = _kantaja.bone_position("lowerarm_r")
	var mitta := olka.distance_to(kyyn) + kyyn.distance_to(_kantaja.bone_position("hand_r"))
	var vaaka := Vector2(tanko.x - olka.x, tanko.z - olka.z).length()
	tanko.y = olka.y - sqrt(maxf(0.01, pow(mitta * TANKO_ULOTTUMA, 2.0) - vaaka * vaaka))
	var ote: Dictionary = Ote.solve(_kantaja, "_r", TANKO_R, TANKO_OTE, Ote.fit(_kantaja, "_r", TANKO_R, TANKO_OTE))
	if ote.is_empty():
		_kantaja.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", tanko, TANKO_KYYNARPAA)
	else:
		var kt := Ote.kasi(ote, tanko, Vector3.UP, Vector3.LEFT, Vector3.FORWARD)
		_kantaja.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", kt.origin, TANKO_KYYNARPAA)
		_kantaja.set_ik_orient("arm_r", kt.basis, 1.0)
		_kantaja.set_grip("_r", ote.rots)
	print("VALA lipunkantaja: ote tangosta korkeudella %.2f m (olkapää %.2f, käsivarsi %.2f m)" % [tanko.y, olka.y, mitta])
	# Katsomo: kaksi lankkuporrasta ja köysi tolppineen sen edessä.
	B.mesh(self, B.boxm(Vector3(10.4, 0.35, 1.0)), Vector3(0.0, 0.175, -6.0), wood.lightened(0.1))
	B.mesh(self, B.boxm(Vector3(10.4, 0.7, 1.0)), Vector3(0.0, 0.35, -7.0), wood.lightened(0.05))
	for k in 8:
		B.mesh(self, B.boxm(Vector3(0.02, 0.72, 2.0)), Vector3(-5.2 + k * 1.486, 0.36, -6.5), wood.darkened(0.25))
	for k in 6:
		var px := -5.2 + k * 2.08
		B.mesh(self, B.cyl(0.03, 0.03, 0.9, 8), Vector3(px, 0.45, -4.6), Color(0.9, 0.9, 0.88))
		if k < 5:
			B.tube(self, Vector3(px, 0.86, -4.6), Vector3(px + 1.04, 0.74, -4.6), 0.012, Color(0.75, 0.6, 0.35))
			B.tube(self, Vector3(px + 1.04, 0.74, -4.6), Vector3(px + 2.08, 0.86, -4.6), 0.012, Color(0.75, 0.6, 0.35))
	# Tuulen mukana kentän yli lentävä pöly ja lehdet (näyttää puuskan suunnan).
	_dust = CPUParticles3D.new()
	_dust.amount = 36
	_dust.lifetime = 1.6
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(7.0, 0.9, 4.0)
	_dust.position = Vector3(0, 1.1, 0.5)
	_dust.gravity = Vector3(0, -0.4, 0)
	_dust.spread = 8.0
	_dust.scale_amount_min = 0.5
	_dust.scale_amount_max = 1.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.09, 0.05)
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.78, 0.66, 0.3, 0.85)
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dm.billboard_keep_scale = true
	qm.material = dm
	_dust.mesh = qm
	_dust.emitting = false
	add_child(_dust)


## Puheensorina ilman sanoja: tavurytmi (4,2 tavua/s) ja muutaman äänen yläsävelet.
static func murmur(secs: float, voices: int, seed_v: int, base := 115.0) -> AudioStreamWAV:
	var rate := 11025
	var n := int(secs * rate)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var f0: Array[float] = []
	var ph: Array[float] = []
	for v in voices:
		f0.append(base * r.randf_range(0.9, 1.25))
		ph.append(r.randf() * TAU)
	for i in n:
		var t := float(i) / rate
		var env := pow(absf(sin(PI * t * 4.2)), 0.6) * minf(1.0, minf(t / 0.05, (secs - t) / 0.12))
		var s := 0.0
		for v in voices:
			var p := TAU * f0[v] * t * (1.0 + 0.02 * sin(TAU * 0.6 * t + ph[v])) + ph[v]
			s += sin(p) + 0.5 * sin(2.0 * p) + 0.3 * sin(3.0 * p) + 0.18 * sin(5.0 * p)
		pcm.encode_s16(i * 2, int(clampf(s / voices * 0.32 * env, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = pcm
	return w


func _build_audio() -> void:
	var specs := [[2.6, 1, 11, 105.0, -9.0], [2.6, 4, 23, 120.0, -7.0], [2.6, 1, 37, 128.0, -8.0]]
	for sp: Array in specs:
		var p := AudioStreamPlayer.new()
		p.stream = murmur(float(sp[0]), int(sp[1]), int(sp[2]), float(sp[3]))
		p.volume_db = float(sp[4])
		add_child(p)
		_snd.append(p)


# --- Apurit ---------------------------------------------------------------------------------------------------------

func _after(t: float, f: Callable) -> void:
	_seq.append([t, f])


func _speak(who: Node3D, t: String, secs := 2.5) -> void:
	_say = t
	_say_t = secs
	_say_who = who
	Ilmeet.repliikki(who, t)


func _narrate(t: String, secs := 3.0, col := Color(0.95, 0.94, 0.88)) -> void:
	_note = t
	_note_t = secs
	_note_col = col


func _feedback(good: bool, t: String) -> void:
	_flash = 0.6
	_flash_col = Color(0.35, 1.0, 0.45) if good else Color(1.0, 0.35, 0.3)
	_narrate(t, 1.8, _flash_col)
	if not good:
		_shake = 0.4
		Sfx.palaute("virhe")


## Liike sotilaalle i (sulkeis.gd). Marssiin koko osasto lähtee yhtä aikaa pelaajan liikkeestä (rivistö pysyy koossa).
func _do(i: int, mv: String) -> void:
	var su: RefCounted = _sul[i]
	match mv:
		"asento":
			su.asento()
		"oik":
			su.kaannos(-PI * 0.5)
		"vas":
			su.kaannos(PI * 0.5)
		"katse_oik":
			# Katse komentajaan: kulma lasketaan sotilaan paikasta (eri kohdissa riviä eri kulma).
			var c: Node3D = _people[i]
			var v := KOMENTAJA - c.position
			su.katse(wrapf(atan2(-v.x, -v.z) - c.rotation.y, -PI, PI))
		"katse_eteen":
			su.katse_eteen()
		"lakki_pois":
			su.lakki_paasta()
		"lakki_paahan":
			su.lakki_paahan()
		"mars":
			if i == ME and not _marssii:
				_marssii = true
				for s2: RefCounted in _sul:
					s2.mars()


# --- Komennot -------------------------------------------------------------------------------------------------------

## kuka: komennon antaja (oletus komentaja; komentajalle tehtävän kunnianosoituksen komentaa esilukija, kapteeni).
func _command(valm: String, toim: String, key: String, move: String, next: Callable, kuka: Node3D = null) -> void:
	if _ended:
		return
	phase = "komento"
	_cmd = {"valm": valm, "toim": toim, "key": key, "move": move, "tila": "valmistava", "t": 0.0, "answered": false, "next": next,
		"kuka": kuka if kuka != null else _komentaja}
	if valm == "":
		_execute()
		return
	_speak(_cmd.kuka, valm, 2.2)
	_after(rng.randf_range(1.0, 1.7), _execute)


func _execute() -> void:
	if _ended or _cmd.is_empty():
		return
	_speak(_cmd.kuka, ("%s %s" % [_cmd.valm, _cmd.toim]).strip_edges(), 1.6)
	Sfx.play("whoosh", -14.0, 0.7)
	_cmd.tila = "toimeenpano"
	_cmd.t = _t
	tapahtumia += 1
	var mv := String(_cmd.move)
	for i in _people.size():
		if i == ME:
			continue
		var d := rng.randf_range(0.12, 0.42)
		_after(d, func() -> void:
			if not _ended:
				_do(i, mv))
	if _cmd.answered:  # ennakoitu: liike tehdään muiden mukana ilman pistettä
		_do(ME, mv)
		_after(1.6, _cmd_done)
		return
	var c := _cmd
	_after(IKKUNA, func() -> void:
		if _ended or c != _cmd or c.answered:
			return
		c.answered = true
		_feedback(false, "Myöhässä!")
		_do(ME, mv)
		_after(1.4, _cmd_done))


func _cmd_done() -> void:
	if _ended or _cmd.is_empty():
		return
	var next: Callable = _cmd.next
	_cmd = {}
	next.call()


## Pelaajan näppäin (Input, botti tai testi).
func press(action: String) -> void:
	if _ended:
		return
	if phase == "loppu":
		if action == "interact" and _loppu_t > 1.0:
			_finish(false)
		return
	if not _giggle.is_empty():
		if action == "back":
			_giggle = {}
			ok += 1
			_feedback(true, "Naama pysyi peruslukemilla.")
		return
	if _cmd.is_empty() or _cmd.answered or action not in ["interact", "jump", "left", "right", "forward", "back"]:
		return
	if phase != "komento":
		return
	_cmd.answered = true
	if String(_cmd.tila) == "valmistava":
		_feedback(false, "Ennakointi! Liike vasta toimeenpano-osasta.")
		_sul[ME].nytkahda()
		return
	var dt := _t - float(_cmd.t)
	var mv := String(_cmd.move)
	if action == String(_cmd.key):
		ok += 1
		_feedback(true, "Oikein (%.2f s)" % dt)
		_do(ME, mv)
	else:
		_feedback(false, "Väärä liike!")
		_after(0.7, func() -> void:
			if not _ended:
				_do(ME, mv))
	_after(maxf(1.4, IKKUNA - dt + 0.6), _cmd_done)


func set_axis(v: float) -> void:
	_ext_axis = v


func set_voice(on: bool) -> void:
	_ext_voice = on


# --- Komentajan tervehtiminen -----------------------------------------------------------------------------------------

## Sulkeisjärjestysopas 2.13: kaikki kääntävät katseen komentajaan, komentaja vie käden lakkiin ja tervehtii, joukko vastaa.
## Että valassa tervehditään näin ja kapteeni komentaa, on pelin oma järjestys.
func _begin_tervehdys() -> void:
	if _ended:
		return
	_command("HUOMIO, KATSE OIKEAAN –", "PÄIN!", "right", "katse_oik", func() -> void:
		_muut[0].tervehdi()
		_after(0.5, func() -> void: _speak(_komentaja, "Hyvää päivää, alokkaat ja reserviläiset!", 2.0))
		_after(2.7, func() -> void:
			_speak(_people[ME], "HYVÄÄ PÄIVÄÄ, HERRA EVERSTI!", 1.8)
			_snd[1].play())
		_after(4.7, func() -> void:
			_snd[1].stop()
			_command("KATSE ETEEN –", "PÄIN!", "forward", "katse_eteen", _begin_puhe, _esilukija)
			_after(1.6, func() -> void: _muut[0].kasi_alas())), _esilukija)


# --- Puhe: asento tuulessa ----------------------------------------------------------------------------------------

func _begin_puhe() -> void:
	if _ended:
		return
	phase = "puhe"
	_puhe_t = 0.0
	_gust_t = 1.2
	_dust.emitting = true
	_narrate("Tuuli puhaltaa kentän yli: pysy asennossa.", 4.0)
	for k in PUHE.size():
		_after(0.6 + k * 6.6, func() -> void:
			if phase == "puhe":
				_speak(_komentaja, PUHE[k], 5.4))
	for k in 2:
		_after(8.5 + k * 10.5 + rng.randf_range(0.0, 2.0), func() -> void:
			if phase == "puhe":
				_start_giggle(k))
	_after(PUHE_S, _ennen_valaa)


func _start_giggle(k: int) -> void:
	tapahtumia += 1
	_giggle = {"t": NAURU_S, "line": KUISKAUS[k % KUISKAUS.size()]}
	Sfx.play("cloth", -10.0, 1.4)


func _tick_puhe(delta: float) -> void:
	_puhe_t += delta
	_gust_t -= delta
	if _gust_t <= 0.0:
		_gust_t = rng.randf_range(2.2, 4.2)
		var side := -signf(_gust) if _gust != 0.0 and rng.randf() < 0.7 else (1.0 if rng.randf() < 0.5 else -1.0)
		_gust = side * rng.randf_range(0.5, 1.3)
	wind = move_toward(wind, _gust, delta * 1.3)
	var inp := _axis()
	# Käänteinen heiluri: tuuli työntää, huojunta kasvaa itsestään, näppäin korjaa; humala lisää huojuntaa.
	var acc := wind * 1.0 + sway * 0.6 + inp * 2.6 - sway_v * 1.4 + drunk * sin(_t * 2.3) * 1.2
	sway_v += acc * delta
	sway += sway_v * delta
	_asento_t += delta
	if absf(sway) < VYOHYKE:
		_asento_ok += delta
	if absf(sway) >= 1.0:
		horjahdukset += 1
		sway = signf(sway) * 0.15
		sway_v = 0.0
		_sul[ME].nytkahda("", 0.6)  # ylävartalo käy edessä; jalat ja kädet pysyvät asennossa
		_feedback(false, "Horjahdit! Koko katsomo näki.")
		Sfx.play("step_hard", -6.0, 0.8)
	if not _giggle.is_empty():
		_giggle.t = float(_giggle.t) - delta
		if float(_giggle.t) <= 0.0:
			_giggle = {}
			_feedback(false, "Hihitit! Vääpeli katsoo pitkään.")
			Sfx.play("grunt", -8.0, 1.6)


func _axis() -> float:
	if bot:
		return clampf(-(sway * 4.0 + sway_v * 2.0 + wind * 0.4), -1.0, 1.0)
	if auto:
		return _ext_axis
	return Input.get_axis("left", "right")


# --- Vala -----------------------------------------------------------------------------------------------------------

## Lakki pois päästä ennen valaa (2.8). Että vala vannotaan paljain päin, on yleinen käytäntö, ei sulkeisjärjestysoppaasta.
func _ennen_valaa() -> void:
	if _ended:
		return
	sway = 0.0
	sway_v = 0.0
	wind = 0.0
	_giggle = {}
	_dust.emitting = false
	_command("LAKKI –", "PÄÄSTÄ!", "back", "lakki_pois", _begin_vala)


func _begin_vala() -> void:
	if _ended:
		return
	phase = "vala"
	_speak(_komentaja, "Valan esilukija, kapteeni Tolonen.", 2.4)
	_narrate("Esilukija lukee säkeen, joukko toistaa. Huuda vain joukon vuorolla.", 4.5)
	var t := 3.2
	for i in SAKEET.size():
		_segs.append({"who": "e", "t0": t, "t1": t + SAKEET[i], "i": i})
		t += SAKEET[i] + 0.3
		_segs.append({"who": "j", "t0": t, "t1": t + SAKEET[i], "i": i})
		t += SAKEET[i] + 0.3
	_vala_t = 0.0
	_seg_now = -1


func _seg_at(t: float) -> int:
	for k in _segs.size():
		if t >= float(_segs[k].t0) and t < float(_segs[k].t1):
			return k
	return -1


func _tick_vala(delta: float) -> void:
	_vala_t += delta
	if bot:
		var bk := _seg_at(_vala_t - 0.06)
		_voice = bk >= 0 and String(_segs[bk].who) == "j"
	elif auto:
		_voice = _ext_voice
	else:
		_voice = Input.is_action_pressed("interact")
	var k := _seg_at(_vala_t)
	if k != _seg_now:
		for p in _snd.slice(0, 2):
			p.stop()
		_seg_now = k
		_seg_bad = false
		if k >= 0:
			var sg: Dictionary = _segs[k]
			if String(sg.who) == "e":
				_snd[0].play()
				_speak(_esilukija, "Minä lupaan ja vakuutan…" if int(sg.i) == 0 else "… (%d. säe)" % (int(sg.i) + 1), float(sg.t1) - float(sg.t0))
			else:
				_snd[1].play()
		elif _vala_t > float(_segs[-1].t1):
			_end_vala()
			return
	if _voice and not _snd[2].playing:
		_snd[2].play()
	elif not _voice and _snd[2].playing:
		_snd[2].stop()
	if k >= 0 and _vala_t - float(_segs[k].t0) > ARMO:
		var joukko := String(_segs[k].who) == "j"
		_vala_total += delta
		if _voice == joukko:
			_vala_ok += delta
		elif _voice and not _seg_bad:
			_seg_bad = true
			huudot_vaarin += 1
			_feedback(false, "Hiljaa, kun esilukija lukee!")


func _end_vala() -> void:
	for p in _snd:
		p.stop()
	_voice = false
	_narrate("Vala on vannottu.", 2.5)
	Sfx.palaute("onnistuminen")
	phase = "komento"
	_after(2.0, func() -> void:
		_command("LAKKI –", "PÄÄHÄN!", "back", "lakki_paahan", func() -> void:
			_command("KÄÄNNÖS VASEMPAAN –", "PÄIN!", "left", "vas", func() -> void:
				_command("TAHDISSA –", "MARS!", "forward", "mars", _begin_marssi))))


func _begin_marssi() -> void:
	if _ended:
		return
	phase = "marssi"
	_do(ME, "mars")  # varmistus: osasto on jo liikkeellä toimeenpano-osasta
	_narrate("Osasto marssii kenttälounaalle.", 3.0)


func _begin_loppu() -> void:
	phase = "loppu"
	_loppu_t = 0.0
	for su: RefCounted in _sul:  # OSASTO – SEIS: askel vasemmalla, oikea viereen ja asento
		su.seis()
	var g := grade()
	_speak(_komentaja, {"Kiitettävä": "Osasto, hyvin seisottu! Kenttälounas on katettu.", "Hyvä": "Hyvä osasto. Kenttälounas on katettu.",
		"Tyydyttävä": "Menetteli. Kenttälounaalle, mars.", "Välttävä": "Reserviläiset… no, hernekeitto maistuu kaikille."}[g], 6.0)
	for k in _katsojat.size():
		if k % 2 == 0:
			(_katsojat[k] as Node3D).play("Idle_Talking", 0.3)
	if g in ["Kiitettävä", "Hyvä"]:  # omaiset taputtavat; ei tuuletusta, tilaisuus on arvokas
		Riemu.juhli(self, _katsojat, 2, 5.0 if g == "Kiitettävä" else 3.0)
	Sfx.palaute("voitto" if g == "Kiitettävä" else "onnistuminen")
	print("VALA loppu: pisteet %d, %s, asento %.2f, vala %.2f, tapahtumat %d/%d, horjahdukset %d" % [pisteet(), g, asento_osuus(), vala_osuus(), ok, tapahtumia,
		horjahdukset])
	_after(8.0 if not bot else 0.8, func() -> void: _finish(false))


# --- Pisteet --------------------------------------------------------------------------------------------------------

func asento_osuus() -> float:
	return clampf(_asento_ok / maxf(0.01, _asento_t) - 0.1 * horjahdukset, 0.0, 1.0)


func vala_osuus() -> float:
	return _vala_ok / maxf(0.01, _vala_total)


func pisteet() -> int:
	return roundi(100.0 * (0.35 * asento_osuus() + 0.4 * vala_osuus() + 0.25 * float(ok) / maxf(1.0, float(tapahtumia))))


func grade() -> String:
	var p := pisteet()
	return "Kiitettävä" if p >= 88 else "Hyvä" if p >= 72 else "Tyydyttävä" if p >= 55 else "Välttävä"


func result() -> Dictionary:
	return {"quit": false, "pisteet": pisteet(), "grade": grade(), "asento": asento_osuus(), "vala": vala_osuus(), "ok": ok, "tapahtumia": tapahtumia,
		"horjahdukset": horjahdukset}


func _finish(quit: bool) -> void:
	if _ended:
		return
	_ended = true
	if _prev_cam != null and is_instance_valid(_prev_cam):
		_prev_cam.current = true
	var r := result()
	r.quit = quit
	finished.emit(r)
	queue_free()


func quit() -> void:
	_finish(true)


# --- Kierros --------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_say_t -= delta
	_note_t -= delta
	_flash = maxf(0.0, _flash - delta)
	_shake = maxf(0.0, _shake - delta * 2.0)
	if _say_t <= 0.0 and _say != "":
		_say = ""
	for su: RefCounted in _sul:
		su.paivita(delta)
	for su: RefCounted in _muut:
		su.paivita(delta)
	var qi := 0
	while qi < _seq.size():
		_seq[qi][0] -= delta
		if _seq[qi][0] <= 0.0:
			var f: Callable = _seq[qi][1]
			_seq.remove_at(qi)
			f.call()
			if _ended:
				return
		else:
			qi += 1
	match phase:
		"puhe":
			_tick_puhe(delta)
		"vala":
			_tick_vala(delta)
		"marssi":
			if float(_sul[ME].matka) >= MARSSI_M:
				_begin_loppu()
		"loppu":
			_loppu_t += delta
	if _ended:
		return
	if bot:
		_tick_bot()
	elif not auto:
		_read_input()
		if _ended:
			return
	_apply(delta)
	_update_cam()
	_keys.set_text(_hint_text())
	_ui.queue_redraw()


func _read_input() -> void:
	if Input.is_key_pressed(KEY_ESCAPE) or Input.is_action_just_pressed("mount"):
		_finish(true)
		return
	for a in ["interact", "jump", "left", "right", "back", "forward"]:
		if Input.is_action_just_pressed(a):
			press(a)
			return


func _tick_bot() -> void:
	if not _giggle.is_empty() and float(_giggle.t) < NAURU_S - 0.4:
		press("back")
	if phase == "komento" and not _cmd.is_empty() and not _cmd.answered and String(_cmd.tila) == "toimeenpano" and _t - float(_cmd.t) > 0.3:
		press(String(_cmd.key))


## Näkyvä tila: pelaajan huojunta (kallistus rivin suuntaan), naapurien pieni liike, lippu ja pöly tuulessa.
func _apply(_delta: float) -> void:
	var me_ch: Node3D = _people[ME]
	if phase == "puhe":
		me_ch.rotation.z = sway * 0.15  # rotation.y = PI: positiivinen kallistaa +X:ään (ruudulla oikealle)
		for i in _people.size():
			if i != ME:
				(_people[i] as Node3D).rotation.z = sin(_t * 0.9 + i * 1.7) * 0.012 + wind * 0.015
	elif phase in ["vala", "komento"]:
		for ch: Node3D in _people:
			ch.rotation.z = move_toward(ch.rotation.z, 0.0, 0.01)
	_flag.rotation.y = -0.5 * wind + sin(_t * 3.1) * (0.08 + 0.1 * absf(wind))
	_flag.rotation.z = 0.12 - 0.08 * absf(wind)
	if _dust.emitting:
		_dust.direction = Vector3(signf(wind) if wind != 0.0 else 1.0, 0.03, 0)
		_dust.initial_velocity_min = 1.0 + absf(wind) * 5.0
		_dust.initial_velocity_max = 2.0 + absf(wind) * 7.0


func _hint_text() -> String:
	match phase:
		"puhe":
			return "%s korjaa huojuntaa   %s pidätä nauru   %s lopeta" % [Settings.pair("left", "right"), Settings.cap("back"), Settings.cap("mount")]
		"vala":
			return "%s pidä pohjassa joukon vuorolla   %s lopeta" % [Settings.cap("interact"), Settings.cap("mount")]
		"loppu":
			return "%s jatka" % Settings.cap("interact")
		"marssi":
			return ""
	return "%s asento   %s käännös / katse   %s katse eteen / mars   %s lakki   %s lopeta" % [Settings.cap("interact"), Settings.pair("left", "right"),
		Settings.cap("forward"), Settings.cap("back"), Settings.cap("mount")]


# --- Kamera ---------------------------------------------------------------------------------------------------------

## Kamera komentajan puolelta viistosti (kuten sulkeiset_game.gd): rivistön kasvot, komentaja, esilukija ja lippuvartio
## kuvassa. Etäisyys lasketaan projisoimalla (rivistön leveys enintään 84 % ruudusta); marssissa seuraa rivistöä.
func _update_cam() -> void:
	if _cam_fix.size() == 2:
		_cam.look_at_from_position(to_global(_cam_fix[0]), to_global(_cam_fix[1]))
		return
	var c := Vector3.ZERO
	for i in COLS:
		c += (_people[i] as Node3D).position
	c /= COLS
	var look := c + Vector3(0, 1.0, 0.9)
	var dir := Vector3(0.36, 0.44, 1.0).normalized()
	if phase in ["alku", "komento", "puhe", "vala"] and _cam_d > 0.0 and _t > 0.5:
		pass  # etäisyys lasketaan kerran alussa (rivistö paikallaan), ei joka ruudulla
	else:
		var pts: Array = []
		for ch: Node3D in _people:
			pts.append(to_global(ch.position))
			pts.append(to_global(ch.position + Vector3(0, 1.95, 0)))
		if phase != "marssi" and phase != "loppu":
			pts.append(to_global(KOMENTAJA + Vector3(0, 2.0, 0)))
			pts.append(to_global(ESILUKIJA + Vector3(0, 2.0, 0)))
		for k in 60:
			var d := 5.0 + k * 0.4
			if _mahtuu(look, dir, d, pts):
				# Tarkka raja portaiden välistä: muuten kamera hyppisi ohimarssissa 0,4 m kerrallaan.
				var ala := maxf(d - 0.4, 5.0)
				for j in 6:
					var v := (ala + d) * 0.5
					if _mahtuu(look, dir, v, pts):
						d = v
					else:
						ala = v
				_cam_d = d
				break
	# Kamera liukuu rajaukseen (sulkeiset_game.gd _update_cam): kun ohimarssi alkaa, rajaus muuttuu kerralla.
	if _cam_kohde == Vector3.INF or _t <= 0.5:
		_cam_kohde = look
		_cam_nyt = _cam_d
	var delta := get_process_delta_time()
	_cam_kohde = _cam_kohde.lerp(look, 1.0 - exp(-delta * 9.0))  # marssissa jää noin 15 cm jälkeen
	_cam_nyt = lerpf(_cam_nyt, _cam_d, 1.0 - exp(-delta * (2.5 if _cam_d > _cam_nyt else 1.2)))
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.04
	_cam.look_at_from_position(to_global(_cam_kohde + dir * _cam_nyt) + jolt, to_global(_cam_kohde))


## Mahtuvatko pisteet kuvaan, kun kamera on suunnassa dir etäisyydellä d.
func _mahtuu(look: Vector3, dir: Vector3, d: float, pts: Array) -> bool:
	var size := get_viewport().get_visible_rect().size
	_cam.look_at_from_position(to_global(look + dir * d), to_global(look))
	for p: Vector3 in pts:
		if _cam.is_position_behind(p):
			return false
		var q := _cam.unproject_position(p)
		if q.x < size.x * 0.08 or q.x > size.x * 0.92 or q.y < size.y * 0.13 or q.y > size.y * 0.74:
			return false
	return true


# --- Käyttöliittymä -------------------------------------------------------------------------------------------------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	_hud.add_child(_ui)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)


func _wrap(s: String, fs: int, width: float) -> Array[String]:
	var font := ThemeDB.fallback_font
	var out: Array[String] = []
	var cur := ""
	for word in s.split(" "):
		var t := (cur + " " + word).strip_edges()
		if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width and cur != "":
			out.append(cur)
			cur = word
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out


func _bubble(who: Node3D, text: String, k: float, fill := Color.WHITE) -> void:
	var head := to_global(who.position + Vector3(0, 2.05, 0))
	if _cam.is_position_behind(head):
		return
	var s := _ui.size
	var font := ThemeDB.fallback_font
	var tip := _cam.unproject_position(head)
	var fs := int(20 * k)
	var lines := _wrap(text, fs, 400 * k)
	var w := 0.0
	for ln in lines:
		w = maxf(w, font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	w += 30 * k
	var hgt := (16 + lines.size() * 26) * k
	var br := Rect2(clampf(tip.x - w * 0.5, 8 * k, s.x - w - 8 * k), maxf(112 * k, tip.y - hgt - 34 * k), w, hgt)
	var base := Vector2(clampf(tip.x, br.position.x + 16 * k, br.end.x - 16 * k), br.end.y)
	_ui.draw_colored_polygon(PackedVector2Array([base + Vector2(-10 * k, -1), base + Vector2(10 * k, -1), Vector2(tip.x, maxf(tip.y, base.y + 8 * k))]), fill)
	MG.box(_ui, br, fill, int(12 * k), int(3 * k), Color(0.12, 0.1, 0.08), 2)
	for i in lines.size():
		_ui.draw_string(font, br.position + Vector2(15 * k, (30 + i * 26) * k), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.12, 0.1, 0.08))


func _draw_ui() -> void:
	var s := _ui.size
	var font := ThemeDB.fallback_font
	var k := s.y / 720.0
	var dark := Color(0.07, 0.08, 0.06, 0.86)
	var cream := Color(0.95, 0.94, 0.88)
	# Tilanne vasemmalla ylhäällä.
	var r := Rect2(14 * k, 14 * k, 300 * k, 88 * k)
	MG.box(_ui, r, dark, int(10 * k), int(4 * k), Color(0.6, 0.6, 0.45), 1)
	var vaihe: String = {"alku": "järjestäytyminen", "komento": "komento", "puhe": "komentajan puhe", "vala": "vala", "marssi": "marssi", "loppu": "loppu"}[phase]
	_ui.draw_string(font, r.position + Vector2(12, 26) * k, "VALATILAISUUS · %s" % vaihe, HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * k), Color(1.0, 0.88, 0.5))
	_ui.draw_string(font, r.position + Vector2(12, 52) * k, "Asento %d %%   Vala %d %%" % [roundi(asento_osuus() * 100.0) if _asento_t > 0.0 else 0,
		roundi(vala_osuus() * 100.0) if _vala_total > 0.0 else 0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), cream)
	_ui.draw_string(font, r.position + Vector2(12, 76) * k, "Komennot ja pokka %d / %d" % [ok, tapahtumia], HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), cream)
	# Puhekuplat: puhuja ja kuiskaava vierustoveri.
	if _say != "" and is_instance_valid(_say_who):
		_bubble(_say_who, _say, k)
	if not _giggle.is_empty():
		_bubble(_people[PELKONEN], String(_giggle.line), k, Color(1.0, 0.97, 0.8))
	# Nuoli oman hahmon yläpuolelle.
	var me_h := to_global((_people[ME] as Node3D).position + Vector3(0, 2.12, 0))
	if not _cam.is_position_behind(me_h):
		var q := _cam.unproject_position(me_h)
		var col := _flash_col if _flash > 0.0 else Color(1.0, 0.85, 0.3)
		_ui.draw_colored_polygon(PackedVector2Array([q, q + Vector2(-12, -20) * k, q + Vector2(12, -20) * k]), col)
		_ui.draw_polyline(PackedVector2Array([q, q + Vector2(-12, -20) * k, q + Vector2(12, -20) * k, q]), Color(0.15, 0.1, 0.05), 2.0)
	var cx := s.x * 0.5
	if phase == "puhe":
		# Huojuntamittari: vihreä alue keskellä, merkki = oma huojunta, nuoli = tuulen suunta ja voima.
		var gw := 460.0 * k
		var gr := Rect2(cx - gw * 0.5, s.y - 176 * k, gw, 64 * k)
		MG.box(_ui, gr, dark, int(10 * k), int(3 * k), Color(0.6, 0.6, 0.45), 1)
		_ui.draw_string(font, gr.position + Vector2(0, 20 * k), "PYSY ASENNOSSA", HORIZONTAL_ALIGNMENT_CENTER, gw, int(14 * k), Color(1.0, 0.88, 0.5))
		var tr := Rect2(gr.position.x + 20 * k, gr.position.y + 30 * k, gw - 40 * k, 16 * k)
		_ui.draw_rect(tr, Color(0.45, 0.16, 0.14))
		_ui.draw_rect(Rect2(tr.position.x + tr.size.x * (0.5 - VYOHYKE * 0.5), tr.position.y, tr.size.x * VYOHYKE, tr.size.y), Color(0.25, 0.62, 0.3))
		_ui.draw_rect(tr, Color(0.9, 0.9, 0.8), false, 1.5)
		var mx := tr.position.x + tr.size.x * (0.5 + clampf(sway, -1.0, 1.0) * 0.5)
		var inzone := absf(sway) < VYOHYKE
		_ui.draw_rect(Rect2(mx - 4 * k, tr.position.y - 5 * k, 8 * k, tr.size.y + 10 * k), Color(1, 1, 1) if inzone else Color(1.0, 0.8, 0.3))
		_ui.draw_rect(Rect2(mx - 4 * k, tr.position.y - 5 * k, 8 * k, tr.size.y + 10 * k), Color(0.1, 0.1, 0.1), false, 1.5)
		if absf(wind) > 0.08:
			var ax := cx + signf(wind) * (gw * 0.5 + 16 * k)
			var al := (18.0 + 30.0 * absf(wind)) * k * signf(wind)
			var ay := gr.position.y + gr.size.y * 0.5
			_ui.draw_line(Vector2(ax, ay), Vector2(ax + al, ay), Color(0.85, 0.93, 1.0), 5.0 * k)
			_ui.draw_colored_polygon(PackedVector2Array([Vector2(ax + al, ay - 10 * k), Vector2(ax + al, ay + 10 * k), Vector2(ax + al + 14 * k * signf(wind), ay)]),
				Color(0.85, 0.93, 1.0))
			_ui.draw_string(font, Vector2(ax + (6 * k if wind > 0.0 else -54 * k), ay - 14 * k), "tuuli", HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * k), Color(0.85, 0.93, 1.0))
		if not _giggle.is_empty():
			var nw := 380.0 * k
			var nr := Rect2(cx - nw * 0.5, s.y - 262 * k, nw, 66 * k)
			MG.box(_ui, nr, Color(0.25, 0.18, 0.05, 0.92), int(10 * k), int(3 * k), Color(1.0, 0.85, 0.3), 2)
			_ui.draw_string(font, nr.position + Vector2(0, 28 * k), "PIDÄTÄ NAURU: %s" % Settings.cap("back"), HORIZONTAL_ALIGNMENT_CENTER, nw, int(20 * k), Color(1.0, 0.9, 0.5))
			_ui.draw_rect(Rect2(nr.position.x + 20 * k, nr.position.y + 42 * k, (nw - 40 * k) * clampf(float(_giggle.t) / NAURU_S, 0.0, 1.0), 10 * k), Color(1.0, 0.85, 0.3))
	elif phase == "vala" and not _segs.is_empty():
		# Aikajana: harmaa = esilukija lukee (ole hiljaa), kulta = joukko toistaa (huuda). Soittoviiva 30 % kohdalla.
		var tw := 640.0 * k
		var tr2 := Rect2(cx - tw * 0.5, s.y - 190 * k, tw, 84 * k)
		MG.box(_ui, tr2, dark, int(10 * k), int(3 * k), Color(0.6, 0.6, 0.45), 1)
		var pxs := 70.0 * k
		var x0 := tr2.position.x + tw * 0.3
		var by := tr2.position.y + 36 * k
		for sg: Dictionary in _segs:
			var a := x0 + (float(sg.t0) - _vala_t) * pxs
			var b := x0 + (float(sg.t1) - _vala_t) * pxs
			a = clampf(a, tr2.position.x + 8 * k, tr2.end.x - 8 * k)
			b = clampf(b, tr2.position.x + 8 * k, tr2.end.x - 8 * k)
			if b - a < 2.0:
				continue
			var joukko := String(sg.who) == "j"
			_ui.draw_rect(Rect2(a, by, b - a, 30 * k), Color(0.95, 0.75, 0.25) if joukko else Color(0.5, 0.52, 0.55))
			_ui.draw_rect(Rect2(a, by, b - a, 30 * k), Color(0.1, 0.1, 0.1), false, 1.5)
			if b - a > 86 * k:
				_ui.draw_string(font, Vector2(a + 8 * k, by + 21 * k), "HUUDA" if joukko else "hiljaa", HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * k),
					Color(0.15, 0.1, 0.02) if joukko else Color(0.95, 0.95, 0.95))
		_ui.draw_line(Vector2(x0, by - 8 * k), Vector2(x0, by + 38 * k), Color(1, 1, 1), 3.0 * k)
		var now := _seg_at(_vala_t)
		var txt := "Odota…"
		if now >= 0:
			txt = "Joukko toistaa: pidä %s pohjassa" % Settings.cap("interact") if String(_segs[now].who) == "j" else "Esilukija lukee: ole hiljaa"
		_ui.draw_string(font, tr2.position + Vector2(0, 24 * k), txt, HORIZONTAL_ALIGNMENT_CENTER, tw, int(17 * k), Color(1.0, 0.88, 0.5))
		# Oma ääni: suukuvake viivan päällä.
		if _voice:
			for rr in 3:
				_ui.draw_arc(Vector2(x0 + 4 * k, by + 15 * k), (10 + rr * 7) * k, -0.7, 0.7, 10, Color(1, 1, 1, 0.9 - rr * 0.25), 2.5 * k)
	if _note_t > 0.0 and _note != "":
		var fs := int(18 * k)
		var nw2 := minf(s.x - 40 * k, font.get_string_size(_note, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 40 * k)
		var nr2 := Rect2(cx - nw2 * 0.5, 112 * k, nw2, 40 * k)
		MG.box(_ui, nr2, Color(0.07, 0.08, 0.06, 0.88), int(10 * k), int(3 * k), _note_col, 2)
		_ui.draw_string(font, nr2.position + Vector2(0, 27 * k), _note, HORIZONTAL_ALIGNMENT_CENTER, nw2, fs, _note_col)
	if phase == "loppu":
		var bw := 600 * k
		var bp := Vector2((s.x - bw) * 0.5, s.y * 0.52)
		MG.box(_ui, Rect2(bp, Vector2(bw, 150 * k)), Color(0.96, 0.92, 0.8, 0.96), 8, 0, Color(0.35, 0.25, 0.15), 3)
		_ui.draw_string(font, bp + Vector2(20, 42) * k, "Valatilaisuus: %d pistettä, %s" % [pisteet(), grade().to_lower()], HORIZONTAL_ALIGNMENT_LEFT, bw - 40 * k,
			int(25 * k), Color(0.12, 0.08, 0.05))
		_ui.draw_string(font, bp + Vector2(20, 78) * k, "Asennossa %d %% puheen ajasta, horjahduksia %d" % [roundi(asento_osuus() * 100.0), horjahdukset],
			HORIZONTAL_ALIGNMENT_LEFT, bw - 40 * k, int(18 * k), Color(0.35, 0.22, 0.1))
		_ui.draw_string(font, bp + Vector2(20, 104) * k, "Vala oikeaan aikaan %d %%, huusit esilukijan päälle %d kertaa" % [roundi(vala_osuus() * 100.0), huudot_vaarin],
			HORIZONTAL_ALIGNMENT_LEFT, bw - 40 * k, int(18 * k), Color(0.35, 0.22, 0.1))
		_ui.draw_string(font, bp + Vector2(20, 130) * k, "Komennot ja pokka %d / %d" % [ok, tapahtumia], HORIZONTAL_ALIGNMENT_LEFT, bw - 40 * k, int(18 * k),
			Color(0.35, 0.22, 0.1))


# --- Testi ----------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	return {"phase": phase, "sway": sway, "wind": wind, "ok": ok, "tapahtumia": tapahtumia, "horjahdukset": horjahdukset, "cmd": String(_cmd.get("tila", "")),
		"cmd_key": String(_cmd.get("key", "")), "answered": bool(_cmd.get("answered", false)), "giggle": not _giggle.is_empty(), "seg": _seg_now,
		"who": String(_segs[_seg_now].who) if _seg_now >= 0 else "", "vala_t": _vala_t, "segs": _segs.size(), "t": _t}


func me() -> Node3D:
	return _people[ME]


func cam() -> Camera3D:
	return _cam


func people() -> Array:
	return _people


func set_sway(v: float) -> void:
	sway = v


func set_hud(v: bool) -> void:
	_hud.visible = v


## Testin lähikuva: kiinteä kamera pelin kehyksessä (tyhjä = pelin kamera).
func set_cam(pos := Vector3.ZERO, target := Vector3.ZERO) -> void:
	_cam_fix.clear()
	if pos != target:
		_cam_fix.append(pos)
		_cam_fix.append(target)


## Hahmon pituus ruudulla (px).
func px(ch: Node3D) -> float:
	return _cam.unproject_position(to_global(ch.position)).distance_to(_cam.unproject_position(to_global(ch.position + Vector3(0, 1.8, 0))))


func screen_points() -> Dictionary:
	var out := {"pelaaja": _cam.unproject_position(to_global((_people[ME] as Node3D).position + Vector3(0, 0.9, 0))),
		"komentaja": _cam.unproject_position(to_global(KOMENTAJA + Vector3(0, 0.9, 0))), "esilukija": _cam.unproject_position(to_global(ESILUKIJA + Vector3(0, 0.9, 0))),
		"lippu": _cam.unproject_position(to_global(LIPPU + Vector3(0, 2.4, 0))), "vasen": _cam.unproject_position(to_global((_people[0] as Node3D).position)),
		"oikea": _cam.unproject_position(to_global((_people[COLS - 1] as Node3D).position))}
	return out
