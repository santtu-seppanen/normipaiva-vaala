extends CanvasLayer
## Kevätjuhla ja Suvivirsi Vaalan kirkossa (#111 idea 20, main.gd _start_suvivirsi): pelaaja on kanttorin ja
## lapsikuoron apuri. Oma 3D-lavastus SubViewportissa: kirkkosali (valkoiset seinät, itään nouseva pulpettikatto ja
## kattoikkunanauha kuten ulkoa, vaala_talot.gd kirkko), alttari, urut ja kanttori, lapsikuoro korokkeella, opettaja,
## seurakunta penkeissä ja pelaajan hahmo kuoron päässä. Sisätilasta ei ole kuvaa: sisustus on keksitty.
## Vaiheet: (1) nuotit: hae nuottikaapista virsitaulun numeron nuotit (kolme vihkoa), (2) alkusävel: puhalla äänipillistä
## kuorolle oikea sävel, (3) virsi: urkujen alkusoitto ja kolme säkeistöä; nuotit liukuvat viivastolla vasemmalle ja
## laulajan merkki pidetään nuotin korkeudella (ylös/alas) soittoviivalla. Sävelmä: ruotsalainen 1697 (tekijä tuntematon,
## vapaa), luettu Commonsin nuottikuvasta Den_blomstertid_nu_kommer.png (F-duuri); 1. säkeen lopussa suomalainen
## nouseva kulku (f g a). Virren sanoja ei näytetä. Urkujen ja laulun äänet syntetisoidaan (siniaallot).

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Riemu := preload("res://scripts/riemu.gd")

const VIRSI := "571"
const VIHKOT: Array[String] = ["517", "571", "577"]
const PILLI: Array = [["F", 65], ["G", 67], ["A", 69], ["B", 70], ["C", 72]]
const ALKU := 2  # oikea pillin sävel (A)
const TEMPO: Array[float] = [96.0, 100.0, 104.0]  # säkeistöjen tempo (iskua/min)
## Sävelmä: [midi, kesto iskuina]; säkeistö = A A B C (jokainen 16 iskua kohotahteineen).
const FA := [[69, 1], [69, 1], [67, 1], [65, 1], [64, 1], [65, 2], [67, 1], [69, 1], [72, 1], [72, 1], [70, 1], [70, 1], [69, 3]]
const FB := [[72, 1], [74, 1], [72, 1], [70, 1], [69, 1], [67, 2], [67, 1], [69, 1], [70, 1], [70, 1], [69, 1], [69, 1], [67, 3]]
const FC := [[67, 1], [69, 1], [67, 1], [65, 1], [64, 1], [62, 2], [62, 1], [60, 1], [62, 1], [65, 1], [65, 1], [64, 1], [65, 3]]
const TASOT: Array[int] = [60, 62, 64, 65, 67, 69, 70, 72, 74]  # viivaston tasot c1 … d2 (0 = c1)
const TASO_NIMI: Array[String] = ["c", "d", "e", "f", "g", "a", "b", "c", "d"]
const OK_OSUUS := 0.5  # nuotti on laulettu oikein, kun merkki on tasolla vähintään tämän osan kestosta
const PUOLI_OSUUS := 0.25
const PX_S := 150.0
const RATE := 11025
const KANTTORI := {"model": "female", "shirt": Color(0.16, 0.16, 0.2), "pants": Color(0.16, 0.16, 0.2), "hair": "Hair_Buns",
	"hair_color": Color(0.55, 0.5, 0.45), "height": 1.66, "belly": 0.3}
const OPETTAJA := {"model": "female", "shirt": Color(0.75, 0.82, 0.9), "pants": Color(0.2, 0.25, 0.4), "hair": "Hair_Long",
	"hair_color": Color(0.35, 0.22, 0.12), "height": 1.68, "belly": 0.2}

static var _tones := {}

var bot := false

var _vp: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _hud_c: Control
var _keys: Control
var _kanttori: Node3D
var _ope: Node3D
var _me: Node3D
var _kids: Array[Node3D] = []
var _vihko3d: Node3D
var _keys_y := 1.0
var _keys_z := -7.3
var _hands: Array = []
var _organ: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _phase := "nuotit"  # nuotit | savel | virsi | loppu
var _sel := 0
var _virheet := 0
var _busy := 1.0
var _done := false
var _bubble := ""
var _bubble_t := 0.0
var _bubble_who: Node3D
var _notes: Array = []  # {t, dur, midi, taso, sak (−1 = alkusoitto), held, tila ("" | ok | puoli | ohi), soi}
var _clock := -1.0  # virren kello (s); alkaa vaiheessa virsi
var _end_t := 0.0
var _cursor := 5
var _last_voice := -1
var _neuvo := false
var _bot_t := 0.4


# --- Äänet --------------------------------------------------------------------------------------------------------

## Yksi sävel: urut (perusääni, oktaavit ja kvintti, pitkä) tai lauluääni (värinä, lyhyt). Välimuistissa.
static func tone(midi: int, voice: bool) -> AudioStreamWAV:
	var key := ("v" if voice else "u") + str(midi)
	if _tones.has(key):
		return _tones[key]
	var hz := 440.0 * pow(2.0, (midi - 69) / 12.0)
	var secs := 0.9 if voice else 2.1
	var n := int(RATE * secs)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var s := 0.0
		if voice:
			var ph := TAU * hz * t + 0.5 * sin(TAU * 5.5 * t)
			s = 0.55 * sin(ph) + 0.22 * sin(2.0 * ph) + 0.08 * sin(3.0 * ph)
		else:
			var ph2 := TAU * hz * t
			s = 0.4 * sin(ph2) + 0.22 * sin(2.0 * ph2) + 0.1 * sin(3.0 * ph2) + 0.07 * sin(4.0 * ph2) + 0.2 * sin(0.5 * ph2)
		var env := minf(1.0, t / 0.03) * minf(1.0, (secs - t) / 0.15)
		pcm.encode_s16(i * 2, int(clampf(s * env * 0.6, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = pcm
	_tones[key] = w
	return w


func _play_organ(midi: int) -> void:
	_organ.stream = tone(midi, false)
	_organ.play()


func _play_voice(midi: int) -> void:
	_voice.stream = tone(midi, true)
	_voice.play()


# --- Rakennus -----------------------------------------------------------------------------------------------------

func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 7
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.size = Vector2i(get_viewport().get_visible_rect().size)
	svc.add_child(_vp)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_build_stage()
	_organ = AudioStreamPlayer.new()
	_organ.volume_db = -9.0
	add_child(_organ)
	_voice = AudioStreamPlayer.new()
	_voice.volume_db = -13.0
	add_child(_voice)
	for m: int in TASOT:
		tone(m, false)
		tone(m, true)
	_build_notes()
	var hud := CanvasLayer.new()
	hud.layer = 8
	add_child(hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	hud.add_child(_keys)
	_say(_kanttori, "Hyvä kun tulit avuksi. Hae nuottikaapista päivän virren nuotit: numero on virsitaulussa.", 7.0)
	_update_keys()


func _m(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, m: Material, segs := 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _kyltti(text: String, bg: Color, fg: Color, korkeus: float, reuna: Color) -> Node3D:
	var pl := B.sign_plate(_stage, text, bg, fg, 0.3, 44, reuna, "antiikva", {"laji": 2, "ruuvit": 0.0, "kuluma": 0.2})
	Kyltit.skaalaa(pl, korkeus / float(pl.get_meta("height")))
	return pl


## Kirkon penkki: istuinlauta, selkänoja (+Z-puolella, istujat katsovat alttarille -Z) ja päädyt.
func _pew(x0: float, x1: float, z: float, m: Material) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) / 2.0
	_box(_stage, Vector3(w, 0.05, 0.42), Vector3(cx, 0.45, z), m)
	_box(_stage, Vector3(w, 0.52, 0.04), Vector3(cx, 0.72, z + 0.23), m)
	_box(_stage, Vector3(w, 0.1, 0.03), Vector3(cx, 0.28, z - 0.18), m)
	for ex: float in [x0, x1]:
		_box(_stage, Vector3(0.05, 0.98, 0.52), Vector3(ex, 0.49, z + 0.02), m)


func _sit(look: Dictionary, x: float, z: float, anim := "Sitting_Idle") -> Node3D:
	var c := Looks.make(_stage, look)
	c.play(anim, 0.0)
	c.anim.advance(randf_range(0.0, 2.0))
	Pose.seat(c, Vector3(0, 0, -1), Vector3(x, 0.475, z))
	Pose.feet_to_floor(c, 0.0, Vector3(0, 0, -1))
	return c


func _build_stage() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 571
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.75, 0.8, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.88, 0.96)
	env.ambient_light_energy = 0.46
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	_stage.add_child(we)
	var sun := DirectionalLight3D.new()  # kevätaamun valo kattoikkunanauhasta (itä = +X)
	sun.rotation_degrees = Vector3(-33, 62, 0)
	sun.light_energy = 1.05
	sun.light_color = Color(1.0, 0.91, 0.74)
	sun.directional_shadow_max_distance = 30.0
	sun.shadow_enabled = true
	_stage.add_child(sun)
	var white := _m(Color(0.93, 0.92, 0.88))
	var wood := _m(Color(0.66, 0.5, 0.32), 0.7)
	var wood_d := _m(Color(0.45, 0.32, 0.2), 0.7)
	var floor_m := _m(Color(0.55, 0.47, 0.38), 0.6)
	# Sali: x -6…6, z -9 (alttaripääty) … 9; pulpettikatto 5,0 m (länsi, -X) → 7,4 m (itä, +X).
	_box(_stage, Vector3(12.4, 0.1, 18.4), Vector3(0, -0.05, 0), floor_m)
	_box(_stage, Vector3(1.8, 0.012, 18.0), Vector3(0, 0.006, 0), _m(Color(0.5, 0.16, 0.16), 0.95))  # käytävämatto
	_box(_stage, Vector3(0.2, 5.0, 18.4), Vector3(-6.1, 2.5, 0), white)
	_box(_stage, Vector3(0.2, 7.4, 18.4), Vector3(6.1, 3.7, 0), white).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(_stage, Vector3(12.4, 7.4, 0.2), Vector3(0, 3.7, -9.1), white)
	_box(_stage, Vector3(12.4, 7.4, 0.2), Vector3(0, 3.7, 9.1), white).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var katto := _box(_stage, Vector3(12.6, 0.12, 18.4), Vector3(0, 6.26, 0), _m(Color(0.78, 0.64, 0.44), 0.7))
	katto.rotation.z = atan2(2.4, 12.0)
	# Aurinko paistaa vain ikkunanauhasta: seinän umpiosat ja ikkunoiden välit varjostavat, itse seinä ei.
	for v: Array in [[Vector3(0.1, 5.25, 26), Vector3(6.1, 2.62, 3.0)], [Vector3(0.1, 1.2, 26), Vector3(6.1, 7.15, 3.0)]]:
		_box(_stage, v[0], v[1], white).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for k in 11:
		_box(_stage, Vector3(0.1, 1.4, 0.5), Vector3(6.1, 5.9, -9.1 + k * 2.2), white).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var tayte := OmniLight3D.new()  # kynttilöiden ja kattolamppujen lämmin täyte alttarilla
	tayte.position = Vector3(0, 4.2, -5.6)
	tayte.light_color = Color(1.0, 0.86, 0.66)
	tayte.light_energy = 0.7
	tayte.omni_range = 8.0
	_stage.add_child(tayte)
	for k in 48:  # lattialautojen saumat ja seinien paneeliraot
		_box(_stage, Vector3(0.012, 0.004, 18.0), Vector3(-5.9 + k * 0.25, 0.003, 0), wood_d)
	for k in 40:
		_box(_stage, Vector3(0.012, 1.1, 0.012), Vector3(-5.85 + k * 0.3, 0.55, -8.995), wood_d)
	_box(_stage, Vector3(12.0, 1.1, 0.02), Vector3(0, 0.55, -9.0), wood)
	_box(_stage, Vector3(12.0, 0.06, 0.05), Vector3(0, 1.12, -8.98), wood_d)
	for k in 7:  # kattopalkit
		var pk := _box(_stage, Vector3(12.5, 0.26, 0.16), Vector3(0, 6.08, -7.8 + k * 2.6), wood_d)
		pk.rotation.z = atan2(2.4, 12.0)
	# Kattoikkunanauha idän korkealla seinällä ja lännen kapeat ikkunat.
	var lasi := B.unshaded(Color(0.93, 0.96, 1.0))
	for k in 8:
		_box(_stage, Vector3(0.04, 1.3, 1.7), Vector3(5.98, 5.9, -8.0 + k * 2.2), lasi).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 5:
		_box(_stage, Vector3(0.04, 2.2, 0.6), Vector3(-5.98, 2.3, -7.0 + k * 3.2), lasi)
	# Alttarikoroke, alttaripöytä, kynttilät, risti ja alttarikaide.
	_box(_stage, Vector3(7.0, 0.16, 2.6), Vector3(0, 0.08, -7.7), _m(Color(0.6, 0.52, 0.42), 0.6))
	_box(_stage, Vector3(6.4, 0.16, 2.1), Vector3(0, 0.24, -7.95), _m(Color(0.62, 0.54, 0.44), 0.6))
	_box(_stage, Vector3(2.2, 0.9, 0.9), Vector3(0, 0.77, -8.3), wood)
	_box(_stage, Vector3(2.4, 0.03, 1.0), Vector3(0, 1.235, -8.3), _m(Color(0.97, 0.97, 0.95), 0.9))
	_box(_stage, Vector3(0.7, 0.5, 0.012), Vector3(0, 0.98, -7.79), _m(Color(0.2, 0.5, 0.3), 0.9))  # vihreä antependium
	for sx: float in [-0.8, 0.8]:
		_cyl(_stage, 0.035, 0.22, Vector3(sx, 1.36, -8.3), _m(Color(0.8, 0.68, 0.3), 0.3, 0.8))
		_cyl(_stage, 0.018, 0.26, Vector3(sx, 1.6, -8.3), _m(Color(0.97, 0.95, 0.88), 0.6))
		var liekki := _cyl(_stage, 0.014, 0.05, Vector3(sx, 1.755, -8.3), B.unshaded(Color(1.0, 0.8, 0.35)), 6)
		liekki.scale = Vector3(1, 1, 1)
	_box(_stage, Vector3(0.14, 1.9, 0.08), Vector3(0, 3.05, -8.95), wood_d)  # risti alttariseinällä
	_box(_stage, Vector3(1.0, 0.14, 0.08), Vector3(0, 3.45, -8.95), wood_d)
	for sx: float in [-1.0, 1.0]:
		_box(_stage, Vector3(1.9, 0.06, 0.1), Vector3(sx * 1.75, 0.92, -6.55), wood)
		for k in 4:
			_box(_stage, Vector3(0.05, 0.6, 0.05), Vector3(sx * (0.9 + k * 0.57), 0.62, -6.55), wood)
	# Kukkamaljakot (koivunoksat) alttarin sivuilla: kevätjuhla.
	for sx: float in [-1.5, 1.5]:
		_cyl(_stage, 0.12, 0.4, Vector3(sx, 0.52, -8.5), _m(Color(0.85, 0.85, 0.8), 0.4))
		for k in 5:
			var oksa := _box(_stage, Vector3(0.02, 1.0, 0.02), Vector3(sx + 0.06 * (k - 2), 1.2, -8.5), _m(Color(0.9, 0.9, 0.86)))
			oksa.rotation.z = 0.12 * (k - 2)
			for i in 26:  # koivun pienet lehdet oksan yläosassa
				var u := rng.randf()
				var lehti := _box(_stage, Vector3(0.055, 0.004, 0.04), Vector3(sx + 0.06 * (k - 2) - 0.13 * (k - 2) * (u - 0.4) * -1.0, 1.25 + u * 0.55, -8.5)
					+ Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.05, _m(Color(0.33, 0.55, 0.2).lerp(Color(0.62, 0.8, 0.36), rng.randf())))
				lehti.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
	# Saarnatuoli vasemmalla ja virsitaulu sen yläpuolella seinällä.
	_box(_stage, Vector3(1.1, 1.25, 1.1), Vector3(-4.6, 0.62, -7.9), wood)
	_box(_stage, Vector3(0.6, 0.04, 0.4), Vector3(-4.6, 1.33, -7.5), wood_d, Vector3(0.4, 0, 0))
	_box(_stage, Vector3(0.9, 1.3, 0.05), Vector3(-3.1, 3.0, -8.96), wood_d)
	var otsikko := _kyltti("VIRRET", Color(0.45, 0.32, 0.2), Color(0.95, 0.9, 0.75), 0.16, Color(0.45, 0.32, 0.2))
	otsikko.position = Vector3(-3.1, 3.48, -8.92)
	var numero := _kyltti(VIRSI, Color(0.97, 0.97, 0.94), Color(0.08, 0.08, 0.1), 0.42, Color(0.2, 0.2, 0.22))
	numero.position = Vector3(-3.1, 3.02, -8.92)
	# Urut oikealla edessä: pillikaappi seinää vasten, soittopöytä, nuottiteline, penkki ja kanttori selin seurakuntaan.
	var ox := 4.0
	_box(_stage, Vector3(2.6, 2.0, 0.9), Vector3(ox, 1.0, -8.4), wood)
	_box(_stage, Vector3(2.7, 0.12, 1.0), Vector3(ox, 3.75, -8.4), wood_d)
	var tina := _m(Color(0.78, 0.79, 0.8), 0.3, 0.8)
	for k in 13:
		var ph := 1.0 + 0.62 * (1.0 - absf(k - 6.0) / 6.0)
		_cyl(_stage, 0.075, ph, Vector3(ox - 1.14 + k * 0.19, 2.0 + ph / 2.0, -8.0), tina, 10)
		_box(_stage, Vector3(0.09, 0.03, 0.02), Vector3(ox - 1.14 + k * 0.19, 2.22, -7.925), _m(Color(0.1, 0.1, 0.1)))  # pillin suu
	for sx: float in [-1.3, 1.3]:
		_box(_stage, Vector3(0.1, 1.75, 0.9), Vector3(ox + sx, 2.87, -8.4), wood)
	# Kanttori ensin (kädet edessä, Driving-asento), ja soittopöytä sovitetaan käsiin: koskettimisto ranteiden alle.
	_box(_stage, Vector3(1.1, 0.06, 0.36), Vector3(ox, 0.56, -6.75), wood)  # urkupenkki
	for sx: float in [-0.5, 0.5]:
		_box(_stage, Vector3(0.06, 0.56, 0.34), Vector3(ox + sx, 0.28, -6.75), wood)
	_kanttori = Looks.make(_stage, KANTTORI)
	_kanttori.play("Driving", 0.0)
	Pose.seat(_kanttori, Vector3(0, 0, -1), Vector3(ox, 0.59, -6.75))
	Pose.feet_to_floor(_kanttori, 0.0, Vector3(0, 0, -1))
	var hl: Vector3 = _kanttori.transform * _kanttori.bone_position("hand_l")
	var hr: Vector3 = _kanttori.transform * _kanttori.bone_position("hand_r")
	_keys_y = minf(hl.y, hr.y) - 0.075  # koskettimien yläpinta: ranneluu sormien paksuuden verran ylempänä
	_keys_z = (hl.z + hr.z) / 2.0 - 0.07  # sormet ulottuvat ranteesta eteenpäin
	_hands = [hl, hr]
	var ky := _keys_y
	var kz := _keys_z
	var kaappi_z := -7.95  # pillikaapin etupinta
	_box(_stage, Vector3(1.5, ky - 0.05, (kz - 0.1) - kaappi_z), Vector3(ox, (ky - 0.05) / 2.0, (kz - 0.1 + kaappi_z) / 2.0), wood)  # soittopöydän runko
	_box(_stage, Vector3(1.5, 0.05, 0.3), Vector3(ox, ky - 0.045, kz + 0.01), wood)  # koskettimiston alusta (polvet mahtuvat alle)
	_box(_stage, Vector3(1.3, 0.03, 0.2), Vector3(ox, ky - 0.015, kz), _m(Color(0.96, 0.95, 0.9), 0.4))  # koskettimisto
	for k in 18:
		if k % 7 != 2 and k % 7 != 6:
			_box(_stage, Vector3(0.035, 0.02, 0.11), Vector3(ox - 0.6 + k * 0.07, ky + 0.01, kz - 0.04), _m(Color(0.08, 0.08, 0.08), 0.4))
	_box(_stage, Vector3(1.5, 0.55, (kz - 0.21) - kaappi_z), Vector3(ox, ky + 0.225, (kz - 0.21 + kaappi_z) / 2.0), wood)  # äänikertalauta koskettimien takana
	_box(_stage, Vector3(0.7, 0.42, 0.02), Vector3(ox, ky + 0.3, kz - 0.155), wood_d, Vector3(-0.2, 0, 0))  # nuottiteline (nojaa äänikertalautaan)
	_vihko3d = Node3D.new()
	_vihko3d.position = Vector3(ox, ky + 0.31, kz - 0.14)
	_vihko3d.rotation.x = -0.2
	_vihko3d.visible = false
	_stage.add_child(_vihko3d)
	for sx: float in [-0.16, 0.16]:
		_box(_vihko3d, Vector3(0.3, 0.38, 0.006), Vector3(sx, 0, 0.012), _m(Color(0.97, 0.96, 0.9), 0.9))
		for k in 5:
			_box(_vihko3d, Vector3(0.24, 0.004, 0.002), Vector3(sx, 0.14 - k * 0.065, 0.017), _m(Color(0.15, 0.15, 0.15)))
	# Lapsikuoro vasemmalla alttarikaiteen edessä: eturivi lattialla, takarivi korokkeella. Kasvot seurakuntaan (+Z).
	_box(_stage, Vector3(3.4, 0.24, 0.6), Vector3(-2.85, 0.12, -6.05), wood)
	var paidat := [Color(0.97, 0.97, 0.95), Color(0.9, 0.93, 0.98), Color(0.98, 0.92, 0.85), Color(0.85, 0.9, 0.8), Color(0.95, 0.85, 0.85)]
	var tukat := [Color(0.85, 0.75, 0.45), Color(0.6, 0.45, 0.25), Color(0.35, 0.22, 0.12), Color(0.9, 0.82, 0.55)]
	for k in 9:
		var taka := k >= 5
		var look := {"shirt": paidat[rng.randi() % paidat.size()], "pants": [Color(0.15, 0.18, 0.3), Color(0.3, 0.3, 0.34), Color(0.5, 0.2, 0.25)][rng.randi() % 3],
			"hair": ["Hair_SimpleParted", "Hair_Long", "Hair_Buzzed", "Hair_Buns"][rng.randi() % 4], "hair_color": tukat[rng.randi() % tukat.size()],
			"height": rng.randf_range(1.28, 1.42) if taka else rng.randf_range(1.12, 1.28), "belly": 0.0}
		if rng.randf() < 0.55:
			look["model"] = "female"
		var kid := Looks.make(_stage, look)
		kid.position = Vector3(-4.05 + (k - 5) * 0.72 + 0.36, 0.24, -6.05) if taka else Vector3(-4.25 + k * 0.7, 0, -5.4)
		kid.rotation.y = PI
		kid.play("Idle", 0.0)
		kid.anim.advance(rng.randf_range(0.0, 2.0))
		_kids.append(kid)
	_ope = Looks.make(_stage, OPETTAJA)
	_ope.position = Vector3(-5.0, 0, -5.6)
	_ope.rotation.y = PI - 0.5
	_ope.play("Idle", 0.0)
	_box(_ope, Vector3(0.24, 0.05, 0.32), Vector3(0.0, 1.02, -0.3), _m(Color(0.97, 0.97, 0.94), 0.9))  # todistuspino käsivarrella
	_me = Looks.make(_stage, Looks.player())
	_me.position = Vector3(-0.72, 0, -5.4)  # kuoron oikeassa päässä
	_me.rotation.y = PI
	_me.play("Idle", 0.0)
	# Penkit ja seurakunta: vanhempia ja isovanhempia eturiveissä (selin kameraan).
	for z: float in [-3.4, -2.0, -0.6, 0.8]:
		_pew(-5.3, -1.0, z, wood)
		_pew(1.0, 5.3, z, wood)
	var vaki := [[-4.4, -3.4], [-3.2, -3.4], [-1.8, -3.4], [1.7, -3.4], [3.0, -3.4], [4.6, -3.4], [-4.8, -2.0], [-2.6, -2.0], [2.2, -2.0], [3.8, -2.0],
		[-3.8, -0.6], [-1.7, -0.6], [1.6, -0.6], [4.4, -0.6]]
	var juhla := [Color(0.9, 0.9, 0.92), Color(0.3, 0.35, 0.5), Color(0.75, 0.6, 0.7), Color(0.5, 0.6, 0.5), Color(0.85, 0.8, 0.65), Color(0.25, 0.25, 0.3)]
	for q: Array in vaki:
		var look2 := {"shirt": juhla[rng.randi() % juhla.size()], "pants": [Color(0.2, 0.22, 0.3), Color(0.3, 0.3, 0.32), Color(0.4, 0.35, 0.3)][rng.randi() % 3],
			"hair": ["Hair_SimpleParted", "Hair_Long", "Hair_Buzzed", "Hair_Buns"][rng.randi() % 4],
			"hair_color": [Color(0.3, 0.2, 0.1), Color(0.75, 0.75, 0.72), Color(0.6, 0.5, 0.3), Color(0.15, 0.12, 0.1)][rng.randi() % 4],
			"height": rng.randf_range(1.6, 1.84), "belly": rng.randf_range(0.0, 0.6)}
		if rng.randf() < 0.55:
			look2["model"] = "female"
		_sit(look2, q[0], q[1])
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_stage.add_child(_cam)
	_frame_cam()
	_cam.current = true


## Rajaus lasketaan: kamera keskikäytävällä, ja etäisyys valitaan niin, että kuoron vasen reuna ja urkujen oikea reuna
## mahtuvat ruutuun (5–95 % leveydestä) mahdollisimman läheltä. Katse alas, koska ruudun alaosa on nuottiviivaston.
func _frame_cam() -> void:
	var w := float(_vp.size.x)
	var z := -1.0
	for i in 40:
		_cam.look_at_from_position(Vector3(0.35, 1.95, z), Vector3(0.35, 0.55, -7.2))
		_cam.force_update_transform()
		var l := _cam.unproject_position(Vector3(-4.5, 1.2, -5.4)).x
		var r := _cam.unproject_position(Vector3(5.35, 1.5, -8.0)).x
		if l >= w * 0.05 and r <= w * 0.95:
			break
		z += 0.25


func _build_notes() -> void:
	var t := 0.0
	var beat := 60.0 / TEMPO[0]
	# Alkusoitto: virren loppu (11 iskua) ja yhden iskun tauko. Ei pisteytetä.
	for q: Array in [[62, 2], [62, 1], [60, 1], [62, 1], [65, 1], [65, 1], [64, 1], [65, 3]]:
		_notes.append({"t": t, "dur": float(q[1]) * beat, "midi": int(q[0]), "taso": TASOT.find(int(q[0])), "sak": -1, "held": 0.0, "tila": "", "soi": false})
		t += float(q[1]) * beat
	t += beat
	for s in 3:
		beat = 60.0 / TEMPO[s]
		for fraasi: Array in [FA, FA, FB, FC]:
			for q: Array in fraasi:
				_notes.append({"t": t, "dur": float(q[1]) * beat, "midi": int(q[0]), "taso": TASOT.find(int(q[0])), "sak": s, "held": 0.0, "tila": "", "soi": false})
				t += float(q[1]) * beat
	_end_t = t


# --- Kulku --------------------------------------------------------------------------------------------------------

func _say(who: Node3D, t: String, secs := 4.0) -> void:
	_bubble_who = who
	_bubble = t
	_bubble_t = secs


func _update_keys() -> void:
	match _phase:
		"nuotit":
			_keys.set_text("%s valitse vihko   %s vie urkurille   %s poistu" % [Settings.pair("left", "right"), Settings.cap("interact"), Settings.cap("mount")])
		"savel":
			_keys.set_text("%s valitse sävel   %s puhalla   %s poistu" % [Settings.pair("left", "right"), Settings.cap("interact"), Settings.cap("mount")])
		"virsi":
			_keys.set_text("%s laula ylemmäs / alemmas   %s poistu" % [Settings.pair("forward", "back"), Settings.cap("mount")])
		_:
			_keys.set_text("%s ulos kirkosta" % Settings.cap("interact"))


func _process(delta: float) -> void:
	_bubble_t -= delta
	if _done:
		return
	if not bot and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		quit()
		return
	if bot:
		delta = 1.0 / 60.0
		_tick_bot(delta)
	else:
		for a in ["left", "right", "forward", "back", "interact"]:
			if Input.is_action_just_pressed(a):
				press(a)
	_busy = maxf(0.0, _busy - delta)
	if _phase == "virsi":
		_tick_hymn(delta)
	_hud_c.queue_redraw()


## Näppäin (pelaaja, botti ja testi): left, right, forward, back, interact.
func press(action: String) -> void:
	if _done:
		return
	match _phase:
		"nuotit", "savel":
			var n := VIHKOT.size() if _phase == "nuotit" else PILLI.size()
			if action == "left":
				_sel = maxi(0, _sel - 1)
				Sfx.play("cloth", -16.0, 1.3)
			elif action == "right":
				_sel = mini(n - 1, _sel + 1)
				Sfx.play("cloth", -16.0, 1.3)
			elif action == "interact" and _busy <= 0.0:
				if _phase == "nuotit":
					_pick_book()
				else:
					_blow()
		"virsi":
			if action == "forward":
				_set_cursor(_cursor + 1)
			elif action == "back":
				_set_cursor(_cursor - 1)
		"loppu":
			if action == "interact" and _busy <= 0.0:
				_end(false)


func _pick_book() -> void:
	_busy = 0.8
	if VIHKOT[_sel] != VIRSI:
		_virheet += 1
		Sfx.palaute("virhe", -4.0)
		_say(_kanttori, "Ei tämä, tässä on %s. Katso numero virsitaulusta." % VIHKOT[_sel], 4.0)
		return
	Sfx.nappi("poiminta", -2.0)
	_vihko3d.visible = true
	_phase = "savel"
	_sel = 0
	_say(_kanttori, "Kiitos. Anna vielä kuorolle alkusävel pillistä: virsi alkaa a:sta.", 7.0)
	_update_keys()


func _blow() -> void:
	_busy = 1.2
	_play_voice(int(PILLI[_sel][1]))
	if _sel != ALKU:
		_virheet += 1
		_say(_ope, "Lapset hihittävät. Se oli %s, ei a." % String(PILLI[_sel][0]).to_lower(), 4.0)
		return
	for kid: Node3D in _kids:
		kid.play("Idle_Talking", 0.3)
	_phase = "virsi"
	_cursor = 1
	_clock = -2.2
	_busy = 0.0
	_say(_kanttori, "Hyvä. Urut soittavat alkusoiton: seuraa nuotteja ja pysy sävelessä.", 6.0)
	_update_keys()


func _set_cursor(lv: int) -> void:
	lv = clampi(lv, 0, TASOT.size() - 1)
	if lv == _cursor:
		return
	_cursor = lv
	var cur := _current()
	if not cur.is_empty() and int(cur.sak) >= 0:
		_play_voice(TASOT[_cursor])  # oma ääni kuuluu: väärä sävel riitelee urkujen kanssa


func _current() -> Dictionary:
	for nt: Dictionary in _notes:
		if _clock >= float(nt.t) and _clock < float(nt.t) + float(nt.dur):
			return nt
	return {}


func _tick_hymn(delta: float) -> void:
	_clock += delta
	for nt: Dictionary in _notes:
		var t0: float = nt.t
		var t1: float = t0 + float(nt.dur)
		if _clock < t0:
			break
		if not nt.soi:
			nt.soi = true
			_play_organ(int(nt.midi))
			if int(nt.sak) >= 0:
				_play_voice(TASOT[_cursor])
		if nt.tila != "" or int(nt.sak) < 0:
			continue
		if _clock < t1:
			if _cursor == int(nt.taso):
				nt.held = float(nt.held) + delta
		else:
			var osuus := float(nt.held) / float(nt.dur)
			nt.tila = "ok" if osuus >= OK_OSUUS else ("puoli" if osuus >= PUOLI_OSUUS else "ohi")
	if not _neuvo and _clock > 14.0 and accuracy() < 0.5:
		_neuvo = true
		_say(_kanttori, "Kuuntele urkuja ja katso nuotin korkeutta!", 4.0)
	if _clock >= _end_t + 0.8:
		_phase = "loppu"
		_busy = 1.2
		for kid: Node3D in _kids:
			kid.play("Idle", 0.3)
		if accuracy() >= 0.6:  # kirkossa: pienet taputukset, ei tuuletusta
			Riemu.juhli(self, _kids + [_ope], 2, 3.0)
		Sfx.palaute("onnistuminen" if accuracy() >= 0.6 else "virhe")
		_say(_ope, "Kiitos! Ja sitten jaetaan todistukset.", 6.0)
		_update_keys()


## Oikein laulettujen osuus tähän asti arvioiduista nuoteista (puolikas = 0,5).
func accuracy() -> float:
	var sum := 0.0
	var n := 0
	for nt: Dictionary in _notes:
		if nt.tila != "":
			n += 1
			sum += 1.0 if nt.tila == "ok" else (0.5 if nt.tila == "puoli" else 0.0)
	return sum / n if n > 0 else 1.0


func _grade() -> String:
	var a := accuracy()
	if a >= 0.85 and _virheet <= 1:
		return "Kiitettävä"
	if a >= 0.6:
		return "Hyvä"
	return "Välttävä"


func result() -> Dictionary:
	var ok := 0
	var n := 0
	for nt: Dictionary in _notes:
		if int(nt.sak) >= 0:
			n += 1
			if nt.tila == "ok":
				ok += 1
	return {"quit": false, "osuus": accuracy(), "oikein": ok, "nuotteja": n, "virheet": _virheet, "arvosana": _grade(), "valmis": _phase == "loppu"}


func _end(q: bool) -> void:
	if _done:
		return
	_done = true
	_organ.stop()
	_voice.stop()
	var r := result()
	r.quit = q
	finished.emit(r)
	queue_free()


func quit() -> void:
	_end(true)


func _tick_bot(delta: float) -> void:
	_bot_t -= delta
	if _bot_t > 0.0:
		return
	_bot_t = 0.05
	match _phase:
		"nuotit":
			_bot_t = 0.5
			var want := VIHKOT.find(VIRSI)
			press("right" if _sel < want else ("left" if _sel > want else "interact"))
		"savel":
			_bot_t = 0.5
			press("right" if _sel < ALKU else ("left" if _sel > ALKU else "interact"))
		"virsi":
			# Seuraava pisteytettävä nuotti: siirry sen tasolle juuri ennen alkua (edellisen nuotin viimeisellä viidenneksellä).
			var kohde := -1
			for nt: Dictionary in _notes:
				if int(nt.sak) < 0:
					continue
				var t0: float = nt.t
				if _clock < t0 + float(nt.dur) * 0.5 and _clock >= t0 - 0.12:
					kohde = int(nt.taso)
					break
				if _clock < t0 - 0.12:
					break
			if kohde >= 0 and kohde != _cursor:
				press("forward" if kohde > _cursor else "back")
		"loppu":
			if _busy <= 0.0:
				_end(false)


# --- Käyttöliittymä -----------------------------------------------------------------------------------------------

func _font() -> Font:
	return ThemeDB.fallback_font


func _text(s: String, pos: Vector2, size: int, col: Color, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, shadow := true) -> void:
	if shadow:
		_hud_c.draw_string(_font(), pos + Vector2(1, 1), s, align, w, size, Color(0, 0, 0, 0.7))
	_hud_c.draw_string(_font(), pos, s, align, w, size, col)


func _panel(r: Rect2, col := Color(0.06, 0.07, 0.09, 0.84), radius := 10, border := Color(1, 1, 1, 0.16)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(1)
	_hud_c.draw_style_box(sb, r)


func _wrap(s: String, size: int, width: float) -> Array[String]:
	var out: Array[String] = []
	var cur := ""
	for word in s.split(" "):
		var t := (cur + " " + word).strip_edges()
		if _font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and cur != "":
			out.append(cur)
			cur = word
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out


func _draw_bubble(sz: Vector2) -> void:
	if _bubble_t <= 0.0 or not is_instance_valid(_bubble_who):
		return
	var nimi := "Kanttori" if _bubble_who == _kanttori else "Opettaja"
	var head := _bubble_who.global_position + Vector3(0, 1.55 if _bubble_who == _kanttori else 1.85, 0)
	var sp := _cam.unproject_position(head)
	var lines := _wrap(nimi + ": " + _bubble, 18, 330.0)
	var bw := 354.0
	var bh := 14.0 + lines.size() * 22.0
	var brc := Rect2(clampf(sp.x - bw / 2.0, 12.0, sz.x - bw - 12.0), clampf(sp.y - bh - 22.0, 50.0, sz.y - 370.0), bw, bh)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.96, 0.92)
	sb.set_corner_radius_all(14)
	sb.border_color = Color(0.1, 0.1, 0.12)
	sb.set_border_width_all(2)
	_hud_c.draw_style_box(sb, brc)
	var tip := Vector2(clampf(sp.x, brc.position.x + 20.0, brc.end.x - 20.0), brc.end.y)
	_hud_c.draw_colored_polygon(PackedVector2Array([tip + Vector2(-9, -1), tip + Vector2(9, -1), Vector2(sp.x, maxf(sp.y - 4.0, tip.y + 6.0))]), Color(0.96, 0.96, 0.92))
	for i in lines.size():
		_hud_c.draw_string(_font(), Vector2(brc.position.x + 12, brc.position.y + 22 + i * 22.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.1, 0.1, 0.12))


func _ellipse(c: Vector2, rx: float, ry: float, rot: float, col: Color, filled := true, width := 2.0) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	if filled:
		_hud_c.draw_colored_polygon(pts, col)
	else:
		pts.append(pts[0])
		_hud_c.draw_polyline(pts, col, width, true)


## Nuottikaapin vihko: kansi, selkä, kultainen otsikko ja numerolappu.
func _draw_book(r: Rect2, numero: String, kansi: Color, valittu: bool) -> void:
	if valittu:
		_hud_c.draw_rect(r.grow(5), Color(1.0, 0.85, 0.4, 0.9), false, 3.0)
	_hud_c.draw_rect(Rect2(r.position + Vector2(5, 6), r.size), Color(0, 0, 0, 0.35))
	_hud_c.draw_rect(r, kansi)
	_hud_c.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.12)), kansi.lightened(0.12))
	_hud_c.draw_rect(Rect2(r.position, Vector2(12, r.size.y)), kansi.darkened(0.3))
	_hud_c.draw_rect(Rect2(r.position + Vector2(r.size.x - 4, 3), Vector2(4, r.size.y - 6)), Color(0.93, 0.91, 0.84))
	_hud_c.draw_string(_font(), r.position + Vector2(12, 34), "KORAALI", HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 12, 15, Color(0.9, 0.78, 0.4))
	var lr := Rect2(r.position + Vector2(26, r.size.y * 0.42), Vector2(r.size.x - 40, 44))
	_hud_c.draw_rect(lr, Color(0.96, 0.95, 0.9))
	_hud_c.draw_rect(lr, Color(0.2, 0.2, 0.2), false, 1.0)
	_hud_c.draw_string(_font(), lr.position + Vector2(0, 32), numero, HORIZONTAL_ALIGNMENT_CENTER, lr.size.x, 28, Color(0.08, 0.08, 0.1))


## Äänipilli: pyöreä kromattu kiekko, viisi kieltä nimineen; valittu korostettu.
func _draw_pipe(c: Vector2) -> void:
	_hud_c.draw_circle(c + Vector2(4, 5), 86.0, Color(0, 0, 0, 0.35))
	_hud_c.draw_circle(c, 86.0, Color(0.62, 0.64, 0.68))
	_hud_c.draw_circle(c, 80.0, Color(0.82, 0.84, 0.87))
	_hud_c.draw_arc(c, 70.0, -2.6, -0.6, 16, Color(1, 1, 1, 0.6), 4.0)
	_hud_c.draw_circle(c, 30.0, Color(0.15, 0.15, 0.17))
	_hud_c.draw_string(_font(), c + Vector2(-30, 5), "F–F", HORIZONTAL_ALIGNMENT_CENTER, 60, 13, Color(0.85, 0.85, 0.85))
	for k in PILLI.size():
		var a := -PI / 2.0 + (k - 2) * 0.62
		var p := c + Vector2(cos(a), sin(a)) * 56.0
		var val := k == _sel
		_hud_c.draw_circle(p, 17.0, Color(1.0, 0.85, 0.4) if val else Color(0.3, 0.3, 0.33))
		_hud_c.draw_circle(p, 13.0, Color(0.1, 0.1, 0.12))
		_hud_c.draw_string(_font(), p + Vector2(-13, 6), String(PILLI[k][0]), HORIZONTAL_ALIGNMENT_CENTER, 26, 17, Color(1.0, 0.9, 0.6) if val else Color(0.9, 0.9, 0.9))


func _staff_rect() -> Rect2:
	var sz := _hud_c.size
	var w := minf(1000.0, sz.x - 40.0)
	return Rect2((sz.x - w) / 2.0, sz.y - 300.0, w, 234.0)


func _level_y(r: Rect2, lv: float) -> float:
	return r.position.y + 164.0 - (lv - 2.0) * 11.0  # alin viiva = e1 (taso 2), viivaväli 22 px


func hit_x() -> float:
	return _staff_rect().position.x + 170.0


func _draw_staff() -> void:
	var r := _staff_rect()
	_panel(r, Color(0.96, 0.94, 0.86, 0.97), 6, Color(0.3, 0.25, 0.2))
	var ink := Color(0.12, 0.1, 0.1)
	for k in 5:
		var y := _level_y(r, 2.0 + k * 2.0)
		_hud_c.draw_line(Vector2(r.position.x + 12, y), Vector2(r.end.x - 12, y), ink, 1.5)
	# G-avain (yksinkertaistettu: kierre g-viivan ympärillä ja pystyviiva) ja etumerkki b.
	var gx := r.position.x + 44.0
	var gy := _level_y(r, 4.0)
	var sp := PackedVector2Array()
	for i in 30:
		var a := i / 29.0 * TAU * 1.35 + 0.4
		sp.append(Vector2(gx + cos(a) * (5.0 + i * 0.62), gy + sin(a) * (5.0 + i * 0.62)))
	_hud_c.draw_polyline(sp, ink, 2.5, true)
	_hud_c.draw_line(Vector2(gx + 2, gy - 70), Vector2(gx + 2, gy + 42), ink, 2.5)
	_hud_c.draw_arc(Vector2(gx - 4, gy + 42), 6.0, 0.0, PI, 10, ink, 2.5)
	var by := _level_y(r, 6.0)
	_hud_c.draw_line(Vector2(gx + 38, by - 30), Vector2(gx + 38, by + 8), ink, 2.0)
	_ellipse(Vector2(gx + 45, by), 8.0, 7.0, -0.5, ink, false, 2.0)
	# Soittoviiva ja laulajan merkki.
	var hx := hit_x()
	_hud_c.draw_rect(Rect2(hx - 19, r.position.y + 30, 38, r.size.y - 44), Color(1.0, 0.85, 0.4, 0.28))
	_hud_c.draw_line(Vector2(hx, r.position.y + 30), Vector2(hx, r.end.y - 14), Color(0.75, 0.45, 0.1), 2.0)
	var x_min := r.position.x + 108.0
	var x_max := r.end.x - 16.0
	var sak := -2
	for nt: Dictionary in _notes:
		var x := hx + (float(nt.t) - _clock) * PX_S
		if x > x_max:
			break
		if x < x_min:
			continue
		var lv := int(nt.taso)
		var y := _level_y(r, lv)
		var col := ink
		if int(nt.sak) < 0:
			col = Color(0.5, 0.48, 0.45)  # alkusoitto: ei pisteytetä
		elif nt.tila == "ok":
			col = Color(0.15, 0.55, 0.2)
		elif nt.tila == "puoli":
			col = Color(0.75, 0.55, 0.1)
		elif nt.tila == "ohi":
			col = Color(0.8, 0.2, 0.15)
		# Kestopalkki nuotin perässä (kuinka kauan sävel pidetään).
		var len := minf(float(nt.dur) * PX_S - 18.0, x_max - x)
		_hud_c.draw_rect(Rect2(x, y - 3.0, len, 6.0), Color(col, 0.22))
		if lv == 0:
			_hud_c.draw_line(Vector2(x - 20, y), Vector2(x + 20, y), ink, 1.5)  # apuviiva (c1)
		var beats := roundi(float(nt.dur) / (60.0 / TEMPO[maxi(int(nt.sak), 0)]))
		_ellipse(Vector2(x, y), 13.0, 9.0, -0.35, col)
		if beats >= 2:
			_ellipse(Vector2(x, y), 8.0, 4.2, -0.35, Color(0.96, 0.94, 0.86))
		if beats >= 3:
			_hud_c.draw_circle(Vector2(x + 20, y - 5), 3.2, col)
		if lv < 6:
			_hud_c.draw_line(Vector2(x + 12, y - 2), Vector2(x + 12, y - 58), col, 2.5)
		else:
			_hud_c.draw_line(Vector2(x - 12, y + 2), Vector2(x - 12, y + 58), col, 2.5)
		if int(nt.sak) != sak:
			sak = int(nt.sak)
			_hud_c.draw_string(_font(), Vector2(x - 8, r.position.y + 22), "alkusoitto (kuuntele)" if sak < 0 else "%d. säkeistö" % (sak + 1),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.35, 0.25, 0.15))
	# Laulajan merkki soittoviivalla: rengas nykyisellä tasolla ja sävelen nimi.
	var cy := _level_y(r, _cursor)
	var cur := _current()
	var osuu := not cur.is_empty() and int(cur.taso) == _cursor
	var mc := Color(0.15, 0.55, 0.2) if osuu else Color(0.75, 0.3, 0.1)
	_ellipse(Vector2(hx, cy), 19.0, 14.0, -0.35, mc, false, 4.0)
	_hud_c.draw_colored_polygon(PackedVector2Array([Vector2(hx - 40, cy - 8), Vector2(hx - 40, cy + 8), Vector2(hx - 25, cy)]), mc)
	_hud_c.draw_string(_font(), Vector2(hx - 58, cy + 7), TASO_NIMI[_cursor], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, mc)
	# Viimeksi lauletut nuotit oikeassa yläkulmassa: vihreä = sävelessä, keltainen = osittain, punainen = ohi.
	var tehdyt: Array = []
	for nt: Dictionary in _notes:
		if nt.tila != "":
			tehdyt.append(nt.tila)
	var n0 := maxi(0, tehdyt.size() - 12)
	for k in range(n0, tehdyt.size()):
		var tc := Color(0.15, 0.55, 0.2) if tehdyt[k] == "ok" else (Color(0.75, 0.55, 0.1) if tehdyt[k] == "puoli" else Color(0.8, 0.2, 0.15))
		_hud_c.draw_circle(Vector2(r.end.x - 24.0 - (tehdyt.size() - 1 - k) * 16.0, r.position.y + 17.0), 5.5, tc)


func _draw_hud() -> void:
	var sz := _hud_c.size
	_panel(Rect2(12, 6, sz.x - 24, 38), Color(0.06, 0.07, 0.09, 0.86), 8)
	_text("KEVÄTJUHLA VAALAN KIRKOSSA", Vector2(26, 32), 18, Color(1, 0.9, 0.6))
	var vaihe := {"nuotit": "1/3 Nuotit urkurille", "savel": "2/3 Alkusävel kuorolle", "virsi": "3/3 Suvivirsi", "loppu": "Todistukset"}
	_text(String(vaihe[_phase]), Vector2(340, 32), 17, Color(1, 1, 1))
	if _phase == "virsi" or _phase == "loppu":
		_text("Sävelessä %d %%" % roundi(accuracy() * 100.0), Vector2(sz.x - 220, 32), 17, Color(1, 1, 1))
	match _phase:
		"nuotit":
			var pw := 560.0
			var pr := Rect2((sz.x - pw) / 2.0, sz.y - 282.0, pw, 216.0)
			_panel(pr, Color(0.3, 0.22, 0.14, 0.95), 8, Color(0.15, 0.1, 0.06))
			_text("NUOTTIKAAPPI", Vector2(pr.position.x + 16, pr.position.y + 24), 15, Color(0.95, 0.88, 0.7))
			var kannet := [Color(0.16, 0.24, 0.42), Color(0.42, 0.14, 0.16), Color(0.14, 0.34, 0.24)]
			for k in VIHKOT.size():
				var br := Rect2(pr.position.x + 50 + k * 165.0, pr.position.y + 44 - (12.0 if k == _sel else 0.0), 130, 156)
				_draw_book(br, VIHKOT[k], kannet[k], k == _sel)
		"savel":
			var pw2 := 420.0
			var pr2 := Rect2((sz.x - pw2) / 2.0, sz.y - 282.0, pw2, 216.0)
			_panel(pr2, Color(0.08, 0.09, 0.11, 0.9), 8)
			_text("ÄÄNIPILLI", Vector2(pr2.position.x + 16, pr2.position.y + 24), 15, Color(0.95, 0.88, 0.7))
			_draw_pipe(pr2.get_center() + Vector2(0, 14))
		"virsi":
			_draw_staff()
		"loppu":
			var cw := 540.0
			var cr := Rect2((sz.x - cw) / 2.0, sz.y - 246.0, cw, 172.0)  # alhaalla: kuoro näkyy kokonaan
			_panel(cr, Color(0.05, 0.06, 0.08, 0.93))
			var res := result()
			_text("SUVIVIRSI LAULETTU: %s" % String(res.arvosana).to_upper(), Vector2(cr.position.x, cr.position.y + 40), 24, Color(1, 0.9, 0.6), cw, HORIZONTAL_ALIGNMENT_CENTER)
			var rows: Array[String] = ["Sävelessä %d/%d nuottia (%d %%)" % [int(res.oikein), int(res.nuotteja), roundi(float(res.osuus) * 100.0)],
				"Hutit nuoteissa ja alkusävelessä: %d" % _virheet, "Lapset saavat todistuksensa, ja kesäloma alkaa."]
			for i in rows.size():
				_text(rows[i], Vector2(cr.position.x, cr.position.y + 82 + i * 28.0), 18, Color(0.9, 0.9, 0.9), cw, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_bubble(sz)


# --- Testi --------------------------------------------------------------------------------------------------------

func phase() -> String:
	return _phase


func selected() -> int:
	return _sel


func cursor() -> int:
	return _cursor


func clock() -> float:
	return _clock


func set_clock(t: float) -> void:
	_clock = t


func end_time() -> float:
	return _end_t


func mistakes() -> int:
	return _virheet


func busy() -> bool:
	return _busy > 0.0


func notes() -> Array:
	return _notes


func current() -> Dictionary:
	return _current()


func cam() -> Camera3D:
	return _cam


## Ruudun pisteet rajauksen tarkistukseen: kuoron reuna, kanttorin pää, urkujen reuna ja virsitaulu.
func screen_points() -> Dictionary:
	return {"kuoro": _cam.unproject_position(Vector3(-4.5, 1.2, -5.4)), "kanttori": _cam.unproject_position(_kanttori.global_position + Vector3(0, 1.4, 0)),
		"urut": _cam.unproject_position(Vector3(5.35, 1.5, -8.0)), "virsitaulu": _cam.unproject_position(Vector3(-3.1, 3.02, -8.92)),
		"pelaaja": _cam.unproject_position(_me.global_position + Vector3(0, 1.6, 0))}


## Lapsen pituus ruudulla (px): pää ja jalat projisoituna.
func kid_px() -> float:
	var k := _kids[2]
	return _cam.unproject_position(k.global_position).distance_to(_cam.unproject_position(k.global_position + Vector3(0, 1.2, 0)))


## Nuotin pään leveys ja nuotin korkeus varsineen ruudulla (px).
func note_px() -> Vector2:
	return Vector2(26.0, 67.0)


func reframe() -> void:
	_frame_cam()


## Urkujen sovitus testille: koskettimien yläpinta (y), keskilinja (z) ja kanttorin ranteet.
func organ_fit() -> Dictionary:
	return {"keys_y": _keys_y, "keys_z": _keys_z, "hands": _hands}


func set_hud(v: bool) -> void:
	_hud_c.visible = v
	_keys.visible = v
