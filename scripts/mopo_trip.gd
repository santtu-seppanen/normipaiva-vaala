extends Node3D
## Mopomatka Paapelista Vaalan Siitariin ja takaisin (main.gd:n lapsi, paikka = KEHYS[alue]). Rakentaa Vaalan
## maailman (vaala.gd) kerran ja ajaa mopoa (mopo.gd) sen tiellä. HUD: nopeus, tien nimi ja todellinen matka
## kohteeseen (tiivistetyllä välillä matkamittari juoksee K-kertaisesti). Kompassi näyttää kohteen suunnan.
## Signaalit: arrived (Siitarin ovella, mopo parkissa) ja finished("home"), kun mopo on ajettu takaisin Paapeliin.
## Moposta voi nousta jalan (main.gd, F kuten pyörällä): on_foot = kävelijä, jolloin ovet ja automaatti toimivat
## kävelijän kohdalta, mopo seisoo parkissa ja autot väistävät (ja töytäisevät) kävelijää.

const Vaala := preload("res://scripts/vaala.gd")
const B := preload("res://scripts/build.gd")
const Kokeilu := preload("res://scripts/kokeilu.gd")
const Mopo := preload("res://scripts/mopo.gd")
const Taustarakennus := preload("res://scripts/taustarakennus.gd")
const TrafficCar := preload("res://scripts/traffic_car.gd")
const CARS := 6

const ARRIVE_R := 7.0
const Mokki := preload("res://scripts/mokki.gd")

signal arrived
signal finished(result: String)
signal killed  # auto ajoi mopon päälle
signal train_hit  # juna ajoi mopon tai kävelijän päälle
signal atm     # pankkiautomaatilla E
signal door(id: String)  # keskustan ovella E (vaala.gd doors: kmarket, zabuki, gasthaus)
signal lava    # Oulujärven lavan ovella E (lavatanssit)

const LAVA_TICKET := 12.0
signal reach_blocked  # pelaaja yritti reitin vyöhykkeen (VAALA_RAJA_M) ulkopuolelle: näytetään ilmoitus (enintään 8 s välein)
signal mopo_vedesta  # järveen valunut mopo nostettiin takaisin rantaan (V-690)
signal crashed(reason: String)  # kännissä kumoon: "ditch" tai "wall"; mopo nostetaan tielle

## Kaksi karttaa (docs/kehitys.md "Kaksi karttaa: Neittävä ja Vaala"): kaksi vaala.gd-instanssia samassa kehyksessä,
## näkyvissä ja prosessoitavana vain aktiivinen (world). neittava = mökki, oikea Neittävä rajalle B asti; vaala = Vaala.
## Mopolla rajan yli (suunnattu ylitys) -> signaali raja(suunta), main.gd ajaa välianimaation ja kutsuu siirra().
## Hyppy (teleport: juna, kyyti, testit) toisen kartan alueelle vaihtaa kartan hiljaa (sync_world).
var _vaala: Node3D    # Vaalan kartta raakana (data on ladattu, rakennus voi puuttua)
var _vaala_valmis := false  # Vaalan kartta rakennettu kokonaan
var _vaala_rakentuu := false  # asynkroninen rakennus (vaala_rakenna) käynnissä
signal vaala_valmis_signaali
## Vaalan kartta (Vaalan kohteet: lava, keskusta, asema, satama, Uitto). Vaala rakennetaan vasta, kun sitä tarvitaan (V-08):
## rajan välianimaation aikana (vaala_rakenna) tai, jos jokin muu reitti (testi, juna, tallennus) koskee siihen, tämän
## luvun yhteydessä kerralla. Pelkkä data (road, risteys, yksi) luetaan raaka-solmusta _vaala ilman rakennusta.
## Ei ole script-muuttuja (build.gd merge_static käy kaikkien solmujen skriptimuuttujat läpi eikä saa käynnistää rakennusta).
func _get(property: StringName) -> Variant:
	if property == &"vaala":
		return vaala_solmu()
	return null


## Vaalan kartta rakennettuna (rakentaa kerralla, jos ei vielä ole).
func vaala_solmu() -> Node3D:
	if Kokeilu.paalla():
		return _vaala  # kokeiluversiossa Vaalan puita ei ole paketissa: vain kartan data, ei koskaan rakennusta (#526)
	if _vaala != null and not _vaala_valmis:
		if _vaala_rakentuu:
			_vaala.tausta_loppuun()  # taustarakennus kesken: loput vaiheet heti
		if _vaala.tausta_valmis:
			vaala_viimeistele()  # taustarakennus valmis mutta liittämättä: liitetään nyt
		elif not _vaala_rakentuu:
			_rakenna_vaala_nyt()
	return _vaala


var neittava: Node3D  # Neittävän kartta (mökki, järviseutu, Neittäväntie)
## Karttojen kehyksen paikka maailmassa: aktiivinen kartta on lähellä origoa (#432). Paapeli ja Vaala ovat samassa kehyksessä 9,6 km
## toisistaan, ja 32-bittinen sijainti (ohuet kerrokset, auringon varjojen reunat) on tarkka vasta noin kilometrin päässä origosta.
## Siksi koko kehys siirtyy, kun kartta vaihtuu (set_world): paikat kartan kehyksessä (to_local) eivät muutu, maailman koordinaatit
## (global_position) muuttuvat. Maailman paikkaa ei saa säilyttää kartan vaihdon yli: talleta to_local ja laske to_global käytettäessä.
## Paikat on valittu niin, että näkyvä kartta on vähintään 900 m päässä huoneista ja lavasteista (tools/testit/karttojen_paikat.gd).
const KEHYS := {"neittava": Vector3(0, 0, -1080), "vaala": Vector3(-7850, 0, 3960)}
const KARTTA_ALUE := Rect2(-2100, -7600, 11900, 9100)  # Neittävän ja Vaalan maastot kehyksessä (x, z)
const KARTTA_ALIN_Y := 60.0  # kartat ovat 118–190 m korkeudella, huoneet ja lavasteet noin 0 m
signal kehys_siirtyi(siirto: Vector3)  # kehys siirtyi: main.gd siirtää muut kartalla olevat solmut ja muistetut paikat
var world: Node3D     # aktiivinen kartta (pelaajan kyselyt: maasto, tiet, ovet)
var alue := "neittava"
signal raja(suunta: String)  # mopo ylitti rajan: suunta = kartta, johon mennään ("vaala" tai "neittava")
signal raja_esto  # jalan tai autolla rajalle: takaisin (mopomatka vain mopolla); myös raja_kielto
## main.gd: syy, miksi mopolla ei nyt saa ylittää rajaa (esim. Helena kyydissä), tai "" = saa.
var raja_kielto := Callable()
signal maailma_vaihtui(alue: String)
const RAJA_JAAHDYTYS := 5.0
const SAAPUMINEN_VAALA_M := 70.0  # Vaalaan saavutaan päätielle näin monta metriä ennen lavan risteystä
## Paluuviivan puolipituus: vain Vuolijoentien kohdalla. Pidempi viiva (260 m) leikkasi lavan metsän ja Rimpitien talot:
## jalan näkymätön seinä, mopolla matka Neittävälle keskeltä metsää (V-695). Viivan kiertänyt pysähtyy tiellä: _paluu_takana.
const PALUU_HALF := 25.0
const PALUU_VAALA_M := 110.0      # paluun laukaisuviiva lavan risteyksen länsipuolella
const SAAPUMINEN_NEITTAVA := Vector2(-48.0, -430.0)  # Neittäväntie 30 m rajan B länsipuolella (Keisarintien risteyksen itäpuolella)
var _raja_t := 0.0
var _raja_prev := Vector3.INF
var _raja_kesken := false
var _sync_prev := Vector3.INF
var _vaala_saaret: Array = []  # Vaalan kohteet, jotka ovat oikean alueen suorakulmion sisällä (urheilutalo): [keskipiste, säde]
var mopo: CharacterBody3D
var target := "siitari"  # "siitari" tai "paapeli"
var hint := ""
var status := ""
var active := false
var _sample := 0
var _haku_paikka := Vector2(INF, INF)  # missä tien piste haettiin viimeksi koko tieltä (_lahin_piste)
var _sivussa := 0.0  # matka pääteeltä sivukadulle tai asemalle (m), tien reunan yli menevä osa (V-631)
var _cars: Array = []
var _line: Array = []
var _down := 0.0  # kaatumisen jälkeen maassa (s)
## Viimeisimmät ajopaikat [paikka, suunta] ajettavalla alueella (SAFE_EVERY s välein): kaatuneena kaukana päätiestä
## (asema, järviseudun tiet) mopo nostetaan näistä taaemmas, ei päätien lähimpään näytteeseen (haku ei ulotu sinne).
const SAFE_EVERY := 0.3
const SAFE_KEEP := 12
const RANNASTA_M := 5.0   # vedestä nostettu mopo vähintään näin kauas
const RANTAJUMI_S := 1.2  # kaasu tai pakki päällä näin kauan rantavedessä paikallaan = jumissa
var _rantajumi := 0.0
const ROAD_GETUP_R := 15.0  # päätie näin lähellä: noustaan päätielle ajosuuntaan
var _safe: Array = []
var _safe_t := 0.0
var on_foot: CharacterBody3D = null  # jalan (main.gd:n kävelijä), mopo parkissa; null = mopon selässä
## Mökin pihasta on ajettu pois: pihaan palatessa matka päättyy, vaikka kohteena olisi yhä Siitari.
var _left_yard := false
const REACH_MSG_GAP := 8.0
var _reach_msg_t := 0.0


func _init() -> void:
	position = KEHYS[alue]


func _ready() -> void:
	neittava = Vaala.new("neittava")
	add_child(neittava)
	_vaala = Vaala.new("vaala")
	add_child(_vaala)
	world = neittava
	_apply_world()


func ensure_built() -> void:
	neittava.ensure_built()
	_prewarm()


## Vaala rakennetaan kerralla (blokkaa), jos jokin muu kuin rajan välianimaatio tarvitsee sitä (testit, juna, taksi,
## tallennus): vaala-luku kutsuu tätä. Pelin tavallinen reitti on vaala_rakenna rajan välianimaation aikana.
func _rakenna_vaala_nyt() -> void:
	if B.diag():
		print("MOPOTRIP Vaala rakennetaan kerralla (ei välianimaatiossa)")
		print_stack()
	_vaala.ensure_built()
	_vaala_valmistui()


## Vaala vaiheittain (korutiini): step_cb(teksti, osuus) odottaa ruudunpäivityksen ennen jokaista vaihetta. Kutsutaan
## rajan välianimaation alussa, jolloin Vaalan rakennus ei viivytä käynnistystä (V-08). Valmistuessa vaala_valmis_signaali.
## tausta: vaiheet taustasäikeessä (taustarakennus.gd), välianimaatio pyörii sujuvasti. Vaala on rakennuksen ajan
## irti puusta; vaala_solmu() palauttaa sen silti (rakentuu), joten kysyjän pitää odottaa vaala_valmis().
func vaala_rakenna(step_cb: Callable, tausta := false) -> void:
	if _vaala_valmis or _vaala_rakentuu:
		return
	_vaala_rakentuu = true
	# Taustalla: liitos odottaa vaala_viimeistele-kutsua (välianimaation done mustassa ruudussa) tai vaala_solmu-kyselyä.
	await _vaala.build_stepwise(step_cb, 0.0, 1.0, tausta, _odota_liitosta)
	if not _vaala.is_inside_tree():
		return  # peli suljettiin kesken taustarakennuksen
	_vaala_rakentuu = false
	_vaala_valmistui()


func _odota_liitosta() -> void:
	while not _vaala.is_inside_tree():
		await get_tree().process_frame


## Taustaosa valmis (välianimaatio saa päättyä), liitos vaala_viimeistele-kutsussa.
func vaala_tausta_valmis() -> bool:
	return _vaala_valmis or (_vaala != null and _vaala.tausta_valmis)


## Taustarakennuksen liitos pääsäikeessä (jumittaa ~1 s: kutsu mustassa ruudussa). Ei tee mitään, jos ei tarvita.
func vaala_viimeistele() -> void:
	if _vaala_valmis or _vaala == null or not _vaala.tausta_valmis:
		return
	_vaala.viimeistele()
	_vaala_rakentuu = false
	_vaala_valmistui()


func vaala_rakentuu() -> bool:
	return _vaala_rakentuu


func vaala_valmis() -> bool:
	return _vaala_valmis


func _vaala_valmistui() -> void:
	if _vaala_valmis:
		return
	_vaala_valmis = true
	if _vaala_saaret.is_empty():
		for d: Dictionary in _vaala.doors:
			if Mokki.real_sd(Vector2(d.pos.x, d.pos.z)) < 0.0:
				_vaala_saaret.append([Vector2(d.pos.x, d.pos.z), 120.0])
		_vaala_saaret.append([Vector2(1e6, 1e6), 0.0])
	vaala_valmis_signaali.emit()


## Kartta pisteelle (tämän solmun kehys): Neittävä oikealla alueella (Mokki.real_sd), muuten Vaala; Vaalan kohteet
## oikean alueen suorakulmion sisällä (urheilutalo) kuuluvat Vaalaan. vara: Neittävä ulottuu näin monta metriä oikean
## alueen reunan yli (parkkimopo, _mopo_kartalle).
func world_at(p: Vector3, vara := 0.0) -> String:
	var q := Vector2(p.x, p.z)
	for sr: Array in _vaala_saaret:
		if q.distance_to(sr[0]) < float(sr[1]):
			return "vaala"
	return "neittava" if Mokki.real_sd(q) < vara else "vaala"


func world_node(nimi: String) -> Node3D:
	return vaala_solmu() if nimi == "vaala" else neittava


## Aktiivinen kartta näkyviin ja prosessiin, toinen piiloon ja pois prosessista (törmäykset poistuvat, disable_mode REMOVE).
func _apply_world() -> void:
	for w: Node3D in [neittava, _vaala]:
		var on := w == world
		w.visible = on
		w.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func set_world(nimi: String) -> void:
	if nimi == "vaala" and Kokeilu.paalla():
		return
	var w := world_node(nimi)
	if w == world:
		return
	world.visible = false  # vanhan kartan törmäykset pois ennen siirtoa, uuden takaisin vasta sen jälkeen
	world.process_mode = Node.PROCESS_MODE_DISABLED
	world = w
	alue = nimi
	_siirra_kehys(KEHYS[nimi])
	_apply_world()
	_mopo_kartalle()
	if mopo != null:
		mopo.vaala = world
	_line.clear()
	_safe.clear()
	_sync_prev = Vector3.INF  # edellisen kartan paikat eivät ole ylitys eivätkä hyppy uudessa kartassa
	_raja_prev = Vector3.INF
	if active:
		_spawn_cars()
	maailma_vaihtui.emit(alue)


## Koko kehys uuteen paikkaan: molemmat kartat, mopo ja autot siirtyvät tämän solmun mukana, muut kehys_siirtyi-signaalilla.
func _siirra_kehys(paikka: Vector3) -> void:
	var siirto := paikka - position
	if siirto.is_zero_approx():
		return
	position = paikka
	reset_physics_interpolation()
	kehys_siirtyi.emit(siirto)


## Onko maailman piste g kartalla, kun kehys on kohdassa kehys (oletus: nyt)? Huoneet ja lavasteet eivät ole.
func kartalla(g: Vector3, kehys := position) -> bool:
	return g.y > KARTTA_ALIN_Y and KARTTA_ALUE.has_point(Vector2(g.x - kehys.x, g.z - kehys.z))


## Maailman piste g, joka on otettu talteen, kun kehys oli kohdassa kehys (tallennus): sama kartan kohta nyt.
func nyt(g: Vector3, kehys: Vector3) -> Vector3:
	return g - kehys + position if kartalla(g, kehys) else g


## Pelaajan paikka (globaali) joka ruutu main.gd:stä: hyppy toisen kartan alueelle vaihtaa kartan hiljaa. Ajaen rajan yli
## mennään vain välianimaation kautta (_raja_check), joten pieni liike ei vaihda karttaa. Sisätilat (muut taskut) ohitetaan.
func sync_world(global_p: Vector3) -> void:
	var p := to_local(global_p)
	# Muut paikat (Kajaanin baari, retket) ovat kaukana: vain karttojen tarkkojen ruudukkojen sisällä (1:1-Vaala on x 6600-9000).
	var inside := false
	for w: Node3D in [neittava, _vaala]:
		if w != null and Rect2(w._x0, w._z0, w._nx * w._cell, w._nz * w._cell).grow(200.0).has_point(Vector2(p.x, p.z)):
			inside = true
	if not inside:
		_sync_prev = Vector3.INF
		return
	var jump := _sync_prev == Vector3.INF or p.distance_to(_sync_prev) > 30.0
	_sync_prev = p
	if jump and not _raja_kesken and world_at(p) != alue:
		set_world(world_at(p))
	_mopo_kartalle()


## V-03: parkkimopo kuuluu karttaan, jonka alueella se seisoo. Mopo on tämän solmun lapsi eikä kartan, joten kartan vaihto
## (_apply_world) ei piilota sitä: toisen kartan alueelle jäänyt mopo näkyisi tyhjän päällä ja putoaisi, koska sen kartan
## törmäykset ovat poissa. Jalan (on_foot) toisen kartan mopo piiloon ja pois prosessista; näkyviin samaan paikkaan, kun sen
## kartta on taas aktiivinen tai mopo on siirretty aktiiviselle kartalle (esim. junalla Vaalan asemalle). Näkyviin palautetaan
## vain tämän piilottama mopo (mopo_toisella); kotiin viety mopo (main.gd _mopo_home) ja matkan alku (start) nollaavat lipun.
const MOPO_KARTTA_VARA := 50.0  # jalan reach_clamp rajaa vain kävelijää: Neittävän parkkimopo voi jäädä hieman reunan yli
var mopo_toisella := false


func _mopo_kartalle() -> void:
	if mopo == null:
		return
	var oma := world_at(mopo.position, MOPO_KARTTA_VARA) == alue
	if mopo_toisella:
		if oma:
			mopo_toisella = false
			mopo.visible = true
			mopo.velocity = Vector3.ZERO
			mopo.process_mode = Node.PROCESS_MODE_INHERIT
	elif not oma and on_foot != null and mopo.visible:
		mopo_toisella = true
		mopo.visible = false
		mopo.velocity = Vector3.ZERO
		mopo.process_mode = Node.PROCESS_MODE_DISABLED


## Siirto toiseen karttaan välianimaation jälkeen: kartta vaihtuu ja mopo saapumispisteeseen nokka tien suuntaan.
func siirra(nimi: String, pos: Vector3, yaw: float) -> void:
	active = true  # matka jatkuu toisessa kartassa (myös jos jokin pysäytti sen välianimaation aikana)
	set_world(nimi)
	mopo.position = pos + Vector3(0, 0.6, 0)
	mopo.rotation.y = yaw
	mopo.velocity = Vector3.ZERO
	mopo.speed = 0.0
	mopo.fallen = false
	_sync_prev = pos
	_raja_prev = Vector3.INF
	_raja_t = RAJA_JAAHDYTYS
	_raja_kesken = false
	var ni: Array = world.nearest(pos)
	_sample = maxi(ni[0], 3)
	target = "siitari" if nimi == "vaala" else "paapeli"
	_left_yard = true
	mopo.controls_enabled = true
	mopo.set_engine(true)
	mopo.process_mode = Node.PROCESS_MODE_INHERIT
	if active:
		for car in _cars:
			car.process_mode = Node.PROCESS_MODE_INHERIT
			car.visible = true


## Lavan risteystä lähin päätien näyte ja näyte metres metriä ennen sitä (pelin metreinä tietä pitkin) Vaalan kartassa.
var _j_cache := {}


func _vaala_before_j(metres: float) -> int:
	if _j_cache.has(metres):
		return _j_cache[metres]
	var jv := 0
	var best := INF
	for i in _vaala.road.size():
		var d := Vector2(_vaala.road[i][0], _vaala.road[i][2]).distance_to(_vaala.risteys)
		if d < best:
			best = d
			jv = i
	var acc := 0.0
	var i := jv
	while i > 1 and acc < metres:
		acc += Vector2(_vaala.road[i][0] - _vaala.road[i - 1][0], _vaala.road[i][2] - _vaala.road[i - 1][2]).length()
		i -= 1
	_j_cache[metres] = i
	return i


## Saapumispaikka ja suunta [paikka, yaw] karttaan nimi (mopo_ride-välianimaation jälkeen).
func saapuminen(nimi: String) -> Array:
	if nimi == "vaala":
		var i := _vaala_before_j(SAAPUMINEN_VAALA_M)
		var dir: Vector3 = _vaala.road_pos(i + 1) - _vaala.road_pos(i)
		dir.y = 0.0
		dir = dir.normalized()
		var right := dir.cross(Vector3.UP)
		var at: Vector3 = _vaala.road_pos(i) + right * 1.6
		at.y = vaala_solmu().h(at.x, at.z)
		return [at, atan2(-dir.x, -dir.z)]
	var ni: Array = neittava.nearest(Vector3(SAAPUMINEN_NEITTAVA.x, 0, SAAPUMINEN_NEITTAVA.y))
	var k: int = clampi(ni[0], 1, neittava.road.size() - 2)
	var d2: Vector3 = neittava.road_pos(k - 1) - neittava.road_pos(k)  # länteen: kohti mökkiä (näytteet pienenevät)
	d2.y = 0.0
	d2 = d2.normalized()
	var at2: Vector3 = neittava.road_pos(k) + d2.cross(Vector3.UP) * 1.6
	at2.y = neittava.h(at2.x, at2.z)
	return [at2, atan2(-d2.x, -d2.z)]


## Rajaviiva aktiivisessa kartassa: [piste, ylityksen suunta ulos, puolipituus].
func _raja_line() -> Array:
	if alue == "neittava":
		return [Vaala.RAJA_B, Vaala.RAJA_B_DIR, Vaala.RAJA_B_HALF]  # Neittäväntien levyinen (Keisarintie 36 m etelämpänä)
	var i := _vaala_before_j(PALUU_VAALA_M)
	var p: Vector3 = _vaala.road_pos(i)
	var d: Vector3 = _vaala.road_pos(i - 1) - _vaala.road_pos(i + 1)
	return [Vector2(p.x, p.z), Vector2(d.x, d.z).normalized(), PALUU_HALF]


## Rajaviivan keskipiste aktiivisessa kartassa (kartat: paluun merkki).
func raja_point() -> Vector2:
	return _raja_line()[0]


func raja_dir() -> Vector2:
	return _raja_line()[1]


## Kaikki laukaisuviivat: pääviiva ja Neittävällä varaviiva itäkäytävän päässä (vaala.gd RAJA_B_KAYTAVA, vain käytävässä:
## pohjoisempi oikea alue on Neittävää), jos B:n taakse on tultu metsää pitkin päätiehen koskematta (päätielle: _b_takana).
func _raja_lines() -> Array:
	if alue == "neittava":
		return [_raja_line(), [Vaala.RAJA_B_KAYTAVA, Vaala.RAJA_B_DIR, 400.0, (Mokki.REAL_RECTS[3] as Rect2).grow(5.0)]]
	return [_raja_line()]


## Neittävän päätien matka rajalla B (pelin metrit mökiltä): HUD-etäisyydet ja välianimaation matka.
func raja_s() -> float:
	return neittava.real_s(neittava.nearest(Vector3(Vaala.RAJA_B.x, 0, Vaala.RAJA_B.y))[0])


## V-57: Neittäväntiellä B:n takana polun risteyksen itäpuolella (vaala.gd RAJA_B_POLKU): lähin päätien näyte siitä itään
## ja tie RAJA_B_TIE_M:n päässä. Mopolla tälle tielle tulo (tietä pitkin, polulta tai metsästä) on rajan ylitys.
var _b_polku_i := -1


func _b_takana(p: Vector3) -> bool:
	if _b_polku_i < 0:
		_b_polku_i = neittava.nearest(Vector3(Vaala.RAJA_B_POLKU.x, 0, Vaala.RAJA_B_POLKU.y))[0]
	var ni: Array = neittava.nearest(p)
	return _b_polku_i >= 0 and int(ni[0]) >= _b_polku_i and float(ni[1]) < Vaala.RAJA_B_TIE_M


## Vaalan kartassa Vuolijoentiellä paluuviivan takana (Neittävän suunnassa): tielle metsän kautta tulo on rajan ylitys
## kuten viivalla, mutta metsä tien ja lavan välissä ja Rimpitien talot ovat Vaalaa.
func _paluu_takana(p: Vector3) -> bool:
	var ni: Array = _vaala.nearest(p)
	return int(ni[0]) >= 0 and int(ni[0]) <= _vaala_before_j(PALUU_VAALA_M) and float(ni[1]) < Vaala.RAJA_B_TIE_M


## Suunnattu ylitys: edellisellä ruudulla viivan sisäpuolella, nyt ulkopuolella ja viivan pituuden sisällä. Mopolla
## raja-signaali (kerran, jäähdytys), jalan tai autolla takaisin edelliseen paikkaan.
func _raja_check(pos: Vector3, delta: float) -> bool:
	_raja_t -= delta
	var prev := _raja_prev
	_raja_prev = pos
	if prev == Vector3.INF or _raja_kesken or prev.distance_to(pos) > 30.0:
		return false  # hyppy (teleport) ei ole ylitys
	var over := false
	for ln: Array in _raja_lines():
		var c: Vector2 = ln[0]
		var n: Vector2 = ln[1]
		var a := Vector2(prev.x, prev.z) - c
		var b := Vector2(pos.x, pos.z) - c
		if a.dot(n) < 0.0 and b.dot(n) >= 0.0 and absf(b.cross(n)) <= float(ln[2]) \
				and (ln.size() < 4 or (ln[3] as Rect2).has_point(Vector2(pos.x, pos.z))):
			over = true
			break
	if not over and alue == "neittava" and on_foot == null:
		over = _b_takana(pos) and not _b_takana(prev)  # V-57: päätielle B:n taakse polkua tai metsän kautta
	if not over and alue == "vaala":
		over = _paluu_takana(pos) and not _paluu_takana(prev)
	if not over:
		return false
	var kielto: String = raja_kielto.call() if on_foot == null and raja_kielto.is_valid() else ""
	if on_foot != null or mopo.car or _raja_t > 0.0 or kielto != "":
		_raja_prev = prev
		if on_foot != null:
			on_foot.global_position = to_global(prev)
			on_foot.velocity = Vector3.ZERO
		else:
			mopo.position = prev + Vector3(0, 0.3, 0)
			mopo.velocity = Vector3.ZERO
			mopo.speed = 0.0
		if _raja_t <= 0.0:
			raja_esto.emit()
			_raja_t = 2.0
		return true
	_raja_kesken = true
	mopo.controls_enabled = false
	mopo.speed = 0.0
	mopo.velocity = Vector3.ZERO
	raja.emit("vaala" if alue == "neittava" else "neittava")
	return true


## Mopo ja liikenne luodaan valmiiksi maailman latauksessa (pois päältä ja piilossa), jotta lähtö mökin pihasta on
## välitön: start() vain nollaa ne (mopon luonti ~80 ms ja autojen ~340 ms hidasti lähtöä).
## Sama vaiheittain (korutiini, käynnistyksen lataus): mopo ja jokainen auto omassa ruudussaan.
func ensure_built_vaiheittain() -> void:
	neittava.ensure_built()
	if mopo == null:
		_prewarm_mopo()
		await Taustarakennus.ruutu(get_tree())
	if _cars.is_empty():
		for i in CARS:
			_pysayta_auto(_make_car())
			await Taustarakennus.ruutu(get_tree())
	_prewarm()


func _prewarm_mopo() -> void:
	mopo = Mopo.new()
	mopo.vaala = world
	mopo.crashed.connect(_on_crash)
	mopo.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(mopo)
	mopo.set_engine(false)  # mopo.gd _ready käynnistää moottorin: valmiiksi luotu mopo ei saa hurista taustalla
	mopo.visible = false


func _prewarm() -> void:
	if mopo == null:
		_prewarm_mopo()
	if _cars.is_empty():
		_make_cars()
		for car in _cars:
			_pysayta_auto(car)


## Valmiiksi luotu auto odottaa pois näkyvistä (ei prosessoi eikä hurise).
func _pysayta_auto(car: Node3D) -> void:
	car.process_mode = Node.PROCESS_MODE_DISABLED
	car.visible = false


## Matka alkaa: "siitari" = Paapelin päästä Vaalaan, "paapeli" = Siitarin pihasta takaisin.
## drunk = humala (0…1): omalla kylällä saa ajaa kännissä, mutta ohjaus on sen mukainen (mopo.gd).
## keep: mopo jää paikalleen (mökin kävelyalueen reunan yli ajettaessa Vaalan tila alkaa mopon kohdalta, ei lähdetä "matkalle").
func start(to: String, drunk := 0.0, keep := false) -> void:
	ensure_built()
	target = to
	_resume_frame = Engine.get_process_frames()  # Siitarin ovesta ulos tullut E ei saa viedä heti takaisin sisälle
	on_foot = null
	mopo_toisella = false  # V-03: matka alkaa mopon kartalta (keep vaihtaa sen aktiiviseksi), mopo näkyviin
	mopo.visible = true
	mopo.set_rider_visible(true)
	mopo.drunk = drunk
	mopo.reset_drunk()
	_down = 0.0
	_safe.clear()
	_left_yard = keep
	var at: Vector3
	var dir: Vector3
	if keep:
		set_world(world_at(mopo.position))
		_sample = maxi(world.nearest(mopo.position)[0], 3)
		target = "siitari" if alue == "neittava" else ("paapeli" if _sample > world.road.size() / 2 else "siitari")
		mopo.speed = 0.0 if on_foot != null else mopo.speed
		mopo.controls_enabled = true
		mopo.set_engine(true)
		mopo.process_mode = Node.PROCESS_MODE_INHERIT
		active = true
		_spawn_cars()
		return
	if to == "siitari":
		# Lähtö mökin takaa samasta paikasta, jossa mopo oli parkissa (vaala.gd _build_mokki_yard), nokka tielle
		# päin (parkissa se katsoo mökin seinään).
		set_world("neittava")
		at = world.mokki_mopo
		_sample = maxi(world.nearest(at)[0], 3)
		dir = world.road_pos(_sample + 4) - at
		dir.y = 0.0
		dir = dir.normalized()
		at += dir * 2.5  # kamera mahtuu mopon taakse (mökin takaseinä on muuten heti selän takana)
		at.y = world.h(at.x, at.z)
	else:
		set_world("vaala")
		at = world.siitari_park
		var ni: Array = world.nearest(at)
		_sample = ni[0]
		dir = (world.road_pos(_sample) - at).normalized()
		dir.y = 0.0
	mopo.position = at + Vector3(0, 0.6, 0)
	mopo.rotation.y = atan2(-dir.x, -dir.z)
	mopo.speed = 0.0
	mopo.velocity = Vector3.ZERO
	mopo.controls_enabled = true
	mopo.set_engine(true)
	mopo.activate_camera()
	mopo.process_mode = Node.PROCESS_MODE_INHERIT
	active = true
	_spawn_cars()


## Mopo kotipaikalleen mökin taakse (samaan paikkaan kuin start("siitari") ennen), nokka tielle päin; ei matkaa.
func place_home() -> void:
	ensure_built()
	set_world("neittava")
	var at: Vector3 = world.mokki_mopo
	var s0: int = maxi(world.nearest(at)[0], 3)
	var dir: Vector3 = world.road_pos(s0 + 4) - at
	dir.y = 0.0
	dir = dir.normalized()
	at += dir * 2.5  # kamera mahtuu mopon taakse (mökin takaseinä on muuten heti selän takana)
	at.y = world.h(at.x, at.z)
	mopo.position = at + Vector3(0, 0.6, 0)
	mopo.rotation.y = atan2(-dir.x, -dir.z)
	mopo.speed = 0.0
	mopo.velocity = Vector3.ZERO
	mopo.fallen = false
	mopo.reset_drunk()
	mopo.set_rider_visible(true)
	on_foot = null


## Liikenne: autoja molempiin suuntiin tien varrelle (ei aivan mopon viereen); tien päähän ajanut siirtyy
## mopon eteen uudelleen, joten vastaan tulee autoja koko matkan.
func _spawn_cars() -> void:
	if _line.is_empty():
		for i in world.road.size():
			_line.append(world.road_pos(i))
	_make_cars()
	for i in _cars.size():
		var car: Node3D = _cars[i]
		car.process_mode = Node.PROCESS_MODE_INHERIT
		car.visible = true
		var t := float(_line.size()) * (i + 0.5) / _cars.size()
		if absf(t - _sample) < 60.0:
			t = fposmod(t + 120.0, _line.size() - 4.0) + 2.0
		car.setup_line(_line, t, 1 if i % 3 == 0 else -1)


func _make_cars() -> void:
	if not _cars.is_empty():
		return
	for i in CARS:
		_make_car()


func _make_car() -> Node3D:
	var car := TrafficCar.new()
	car.cruise = randf_range(15.0, 18.5)
	car.lane = 1.6
	car.target_fn = func() -> Node3D: return on_foot if on_foot != null else mopo
	car.line_ended = _respawn_car
	car.hit.connect(_on_hit)
	add_child(car)
	_cars.append(car)
	return car


func _respawn_car(car: Node3D) -> void:
	var toward := 1 if target == "siitari" else -1  # mopon ajosuunta näytteissä
	var ahead := _sample + toward * randi_range(110, 260)
	ahead = clampi(ahead, 3, _line.size() - 4)
	var dir := -toward if randf() < 0.7 else toward
	car.set_line_t(float(ahead), dir)


func _on_hit() -> void:
	if not active or _raja_kesken:
		return  # rajan välianimaation aikana mopo on piilossa: auto ei osu (muuten matka kuolisi cutscenen alle)
	active = false
	mopo.controls_enabled = false
	mopo.speed = 0.0
	mopo.set_engine(false)
	Sfx.play("punch_heavy", 2.0)
	Sfx.play("bike_fall", 0.0)
	killed.emit()


## Kännissä kumoon: mopo kyljelleen hetkeksi, sitten nostetaan lähimmälle tielle ajosuuntaan.
func _on_crash(reason: String) -> void:
	if not active or _down > 0.0:
		return
	_down = 2.5
	mopo.controls_enabled = false
	mopo.speed = 0.0
	mopo.velocity = Vector3.ZERO
	mopo.fallen = true
	mopo.set_engine(false)
	Sfx.play("bike_fall", 0.0)
	crashed.emit(reason)


func _get_up() -> void:
	var ni: Array = world.nearest(mopo.position)
	if (ni[0] < 0 or ni[1] > ROAD_GETUP_R) and not _safe.is_empty():
		# Sivutiellä: ajetulle reitille muutama metri ennen kaatumista, nokka ajosuuntaan.
		var crash := mopo.position
		var pick: Array = _safe[0]
		for k in range(_safe.size() - 1, -1, -1):
			if Vector2(crash.x - _safe[k][0].x, crash.z - _safe[k][0].z).length() > 4.0:
				pick = _safe[k]
				break
		mopo.position = pick[0] + Vector3(0, 0.6, 0)
		mopo.rotation.y = pick[1]
	else:
		var i: int = maxi(ni[0], 3)
		var dir: Vector3 = world.road_dir(i) * (1.0 if target == "siitari" else -1.0)
		var right := dir.cross(Vector3.UP)
		mopo.position = world.road_pos(i) + right * 1.6 + Vector3(0, 0.6, 0)
		mopo.rotation.y = atan2(-dir.x, -dir.z)
	mopo.velocity = Vector3.ZERO
	_safe.clear()
	_raja_prev = Vector3.INF  # pelin oma siirto tielle ei ole rajan ylitys (V-57: B:n takana metsästä nostettu)
	mopo.reset_drunk()
	mopo.controls_enabled = true
	mopo.set_engine(true)


## Onko paikka (kartan omat koordinaatit) veden pinnan alla: ei sillalla, laiturilla eikä rannan matalikossa.
func vedessa(p: Vector3, syvyys := 0.5) -> bool:
	return p.y < world.water_y(p.x, p.z) - syvyys and _uoma(p.x, p.z)


## Vettä tai siltojen alla kulkeva uoma: sillan kohdalla ruutu on kartassa tietä, vaikka maa on joen pohjassa (Vaalantie).
func _uoma(x: float, z: float) -> bool:
	if world.wet(x, z, 0.25):
		return true
	if world.h(x, z) > world.water_y(x, z) - 0.3:
		return false
	for r: float in [4.0, 8.0, 12.0, 16.0]:
		for k in 8:
			if world.code_at(x + cos(TAU * k / 8.0) * r, z + sin(TAU * k / 8.0) * r) == world.WATER:
				return true
	return false


## Jalan kuljettava kuiva paikka: p sellaisenaan, jos se ei ole veden alla, muuten lähin kuiva kohta rannalla (V-690).
func kuivalle(p: Vector3) -> Vector3:
	var l: Vector3 = to_local(p)
	if l.y > maxf(world.water_level, world.lake_level_at(l.x, l.z)) - 0.3 or _ranta_ok(l.x, l.z):
		return p
	for r in range(1, 80):
		for k in 24:
			var q := l + Vector3(cos(TAU * k / 24.0), 0, sin(TAU * k / 24.0)) * float(r)
			if _ranta_ok(q.x, q.z) and world.maasto_ok(q.x, q.z):
				return to_global(Vector3(q.x, world.h(q.x, q.z) + 0.3, q.z))
	return p


func _ranta_ok(x: float, z: float) -> bool:
	return maxf(world.water_level, world.lake_level_at(x, z)) - world.h(x, z) < 0.2 and not world.wet(x, z, 0.05)


## Järveen valunut mopo takaisin ajopaikkaan, joka on selvästi kauempana rannasta, ja nokka tulosuuntaan: kaasu ei vie
## sitä heti takaisin veteen (V-690).
func _rannalle() -> void:
	var p := mopo.position
	for k in range(_safe.size() - 1, -1, -1):
		var q: Vector3 = _safe[k][0]
		if Vector2(q.x - p.x, q.z - p.z).length() > RANNASTA_M and not _ranta_lahella(q):
			mopo.position = q + Vector3(0, 0.6, 0)
			mopo.rotation.y = float(_safe[k][1]) + PI
			mopo.velocity = Vector3.ZERO
			mopo.speed = 0.0
			return
	# Ei ajettua kohtaa muistissa: lähin kuiva ajettava kohta, josta on matkaa veteen.
	for r in range(4, 80, 2):
		for k in 24:
			var q := p + Vector3(cos(TAU * k / 24.0), 0, sin(TAU * k / 24.0)) * float(r)
			if world.drivable(q.x, q.z) and not _ranta_lahella(q):
				mopo.position = Vector3(q.x, world.h(q.x, q.z) + 0.6, q.z)
				mopo.rotation.y = atan2(-(q.x - p.x), -(q.z - p.z))
				mopo.velocity = Vector3.ZERO
				mopo.speed = 0.0
				return
	park_safe()


## Vettä 3 m:n päässä: penkan reuna, josta mopo valuu takaisin.
func _ranta_lahella(q: Vector3) -> bool:
	for k in 8:
		if _uoma(q.x + cos(TAU * k / 8.0) * 3.0, q.z + sin(TAU * k / 8.0) * 3.0):
			return true
	return _uoma(q.x, q.z)


## Mopo kuivalle: vedessä tai ajoalueen ulkopuolella seisova mopo siirretään viimeisimpään ajopaikkaan (tai
## päätielle), ettei se jää järveen, kun pelaaja lähtee siltä esim. uimaan.
func park_safe() -> void:
	if mopo == null or world_at(mopo.position, MOPO_KARTTA_VARA) != alue:
		return  # V-03: toisen kartan parkkimopo jää paikalleen (tämän kartan haku veisi sen tämän kartan tien näytteelle 3)
	var p := mopo.position
	if not world.wet(p.x, p.z, 0.25) and (world.maasto_ok(p.x, p.z) if world.has_method("maasto_ok") else world.drivable(p.x, p.z)):
		return  # kuivalla ajettavalla paikalla (myös maastossa) mopo jää siihen
	if not _safe.is_empty():
		var s: Array = _safe[-1]
		for k in range(_safe.size() - 1, -1, -1):
			var q: Vector3 = _safe[k][0]
			if not world.wet(q.x, q.z, 0.25):
				s = _safe[k]
				break
		mopo.position = s[0] + Vector3(0, 0.6, 0)
		mopo.rotation.y = s[1]
	else:
		# Lähin kuiva ajettava kohta (päätien haku ei ulotu sivuteille).
		var dry := Vector3.INF
		for r in range(2, 60, 2):
			for k in 16:
				var q := p + Vector3(cos(TAU * k / 16.0), 0, sin(TAU * k / 16.0)) * float(r)
				if world.drivable(q.x, q.z) and not world.wet(q.x, q.z, 0.25):
					dry = q
					break
			if dry != Vector3.INF:
				break
		if dry != Vector3.INF:
			mopo.position = Vector3(dry.x, world.h(dry.x, dry.z) + 0.6, dry.z)
		else:
			var i: int = maxi(world.nearest(p)[0], 3)
			mopo.position = world.road_pos(i) + world.road_dir(i).cross(Vector3.UP) * 1.6 + Vector3(0, 0.6, 0)
	mopo.velocity = Vector3.ZERO
	mopo.speed = 0.0


## Kaikkialle (ovet, automaatti, lava, Siitari) mennään jalan: mopolta noustaan aina ensin.
func _dismount_hint(what: String) -> String:
	return "%s Nouse mopolta ja mene jalan %s" % [Settings.cap("mount"), what]  # cap() antaa jo hakasulkeet


## Vaalan tila päättyy mökin kävelyalueelle tultaessa: mopo jatkaa kuljettajalleen (ajaen) tai jää parkkiin minne jäi (jalan).
func end_trip() -> void:
	active = false
	for car in _cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	if mopo != null and on_foot == null:
		mopo.controls_enabled = true
		mopo.set_engine(true)
		mopo.process_mode = Node.PROCESS_MODE_INHERIT


func stop() -> void:
	active = false
	if mopo != null:
		mopo.controls_enabled = false
		mopo.set_engine(false)
		mopo.process_mode = Node.PROCESS_MODE_DISABLED
	for car in _cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false


## Jatkaa matkaa siitä, mihin jäätiin (esim. K-Market Tervaportista): mopo ja liikenne heräävät, paikka säilyy.
func resume() -> void:
	if mopo == null:
		return
	_resume_frame = Engine.get_process_frames()
	mopo.speed = 0.0
	mopo.velocity = Vector3.ZERO
	mopo.controls_enabled = on_foot == null  # jalan tultiin: mopo jää parkkiin (main.gd jatkaa kävelijällä)
	mopo.set_engine(on_foot == null)
	if on_foot == null:
		mopo.activate_camera()
	mopo.process_mode = Node.PROCESS_MODE_DISABLED if mopo_toisella else Node.PROCESS_MODE_INHERIT  # V-03: piilossa ei pudota
	for car in _cars:
		car.process_mode = Node.PROCESS_MODE_INHERIT
		car.visible = true
	active = true


## E ovilla ja automaatilla. Ei samassa ruudussa, jossa palattiin sisältä: ovesta ulos tullut painallus ei saa
## avata ovea heti uudelleen.
var _resume_frame := -1


var menu_open := false  # main.gd: eväsvalikko auki, sen E ei avaa ovia
var lava_hint := ""  # main.gd: lavan oven vihje leiman tai pummin mukaan (tyhjä = lippu ovella)
var door_hidden := func(_id: String) -> bool: return false  # main.gd: käytetyt kertakohteet (löydetyt viinakätköt)
## Aukioloajat (main.gd OPEN_HOURS): kiinni olevan kohteen vihje ("K-Market aukeaa klo 7"), "" = auki.
var closed := func(_id: String) -> String: return ""


func _interact() -> bool:
	return Input.is_action_just_pressed("interact") and Engine.get_process_frames() != _resume_frame and not menu_open


## Jalan: mopo parkkiin paikalleen (moottori sammuu), matka jatkuu kävelijän kohdalta. null = takaisin selkään.
func set_on_foot(walker: CharacterBody3D) -> void:
	on_foot = walker
	if status.begins_with("Mopo") or status.begins_with("Auto"):  # rivi päivittyy muuten vasta, kun kohtaus tai puhe on ohi (V-753)
		status = "Jalan\n" + status.get_slice("\n", 1)
	mopo.speed = 0.0
	mopo.velocity = Vector3.ZERO
	mopo.controls_enabled = walker == null
	mopo.set_engine(walker == null)
	mopo.set_rider_visible(walker == null)
	if walker == null:
		mopo.activate_camera()


const SIITARI_PIHA := 25.0  # m: mopo tätä lähempänä Siitarin parkkia tai ovea on pihassa


func mopo_siitarin_pihassa() -> bool:
	if alue != "vaala" or mopo_toisella:
		return false
	var a := Vector2(mopo.position.x, mopo.position.z)
	return minf(a.distance_to(Vector2(world.siitari_park.x, world.siitari_park.z)), a.distance_to(Vector2(world.siitari_door.x, world.siitari_door.z))) < SIITARI_PIHA


## Jalan Siitarin oven edessä ulkona: ei seinän takaa eikä parkkipaikan toisesta päästä (V-650).
func _siitarin_ovella(pos: Vector3) -> bool:
	var d := Vector2(pos.x - world.siitari_door.x, pos.z - world.siitari_door.z)
	return d.length() < 5.0 and d.dot(Vector2(sin(world.siitari_yaw), cos(world.siitari_yaw))) > -0.2


## Pelaajan paikka tämän solmun kehyksessä (mopo tai kävelijä) ja seisooko hän (ovet avautuvat vain pysähtyneelle).
func _actor_pos() -> Vector3:
	return to_local(on_foot.global_position) if on_foot != null else mopo.position


## Pehmeä seinä: pelaaja takaisin vyöhykkeen reunalle, ulospäin menevä nopeus pois, ilmoitus (8 s välein).
func _push_back(pos: Vector3, fx: Vector3) -> void:
	var out := Vector3(pos.x - fx.x, 0.0, pos.z - fx.z).normalized()
	if on_foot != null:
		on_foot.global_position = to_global(fx)
		on_foot.velocity -= out * maxf(on_foot.velocity.dot(out), 0.0)
	else:
		mopo.position = fx
		mopo.velocity -= out * maxf(mopo.velocity.dot(out), 0.0)
		if -mopo.global_transform.basis.z.dot(to_global(out) - to_global(Vector3.ZERO)) > 0.0:
			mopo.speed = minf(mopo.speed, 1.0)  # nokka ulospäin: seis
	if _reach_msg_t <= 0.0:
		_reach_msg_t = REACH_MSG_GAP
		reach_blocked.emit()


func _actor_still() -> bool:
	return absf(on_foot.speed if on_foot != null else mopo.speed) < 2.0


## Kohteen paikka maailmassa (kompassia varten).
func target_global() -> Vector3:
	# Kohde toisessa kartassa: kompassi näyttää rajalle (B Neittävällä, paluuviiva Vaalassa).
	if alue == "neittava" and target == "siitari":
		return to_global(Vector3(Vaala.RAJA_B.x, 0.0, Vaala.RAJA_B.y))
	if alue == "vaala" and target != "siitari":
		var ln := _raja_line()
		return to_global(Vector3(ln[0].x, 0.0, ln[0].y))
	return to_global(world.siitari_door if target == "siitari" else world.road_pos(0))


## Todellinen matka kohteeseen metreinä mopon kohdalta tietä pitkin.
## Kaksi karttaa: toisen kartan kohteeseen = matka rajalle + mopomatkan välianimaatio (MOPO_MATKA_M) + toisen kartan
## saapumisesta kohteeseen.
const MOPO_MATKA_M := 9000.0


## Välianimaation matka: 1:1-Vaalassa tien näytteiden s on todellinen reittimatka mökiltä, joten matka Neittävän tien
## rajalta B (raja_s) Vaalan saapumiseen on niiden erotus; vanhassa tiivistetyssä datassa MOPO_MATKA_M. Vaalan s on
## leivottu vanhalla, lyhyemmällä pihatiellä: siihen lisätään Neittävän pihatie_ero (V-58).
func mopo_matka() -> float:
	if not _vaala.yksi:
		return MOPO_MATKA_M
	return maxf(_vaala.real_s(_vaala_before_j(SAAPUMINEN_VAALA_M)) + neittava.pihatie_ero - raja_s(), 0.0)


## Tien lähin piste mistä tahansa etäisyydeltä (nearest katsoo vain noin 60 m säteen).
func _lahin_piste(p: Vector3) -> int:
	var paras := _sample
	var pd := INF
	for i in world.road.size():
		var r: Array = world.road[i]
		var d := Vector2(p.x - float(r[0]), p.z - float(r[2])).length_squared()
		if d < pd:
			pd = d
			paras = i
	return paras


func real_left() -> float:
	return _tie_left() + _sivussa


## Matka pääteetä pitkin lähimmästä tien pisteestä (ilman sivutien osuutta _sivussa).
func _tie_left() -> float:
	var s: float = world.real_s(_sample)
	if alue == "neittava" and target == "siitari":
		var ia := _vaala_before_j(SAAPUMINEN_VAALA_M)
		return maxf(raja_s() - s, 0.0) + mopo_matka() + (_vaala.real_total - _vaala.real_s(ia))
	if alue == "vaala" and target != "siitari":
		var ip := _vaala_before_j(PALUU_VAALA_M)
		var k: int = neittava.nearest(Vector3(SAAPUMINEN_NEITTAVA.x, 0, SAAPUMINEN_NEITTAVA.y))[0]
		# Paluuviivalta (ip) Neittävän saapumiseen (k) tietä pitkin, ei mopo_matka (B:stä Vaalan saapumiseen, noin 10 m
		# pidempi): Vaalan leivottu s + pihatie_ero = Neittävän ajossa laskettu s (V-58).
		var paluu: float = maxf(_vaala.real_s(ip) + neittava.pihatie_ero - neittava.real_s(k), 0.0) if _vaala.yksi else mopo_matka()
		return maxf(s - _vaala.real_s(ip), 0.0) + paluu + neittava.real_s(k)
	return (world.real_total - s) if target == "siitari" else s


func _process(delta: float) -> void:
	if not active or mopo == null:
		return
	if _down > 0.0:
		_down -= delta
		if _down <= 0.0:
			_get_up()
		hint = ""
		return
	# Rantapenkka on niin jyrkkä, ettei mopo jaksa sitä ylös: rantaveteen pysähtynyt mopo ei liiku kaasulla eikä pakilla.
	var rannassa: bool = on_foot == null and mopo.controls_enabled and absf(mopo.speed) < 0.3 and _uoma(mopo.position.x, mopo.position.z) \
			and mopo.position.y < world.water_y(mopo.position.x, mopo.position.z) + 0.6
	_rantajumi = _rantajumi + delta if rannassa and Input.get_axis("back", "forward") != 0.0 else 0.0
	if on_foot == null and (vedessa(mopo.position) or _rantajumi > RANTAJUMI_S):
		_rantajumi = 0.0
		_rannalle()
		mopo_vedesta.emit()
	var pos := _actor_pos()
	_reach_msg_t -= delta
	if _raja_check(pos, delta):
		hint = ""
		return
	var fx: Vector3 = world.reach_clamp(pos)
	if fx != pos:
		_push_back(pos, fx)
		pos = fx
	var zsd: float = Mokki.zone_sd(Vector2(pos.x, pos.z))
	if zsd > 5.0:
		_left_yard = true
	if not _raja_kesken and world.train != null and world.train.hits(on_foot.global_position if on_foot != null else mopo.global_position):
		active = false
		mopo.controls_enabled = false
		mopo.speed = 0.0
		mopo.set_engine(false)
		Sfx.play("punch_heavy", 4.0)
		Sfx.play("bike_fall", 0.0)
		train_hit.emit()
		return
	var ni: Array = world.nearest(pos)
	if ni[0] >= 0:
		_sample = ni[0]
	elif _haku_paikka.distance_to(Vector2(pos.x, pos.z)) > 25.0:  # yli 60 m tiestä: vanha piste voi olla kilometrien päässä (V-753)
		_haku_paikka = Vector2(pos.x, pos.z)
		_sample = _lahin_piste(pos)
	var tp: Vector3 = world.road_pos(_sample)  # myös kaukana tiestä, jolloin nearest ei löydä pistettä
	_sivussa = maxf(Vector2(pos.x - tp.x, pos.z - tp.z).length() - 12.0, 0.0)
	_safe_t -= delta
	if on_foot == null and _safe_t <= 0.0 and not mopo.fallen and absf(mopo.speed) > 1.0 and world.drivable(pos.x, pos.z) \
			and not world.wet(pos.x, pos.z, 0.25):
		_safe_t = SAFE_EVERY
		_safe.append([Vector3(pos.x, world.h(pos.x, pos.z), pos.z), mopo.rotation.y])
		if _safe.size() > SAFE_KEEP:
			_safe.pop_front()
	var kmh := absf(mopo.speed) * 3.6
	var left := real_left()
	var name: String = world.road_names[_sample] if ni[0] >= 0 and ni[1] < 12.0 else world.north_road_name(pos)
	if name == "":
		name = "maastossa"
	status = "%s\n%s · %s %s" % ["Jalan" if on_foot != null else "%s %d km/h" % ["Auto" if mopo.car else "Mopo", roundi(kmh)], name, "Siitari" if target == "siitari" else "Paapeli",
		("%.1f km" % (left / 1000.0)).replace(".", ",") if left > 150.0 else "%d m" % roundi(left)]
	hint = ""
	var near_door := {}
	var d_shop := INF
	for d in world.doors:
		if door_hidden.call(d.id):
			continue
		var dd: float = pos.distance_to(d.pos) - (d.get("r", 5.0) - 5.0)
		if dd < d_shop:
			d_shop = dd
			near_door = d
	var d_atm := INF
	var atms: Array = [world.atm_pos]
	if "atm_extra" in world:
		atms.append_array(world.atm_extra)
	for ap: Vector3 in atms:
		if ap != Vector3.ZERO:
			d_atm = minf(d_atm, pos.distance_to(ap))
	if d_atm < 4.5 and d_atm <= d_shop and _actor_still():
		if on_foot == null:
			hint = _dismount_hint("pankkiautomaatille")
			return
		hint = "[E] Nosta rahaa pankkiautomaatista (20 mk kerran päivässä)"
		if _interact():
			atm.emit()
		return
	if world.lava_door != Vector3.ZERO and pos.distance_to(world.lava_door) < 6.0 and _actor_still() and closed.call("lava") != "":
		hint = closed.call("lava")
		return
	if world.lava_door != Vector3.ZERO and pos.distance_to(world.lava_door) < 6.0 and _actor_still() and on_foot == null:
		hint = _dismount_hint("lavalle")
		return
	if world.lava_door != Vector3.ZERO and pos.distance_to(world.lava_door) < 6.0 and _actor_still():
		hint = lava_hint if lava_hint != "" else "[E] Oulujärven lava: lavatanssit (lippu %s mk)" % ("%.2f" % LAVA_TICKET).replace(".", ",")
		if _interact():
			mopo.speed = 0.0
			lava.emit()
		return
	if d_shop < 5.0 and _actor_still() and closed.call(near_door.id) != "":
		hint = closed.call(near_door.id)
		return
	if d_shop < 5.0 and _actor_still() and on_foot == null:
		hint = _dismount_hint(near_door.get("hint", "perille"))
		return
	if d_shop < 5.0 and _actor_still():
		hint = "[E] %s" % (near_door.text if near_door.has("text") else "Mene " + near_door.hint)
		if _interact():
			mopo.speed = 0.0
			door.emit(near_door.id)
		return
	# Siitariin pääsee aina (myös junalla tai Gasthausista tultaessa ja toisella käynnillä, kun matka on jo kotiin).
	var at_siitari: bool = world.siitari_park != Vector3.ZERO and (_siitarin_ovella(pos) if on_foot != null else \
			(pos.distance_to(world.siitari_park) < ARRIVE_R + 6.0 or Vector2(pos.x - world.siitari_door.x, pos.z - world.siitari_door.z).length() < ARRIVE_R))
	if at_siitari and closed.call("siitari") != "":
		hint = closed.call("siitari")
	elif at_siitari and on_foot == null:
		hint = _dismount_hint("Siitariin")
	elif at_siitari:
		hint = "[E] Mene Siitariin"
		if _interact():
			if mopo_siitarin_pihassa():  # muualle jätetty mopo pysyy siellä (V-645)
				mopo.position = world.siitari_park + Vector3(0, 0.3, 0)
			mopo.speed = 0.0
			stop()
			arrived.emit()
	elif _left_yard and not mopo.car and zsd < -5.0:
		# Mökin kävelyalueelle tultaessa (ajaen tai jalan) Vaalan tila päättyy itsestään: ei matkaa, ei parkkiin siirtoa.
		# Mopo jää minne jäi (kuten pyörä), mökin omat toiminnot ottavat vallan (main.gd _on_mopo_finished).
		finished.emit("home")
