extends Node3D
## Vaalan kirjastoauto Paapelin mökillä (#111 idea 4): Vaalan kunnankirjaston auto kiersi syrjäkyliä (käyttäjän tieto
## 2026-12; auton mallista, väristä ja reitistä ei ole lähdettä, ne ovat arvioita). Kerran viikossa (main.gd
## KIRJASTOAUTO_PAIVA) auto ajaa Kaisuantietä lännestä mökin pihatien päähän samaan paikkaan kuin kauppa-auto, tööttää,
## avaa etuoven ja odottaa WAIT s. Kirjastonhoitaja Maire (keksitty) ajaa auton ja seisoo pysäkillä oven vieressä:
## häneltä noustaan autoon (kirjastoauto_game.gd). Auto jatkaa Kaisuantien päähän ja naapurin pihaan.
## Kori: linja-autokorinen kirjastoauto 2,4 × 3,1 × 7,6 m (-Z = keula): valkoinen, sininen helma ja raita, kyljissä
## KIRJASTOAUTO ja VAALAN KUNNANKIRJASTO, kyljillä vain kapeat yläikkunat (seinät ovat hyllyjä), ovi oikealla edessä.
## Kaikki mökin paikallisessa kehyksessä (mokki.gd): lapsi mökin solmulle.

const B := preload("res://scripts/build.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Osat := preload("res://scripts/auto_osat.gd")
const Muoto := preload("res://scripts/auto_muoto.gd")
const Looks := preload("res://scripts/looks.gd")
const Mokki := preload("res://scripts/mokki.gd")
const KauppaAuto := preload("res://scripts/kauppa_auto.gd")
const Moottori := preload("res://scripts/moottori.gd")

const SPEED := 8.0          # m/s soratiellä (raskas auto)
const WAIT := 150.0         # s pysäkillä
const WHEEL_R := 0.48
const AKSELIT := [-1.86, 2.2]  # etuakseli oven takana (pitkä etuylitys kuten linja-autossa)
const KAARI := 0.57  # pyöränaukon säde
const CAB_Z := -2.45  # ohjaamon takaseinä: tästä perään kirjasto-osa (ovi on ohjaamon oikealla kyljellä)
const DOOR_Z := -2.95       # etuoven keskikohta
const DOOR_W := 0.9
const DOOR_H := 2.0
const FLOOR_Y := 0.55
const HALF_W := 1.2
const WHITE := Color(0.93, 0.92, 0.86)
const BLUE := Color(0.12, 0.33, 0.62)
const MAIRE := {"kuka": "maire", "model": "female", "shirt": Color(0.45, 0.2, 0.35), "pants": Color(0.22, 0.22, 0.26),
	"shoes": Color(0.15, 0.12, 0.1), "shoe": "kavelykenka", "hair": "Hair_Long", "hair_color": Color(0.42, 0.3, 0.2), "height": 1.66}
const HELLO := ["Päivää! Kirjastoauto. Palautuksia vai lainoja?", "No hei. Santun lainat taitaa olla tulossa takasin?",
	"Päivää. Kymmenen minuuttia ollaan tässä, sitten Nuojualle."]
const LINES := [
	"Tämä auto kiertää Vaalan syrjäkylät: Neittävä, Nuojua, Veneheitto, Pelso ja Säräisniemi.",
	"Päätalot lainataan aina ensimmäisenä. Iijoki-sarjaa on jonossa joka pysäkillä.",
	"Kunta säästää, mutta kirjastoautoon ei ole vielä kajottu. Koputetaan puuta.",
	"Lapset odottaa tätä autoa enemmän kuin jäätelöautoa. Melkein.",
	"Eräpäivä on neljän viikon päästä. Myöhästymismaksua en ole täällä perinyt kertaakaan.",
	"Talvella lämmitin hurisee ja ikkunat huurtuu, mutta kirjat pysyy kuivina.",
]
## Santun ennakkotieto (main.gd _kirjastoauto_vihje, V-286): tiistaina huomisesta, keskiviikkona tämän päivän autosta.
const SANTTU_HUOMENNA := "Huomenna on keskiviikko. Kirjastoauto tulee pihatien päähän kauppa-auton perässä, mulla on lainat palautettavana."
const SANTTU_TANAAN := "Tänään tulee kirjastoauto, kauppa-auton perässä pihatien päähän. Vie mun lainat, jos kerkiät. Ei se kauaa oota."

signal arrived
signal left

var state := "away"  # away, coming, parked, leaving
var seller: Node3D   # Maire pysäkillä oven vieressä (puhevihjeen kohde)
var wait_t := 0.0
var _route: Array[Vector3] = []
var _onward: Array[Vector3] = []
var _path: Array[Vector3] = []
var _i := 0
var _model: Node3D
var _wheels: Array[Node3D] = []
var _engine: AudioStreamPlayer3D
var _body: StaticBody3D
var _door: MeshInstance3D
var _aukko: Node3D
var _driver: Node3D
var _bubble: Label3D
var _bubble_t := 0.0


func _ready() -> void:
	_build_route()
	_model = Node3D.new()
	add_child(_model)
	_build_bus()
	seller = Looks.make(_model, MAIRE)
	seller.position = Vector3(1.85, 0, DOOR_Z + 0.95)  # maassa oven takapuolella, ei oviaukon edessä
	seller.rotation.y = -PI / 2.0  # kasvot ulos kyljestä (+X): hahmon etusuunta on -Z
	seller.visible = false
	seller.name = "Maire_ovella"  # nimet NIVELRAJA-riveihin (V-286)
	_driver = Vehicles.kuski(_model, "kirjastoauto", MAIRE)
	_driver.name = "Maire_ratissa"
	_bubble = B.bubble(_model, Vector3(1.85, 2.5, DOOR_Z + 0.95))
	_body = StaticBody3D.new()
	_model.add_child(_body)
	_body.add_child(B.box_shape(Vector3(2.5, 3.0, 7.7), Vector3(0, 1.5, 0)))
	_set_solid(false)
	_engine = Moottori.silmukka(self, "bussi", -4.0)
	_engine.stop()
	visible = false


func _build_bus() -> void:
	var P := Vehicles
	var first := _model.get_child_count()
	var white := Osat.maali(WHITE, "kirjastoauto", AKSELIT[0], WHEEL_R, AKSELIT[1])
	var blue := Osat.maali(BLUE, "kirjastoauto", AKSELIT[0], WHEEL_R, AKSELIT[1])
	var dark := P.plastic()
	var chrome := P.chrome()
	# Kori: kirjasto-osa on umpinainen (CAB_Z:sta perään, pyöränaukot profiilissa), ohjaamo sen edessä on ontto (lattia,
	# keulan alaosa, vasen kylki ja pilarit), jotta kuljettaja näkyy lasien läpi. Pyöristetty katto on yhteinen.
	var sateet: Array = [0.012, 0.1, 0.0, 0.0]
	var prof := Osat.aukot(PackedVector2Array([Vector2(CAB_Z, 0.5), Vector2(3.8, 0.5), Vector2(3.8, 2.62), Vector2(CAB_Z, 2.62)]), AKSELIT, KAARI, WHEEL_R, sateet)
	P._round(_model, prof, PackedFloat32Array(sateet), HALF_W, 4, white)
	var kp := PackedVector2Array([Vector2(-HALF_W, 2.6), Vector2(HALF_W, 2.6), Vector2(HALF_W, 2.9)])
	for k in range(1, 6):
		kp.append(Vector2(HALF_W - 0.2 + cos(PI / 10.0 * k) * 0.2, 2.9 + sin(PI / 10.0 * k) * 0.2))
	for k in range(5, 0, -1):
		kp.append(Vector2(-HALF_W + 0.2 - cos(PI / 10.0 * k) * 0.2, 2.9 + sin(PI / 10.0 * k) * 0.2))
	kp.append(Vector2(-HALF_W, 2.9))
	P._loft(_model, kp, Vector2(-3.8, 0), Vector2(3.8 + 0.35 * 2.6, -0.35), white)
	var cz := (CAB_Z - 3.8) / 2.0  # ohjaamon keskikohta
	var cl := CAB_Z + 3.8          # ohjaamon pituus
	P.part(_model, B.boxm(Vector3(2.4, 0.26, cl)), Vector3(0, 0.63, cz), white)       # lattia (yläpinta 0,76)
	P.part(_model, B.boxm(Vector3(2.4, 0.78, 0.06)), Vector3(0, 1.13, -3.77), white)  # keulan alaosa
	P.part(_model, B.boxm(Vector3(0.06, 0.78, cl)), Vector3(-1.17, 1.13, cz), white)  # vasen kylki ikkunan alla
	P.part(_model, B.boxm(Vector3(0.06, 0.78, -3.8 - (DOOR_Z - DOOR_W / 2.0))), Vector3(1.17, 1.13, (-3.8 + DOOR_Z - DOOR_W / 2.0) / 2.0), white)
	for sx: float in [-1.16, 1.16]:  # A-pilarit
		P.part(_model, B.boxm(Vector3(0.08, 1.1, 0.08)), Vector3(sx, 2.06, -3.76), white)
	# Sisäpuoli tummana (ohjaamon takaseinä ja oviaukon tausta), ettei valkoinen laatikko loista lasin läpi.
	P.part(_model, B.boxm(Vector3(2.3, 1.84, 0.02)), Vector3(0, 1.68, CAB_Z - 0.012), P.paint(Color(0.42, 0.44, 0.47)))
	# Helma ja raita kylkien pinnassa (katkeavat pyöränkaariin ja oveen) sekä keulassa ja perässä.
	var dz0 := DOOR_Z - DOOR_W / 2.0  # oven etureuna
	for nauha: Array in [[0.57, 0.99], [1.44, 1.56]]:
		var y0: float = nauha[0]
		var y1: float = nauha[1]
		var ak: Array = AKSELIT if y0 < 1.0 else []
		Osat.raita(_model, -1.0, HALF_W, -3.806, 3.8, y0, y1, ak, KAARI + 0.06, WHEEL_R, blue)
		Osat.raita(_model, 1.0, HALF_W, -3.806, dz0, y0, y1, [], KAARI, WHEEL_R, blue)
		Osat.raita(_model, 1.0, HALF_W, CAB_Z, 3.8, y0, y1, ak, KAARI + 0.06, WHEEL_R, blue)
		for ez: float in [-3.806, 3.804]:
			P.part(_model, B.boxm(Vector3(2.41, y1 - y0, 0.02)), Vector3(0, (y0 + y1) / 2.0, ez), blue)
	# Oven yläpuoli ja takapieli oikealla kyljellä.
	P.part(_model, B.boxm(Vector3(0.06, 0.2, DOOR_W + 0.1)), Vector3(1.17, 2.52, DOOR_Z), white)
	P.part(_model, B.boxm(Vector3(0.06, 2.0, CAB_Z - (DOOR_Z + DOOR_W / 2.0) + 0.02)), Vector3(1.17, 1.6, (CAB_Z + DOOR_Z + DOOR_W / 2.0) / 2.0), white)
	P._bevel_box(_model, Vector3(1.9, 0.1, 6.6), Vector3(0, 3.11, 0.2), 0.035, white)  # katon korotus (kattoluukut)
	for kz: float in [-1.6, 1.4]:
		P._bevel_box(_model, Vector3(0.7, 0.08, 0.7), Vector3(0, 3.18, kz), 0.025, dark)
	# Keula: tuulilasi, sen yllä linjakilpi, säleikkö, ajovalot, vilkut ja puskuri.
	var lasi := Osat.lasi()  # läpinäkyvä: kuljettaja näkyy (Vehicles.glass on umpitumma)
	P.part(_model, B.boxm(Vector3(2.24, 1.08, 0.03)), Vector3(0, 2.06, -3.79), lasi)
	P.part(_model, B.boxm(Vector3(0.05, 1.05, 0.06)), Vector3(0, 2.05, -3.8), dark)  # tuulilasin keskipuite
	P.part(_model, B.boxm(Vector3(1.3, 0.3, 0.05)), Vector3(0, 1.1, -3.8), dark)
	for k in 3:
		P.part(_model, B.boxm(Vector3(1.26, 0.03, 0.06)), Vector3(0, 1.02 + k * 0.08, -3.81), chrome)
	for sx: float in [-1.0, 1.0]:
		P.part(_model, B.boxm(Vector3(0.35, 0.22, 0.05)), Vector3(sx * 0.87, 1.1, -3.8), dark)
		Osat.umpio(_model, Vector3(sx * 0.87, 1.1, -3.826), Vector2(0.32, 0.19))
		Osat.kehys(_model, Vector3(sx * 0.87, 1.1, -3.822), Vector2(0.32, 0.19), 0.014, 0.022, chrome)
		P.part(_model, B.boxm(Vector3(0.12, 0.12, 0.06)), Vector3(sx * 1.12, 1.1, -3.8), Osat.valolasi(Osat.ORANSSI))
		# Peilit: varsi ovenpielestä eteen, kotelo ja peilipinta taakse päin.
		P.slab(_model, Vector3(sx * 1.2, 2.5, -3.62), Vector3(sx * 1.201, 2.5, -3.7), 0.04, 0.04, dark)
		P.part(_model, B.boxm(Vector3(0.3, 0.03, 0.03)), Vector3(sx * 1.34, 2.5, -3.7), dark)
		P._bevel_box(_model, Vector3(0.22, 0.44, 0.09), Vector3(sx * 1.46, 2.3, -3.71), 0.025, dark)
		P.part(_model, B.boxm(Vector3(0.18, 0.39, 0.01)), Vector3(sx * 1.46, 2.3, -3.662), Osat.peili())
		# Pyöränaukkojen reunukset ja kotelot.
		for wz: float in AKSELIT:
			Osat.kotelo(_model, sx, HALF_W, 0.5, wz, KAARI, WHEEL_R, 0.42)
			P._arch(_model, sx * HALF_W, sx, Vector2(wz, WHEEL_R), KAARI, KAARI + 0.055, 0.02, asin(0.02 / (KAARI + 0.055)), dark)
		# Perävalot.
		P.part(_model, B.boxm(Vector3(0.2, 0.34, 0.05)), Vector3(sx * 0.98, 1.25, 3.8), Osat.valolasi(Osat.PUNAINEN))
		P.part(_model, B.boxm(Vector3(0.2, 0.12, 0.05)), Vector3(sx * 0.98, 1.52, 3.8), Osat.valolasi(Osat.ORANSSI))
		# Kapeat yläikkunat: kyljet ovat hyllyseinää, valo tulee räystään alta ja kattoluukuista.
		for wz: float in [-1.15, 0.25, 1.65, 3.05]:
			P.part(_model, B.boxm(Vector3(0.02, 0.34, 1.16)), Vector3(sx * HALF_W, 2.7, wz), dark)
			P.part(_model, B.boxm(Vector3(0.01, 0.29, 1.11)), Vector3(sx * (HALF_W + 0.009), 2.7, wz), lasi)
	P._bevel_box(_model, Vector3(2.46, 0.28, 0.2), Vector3(0, 0.68, -3.8), 0.045, dark)  # etupuskuri
	P._bevel_box(_model, Vector3(2.46, 0.24, 0.18), Vector3(0, 0.68, 3.8), 0.045, dark)  # takapuskuri
	P.part(_model, B.boxm(Vector3(1.5, 0.6, 0.03)), Vector3(0, 2.2, 3.8), dark)  # takaikkuna: kumilista ja lasi
	P.part(_model, B.boxm(Vector3(1.42, 0.52, 0.01)), Vector3(0, 2.2, 3.818), lasi)
	# Kuljettajan sivuikkuna (vasen) ja oikean puolen ikkuna oven edessä.
	P.part(_model, B.boxm(Vector3(0.03, 1.08, cl - 0.08)), Vector3(-1.185, 2.06, cz - 0.04), lasi)
	P.part(_model, B.boxm(Vector3(0.03, 1.08, -3.72 - (DOOR_Z - DOOR_W / 2.0))), Vector3(1.185, 2.06, (-3.72 + DOOR_Z - DOOR_W / 2.0) / 2.0), lasi)
	# Ohjaamo lasin takana: koroke, istuin, kojelauta, ratinvarsi ja ratti (Vehicles.ISTUIMET "kirjastoauto").
	P.part(_model, B.boxm(Vector3(0.9, 0.25, CAB_Z + 3.74)), Vector3(-0.7, 0.885, (CAB_Z - 3.74) / 2.0), P.paint(Color(0.3, 0.31, 0.33)))  # koroke (1,01)
	P.part(_model, B.boxm(Vector3(0.5, 0.12, 0.5)), Vector3(-0.62, 1.2, -2.9), dark)
	P.part(_model, B.boxm(Vector3(0.3, 0.14, 0.3)), Vector3(-0.62, 1.08, -2.9), dark)  # istuimen jalusta
	P.part(_model, B.boxm(Vector3(0.5, 0.75, 0.1)), Vector3(-0.62, 1.65, -2.6), dark)
	P.part(_model, B.boxm(Vector3(2.2, 0.3, 0.3)), Vector3(0, 1.38, -3.58), dark)  # kojelauta
	var ratti: Vector3 = P.ISTUIMET.kirjastoauto.ratti
	var tm := TorusMesh.new()
	tm.inner_radius = 0.165
	tm.outer_radius = 0.19
	tm.rings = 20
	tm.ring_segments = 8
	P.part(_model, tm, ratti, dark, Vector3(PI / 3.0, 0, 0))
	P.part(_model, B.boxm(Vector3(0.3, 0.03, 0.04)), ratti, dark, Vector3(PI / 3.0, 0, 0))
	P.part(_model, B.cyl(0.025, 0.025, 0.5, 8), ratti - Vector3(0, 0.125, 0.2165), dark, Vector3(PI / 3.0, 0, 0))
	P._plate(_model, Vector3(0, 0.68, -3.91), false, "OXA-584")
	P._plate(_model, Vector3(0, 0.95, 3.83), true, "OXA-584")
	var fp := B.sign_plate(_model, "KIRJASTOAUTO", Color(0.08, 0.08, 0.09), Color(1.0, 0.85, 0.3), 0.2, 46, Color(0.08, 0.08, 0.09), "lihava", {"ruuvit": 0.0, "kuluma": 0.1})
	fp.position = Vector3(0, 2.83, -3.82)
	fp.rotation.y = PI
	P._merge_parts(_model, first, "kirjastoauto", Muoto.mitat({"avain": "kirjastoauto", "kylki": HALF_W, "vyo": 1.56, "katto": 3.1,
		"lasi_x": HALF_W, "vyo_x": HALF_W, "katto_x": HALF_W, "levein": 1.56, "kupera": 0.0, "keula": -3.8, "pera": 3.8, "tl0": -3.8, "tl1": -3.8,
		"hl0": 3.8, "hl1": 3.8, "nokka_kap": 0.12, "nokka_pit": 0.38, "pera_kap": 0.06, "pera_pit": 0.3, "pelti_kup": 0.0, "katto_kup": 0.0,
		"tl_kaari": 0.07, "hl_kaari": 0.03, "suora": Vector2(-3.2, 3.28)}))
	# Etuovi oikealla: kiinni tumma lasiovi kumitiivisteineen; auki ovi on taittunut sivuun ja aukosta näkyvät askelmat,
	# lämmin valo ja kirjahyllyn pää (_aukko).
	_door = B.mesh(_model, B.boxm(Vector3(0.03, DOOR_H, DOOR_W)), Vector3(HALF_W + 0.012, FLOOR_Y - 0.1 + DOOR_H / 2.0, DOOR_Z), Color(0.16, 0.2, 0.24))
	B.mesh(_door, B.boxm(Vector3(0.034, DOOR_H, 0.03)), Vector3.ZERO, Color(0.08, 0.08, 0.09))  # ovilehtien sauma
	for sz: float in [-1.0, 1.0]:  # lehtien lasit ja kahvatanko
		P.part(_door, B.boxm(Vector3(0.036, DOOR_H - 0.3, DOOR_W / 2.0 - 0.12)), Vector3(0, 0.05, sz * DOOR_W / 4.0), lasi)
		P.part(_door, B.boxm(Vector3(0.05, 0.03, DOOR_W / 2.0 - 0.12)), Vector3(0, -0.05, sz * DOOR_W / 4.0), chrome)
	_aukko = Node3D.new()
	_aukko.position = Vector3(HALF_W + 0.012, FLOOR_Y - 0.1, DOOR_Z)
	_model.add_child(_aukko)
	B.mesh(_aukko, B.boxm(Vector3(0.012, DOOR_H, DOOR_W)), Vector3(0, DOOR_H / 2.0, 0), Color(0.2, 0.16, 0.12))
	var lamp := B.mesh(_aukko, B.boxm(Vector3(0.014, 0.5, DOOR_W - 0.1)), Vector3(0.002, DOOR_H - 0.3, 0), Color(1.0, 0.9, 0.65))
	lamp.material_override = B.unshaded(Color(0.95, 0.85, 0.6))
	for k in 2:  # askelmat
		B.mesh(_aukko, B.boxm(Vector3(0.016, 0.04, DOOR_W - 0.06)), Vector3(0.003, 0.22 + k * 0.22, 0), Color(0.55, 0.55, 0.57))
	for r in 3:  # hyllyn pää: kirjanselkiä kolmessa rivissä
		B.mesh(_aukko, B.boxm(Vector3(0.016, 0.03, DOOR_W - 0.16)), Vector3(0.003, 0.72 + r * 0.3, 0), Color(0.6, 0.45, 0.28))
		for j in 9:
			var c: Color = [Color(0.6, 0.15, 0.12), Color(0.15, 0.3, 0.55), Color(0.2, 0.42, 0.25), Color(0.75, 0.62, 0.3),
				Color(0.35, 0.2, 0.12), Color(0.8, 0.78, 0.7)][(j * 5 + r * 2) % 6]
			var bh := 0.19 + 0.03 * ((j + r) % 3)
			B.mesh(_aukko, B.boxm(Vector3(0.018, bh, 0.065)), Vector3(0.004, 0.735 + r * 0.3 + bh / 2.0, -0.31 + j * 0.077), c)
	# Taittunut ovilehti aukon etureunassa.
	B.mesh(_aukko, B.boxm(Vector3(0.4, DOOR_H, 0.03)), Vector3(0.2, DOOR_H / 2.0, -DOOR_W / 2.0), Color(0.16, 0.2, 0.24))
	_aukko.visible = false
	# Kylkien kyltit (levyt, eivät yhdisty: tekstit).
	for sx: float in [-1.0, 1.0]:
		var sp := B.sign_plate(_model, "KIRJASTOAUTO", WHITE, BLUE, 0.5, 110, BLUE)
		sp.position = Vector3(sx * (HALF_W + 0.02), 2.02, 0.95)
		sp.rotation.y = PI / 2.0 if sx > 0.0 else -PI / 2.0
		var sp2 := B.sign_plate(_model, "VAALAN KUNNANKIRJASTO", BLUE, WHITE, 0.2, 56, BLUE)
		sp2.position = Vector3(sx * (HALF_W + 0.025), 1.22, 0.95)
		sp2.rotation.y = PI / 2.0 if sx > 0.0 else -PI / 2.0
	var vanne := P._mat("rekkavanne", Color(0.8, 0.8, 0.78), 0.35, 0.45)
	for sx: float in [-1.03, 1.03]:
		for wz: float in AKSELIT:
			_wheels.append(P.wheel(_model, Vector3(sx, WHEEL_R, wz), WHEEL_R, 0.3, 0, vanne, 0.55))


## Tulomatka kuten kauppa-autolla: Kaisuantie lännestä pysähdyspaikalle ja jatko tien päähän.
func _build_route() -> void:
	var west: Array[Vector3] = []
	var near: Array[Vector3] = []
	for r in Mokki.map_data().roads:
		if r.name != "Kaisuantie":
			continue
		var pts: PackedVector2Array = r.pts
		var to: Array[Vector3] = west if pts.size() > 15 else near
		for p in pts:
			to.append(Vector3(p.x, 0, p.y))
	for p in west:
		if p.x > -330.0:
			_route.append(p)
	var stop: Vector3 = KauppaAuto.STOP_LOCAL
	for k in range(1, near.size()):
		var p: Vector3 = near[k]
		if p.x < stop.x:
			_route.append(p)
		else:
			_onward.append(p)
	_route.append(stop)
	_onward.append(KauppaAuto.NEXT_LOCAL)


func come() -> void:
	_path = _route.duplicate()
	_i = 1
	_place(_path[0], (_path[1] - _path[0]).normalized())
	state = "coming"
	visible = true
	_open(false)
	if not _engine.playing:
		_engine.play()


func leave() -> void:
	if state != "parked":
		return
	_path = _onward.duplicate()
	_i = 0
	state = "leaving"
	_open(false)
	_set_solid(false)
	if not _engine.playing:
		_engine.play()


func say(text: String, seconds := 3.5) -> void:
	_bubble.text = "Maire: " + text
	_bubble_t = seconds


## Oven edusta (mökin paikallinen kehys): tästä puhutaan Mairelle ja noustaan autoon.
func door_pos() -> Vector3:
	return transform * Vector3(2.7, 0, DOOR_Z + 0.4)


func _place(p: Vector3, dir: Vector3) -> void:
	position = Vector3(p.x, Mokki.h(p.x, p.z) + 0.05, p.z)
	if dir.length() > 0.01:
		rotation.y = B.yaw_to(dir)


func _open(on: bool) -> void:
	seller.visible = on
	_driver.visible = not on
	_aukko.visible = on
	_door.visible = not on
	if on:
		seller.play("Idle", 0.0)


func _set_solid(on: bool) -> void:
	for c in _body.get_children():
		(c as CollisionShape3D).disabled = not on


func _process(delta: float) -> void:
	if _bubble_t > 0.0:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble.text = ""
	if state != "coming" and state != "leaving":
		return
	var step := SPEED * delta
	if state == "coming" and _i == _path.size() - 1:
		step *= clampf(position.distance_to(_path[_i]) / 14.0, 0.25, 1.0)
	var askel := step
	while step > 0.0 and _i < _path.size():
		var target := _path[_i]
		var flat := Vector3(target.x - position.x, 0, target.z - position.z)
		var d := flat.length()
		if d <= step:
			step -= d
			_place(target, flat)
			_i += 1
		else:
			_place(position + flat / d * step, flat)
			step = 0.0
	Moottori.aja(_engine, askel / delta, 0.7 if state == "leaving" else 0.2, delta)
	for w in _wheels:
		w.rotation.x -= SPEED * delta / WHEEL_R
	if _i >= _path.size():
		_engine.stop()
		if state == "coming":
			state = "parked"
			wait_t = WAIT
			if _path.size() >= 2:
				_place(position, _path[-1] - _path[-2])
			_open(true)
			_set_solid(true)
			Sfx.play_on(self, "torvi", 3.0, 0.88)
			arrived.emit()
		else:
			state = "away"
			visible = false
			left.emit()
