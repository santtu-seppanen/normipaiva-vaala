extends Node3D
## Hotelli-Ravintola Siitarin baari sisältä (erillinen tasku kuten mökin tupa): pitkä baaritiski pullohyllyineen
## ja baarimikko, karaokelava ruutuineen ja tanssilattia, pöydät, pajatso ja jukeboksi. Asiakkaina romaniseurue
## (naisilla perinteiset samettihameet ja pitsipuserot, miehillä tummat puvut; välillä joku heistä laulaa
## karaokea), pari paikallista korttipelissä ja naapurin Sinikka baaritiskillä.
## Kävely player_walker.gd:llä ylhäältä kuvattuna. Toiminnot ilmoitetaan acted-signaalilla (valikot, karaoke,
## Sinikka main.gd:ssä), ulko-ovelta exited (mopolla, tai jalan, jos mopo jäi muualle).
## Paikallinen +X = ulko-ovi ja parkkipaikka, -Z = baaritiski takaseinällä, +Z = tien puoli (kamera).
## Hotelli (HOTEL, samassa taskussa, mutta Vaalassa oma rakennus ravintolan takana): vastaanotto, käytävän ovet ja
## huone 12, jossa Dingo-yhtye kiertueellaan hajottaa hotellihuonetta (tuoli lentää, telkkari lattialla, patja
## seinää vasten). Sisään vain hotellin omasta ovesta (main.gd "hotelli"), baarista ei ole käyntiä hotelliin.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Juomalasit := preload("res://scripts/juomalasit.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Soittimet := preload("res://scripts/soittimet.gd")

const HALF := Vector2(8.0, 5.5)
const WALL_H := 3.0
const SISA := Vector2(7.9, 5.4)  # salin seinien sisäpinnat
const STAGE := Rect2(-8.0, 1.2, 3.6, 4.3)  # karaokelava vasemmassa etunurkassa
const DANCE := Vector3(-2.6, 0, 3.2)       # tanssilattian keskikohta lavan edessä
## Toimintopisteet: id -> [paikka, vihje]. Sinikan paikka päivittyy (tanssilattialla eri kohdassa).
var spot := ""  # lähin toimintopiste (main.gd näyttää puhuttaville puhevihjeen)
## Lauantaina pajatsolla Utajärviset (main.gd asettaa ennen enter-kutsua): pelaavat, kiroilevat ja haastavat
## riitaa; pajatsolla E avaa riidan (main.gd), tappelu Siitarin pihalla (fight.gd).
var raahe_on := false
var _raahe: Array[Node3D] = []
var _raahe_t := 4.0
## Hedelmäpelillä pelaa romaniseurueen kaksi jäsentä joka käynnillä. Vuoron saa kysymällä (main.gd), jolloin he
## siirtyvät tanssilattian laitaan juttelemaan, ja kone on vapaa.
var hedelma_busy := true
var _hedelma: Array[Node3D] = []
const HEDELMA_LINES := ["Kirsikka, kirsikka... ja sitruuna. Voi että!", "Lukitse ne kaks kelloa, Elsa!",
	"Tänään tää kone on ollu nuuka.", "Vielä yks kierros, sitten mennään laulamaan."]
const HEDELMA_AT := [[Vector3(1.4, 0, -4.35), Vector3(0, 0, -1)], [Vector3(2.15, 0, -4.05), Vector3(-0.8, 0, -0.6)]]
const HEDELMA_AWAY := [[Vector3(0.9, 0, 2.3), Vector3(1, 0, 0.2)], [Vector3(1.0, 0, 3.2), Vector3(1, 0, -0.2)]]
const RAAHE_LINES := ["Perkele, taas meni ohi!", "Tää kone on viritetty, sanon mää!", "Mitä sää siinä tuijotat?",
	"Ei oo sun vuoro, äijä. Me pelataan tätä koko ilta.", "Utajärvellä on paremmat pajatsot.", "Anna sitä kolikkoa, Make!",
	"Sata vuotta on soittu Vaalaa vastaan, eikä lopu tähän iltaan!", "Niska veitte, pajatsoa ette vie!"]
var spots := {
	"ovi": [Vector3(7.2, 0, 3.4), "[E] Ulos"],
	"tiski": [Vector3(-4.2, 0, -3.3), "[E] Tilaa baaritiskiltä"],
	"karaoke": [Vector3(-4.0, 0, 2.2), "[E] Laula karaokea (2 mk)"],
	"sinikka": [Vector3(-0.6, 0, -3.3), "[E] Sinikka baaritiskillä"],
	"seurue": [Vector3(2.6, 0, 1.3), "[E] Juttele pöytäseurueen kanssa"],
	"pajatso": [Vector3(6.6, 0, -4.2), "[E] Pelaa pajatsoa (1 mk)"],
	"hedelmapeli": [Vector3(1.4, 0, -4.2), "[E] Pelaa hedelmäpeliä (1 mk)"],
	"kortit": [Vector3(3.6, 0, -1.2), "[E] Katso korttipeliä"],
	"pitsa": [Vector3(0.6, 0, -1.25), "[E] Siitarin pitsahaaste: perhepitsa puolessatoista minuutissa (voittaja syö ilmaiseksi, muuten 16 mk)"],
	"jukeboksi": [Vector3(4.4, 0, -4.2), "[E] Jukeboksi: toivo biisi (50 snt)"],
	"tv": [Vector3(5.9, 0, -1.4), "[E] Telkkari: lottoarvonta lauantaisin klo 20.45"],
	"hotelli_ovi": [HOTEL + Vector3(8.2, 0, 3.4), "[E] Ulos"],
	"vastaanotto": [HOTEL + Vector3(5.6, 0, -2.4), "[E] Vastaanoton tiski"],
	"dingo": [HOTEL + Vector3(-4.2, 0, 1.6), "[E] Huone 12: Dingo"],
}
## Hotellin puoli: alueen keskipiste taskussa ja puolikoko. Väliseinä x = -0,5 (oviaukko z 2,4–4,2)
## erottaa vastaanoton ja käytävän (oikea, ulko-ovi +X-päädyssä) huoneesta 12 (vasen). Piirto peilattu (_hp).
const HOTEL := Vector3(0, 0, -30)
const HOTEL_HALF := Vector2(9.0, 6.0)
const DINGO_LINES := ["Pori ei kestäny meitä, ei kestä Vaalakaan!", "Huonepalvelu! Lisää kaljaa ja uus telkkari!",
	"Kiertue jatkuu huomenna Kajaaniin. Jos bussi lähtee.", "Tää huone oli valmiiks rikki. Ihan totta.",
	"Rock'n'roll, Vaala!", "Ei me sitä telkkaria heitetty. Se lensi itte.", "Kuka vei mun kampauksen? Ai se on tässä.",
	"Kaheksankymmentäluku ei loppunu, se vaan muutti hotelliin."]
const RECEPTION_LINES := ["Huone kakstoista. Taas.", "Ne maksaa käteisellä ja etukäteen. Ei voi mitään.",
	"Mää en mene sinne. Viimeks lensi lamppu.", "Kahvia? Mää tarviin itte."]
const SEURUE_LINES := [
	"Istu vaan! Mistäs päin sitä ollaan?", "Paapelista mopolla? Sehän on ihan tuossa lähellä.",
	"Täällä on karaokessa hyvä äänentoisto. Laula sinäkin jotain!", "Meillä on serkun synttärit, tultiin koko porukalla.",
	"Oulujoen rannalla on kaunista näin iltaisin.", "Kahvia ja pullaa, se on parasta.",
	"Siitarissa on aina hyvä tunnelma, kun joku laulaa.", "Onko Santtu mökillä? Kannattaa soittaa sille välillä!",
]
const SINGER_LINES := ["♪ Vaalan illassa joki virtaa hiljaa... ♪", "♪ Sä olit mun kesäni ja syksyni myös... ♪",
	"♪ Mopolla kotiin kuutamossa... ♪", "♪ Tanssi kanssani vielä kerran... ♪"]
const BARTENDER_LINES := ["Mitäs laitetaan?", "Karaoke alkaa kun joku uskaltaa.", "Sinikka käy täällä joka viikko.",
	"Mopo on hyvässä turvassa ikkunan alla.", "Pajatso antaa joskus. Harvoin, mutta joskus."]
const CARD_LINES := ["\"Tuplaan!\"", "\"Ässä! Kuka jakoi tän?\"", "\"Hertta on valttia.\"", "\"Vielä yksi jako, sitten kotiin.\""]

signal exited
signal acted(kind: String)

var active := false
var busy := false
## Telkkari seinätelineessä oven puoleisella seinällä (lottoarvonta, lotto_arvonta.gd): kuvaruutu ja sen keskipiste.
const TV_POS := Vector3(7.55, 2.15, -1.4)  # telkkarin keskipiste (takaosa seinässä x 7,96); ruutu katsoo -X:ään (saliin)
var tv_screen: MeshInstance3D
var tv_hint := ""  # main.gd asettaa (lauantaina arvonta, muuten ohjelmaa)
var walker: CharacterBody3D
var hint := ""
var sinikka_dancing := false
var bar_closed := false  # aukioloajat (main.gd): hotellin puolelta ei pääse kiinni olevaan ravintolaan
var _enter_frame := -1

var _bartender: Node3D
var _sinikka: Node3D
var _seurue: Array[Node3D] = []
var _singer: Node3D
var _cardplayers: Array[Node3D] = []
var _bubbles := {}  # hahmo -> [Label3D, aika]
var _screen: Label3D
var _lights: Array[OmniLight3D] = []
var _disco: MeshInstance3D
var hurma := 0.0  # karaoken hurmos 0..1 (laulu_game.gd): lavavalot ja peilipallo
var _sing_t := 8.0
var _singing := 0.0
var _chat_t := 6.0
var _dance_t := 0.0
var _t := 0.0


## Rakennetaan vasta ensimmäisellä käynnillä (ensure_built): baari, lava, väki ja hotelli veivät käynnistyksestä 0,17 s.
var built := false


func ensure_built() -> void:
	if built:
		return
	built = true
	_build_room()
	_build_bar()
	_build_tv()
	_build_stage()
	_build_tables()
	S.yhdista(self)
	_build_pitsa_taulu()
	_build_people()
	_build_hotel()
	walker = Walker.new()
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0), Rect2(Vector2(HOTEL.x, HOTEL.z) - HOTEL_HALF, HOTEL_HALF * 2.0)]  # oviaukoista ei ulos
	add_child(walker)


var tervehdys := "Iltaa!"  # main.gd antaa kellon mukaan (kellon_mukaan)


func enter() -> void:
	ensure_built()
	S.paivita_taivas(_ikkunat, S.kello_min(self))
	S.aseta_kello(_kello_vaala, S.kello_min(self))
	S.aseta_kello(_kello_ny, S.kello_min(self) + 1020.0)  # New York 7 h jäljessä
	_apply_raahe()
	_place_hedelma(true)
	active = true
	_enter_frame = Engine.get_process_frames()
	walker.position = spots.ovi[0] + Vector3(-1.2, 0, 0)
	walker.rotation.y = B.yaw_to(Vector3(1, 0, 0))
	walker.activate()
	say(_bartender, tervehdys + " Tervetuloa Siitariin.")


## Utajärviset pajatson ääreen tai pois (raahe_on).
func _apply_raahe() -> void:
	if raahe_on and _raahe.is_empty():
		var spots_r := [[Vector3(6.6, 0, -4.05), Vector3(0, 0, -1)], [Vector3(7.6, 0, -3.5), Vector3(-0.8, 0, -0.6)]]
		for i in 2:
			var c := Looks.make(self, Looks.RAAHEN_JATKAT[i])
			c.position = spots_r[i][0]
			c.rotation.y = B.yaw_to(spots_r[i][1])
			c.play("Idle" if i == 0 else "Idle_Talking", 0.0)
			_add_bubble(c)
			var body := StaticBody3D.new()
			body.position = spots_r[i][0]
			body.add_child(B.capsule_shape(0.3, 1.8))
			c.add_child(body)
			body.top_level = true
			_raahe.append(c)
	elif not raahe_on:
		for c in _raahe:
			_bubbles.erase(c)
			c.queue_free()
		_raahe.clear()


func raahe_say(text: String, who := 0) -> void:
	if who < _raahe.size():
		say(_raahe[who], text, 3.5)


## Tappelun jälkeen utajärviset lähtevät (hävisivät) tai jäävät pelaamaan (voittivat).
func raahe_leave() -> void:
	raahe_on = false
	_apply_raahe()


## Hedelmäpelin pelaajat koneelle (busy) tai juttelemaan tanssilattian laitaan.
func _place_hedelma(busy_now: bool) -> void:
	hedelma_busy = busy_now
	var at: Array = HEDELMA_AT if busy_now else HEDELMA_AWAY
	for i in _hedelma.size():
		var c := _hedelma[i]
		c.position = at[i][0]
		c.rotation.y = B.yaw_to(at[i][1])
		c.play("Idle" if busy_now and i == 0 else "Idle_Talking", 0.3)
		(c.get_meta("body") as Node3D).position = at[i][0]


## Hedelmäpelin mies (tappeli pihalla) palaa seurueen luo: kone jää vapaaksi.
func hedelma_leave() -> void:
	_place_hedelma(false)


func hedelma_say(text: String, who := 0) -> void:
	if who < _hedelma.size():
		say(_hedelma[who], text, 3.5)


## Seurue antaa vuoron: pelaajat siirtyvät pois koneelta.
func hedelma_free() -> void:
	_place_hedelma(false)


## Hotellin ulko-ovelta suoraan vastaanottoon.
func enter_hotel() -> void:
	enter()
	walker.position = spots.hotelli_ovi[0] + Vector3(-1.2, 0, 0)
	walker.rotation.y = B.yaw_to(Vector3(-1, 0, 0))
	say(_receptionist, "Tervetuloa Hotelli Siitariin. Huoneet on täynnä. Kiitos vaan Dingolle.")


func in_hotel() -> bool:
	return walker != null and walker.position.z < HOTEL.z + HOTEL_HALF.y + 2.0


## Telkkari huoneessa (on) tai jo pihalla (main.gd _dingo_tv_day).
func tv_huoneessa(on: bool) -> void:
	_tv.visible = on


## Pelaajan apu bändille: telkkari ikkunasta kaksin Dingon kanssa (telkkarin_heitto.gd). Odota (await) loppuun.
func throw_tv() -> void:
	heitto = Heitto.new()
	add_child(heitto)
	_tv.visible = true
	_band_t = 9.0  # tuoli ei lennä samaan aikaan
	var alku := _tv.transform
	await heitto.heita(_tv, walker._body, _band[0], _hp(Vector3(6.0, 1.75, -HUONE.y)), func(t: String) -> void:
		say(_band[0], t, 0.7))
	_band[0].play("Dance", 0.3)
	_tv.transform = alku


func leave() -> void:
	active = false
	if not built:
		return
	walker.controls_enabled = false
	sinikka_dancing = false
	_place_sinikka()


## Salin väki ei puhu välikohtauksen päälle (tupari_kohtaus.gd).
var hiljaa := false:
	set(on):
		hiljaa = on
		for who: Node3D in _bubbles:
			(_bubbles[who] as Label3D).text = ""


## Sinikka baaritiskin toiseen päähän, ettei hän seiso vapaan pöydän lähikuvan taustalla (tupari_kohtaus.gd).
func sinikka_syrjaan(on: bool) -> void:
	_place_sinikka()
	if on:
		_sinikka.position.x = -5.6


func say(who: Node3D, text: String, t := 3.2) -> void:
	if hiljaa:
		return
	var b: Label3D = _bubbles[who]
	b.text = text
	b.set_meta("t", t)
	if who == _singer and _singing > 0.0:
		return
	if who in _seurue or who in _cardplayers:
		who.play("Sitting_Talking", 0.3)
	elif not (who == _sinikka and sinikka_dancing):
		who.play("Idle_Talking", 0.3)



func bartender_say(text: String) -> void:
	say(_bartender, text)


const TANSSIVALI := 0.45  # puolet parin välistä (0,9 m kuten lavatansseissa; 1,4 m oli kuin kaksi eri tanssijaa, V-756)


## Tanssi Sinikan kanssa tanssilattialla: molemmat tanssivat hetken, sitten takaisin tiskille.
func dance_with_sinikka(seconds: float) -> void:
	sinikka_dancing = true
	_dance_t = seconds
	_sinikka.position = DANCE + Vector3(TANSSIVALI, 0, 0)
	_sinikka.rotation.y = B.yaw_to(Vector3(-1, 0, 0))
	_sinikka.play("Dance", 0.3)
	walker.controls_enabled = false
	walker.position = DANCE + Vector3(-TANSSIVALI, 0, 0)
	walker.rotation.y = B.yaw_to(Vector3(1, 0, 0))  # kasvot Sinikkaan päin
	walker.liike = "Dance"
	busy = true


func _place_sinikka() -> void:
	_sinikka.position = Vector3(-0.6, 0, -2.6)
	_sinikka.rotation.y = B.yaw_to(Vector3(0.3, 0, 1))
	_sinikka.play("Idle", 0.3)


func _process(delta: float) -> void:
	if not built:
		return
	_t += delta
	for who in _bubbles:
		var b: Label3D = _bubbles[who]
		if b.text == "":
			continue
		var left: float = b.get_meta("t") - delta
		b.set_meta("t", left)
		if left <= 0.0:
			b.text = ""
			if who == _sinikka and sinikka_dancing:
				continue
			if who in _seurue or who in _cardplayers:
				who.play("Sitting_Idle", 0.3)
			elif not (who == _singer and _singing > 0.0):
				who.play("Idle", 0.3)
	# Utajärviset kiroilevat pajatsolle ja huutelevat (lauantaisin).
	if not _raahe.is_empty():
		_raahe_t -= delta
		if _raahe_t <= 0.0:
			_raahe_t = randf_range(6.0, 11.0)
			raahe_say(RAAHE_LINES.pick_random(), randi() % _raahe.size())
	if hedelma_busy and not busy and randf() < delta / 9.0:
		hedelma_say(HEDELMA_LINES.pick_random(), randi() % _hedelma.size())
	# Karaokeruutu ja valot sykkivät, discopallo pyörii.
	_disco.rotation.y += delta * (0.8 + 2.4 * hurma)
	for i in _lights.size():
		_lights[i].light_energy = 0.9 + 0.6 * maxf(sin(_t * 3.0 + i * 2.1), 0.0) + 2.0 * hurma * maxf(sin(_t * 8.5 + i * 2.1), 0.0)
	# Seurueen laulaja käy välillä lavalla, kun pelaaja ei laula.
	if not busy:
		_sing_t -= delta
		if _singing > 0.0:
			_singing -= delta
			if _singing <= 0.0:
				_laulaja_istumaan()
		elif _sing_t <= 0.0:
			_sing_t = randf_range(25.0, 40.0)
			_singing = 9.0
			_singer.clear_ik()
			_singer.position = Vector3(-6.0, 0.35, 3.0)
			_singer.rotation.y = B.yaw_to(Vector3(1, 0, 0.3))
			_singer.play("Idle_Talking", 0.3)
			var line: String = SINGER_LINES.pick_random()
			say(_singer, line, 8.5)
			_screen.text = line.replace("♪ ", "").replace(" ♪", "")
	if sinikka_dancing:
		_dance_t -= delta
		if _dance_t <= 0.0:
			sinikka_dancing = false
			busy = false
			_place_sinikka()
			walker.controls_enabled = active
			walker.liike = ""
			acted.emit("tanssi_loppu")
	_band_tick(delta)
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	_chat_t -= delta
	if _chat_t <= 0.0 and in_hotel():
		_chat_t = randf_range(6.0, 11.0)
		if randi() % 4 == 0:
			say(_receptionist, RECEPTION_LINES.pick_random())
		else:
			say(_band.pick_random(), DINGO_LINES.pick_random())
	elif _chat_t <= 0.0:
		_chat_t = randf_range(10.0, 18.0)
		match randi() % 3:
			0:
				say(_seurue.pick_random(), SEURUE_LINES.pick_random())
			1:
				say(_cardplayers.pick_random(), CARD_LINES.pick_random())
			_:
				say(_bartender, BARTENDER_LINES.pick_random())
	var p := walker.position
	var best := ""
	var bd := 1.4
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	hint = ""
	spot = best
	if best == "":
		return
	hint = spots[best][1]
	if best == "tv" and tv_hint != "":
		hint = tv_hint
	if best == "pajatso" and raahe_on:
		hint = "[E] Utajärviset pajatsolla: \"Ei oo sun vuoro, äijä!\""
	if best == "hedelmapeli" and hedelma_busy:
		hint = "[E] Seurue pelaa hedelmäpeliä: kysy vuoroa"
	if not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	match best:
		"ovi":
			exited.emit()
		"seurue":
			say(_seurue.pick_random(), SEURUE_LINES.pick_random())
		"kortit":
			say(_cardplayers.pick_random(), CARD_LINES.pick_random())
		"hotelli_ovi":
			exited.emit()
		_:
			acted.emit(best)


## Valikosta palatessa sama E-painallus ei saa avata uutta toimintoa.
func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


## Karaokeruudun teksti (karaoke_game.gd päivittää laulaessa).
func set_screen(text: String) -> void:
	if _screen != null:
		_screen.text = text


## Pelaaja lavalle mikin taakse (karaoke).
func to_stage() -> void:
	busy = true
	walker.controls_enabled = false
	walker.set_physics_process(false)  # kävelyn fysiikka painaisi laulajan lattian tasoon lavan sisään
	walker.position = Vector3(-6.0, 0.35, 3.0)
	walker._update_camera()
	walker.rotation.y = B.yaw_to(Vector3(1, 0, 0))  # mikkiteline on laulajan +X-puolella
	walker._body.play("Idle", 0.2)
	_laulaja_istumaan()


## Seurueen laulaja heti omalle tuolilleen: laulun aikana busy pysäyttää laskurin, joten hän jäisi pelaajan sisään (#384).
func _laulaja_istumaan() -> void:
	if _singer.position.x < STAGE.end.x:
		if _bubbles.has(_singer):
			(_bubbles[_singer] as Label3D).text = ""
		_singer.play("Sitting_Idle", 0.0)
		_sit(_singer)
		_screen.text = "KARAOKE\nValitse biisi"
	_singing = 0.0


## Laulupelin (laulu_game.gd) näyttämö: laulajan paikka, katto kuvan ajaksi ([koko, paikka, tummennus]), laulajan kuva ja
## kuva saliin ([kamera, katse, fov]) ja karaokeruutu. Lavalla olevat muut kääntyvät hekin saliin päin.
func laulu_paikka() -> Dictionary:
	for c: Node3D in lavalla + ([helena] if _helena_lavalla and helena != null else []):
		c.rotation.y = B.yaw_to(Vector3(1, 0, -0.15))
	return {"kohta": Vector3(-6.12, 0.35, 3.0), "mikki": Vector3(-5.5, 0, 3.0), "ruutu": _screen, "huuto": "SIITARI RAIKUU!",
		"kuoro": [helena] if _helena_lavalla and helena != null else [],
		"katto": [[Vector3(16.2, 0.1, 11.2), Vector3(0, 3.05, 0), 0.0], [Vector3(16.2, 2.5, 0.1), Vector3(0, 1.8, 5.55), 0.3]],
		"kuva": [Vector3(-3.6, 1.95, 4.45), Vector3(-5.95, 1.42, 3.05), 40.0],
		"sali": [Vector3(-7.3, 2.35, 4.35), Vector3(-1.6, 0.35, 0.6), 58.0]}


## Yleisö mukaan karaoken hurmokseen (laulu_game.gd) tai takaisin paikoilleen: Sinikka tanssii, pöydät huutavat.
func yleiso_mukana(on: bool) -> void:
	_sinikka.play("Dance" if on else "Idle", 0.3)
	if on:
		say(_seurue[0], "Anna mennä!")
		say(_cardplayers[0], "Kortit pois, nyt lauletaan!")


func from_stage(cheer: bool, quiet := false) -> void:
	busy = false
	_sinikka.play("Idle", 0.3)
	hurma = 0.0
	walker.set_physics_process(true)
	walker.position = spots.karaoke[0]
	walker.controls_enabled = active
	_screen.text = "KARAOKE\nValitse biisi"
	if quiet:  # ei laulettu (valikosta pois)
		return
	if cheer:
		for s in _seurue:
			s.play("Sitting_Talking", 0.2)
		say(_seurue[0], "Bravo! Vielä toinen!")
		say(_sinikka, "Ihana ääni... laula mulle joskus uudestaan.")
	else:
		say(_cardplayers[0], "Korvat soi vieläkin.")


# --- Rakennus ---------------------------------------------------------------------

var _ikkunat: Array[Node3D] = []  # taivas ikkunoissa kellon mukaan


## Sali: lakattu lankkulattia ja shakkiruutuinen tanssilattia, alaosassa tumma puupaneeli ja yllä savun tummentama tapetti, ikkunat
## päädyssä, lasinen ulko-ovi ja seinillä taulut, tikkataulu ja tarjoukset.
func _build_room() -> void:
	var puu := Color(0.36, 0.2, 0.11)
	var seina := K.tapetti(Color(0.66, 0.47, 0.28), Color(0.52, 0.31, 0.17), Color(0.75, 0.58, 0.36), 0, 0.34, 0.45, 1.15, puu)
	seina.set_shader_parameter("paneeli_laji", 1)
	S.huone(self, SISA, WALL_H, K.lattia(6, Color(0.47, 0.29, 0.16), Color(0.35, 0.2, 0.11), 0.16), seina, {
		"vasen": [[SISA.y - 3.3, SISA.y - 1.7, 1.1, 2.3], [SISA.y - 0.3, SISA.y + 1.3, 1.1, 2.3]],
		"oikea": [[SISA.y + 2.65, SISA.y + 4.15, 0.0, 2.2]]}, puu.darkened(0.25))
	for q: Array in [[Vector2(-SISA.x, -SISA.y), Vector2(SISA.x, -SISA.y)], [Vector2(SISA.x, -SISA.y), Vector2(SISA.x, SISA.y)], [Vector2(-SISA.x, SISA.y), Vector2(-SISA.x, -SISA.y)]]:
		S.lista(self, q[0], q[1], 1.13, 0.06, 0.03, puu.lightened(0.05), [[SISA.y + 2.55, SISA.y + 4.25]] if q[0].x > 0.0 else ([[SISA.y - 1.42, SISA.y + 0.42], [SISA.y + 1.58, SISA.y + 3.42]] if q[1].x < 0.0 else []))
		S.lista(self, q[0], q[1], WALL_H - 0.07, 0.07, 0.04, puu)
	# Tanssilattia: mustavalkoiset laatat puulistoin kehystettynä.
	S.pinta(self, Vector3(4.0, 0.02, 3.2), DANCE + Vector3(0, 0.01, 0), K.lattia(4, Color(0.9, 0.88, 0.83), Color(0.07, 0.07, 0.09), 0.4))
	for sz: float in [-1.0, 1.0]:
		S.puu(self, Vector3(4.12, 0.024, 0.06), DANCE + Vector3(0, 0.012, sz * 1.63), puu)
		S.puu(self, Vector3(0.06, 0.024, 3.2), DANCE + Vector3(sz * 2.03, 0.012, 0), puu)
	for wz: float in [-2.5, 0.5]:
		var ik := S.ikkuna(1.6, 1.2, 2, 1, Color(0.42, 0.25, 0.14), {"lauta_c": puu})
		S.aseta(self, ik, Vector3(-SISA.x, 1.1, wz), Vector3(1, 0, 0))
		_ikkunat.append(ik)
		S.aseta(self, S.verhot(1.6, 1.2, K.kangas(Color(0.5, 0.1, 0.12), 5), 0.1, 0.32, Ravintola.MESSINKI), Vector3(-SISA.x, 1.1, wz), Vector3(1, 0, 0))
	# Ulko-ovi parkkipaikalle.
	var ovi := S.ovi(1.5, 2.2, 2, Color(0.42, 0.25, 0.14), Color(0.42, 0.25, 0.14))
	S.aseta(self, ovi, Vector3(SISA.x, 0, 3.4), Vector3(-1, 0, 0))
	if ovi.has_meta("taivas"):
		_ikkunat.append(ovi)
	S.aseta(self, S.poistumiskyltti(), Vector3(SISA.x, 2.45, 3.4), Vector3(-1, 0, 0))
	S.aseta(self, S.kuramatto(Vector2(1.5, 0.9)), Vector3(SISA.x - 0.55, 0, 3.4), Vector3(-1, 0, 0))
	for wx: float in [-4.5, -0.5, 3.5]:  # tien puolen isojen ikkunoiden laudat matalan seinän päällä
		S.puu(self, Vector3(3.0, 0.035, 0.24), Vector3(wx, 0.618, SISA.y + 0.05), Color(0.5, 0.31, 0.18))
	var sign := B.sign_plate(self, "SIITARI", Color(0.55, 0.05, 0.06), Color(1.0, 0.92, 0.6), 0.7, 90, Color(0.3, 0.02, 0.03), "cooper",
			{"laji": Kyltit.AKRYYLI, "ruuvit": 0.0, "hehku": 0.6})
	sign.position = Vector3(2.5, 2.35, -HALF.y + 0.12)
	_build_lohitaulu(Vector3(5.6, 1.95, -HALF.y + 0.12))
	_build_seinat()
	# Valaistus: lämmin yleisvalo ja värilliset lavavalot.
	for l in [Vector3(-4.0, 2.7, -2.0), Vector3(3.0, 2.7, -2.0), Vector3(3.0, 2.7, 2.5)]:
		var light := OmniLight3D.new()
		light.position = l
		light.omni_range = 9.0
		light.light_energy = 0.7
		light.light_specular = 0.2  # lakattu lattia: ei valopilkkuja
		light.light_color = Color(1.0, 0.85, 0.65)
		add_child(light)
	for c in [Color(1.0, 0.2, 0.5), Color(0.2, 0.5, 1.0), Color(0.3, 1.0, 0.4)]:
		var light := OmniLight3D.new()
		light.position = DANCE + Vector3(randf_range(-2.0, 2.0), 2.6, randf_range(-1.0, 1.0))
		light.omni_range = 5.0
		light.light_color = c
		add_child(light)
		_lights.append(light)
	_disco = Ravintola.peilipallo(0.3)
	_disco.position = DANCE + Vector3(0, 2.7, 0)
	_disco.set_meta("liikkuu", true)
	add_child(_disco)


## Seinien esineet ja oven seinustan penkki.
func _build_seinat() -> void:
	var vas := Vector3(1, 0, 0)
	var oik := Vector3(-1, 0, 0)
	S.aseta(self, Ravintola.tikkataulu(), Vector3(-SISA.x, 1.73, -1.0), vas)
	S.aseta(self, Ravintola.taulu(0, Vector2(0.72, 0.48)), Vector3(-SISA.x, 1.95, -4.52), vas)
	S.aseta(self, Ravintola.neon("KARAOKE", Color(1.0, 0.45, 0.75), Vector2(1.25, 0.3)), Vector3(-SISA.x, 2.66, 0.5), vas)
	S.aseta(self, Ravintola.liitutaulu("TÄNÄÄN", [["Tuoppi", "6,90"], ["Lonkero", "7,20"], ["Perhepitsa", "16,00"], ["Kahvi ja munkki", "3,50"]], Vector2(0.72, 0.86)),
		Vector3(SISA.x, 1.78, -0.05), oik)
	S.aseta(self, Ravintola.taulu(1, Vector2(0.62, 0.44)), Vector3(SISA.x, 1.86, 0.8), oik)
	S.aseta(self, Ravintola.taulu(2, Vector2(0.56, 0.42)), Vector3(SISA.x, 1.86, 1.52), oik)
	S.aseta(self, Ravintola.taulu(3, Vector2(0.6, 0.42)), Vector3(SISA.x, 1.9, -3.2), oik)
	S.aseta(self, S.sahko(1), Vector3(SISA.x, 1.15 + 0.1, 2.42), oik)
	S.aseta(self, S.sammutin(), Vector3(SISA.x, 0.55, 4.55), oik)
	S.aseta(self, S.lattiakasvi(0, 1.35, 4, Color(0.5, 0.3, 0.2)), Vector3(7.45, 0, 5.0))
	for q: Array in [[Vector3(-SISA.x, 1.9, -3.75), vas], [Vector3(SISA.x, 1.95, -2.4), oik], [Vector3(SISA.x, 1.95, 2.12), oik], [Vector3(0.55, 1.95, -SISA.y), Vector3(0, 0, 1)]]:
		S.aseta(self, K.seinalamppu(1), q[0], q[1])
	# Seinäpenkki ja pikkupöytä oven vieressä.
	S.aseta(self, Ravintola.seinapenkki(2.2, Color(0.46, 0.09, 0.1), Color(0.36, 0.2, 0.11), 1.12), Vector3(SISA.x, 0, 0.95), oik)
	var pikku := Ravintola.poyta(0.38, 0.75)
	S.aseta(self, pikku, Vector3(6.72, 0, 0.95))
	var e := S.Era.new()
	Ravintola.tuhkakuppi(e, Vector3(6.6, 0.75, 1.1), 5)
	Ravintola.kahvikuppi(e, Vector3(6.86, 0.75, 0.86), 150.0, Color(0.96, 0.95, 0.92), false)
	e.valmis(self, "Pikkupoyta")
	var lasi := Juomalasit.poytaan(4)
	lasi.position = Vector3(6.62, 0.75, 0.78)
	add_child(lasi)


## Baaritiski takaseinällä: puupaneloitu tiski messinkitangolla, kromijakkarat, hanat ja kassakone, takana peilattu pullohylly, kaapisto ja
## lasiovinen kylmiö.
func _build_bar() -> void:
	var puu := Color(0.34, 0.19, 0.1)
	S.aseta(self, Ravintola.tiski(7.0, 0.8, 1.1, puu, Color(0.22, 0.12, 0.07)), Vector3(-3.5, 0, -3.9))
	var kansi := 1.155
	S.aseta(self, Ravintola.hanat([Color(0.06, 0.06, 0.06), Color(0.85, 0.66, 0.16), Color(0.1, 0.3, 0.62), Color(0.7, 0.08, 0.08)], 0.17), Vector3(-5.35, kansi, -4.0))
	S.aseta(self, S.kassakone(), Vector3(-2.5, kansi, -4.02), Vector3(0, 0, -1))
	for i in 6:
		S.aseta(self, Ravintola.jakkara(Color(0.55, 0.08, 0.08), 0.82), Vector3(-6.4 + i * 1.1, 0, -3.1))
	# Tiskin pikkutavarat: tuhkakupit, lasinaluset, lautasliinateline ja pähkinäpurkki.
	var e := S.Era.new()
	Ravintola.tuhkakuppi(e, Vector3(-3.35, kansi, -3.72), 2)
	Ravintola.tuhkakuppi(e, Vector3(-6.55, kansi, -3.72), 3)
	for i in 6:
		e.lierio(0.047, 0.047, 0.0028, Vector3(-3.75 + i * 0.001, kansi + 0.0015 + i * 0.003, -3.75), [Color(0.85, 0.8, 0.65), Color(0.75, 0.14, 0.1)][i % 2], Vector3(0, i * 30, 0), 20)
	e.laatikko(Vector3(0.14, 0.006, 0.09), Vector3(-1.75, kansi + 0.003, -3.95), Color(0.75, 0.76, 0.78))
	for sz: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.14, 0.1, 0.004), Vector3(-1.75, kansi + 0.05, -3.95 + sz * 0.036), Color(0.75, 0.76, 0.78))
	e.laatikko(Vector3(0.13, 0.12, 0.06), Vector3(-1.75, kansi + 0.066, -3.95), Color(0.96, 0.95, 0.93))
	e.lierio(0.06, 0.06, 0.13, Vector3(-1.35, kansi + 0.065, -4.0), Color(0.72, 0.5, 0.26), Vector3.ZERO, 18)
	e.lierio(0.064, 0.064, 0.03, Vector3(-1.35, kansi + 0.145, -4.0), Color(0.75, 0.1, 0.1), Vector3.ZERO, 18)
	e.laatikko(Vector3(0.09, 0.05, 0.001), Vector3(-1.35, kansi + 0.07, -3.939), Color(0.96, 0.94, 0.85))
	# Tiskin takana: kahvikupit pinossa.
	for i in 6:
		var kp := Vector3(-3.9 + (i % 3) * 0.17, 0.9, -5.18 + (i / 3) * 0.0) + Vector3(0, 0.0 if i < 3 else 0.08, 0)
		Ravintola.kahvikuppi(e, kp, 60.0, Color(0.96, 0.95, 0.92), false)
	e.valmis(self, "Tiskitavarat")
	S.aseta(self, K.kahvinkeitin(), Vector3(-4.6, 0.9, -5.2))
	S.aseta(self, Ravintola.takahylly(6.6, [1.47, 2.02], 1.02, 2.6, puu), Vector3(-3.5, 0, -SISA.y))
	for shelf in 2:
		Juomat.baaririvi(self, Vector3(-6.7, 1.47 + shelf * 0.55, -HALF.y + 0.27), Vector3(-0.3, 1.47 + shelf * 0.55, -HALF.y + 0.27), 0.0, 71 + shelf)
	S.aseta(self, Ravintola.alakaappi(2.0, 0.9, 0.6, true, puu), Vector3(-6.85, 0, -SISA.y))
	S.aseta(self, Ravintola.alakaappi(5.6, 0.9, 0.34, false, puu), Vector3(-3.0, 0, -SISA.y))
	# Pajatso ja jukeboksi oven puolella.
	_build_pajatso(Vector3(6.6, 0, -5.0))
	_build_hedelmapeli(Vector3(1.4, 0, -5.0))
	_build_jukeboksi(Vector3(4.6, 0, -5.0))


## Pajatso minipelin koneen mukaan (pajatso_game.gd, RAY 1966): tiikkikaappi jalustalla, lasin takana tummanpunainen lauta,
## harmaa nauha yhdeksällä raolla, kolikkoputket, voittokouru ja kyljessä laukaisin.
func _build_pajatso(at: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var body := StaticBody3D.new()
	n.add_child(body)
	body.add_child(B.box_shape(Vector3(0.84, 1.75, 0.6), Vector3(0, 0.875, 0)))
	var tiikki := Color(0.5, 0.29, 0.14)
	var metalli := Color(0.74, 0.75, 0.77)
	B.mesh(n, B.boxm(Vector3(0.7, 0.06, 0.46)), Vector3(0, 0.03, 0), Color(0.09, 0.07, 0.06))
	B.mesh(n, B.boxm(Vector3(0.74, 0.64, 0.5)), Vector3(0, 0.38, 0), tiikki.darkened(0.35))  # jalusta: kassan luukku ja lukko
	B.mesh(n, B.boxm(Vector3(0.56, 0.44, 0.012)), Vector3(0, 0.38, 0.254), tiikki.darkened(0.2))
	B.mesh(n, B.cyl(0.018, 0.018, 0.012, 16), Vector3(0.22, 0.42, 0.264), metalli, Vector3(90, 0, 0))
	B.mesh(n, B.boxm(Vector3(0.84, 1.02, 0.4)), Vector3(0, 1.21, 0.02), tiikki.darkened(0.12))
	# Kehys lasin ympärillä: oikea reuna leveämpi (vaihtokone).
	var etu := 0.235
	for q: Array in [[Vector3(0.84, 0.09, 0.05), Vector3(0, 1.675, etu)], [Vector3(0.84, 0.15, 0.05), Vector3(0, 0.775, etu)],
			[Vector3(0.07, 0.76, 0.05), Vector3(-0.385, 1.24, etu)], [Vector3(0.12, 0.76, 0.05), Vector3(0.36, 1.24, etu)]]:
		B.mesh(n, B.boxm(q[0]), q[1], tiikki)
	var x0 := -0.35
	var lev := 0.65
	B.mesh(n, B.boxm(Vector3(lev, 0.76, 0.01)), Vector3(x0 + lev * 0.5, 1.24, 0.222), Color(0.36, 0.06, 0.08))
	B.mesh(n, B.boxm(Vector3(lev, 0.075, 0.012)), Vector3(x0 + lev * 0.5, 1.3, 0.226), Color(0.6, 0.6, 0.58))  # rakonauha
	for i in 9:
		var x := x0 + lev * (0.067 + i * 0.1083)
		B.mesh(n, B.boxm(Vector3(0.02, 0.05, 0.006)), Vector3(x, 1.3, 0.232), Color(0.05, 0.04, 0.04))
		var korkea := 0.07 + 0.035 * ((i * 5) % 7)  # kolikkoputki ja varanto
		B.mesh(n, B.boxm(Vector3(0.03, 0.3, 0.006)), Vector3(x, 1.06, 0.229), Color(0.2, 0.05, 0.06))
		B.mesh(n, B.boxm(Vector3(0.024, korkea, 0.006)), Vector3(x, 0.915 + korkea * 0.5, 0.234), Color(0.82, 0.82, 0.8))
		B.mesh(n, B.sphere(0.006, 8), Vector3(x - 0.016, 1.352, 0.234), metalli)
		B.mesh(n, B.sphere(0.006, 8), Vector3(x + 0.016, 1.352, 0.234), metalli)
	var seiska := B.sign_plate(n, "7:00", Color(0.95, 0.86, 0.5), Color(0.5, 0.06, 0.08), 0.06, 40, Color(0.7, 0.5, 0.2), "naytto", {"ruuvit": 0.0, "kuluma": 0.1})
	Kyltit.skaalaa(seiska, 0.3)
	seiska.position = Vector3(x0 + lev * 0.5, 1.48, 0.232)
	var lasi := B.mesh(n, B.boxm(Vector3(lev, 0.76, 0.004)), Vector3(x0 + lev * 0.5, 1.24, 0.25), Color.WHITE)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.85, 0.92, 0.95, 0.1)
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lm.roughness = 0.05
	lasi.material_override = lm
	lasi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Vaihtokone, kolikkoaukko, voittokouru, maksuvipu ja laukaisin.
	B.mesh(n, B.boxm(Vector3(0.085, 0.2, 0.03)), Vector3(0.36, 1.36, 0.27), metalli)
	B.mesh(n, B.boxm(Vector3(0.012, 0.04, 0.01)), Vector3(0.36, 1.41, 0.288), Color(0.05, 0.05, 0.05))
	B.mesh(n, B.cyl(0.012, 0.012, 0.07, 10), Vector3(0.36, 1.31, 0.3), metalli.darkened(0.3), Vector3(0, 0, 60))
	B.mesh(n, B.boxm(Vector3(0.06, 0.03, 0.04)), Vector3(0.27, 1.68, 0.265), metalli)
	B.mesh(n, B.boxm(Vector3(0.4, 0.07, 0.02)), Vector3(-0.05, 0.775, 0.262), Color(0.08, 0.07, 0.07))
	B.mesh(n, B.boxm(Vector3(0.44, 0.025, 0.09)), Vector3(-0.05, 0.735, 0.295), metalli)
	B.mesh(n, B.cyl(0.014, 0.014, 0.12, 10), Vector3(0.3, 0.79, 0.31), metalli, Vector3(90, 0, 0))
	B.mesh(n, B.sphere(0.026, 14), Vector3(0.3, 0.79, 0.375), Color(0.08, 0.08, 0.09))
	B.mesh(n, B.cyl(0.022, 0.022, 0.05, 16), Vector3(0.435, 1.3, 0.14), metalli, Vector3(0, 0, 90))
	var ps := B.sign_plate(n, "PAJATSO", Color(0.12, 0.1, 0.3), Color(1.0, 0.82, 0.15), 0.14, 40, Color(0.95, 0.8, 0.3), "lihava", {"laji": Kyltit.AKRYYLI, "ruuvit": 0.0})
	Kyltit.skaalaa(ps, 0.7)
	ps.position = Vector3(0, 1.85, 0.2)


## Lohitaulu: täytetty lohi puukilvessä ja messinkilaatta.
func _build_lohitaulu(at: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	B.mesh(n, B.boxm(Vector3(0.98, 0.5, 0.03)), Vector3(0, 0, 0.0), Color(0.3, 0.17, 0.09))
	B.mesh(n, B.boxm(Vector3(0.9, 0.42, 0.012)), Vector3(0, 0, 0.018), Color(0.4, 0.24, 0.13))
	var selka := Color(0.27, 0.33, 0.36)
	var kylki := Color(0.72, 0.75, 0.76)
	var v := B.mesh(n, B.sphere(0.5, 24), Vector3(0.0, 0.055, 0.05), kylki)
	v.scale = Vector3(0.66, 0.17, 0.09)
	var y := B.mesh(n, B.sphere(0.5, 24), Vector3(0.0, 0.074, 0.048), selka)
	y.scale = Vector3(0.65, 0.145, 0.088)
	for sy: float in [-1.0, 1.0]:  # pyrstö
		B.mesh(n, B.boxm(Vector3(0.13, 0.04, 0.012)), Vector3(0.345, 0.058 + sy * 0.03, 0.045), selka, Vector3(0, 0, sy * 38.0))
	B.mesh(n, B.boxm(Vector3(0.09, 0.05, 0.01)), Vector3(-0.02, 0.15, 0.045), selka, Vector3(0, 0, -16))
	B.mesh(n, B.boxm(Vector3(0.03, 0.03, 0.01)), Vector3(0.2, 0.12, 0.045), selka, Vector3(0, 0, -20))
	for x: float in [-0.12, 0.08]:
		B.mesh(n, B.boxm(Vector3(0.08, 0.03, 0.01)), Vector3(x, -0.025, 0.06), selka, Vector3(0, 0, -28))
	B.mesh(n, B.sphere(0.012, 10), Vector3(-0.265, 0.078, 0.082), Color(0.05, 0.05, 0.04))
	B.mesh(n, B.boxm(Vector3(0.09, 0.006, 0.01)), Vector3(-0.3, 0.045, 0.078), Color(0.2, 0.12, 0.12), Vector3(0, 0, 6))
	var laatta := B.sign_plate(n, "OULUJOEN LOHI 1978", Color(0.88, 0.70, 0.36), Color(0.12, 0.07, 0.03), 0.07,
			40, Color(0.5, 0.36, 0.12), "antiikva", {"laji": Kyltit.MESSINKI})
	Kyltit.skaalaa(laatta, 0.26)  # levyn koko tulee fontista (B.sign_plate)
	laatta.position = Vector3(0, -0.145, 0.03)


## Jukeboksi: pähkinäinen runko ja kaareva yläosa, hehkuvat muoviputket reunassa, levyikkuna, biisilista ja kaiuttimen ristikko.
func _build_jukeboksi(at: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var body := StaticBody3D.new()
	n.add_child(body)
	body.add_child(B.box_shape(Vector3(1.0, 1.6, 0.6), Vector3(0, 0.8, 0)))
	var puu := Color(0.33, 0.17, 0.09)
	var kromi := Color(0.8, 0.81, 0.84)
	B.mesh(n, B.boxm(Vector3(0.98, 0.08, 0.6)), Vector3(0, 0.04, 0), Color(0.1, 0.08, 0.07))
	B.mesh(n, B.boxm(Vector3(0.94, 1.04, 0.56)), Vector3(0, 0.6, 0), puu)
	B.mesh(n, B.cyl(0.47, 0.47, 0.56, 40), Vector3(0, 1.12, 0), puu, Vector3(90, 0, 0))
	var hehku := func(c: Color, e: float) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = e
		return m
	var osa := func(mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
		B.mesh(n, mesh, pos, Color.WHITE, rot).material_override = mat
	# Putket: keltainen ja punainen kaari yläosan ympäri ja suorat kyljissä.
	for k in 2:
		var r := 0.43 - k * 0.065
		var m: StandardMaterial3D = hehku.call([Color(1.0, 0.62, 0.12), Color(0.95, 0.16, 0.14)][k], 1.3)
		for sx: float in [-1.0, 1.0]:
			osa.call(B.cyl(0.026, 0.026, 0.8, 12), Vector3(sx * r, 0.72, 0.285), m)
		for i in 14:
			var a0 := PI * i / 14.0
			var a1 := PI * (i + 1) / 14.0
			var p0 := Vector3(cos(a0) * r, 1.12 + sin(a0) * r, 0.285)
			var p1 := Vector3(cos(a1) * r, 1.12 + sin(a1) * r, 0.285)
			osa.call(B.cyl(0.026, 0.026, p0.distance_to(p1) + 0.012, 12), (p0 + p1) * 0.5, m, Vector3(0, 0, rad_to_deg((a0 + a1) * 0.5)))
	# Levyikkuna: valaistu syvennys, levypino ja soiva levy.
	osa.call(B.cyl(0.32, 0.32, 0.02, 40), Vector3(0, 1.12, 0.275), hehku.call(Color(0.98, 0.86, 0.6), 0.45), Vector3(90, 0, 0))
	for i in 9:
		B.mesh(n, B.cyl(0.115, 0.115, 0.004, 24), Vector3(-0.17 + i * 0.022, 1.2, 0.33), Color(0.05, 0.05, 0.06), Vector3(0, 0, 90)).scale = Vector3(1, 1, 0.3)
	B.mesh(n, B.cyl(0.13, 0.13, 0.008, 32), Vector3(0.12, 1.17, 0.3), Color(0.05, 0.05, 0.06), Vector3(72, 0, 0))
	B.mesh(n, B.cyl(0.045, 0.045, 0.01, 24), Vector3(0.12, 1.171, 0.303), Color(0.8, 0.15, 0.12), Vector3(72, 0, 0))
	# Biisilista kahtena palstana ja valintanapit.
	B.mesh(n, B.boxm(Vector3(0.66, 0.2, 0.03)), Vector3(0, 0.94, 0.3), kromi, Vector3(-18, 0, 0))
	for px: float in [-0.155, 0.155]:
		osa.call(B.boxm(Vector3(0.28, 0.15, 0.01)), Vector3(px, 0.945, 0.317), hehku.call(Color(0.96, 0.94, 0.84), 0.35), Vector3(-18, 0, 0))
		for i in 6:
			B.mesh(n, B.boxm(Vector3(0.2, 0.006, 0.004)), Vector3(px, 0.888 + i * 0.022, 0.341 - i * 0.0069), Color(0.55, 0.12, 0.12) if i % 3 == 0 else Color(0.15, 0.15, 0.18), Vector3(-18, 0, 0))
	for i in 10:
		B.mesh(n, B.boxm(Vector3(0.036, 0.022, 0.03)), Vector3(-0.225 + i * 0.05, 0.805, 0.3), Color(0.92, 0.9, 0.82) if i % 2 == 0 else Color(0.8, 0.14, 0.12))
	# Kaiutin: tumma kangas ja kromiristikko.
	B.mesh(n, B.boxm(Vector3(0.62, 0.56, 0.02)), Vector3(0, 0.45, 0.283), Color(0.16, 0.07, 0.06))
	for i in 7:
		B.mesh(n, B.boxm(Vector3(0.014, 0.56, 0.02)), Vector3(-0.27 + i * 0.09, 0.45, 0.297), kromi)
	for y: float in [0.17, 0.45, 0.73]:
		B.mesh(n, B.boxm(Vector3(0.64, 0.02, 0.024)), Vector3(0, y, 0.3), kromi)
	var kyltti := B.sign_plate(n, "JUKEBOKSI", Color(0.45, 0.07, 0.09), Color(1.0, 0.88, 0.5), 0.13,
			40, Color(0.95, 0.8, 0.3), "neon", {"laji": Kyltit.AKRYYLI, "ruuvit": 0.0})
	Kyltit.skaalaa(kyltti, 0.66)
	kyltti.position = Vector3(0, 1.73, 0.2)
	var valo := OmniLight3D.new()
	valo.light_color = Color(1.0, 0.66, 0.36)
	valo.light_energy = 0.5
	valo.omni_range = 1.8
	valo.position = Vector3(0, 1.0, 0.75)
	n.add_child(valo)


## Kuvaputkitelevisio seinätelineessä: musta muovikuori, harmaa etukehys, kupera ruutu (tv_screen: lottoarvonnan
## kuva SubViewportista, muuten himmeä sininen ohjelmakuva), merkkivalo ja kanavanapit, teräksinen kannatin seinään.
func _build_tv() -> void:
	var tv := Node3D.new()
	tv.position = TV_POS
	tv.rotation.y = -PI / 2.0  # paikallinen +Z (ruutu) -> maailman -X (saliin)
	add_child(tv)
	var body := Color(0.1, 0.1, 0.11)
	B.mesh(tv, B.boxm(Vector3(0.72, 0.56, 0.36)), Vector3(0, 0, -0.08), body)
	B.mesh(tv, B.boxm(Vector3(0.5, 0.4, 0.16)), Vector3(0, 0.01, -0.33), body.lightened(0.05))  # kuvaputken takaosa
	B.mesh(tv, B.boxm(Vector3(0.74, 0.58, 0.03)), Vector3(0, 0, 0.1), Color(0.26, 0.26, 0.28))  # etukehys
	var quad := QuadMesh.new()  # koko kuva ruutuun (BoxMeshin UV jakaa tekstuurin kuudelle sivulle)
	quad.size = Vector2(0.56, 0.42)
	tv_screen = B.mesh(tv, quad, Vector3(-0.04, 0.02, 0.118), Color.BLACK)
	tv_screen.material_override = B.unshaded(Color(0.16, 0.2, 0.32))
	B.mesh(tv, B.boxm(Vector3(0.06, 0.4, 0.01)), Vector3(0.31, 0.0, 0.118), Color(0.18, 0.18, 0.2))  # nappipaneeli
	for k in 3:
		B.mesh(tv, B.cyl(0.012, 0.012, 0.01, 8), Vector3(0.31, 0.12 - k * 0.06, 0.124), Color(0.6, 0.6, 0.62), Vector3(90, 0, 0))
	var led := B.mesh(tv, B.sphere(0.008, 6), Vector3(0.31, -0.16, 0.124), Color.RED)
	led.material_override = B.unshaded(Color(1.0, 0.15, 0.1))
	# Kannatin: hylly, ja sen etukulmista kaksi vinotukea yhteen seinälevyyn hyllyn alla (+X). Suorat tuet näyttivät edestä
	# telkkarin jaloilta, jotka loppuvat ilmaan (V-756).
	var steel := Color(0.45, 0.46, 0.48)
	B.mesh(self, B.boxm(Vector3(0.52, 0.03, 0.6)), Vector3(TV_POS.x + 0.17, TV_POS.y - 0.3, TV_POS.z), steel)
	for dz in [-0.22, 0.22]:
		B.tube(self, Vector3(HALF.x - 0.03, TV_POS.y - 0.64, TV_POS.z + dz * 0.12), Vector3(TV_POS.x - 0.04, TV_POS.y - 0.31, TV_POS.z + dz), 0.015, steel)
		for dy: float in [-0.76, -0.4]:  # kiinnityspultit
			B.mesh(self, B.sphere(0.011, 8), Vector3(HALF.x - 0.024, TV_POS.y + dy, TV_POS.z + dz * 0.2), steel.lightened(0.25))
	B.mesh(self, B.boxm(Vector3(0.024, 0.46, 0.16)), Vector3(HALF.x - 0.012, TV_POS.y - 0.58, TV_POS.z), steel.darkened(0.2))  # seinälevy
	# Virtajohto telkkarin takaa seinää pitkin alas pistorasiaan.
	var jx := HALF.x - 0.012
	B.tube(self, Vector3(jx, TV_POS.y - 0.2, TV_POS.z + 0.3), Vector3(jx, TV_POS.y - 0.98, TV_POS.z + 0.3), 0.005, Color(0.08, 0.08, 0.08))
	B.mesh(self, B.boxm(Vector3(0.03, 0.08, 0.08)), Vector3(HALF.x - 0.015, TV_POS.y - 1.02, TV_POS.z + 0.3), Color(0.92, 0.91, 0.86))
	B.mesh(self, B.cyl(0.02, 0.02, 0.03, 12), Vector3(HALF.x - 0.04, TV_POS.y - 1.02, TV_POS.z + 0.3), Color(0.1, 0.1, 0.1), Vector3(0, 0, 90))
	B.mesh(self, B.boxm(Vector3(0.02, 0.08, 0.56)), Vector3(HALF.x - 0.012, TV_POS.y - 0.3, TV_POS.z), steel.darkened(0.2))  # hyllyn seinäkisko


## Hedelmäpeli takaseinällä baaritiskin päädyssä: musta kaappi punaisin kyljin, valaistu yläpaneeli, kolme
## rullaa voittolinjoineen, nappirivi ja kolikkotarjotin (minipeli hedelmapeli_game.gd).
func _build_hedelmapeli(at: Vector3) -> void:
	var front := at.z + 0.3
	B.solid(self, Vector3(0.75, 1.55, 0.6), at + Vector3(0, 0.775, 0), Color(0.06, 0.06, 0.08))
	for sx in [-0.39, 0.39]:
		B.mesh(self, B.boxm(Vector3(0.04, 1.6, 0.62)), at + Vector3(sx, 0.8, 0), Color(0.75, 0.1, 0.1))
	var top := B.mesh(self, B.boxm(Vector3(0.72, 0.32, 0.5)), at + Vector3(0, 1.72, -0.04), Color(1.0, 0.5, 0.15))
	top.material_override = B.unshaded(Color(1.0, 0.55, 0.2))
	var hs := B.sign_plate(self, "HEDELMÄPELI", Color(0.6, 0.05, 0.15), Color(1.0, 0.92, 0.3), 0.12,
			34, Color(0.95, 0.8, 0.3), "cooper", {"laji": Kyltit.AKRYYLI, "ruuvit": 0.0})
	hs.position = Vector3(at.x, 1.74, front - 0.05)
	# Rullaikkuna: kromikehys ja kolme valkoista rullaa, punainen voittolinja.
	B.mesh(self, B.boxm(Vector3(0.6, 0.3, 0.02)), Vector3(at.x, 1.28, front + 0.005), Color(0.75, 0.76, 0.8))
	for k in 3:
		var reel := B.mesh(self, B.boxm(Vector3(0.16, 0.24, 0.02)), Vector3(at.x - 0.19 + k * 0.19, 1.28, front + 0.012), Color(0.97, 0.96, 0.92))
		reel.material_override = B.unshaded(Color(0.95, 0.94, 0.9))
		B.mesh(self, B.sphere(0.03, 8), Vector3(at.x - 0.19 + k * 0.19, 1.28, front + 0.02), [Color(0.9, 0.1, 0.1), Color(1.0, 0.85, 0.1),
			Color(0.5, 0.15, 0.55)][k])
	B.mesh(self, B.boxm(Vector3(0.6, 0.012, 0.01)), Vector3(at.x, 1.28, front + 0.03), Color(0.95, 0.15, 0.1))
	# Voittotaulukko rullien yllä ja nappihylly alla.
	var pt := B.mesh(self, B.boxm(Vector3(0.6, 0.16, 0.02)), Vector3(at.x, 1.5, front + 0.005), Color(0.08, 0.1, 0.3))
	pt.material_override = B.unshaded(Color(0.12, 0.15, 0.4))
	B.mesh(self, B.boxm(Vector3(0.72, 0.05, 0.2)), Vector3(at.x, 1.02, front + 0.08), Color(0.2, 0.2, 0.22))
	for k in 5:
		var bcol: Color = [Color(0.95, 0.95, 0.9), Color(0.95, 0.95, 0.9), Color(0.95, 0.95, 0.9), Color(0.95, 0.8, 0.2), Color(0.25, 0.8, 0.3)][k]
		var b := B.mesh(self, B.sphere(0.025, 8), Vector3(at.x - 0.26 + k * 0.13, 1.055, front + 0.1), bcol)
		b.material_override = B.unshaded(bcol)
	B.mesh(self, B.boxm(Vector3(0.4, 0.08, 0.14)), Vector3(at.x, 0.3, front + 0.05), Color(0.7, 0.72, 0.76))
	var glow := OmniLight3D.new()
	glow.position = Vector3(at.x, 1.6, front + 0.5)
	glow.omni_range = 2.2
	glow.light_energy = 0.6
	glow.light_color = Color(1.0, 0.55, 0.35)
	add_child(glow)


## Karaokelava: mattopintainen koroke, mikkiteline (laulaja sen -X-puolella), ruutu seinällä sanoille, valokisko ja PA-kaiuttimet.
func _build_stage() -> void:
	var c := STAGE.get_center()
	S.aseta(self, Ravintola.lava(Vector2(3.5, 4.19), 0.35, Color(0.2, 0.1, 0.13), false), Vector3(-6.15, 0, 3.3))
	S.este(self, Vector3(STAGE.size.x, 0.35, STAGE.size.y), Vector3(c.x, 0.175, c.y))
	S.aseta(self, Ravintola.mikrofoni(1.5, Vector3(0.9, 0, -0.5)), Vector3(-5.5, 0.35, 3.0), Vector3(-1, 0, 0))
	# Ruutu vasemmalla päätyseinällä lavan vieressä, sanat keltaisella.
	S.aseta(self, Ravintola.karaokeruutu(), Vector3(-SISA.x, 2.0, 3.4), Vector3(1, 0, 0))
	_screen = B.label(self, "KARAOKE\nValitse biisi", Vector3(-HALF.x + 0.2, 2.0, 3.4), 30, Color(1.0, 0.9, 0.2))
	_screen.rotation.y = PI / 2.0
	Ravintola.karaoketeksti(_screen)
	S.aseta(self, Ravintola.valokisko(2.6, [Color(1.0, 0.25, 0.3), Color(0.3, 0.55, 1.0), Color(1.0, 0.8, 0.3), Color(0.35, 1.0, 0.5)]), Vector3(-SISA.x, 2.86, 3.4), Vector3(1, 0, 0))
	for z: float in [1.6, 5.0]:
		S.aseta(self, Ravintola.kaiutin(Vector3(0.5, 1.0, 0.48)), Vector3(-7.62, 0.35, z), Vector3(1, 0, 0))


## Helena (luku 5, rikos/helena.gd siitarissa): istuu iltaisin salin keskipöydän tuolilla (0,6, 0,6) kasvot pöytään (-Z).
## main.gd kutsuu set_helena joka ruutu Siitarissa; duetossa Helena seisoo lavalla pelaajan vieressä.
const HELENA_TUOLI := Vector3(0.6, 0, 0.6)
const HELENA_SPOT := Vector3(1.35, 0, 0.75)
const HELENA_LAVA := Vector3(-6.0, 0.35, 3.9)
var helena: Node3D
var _helena_lavalla := false


func set_helena(on: bool, look: Dictionary) -> void:
	if not built:
		return
	if on and helena == null:
		helena = _seat(look, HELENA_TUOLI, Vector3(0, 0, -1))
	if helena != null:
		helena.visible = on or _helena_lavalla
	if on and not spots.has("helena"):
		spots["helena"] = [HELENA_SPOT, "[E] Juttele Helenan kanssa"]
	elif not on and spots.has("helena"):
		spots.erase("helena")


## Duetto: Helena lavalle pelaajan viereen (to_stage siirtää pelaajan) tai takaisin tuolille.
func helena_lavalle(on: bool) -> void:
	if helena == null:
		return
	_helena_lavalla = on
	if on:
		helena.clear_ik()
		helena.position = HELENA_LAVA
		helena.rotation.y = B.yaw_to(Vector3(-1, 0, -0.3))  # kuten pelaaja to_stage:ssa
		helena.play("Idle_Talking", 0.3)
	else:
		helena.play("Sitting_Idle", 0.0)  # heti, kuten laulajalla: _sit mittaa lantion
		_sit(helena)


## Porukka lavalle pelaajan viereen (rikos/porukka_tuparit.gd): Joni ja Esa mikin molemmin puolin. Tyhjä lista = pois lavalta.
const LAVALLA := [Vector3(-6.05, 0.35, 2.15), Vector3(-6.0, 0.35, 3.9)]
var lavalla: Array[Node3D] = []


func lavalle(looks: Array) -> void:
	for c in lavalla:
		c.queue_free()
	lavalla.clear()
	for i in looks.size():
		var c := Looks.make(self, looks[i])
		c.position = LAVALLA[i]
		c.rotation.y = B.yaw_to(Vector3(-1, 0, -0.3 if i == 0 else -0.45))
		c.play("Idle_Talking" if i == 0 else "Idle", 0.0)
		lavalla.append(c)


## Pitsahaasteen sankaritaulu takaseinällä hedelmäpelin ja jukeboksin välissä (pitsa_game.gd, main.gd päivittää).
var _pitsa_taulu: Node3D
var _pitsa_text := ["1.12", "Rane"]
var _pitsa_kuva := false  # pelaajan polaroid taulun alla (voitettu haaste)


func set_pitsa_taulu(aika: float, nimi: String, kuva := false) -> void:
	_pitsa_kuva = kuva
	_pitsa_text = ["%d.%02d" % [floori(aika / 60.0), floori(fmod(aika, 60.0))], nimi]
	if built:
		_build_pitsa_taulu()


func _build_pitsa_taulu() -> void:
	if _pitsa_taulu != null:
		_pitsa_taulu.queue_free()
	_pitsa_taulu = Node3D.new()
	add_child(_pitsa_taulu)
	var plate := B.sign_plate(_pitsa_taulu, "PITSAHAASTE\nperhepitsa 1,5 min\nENNÄTYS %s  %s" % _pitsa_text,
		Color(0.12, 0.1, 0.08), Color(1.0, 0.85, 0.4), 0.1, 18, Color(0.75, 0.2, 0.12), "cooper", {"ruuvit": 0.0, "kuluma": 0.25})
	plate.position = Vector3(3.0, 1.66, -HALF.y + 0.12)  # SIITARI-kyltin alla (kyltti y 2,0..2,7)
	# Polaroidit sankareista taulun alla (tools/pitsa_polaroidit.gd): neljä vanhaa sankaria ja pelaaja, kun hän on
	# voittanut haasteen.
	var kuvat := StandardMaterial3D.new()
	kuvat.albedo_texture = load("res://assets/pitsa_polaroidit.png")
	kuvat.roughness = 0.35
	for i in 5 if _pitsa_kuva else 4:
		var kehys := B.mesh(_pitsa_taulu, B.boxm(Vector3(0.2, 0.24, 0.006)), Vector3(2.5 + i * 0.25, 1.22, -HALF.y + 0.11), Color(0.96, 0.95, 0.92),
			Vector3(0, 0, [2.0, -3.0, 1.0, -1.5, 3.5][i]))
		var kuva := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.18, 0.17)
		kuva.mesh = q
		var m := kuvat.duplicate() as StandardMaterial3D
		m.uv1_scale = Vector3(0.2, 1, 1)
		m.uv1_offset = Vector3(0.2 * i, 0, 0)
		kuva.material_override = m
		kuva.position = Vector3(0, 0.02, 0.004)
		kehys.add_child(kuva)
		B.mesh(kehys, B.sphere(0.006), Vector3(0, 0.108, 0.005), [Color(0.8, 0.1, 0.1), Color(0.1, 0.3, 0.8), Color(0.9, 0.75, 0.1), Color(0.1, 0.6, 0.2), Color(0.8, 0.1, 0.1)][i])


func _build_tables() -> void:
	# Pyöreät pöydät tuoleineen: seurueen kaksi pöytää yhteen ja korttipöytä.
	var e := S.Era.new()
	for t in [Vector3(2.0, 0, 2.6), Vector3(3.6, 0, 2.6), Vector3(3.6, 0, -1.9), Vector3(0.6, 0, -0.2)]:
		S.aseta(self, Ravintola.poyta(0.55, 0.775), t)
		# Kahvikupit ja tuopit pöydälle.
		var lasi := Juomalasit.poytaan(roundi(t.x * 3.0 + t.z * 5.0))
		lasi.position = t + Vector3(0.2, 0.775, 0.1)
		add_child(lasi)
		Ravintola.kahvikuppi(e, t + Vector3(-0.2, 0.775, -0.1), 200.0)
		if t.z > 0.0:  # kortti- ja pitsapöydän keskusta jää vapaaksi
			Ravintola.poydan_tavarat(e, t + Vector3(0, 0.775, 0), 115.0, roundi(t.x))
	for ch: Array in [[Vector3(2.0, 0, 3.4), Vector3(0, 0, -1)], [Vector3(3.6, 0, 3.4), Vector3(0, 0, -1)], [Vector3(2.0, 0, 1.8), Vector3(0, 0, 1)],
			[Vector3(3.6, 0, 1.8), Vector3(0, 0, 1)], [Vector3(4.4, 0, 2.6), Vector3(-1, 0, 0)], [Vector3(3.6, 0, -1.1), Vector3(0, 0, -1)],
			[Vector3(3.6, 0, -2.7), Vector3(0, 0, 1)], [Vector3(0.6, 0, 0.6), Vector3(0, 0, -1)]]:  # [paikka, istujan katse]
		S.aseta(self, Ravintola.tuoli(1, Color(0.36, 0.2, 0.11), Color(0.5, 0.1, 0.11)), ch[0], ch[1])
	# Korttipöydälle pakka ja kortit.
	for i in 5:
		var kp := Vector3(3.5 + i * 0.06, 0.7758 + i * 0.0006, -1.9 + (i % 2) * 0.05)
		e.laatikko(Vector3(0.063, 0.0006, 0.088), kp, Color(0.96, 0.95, 0.92), Vector3(0, i * 7 - 14, 0))
		e.laatikko(Vector3(0.014, 0.0002, 0.018), kp + Vector3(0, 0.0004, 0), Color(0.8, 0.08, 0.08) if i % 2 == 0 else Color(0.06, 0.06, 0.07), Vector3(0, i * 7 - 14, 0))
	e.laatikko(Vector3(0.063, 0.014, 0.088), Vector3(3.44, 0.782, -2.02), Color(0.94, 0.93, 0.9), Vector3(0, 20, 0))
	e.laatikko(Vector3(0.055, 0.0004, 0.08), Vector3(3.44, 0.7892, -2.02), Color(0.12, 0.25, 0.6), Vector3(0, 20, 0))
	e.valmis(self, "Poytatavarat")


## Istuva hahmo tuolille (katse pöytään päin) törmäyksellä.
func _seat(look: Dictionary, at: Vector3, face: Vector3) -> Node3D:
	var c := Looks.make(self, look)
	c.play("Sitting_Idle", 0.0)
	c.set_meta("seat", [at, face])
	_sit(c)
	var body := StaticBody3D.new()
	body.position = at
	body.add_child(B.capsule_shape(0.3, 1.4))
	add_child(body)
	_add_bubble(c)
	return c


## Istuja tuolille (istuimen yläpinta 0,48, lattia 0, meta "seat" = [tuolin keskikohta, katse]): lantio istuimelle hieman
## keskeltä eteen ja jalat lattialle Pose-apujen avulla. Pelkkä Sitting_Idle tuolin keskellä jätti reidet 4 cm istuimen
## sisään ja nilkat tuolin etujalkoihin (asennot c).
func _sit(c: Node3D) -> void:
	var at: Vector3 = c.get_meta("seat")[0]
	var face: Vector3 = c.get_meta("seat")[1]
	Pose.seat(c, face, at + face * 0.08 + Vector3(0, 0.48, 0))
	Pose.feet_to_floor(c, at.y, face)


func _add_bubble(c: Node3D) -> void:
	var b := B.bubble(c, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
	_bubbles[c] = b


func _build_people() -> void:
	_bartender = Looks.make(self, {"shirt": Color(0.95, 0.95, 0.93), "pants": Color(0.08, 0.08, 0.1), "shoes": Color(0.08, 0.08, 0.08),
		"shoe": "nauhakenka", "hair": "Hair_SimpleParted", "hair_color": Color(0.25, 0.18, 0.12), "beard": true, "height": 1.8, "belly": 0.4})
	_bartender.position = Vector3(-4.2, 0, -4.8)
	_bartender.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_bartender.play("Idle", 0.0)
	_add_bubble(_bartender)
	_sinikka = Looks.make(self, Looks.SINIKKA)
	_add_bubble(_sinikka)
	var sb := StaticBody3D.new()
	sb.position = Vector3(-0.6, 0, -2.6)
	sb.add_child(B.capsule_shape(0.3, 1.8))
	add_child(sb)
	_place_sinikka()
	# Romaniseurue: naisilla mustat samettihameet ja pitsipuserot, miehillä tummat puvut ja valkoiset paidat.
	var skirt := Color(0.04, 0.04, 0.05)
	var looks := [
		{"model": "female", "shirt": Color(0.95, 0.92, 0.95), "pants": skirt, "shoes": Color(0.05, 0.05, 0.05), "shoe": "sandaali", "hair": "Hair_Buns",
			"hair_color": Color(0.08, 0.06, 0.05), "height": 1.62, "skin": Color(0.92, 0.76, 0.62), "shine": 0.7},
		{"shirt": Color(0.1, 0.1, 0.12), "pants": Color(0.1, 0.1, 0.12), "shoes": Color(0.05, 0.05, 0.05), "shoe": "nauhakenka", "hair": "Hair_SimpleParted",
			"hair_color": Color(0.06, 0.05, 0.05), "height": 1.78, "skin": Color(0.9, 0.74, 0.6), "belly": 0.3},
		{"model": "female", "shirt": Color(0.75, 0.15, 0.35), "pants": skirt, "shoes": Color(0.05, 0.05, 0.05), "shoe": "lenkkari", "hair": "Hair_Long",
			"hair_color": Color(0.1, 0.07, 0.05), "height": 1.66, "skin": Color(0.92, 0.76, 0.62), "shine": 0.7},
		{"shirt": Color(0.14, 0.14, 0.18), "pants": Color(0.14, 0.14, 0.18), "shoes": Color(0.05, 0.05, 0.05), "shoe": "nauhakenka", "hair": "Hair_Buzzed",
			"hair_color": Color(0.12, 0.1, 0.08), "beard": true, "height": 1.82, "skin": Color(0.9, 0.74, 0.6)},
	]
	var seats := [[Vector3(2.0, 0, 1.8), Vector3(0, 0, 1)], [Vector3(3.6, 0, 1.8), Vector3(0, 0, 1)],
		[Vector3(3.6, 0, 3.4), Vector3(0, 0, -1)], [Vector3(2.0, 0, 3.4), Vector3(0, 0, -1)]]
	for i in looks.size():
		_seurue.append(_seat(looks[i], seats[i][0], seats[i][1]))
	_singer = _seurue[3]
	# Seurueen kaksi hedelmäpelillä: nainen pelaa, mies katsoo vieressä.
	var hl := Looks.HEDELMA_PELAAJAT
	for i in hl.size():
		var c := Looks.make(self, hl[i])
		_add_bubble(c)
		var body := StaticBody3D.new()
		body.add_child(B.capsule_shape(0.3, 1.8))
		c.add_child(body)
		body.top_level = true
		c.set_meta("body", body)
		_hedelma.append(c)
	_place_hedelma(true)
	# Paikalliset korttipelissä.
	_cardplayers.append(_seat(Looks.GRANDPAS[0], Vector3(3.6, 0, -1.1), Vector3(0, 0, -1)))
	_cardplayers.append(_seat(Looks.GRANDPAS[2], Vector3(3.6, 0, -2.7), Vector3(0, 0, 1)))


# --- Hotellin puoli ---------------------------------------------------------------

const Heitto := preload("res://scripts/telkkarin_heitto.gd")
var heitto: Node3D  # käynnissä oleva telkkarin heitto (testi)
var _receptionist: Node3D
var _band: Array[Node3D] = []
var _chair: Node3D
var _tv: Node3D
var _jumper: Node3D
var _band_t := 3.0
var _music: AudioStreamPlayer3D


## Hotellin sisätilat on piirretty vasemmalta (x < 0) vastaanotto ja oikealta huone 12, mutta ulko-ovi on baarin tapaan
## +X-päädyssä: kaikki hotellin koordinaatit peilataan x-akselin suhteen (_hp, rotaatiot y ja z vastakkaisiksi).
func _hp(v: Vector3) -> Vector3:
	return HOTEL + Vector3(-v.x, v.y, v.z)


## Hotellin kaksi huonetta: vastaanotto (+X) ja huone 12 (-X), väliseinässä oviaukko z 2,4–4,2. Kummallakin oma kuori (juuri huoneen
## keskellä), koska tapetti ja matto ovat eri. Mitat ovat seinien sisäpintoja.
const AULA := Vector2(4.63, 5.9)
const AULA_X := 4.27
const HUONE := Vector2(4.13, 5.9)
const HUONE_X := -4.77
var _kello_vaala: Node3D
var _kello_ny: Node3D


func _build_hotel() -> void:
	var aula := Node3D.new()
	aula.name = "Aula"
	aula.position = HOTEL + Vector3(AULA_X, 0, 0)
	add_child(aula)
	_build_aula(aula)
	S.yhdista(aula)
	_receptionist = Looks.make(self, {"kuka": "marjatta", "model": "female", "shirt": Color(0.2, 0.25, 0.45), "pants": Color(0.15, 0.15, 0.2),
		"shoes": Color(0.1, 0.1, 0.1), "shoe": "nauhakenka", "hair": "Hair_Buns", "hair_color": Color(0.45, 0.3, 0.2), "height": 1.64})
	_receptionist.position = _hp(Vector3(-5.6, 0, -4.3))
	_receptionist.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_receptionist.play("Idle", 0.0)
	_add_bubble(_receptionist)
	_build_room_12()
	S.katto(self, HUONE, HOTEL + Vector3(HUONE_X, WALL_H, 0))


## Vastaanotto: puupaneeli ja 80-luvun tapetti, kokolattiamatto, tiski kelloineen, avaintaulu, nojatuolit, lehdet, palmu ja huoneiden 10 ja 11
## ovet. h = huoneen juuri (x siirretty AULA_X); ulko-ovi +X-päädyssä samassa kohdassa kuin baarin ulko-ovi (z 3,4).
func _build_aula(h: Node3D) -> void:
	var puu := Color(0.42, 0.25, 0.14)
	var hy := AULA.y
	var seina := K.tapetti(Color(0.8, 0.72, 0.56), Color(0.66, 0.5, 0.32), Color(0.7, 0.36, 0.2), 0, 0.42, 0.25, 0.95, puu)
	seina.set_shader_parameter("paneeli_laji", 1)
	var ux := AULA.x - AULA_X  # u-mitta: hotellin x + ux
	S.huone(h, AULA, WALL_H, K.lattia(7, Color(0.4, 0.1, 0.12), Color(0.56, 0.36, 0.18), 0.5), seina, {
		"taka": [[ux + 0.3, ux + 1.3, 0.0, 2.1], [ux + 2.1, ux + 3.1, 0.0, 2.1]],
		"vasen": [[hy + 2.4, hy + 4.2, 0.0, 2.2]],
		"oikea": [[hy - 4.2, hy - 2.4, 0.95, 2.3], [hy - 0.9, hy + 0.9, 0.95, 2.3], [hy + 2.65, hy + 4.15, 0.0, 2.2]]}, puu.darkened(0.2))
	var kulmat := [Vector2(-AULA.x, -hy), Vector2(AULA.x, -hy), Vector2(AULA.x, hy), Vector2(-AULA.x, hy)]
	S.lista(h, kulmat[0], kulmat[1], 0.93, 0.05, 0.028, puu.lightened(0.06), [[ux + 0.2, ux + 1.4], [ux + 2.0, ux + 3.2]])
	S.lista(h, kulmat[1], kulmat[2], 0.93, 0.05, 0.028, puu.lightened(0.06), [[hy - 4.3, hy - 2.3], [hy - 1.0, hy + 1.0], [hy + 2.55, hy + 4.25]])
	S.lista(h, kulmat[3], kulmat[0], 0.93, 0.05, 0.028, puu.lightened(0.06), [[hy - 4.3, hy - 2.3]])
	for k in 3:
		S.lista(h, [kulmat[0], kulmat[1], kulmat[3]][k], [kulmat[1], kulmat[2], kulmat[0]][k], WALL_H - 0.07, 0.07, 0.04, puu)
	var oik := Vector3(-1, 0, 0)
	var vas := Vector3(1, 0, 0)
	for wz: float in [-3.3, 0.0]:
		var ik := S.ikkuna(1.8, 1.35, 2)
		S.aseta(h, ik, Vector3(AULA.x, 0.95, wz), oik)
		_ikkunat.append(ik)
		S.aseta(h, S.verhot(1.8, 1.35, K.kangas(Color(0.62, 0.32, 0.16), 5), 0.12, 0.36), Vector3(AULA.x, 0.95, wz), oik)
		S.aseta(h, K.patteri(1.3), Vector3(AULA.x, 0, wz), oik)
	S.aseta(h, K.kasvi(true), Vector3(AULA.x - 0.06, 0.95, 0.35))
	var ovi := S.ovi(1.5, 2.2, 2, puu, puu)
	S.aseta(h, ovi, Vector3(AULA.x, 0, 3.4), oik)
	if ovi.has_meta("taivas"):
		_ikkunat.append(ovi)
	S.aseta(h, S.poistumiskyltti(), Vector3(AULA.x, 2.45, 3.4), oik)
	S.aseta(h, S.kuramatto(Vector2(1.5, 0.9)), Vector3(AULA.x - 0.55, 0, 3.4), oik)
	# Huoneiden 10 ja 11 ovet ja huoneen 12 oviaukko (ovi irti sisällä lattialla).
	for d: Array in [[2.6, "10"], [0.8, "11"]]:
		S.aseta(h, S.ovi(1.0, 2.1, 1, Color(0.5, 0.31, 0.18), puu), Vector3(d[0] - AULA_X, 0, -hy))
		_numerokyltti(h, d[1], Vector3(d[0] - AULA_X, 2.32, -hy + 0.02), Vector3(0, 0, 1))
	_numerokyltti(h, "12", Vector3(-AULA.x + 0.02, 2.42, 3.3), vas)
	for sz: float in [-1.0, 1.0]:  # karmi molempien seinien läpi
		S.puu(h, Vector3(0.34, 2.2, 0.05), Vector3(-AULA.x - 0.14, 1.1, 3.3 + sz * 0.925), puu)
	S.puu(h, Vector3(0.34, 0.05, 1.9), Vector3(-AULA.x - 0.14, 2.225, 3.3), puu)
	S.puu(h, Vector3(0.3, 0.016, 1.8), Vector3(-AULA.x - 0.14, 0.008, 3.3), puu.darkened(0.2))
	_build_vastaanottotiski(h, puu)
	# Oleskelunurkka: nojatuolit selkä kameraan päin, pöytä ja lehdet, matto.
	S.aseta(h, K.rasymatto(Vector2(3.0, 1.7), Color(0.3, 0.16, 0.12), Color(0.62, 0.42, 0.22), Color(0.82, 0.74, 0.56)), Vector3(4.7 - AULA_X, 0.0, 2.1))
	for x: float in [6.0, 3.4]:
		S.aseta(h, K.nojatuoli(Color(0.25, 0.4, 0.3), Color(0.42, 0.26, 0.14)), Vector3(x - AULA_X, 0, 2.4), Vector3(0, 0, -1))
	S.aseta(h, K.poyta(Vector2(0.75, 0.55), 1, puu), Vector3(4.7 - AULA_X, 0, 2.3))
	var yla := 0.76
	S.aseta(h, S.lehtipino(5, 3), Vector3(4.55 - AULA_X, yla, 2.3))
	var e := S.Era.new()
	Ravintola.tuhkakuppi(e, Vector3(4.92 - AULA_X, yla, 2.36), 8)
	e.valmis(h, "Tuhkakuppi")
	S.aseta(h, S.lattiakasvi(1, 1.9, 6, Color(0.55, 0.3, 0.2)), Vector3(AULA.x - 0.5, 0, -hy + 0.6))
	# Seinät: esitteet, puhelin, taulut, naulakko ja lamput.
	S.aseta(h, S.esiteteline(3, 4, 5), Vector3(-AULA.x, 1.25, -1.0), vas)
	S.aseta(h, S.kolikkopuhelin(), Vector3(-AULA.x, 1.45, 1.1), vas)
	S.aseta(h, Ravintola.taulu(0, Vector2(1.1, 0.7), Color(0.5, 0.36, 0.14)), Vector3(-AULA.x, 1.85, -3.0), vas)
	S.aseta(h, Ravintola.taulu(3, Vector2(0.6, 0.45), Color(0.5, 0.36, 0.14)), Vector3(-AULA.x, 1.95, -4.7), vas)
	S.aseta(h, K.naulakko(5, Color(0.35, 0.33, 0.25)), Vector3(AULA.x, 1.7, 1.75), oik)
	S.aseta(h, S.sammutin(), Vector3(-AULA.x, 0.55, 1.95), vas)
	for q: Array in [[Vector3(-AULA.x, 1.95, -0.1), vas], [Vector3(-AULA.x, 1.95, -3.95), vas], [Vector3(AULA.x, 1.95, -1.65), oik], [Vector3(1.7 - AULA_X, 1.95, -hy), Vector3(0, 0, 1)]]:
		S.aseta(h, K.seinalamppu(1), q[0], q[1])
	S.valo(h, Vector3(0.6, 2.7, -2.0), Color(1.0, 0.87, 0.68), 0.9, 9.0).light_specular = 0.2


## Vastaanoton tiski ja sen takana avaintaulu, kaapisto, kellot ja kyltti.
func _build_vastaanottotiski(h: Node3D, puu: Color) -> void:
	var tx := 5.6 - AULA_X
	var hy := AULA.y
	S.aseta(h, Ravintola.tiski(3.4, 0.7, 1.1, puu, Color(0.26, 0.15, 0.09), false), Vector3(tx, 0, -3.3))
	S.aseta(h, Ravintola.alakaappi(3.4, 0.86, 0.4, false, puu), Vector3(tx, 0, -hy))
	var kansi := 1.155
	# Soittokello, vieraskirja kynineen, puhelin ja esitepino.
	var kello := Vector3(tx + 1.0, kansi, -3.18)
	S.osa(h, B.cyl(0.05, 0.055, 0.015, 24), kello + Vector3(0, 0.0075, 0), Ravintola.musta(0.4))
	var kupu := S.osa(h, B.sphere(0.045, 20), kello + Vector3(0, 0.022, 0), Ravintola.messinki())
	kupu.scale.y = 0.72
	S.osa(h, B.cyl(0.006, 0.006, 0.02, 8), kello + Vector3(0, 0.06, 0), Ravintola.messinki())
	S.osa(h, B.cyl(0.011, 0.011, 0.005, 12), kello + Vector3(0, 0.07, 0), Ravintola.messinki())
	var e := S.Era.new()
	var kirja := Vector3(tx - 0.1, kansi, -3.2)
	e.laatikko(Vector3(0.46, 0.012, 0.31), kirja + Vector3(0, 0.006, 0), Color(0.3, 0.07, 0.09))
	for sx: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.215, 0.016, 0.29), kirja + Vector3(sx * 0.109, 0.02, 0), Color(0.96, 0.94, 0.87), Vector3(0, 0, sx * -1.5))
		for i in 9:
			if sx < 0.0 or i < 5:
				e.laatikko(Vector3(0.1 + 0.07 * fposmod(i * 0.37, 1.0), 0.0004, 0.004), kirja + Vector3(sx * 0.109 - 0.01, 0.0286, -0.11 + i * 0.026), Color(0.15, 0.2, 0.5), Vector3(0, 0, sx * -1.5))
	e.lierio(0.004, 0.0035, 0.14, kirja + Vector3(0.12, 0.034, 0.07), Color(0.1, 0.15, 0.45), Vector3(0, 35, 88), 8)
	# Avaintaulu: kaksitoista lokeroa, joissa numero, koukku ja avain messinkilaatassa; huoneen 12 avain puuttuu.
	var ty := 1.88
	var tz := -hy + 0.02
	S.puu(h, Vector3(1.74, 0.86, 0.03), Vector3(tx, ty, tz + 0.0), puu.darkened(0.15))
	for i in 7:
		S.puu(h, Vector3(0.022, 0.86, 0.1), Vector3(tx - 0.86 + i * 0.2867, ty, tz + 0.05), puu)
	for i in 3:
		S.puu(h, Vector3(1.78, 0.022, 0.11), Vector3(tx, ty - 0.43 + i * 0.43, tz + 0.055), puu)
	for k in 12:
		var kx := tx - 0.717 + (k % 6) * 0.2867
		var ky := ty + (0.32 if k < 6 else -0.11)
		e.laatikko(Vector3(0.07, 0.045, 0.003), Vector3(kx, ky + 0.03, tz + 0.017), Color(0.93, 0.9, 0.8))
		S.teksti(h, str(k + 1), Vector3(kx, ky + 0.03, tz + 0.0195), 5, Color(0.12, 0.08, 0.05))
		e.lierio(0.004, 0.004, 0.03, Vector3(kx, ky - 0.03, tz + 0.03), Ravintola.MESSINKI, Vector3(90, 0, 0), 8)
		if k == 11:
			continue
		e.laatikko(Vector3(0.012, 0.075, 0.003), Vector3(kx, ky - 0.075, tz + 0.036), Color(0.75, 0.76, 0.78))
		e.laatikko(Vector3(0.03, 0.02, 0.003), Vector3(kx, ky - 0.045, tz + 0.036), Color(0.75, 0.76, 0.78))
		e.laatikko(Vector3(0.05, 0.085, 0.01), Vector3(kx + 0.012, ky - 0.15, tz + 0.04), Color(0.55, 0.12, 0.1) if k % 2 == 0 else Color(0.14, 0.24, 0.42), Vector3(0, 0, 6 - (k * 5) % 13))
	for k in 3:  # postia lokeroissa
		e.laatikko(Vector3(0.17, 0.11, 0.002), Vector3(tx - 0.717 + [1, 2, 4][k] * 0.2867, ty + (0.075 if k != 1 else -0.355), tz + 0.05 + k * 0.008), Color(0.96, 0.95, 0.9), Vector3(-12, 0, k * 4 - 4))
	e.valmis(h, "Vastaanotto")
	S.aseta(h, K.puhelin(Color(0.55, 0.1, 0.1)), Vector3(tx - 0.95, kansi, -3.35), Vector3(0, 0, -1))
	S.aseta(h, S.paate(Color(1.0, 0.7, 0.25)), Vector3(tx + 1.45, 0.86, -hy + 0.2))
	var rs := B.sign_plate(h, "HOTELLI SIITARI · VASTAANOTTO", Color(0.12, 0.1, 0.08), Color(0.98, 0.95, 0.85), 0.18,
			34, Color(0.95, 0.8, 0.3), "funkis", {"laji": Kyltit.PUU})
	rs.position = Vector3(tx, 2.65, -hy + 0.04)
	# Aikavyöhykkeet kuten maailmankaupungeissa: Vaala ja New York.
	_kello_vaala = S.kello(0.14)
	_kello_ny = S.kello(0.14)
	var i := 0
	for q: Array in [[_kello_vaala, "VAALA"], [_kello_ny, "NEW YORK"]]:
		var kx := tx + 1.45 + i * 0.5
		S.aseta(h, q[0], Vector3(kx, 2.2, -hy))
		S.laatikko(h, Vector3(0.36, 0.07, 0.008), Vector3(kx, 1.97, -hy + 0.004), Ravintola.messinki())
		S.teksti(h, q[1], Vector3(kx, 1.97, -hy + 0.01), 6, Color(0.12, 0.08, 0.05))
		i += 1


## Messinkinen huoneen numero oven päällä.
func _numerokyltti(h: Node3D, numero: String, at: Vector3, etu: Vector3) -> void:
	var n := Node3D.new()
	S.aseta(h, n, at, etu)
	S.osa(n, B.cyl(0.085, 0.085, 0.012, 28), Vector3(0, 0, 0.0), Ravintola.messinki(), Vector3(90, 0, 0))
	S.osa(n, B.cyl(0.074, 0.074, 0.014, 28), Vector3(0, 0, 0.0), B.mat(Color(0.12, 0.09, 0.07)), Vector3(90, 0, 0))
	S.teksti(n, numero, Vector3(0, 0, 0.009), 10, Color(0.95, 0.8, 0.35))


## Kuvaputkitelevisio (juuri keskellä, etu +Z, 0,7 x 0,55 x 0,5): puukylki, kupera ruutu, nupit ja ritilä. rikki = ruutu säröillä.
func _telkkari(rikki: bool) -> Node3D:
	var n := Node3D.new()
	var puu := Color(0.36, 0.22, 0.13)
	S.puu(n, Vector3(0.7, 0.55, 0.34), Vector3(0, 0, 0.06), puu)
	S.laatikko(n, Vector3(0.5, 0.4, 0.16), Vector3(0, 0, -0.17), Ravintola.musta(0.7))
	S.laatikko(n, Vector3(0.66, 0.51, 0.02), Vector3(0, 0, 0.23), Ravintola.musta(0.4))
	S.laatikko(n, Vector3(0.5, 0.42, 0.012), Vector3(-0.06, 0.01, 0.238), B.mat(Color(0.16, 0.16, 0.17)))
	if rikki:
		S.laatikko(n, Vector3(0.45, 0.36, 0.01), Vector3(-0.06, 0.01, 0.241), B.mat(Color(0.015, 0.015, 0.02)))
		for i in 11:  # sirpaleet reunassa kärki keskelle
			var a := TAU * i / 11.0
			var p := PrismMesh.new()
			p.size = Vector3(0.09 + 0.03 * (i % 3), 0.07 + 0.045 * ((i * 5) % 4) / 3.0, 0.004)
			var r := Vector2(cos(a) * 0.185, sin(a) * 0.14)
			S.osa(n, p, Vector3(-0.06 + r.x, 0.01 + r.y, 0.246), K.lasi(Color(0.5, 0.62, 0.62), 0.75), Vector3(0, 0, rad_to_deg(a) + 90.0))
	else:
		var ruutu := S.osa(n, B.sphere(0.5, 28), Vector3(-0.06, 0.01, 0.238), K.emali(Color(0.09, 0.14, 0.13)))
		ruutu.scale = Vector3(0.44, 0.35, 0.05)
	for i in 2:
		S.osa(n, B.cyl(0.02, 0.022, 0.025, 16), Vector3(0.265, 0.17 - i * 0.07, 0.25), K.kromi(), Vector3(90, 0, 0))
	for i in 9:
		S.laatikko(n, Vector3(0.07, 0.005, 0.004), Vector3(0.265, 0.02 - i * 0.022, 0.241), B.mat(Color(0.3, 0.3, 0.31)))
	S.laatikko(n, Vector3(0.1, 0.02, 0.05), Vector3(0, 0.285, -0.02), Ravintola.musta(0.5))
	for sx: float in [-1.0, 1.0]:
		K.putki(n, Vector3(sx * 0.02, 0.29, -0.02), Vector3(sx * 0.26, 0.6, -0.06), 0.003, K.kromi(), 6)
	return n


## Sängyn runko ilman patjaa: päädyt, sivupuut ja säleet. Pituus X 2,0, leveys Z 0,95, juuri lattialla.
func _sangynrunko(c: Color) -> Node3D:
	var n := Node3D.new()
	for e: Array in [[-1.0, 0.85], [1.0, 0.5]]:
		for sz: float in [-1.0, 1.0]:
			S.puu(n, Vector3(0.055, e[1], 0.055), Vector3(e[0] * 1.0, e[1] / 2.0, sz * 0.45), c)
		S.puu(n, Vector3(0.028, e[1] - 0.36, 0.86), Vector3(e[0] * 1.0, 0.3 + (e[1] - 0.36) / 2.0, 0), c.lightened(0.06))
		S.puu(n, Vector3(0.05, 0.045, 0.95), Vector3(e[0] * 1.0, e[1] - 0.01, 0), c)
	for sz: float in [-1.0, 1.0]:
		S.puu(n, Vector3(1.96, 0.13, 0.03), Vector3(0, 0.29, sz * 0.45), c)
	for i in 13:
		S.puu(n, Vector3(0.07, 0.018, 0.88), Vector3(-0.9 + i * 0.15, 0.27, 0), Color(0.8, 0.66, 0.46), Vector3(0, 9 if i == 5 else 0, -14 if i == 9 else 0))
	return n


## Huone 12 sekaisin: sänky kyljellään, patja seinää vasten, telkkari lattialla, ikkuna rikki ja verho repaleena, pullot, kitarat ja vahvistin,
## tyynyjen höyhenet. Neljä 80-luvun rokkaria (tupeeratut pitkät hiukset, nahkatakit, valkoiset farkut).
func _build_room_12() -> void:
	var h := Node3D.new()
	h.name = "Huone12"
	h.position = HOTEL + Vector3(HUONE_X, 0, 0)
	add_child(h)
	var hy := HUONE.y
	var puu := Color(0.42, 0.26, 0.15)
	var ux := HUONE.x - HUONE_X
	S.huone(h, HUONE, WALL_H, K.lattia(7, Color(0.34, 0.27, 0.18), Color(0.46, 0.36, 0.22), 0.5),
		K.tapetti(Color(0.74, 0.7, 0.58), Color(0.56, 0.5, 0.36), Color(0.72, 0.42, 0.3), 1, 0.4, 0.7), {
		"taka": [[ux - 7.1, ux - 4.9, 1.0, 2.4]], "oikea": [[hy + 2.4, hy + 4.2, 0.0, 2.2]]}, puu)
	# Ikkuna: lasista jäljellä sirpaleet karmin reunoissa; repeytynyt verho ja vino tanko.
	var ik := S.ikkuna(2.2, 1.4, 2)
	for c: Node in ik.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).material_override is StandardMaterial3D \
				and ((c as MeshInstance3D).material_override as StandardMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			ik.remove_child(c)
			c.free()
	var ikx := -6.0 - HUONE_X
	S.aseta(h, ik, Vector3(ikx, 1.0, -hy))
	_ikkunat.append(ik)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 16:
		var p := PrismMesh.new()
		p.size = Vector3(rng.randf_range(0.14, 0.3), rng.randf_range(0.1, 0.38), 0.005)
		p.left_to_right = rng.randf_range(0.2, 0.8)
		var puoli := 0 if i < 8 else 1  # vasen ja oikea ruutu
		var k := i % 8
		var x0 := -0.54 + puoli * 1.08
		var at: Array = [[Vector2(-0.36, 0.06), 0.0], [Vector2(-0.08, 0.06), 0.0], [Vector2(0.24, 0.06), 0.0], [Vector2(-0.3, 1.34), 180.0], [Vector2(0.16, 1.34), 180.0],
			[Vector2(-0.48, 0.5), -90.0], [Vector2(0.48, 0.9), 90.0], [Vector2(-0.48, 1.05), -90.0]][k]
		var kulma: float = at[1]
		var ylos := Vector2(0, 1).rotated(deg_to_rad(kulma))
		var kp: Vector2 = at[0] + ylos * p.size.y / 2.0
		S.osa(h, p, Vector3(ikx + x0 + kp.x, 1.0 + kp.y, -hy - 0.07), K.lasi(Color(0.75, 0.88, 0.92), 0.5), Vector3(0, 0, kulma))
	var tanko := Node3D.new()
	S.aseta(h, tanko, Vector3(ikx, 2.55, -hy + 0.1))
	tanko.rotation.z = deg_to_rad(-7.0)
	K.putki(tanko, Vector3(-1.4, 0, 0), Vector3(1.4, 0, 0), 0.013, K.puu(puu, 0))
	for sx: float in [-1.0, 1.0]:
		var v := MeshInstance3D.new()
		v.mesh = S._laskokset(0.4 if sx < 0.0 else 0.32, 1.6 if sx < 0.0 else 1.05)
		v.material_override = K.kangas(Color(0.6, 0.2, 0.18), 5)
		v.position = Vector3(sx * 1.12, -0.01, 0.0)
		v.rotation.z = deg_to_rad(7.0 if sx < 0.0 else 21.0)
		tanko.add_child(v)
	# Sänky kyljellään, patja seinää vasten ja toinen patja lattialla.
	var sanky := _sangynrunko(Color(0.5, 0.32, 0.19))
	S.aseta(h, sanky, Vector3(-6.7 - HUONE_X, 0.48, -4.35))
	sanky.rotation = Vector3(deg_to_rad(90), deg_to_rad(12), 0)
	S.este(h, Vector3(2.1, 1.0, 0.9), Vector3(-6.7 - HUONE_X, 0.5, -3.95))
	var patja := Node3D.new()
	S.aseta(h, patja, Vector3(-HUONE.x + 0.42, 0.02, -1.0), Vector3(1, 0, 0))
	patja.rotation.x = deg_to_rad(-12.0)
	S.laatikko(patja, Vector3(0.95, 2.0, 0.15), Vector3(0, 1.0, 0), K.kangas(Color(0.86, 0.85, 0.79), 1, Color(0.55, 0.62, 0.75), Color(0.45, 0.5, 0.64), 0.035))
	for sz: float in [-1.0, 1.0]:
		for k in 2:
			S.laatikko(patja, Vector3(0.965 if k == 0 else 0.012, 0.012 if k == 0 else 2.01, 0.012), Vector3(0, 0.0, sz * 0.075) if k == 0 else Vector3(-0.475, 1.0, sz * 0.075), B.mat(Color(0.5, 0.56, 0.68)))
		for i in 12:
			S.osa(patja, B.cyl(0.013, 0.013, 0.006, 10), Vector3(-0.28 + (i % 3) * 0.28, 0.3 + (i / 3) * 0.47, sz * 0.077), B.mat(Color(0.45, 0.5, 0.62)), Vector3(90, 0, 0))
	S.aseta(h, K.patja(Color(0.36, 0.42, 0.6), -1.0, false), Vector3(-3.4 - HUONE_X, 0, 4.9), Vector3(0, 0, -1))
	# Irronnut ovi lattialla: peilit, kahva ja numerolaatta.
	var ovi := Node3D.new()
	S.aseta(h, ovi, Vector3(-1.75 - HUONE_X, 0.022, 3.25))
	ovi.rotation.y = deg_to_rad(-20.0)
	S.puu(ovi, Vector3(0.95, 0.04, 2.05), Vector3.ZERO, Color(0.5, 0.31, 0.18))
	for q: Array in [[-0.5, 0.75], [0.45, 0.85]]:
		S.puu(ovi, Vector3(0.68, 0.012, q[1]), Vector3(0, 0.022, q[0]), Color(0.56, 0.36, 0.21))
	S.osa(ovi, B.cyl(0.008, 0.008, 0.04, 10), Vector3(0.4, 0.04, 0.02), Ravintola.messinki())
	S.laatikko(ovi, Vector3(0.11, 0.012, 0.018), Vector3(0.36, 0.06, 0.02), Ravintola.messinki())
	for z: float in [-0.8, 0.8]:
		S.laatikko(ovi, Vector3(0.03, 0.006, 0.11), Vector3(-0.485, 0.02, z), K.rosteri())
	# Rikkinäinen telkkari lattialla kyljellään.
	var rikki := _telkkari(true)
	S.aseta(h, rikki, Vector3(-2.2 - HUONE_X, 0.35, -4.4))
	rikki.rotation = Vector3(0, deg_to_rad(-30), deg_to_rad(-90))
	# Kitarat, vahvistin ja piuha.
	var k1 := Soittimet.sahkokitara(0, Color(0.78, 0.08, 0.08))
	S.aseta(h, k1, Vector3(-3.0 - HUONE_X, 0.03, 3.6))
	k1.rotation = Vector3(deg_to_rad(-90), deg_to_rad(-35), 0)
	var k2 := Soittimet.sahkokitara(1, Color(0.94, 0.93, 0.9), false, Color(0.1, 0.1, 0.1))
	S.aseta(h, k2, Vector3(-7.35 - HUONE_X, 0.03, 4.3))
	k2.rotation = Vector3(deg_to_rad(-90), deg_to_rad(28), 0)
	S.aseta(h, Soittimet.vahvistin(Vector3(0.7, 0.72, 0.38), "DINGO"), Vector3(-8.35 - HUONE_X, 0, 3.0), Vector3(0.35, 0, -1))
	K.putkiketju(h, [Vector3(-8.25 - HUONE_X, 0.78, 2.72), Vector3(-8.2 - HUONE_X, 0.3, 2.6), Vector3(-8.1 - HUONE_X, 0.008, 2.75), Vector3(-7.7 - HUONE_X, 0.008, 3.1),
		Vector3(-7.75 - HUONE_X, 0.008, 3.7), Vector3(-7.45 - HUONE_X, 0.008, 4.0), Vector3(-7.45 - HUONE_X, 0.03, 4.2)], 0.004, Ravintola.musta(), 6)
	# Kaatunut yöpöytä, lamppu, vino taulu ja huulipunalla kirjoitettu tervehdys.
	var yo := K.poyta(Vector2(0.45, 0.38), 0, puu, false)
	S.aseta(h, yo, Vector3(-4.35 - HUONE_X, 0.23, -5.05))
	yo.rotation = Vector3(0, deg_to_rad(25), deg_to_rad(90))
	var taulu := Ravintola.taulu(3, Vector2(0.7, 0.5))
	S.aseta(h, taulu, Vector3(-3.4 - HUONE_X, 1.8, -hy))
	taulu.rotation.z = deg_to_rad(-17.0)
	var tervehdys_t := S.teksti(h, "DINGO oli täällä", Vector3(-2.0 - HUONE_X, 1.75, -hy + 0.012), 34, Color(0.75, 0.08, 0.2), "tussi")
	tervehdys_t.rotation.z = deg_to_rad(5.0)
	S.aseta(h, K.seinalamppu(1), Vector3(-HUONE.x, 1.9, 0.6), Vector3(1, 0, 0))
	S.aseta(h, K.patteri(1.5), Vector3(ikx, 0, -hy))
	_hoyhenet(h)
	S.valo(h, Vector3(0.0, 2.7, -0.5), Color(1.0, 0.9, 0.74), 0.9, 9.0).light_specular = 0.2
	S.yhdista(h)
	# Telkkari, jonka pelaaja voi auttaa heittämään ikkunasta.
	_tv = _telkkari(false)
	add_child(_tv)
	_tv.position = _hp(Vector3(4.6, 0.3, -2.4))
	_build_yhtye()


## Tyynyistä levinneet höyhenet: kaareva sulka ja ruoto, eri kokoja. Revennyt tyyny keskellä.
func _hoyhenet(h: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var e := S.Era.new()
	for i in 70:
		var p := Vector3(rng.randf_range(-HUONE.x + 0.4, HUONE.x - 0.4), 0.006, rng.randf_range(-5.2, 5.2))
		if i < 28:
			p = Vector3(-5.6 - HUONE_X + rng.randfn(0.0, 0.5), 0.006, 0.9 + rng.randfn(0.0, 0.5))
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))
		var k := rng.randf_range(0.6, 1.15)
		e.b.add(B.sphere(0.5, 8), Transform3D(b * Basis.from_scale(Vector3(0.022, 0.004, 0.075) * k), p), Color(0.97, 0.96, 0.93))
		e.b.add(B.boxm(Vector3(0.0018, 0.002, 0.1) * k), Transform3D(b, p + Vector3(0, 0.0022, 0)), Color(0.86, 0.84, 0.78))
	e.valmis(h, "Hoyhenet")
	for q: Array in [[Vector3(-5.6 - HUONE_X, 0.07, 0.9), 30.0], [Vector3(-7.9 - HUONE_X, 0.07, 1.6), -50.0]]:
		var ty := S.osa(h, B.capsule(0.15, 0.62), q[0], K.kangas(Color(0.93, 0.92, 0.87), 5), Vector3(90, q[1], 0))
		ty.scale = Vector3(1.25, 1.0, 0.42)
		ty.name = "Tyyny"


## Yhtye, pullot ja lentävä tuoli.
func _build_yhtye() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var tyhjat := []
	var tp := []
	for k in 9:  # tyhjät pullot lattialla
		var laji: String = ["pullo:lapin_kuuma", "viina:kossu", "viini:viini", "pullo:koffi", "viski:viski"][k % 5]
		tyhjat.append(laji)
		var p := Vector3(rng.randf_range(1.2, 8.4), 0.0, rng.randf_range(-5.4, 5.4))
		tp.append(Juomat.maassa(laji, _hp(p), rng.randf() * TAU, rng.randf() * TAU))
	Juomat.hylly(self, tyhjat, tp, {"auki": true, "taso": 0.0, "seg": 24})
	# Tuoli, joka lentää välillä seinään.
	_chair = Ravintola.tuoli(1, Color(0.45, 0.28, 0.16), Color(0.55, 0.28, 0.16))
	add_child(_chair)
	_chair.position = _hp(Vector3(3.2, 0, -0.6))
	var hair := [Color(0.95, 0.85, 0.55), Color(0.12, 0.08, 0.05), Color(0.55, 0.3, 0.15), Color(0.9, 0.8, 0.6)]
	var spots_b := [[Vector3(4.6, 0, -0.8), "Dance"], [Vector3(6.6, 0, 1.2), "Punch_Cross"], [Vector3(3.2, 0, 1.0), "Dance"],
		[Vector3(6.4, 0, -2.0), "Idle_Talking"]]
	for i in 4:
		var c := Looks.make(self, {"kuka": "dingo%d" % (i + 1), "shirt": Color(0.06, 0.06, 0.07) if i != 2 else Color(0.95, 0.95, 0.95),
			"pants": Color(0.92, 0.92, 0.9) if i % 2 == 0 else Color(0.25, 0.3, 0.45), "shoes": Color(0.9, 0.9, 0.9),
			"hair": "Hair_Long", "hair_color": hair[i], "height": 1.76 + i * 0.03, "bulk": -0.4})
		c.position = _hp(spots_b[i][0])
		c.rotation.y = B.yaw_to(Vector3(0.3 - i * 0.5, 0, 1 - i * 0.4))
		c.play(spots_b[i][1], 0.0)
		_add_bubble(c)
		_band.append(c)
	_jumper = _band[3]
	_music = AudioStreamPlayer3D.new()
	var st: AudioStream = load("res://scripts/headphones.gd").random_90s()
	if st != null:
		_music.stream = st
		_music.bus = "Music"
		_music.volume_db = -8.0
		_music.unit_size = 4.0
		_music.max_distance = 22.0
		_music.position = _hp(Vector3(8.4, 1.0, 3.2))
		add_child(_music)
		_music.finished.connect(_music.play)


## Bändi riehuu: tuoli lentää seinään, joku hyppii sängyllä, musiikki soi vain kun pelaaja on hotellin puolella.
func _band_tick(delta: float) -> void:
	if _music.stream != null:
		var want := active and in_hotel()
		if want and not _music.playing:
			_music.play()
		elif not want and _music.playing:
			_music.stop()
	if not active or not in_hotel():
		return
	_band_t -= delta
	if _band_t > 0.0:
		return
	_band_t = randf_range(5.0, 8.0)
	if randi() % 2 == 0:
		var a := _hp(Vector3(3.2, 0, -0.6))
		var b := _hp(Vector3(randf_range(5.0, 8.0), 0, -HOTEL_HALF.y + 0.6))
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void:
			_chair.position = a.lerp(b, t) + Vector3(0, sin(t * PI) * 1.6, 0)
			_chair.rotation = Vector3(t * 6.0, t * 2.0, 0), 0.0, 1.0, 0.7)
		tw.tween_callback(func() -> void: Sfx.play("rattle_hard", -6.0))
		tw.tween_interval(1.6)
		tw.tween_callback(func() -> void:
			_chair.position = a
			_chair.rotation = Vector3.ZERO)
		_band[0].play("Punch_Cross", 0.2)
		say(_band[0], ["HEP!", "Kattoon asti!", "Tilaa uus!"].pick_random(), 1.6)
	else:
		_jumper.play("Jump", 0.2)
		say(_jumper, ["Encore!", "Vaala, ootteko valmiina?!", "Kitarasoolo!"].pick_random(), 1.6)
