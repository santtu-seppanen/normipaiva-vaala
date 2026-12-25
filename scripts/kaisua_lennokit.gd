extends Node3D
## Utajärvisten lennokit Kaisuan yllä (kaisua.gd): päivisin kaksi kerhon lennokkia lentää suhisten pihan ja Kotipellon
## päällä (lähtö Utajärven omalta lentokentältä, ohjaus sen lennonjohdosta, toimintamatka tuhansia kilometrejä), kunnes ne on päivältä torjuttu. Isännältä kysymällä (talk_*) hän näyttää tykkinsä (lennokkitykki_malli.gd)
## Kotipellon laidassa, ja torjunta (lennokki_game.gd) alkaa tykin istuimelta tai isännän kautta kerran päivässä.
## Tila tallentuu kaisua_tila.gd:hen: lennokki {"tila": "" | "auki", "paiva": viimeisin torjunta, "paras", "yht", "lasku", "vaalassa": sinä päivänä läpi
## päässeet (lennokit_vaalassa.gd), "moite"}.

const Malli := preload("res://scripts/lennokki_malli.gd")
const Tykki := preload("res://scripts/lennokkitykki_malli.gd")
const Peli := preload("res://scripts/lennokki_game.gd")
const V := preload("res://scripts/vehicles.gd")
const B := preload("res://scripts/build.gd")

const PAIKKA := Vector3(-184.0, 0, 52.0)  # Kotipellon lounaislaita
const KOHTI := Vector2(-116.0, 4.0)  # Kotipellon keskelle
const AIKA := Vector2(9 * 60, 21 * 60)  # utajärviset lennättävät päivällä
const PALKKA := 14.0  # mk lennokilta
const BONUS := 12.0  # mk, kun molemmat putoavat
const RIITTAA := 1  # vähintään toinen pitää saada alas
const NAKYY_R := 420.0  # m: kauempaa lennokkeja ei lennätetä

const KYSYMYS := "Mikä tuolla taivaalla suhisee?"
const ESITTELY := "Utajärviset! Vaala ja Utajärvi on sotinu jo sata vuotta, ja nyt se on ilmasota. Niillä on Utajärvellä oma lentokenttä. Sieltä ne lähettää niitä ruumisarkun mallisia lennokkejaan ja ohjaa lennonjohosta käsin. Lentäs kuulemma tuhansia kilometrejä, mutta tähän päälle ne vaan tullee. Lehmät ei lypsä. Mutta mää kaivoin ladon alta isävainaan tykin ja panin sen vanteen päälle pyörimään. Ammus räjähtää, ku se on tarpeeksi lähellä. Niitä tullee aina kaks, ja vähintään toinen pittää saaha alas, muuten Vaalaan sattaa propagandaa. Mun silimät ei ennää riitä, mutta sulla on nuoret."
const KYSYMYS_TYTTI := "Loppuuko se sota Utajärven kans ikinä?"
const TYTTI := "Santun ja Vilin serkku Tytti on ehdolla Vaalan kunnanjohtajaksi, ja se on liennyttämässä välejä utajärvisiin. Käy siellä kahavilla ja puhhuu, että Vaala vois vaihtaa Kainuusta Pohojois-Pohojanmaahan, niin nekki leppys. Hyvä tyttö se on. Mutta tykki on rasvattu, ennen ku sopimus on paperilla."
const VALINTA := "Lähetään tiputtamaan lennokit!"
const MOITE := "Vaalasta soiteltiin koko ilta. K-Marketin piha oli täynnä Utajärven lehtisiä, Niska takasin ja sitä rataa. Sata vuotta samaa sotaa. Eikö Kaisualla enää osata ampua, ne kysy. Tänään uuestaan."
const LASKUT := ["Utajärveltä tuli lasku: %d lennokkia ja yks henkinen kärsimys. Maksoin perunoina.",
	"Utajärviset kävi hakemassa romunsa ämpärissä. Emäntä keitti kahvit, ja nyt ne tietää, missä pyykkinaru menee.",
	"Utajärveltä soitettiin. Sanoin, että ukkosta on ollu liikkeellä."]

var k: Node3D  # kaisua.gd
var tykki := {}
var peli: Node3D
var _koneet: Array = []
var _t := 0.0
var _palkinto: Node3D


func _st() -> Dictionary:
	return k.tila.lennokki


func auki() -> bool:
	return str(_st().get("tila", "")) == "auki"


func torjuttu_tanaan() -> bool:
	return int(_st().get("paiva", -1)) == k.day


func lentoaika() -> bool:
	return k.clock_min >= AIKA.x and k.clock_min < AIKA.y and not k.raining()


## Lentävätkö lennokit pihan yllä (isännän uusi puheenaihe ja lennokit taivaalla).
func porraa() -> bool:
	return k.tila.talked and lentoaika() and not torjuttu_tanaan() and peli == null


func setup(kaisua: Node3D) -> void:
	k = kaisua
	paivita()


## Laite pellon laitaan, kun isäntä on esitellyt sen, ja ensimmäisen torjunnan jälkeen yksi lennokki konevajan päätyyn.
func paivita() -> void:
	if auki() and tykki.is_empty():
		tykki = Tykki.luo(self)
		var r: Node3D = tykki.root
		r.position = PAIKKA
		r.position.y = _tasanne()
		var d := KOHTI - Vector2(PAIKKA.x, PAIKKA.z)
		r.rotation.y = atan2(-d.x, -d.y)
		tykki.korotus.rotation.x = 0.25
		var body := StaticBody3D.new()
		r.add_child(body)
		body.add_child(B.box_shape(Vector3(2.2, 1.5, 2.1), Vector3(0, 0.75, 0)))
		body.add_child(B.box_shape(Vector3(0.5, 0.9, 1.1), Vector3(-1.62, 0.45, 0.45)))
		body.add_child(B.box_shape(Vector3(0.62, 0.45, 0.88), Vector3(1.62, 0.22, 0.1)))
	if int(_st().get("yht", 0)) > 0 and _palkinto == null and not k._konevaja.is_empty():
		var m := Malli.luo(k._konevaja.root, 1)
		_palkinto = m.root
		# Konevajan päädyn ulkoseinälle nokka alas ja vatsa ulospäin, kuten se putosi (päädyt ovat x = ±7,0).
		_palkinto.position = Vector3(7.0 + 0.33, 1.78, 0.0)
		_palkinto.basis = (Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0)).scaled(Vector3.ONE * 0.58)


## Laitteen alla korkein maa (pölkyt eivät saa jäädä maan sisään), rinteessä pölkky hieman irti alarinteen puolella.
func _tasanne() -> float:
	var y := -INF
	for x: float in [-1.1, 0.0, 1.1]:
		for z: float in [-0.8, 0.0, 0.8]:
			y = maxf(y, k._gy(PAIKKA.x + x, PAIKKA.z + z))
	return y - 0.03


func _process(delta: float) -> void:
	if k == null or not k.built:
		return
	var cam := get_viewport().get_camera_3d()
	var lahella := cam != null and cam.global_position.distance_to(k.to_global(k.site.yard)) < NAKYY_R
	if not (porraa() and lahella):
		if not _koneet.is_empty():
			for m: Dictionary in _koneet:
				(m.root as Node3D).queue_free()
			_koneet.clear()
		return
	if _koneet.is_empty():
		for i in 2:
			var m := Malli.luo(self, i + 1)
			(m.root as Node3D).scale = Vector3.ONE * Peli.KOKO
			var a: AudioStreamPlayer3D = Sfx.loop_on(m.root, "suihku", -3.0)
			a.pitch_scale = 1.0 + i * 0.07
			a.max_distance = 420.0
			a.unit_size = 40.0
			_koneet.append(m)
	_t += delta
	for i in _koneet.size():
		var m: Dictionary = _koneet[i]
		var p := rata(i, _t)
		var v := rata(i, _t + 0.05) - p
		if v.length() > 5.0:
			continue  # linjan vaihto kaukana
		(m.root as Node3D).position = p
		(m.root as Node3D).basis = (Basis.looking_at(v.normalized(), Vector3.UP) * Basis(Vector3.FORWARD, sin(_t * 0.8 + i) * 0.05)).scaled(Vector3.ONE * Peli.KOKO)


## Ylilennon rata tilan kehyksessä: suora linja pihan ja Kotipellon yli 130–148 m:n korkeudella, päissä kääntö näkymättömissä
## (320 m:n päässä) ja paluu viereistä linjaa.
func rata(i: int, t: float) -> Vector3:
	var s := (t * (21.0 + i * 3.0) + i * 260.0) / 640.0
	var u := fposmod(s, 1.0) - 0.5
	var takaisin := int(floorf(s)) % 2 != 0
	var d := Vector2(0.94, -0.34) * (-1.0 if takaisin else 1.0)
	var p := Vector2(-178.0, 70.0) + Vector2(0.34, 0.94) * (i * 34.0 + (22.0 if takaisin else -14.0)) + d * u * 640.0
	return Vector3(p.x, k._gy(k.site.yard.x, k.site.yard.z) + 130.0 + i * 18.0, p.y)


## Tykin luona jalan: vihje ja E. Palauttaa vihjeen ("" = ei lähellä).
func logic(p: Vector3, e: bool) -> String:
	if tykki.is_empty() or Vector2(p.x - PAIKKA.x, p.z - PAIKKA.z).length() > 3.4:
		return ""
	var este := este_nyt()
	if este != "":
		return "Lennokkitykki: " + este
	if e:
		k.progress.emit("lennokki_peli")
	return "%s Lennokkitykin istuimelle (lennokit alas)" % Settings.cap("interact")


## Syy, miksi torjunta ei onnistu nyt ("" = onnistuu).
func este_nyt() -> String:
	if torjuttu_tanaan():
		return "tänään on jo torjuttu"
	if k.raining():
		return "sateella utajärviset ei lennätä"
	if not lentoaika():
		return "utajärviset lennättää päivällä (9–21)"
	return ""


func talk_hello() -> String:
	if bool(_st().get("moite", false)) and not torjuttu_tanaan():
		_st().moite = false
		return MOITE
	if int(_st().get("lasku", 0)) > 0 and not torjuttu_tanaan():
		var n := int(_st().lasku)
		_st().lasku = 0
		var i := int(_st().get("laskuja", 0))
		_st().laskuja = i + 1
		var t: String = LASKUT[i % LASKUT.size()]
		return t % n if t.contains("%d") else t
	return ""


func talk_options(o: Array) -> void:
	if not k.tila.talked:
		return
	if not auki():
		if lentoaika():
			o.append(["lennokki_kysy", KYSYMYS, true, "", true])
		return
	o.append(["lennokki_tytti", KYSYMYS_TYTTI, true, "", not bool(_st().get("tytti", false))])
	var este := este_nyt()
	o.append(["lennokki", VALINTA, este == "", este, este == "" and int(_st().get("yht", 0)) == 0])


func talk_choose(id: String) -> String:
	if id == "lennokki_kysy":
		if not auki():
			_st().tila = "auki"
			k.progress.emit("lennokki_alku")
			paivita()
		return ESITTELY
	if id == "lennokki_tytti":
		_st().tytti = true
		return TYTTI
	if este_nyt() != "":
		return "Ei nyt: %s." % este_nyt()
	k.progress.emit("lennokki_peli")
	return "Hyvä! Mää huuan, minne ne mennee."


## Peli käyntiin tykin paikalla (main.gd _lennokki_peli).
func aloita(player_look: Dictionary, drunk: float) -> Node3D:
	paivita()
	var g := Peli.new()
	g.tykki = tykki
	g.isanta_look = k.site.isanta_look
	g.player_look = player_look
	g.drunk = drunk
	g.siemen = k.day
	g.ground = Callable(k, "_gy")
	if not k.pellot.is_empty():
		g.pelto = k.pellot[0].poly  # Kotipelto: syöksyt päättyvät tänne
	g.transform = (tykki.root as Node3D).transform
	peli = g
	add_child(g)
	return g


## Tulos kirjaan. Palauttaa palkkion (mk).
func tulos(res: Dictionary) -> float:
	peli = null
	var n: int = res.pudotetut
	var st := _st()
	if bool(res.quit) and n == 0 and not bool(res.get("ohi", false)):
		return 0.0  # keskeytetty ennen kuin yksikään pääsi yli: saa yrittää uudelleen samana päivänä
	st.paiva = k.day
	st.paras = maxi(int(st.get("paras", 0)), n)
	st.yht = int(st.get("yht", 0)) + n
	st.lasku = n
	st.vaalassa = int(res.yht) - n
	st.moite = n == 0
	st.tipahti = false
	paivita()
	if n >= RIITTAA:
		k.progress.emit("lennokki")
	return n * PALKKA + (BONUS if n >= int(res.yht) else 0.0)
