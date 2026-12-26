extends Node3D
## K-Marketin edustan mummot (#14): kaksi istuu penkillä, kolmas seisoo rollaattorinsa takana keppi kahvassa.
## Liian läheltä ja lujaa pyöräilevä tai kelloa soittava (anger) suututtaa penkin mummot: ne heittelevät
## kettukarkkeja kaaressa hetken ajan. Osuma horjauttaa (hit). Maahan jääneet karkit voi poimia jalan
## (candy_picked). Rollaattorimummon viereen ei kannata mennä: hän tarttuu keppiin ja huitaisee. Kepin varsi
## lasketaan joka ruutu kädestä kärkeen; osuma päähän tappaa (killed), kylkeen horjauttaa (hit).
## Paikallinen +Z = penkiltä parkkipaikalle päin, ja mummot katsovat sinne (hahmon malli katsoo -Z:aan).

const Ote := preload("res://scripts/ote.gd")
const B := preload("res://scripts/build.gd")
const T := preload("res://scripts/terrain.gd")
const Looks := preload("res://scripts/looks.gd")
const Hame := preload("res://scripts/hame.gd")
const Pose := preload("res://scripts/pose.gd")
const Muoto := preload("res://scripts/muoto.gd")

const ANGER_DIST := 4.0
const ANGER_SPEED := 5.0  # pyörän vauhti (m/s), jota lujempaa ohi kurvaava suututtaa
const ANGER_TIME := 6.0
const THROW_RANGE := 18.0
const FLIGHT := 0.9
const HIT_DIST := 1.1
const PICK_DIST := 0.9
const CANDY_LIFE := 40.0
const ANGRY_LINES := ["Hullu!", "Nuoriso nykyään!", "Katos pyörääs!", "Poliisi pittää kutsua!", "Senki pölijä!"]
const CALM_LINES := ["Kattokaa ny tuota.", "Ennen oli kaikki paremmin.", "Kallistunu taas maito.", "Onko se Santun vieras?"]
const SWING_LINES := ["Mitäs siinä notkut?!", "Hus siitä!", "Pois tieltä, nulikka!", "Älä tuu siihen!", "Kyllä mää sulle näytän!"]

# Penkki: istuimen yläpinta ja syvyys (z -SEAT_D/2 .. +SEAT_D/2), selkänoja takareunassa.
const SEAT_TOP := 0.44
const SEAT_D := 0.44
const BENCH_W := 2.0
const SITTERS := [-0.5, 0.5]  # istuvien mummojen x
const HIP_OVER_SEAT := 0.1  # lonkkaluun korkeus istuimen pinnasta (pakarat välissä)
const HIP_Z := -0.06  # lonkkaluun paikka istuimella (selkä nojaa taakse)
const FOOT_Y := 0.055  # jalkaterän luun korkeus maasta, kun jalka on lattialla
# Rollaattorimummo: seisoo penkin oikealla puolella, rollaattori edessään.
const STAND_POS := Vector3(2.05, 0, 0.2)
const ROLL_Z := 0.42  # rollaattorin takapyörien akseli mummon edessä
const GRIP := Vector3(0.25, 0.84, -0.16)  # oikean kahvan kädensija rollaattorin avaruudessa (vasen = -x)
const GRIP_R := 0.02  # kahvan säde (vaahtomuovi)
const KAHVA_OTE := {"oblique": 0.8, "sivuava": true}  # kahva viistosti kämmenen poikki: se kulkee kyynärvarren suuntaan (0,12:lla ranne taittuu)
const KAHVA_KYYNAR := Vector3(0.3, 0, 0.4)  # kyynärpää käden luusta ulos ja taakse
const SWING_DIST := 1.5  # tätä lähempänä mummo tarttuu keppiin
const SWING_COOLDOWN := 2.2
const WIND := 0.6  # keppi nousee
const STRIKE := 0.22  # huitaisu
const BACK := 0.7  # käsi takaisin kahvalle
const CANE_R := 0.0125  # varren säde
const CANE_AT := Vector3(0, -0.065, 0)  # ote varresta heti koukun alta
const CANE_OTE := {"flip": true, "oblique": 0.2, "sivuava": true}  # koukku pikkurillin puolella, varsi peukalon puolella (vasaraote)
const OTE_T := 0.16  # kahvalta otteeseen (s)
const CANE_LEN := 0.86  # kädestä kärkeen
const HEAD_R := 0.15  # pään säde + kepin paksuus
const BODY_R := 0.3

signal hit(direction: Vector3)
signal candy_picked
signal angered  # mummot suuttuivat (main.gd: moraali laskee)
signal killed  # keppi osui päähän
signal thrown  # kettukarkki lähti (rikos/temput.gd laskee mummoslalomin karkit)

var target: Node3D
var anger_speed := ANGER_SPEED  # päivän tilat (#18) säätävät herkkyyttä

var _grans: Array[Node3D] = []  # 0–1 penkillä, 2 rollaattorin takana
var _bubbles: Array[Label3D] = []
var _bubble_t: Array[float] = [0.0, 0.0, 0.0]
var _throw_t: Array[float] = [0.0, 0.0]
var _angry := 0.0
## Utajärven lehtinen kädessä (lennokit_vaalassa.gd lue_lappu): penkin mummot lukevat, suuttuvat, rypistävät ja heittävät pois.
const LUKU_S := 5.2
const RAIVO_S := 3.4
const LAPPU := Vector2(0.36, 0.252)
const LAPPU_LINES := [[0.3, 0, "Mikä ihimeen lentoposti tämä on?"], [2.4, 1, "Niska takasin?!"], [4.4, 0, "Ei ikinä!"],
	[5.6, 2, "Kyllä mää niille niskat näytän!"], [7.4, 1, "Sata vuotta samaa sotaa! Hävetkää!"]]
var _laput: Array = []  # [solmu, mummo]
var _luku_t := -1.0  # aika lukemisen alusta, < 0 = ei lue
var _luku_i := 0
var _pallot: Array = []  # [solmu, nopeus]
var _chat_t := 6.0
var _flying: Array = []  # {node, from, to, t}
var _ground: Array = []  # {node, age}
var _stand: Node3D  # rollaattorimummo ja rollaattori, kääntyy kohti tulijaa
var _stand_yaw := 0.0
var _hooked_cane: Node3D  # keppi rollaattorin kahvassa
var _hand_cane: Node3D  # sama keppi kädessä (Ote)
var _cane_otteessa := Transform3D()  # kepin paikka käden luussa
var _ote := {}  # vasaraote varresta (Ote.solve)
var _kahvaote := {}  # "_l", "_r": ote rollaattorin kahvasta (Ote.solve)
var _swing_t := 0.0  # > 0: huitaisu käynnissä (aika alusta)
var _swing_cd := 0.0
var _swing_done := false  # tämän huitaisun osuma jo käsitelty
var _prev_seg: Array = []  # edellisen ruudun [käsi, kärki] (pyyhkäisy ruutujen välissä)
var _nosto_seg := []  # varsi noston viimeisessä ruudussa: lyönnin ensimmäinen pyyhkäisy alkaa siitä
var _stars: Array = []  # {node, vel, age}
var _aim := Vector3(0, 0, -1)  # lyönnin vaakasuunta hahmon avaruudessa (kohti tulijan päätä), lukittuu lyönnin alkaessa
var _aim_e := 0.3  # pään korotuskulma olasta
var _syli := 1.0  # istuvien kädet: 1 = sylissä, 0 = animaation mukana
var _strike_from := Vector3.ZERO  # käsi lyönnin lopussa (paluun alku)


func _ready() -> void:
	_build_bench()
	for i in 3:
		var g := Looks.make(self, Looks.MUMMOT[i])
		_grans.append(g)
		_dress(g, Looks.MUMMOT[i])
	for i in SITTERS.size():
		_seat(_grans[i], SITTERS[i], Looks.MUMMOT[i].has("skirt"))
	_build_stander(_grans[2])
	_kadet_syliin()
	for i in 3:
		var head: Vector3 = _grans[i].global_transform * _grans[i].bone_position("Head")
		_bubbles.append(B.bubble(self, to_local(head) + Vector3(0, 0.5, 0.1), Color.WHITE))


# --- Rakennus ------------------------------------------------------------------

## Puinen säleistö valurautajaloilla ja käsinojilla: kolme istuinlautaa, kaksi selkälautaa.
func _build_bench() -> void:
	var wood := Color(0.55, 0.35, 0.18)
	var iron := Color(0.16, 0.17, 0.18)
	for k in 3:
		var z := -SEAT_D / 2.0 + 0.075 + k * (SEAT_D - 0.15) / 2.0
		B.mesh(self, B.boxm(Vector3(BENCH_W, 0.035, 0.13)), Vector3(0, SEAT_TOP - 0.018, z), wood.lightened(0.04 * k))
		B.mesh(self, B.boxm(Vector3(BENCH_W - 0.02, 0.012, 0.11)), Vector3(0, SEAT_TOP - 0.04, z), wood.darkened(0.35))
	for k in 2:
		var y := SEAT_TOP + 0.2 + k * 0.17
		B.mesh(self, B.boxm(Vector3(BENCH_W, 0.12, 0.03)), Vector3(0, y, -SEAT_D / 2.0 - 0.02 - k * 0.025), wood.lightened(0.03 * k),
			Vector3(-9, 0, 0))
	for x in [-BENCH_W / 2.0 + 0.1, BENCH_W / 2.0 - 0.1]:
		B.mesh(self, B.boxm(Vector3(0.05, SEAT_TOP, 0.05)), Vector3(x, SEAT_TOP / 2.0, SEAT_D / 2.0 - 0.05), iron)
		B.mesh(self, B.boxm(Vector3(0.05, SEAT_TOP + 0.45, 0.05)), Vector3(x, (SEAT_TOP + 0.45) / 2.0, -SEAT_D / 2.0 - 0.02), iron,
			Vector3(-5, 0, 0))
		B.mesh(self, B.boxm(Vector3(0.05, 0.04, SEAT_D)), Vector3(x, SEAT_TOP - 0.06, 0), iron)
		B.mesh(self, B.boxm(Vector3(0.06, 0.035, SEAT_D - 0.02)), Vector3(x, SEAT_TOP + 0.22, 0.0), wood.darkened(0.1))
		B.mesh(self, B.boxm(Vector3(0.04, 0.22, 0.04)), Vector3(x, SEAT_TOP + 0.11, SEAT_D / 2.0 - 0.05), iron)
	var body := StaticBody3D.new()
	add_child(body)
	body.add_child(B.box_shape(Vector3(BENCH_W, 1.0, 0.6), Vector3(0, 0.5, 0)))
	body.add_child(B.box_shape(Vector3(0.7, 1.0, 0.9), STAND_POS + Vector3(0, 0.5, 0.3)))


## Istuva mummo penkille: lantio istuimelle ja jalat maahan lasketaan istuma-animaation luista.
## hame = polvet yhdessä.
func _seat(g: Node3D, x: float, hame := false) -> void:
	g.rotation.y = PI
	g.position = Vector3(x, 0, 0)
	g.play("Sitting_Idle", 0.0)
	g.anim.seek(randf() * 2.0, true)
	var pel: Vector3 = g.transform * g.bone_position("pelvis")
	g.position += Vector3(0, SEAT_TOP + HIP_OVER_SEAT - pel.y, HIP_Z - pel.z)
	# Jalkaterät lattiaan siihen kohtaan, mihin animaatio ne vie (hahmon avaruudessa).
	for side in ["_l", "_r"]:
		var f: Vector3 = g.bone_position("foot" + side)
		var foot := Vector3(f.x * (0.58 if hame else 1.0), FOOT_Y + g.shoe_sole - g.position.y, f.z - 0.06)  # kengänpohja lattialle
		g.set_ik("leg" + side, "thigh" + side, "calf" + side, "foot" + side, foot, foot + Vector3(0, 0.5, -0.6))


## Istuvien kädet syliin hameen tai housujen päälle. Istuma-animaation kädet ovat reiden korkeudella eli hameen sisällä.
## Jalka-IK:n pitää olla voimassa ruudun ajan ennen kuin pinta luetaan (Pose.hands_on_thighs).
func _kadet_syliin() -> void:
	for f in 2:
		await get_tree().process_frame
	if not is_inside_tree():
		return
	for i in SITTERS.size():
		Pose.hands_on_thighs(_grans[i], self)
		if DisplayServer.get_name() != "headless":
			Pose._fit_hands(_grans[i])  # kämmen kankaan pintaan (rako 3 mm)


## Suuttuneena kädet elehtivät ja heittävät (animaatio), muuten ne lepäävät sylissä.
func _kasien_paino(delta: float) -> void:
	_syli = move_toward(_syli, 0.0 if _angry > 0.0 or raivoaa() else 1.0, delta * 3.0)
	for i in SITTERS.size():
		for lr: String in ["_l", "_r"]:
			_grans[i].set_ik_weight("arm" + lr, _syli)


## Rollaattorimummo: rollaattori edessä, kädet kahvoilla (IK), selkä kumarassa, keppi oikeassa kahvassa.
func _build_stander(g: Node3D) -> void:
	_stand = Node3D.new()
	_stand.position = STAND_POS
	add_child(_stand)
	remove_child(g)
	_stand.add_child(g)
	g.rotation.y = PI
	g.play("Idle", 0.0)
	_selka(0.0)
	g.set_override("neck_01", Vector3.RIGHT, 0.2)
	var roll := _rollator()
	roll.position = Vector3(0, 0, ROLL_Z)
	_stand.add_child(roll)
	_hooked_cane = keppi()
	# Koukku kahvan yli käden etupuolella: varsi ulkona, koukun kaaren (säde 0,045) sisäpinta kahvan päällä.
	_hooked_cane.position = Vector3(-GRIP.x - 0.045, GRIP.y + 0.009, GRIP.z + 0.073)
	_hooked_cane.rotation.y = PI / 2.0
	roll.add_child(_hooked_cane)
	_hand_cane = keppi()
	_hand_cane.visible = false
	add_child(_hand_cane)
	_ote = Ote.solve(g, "_r", CANE_R, CANE_OTE, Ote.fit(g, "_r", CANE_R, CANE_OTE))
	for lr: String in ["_l", "_r"]:
		_kahvaote[lr] = Ote.solve(g, lr, GRIP_R, KAHVA_OTE, Ote.fit(g, lr, GRIP_R, KAHVA_OTE))
	_grip_hands(1.0)


## Kädet kahvoille: right_w = 1 oikea käsi kahvassa, 0 kädessä keppi (IK-kohde annetaan erikseen).
func _grip_hands(right_w: float) -> void:
	var g := _grans[2]
	for s in [[-1.0, "_l"], [1.0, "_r"]]:
		if s[1] == "_r" and right_w < 1.0:
			continue
		var k := _kahvalla(s[0], s[1])
		g.set_grip(s[1], _kahvaote[s[1]].rots)
		g.set_ik("arm" + s[1], "upperarm" + s[1], "lowerarm" + s[1], "hand" + s[1], k.origin, k.origin + KAHVA_KYYNAR * Vector3(s[0], 1, 1))
		g.set_ik_orient("arm" + s[1], k.basis, 1.0)


## Käden luun asento rollaattorin kahvalla mummon avaruudessa. Mummon oikea käsi on rollaattorin -x-puolella (mummo ja
## rollaattori katsovat +Z:aan). Ote.kasi: kahva kulkee kämmenen poikki etu- ja takasuunnassa, kämmen painaa kahvaa ylhäältä
## ja vähän ulkoa, ja sormet kiertyvät sen ympäri ulkokautta kyynärvarren jatkeena.
func _kahvalla(sd: float, lr: String) -> Transform3D:
	var inv := _grans[2].transform.affine_inverse()
	var p: Vector3 = inv * Vector3(-sd * GRIP.x, GRIP.y, ROLL_Z + GRIP.z)
	return Ote.kasi(_kahvaote[lr], p, inv.basis * Vector3.BACK, inv.basis * Vector3(sd * 0.3, -1, 0).normalized(),
		inv.basis * Vector3(-sd * 0.3, -0.3, 1))


## Rollaattori +Z:aan: punainen alumiinirunko, mustat kahvat jarrukahvoineen, istuinlauta, ostoskori
## edessä (K-kassi ja ruisleipä) ja neljä pyörää, edessä kääntyvät haarukat. Origo takapyörien välissä maassa.
func _rollator() -> Node3D:
	var r := Node3D.new()
	var red := Color(0.72, 0.08, 0.1)
	var black := Color(0.06, 0.06, 0.07)
	var steel := Color(0.72, 0.73, 0.75)
	var runko := Muoto.new()
	for s in [-1.0, 1.0]:
		var x: float = s * GRIP.x
		var top := Vector3(x, GRIP.y - 0.03, GRIP.z + 0.1)
		var join := Vector3(x, 0.58, 0.04)
		# Runkoputki takapyörältä ylös, taive ja vaakaan kahvan sisään yhtenä putkena.
		var ala := Vector3(x, 0.11, 0.0)
		var kulma := ala.lerp(top, (GRIP.y - 0.11) / (top.y - 0.11))
		var ennen := kulma.move_toward(ala, 0.05)
		var kahvaan := Vector3(x, GRIP.y, GRIP.z + 0.075)
		var polku := [ala]
		for k in 9:
			var t := k / 8.0
			polku.append(ennen.lerp(kulma, t).lerp(kulma.lerp(kahvaan, t), t))
		runko.putki(polku, 0.014, B.mat(red), 10, 1)
		runko.putki([Vector3(x, 0.15, 0.58), join], 0.014, B.mat(red), 10, 1)
		# Kahva: musta vaahtomuovi, pää pyöristetty; jarrukahva sen alla ja vaijeri alas takapyörälle.
		runko.putki([Vector3(x, GRIP.y, GRIP.z + 0.085), Vector3(x, GRIP.y, GRIP.z - 0.06)], 0.02, B.mat(black), 16, 1)
		B.mesh(r, B.sphere(0.021, 10), Vector3(x, GRIP.y, GRIP.z - 0.06), black)
		# Vipu ja vaijeri lähtevät kahvan etupään pannasta.
		runko.putki([Vector3(x, GRIP.y, GRIP.z + 0.084), Vector3(x, GRIP.y, GRIP.z + 0.104)], 0.0185, B.mat(black), 16, 1)
		runko.putki([Vector3(x, GRIP.y - 0.013, GRIP.z + 0.096), Vector3(x, GRIP.y - 0.026, GRIP.z + 0.09), Vector3(x, GRIP.y - 0.029, GRIP.z + 0.07),
			Vector3(x, GRIP.y - 0.033, GRIP.z), Vector3(x, GRIP.y - 0.042, GRIP.z - 0.056)], 0.0055, B.mat(steel), 8, 1)
		runko.putki([Vector3(x + s * 0.014, GRIP.y - 0.01, GRIP.z + 0.096), Vector3(x + s * 0.024, GRIP.y - 0.04, GRIP.z + 0.094),
			Vector3(x + s * 0.026, GRIP.y - 0.1, GRIP.z + 0.09), Vector3(x + s * 0.03, 0.5, 0.0), Vector3(x + s * 0.025, 0.14, 0.01)], 0.0035, B.mat(black), 6, 1)
		# Pyörät: takana kiinteät, edessä kääntyvä haarukka.
		_wheel(r, Vector3(x, 0.1, 0.0), black, steel)
		B.tube(r, Vector3(x, 0.15, 0.58), Vector3(x, 0.1, 0.62), 0.012, steel)
		_wheel(r, Vector3(x, 0.1, 0.62), black, steel)
	runko.solmu(r, "Runko")
	# Poikkiputket, istuinlauta ja selkänojahihna.
	B.tube(r, Vector3(-GRIP.x, 0.56, 0.06), Vector3(GRIP.x, 0.56, 0.06), 0.012, red)
	B.tube(r, Vector3(-GRIP.x, 0.3, 0.5), Vector3(GRIP.x, 0.3, 0.5), 0.011, red)
	B.mesh(r, B.boxm(Vector3(GRIP.x * 2.0 - 0.02, 0.025, 0.28)), Vector3(0, 0.6, 0.2), Color(0.18, 0.22, 0.35))
	B.mesh(r, B.boxm(Vector3(GRIP.x * 2.0 - 0.06, 0.012, 0.25)), Vector3(0, 0.617, 0.2), Color(0.25, 0.3, 0.45))
	B.mesh(r, B.boxm(Vector3(GRIP.x * 2.0, 0.07, 0.015)), Vector3(0, 0.72, -0.02), Color(0.15, 0.15, 0.17))
	# Ostoskori istuimen alla edessä: verkkokori, jossa K-kassi ja ruisleipä.
	var basket := Color(0.12, 0.14, 0.2)
	for y: float in [0.33, 0.357, 0.513]:  # etureuna lankoina: kassin K-ruutu näkyy välistä
		B.mesh(r, B.boxm(Vector3(0.36, 0.014, 0.012)), Vector3(0, y, 0.42), basket)
	B.mesh(r, B.boxm(Vector3(0.36, 0.012, 0.22)), Vector3(0, 0.32, 0.31), basket)
	for s in [-1.0, 1.0]:
		B.mesh(r, B.boxm(Vector3(0.012, 0.2, 0.22)), Vector3(s * 0.18, 0.42, 0.31), basket)
	B.mesh(r, B.boxm(Vector3(0.3, 0.17, 0.16)), Vector3(0, 0.42, 0.31), Color(0.93, 0.93, 0.91))
	B.mesh(r, B.boxm(Vector3(0.302, 0.016, 0.162)), Vector3(0, 0.49, 0.31), Color(0.88, 0.09, 0.12))  # kassin punainen raita
	var k: Node3D = load("res://scripts/ketjumerkit.gd").merkki(r, "k", 0.1, {"osa": true})
	k.position = Vector3(0, 0.422, 0.3905)
	B.mesh(r, B.boxm(Vector3(0.16, 0.045, 0.1)), Vector3(0.05, 0.537, 0.3), Color(0.24, 0.14, 0.08), Vector3(0, 17, 6))  # leipä kassin ja istuimen (alapinta 0,587) välissä
	B.mesh(r, B.boxm(Vector3(0.15, 0.008, 0.09)), Vector3(0.0475, 0.5625, 0.3), Color(0.38, 0.24, 0.14), Vector3(0, 17, 6))
	return r


func _wheel(r: Node3D, at: Vector3, tire: Color, hub: Color) -> void:
	B.mesh(r, B.cyl(0.1, 0.1, 0.04, 20), at, tire, Vector3(0, 0, 90))
	B.mesh(r, B.cyl(0.055, 0.055, 0.045, 14), at, hub, Vector3(0, 0, 90))
	B.mesh(r, B.cyl(0.015, 0.015, 0.05, 8), at, tire.lightened(0.2), Vector3(0, 0, 90))


## Kävelykeppi: tumma puuvarsi, käyrä koukkukahva ja kumitulppa. Origo kahvan kaaren päällä (kämmen),
## varsi -Y:hen, koukku +Z:aan.
static func keppi() -> Node3D:
	var c := Node3D.new()
	var puu := StandardMaterial3D.new()  # lakattu puu
	puu.albedo_color = Color(0.3, 0.17, 0.08)
	puu.roughness = 0.45
	# Varsi ja koukku yhtenä taivutettuna puuna: varsi ylös, puolikaari ja lyhyt pää alas.
	var r := 0.045
	var polku := [Vector3(0, -CANE_LEN + 0.03, 0)]
	for k in 17:
		var a := PI * k / 16.0
		polku.append(Vector3(0, r * sin(a) - 0.02, r - r * cos(a)))
	var paa := Vector3(0, -0.055, 2.0 * r)
	polku.append(paa)
	var m := Muoto.new()
	m.putki(polku, CANE_R, puu, 12, 1)
	m.solmu(c, "Puu")
	B.mesh(c, B.sphere(CANE_R, 12), paa, puu.albedo_color).material_override = puu
	B.mesh(c, B.cyl(0.013, 0.014, 0.012, 10), Vector3(0, -0.12, 0), Color(0.75, 0.65, 0.35))
	B.mesh(c, B.cyl(0.015, 0.016, 0.04, 10), Vector3(0, -CANE_LEN + 0.02, 0), Color(0.05, 0.05, 0.05))
	return c


## Mummon asusteet: permanenttikiharat, huivi tai huopahattu, käsilaukku tai kaulahuivi.
func _dress(g: Node3D, look: Dictionary) -> void:
	var k := float(look.get("height", 1.8)) / 1.8
	if look.has("perm"):
		Looks.add_perm(g, look.perm, k, look.has("hat"))
	if look.has("hat"):
		Looks.add_felt_hat(g, look.hat, k)
	# Kävelytakin helma hameen (looks.gd add_skirt) päällä: peittää paidan ja hameen rajan.
	if look.has("skirt") and look.has("coat_hem"):
		Hame.takki(g, look.shirt)


# --- Käytös --------------------------------------------------------------------

## Kello tai muu kiusanteko: suuttuvat varmasti.
func anger() -> void:
	if _angry <= 0.0:
		angered.emit()
		for i in 3:
			_say(i, "Mummo: " + ANGRY_LINES.pick_random())
		for i in _throw_t.size():
			_throw_t[i] = randf_range(0.2, 0.8)
	_angry = ANGER_TIME


## Penkin mummot saavat lehtisen käteen: etupuoli heihin päin, tyhjä kääntöpuoli katsojaan.
func lue_lappu(kuva: Material) -> void:
	if _luku_t >= 0.0 or _angry > 0.0:
		return
	_luku_t = 0.0
	_luku_i = 0
	var tyhja := StandardMaterial3D.new()
	tyhja.albedo_color = Color(0.9, 0.87, 0.78)
	tyhja.roughness = 0.95
	for i in SITTERS.size():
		var g := _grans[i]
		var n := Node3D.new()
		g.add_child(n)
		var paa: Vector3 = g.bone_position("Head")
		n.position = paa + Vector3(0, -0.27, -0.36)
		n.rotation.x = 0.55  # yläreuna poispäin: katse alaviistoon lappuun
		for e: Array in [[0.0, kuva, 0.0], [PI, tyhja, -0.002]]:
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = LAPPU
			mi.mesh = q
			mi.material_override = e[1]
			mi.rotation.y = e[0]
			mi.position.z = e[2]
			n.add_child(mi)
		_laput.append([n, i])
		for lr: String in ["_l", "_r"]:
			var s := -1.0 if lr == "_l" else 1.0
			var ranne: Vector3 = n.position + n.basis * Vector3(LAPPU.x * 0.5 * s, -0.05, 0.02) + Vector3(0.012 * s, -0.045, 0.085)
			g.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ranne, ranne + Vector3(0.25 * s, -0.4, 0.3))
			g.set_ik_orient("arm" + lr, Pose.palm_on(Vector3(-0.1 * s, 0.5, -0.86).normalized(), Vector3(-s, 0, 0), lr == "_l"), 1.0)
		g.set_override("Head", Vector3.RIGHT, -0.28)
	Sfx.play_at(_grans[0].global_position, "paperi", -2.0)


func lukee() -> bool:
	return _luku_t >= 0.0 and _luku_t < LUKU_S


func raivoaa() -> bool:
	return _luku_t >= LUKU_S


func _luku_tick(delta: float) -> void:
	for i in range(_pallot.size() - 1, -1, -1):
		var q: Array = _pallot[i]
		q[1] += Vector3.DOWN * 9.8 * delta
		(q[0] as Node3D).position += q[1] * delta
		(q[0] as Node3D).rotate_x(delta * 9.0)
		if (q[0] as Node3D).position.y < 0.05:
			(q[0] as Node3D).position.y = 0.05
			get_tree().create_timer(30.0).timeout.connect((q[0] as Node3D).queue_free)
			_pallot.remove_at(i)
	if _luku_t < 0.0:
		return
	var ennen := _luku_t
	_luku_t += delta
	if _luku_i < LAPPU_LINES.size() and _luku_t >= float(LAPPU_LINES[_luku_i][0]):
		var r: Array = LAPPU_LINES[_luku_i]
		_say(r[1], "Mummo: " + str(r[2]))
		if _luku_i >= 1:
			for i in 3:
				_ilme(i, "vihainen", 9.0)
		_luku_i += 1
	if lukee():
		for l: Array in _laput:  # paperi tärisee kiukusta
			(l[0] as Node3D).rotation.z = sin(_luku_t * 31.0 + l[1]) * 0.03 * smoothstep(2.4, 4.0, _luku_t)
	elif ennen < LUKU_S:
		# Rypistetään ja heitetään.
		for l: Array in _laput:
			var g := _grans[l[1]]
			var p: Vector3 = g.transform * (l[0] as Node3D).position
			(l[0] as Node3D).queue_free()
			var pallo := B.mesh(self, B.kivi_mesh(l[1], 0.06), p, Color(0.93, 0.9, 0.8))
			pallo.scale = Vector3.ONE * 0.55
			_pallot.append([pallo, Vector3(randf_range(-0.6, 0.6), 3.0, 3.4 + l[1] * 0.7)])
			g.clear_overrides()
		_laput.clear()
		Sfx.play_at(global_position, "paperi_taitto", 2.0, 0.8)
		Sfx.play_at(_grans[1].global_position, "grunt", -4.0, 1.6)
	if _luku_t > LUKU_S + RAIVO_S:
		_luku_t = -1.0
		_kadet_syliin()


## Mummon kasvot (ilmeet.gd), jos hahmolla on ne.
func _ilme(i: int, ilme: String, s: float) -> void:
	for n in _grans[i].find_children("*", "", true, false):
		if n.has_method("hetki") and n.has_method("aseta"):
			n.hetki(ilme, s)
			return


func is_angry() -> bool:
	return _angry > 0.0


func distance_to_target() -> float:
	if target == null:
		return INF
	var d := target.global_position - global_position
	return Vector2(d.x, d.z).length()


func _process(delta: float) -> void:
	for i in 3:
		_bubble_t[i] -= delta
		if _bubble_t[i] <= 0.0:
			_bubbles[i].text = ""
	_update_candies(delta)
	_update_stars(delta)
	_update_stander(delta)
	_luku_tick(delta)
	if target == null:
		return
	_kasien_paino(delta)
	var d := distance_to_target()
	var on_bike := target.has_method("set_rider_visible")
	if on_bike and d < ANGER_DIST and absf(float(target.get("speed"))) > anger_speed:
		anger()
	if _angry > 0.0:
		_angry -= delta
		if d > THROW_RANGE * 1.4:
			_angry = 0.0  # poistui: rauhoittuvat
		for i in _throw_t.size():
			_grans[i].play("Sitting_Talking", 0.2)
			_throw_t[i] -= delta
			if _throw_t[i] <= 0.0 and d < THROW_RANGE:
				_throw_t[i] = randf_range(1.2, 2.0)
				_throw(i)
		if _angry <= 0.0:
			_say(randi() % 3, "Mummo: No niin. Mennään kattomaan Salkkareita.")
		return
	if _luku_t >= 0.0:
		for i in _throw_t.size():
			_grans[i].play("Sitting_Talking" if raivoaa() else "Sitting_Idle", 0.25)
		return
	for i in _throw_t.size():
		_grans[i].play("Sitting_Idle", 0.3)
	_chat_t -= delta
	if _chat_t <= 0.0 and d < 12.0:
		_chat_t = randf_range(7.0, 12.0)
		_say(randi() % 3, "Mummo: " + CALM_LINES.pick_random())


func _say(i: int, text: String) -> void:
	_bubbles[i].text = text
	_bubble_t[i] = 2.2


# --- Rollaattorimummon keppi ---------------------------------------------------

## Mummon selkä: kumara ja lyönnissä lisäksi eteen (u 0..1), jotta keppi yltää tulijan päähän vasaraotteella.
func _selka(u: float) -> void:
	_grans[2].set_override("spine_01", Vector3.RIGHT, SELKA[0] - NOJA * 0.6 * u)
	_grans[2].set_override("spine_02", Vector3.RIGHT, SELKA[1] - NOJA * 0.4 * u)


func _update_stander(delta: float) -> void:
	var g := _grans[2]
	_swing_cd -= delta
	var near := INF
	if target != null:
		var to := _stand.to_local(target.global_position)
		near = Vector2(to.x, to.z - 0.3).length()
		# Kääntyy rollaattoreineen tulijaa kohti (enintään ~55° kumpaankin suuntaan).
		if near < 5.0 and _swing_t < WIND:
			var want := clampf(atan2(to.x, to.z), -0.95, 0.95) + _stand_yaw
			want = clampf(want, -0.95, 0.95)
			_stand_yaw = move_toward(_stand_yaw, want, 1.6 * delta)
			_stand.rotation.y = _stand_yaw
		if _swing_t <= 0.0 and _swing_cd <= 0.0 and near < SWING_DIST:
			_swing_t = 0.001
			_swing_done = false
			_prev_seg = []
			_nosto_seg = []
			_ota_keppi()
			_say(2, "Mummo: " + SWING_LINES.pick_random())
			Sfx.play_at(g.global_position, "grunt", -8.0, 1.6)
	if _swing_t <= 0.0:
		return
	_swing_t += delta
	_selka(smoothstep(WIND, WIND + STRIKE * 0.7, _swing_t) * (1.0 - smoothstep(WIND + STRIKE, WIND + STRIKE + BACK, _swing_t)))
	var grip_r: Vector3 = g.transform.affine_inverse() * Vector3(-GRIP.x, GRIP.y, ROLL_Z + GRIP.z)
	var sh: Vector3 = g.bone_position("upperarm_r")
	var t := _swing_t
	if t < WIND and target != null:
		# Tähtää nostovaiheen ajan; lyönti kulkee olan kautta pystytasossa kohti päätä.
		var d: Vector3 = g.to_local(_head_pos()) - (sh + Vector3(0, 0.3, 0))
		var flat := Vector2(d.x, d.z)
		if flat.length() > 0.05:
			_aim = Vector3(d.x, 0, d.z).normalized()
			_aim_e = atan2(d.y, flat.length())
	var hand: Vector3
	if t < WIND:
		hand = grip_r.lerp(sh + _arc_dir(ARM_UP) * ARM_R, smoothstep(0.0, 1.0, t / WIND))
	elif t < WIND + STRIKE:
		hand = sh + _arc_dir(_strike_phi(t)) * lerpf(ARM_R, ARM_ISKU, _strike_u(t))
		_strike_from = hand
		if _prev_seg.is_empty():
			Sfx.play_at(g.global_position + Vector3(0, 1.4, 0), "whoosh", -2.0, 0.8)
	elif t < WIND + STRIKE + BACK:
		hand = _strike_from.lerp(grip_r, smoothstep(0.0, 1.0, (t - WIND - STRIKE) / BACK))
	else:
		_swing_t = 0.0
		_swing_cd = SWING_COOLDOWN
		_laske_keppi()
		_grip_hands(1.0)
		return
	# Käsi varren ympäri vasaraotteella: varsi peukalon puolella suuntaan dir, sormet kyynärvarren jatkeena. Alussa ja
	# lopussa käsi siirtyy kahvan päältä otteeseen (w).
	var w := smoothstep(0.0, OTE_T, t) * (1.0 - smoothstep(WIND + STRIKE + BACK - OTE_T, WIND + STRIKE + BACK, t))
	var dir := _cane_dir(t)
	var kyyn: Vector3 = hand - g.bone_position("lowerarm_r")
	var f := (kyyn - dir * kyyn.dot(dir)).normalized()
	var k := _kahvalla(1.0, "_r").interpolate_with(Ote.kasi(_ote, hand, dir, dir.cross(f), f), w)
	g.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", k.origin, k.origin + KAHVA_KYYNAR.lerp(Vector3(0.6, -0.3, 0.2), w))
	g.set_ik_orient("arm_r", k.basis, 1.0)
	_place_cane(t, w, delta)


## Keppi kahvasta käteen (Ote.hold: sormet varren ympäri, keppi käden luussa) ja takaisin kahvaan.
func _ota_keppi() -> void:
	_hooked_cane.visible = false
	_hand_cane.visible = true
	Ote.hold(_grans[2], "_r", _hand_cane, CANE_R, CANE_AT, CANE_OTE)
	_cane_otteessa = _hand_cane.transform


func _laske_keppi() -> void:
	Ote.release(_grans[2], "_r", true)
	add_child(_hand_cane)
	_hand_cane.visible = false
	_hooked_cane.visible = true


## Kepin suunta hahmon avaruudessa (eteen -Z, oikealle +X): kahvalta kärki vasemmalle eteen, nousee olan taakse ja lyö
## ylhäältä tähtäystasossa (_aim) pään läpi eteen alas, sitten laskeutuu takaisin. Vasaraotteessa varsi on kyynärvarteen
## nähden kulmassa, joten käsivarsi (ARM_*) kulkee varren alla ja ranne ojentuu lyönnissä (RANNE_*). Huitaisun aikana
## varsi pyyhkäistään edellisen ruudun asennosta tähän ja tarkistetaan osumat.
const CANE_ALKU := Vector3(-0.7, 0.3, -0.65)
const ARM_R := 0.5  # ote olasta (m)
const ARM_ISKU := 0.54  # ja lyönnin lopussa: käsi ojentuu, jotta keppi yltää päähän 1,3 metristä (kauempaa osuu kylkeen)
const ARM_UP := 100.0  # käsivarren kulma tähtäyssuunnasta ylöspäin lyönnin alussa
const ARM_END := -50.0  # ja lopussa pään korotuskulman alapuolella
const RANNE_UP := 55.0  # varren kulma käsivarren yläpuolella lyönnin alussa
const RANNE_END := 22.0  # ja lopussa
const SELKA := [-0.22, -0.12]  # selän kumara (spine_01, spine_02)
const NOJA := 0.52  # selkä nojaa lyöntiin eteen tämän verran lisää (rad)


## Suunta tähtäystasossa: phi asteina vaakasuunnasta ylöspäin.
func _arc_dir(phi: float) -> Vector3:
	var r := deg_to_rad(phi)
	return _aim * cos(r) + Vector3.UP * sin(r)


func _strike_u(t: float) -> float:
	return pow(clampf((t - WIND) / STRIKE, 0.0, 1.0), 1.4)


func _strike_phi(t: float) -> float:
	return lerpf(ARM_UP, rad_to_deg(_aim_e) + ARM_END, _strike_u(t))


func _cane_dir(t: float) -> Vector3:
	var alku := CANE_ALKU.normalized()
	if t < WIND:
		return alku.slerp(_arc_dir(ARM_UP + RANNE_UP), smoothstep(0.0, 1.0, t / WIND))
	var lyonti := _arc_dir(_strike_phi(t) + lerpf(RANNE_UP, RANNE_END, _strike_u(t)))
	if t < WIND + STRIKE:
		return lyonti
	return lyonti.slerp(alku, smoothstep(0.0, 1.0, (t - WIND - STRIKE) / BACK))


## Keppi on käden luussa; w < 1 = matkalla kahvan ripustuksesta otteeseen.
func _place_cane(t: float, w: float, delta: float) -> void:
	_hand_cane.transform = _cane_otteessa
	if w < 1.0:
		_hand_cane.global_transform = _hooked_cane.global_transform.interpolate_with(_hand_cane.global_transform.orthonormalized(), w)
	var grip := _hand_cane.global_position
	var dir := -_hand_cane.global_basis.y.normalized()
	var tip := grip + dir * CANE_LEN
	if t < WIND:
		_nosto_seg = [grip, tip]
	# Keppi on käden luussa, joten sen paikka on edellisen ruudun asennosta: tarkistus jatkuu ruudun yli lyönnin lopusta.
	if t >= WIND and t - delta < WIND + STRIKE + 0.05 and not _swing_done and target != null:
		var seg := [grip, tip]
		var prev: Array = _prev_seg
		if prev.is_empty():
			prev = seg if _nosto_seg.is_empty() else _nosto_seg
		_prev_seg = seg
		var head := _head_pos()
		var body := target.global_position + Vector3(0, 1.1, 0)
		# Ruutujen välissä varsi kulkee kaarta olan ympäri: suora oikaisisi pään alta, kun ruutuja on vähän.
		var olka: Vector3 = _grans[2].global_transform * _grans[2].bone_position("upperarm_r")
		for k in 13:
			var u := k / 12.0
			var a: Vector3 = olka + (prev[0] - olka).slerp(seg[0] - olka, u)
			var b: Vector3 = olka + (prev[1] - olka).slerp(seg[1] - olka, u)
			if _seg_dist(head, a, b) < HEAD_R:
				_on_head_hit(head)
				return
			if _seg_dist(body, a, b) < BODY_R:
				_swing_done = true
				var push := target.global_position - _stand.global_position
				push.y = 0.0
				Sfx.play_at(body, "isku", 0.0)
				hit.emit(push.normalized())
				_say(2, "Mummo: Ja seuraava osuu päähän!")
				return


func _on_head_hit(head: Vector3) -> void:
	_swing_done = true
	Sfx.play_at(head, "punch_heavy", 2.0, 0.8)
	Sfx.play_at(head, "axe", -6.0, 1.4)
	_say(2, "Mummo: Nuoriso ei kestä mittään.")
	for i in 10:
		var st := MeshInstance3D.new()
		st.mesh = B.sphere(0.03, 6)
		st.material_override = B.mat(Color(1.0, 0.9, 0.2)).duplicate()
		(st.material_override as StandardMaterial3D).emission_enabled = true
		(st.material_override as StandardMaterial3D).emission = Color(1.0, 0.8, 0.1)
		add_child(st)
		st.global_position = head
		var a := TAU * i / 10.0
		_stars.append({"node": st, "vel": Vector3(cos(a) * 1.2, randf_range(0.8, 1.8), sin(a) * 1.2), "age": 0.0})
	killed.emit()


func _update_stars(delta: float) -> void:
	for s in _stars.duplicate():
		s.age += delta
		s.vel.y -= 4.0 * delta
		var n: Node3D = s.node
		n.global_position += s.vel * delta
		n.scale = Vector3.ONE * maxf(0.0, 1.0 - s.age / 1.2)
		if s.age > 1.2:
			n.queue_free()
			_stars.erase(s)


## Pelaajan pään keskipiste: hahmon pääluusta (jalan _body, pyörällä _rider), muuten 1.68 m maasta.
func _head_pos() -> Vector3:
	for n in ["_body", "_rider"]:
		var c = target.get(n)
		if c is Node3D and c.has_method("bone_position") and c.is_visible_in_tree():
			return c.global_transform * c.bone_position("Head") + Vector3(0, 0.08, 0)
	return target.global_position + Vector3(0, 1.68, 0)


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var u := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * u)


# --- Kettukarkit -----------------------------------------------------------------

## Kettukarkki kaaressa kohti pelaajan ennakoitua paikkaa.
func _throw(i: int) -> void:
	var from: Vector3 = _grans[i].global_position + Vector3(0, 0.75, 0.3)
	var v: Vector3 = target.get("velocity") if target.get("velocity") != null else Vector3.ZERO
	var to := target.global_position + Vector3(v.x, 0, v.z) * FLIGHT + Vector3(randf_range(-1.3, 1.3), 0, randf_range(-1.3, 1.3))
	to.y = T.h(to.x, to.z) + 0.05
	var c := Node3D.new()
	var col: Color = [Color(0.95, 0.45, 0.05), Color(0.85, 0.1, 0.1), Color(0.95, 0.8, 0.1)].pick_random()
	B.mesh(c, B.boxm(Vector3(0.06, 0.04, 0.09)), Vector3.ZERO, col)
	get_tree().current_scene.add_child(c)
	c.global_position = from
	_flying.append({"node": c, "from": from, "to": to, "t": 0.0})
	Sfx.play_at(from, "whoosh", -10.0, 1.8)
	thrown.emit()


func _update_candies(delta: float) -> void:
	for f in _flying.duplicate():
		f.t += delta / FLIGHT
		var u: float = minf(f.t, 1.0)
		var p: Vector3 = f.from.lerp(f.to, u)
		p.y += sin(u * PI) * 2.2
		f.node.global_position = p
		f.node.rotation += Vector3(9.0, 7.0, 0.0) * delta
		if u >= 1.0:
			_flying.erase(f)
			_ground.append({"node": f.node, "age": 0.0})
			if target != null and _flat(target.global_position, f.to) < HIT_DIST:
				var dir: Vector3 = (f.to - f.from)
				dir.y = 0.0
				Sfx.play_at(f.to, "punch", -6.0, 1.6)
				hit.emit(dir.normalized())
	for g in _ground.duplicate():
		g.age += delta
		var node: Node3D = g.node
		if g.age > CANDY_LIFE:
			node.queue_free()
			_ground.erase(g)
		elif target != null and not target.has_method("set_rider_visible") and g.age > 0.5 \
				and _flat(target.global_position, node.global_position) < PICK_DIST:
			node.queue_free()
			_ground.erase(g)
			Sfx.nappi("poiminta")
			candy_picked.emit()


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _exit_tree() -> void:
	for f in _flying:
		f.node.queue_free()
	for g in _ground:
		g.node.queue_free()
