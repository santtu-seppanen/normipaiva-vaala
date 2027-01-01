extends RefCounted
## Maailman (Vaala, Kajaani) rakennus taustasäikeessä, jotta alkuvideo ja välianimaatiot (raja, juna, bussi) pyörivät
## sujuvasti. Kaksi osaa:
## 1. aja: solmu irrotetaan puusta (puussa olevaan solmuun ei saa lisätä lapsia toisesta säikeestä), ja vaiheet ajetaan
##    omassa säikeessään (Thread) yksi kerrallaan; pääsäie piirtää välissä ruutuja. Vaiheet eivät saa käyttää puuta
##    (get_tree, kamera, global_transform, to_global).
## 2. liita: solmu takaisin puuhun ja puuta tarvitsevat vaiheet (paasaikeessa) pääsäikeessä. Tämä jumittaa ruutua
##    (Kajaanin liikenne 1,6 s, Vaalan yhdistäminen 0,9 s), joten kutsuja ajaa sen mustassa ruudussa (välianimaation
##    done-kutsu) tai alkuvideon jälkeen.
##
## Taustavaihe ei saa lukea verkkoja takaisin näytönohjaimelta (surface_get_arrays, SurfaceTool.append_from, ArrayMesh.duplicate):
## jokainen luku pysäyttää pääsäikeen piirron. Käytä verkot.gd:tä.
##
## Taustavaihe voi odottaa pääsäiettä (esim. Forest._setup), joten peliä ei voi sulkea kesken vaiheen: ikkunan
## sulkeminen (main.gd _notification) asettaa sulje_pyydetty, auto_accept_quit on pois rakennuksen ajan, ja peli
## sulkeutuu itse, kun kesken oleva vaihe on valmis. --quit-after kesken vaiheen kaatuu tai jää jumiin (kaantyyko.sh
## ajaa --ei-taustarakennusta).
##
## Odottavaan funktioon ei paikallista lambdaa (V-997): jos peli loppuu kesken odotuksen (Ctrl+C, quit), Godot vapauttaa korutiinin lambdan vasta
## skriptin jälkeen ja kaatuu. Anna vaiheelle ja step_cb:lle sidottu metodi (_lataa_metsa.bind(f)). Testi: tools/testit/sulkeminen.gd.

static var tehtavia := 0  # kesken olevat taustasäikeet
static var kaynnissa := 0  # kesken olevat rakennukset
static var irti: Array[Node] = []  # puusta irrotetut, vielä liittämättömät solmut
static var sulje_pyydetty := false
static var _saikeet: Array[Thread] = []  # käynnissä olevat taustasäikeet (lopeta odottaa ne)
static var _auto_quit := true  # auto_accept_quit ennen rakennusta
## Taustavaihe odottaa pääsäiettä (RenderingServerin kutsut): puretaan jonoa ruudun aikana enintään tämän verran, jotta
## vaihe etenee nopeammin kuin kerran ruudussa (Kajaani 20,3 s -> 16,7 s; ruutu pysyy alle 16 ms).
const PUMPPU_US := 6000
static var _pidetyt: Array[Material] = []  # materiaalit, jotka vapautetaan vasta, kun yhtään säiettä ei ole (pida)
static var _pidetyt_lukko := Mutex.new()
static var nyt_vaihe := ""  # mittausta varten (tools/testit/taustarakennus.gd)
static var _ajot := {}  # solmu -> {"vaiheet", "i": seuraava vaihe, "nyt": loput tehtiin jo pääsäikeessä, "th"} (aja, loppuun)
static var _kierros := 0  # kasvaa lopeta-kutsussa: kesken jääneet korutiinit eivät jatka (kentän uudelleenlataus)


## Onko taustarakennus käytössä (--ei-taustarakennusta: kaikki pääsäikeessä kuten ennen). Selainversiossa ei ole säikeitä:
## Thread.start palauttaa OK, mutta säie ei koskaan käynnisty ja is_alive jää todeksi, joten sen odotus ei pääty ikinä.
## --selaintapa kokeilee samaa työpöydällä.
static func kaytossa() -> bool:
	var a := OS.get_cmdline_user_args()
	return OS.has_feature("threads") and not "--ei-taustarakennusta" in a and not "--selaintapa" in a


## Ruutu latauksen vaiheiden väliin. Selaimessa jokainen piirretty ruutu pidentää latausta, joten ruutu piirtyy siellä
## latausruudussa enintään kerran RUUTU_VALI_MS:ssä ja valikon takana (valikossa, main.gd esirakennus) useammin, jotta
## valikko vastaa. Työpöydällä aina.
const RUUTU_VALI_MS := 150
const RUUTU_VALIKKO_MS := 25
static var valikossa := false
static var _ruutu_ms := 0


static func ruutu(puu: SceneTree, montako := 1) -> void:
	var selain := OS.has_feature("web") or "--selaintapa" in OS.get_cmdline_user_args()
	if selain and Time.get_ticks_msec() - _ruutu_ms < (RUUTU_VALIKKO_MS if valikossa else RUUTU_VALI_MS):
		return
	for _i in montako:
		await puu.process_frame
	_ruutu_ms = Time.get_ticks_msec()


## Irrottaa solmun puusta ja rakentaa vaiheet ([nimi, Callable]) taustasäikeessä. step_cb(nimi, osuus 0..1) odotetaan
## (await) ennen jokaista vaihetta (latauspalkki). Solmu jää irti: kutsu liita, kun ruudun saa jumittaa. Palauttaa
## false, jos peli suljettiin kesken.
static func aja(solmu: Node, vaiheet: Array, step_cb := Callable()) -> bool:
	if sulje_pyydetty:
		return false  # peli on sulkeutumassa: ei aloiteta
	var par := solmu.get_parent()
	var tree := solmu.get_tree()
	solmu.set_meta("tausta_par", par)
	solmu.set_meta("tausta_idx", solmu.get_index())
	par.remove_child(solmu)
	irti.append(solmu)
	if kaynnissa == 0:
		_auto_quit = tree.auto_accept_quit
	kaynnissa += 1
	tree.auto_accept_quit = false
	var kesken := false
	var kierros := _kierros
	var tila := {"vaiheet": vaiheet, "i": 0, "nyt": false, "th": null}
	_ajot[solmu] = tila
	for i in vaiheet.size():
		if step_cb.is_valid():
			await step_cb.call(str(vaiheet[i][0]), float(i) / vaiheet.size())
			if kierros != _kierros:
				return false
		if tila.nyt:
			break  # loppuun teki loput vaiheet
		if sulje_pyydetty:
			kesken = true
			break
		tila.i = i + 1
		await _tehtava(tree, vaiheet[i][1], str(vaiheet[i][0]), tila)
		if kierros != _kierros:
			return false  # kenttä ladattiin uudelleen: solmu on vapautettu (lopeta)
		if tila.nyt:
			break
	_ajot.erase(solmu)
	kaynnissa -= 1
	if kaynnissa == 0:
		tree.auto_accept_quit = _auto_quit
	if kesken or sulje_pyydetty:
		if kaynnissa == 0:
			tree.quit()  # suljettiin rakennuksen aikana: kesken ollut vaihe on valmis, nyt saa sulkeutua
		return false
	return true


## Kesken oleva aja valmiiksi heti (jumittaa): meneillään oleva vaihe odotetaan ja loput ajetaan pääsäikeessä. Kun pelaaja
## hyppää kartalle, jota rakennetaan vasta ennakkoon (kyyti, testit), solmu on kutsun jälkeen valmis liitettäväksi.
## Palauttaa false, jos solmua ei ole rakenteilla.
static func loppuun(solmu: Node) -> bool:
	if not _ajot.has(solmu):
		return false
	var tila: Dictionary = _ajot[solmu]
	tila.nyt = true
	var th: Thread = tila.th
	if th != null and th.is_started():
		while th.is_alive():
			_pumppaa(th)
		th.wait_to_finish()
	for j in range(int(tila.i), (tila.vaiheet as Array).size()):
		(tila.vaiheet[j][1] as Callable).call()
	_ajot.erase(solmu)
	return true


## Rakennuksen aikana luotu materiaali pidetään elossa, kunnes säie on valmis (V-267). Kun säie loi ja vapautti
## materiaaleja samalla, kun pääsäie piirsi, Godotin piirtopalvelimen lista päivitettävistä materiaaleista meni rikki noin joka
## kuudennessa Kajaanin rakennuksessa, ja pääsäie jäi ikuiseen silmukkaan ("p_elem->_root"). Todettu kokeella: 6/6 ajoa jumittui
## ennen (38 rakennusta) ja 0/6 jälkeen (60 rakennusta), tools/testit/taustarakennus.gd TAPAUS=jumi. Kutsu tätä apureissa, joiden materiaali voi vaihtua tai jäädä käyttämättä.
static func pida(m: Material) -> void:
	if tehtavia <= 0:
		return
	_pidetyt_lukko.lock()
	_pidetyt.append(m)
	_pidetyt_lukko.unlock()


## Säikeitä ei ole käynnissä: pidetyt materiaalit saavat vapautua.
static func _paasta() -> void:
	if tehtavia <= 0:
		_pidetyt.clear()


## Yksi tehtävä taustasäikeessä (korutiini): pääsäie piirtää ruutuja ja purkaa piirtopalvelimen jonoa odottaessaan.
## Oma Thread eikä WorkerThreadPool: Godot 4.7:ssä jokainen WorkerThreadPool-tehtävässä ladattu polku (load, myös
## välimuistin .res) jättää ResourceLoaderin sisäisen olion, joka ilmoitetaan vuotona sulkiessa (ObjectDB instances
## leaked). Thread-säikeessä ei jää (tools/testit/sulkeminen.gd).
static func _tehtava(tree: SceneTree, cb: Callable, nimi: String, tila := {}) -> void:
	var th := Thread.new()
	nyt_vaihe = nimi
	tehtavia += 1  # ennen säiettä: pida
	th.start(cb)
	_saikeet.append(th)
	tila["th"] = th
	var kierros := _kierros
	while th.is_alive():
		_pumppaa(th)
		await tree.process_frame
	if kierros != _kierros:
		return  # lopeta odotti säikeen ja nollasi laskurit
	if th.is_started():  # lopeta on voinut jo odottaa säikeen
		th.wait_to_finish()
	_saikeet.erase(th)
	tehtavia -= 1
	_paasta()


## Puusta irrallisen solmun rakennus taustasäikeessä (korutiini), esim. mökin metsä ennen add_child-kutsua. Solmu ei
## saa olla puussa. Sulkeminen kuten aja: peli sulkeutuu tehtävän jälkeen (palauttaa false).
static func saie(tree: SceneTree, cb: Callable, nimi := "") -> bool:
	if sulje_pyydetty or not kaytossa():
		if not sulje_pyydetty:
			cb.call()
		return not sulje_pyydetty
	if kaynnissa == 0:
		_auto_quit = tree.auto_accept_quit
	kaynnissa += 1
	tree.auto_accept_quit = false
	var kierros := _kierros
	await _tehtava(tree, cb, nimi)
	if kierros != _kierros:
		return false
	kaynnissa -= 1
	if kaynnissa == 0:
		tree.auto_accept_quit = _auto_quit
	if sulje_pyydetty:
		if kaynnissa == 0:
			tree.quit()
		return false
	return true


## Liittää ajalla rakennetun solmun takaisin puuhun samalle paikalle ja ajaa puuta tarvitsevat vaiheet pääsäikeessä.
static func liita(solmu: Node, paasaikeessa: Array = []) -> void:
	var par: Node = solmu.get_meta("tausta_par")
	par.add_child(solmu)
	par.move_child(solmu, mini(int(solmu.get_meta("tausta_idx")), par.get_child_count() - 1))
	solmu.remove_meta("tausta_par")
	solmu.remove_meta("tausta_idx")
	irti.erase(solmu)
	for c: Callable in paasaikeessa:
		c.call()


## Kuten liita, mutta lapset palautetaan erissä (enintään ERA_MS ruutua kohden): tuhansien solmujen puuhun liittäminen
## (_ready ja enter_tree) ei jähmetä ruutua kerralla. Solmu ei prosessoi ennen kuin kaikki lapset ovat paikallaan.
const ERA_MS := 12


static func liita_vaiheittain(solmu: Node, tree: SceneTree) -> void:
	var lapset := solmu.get_children()
	for c in lapset:
		solmu.remove_child(c)
	irti.append_array(lapset)  # suljetaan kesken liittämisen: lopeta vapauttaa vielä liittämättömät (ennen: vuoto)
	var pm := solmu.process_mode
	solmu.process_mode = Node.PROCESS_MODE_DISABLED
	liita(solmu)
	var t := Time.get_ticks_msec()
	for c in lapset:
		if not is_instance_valid(solmu):
			return  # peli suljettiin ja solmu vapautettiin
		solmu.add_child(c)
		if Time.get_ticks_msec() - t >= ERA_MS:
			await tree.process_frame
			t = Time.get_ticks_msec()
	var liitetty := {}
	for c in lapset:
		liitetty[c] = true
	irti.assign(irti.filter(func(n: Node) -> bool: return not liitetty.has(n)))
	solmu.process_mode = pm


static func _pumppaa(th: Thread) -> void:
	var t := Time.get_ticks_usec()
	while th.is_alive() and Time.get_ticks_usec() - t < PUMPPU_US:
		RenderingServer.force_sync()
		OS.delay_usec(100)


## Pelin sulkeutuessa (main.gd _notification): puusta irrotetut solmut vapaaksi. Pakotetussa lopetuksessa (quit
## kesken vaiheen, esim. Ctrl+C tai Cmd+Q) taustavaihe odotetaan ensin loppuun: muuten vaihe käyttäisi vapautettua
## solmua, ja jos solmua ei vapautettaisi, sen meshit jäisivät vuodoksi (1575 maastolohkoa, V-192). Vaihe odottaa
## vain piirtopalvelinta, joten pumppaus riittää; aikaraja varmuuden vuoksi (silloin solmut jätetään kuten ennen).
const LOPETA_MAX_MS := 30000


static func lopeta() -> void:
	var t := Time.get_ticks_msec()
	for th in _saikeet:
		while th.is_alive() and Time.get_ticks_msec() - t < LOPETA_MAX_MS:
			_pumppaa(th)
		if th.is_alive():
			push_warning("Taustarakennus ei valmistunut sulkiessa; irrallisia solmuja ei vapauteta")
			return
		th.wait_to_finish()
	_saikeet.clear()
	_kierros += 1
	_ajot.clear()
	if kaynnissa > 0:
		(Engine.get_main_loop() as SceneTree).auto_accept_quit = _auto_quit
	kaynnissa = 0
	tehtavia = 0
	_paasta()
	for n in irti:
		if is_instance_valid(n) and not n.is_inside_tree():
			n.free()
	irti.clear()
