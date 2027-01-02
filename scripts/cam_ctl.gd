extends Node
## Kameranohjaus ulkona, autoload "CamCtl": V vaihtaa kolmannen persoonan ja FPS:n välillä,
## hiiri kiertää kameraa ilman klikkausta: hiiri lukitaan aina kun peli pyörii ja ikkuna on aktiivinen
## (valikko ja kartta pysäyttävät pelin ja vapauttavat kursorin). Asetus "mouse_look" pois: hiiri jää vapaaksi
## ja kamera pysyy pelaajan takana, paitsi minipeleissä, joissa hiirellä tähdätään (need_mouse).
## Kävely (asetus "walk_mode") ja ajo toimivat kuten GTA V:ssä ja Red Dead Redemption 2:ssa (docs/ohjaus.md):
##   0 kameran suuntaan: W vie sinne, minne kamera katsoo, hahmo kääntyy itse ja paikallaan kamera kiertää hahmoa.
##     FPS-näkymässä hiiri kääntää hahmoa ja A/D astuu sivulle.
##   1 hahmon suuntaan (vanha tapa): A/D kääntää hahmoa, hiiri vain kameraa.
##   2 hiiri kääntää hahmoa aina (FPS-tyyli).
## Ajossa A/D ohjaa ja hiiri kiertää vain kameraa. Asetus "mouse_drive" tai näppäin "steer_hold" (pohjassa): ajoneuvo
## ohjautuu sinne, minne kamera katsoo. C (look_behind) pohjassa katsoo taakse.
## Kamera palaa itsestään taakse, kun hiirtä ei liikuteta ja liikutaan (kävellen ja ajossa omat asetukset).
## FPS:ssä pelaajan oma vartalo piilotetaan kerroksella 2.

const B := preload("res://scripts/build.gd")
const SENS := 0.0032
const HIDE_LAYER := 2  # pelaajan oma vartalo (bitti 2)
const RECENTER_AFTER := 1.8
## Hiiren liikkeen yksikkö: näytön pikseleitä, jotta herkkyys on sama kaikilla ikkunan ko'oilla (V-1010). Kerroin pitää
## 1080p-ruudun tuntuman samana kuin ennen (relative jaettiin ikkunan venytyksellä 1,5).
const HIIRI := 2.0 / 3.0
const KAVELY_PALUU := 0.9  # rad/s: kamera kaartaa kävelijän taakse enintään näin nopeasti

var fps := false
var yaw := 0.0  # poikkeama suunnasta, jonne pelaaja katsoo
## Lepokulma, johon yaw palaa (0 = pelaajan takana). Kutsuja asettaa sen ennen jokaista update_camera-kutsua
## (on_foot.gd: istuessa kannolla viistosti edestä, V-336); kutsu nollaa sen, joten ajoneuvot saavat aina 0.
var rest_yaw := 0.0
## Ajoneuvo asettaa ennen jokaista update_camera-kutsua (kuten rest_yaw): kameran paluulla on ajossa oma asetus, ja se
## toimii myös FPS-näkymässä.
var ajossa := false
var _ajo_ms := -9999
var _vapaa_katse := false  # hiiriohjauksessa näppäin "steer_hold" pohjassa: kamera vapaa, keula ei seuraa
var _taakse := false  # C pohjassa edellisellä ruudulla
var _juoksu := false  # juoksu päällä (asetus run_toggle)
## Pienin etäisyys, jolla ajoneuvo vielä näkyy (kaisua_ajoneuvo.gd: traktorin runko on iso). Kun seinä tuo kameran tätä
## lähemmäs, kamera kiertää lähimpään vapaaseen suuntaan (V-750: ladossa kuva oli ohjaamon sisältä). Nollataan joka kutsulla.
var min_dist := 0.0
var _vaisto := 0.0
var _vaisto_kohde := 0.0
const NOSTOT: Array[float] = [0.25, 0.45, 0.65, 0.85]  # rad: kuinka paljon ylempää kamera katsoo, kun rinne on takana
var _nosto := 0.0
var pitch := -0.12
var _idle := 99.0
var need_mouse := false  # minipeli tähtää hiirellä asetuksesta riippumatta
var free_mouse := false  # minipeli käyttää näkyvää kursoria (esim. PA-johtojen kytkentä)
## Minipeli lukee näppäimistöä tekstinä (atk_game.gd): pelin pikanäppäimet (reppu, kartta, opas, T, H, P, kello) eivät
## saa laueta kirjaimista. Jokainen Inputia suoraan lukeva pikanäppäin tarkistaa tämän.
var typing := false
var indoors := false  # sisätilassa (main.gd): ohjaus asetuksesta "mouse_steer_indoor"
var hiiri_ohi := false  # testi mittaa kameran kulmia: koneen oikean hiiren liike ei saa kääntää kameraa (V-780)
var pyora := false  # valintapyörä auki (valintapyora.gd): hiiri lukitaan myös sisätiloissa
var loading := false  # latausruutu näkyy: hiiri vapaana (main.gd _loading_show / _loading_hide)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _looking() and not hiiri_ohi:
		touch_look(liike(event))
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("camera"):
			fps = not fps
			yaw = 0.0
			pitch = 0.0 if fps else -0.12


## Lukitun hiiren liike: näytön pikselit eikä ikkunan venytyksellä jaettu relative (V-1010). Macin Retina-näytöllä liike
## tulee kaksinkertaisena. Testien omissa tapahtumissa on vain relative.
static func liike(ev: InputEventMouseMotion) -> Vector2:
	if ev.screen_relative == Vector2.ZERO:
		return ev.relative
	var k := HIIRI
	if OS.get_name() == "macOS":
		k /= maxf(1.0, DisplayServer.screen_get_max_scale())
	return ev.screen_relative * k


## Kamera kääntyy liikkeen rel verran: hiiri tai kosketusveto (Touch-autoload).
func touch_look(rel: Vector2) -> void:
	var sens: float = SENS * Settings.get_v("mouse_sens_fps" if fps else "mouse_sens")
	var inv := -1.0 if Settings.get_v("invert_y") else 1.0
	yaw -= rel.x * sens
	pitch = clampf(pitch - rel.y * sens * inv, -1.2 if fps else -0.9, 1.1 if fps else 0.45)
	_idle = 0.0


func _process(delta: float) -> void:
	_idle += delta
	if Touch.active:
		return  # kosketusnäytöllä hiirtä ei lukita (napautukset toimivat hiiren klikkauksina valikoissa)
	if not get_tree().paused and DisplayServer.window_is_focused():
		var want := Input.MOUSE_MODE_CAPTURED if need_mouse or pyora or _looking() else Input.MOUSE_MODE_VISIBLE
		if free_mouse or loading:
			want = Input.MOUSE_MODE_VISIBLE
		if Input.mouse_mode != want:
			Input.mouse_mode = want


func _looking() -> bool:
	if indoors:
		return Settings.get_v("mouse_steer_indoor")  # sisällä kamera on kiinteä: hiiri lukitaan vain ohjaukseen
	return Settings.get_v("mouse_look") or int(Settings.get_v("walk_mode")) == 2 or Settings.get_v("mouse_drive")


## Toimivatko hiiren napit toimintoina (Settings._input)? Sama ehto kuin siellä, mutta tilasta ja asetuksista eikä hiiren
## hetkellisestä lukosta: ohjerivi kertoo hiiren napin tämän mukaan (Settings.hiiri_napille).
func napit_pelissa() -> bool:
	return not Touch.active and not need_mouse and not free_mouse and (indoors or pyora or _looking())


func _hiiri_pelissa() -> bool:
	return not Touch.active and not need_mouse and not free_mouse and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


## Tosi, kun hiiri kääntää kävelijää suoraan: FPS-tyyli aina, kameran suuntaan kuljettaessa FPS-näkymässä.
func steering() -> bool:
	if not _hiiri_pelissa():
		return false
	if indoors:
		return Settings.get_v("mouse_steer_indoor")
	var tapa := int(Settings.get_v("walk_mode"))
	return tapa == 2 or (tapa == 0 and fps and Settings.get_v("mouse_look"))


## Tosi, kun kävelijä kulkee kameran suuntaan ja kääntyy itse. Ilman hiiren kameraa (asetus mouse_look pois) kamera pysyy
## selän takana, joten silloin A/D kääntää hahmoa kuten ennen.
func kameran_suuntaan() -> bool:
	return int(Settings.get_v("walk_mode")) == 0 and (Settings.get_v("mouse_look") or Touch.active)


## Juostaanko: asetuksen mukaan Shift pohjassa tai yksi painallus päälle ja toinen pois (pysähtyminen lopettaa).
func juoksee(liikkuu: bool) -> bool:
	if not Settings.get_v("run_toggle"):
		_juoksu = false
		return Input.is_action_pressed("sprint")
	if Input.is_action_just_pressed("sprint"):
		_juoksu = not _juoksu
	if not liikkuu:
		_juoksu = false
	return _juoksu


## Tosi, kun hiiri ohjaa ajoneuvoa: asetus päällä, tai asetuksen ollessa pois näppäin pohjassa (GTA V:n tapaan näppäin
## vaihtaa aina toiseen tapaan).
func ajo_hiirella() -> bool:
	if not _hiiri_pelissa():
		return false
	var pohjassa := Input.is_action_pressed("steer_hold")
	if not Settings.get_v("mouse_drive"):
		return pohjassa
	if pohjassa:
		_vapaa_katse = true
	elif _vapaa_katse and absf(yaw) < 0.06:
		_vapaa_katse = false  # kamera palasi keulan suuntaan: ohjaus takaisin hiirelle
	return not _vapaa_katse


## Näppäimen kääntö pehmeästi (GTA V:n ja rallin tapaan): täysi kääntö 0,4 sekunnissa, paluu keskelle nopeammin ja
## vastaohjaus nopeimmin. Lyhyt painallus kääntää siis vain vähän (V-1009).
static func pehmea(nyt: float, haluttu: float, delta: float) -> float:
	var v := 2.5
	if nyt * haluttu < 0.0:
		v = 6.0
	elif absf(haluttu) < absf(nyt):
		v = 4.5
	return move_toward(nyt, haluttu, v * delta)


## Ajoneuvon ohjauskäsky kohti kameran suuntaa (-1..1); kertoimena on jo vauhdin suunta, joten peruuttaessakin
## keula kääntyy kameran suuntaan.
func vehicle_steer(speed: float) -> float:
	if not ajo_hiirella():
		return 0.0
	return clampf(yaw * 2.5, -1.0, 1.0) * (-1.0 if speed < 0.0 else 1.0)


## Ajoneuvo kääntyi d radiaania: hiiriohjauksessa kamera pysyy maailmassa paikallaan, jotta keula ehtii perään.
func turned(d: float) -> void:
	if ajo_hiirella():
		yaw = wrapf(yaw - d, -PI, PI)


## Kamera palaa lepokulmaan rest, kun hiirtä ei ole liikutettu hetkeen ja liikutaan.
func _palaa(rest: float, liikkuu: bool, ajo: bool, delta: float) -> void:
	if ajo and _vapaa_katse and not Input.is_action_pressed("steer_hold"):
		yaw = lerp_angle(yaw, 0.0, 1.0 - exp(-8.0 * delta))  # vapaa katse päättyi: heti takaisin keulan suuntaan
		return
	if not liikkuu and not ajo and kameran_suuntaan():
		_idle = 0.0  # seistessä katseltu suunta pysyy myös lähdettäessä: paluu alkaa vasta kävellessä
	if not liikkuu or _idle <= RECENTER_AFTER:
		return
	var loiva := 1.0 - exp(-2.0 * delta)
	if ajo:
		if ajo_hiirella() or not Settings.get_v("auto_recenter"):
			return
		yaw = lerp_angle(yaw, rest, loiva)
	else:
		if fps or steering() or not Settings.get_v("auto_recenter_walk"):
			return
		if kameran_suuntaan():
			# Nopeimmin sivulle käveltäessä; kohti kameraa (yli 150°) kamera ei käänny ollenkaan.
			var e := wrapf(yaw - rest, -PI, PI)
			yaw -= sin(e) * clampf((deg_to_rad(150.0) - absf(e)) / deg_to_rad(30.0), 0.0, 1.0) * KAVELY_PALUU * delta
		else:
			yaw = lerp_angle(yaw, rest, loiva)
	pitch = lerpf(pitch, 0.0 if fps else -0.12, loiva)


## Ajoneuvon oman ohjaamokameran katse (ralli_game.gd): (kierto, nosto) radiaaneina, C katsoo taakse.
func ajokatse(liikkuu: bool, delta: float) -> Vector2:
	_ajo_ms = Time.get_ticks_msec()
	_palaa(0.0, liikkuu, true, delta)
	return Vector2(yaw + (PI if Input.is_action_pressed("look_behind") else 0.0), pitch)


## Ajetaanko juuri nyt (ajoneuvon kamera päivittyi äsken)? Peliohjaimen liipaisimet ovat silloin kaasu ja jarru (syote.gd).
func ajaa() -> bool:
	return Time.get_ticks_msec() - _ajo_ms < 250


## Oman kameran ajoneuvo alkaa tai loppuu: katse suoraan eteen.
func nollaa(ohjaamo := false) -> void:
	fps = ohjaamo
	yaw = 0.0
	pitch = 0.0 if ohjaamo else -0.12
	_idle = 99.0


## Valmiin oman kameran kierto hiirellä (muskelivene.gd, ralli_game.gd): C katsoo taakse, ja paluu toimii kuten muissa
## ajoneuvoissa. kohde = kiertopiste maailmassa, alin = kameran pienin korkeus (veden tai maan pinta).
func kierra(cam: Camera3D, kohde: Vector3, liikkuu: bool, delta: float, alin := -INF) -> void:
	var y := ajokatse(liikkuu, delta).x
	var ylos := -0.12 - pitch
	if absf(y) < 0.002 and absf(ylos) < 0.002:
		return
	var t := cam.global_transform
	var k := Basis(Vector3.UP, y)
	var sivu := k * t.basis.x
	k = Basis(Vector3(sivu.x, 0, sivu.z).normalized(), -ylos) * k
	cam.global_transform = Transform3D(k * t.basis, kohde + k * (t.origin - kohde))
	if cam.global_position.y < alin:
		cam.global_position.y = alin
		cam.look_at(kohde, Vector3.UP)


## Piilottaa solmun meshit FPS-kameralta (asettaa ne kerrokselle 2).
func mark_own_body(node: Node) -> void:
	for mi in node.find_children("*", "VisualInstance3D", true, false):
		(mi as VisualInstance3D).layers = 1 << (HIDE_LAYER - 1)
	if node is VisualInstance3D:
		node.layers = 1 << (HIDE_LAYER - 1)


## Kameran paikka: haluttu paikka tai lähempänä, jos matkalla on seinä, puu tai katto. Katokset, lipat ja räystäät ovat
## törmäyksettömiä, joten ne merkitään kameralle erikseen (build.gd kamerakatto): muuten kamera nousee niiden päälle, eikä
## pelaajaa näy (V-741).
func paikka(maailma: World3D, kohde: Vector3, want: Vector3, pois: Array[RID]) -> Vector3:
	var tila := maailma.direct_space_state
	var q := PhysicsRayQueryParameters3D.create(kohde, want)
	q.exclude = pois
	var hit := tila.intersect_ray(q)
	if not hit.is_empty():
		want = hit.position + (kohde - want).normalized() * 0.3
	q = PhysicsRayQueryParameters3D.create(kohde, want, B.KAMERAKATTO)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	hit = tila.intersect_ray(q)
	if not hit.is_empty():
		want = hit.position + (kohde - want).normalized() * 0.25
	return want


## Kulma, jonka verran kamera kiertää, jotta se mahtuu md:n päähän: 0, kun takana on tilaa (paluu vasta 1,3-kertaisella
## välillä, jottei kulma vuorottele), muuten pienin kierto, jossa on tilaa, tai pisin näkymä.
func _vaistokulma(vapaa: Callable, kohde: Vector3, md: float) -> float:
	if (vapaa.call(0.0) as Vector3).distance_to(kohde) >= md * (1.0 if _vaisto_kohde == 0.0 else 1.3):
		return 0.0
	if _vaisto_kohde != 0.0 and (vapaa.call(_vaisto_kohde) as Vector3).distance_to(kohde) >= md:
		return _vaisto_kohde
	var paras := 0.0
	var pisin := 0.0
	for k in 6:
		for s: float in [1.0, -1.0]:
			var a := deg_to_rad(30.0 * (k + 1)) * s
			var d: float = (vapaa.call(a) as Vector3).distance_to(kohde)
			if d >= md * 1.3:
				return a
			if d > pisin:
				pisin = d
				paras = a
	return paras


## Päivittää kameran. target = pelaajan juuri, eye = silmien paikka maailmassa, dist/height = 3. persoonan etäisyys.
func update_camera(cam: Camera3D, target: Node3D, eye: Vector3, dist: float, height: float, moving: bool,
		delta: float, snap := false, shake := Vector3.ZERO) -> void:
	var heading := target.global_rotation.y
	var rest := rest_yaw
	rest_yaw = 0.0
	var ajo := ajossa
	ajossa = false
	if ajo and cam.current:
		_ajo_ms = Time.get_ticks_msec()
	var taakse := Input.is_action_pressed("look_behind")
	# Parkkiin jätetty kävelijä tai ajoneuvo päivittää kameraansa taustalla: vain käytössä oleva kamera muuttaa katsetta.
	if taakse != _taakse and cam.current:
		_taakse = taakse
		snap = true
	cam.fov = Settings.get_v("fov")
	cam.far = Settings.view_far()
	if not _looking() and not Touch.active:
		yaw = lerp_angle(yaw, rest, 1.0 - exp(-4.0 * delta))
		pitch = lerpf(pitch, 0.0 if fps else -0.12, 1.0 - exp(-4.0 * delta))
	elif cam.current:
		_palaa(rest, moving, ajo, delta)
	var katse := yaw + (PI if taakse else 0.0)
	var full_mask := 0xFFFFF
	if fps:
		cam.cull_mask = full_mask & ~(1 << (HIDE_LAYER - 1))
		var basis := Basis(Vector3.UP, heading + katse) * Basis(Vector3.RIGHT, pitch)
		var fwd := -(Basis(Vector3.UP, heading)).z
		cam.global_transform = Transform3D(basis, eye + fwd * 0.12 + shake * 0.3)
		cam.near = 0.05
		return
	cam.cull_mask = full_mask
	cam.near = 0.1
	var look_at_pt := target.global_position + Vector3.UP * (height * 0.5)
	var pois: Array[RID] = []
	if target is CollisionObject3D:
		pois.append(target.get_rid())
	var vapaa := func(lisa: float, ylos := 0.0) -> Vector3:
		var orbit := Basis(Vector3.UP, heading + katse + lisa) * Basis(Vector3.RIGHT, maxf(pitch - ylos, -1.35))
		return paikka(target.get_world_3d(), look_at_pt, look_at_pt + orbit * Vector3(0, height * 0.35, dist), pois)
	var md := min_dist
	min_dist = 0.0
	if md > 0.0:
		_vaisto_kohde = _vaistokulma(vapaa, look_at_pt, md)
		_vaisto = _vaisto_kohde if snap else lerp_angle(_vaisto, _vaisto_kohde, 1.0 - exp(-3.0 * delta))
	else:
		_vaisto = 0.0
		_vaisto_kohde = 0.0
	# Rinne, penger tai aita takana: kamera nousee ylemmäs ennen kuin se tulee lähelle (V-750: sataman rannassa se jäi
	# parkkipaikan penkereen alle). Jos nousukaan ei auta (seinä, katto), jää entinen lähempi paikka.
	var vali := Vector2(dist, height * 0.35).length()
	var nosto := 0.0
	if (vapaa.call(_vaisto) as Vector3).distance_to(look_at_pt) < vali * 0.75:
		for n: float in NOSTOT:
			if (vapaa.call(_vaisto, n) as Vector3).distance_to(look_at_pt) > vali * 0.9:
				nosto = n + 0.12  # vähän yli, jottei penkereen harja peitä pelaajaa
				break
	_nosto = nosto if snap else move_toward(_nosto, nosto, delta * 1.6)
	var want: Vector3 = vapaa.call(_vaisto, _nosto)
	if snap:
		cam.global_position = want
	else:
		cam.global_position = cam.global_position.lerp(want, 1.0 - exp(-8.0 * delta))
	cam.look_at(look_at_pt + shake, Vector3.UP)
