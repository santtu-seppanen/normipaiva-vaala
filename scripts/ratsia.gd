extends Node3D
## Poliisin moporatsia Vaalan mopotien varressa (main.gd _ratsia_*): valkoinen poliisi-Saab sinisine raitoineen ja
## vilkkuvalot, kaksi konstaapelia (toinen viittoo mopoja sivuun, toinen tarkastaa) ja jo pysäytetty mopopoika,
## jonka Tunturista löytyy porattu sylinteri ja puuttuvat takajarrut. Konstaapelien ja pojan puheet kuplina.
## Solmu Vaalan kehyksessä; stop_pos = pysähtymiskohta tien reunassa, wave() kun pelaajan mopo lähestyy.

const B := preload("res://scripts/build.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Looks := preload("res://scripts/looks.gd")
const Mopo := preload("res://scripts/mopo.gd")
const Lakit := preload("res://scripts/lakit.gd")

const COP := {"kuka": "roivainen", "shirt": Color(0.52, 0.68, 0.86), "kaulus": true, "tuck": true, "pants": Color(0.05, 0.06, 0.12), "shoes": Color(0.05, 0.05, 0.05),
	"virkapuku": {"nimi": "ROIVAINEN", "arvo": "vanhempi"},
	"shoe": "nauhakenka", "hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.22, 0.15), "height": 1.84, "belly": 0.3}
const COP2 := {"shirt": Color(0.52, 0.68, 0.86), "kaulus": true, "tuck": true, "pants": Color(0.05, 0.06, 0.12), "shoes": Color(0.05, 0.05, 0.05),
	"virkapuku": {"nimi": "VIRTANEN", "arvo": "nuorempi"},
	"shoe": "nauhakenka", "hair": "Hair_SimpleParted", "hair_color": Color(0.55, 0.5, 0.45), "beard": true, "height": 1.78, "belly": 0.6}
## Kajaanin partion konstaapeli (rikos/getaway.gd, rikos/temppu_patsas.gd): eri mies kuin Vaalan Roivainen. Keksitty.
const PARTIO := {"kuka": "partio_kajaani", "shirt": Color(0.52, 0.68, 0.86), "kaulus": true, "tuck": true, "pants": Color(0.05, 0.06, 0.12),
	"shoes": Color(0.05, 0.05, 0.05), "virkapuku": {"nimi": "KOMULAINEN", "arvo": "vanhempi"},
	"shoe": "nauhakenka", "hair": "Hair_SimpleParted", "hair_color": Color(0.16, 0.11, 0.08), "beard": true, "parta": "viikset", "height": 1.8, "belly": 0.1}
const TEEN := {"shirt": Color(0.12, 0.12, 0.14), "pants": Color(0.3, 0.38, 0.55), "shoes": Color(0.9, 0.9, 0.9),
	"hair": "Hair_Long", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.74, "bulk": -0.7, "shoulders": -0.6}
const TEEN_LINES := [
	["Tää on porattu seiskytkuutoseks, poika.", "Ei se oo! Se on ihan vakio!"],
	["Missäs takajarrut on?", "Ne... lähti viime viikolla. Ihan itestään."],
	["Paljonko tällä pääsee?", "Neljäkymppiä. Alamäkeen. Kun tuulee takaa."],
	["Mopo jää tähän, isä hakee sen huomenna.", "Äh! Iskä tappaa mut."],
	["Kypärä puuttuu ja pakoputki on avattu.", "Se oli jo valmiiks avattu ku mä ostin sen."],
]

var stop_pos := Vector3.ZERO  # pysähtymiskohta (Vaalan kehys)
var _lights: Array[MeshInstance3D] = []
var _cop_wave: Node3D
var _cop_check: Node3D
var _teen: Node3D
var _bubbles := {}
var _t := 0.0
var _line_t := 2.0
var _line_i := 0
var _waving := 0.0
var hiljaa := false:  # pelaajan keskustelu auki (main.gd _talk_open/_talk_end)
	set(v):
		hiljaa = v
		if v:
			for who in _bubbles:
				(_bubbles[who] as Label3D).text = ""


## at = tien keskiviivan piste, dir = tien suunta, side = poliisiauton puoli (tien reunan suunta), half_w = tien puolileveys.
func setup(at: Vector3, dir: Vector3, side: Vector3, half_w: float, ground: Callable) -> void:
	var yaw := atan2(-dir.x, -dir.z)
	var shoulder := at + side * (half_w + 2.4)
	var car := Node3D.new()
	car.position = Vector3(shoulder.x, ground.call(shoulder.x, shoulder.z), shoulder.z)
	car.rotation.y = yaw
	add_child(car)
	Vehicles.saab(car, Color.WHITE, "", true, true)  # poliisi-Saab: väritys, tekstit ja vilkkupalkki
	_lights = Vehicles.police_lights(car)
	var body := StaticBody3D.new()
	car.add_child(body)
	body.add_child(B.box_shape(Vector3(1.8, 1.4, 4.2), Vector3(0, 0.7, 0)))
	# Pysähtymiskohta auton eteen tien reunaan; viittova konstaapeli tien laidassa.
	var sp := at + side * (half_w - 0.6) + dir * 7.0
	stop_pos = Vector3(sp.x, ground.call(sp.x, sp.z), sp.z)
	var cw := at + side * (half_w + 0.6) + dir * 9.5
	_cop_wave = konstaapeli(self)
	_cop_wave.position = Vector3(cw.x, ground.call(cw.x, cw.z), cw.z)
	_cop_wave.rotation.y = B.yaw_to(-dir)
	_cop_wave.play("Idle", 0.0)
	# Pysäytetty mopopoika auton takana: mopo, poika ja tarkastava konstaapeli.
	var mb := at + side * (half_w + 2.4) - dir * 5.5
	var mp := Node3D.new()
	mp.position = Vector3(mb.x, ground.call(mb.x, mb.z), mb.z)
	mp.rotation.y = yaw + 0.3
	add_child(mp)
	Mopo.build_model(mp, "sportti", Color(0.1, 0.45, 0.2), {"tuki": true})
	var tp := mb + side * 1.4 + dir * 0.4
	_teen = Looks.make(self, TEEN)
	_teen.position = Vector3(tp.x, ground.call(tp.x, tp.z), tp.z)
	_teen.rotation.y = B.yaw_to(-side)
	_teen.play("Idle_Talking", 0.0)
	var cp := mb - side * 1.3 + dir * 0.2
	_cop_check = konstaapeli(self, COP2, "metalli")
	_cop_check.position = Vector3(cp.x, ground.call(cp.x, cp.z), cp.z)
	_cop_check.rotation.y = B.yaw_to(side)
	_cop_check.play("Idle_Talking", 0.0)
	for who in [_cop_wave, _cop_check, _teen]:
		_bubbles[who] = B.bubble(who, Vector3(0, 2.0, 0), Color.WHITE, 1.0)


## Sama konstaapeli pakkasella (penkkarit helmikuussa): tummansininen talvitakki, ei kesäpaitaa.
static func talviasu() -> Dictionary:
	var l := COP.duplicate(true)
	l.erase("tuck")
	l.shirt = Color(0.05, 0.06, 0.12)
	l.virkapuku["talvi"] = true
	l["mpfb_shirt"] = "long"
	l["mpfb_pants"] = "long"
	l["toppa"] = {"paksuus": 0.014, "tikki": 0.0}  # sileä täyte, resorit helmassa ja hihansuissa (toppatakki.gd)
	l["kintaat"] = Color(0.03, 0.03, 0.035)
	return l


## Konstaapeli virkalakki päässä (lakit.gd). Sama kaikille pelin poliiseille: Roivainen, getaway-partio, patsas.
## suikka = "" (koppalakki), "metalli" (vanha suikka, metallimerkki ja hihna) tai "kangas" (uudempi, kangasmerkki).
static func konstaapeli(parent: Node3D, asu := COP, suikka := "") -> Node3D:
	var c := Looks.make(parent, asu)
	if suikka != "":
		Lakit.suikka(c, suikka)
	else:
		Lakit.koppalakki(c, "poliisi")
	return c


func say_wave(text: String) -> void:
	_say(_cop_wave, text, 3.0)


## Pelaajan mopo lähestyy: konstaapeli viittoo sivuun.
func wave() -> void:
	_waving = 3.0
	_cop_wave.play("Idle_Talking", 0.2)


func _say(who: Node3D, text: String, t: float) -> void:
	var b: Label3D = _bubbles[who]
	b.text = text
	b.set_meta("t", t)


func _process(delta: float) -> void:
	_t += delta
	var on := fmod(_t, 0.5) < 0.25
	for i in _lights.size():
		_lights[i].material_override = Vehicles.vilkku_mat((i == 0) == on)
	for who in _bubbles:
		var b: Label3D = _bubbles[who]
		if b.text != "":
			b.set_meta("t", b.get_meta("t") - delta)
			if b.get_meta("t") <= 0.0:
				b.text = ""
	if _waving > 0.0:
		_waving -= delta
		_cop_wave.rotation.y += sin(_t * 8.0) * delta * 0.6
	# Tarkastus pojan kanssa: konstaapeli ja poika vuorottelevat, paitsi pelaajan puhalluskokeen aikana (kupla leijui kuvassa).
	if hiljaa:
		return
	_line_t -= delta
	if _line_t <= 0.0:
		var pair: Array = TEEN_LINES[_line_i % TEEN_LINES.size()]
		if _bubbles[_cop_check].text == "":
			_say(_cop_check, pair[0], 3.0)
			get_tree().create_timer(2.2).timeout.connect(func() -> void:
				if is_instance_valid(_teen) and not hiljaa:
					_say(_teen, pair[1], 3.0))
			_line_i += 1
		_line_t = randf_range(7.0, 10.0)
