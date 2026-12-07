extends RefCounted
## Maailman (Vaala, Kajaani) rakennus taustasäikeessä, jotta alkuvideo ja välianimaatiot (raja, juna, bussi) pyörivät
## sujuvasti. Kaksi osaa:
## 1. aja: solmu irrotetaan puusta (puussa olevaan solmuun ei saa lisätä lapsia toisesta säikeestä), ja vaiheet ajetaan
##    WorkerThreadPoolissa yksi kerrallaan; pääsäie piirtää välissä ruutuja. Vaiheet eivät saa käyttää puuta
##    (get_tree, kamera, global_transform, to_global).
## 2. liita: solmu takaisin puuhun ja puuta tarvitsevat vaiheet (paasaikeessa) pääsäikeessä. Tämä jumittaa ruutua
##    (Kajaanin liikenne 1,6 s, Vaalan yhdistäminen 0,9 s), joten kutsuja ajaa sen mustassa ruudussa (välianimaation
##    done-kutsu) tai alkuvideon jälkeen.
##
## Taustavaihe voi odottaa pääsäiettä (esim. Forest._setup), joten peliä ei voi sulkea kesken vaiheen: ikkunan
## sulkeminen (main.gd _notification) asettaa sulje_pyydetty, auto_accept_quit on pois rakennuksen ajan, ja peli
## sulkeutuu itse, kun kesken oleva vaihe on valmis. --quit-after kesken vaiheen kaatuu tai jää jumiin (kaantyyko.sh
## ajaa --ei-taustarakennusta).

static var tehtavia := 0  # kesken olevat WorkerThreadPool-tehtävät
static var kaynnissa := 0  # kesken olevat rakennukset
static var irti: Array[Node] = []  # puusta irrotetut, vielä liittämättömät solmut
static var sulje_pyydetty := false
static var _auto_quit := true  # auto_accept_quit ennen rakennusta
## Taustavaihe odottaa pääsäiettä (RenderingServerin kutsut): puretaan jonoa ruudun aikana enintään tämän verran, jotta
## vaihe etenee nopeammin kuin kerran ruudussa (Kajaani 20,3 s -> 16,7 s; ruutu pysyy alle 16 ms).
const PUMPPU_US := 6000


## Onko taustarakennus käytössä (--ei-taustarakennusta: kaikki pääsäikeessä kuten ennen).
static func kaytossa() -> bool:
	return not "--ei-taustarakennusta" in OS.get_cmdline_user_args()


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
	for i in vaiheet.size():
		if step_cb.is_valid():
			await step_cb.call(str(vaiheet[i][0]), float(i) / vaiheet.size())
		if sulje_pyydetty:
			kesken = true
			break
		await _tehtava(tree, vaiheet[i][1], str(vaiheet[i][0]))
	kaynnissa -= 1
	if kaynnissa == 0:
		tree.auto_accept_quit = _auto_quit
	if kesken or sulje_pyydetty:
		if kaynnissa == 0:
			tree.quit()  # suljettiin rakennuksen aikana: kesken ollut vaihe on valmis, nyt saa sulkeutua
		return false
	return true


## Yksi tehtävä taustasäikeessä (korutiini): pääsäie piirtää ruutuja ja purkaa piirtopalvelimen jonoa odottaessaan.
static func _tehtava(tree: SceneTree, cb: Callable, nimi: String) -> void:
	var tid := WorkerThreadPool.add_task(cb, true, "Taustarakennus " + nimi)
	tehtavia += 1
	while not WorkerThreadPool.is_task_completed(tid):
		_pumppaa(tid)
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(tid)
	tehtavia -= 1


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
	await _tehtava(tree, cb, nimi)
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
	var pm := solmu.process_mode
	solmu.process_mode = Node.PROCESS_MODE_DISABLED
	liita(solmu)
	var t := Time.get_ticks_msec()
	for c in lapset:
		solmu.add_child(c)
		if Time.get_ticks_msec() - t >= ERA_MS:
			await tree.process_frame
			t = Time.get_ticks_msec()
	solmu.process_mode = pm


static func _pumppaa(tid: int) -> void:
	var t := Time.get_ticks_usec()
	while not WorkerThreadPool.is_task_completed(tid) and Time.get_ticks_usec() - t < PUMPPU_US:
		RenderingServer.force_sync()
		OS.delay_usec(100)


## Pelin sulkeutuessa (main.gd _notification): puusta irrotetut solmut vapaaksi, ellei taustavaihe ole kesken
## (vain pakotettu lopetus; silloin vaihe käyttäisi vapautettua solmua).
static func lopeta() -> void:
	if tehtavia > 0:
		return
	for n in irti:
		if is_instance_valid(n) and not n.is_inside_tree():
			n.free()
	irti.clear()
