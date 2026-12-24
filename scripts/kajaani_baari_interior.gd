extends Node3D
## Kajaanin baarit 1999 sisältä (kajaani.gd KAJ_PAIKAT, main.gd KAJ_TISKIT, docs/pelin-sisalto.md "Baarit ja kauppa
## 1999"): Domino (Kauppakatu 30:n kellari), Marilyn (Kauppakatu 21:n yläkerta, tanssiravintola) ja Kympin paikka
## (saman talon 2. kerros, halpa kantapaikka). Yksi skripti, kind valitsee kalustuksen ja väen; main.gd tila
## "in_kbaari". Sisustus on keksitty (kuvia ei löytynyt) muistojen mukaan: Domino halpa ja rähjäinen (märkä lattia,
## rikkinäiset vessanpöntöt, Suomi24 2007–2025) yökerho, jossa soi disko ja jossa varusmiehet käyvät (käyttäjän muisti),
## Kympin paikka baari, jossa tuoppi maksaa 12 mk ja soi iskelmä (käyttäjän muisti), Marilyn tanssipaikka. Musiikki:
## baarimusiikki.gd.
## Kävely player_walker.gd:llä ylhäältä kuvattuna (kamera +Z:n puolelta, etuseinä matala). Paikallinen -Z = takaseinä
## ja baaritiski, ovi +X-etunurkassa (portaat kadulle). Tiski, tanssi ja pajatso -> acted (main.gd), muut täällä.

const Ilmeet := preload("res://scripts/ilmeet.gd")
const Baaripelit := preload("res://scripts/baaripelit.gd")
const B := preload("res://scripts/build.gd")
const Juomalasit := preload("res://scripts/juomalasit.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Seat := preload("res://scripts/seat.gd")
const Walker := preload("res://scripts/player_walker.gd")
const Kaarmetanssi := preload("res://scripts/kaarmetanssi.gd")
const MakenKuristus := preload("res://scripts/maken_kuristus.gd")
const Kabinetti := preload("res://scripts/kabinetti.gd")
const Baarimusiikki := preload("res://scripts/baarimusiikki.gd")

const HALF := Vector2(7.5, 4.6)
const SEAT_Y := 0.48  # _chair: istuimen yläpinta
const NAMES := {"domino": "DOMINO", "marilyn": "MARILYN", "kympin_paikka": "KYMPIN PAIKKA", "titty_twister": "TITTY TWISTER"}
## Titty Twisterin lava -X-päädyssä ja tanko (tanko_game.gd: origo tangon juuressa lavan pinnalla, yleisö +X:n puolella).
const STAGE := Rect2(-7.5, -3.4, 3.9, 5.6)
const STAGE_Y := 0.4
const POLE := Vector3(-5.6, 0, -0.6)
## Strippari: oma veistetty runko f_strippari (malli B, luo_hahmot.py veisto; docs/suunnitelma-strippari-vartalo.md), kiiltävät
## mustat kolmiobikinit, mustat sandaalit, kultaiset korvarenkaat, rusketus. bust: kosketuksen rintaraja (Elastic.part_limit).
const STRIPPARI_LOOK := {"model": "female", "mpfb_kind": "f_strippari", "shirt": Color(0.05, 0.03, 0.05), "pants": Color(0.05, 0.03, 0.05),
	"shoes": Color(0.05, 0.03, 0.05), "string_bikini": true, "shoe": "sandaali", "glam": true, "glam_hat": false, "bust": 1.8, "bulk": -0.15,
	"skin": Color(1.0, 0.95, 0.9), "hair": "Hair_Long", "hair_color": Color(0.95, 0.84, 0.58), "height": 1.7, "shine": 0.95, "body_hair_amt": 0.0,
	"kuka": "tiffany",  # kasvot ja ilmeet (ilmeet.gd, docs/ilmeet.md): lavalla, kuristuksessa ja kabinetissa
	"kampaus": "permis",  # ysärin permanentti lapaluille (kampaus.gd)
	"kulmat": Color(0.3, 0.2, 0.12), "ripset": Color(0.03, 0.025, 0.025), "silmat": Color(0.2, 0.55, 0.45),
	# Lavameikki: pinkki huulipuna, sininen luomiväri ja pinkit kynnet.
	"meikki": {"huulet": Color(0.9, 0.1, 0.38, 0.95), "luomi": Color(0.14, 0.3, 0.78, 0.7), "kynnet": Color(0.92, 0.12, 0.42, 1.0),
		"kulmat": Color(0.22, 0.14, 0.08, 0.8)},
	"tupsut": true,  # kultaiset nännilaput ja tupsut yläosan alla (tupsut.gd, docs/tupsut.md)
	"tyyli": "viehkea"}  # liiketyyli: keinuva kävely kapealla raiteella ja seisonta paino yhdellä jalalla (docs/liiketyyli.md)
const ENTER_LINES := {
	"domino": "No terve. Halpaa kaljaa ja diskoa. Kato jalkoihis, on liukasta.",
	"marilyn": "Iltaa! Tanssilattia on vapaa, ja tiskillä palvellaan.",
	"kympin_paikka": "Päivää. Ovessa lukee kymppi, mutta tuoppi on kakstoista.",
	"titty_twister": "Iltaa. Lava on vapaa amatööreille, jos uskallat.",
}
const BAR_LINES := {
	"domino": ["Lattia on märkä. Ei se mua haittaa.", "Vessa on taas rikki. Mene ulos, jos on hätä.", "Kalja on halpaa ja disko soi. Mitä muuta sitä tarvii?",
		"Prikaatin pojat tulee aina lomilla. Lattia on niiden jäljiltä tuommonen.",
		"Kellarissa on aina hämärää. Hyvä niin."],
	"marilyn": ["Musiikki alkaa yhdeksältä, mutta jo nyt saa tanssia.", "Narikka on oven vieressä, viis markkaa.",
		"Perjantaina tuolla lattialla ei mahdu kääntymään.", "Drinkkilistalla on talon oma Marilyn."],
	"kympin_paikka": ["Kakstoista markkaa tuoppi. Kyltti on vanha, hinta ei.", "Telkkarista tulee ravit, jos joku haluaa katsoa.",
		"Täällä soi iskelmä. Diskoon pitää mennä Dominoon.", "Pöydässä istuu samat äijät kuin eilen."],
	"titty_twister": ["Amatööri-ilta joka arki-ilta. Juomarahat jää esiintyjälle.", "Lavalla ei kosketa tanssijaa. Portsari katsoo.",
		"Kuohari on talon hinnalla. Talon hinta on kova.", "Täällä on käyny Oulusta asti porukkaa.",
		"Käärme on Make. Se syö kerran kuussa kanan, ja sitten se nukkuu viikon.", "Älä mene käärmeen eteen. Se ei pure, mutta se tuijottaa."],
}
const PORUKKA_LINES := {
	"domino": ["Aamuja on vielä, mutta ei tänä iltana! Tuoppi on halpa.", "Älä mee vessaan, ei siellä oo yhtään ehjää pönttöä.",
		"Joku heitti lasin seinään eilen. Siitä tuo lommo.", "Laita jukeboksista seuraava, niin tarjoan.", "Domino on paras paikka kautta aikojen. Melkein."],
	"marilyn": ["Tule tanssimaan! Ei täällä ketään katota.", "Me tultiin Sotkamosta asti. Kajaanissa on parempi meno.",
		"Tämä oli ennen Vanha Välskäri. Mummo kävi täällä syömässä.", "DJ soittaa Dr. Albania vielä kerran, lupasi.", "Taksijono on Raatihuoneentorilla, kun lähetään."],
	"kympin_paikka": ["Ennen tää oli kymppi. Nyt kakstoista. Kaikki kallistuu.", "Tehtaalla tuli taas lappua. Ei tässä mitään.",
		"Ravit alkaa kohta. Mää pelasin Toto-kuutosen.", "Sampola oli ennen ihan ykkönen. Nyt tää.", "Istu alas, Vaalan poika. Kerro mitä sinne kuuluu."],
	"titty_twister": ["Mene sääkin lavalle! Viime viikolla yks tehtaan äijä kiipes kattoon asti.", "Nimi on jostain leffasta. Siinä oli vampyyrejä.",
		"Älä kerro mun akalle, että olin täällä.", "Juomarahat heitetään lavalle, ei kouraan.", "Tankoon tarttuu paremmin, kun ottaa kossun ensin.",
		"Toi käärme on pidempi ku mää.", "Ootko nähny, kun se käärme kattoo yleisöä? Mää en ainakaan mee eturiviin."],
}
const DJ_LINES := ["Toive vastaanotettu! Kaikki lattialle!", "Dr. Alban tulee kohta. Ensin tämä.", "Hidas tulee puolenyön jälkeen. Nyt soi:"]
const TV_LINES := ["Telkkari: \"Lähdössä Vermon toinen lähtö, suosikki rata kolme...\"", "Telkkari: \"Ja maalissa Huikari! Kertoimeksi 4,20.\"",
	"Telkkari: \"Ravit jatkuvat mainosten jälkeen.\"", "Telkkari: \"MTV3 Uutiset. Lama hellittää, sanoo valtiovarainministeri.\""]

signal exited
signal acted(kind: String)

var kind := "domino"
var spot := ""
var spots := {}
var active := false
var busy := false
var built := false
var walker: CharacterBody3D
var hint := ""
var bartender: Node3D
var _enter_frame := -1
var _people: Array[Node3D] = []
var _seated: Array[Node3D] = []
var _dancers: Array[Node3D] = []
var _tarkennus: Array[Node3D] = []  # jakkaralle istutetut, joiden Pose.sit odottaa paistettavaa verkkoa
var _bubbles := {}
var _lights: Array[OmniLight3D] = []
var _tiles: Array[MeshInstance3D] = []
var _ball: Node3D
var _tv: Label3D
var _tube: OmniLight3D
var stage_dancer: Node3D  # Titty Twisterin tanssija (piiloon amatööriesityksen ajaksi)
var stage_snake: Node  # tanssijan käärmetanssi (kaarmetanssi.gd)
var bouncer: Node3D
var kuristus: Node  # Maken kuristus: hälytys ja portsari (maken_kuristus.gd)
var kabinetti: Node3D  # Titty Twisterin verhottu nurkkaus (kabinetti.gd, kabinetti_show.gd)
var musiikki: Node  # soittolista (baarimusiikki.gd)
var _chat_t := 6.0
var _t := 0.0


func ensure_built() -> void:
	if built:
		return
	built = true
	spots = {
		"ovi": [Vector3(HALF.x - 1.0, 0, HALF.y - 0.8), {"domino": "[E] Portaat ylös kadulle", "marilyn": "[E] Portaat alas kadulle"}.get(kind, "[E] Ulos kadulle")],
		"tiski": [Vector3(0.0, 0, -HALF.y + 1.9), "[E] Tilaa tiskiltä"],
	}
	match kind:
		"domino":
			spots["jukeboksi"] = [Vector3(-HALF.x + 1.1, 0, -1.8), "[E] Jukeboksi (vaihda biisi)"]
			spots["pajatso"] = [Vector3(HALF.x - 1.1, 0, -1.2), "[E] Pelaa pajatsoa"]
			spots["porukka"] = [Vector3(-2.6, 0, 1.0), "[E] Juttele kantapöydän porukan kanssa"]
		"marilyn":
			spots["tanssi"] = [Vector3(-2.6, 0, 1.0), "[E] Tanssi"]
			spots["dj"] = [Vector3(-HALF.x + 1.4, 0, -2.4), "[E] Pyydä DJ:ltä biisiä"]
			spots["porukka"] = [Vector3(4.0, 0, 0.6), "[E] Juttele sohvaporukan kanssa"]
		"kympin_paikka":
			spots["telkkari"] = [Vector3(3.6, 0, -1.6), "[E] Katso ravit telkkarista"]
			spots["pajatso"] = [Vector3(HALF.x - 1.1, 0, -0.4), "[E] Pelaa pajatsoa"]
			spots["porukka"] = [Vector3(-2.8, 0, 1.0), "[E] Istu kantapöytään juttelemaan"]
		"titty_twister":
			spots["lava"] = [Vector3(STAGE.end.x + 0.7, 0, POLE.z), "[E] Amatööri-ilta: nouse lavalle (tankotanssi)"]
			spots["porukka"] = [Vector3(0.6, 0, 2.6), "[E] Juttele pöydän kanssa"]
	_build_room()
	_build_bar()
	match kind:
		"domino":
			_build_domino()
		"marilyn":
			_build_marilyn()
		"kympin_paikka":
			_build_kympin()
		"titty_twister":
			_build_titty()
	_build_people()
	musiikki = Baarimusiikki.new()
	musiikki.kind = kind
	add_child(musiikki)
	if stage_snake != null:
		stage_snake.tahti = musiikki.tahti  # koreografia soivan biisin tahtiin (puolitahti)
	walker = Walker.new()
	walker.alusta = "tile"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0)]
	add_child(walker)


func enter() -> void:
	ensure_built()
	for who in _bubbles:
		_bubbles[who].text = ""
	active = true
	busy = false
	if kuristus != null and kuristus.halytys:
		kuristus.nollaa(true)
	_enter_frame = Engine.get_process_frames()
	walker.position = (spots.ovi[0] as Vector3) + Vector3(-0.8, 0, -0.6)
	walker.rotation.y = B.yaw_to(Vector3(-1, 0, -0.6))
	walker.activate()
	var terve: String = ENTER_LINES[kind]
	if get_parent().has_method("kellon_mukaan"):  # main.gd: "Iltaa" päivällä "Päivää"
		terve = get_parent().kellon_mukaan(terve)
	say(bartender, terve)
	musiikki.aloita()
	if stage_snake != null:
		stage_snake.new_show()  # esitys alkaa alusta: yläosa päällä, riisuminen STRIP_AT:n jälkeen


func leave() -> void:
	active = false
	if musiikki != null:
		musiikki.lopeta()
	if kuristus != null and kuristus.halytys:
		kuristus.nollaa(true)
	if walker != null:
		walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(who: Node3D, text: String, t := 3.6) -> void:
	if not _bubbles.has(who):
		return
	var b: Label3D = _bubbles[who]
	b.text = text
	b.set_meta("t", t)
	Ilmeet.repliikki(who, text)  # kasvot (tanssija): suu liikkuu ja ilme repliikistä
	if not _dancers.has(who):
		who.play("Sitting_Talking" if who.has_meta("sitting") else "Idle_Talking", 0.3)


func bartender_say(text: String) -> void:
	say(bartender, text)


func _process(delta: float) -> void:
	if not built:
		return
	_t += delta
	_tarkenna_istujat()
	for who in _bubbles:
		var b: Label3D = _bubbles[who]
		if b.text == "":
			continue
		var left: float = b.get_meta("t") - delta
		b.set_meta("t", left)
		if left <= 0.0:
			b.text = ""
			if not _dancers.has(who):
				who.play("Sitting_Idle" if who.has_meta("sitting") else "Idle", 0.3)
	_animate(delta)
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	_chat_t -= delta if kuristus == null or not kuristus.halytys else 0.0  # hälytyksen aikana vain maken_kuristus.gd:n huudot
	if _chat_t <= 0.0:
		_chat_t = randf_range(9.0, 16.0)
		if randf() < 0.3:
			say(bartender, BAR_LINES[kind].pick_random())
		elif not _seated.is_empty():
			say(_seated.pick_random(), PORUKKA_LINES[kind].pick_random())
	var p := walker.position
	var best := ""
	var bd := 1.4
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	spot = best
	hint = "" if best == "" else spots[best][1]
	if best == "" or not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	block_interact()
	match best:
		"ovi":
			exited.emit()
		"porukka":
			if not _seated.is_empty():
				say(_seated.pick_random(), PORUKKA_LINES[kind].pick_random(), 4.0)
		"jukeboksi":
			Sfx.play("coin", -6.0)
			musiikki.seuraava()
			say(_seated[0] if not _seated.is_empty() else bartender, "♪ %s ♪" % musiikki.nimi(), 5.0)
		"dj":
			musiikki.seuraava()
			say(_people[0], "%s ♪ %s ♪" % [DJ_LINES.pick_random(), musiikki.nimi()], 5.0)
		"telkkari":
			_tv.text = TV_LINES.pick_random().trim_prefix("Telkkari: ").replace("\"", "")
			say(_seated[0] if not _seated.is_empty() else bartender, "Hiljaa, nyt lähetään!", 3.0)
		_:
			acted.emit(best)


## Valot ja tanssilattia: loisteputken välke Dominossa, värivalot ja peilipallo Marilynissa.
func _animate(delta: float) -> void:
	if _tube != null:
		_tube.light_energy = 0.15 if fmod(_t, 7.3) < 0.12 or (fmod(_t, 7.3) > 0.3 and fmod(_t, 7.3) < 0.38) else 0.7
	for i in _tiles.size():
		var on := int(_t * 2.0 + i * 3) % 5 < 2
		var base: Color = _tiles[i].get_meta("col")
		(_tiles[i].material_override as StandardMaterial3D).albedo_color = base if on else base.darkened(0.7)
	for i in _lights.size():
		_lights[i].light_energy = 0.7 + 0.6 * maxf(sin(_t * 2.2 + i * 2.1), 0.0)
	if _ball != null:
		_ball.rotation.y += delta * 0.8


# --- Rakennus ---------------------------------------------------------------------

func _wall_h() -> float:
	return 2.5 if kind == "domino" else 3.0


func _build_room() -> void:
	var wh := _wall_h()
	B.mesh(self, B.boxm(Vector3(60, 0.2, 60)), Vector3(0, -0.2, 0), Color(0.05, 0.05, 0.05))
	var floor_col: Color = {"domino": Color(0.34, 0.3, 0.26), "marilyn": Color(0.2, 0.08, 0.12), "kympin_paikka": Color(0.52, 0.4, 0.28), "titty_twister": Color(0.08, 0.05, 0.07)}[kind]
	var wall_col: Color = {"domino": Color(0.5, 0.33, 0.25), "marilyn": Color(0.32, 0.06, 0.12), "kympin_paikka": Color(0.82, 0.76, 0.6), "titty_twister": Color(0.22, 0.03, 0.08)}[kind]
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.1, HALF.y * 2.0)), Vector3(0, -0.05, 0), floor_col)
	match kind:
		"domino":  # muovimatto ruuduittain, tahroja ja lätäköitä
			for ix in int(HALF.x * 2.0 / 0.6):
				for iz in int(HALF.y * 2.0 / 0.6):
					if (ix + iz) % 2 == 0:
						B.mesh(self, B.boxm(Vector3(0.58, 0.006, 0.58)), Vector3(-HALF.x + 0.3 + ix * 0.6, 0.003, -HALF.y + 0.3 + iz * 0.6), floor_col.darkened(0.18))
			var rng := RandomNumberGenerator.new()
			rng.seed = 2000
			# Lätäköt: muutama päällekkäinen soikio märkää, tummaa mattoa ja himmeä kiilto (ei peiliä: katoton
			# huone heijastaisi taivaan harmaana läiskänä).
			var wet := StandardMaterial3D.new()
			wet.albedo_color = Color(0.07, 0.06, 0.05, 0.85)
			wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			wet.roughness = 0.2
			wet.metallic_specular = 0.5
			for k in 7:
				var c := Vector3(rng.randf_range(-6.0, 6.0), 0.008, rng.randf_range(-2.0, 3.5))
				for j in 3:
					var blob := B.mesh(self, B.cyl(0.5, 0.5, 0.004, 18), c + Vector3(rng.randf_range(-0.25, 0.25), j * 0.0005, rng.randf_range(-0.2, 0.2)), Color.WHITE)
					blob.scale = Vector3(rng.randf_range(0.7, 1.3), 1.0, rng.randf_range(0.4, 0.8))
					blob.rotation.y = rng.randf() * PI
					blob.material_override = wet
		"kympin_paikka":  # lankkulattia
			for i in int(HALF.y * 2.0 / 0.3):
				B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.006, 0.02)), Vector3(0, 0.003, -HALF.y + 0.3 * i + 0.15), floor_col.darkened(0.35))
		"marilyn":  # kokolattiamatto kuviolla
			for ix in 10:
				for iz in 6:
					B.mesh(self, B.cyl(0.12, 0.12, 0.006, 6), Vector3(-HALF.x + 0.75 + ix * 1.5, 0.003, -HALF.y + 0.75 + iz * 1.5), Color(0.55, 0.42, 0.15))
	for w in [[Vector2(-HALF.x, -HALF.y), Vector2(HALF.x, -HALF.y)], [Vector2(-HALF.x, -HALF.y), Vector2(-HALF.x, HALF.y)],
			[Vector2(HALF.x, -HALF.y), Vector2(HALF.x, HALF.y)]]:
		B.wall(self, w[0], w[1], wh, wall_col, wh)
	B.wall(self, Vector2(-HALF.x, HALF.y), Vector2(HALF.x, HALF.y), 0.6, wall_col.darkened(0.2), wh)  # etuseinä matala (kamera)
	if kind == "domino":  # tiilen saumat ja putket kellarin seinissä
		for r in int(wh / 0.25):
			B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.02, 0.02)), Vector3(0, 0.25 * r + 0.12, -HALF.y + 0.11), wall_col.darkened(0.4))
		B.tube(self, Vector3(-HALF.x, wh - 0.06, -HALF.y + 0.25), Vector3(HALF.x, wh - 0.06, -HALF.y + 0.25), 0.06, Color(0.45, 0.45, 0.43))  # kyltin yläpuolella
		B.tube(self, Vector3(-HALF.x + 0.25, wh - 0.15, -HALF.y), Vector3(-HALF.x + 0.25, wh - 0.15, HALF.y), 0.06, Color(0.55, 0.3, 0.2))
	elif kind == "kympin_paikka":  # puupaneeli alaosassa
		B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 1.1, 0.04)), Vector3(0, 0.55, -HALF.y + 0.12), Color(0.45, 0.28, 0.15))
		for sx: float in [-1.0, 1.0]:
			B.mesh(self, B.boxm(Vector3(0.04, 1.1, HALF.y * 2.0)), Vector3(sx * (HALF.x - 0.12), 0.55, 0), Color(0.45, 0.28, 0.15))
		# Ikkunat kadulle +X-päädyssä: sälekaihtimet.
		for wz: float in [-2.6, 1.6]:
			B.mesh(self, B.boxm(Vector3(0.05, 1.3, 1.6)), Vector3(HALF.x - 0.1, 1.85, wz), Color(0.55, 0.65, 0.75))
			for k in 8:
				B.mesh(self, B.boxm(Vector3(0.06, 0.03, 1.55)), Vector3(HALF.x - 0.14, 1.25 + k * 0.16, wz), Color(0.88, 0.86, 0.8))
	# Ovi portaisiin +X-etunurkassa.
	var door_col := Color(0.15, 0.12, 0.1)
	B.mesh(self, B.boxm(Vector3(0.08, 2.1, 1.0)), Vector3(HALF.x - 0.1, 1.05, HALF.y - 0.8), door_col)
	B.mesh(self, B.boxm(Vector3(0.04, 0.05, 0.14)), Vector3(HALF.x - 0.16, 1.0, HALF.y - 1.15), Color(0.8, 0.8, 0.82))
	var ulos := B.sign_plate(self, "ULOS", Color(0.1, 0.55, 0.2), Color.WHITE, 0.2, 34)
	ulos.position = Vector3(HALF.x - 0.13, 2.25, HALF.y - 0.8)
	ulos.rotation.y = -PI / 2.0


## Baaritiski takaseinällä: tiski, hanat, jakkarat, pullohylly ja baarin nimikyltti.
func _build_bar() -> void:
	var wood: Color = {"domino": Color(0.22, 0.15, 0.1), "marilyn": Color(0.1, 0.08, 0.1), "kympin_paikka": Color(0.42, 0.26, 0.14), "titty_twister": Color(0.08, 0.06, 0.08)}[kind]
	var top: Color = {"domino": Color(0.3, 0.28, 0.26), "marilyn": Color(0.75, 0.6, 0.25), "kympin_paikka": Color(0.6, 0.45, 0.28), "titty_twister": Color(0.7, 0.7, 0.74)}[kind]
	var cz := -HALF.y + 1.1
	B.solid(self, Vector3(6.0, 1.1, 0.7), Vector3(0, 0.55, cz), wood)
	B.mesh(self, B.boxm(Vector3(6.2, 0.06, 0.85)), Vector3(0, 1.13, cz), top)
	for i in 4:  # hanat
		var x := -0.9 + i * 0.6
		B.mesh(self, B.cyl(0.03, 0.03, 0.3, 8), Vector3(x, 1.3, cz - 0.2), Color(0.8, 0.8, 0.82))
		B.mesh(self, B.boxm(Vector3(0.07, 0.2, 0.04)), Vector3(x, 1.54, cz - 0.2),
			[Color(0.1, 0.3, 0.7), Color(0.85, 0.7, 0.2), Color(0.75, 0.1, 0.1), Color(0.1, 0.45, 0.2)][i])
	for i in 5:  # jakkarat
		var x := -2.4 + i * 1.2
		B.mesh(self, B.cyl(0.04, 0.05, 0.72, 8), Vector3(x, 0.36, cz + 0.75), Color(0.55, 0.55, 0.57))
		B.mesh(self, B.cyl(0.2, 0.2, 0.08, 14), Vector3(x, 0.76, cz + 0.75), Color(0.55, 0.08, 0.12) if kind == "marilyn" else Color(0.2, 0.2, 0.22))
	for shelf in 2:
		var y := 1.4 + shelf * 0.45
		B.mesh(self, B.boxm(Vector3(5.6, 0.04, 0.28)), Vector3(0, y, -HALF.y + 0.22), wood.lightened(0.1))
		var osat: Array = [[-2.7, 2.7, Juomat.BAARI]]
		if kind == "domino" and shelf == 1:  # matalan kyltin alla vain matalia pulloja
			osat = [[-2.7, -0.95, Juomat.BAARI], [-0.85, 0.85, Juomat.BAARI.filter(func(l: String) -> bool: return Juomat.muoto(l) == "viina")], [0.95, 2.7, Juomat.BAARI]]
		for q: Array in osat:
			Juomat.baaririvi(self, Vector3(q[0], y + 0.02, -HALF.y + 0.24), Vector3(q[1], y + 0.02, -HALF.y + 0.24), 0.0, hash(kind) % 1000 + shelf, q[2])
	if kind in ["marilyn", "titty_twister"]:  # peili hyllyjen takana
		B.mesh(self, B.boxm(Vector3(5.8, 1.0, 0.02)), Vector3(0, 1.75, -HALF.y + 0.08), Color(0.7, 0.72, 0.78))
	var bg: Color = {"domino": Color(0.08, 0.08, 0.1), "marilyn": Color(0.1, 0.06, 0.1), "kympin_paikka": Color(0.96, 0.9, 0.55), "titty_twister": Color(0.08, 0.02, 0.06)}[kind]
	var fg: Color = {"domino": Color(0.98, 0.85, 0.35), "marilyn": Color(1.0, 0.45, 0.75), "kympin_paikka": Color(0.6, 0.08, 0.06), "titty_twister": Color(1.0, 0.25, 0.45)}[kind]
	var sign := B.sign_plate(self, NAMES[kind], bg, fg, 0.3 if kind == "domino" else 0.45, 80)
	sign.position = Vector3(0, 2.32 if kind == "domino" else _wall_h() - 0.35, -HALF.y + 0.12)  # pullohyllyn yläpuolelle


func _table(at: Vector3, r := 0.5, col := Color(0.3, 0.18, 0.1)) -> void:
	B.mesh(self, B.cyl(r, r, 0.05, 16), at + Vector3(0, 0.75, 0), col)
	B.mesh(self, B.cyl(0.06, 0.06, 0.75, 8), at + Vector3(0, 0.37, 0), Color(0.15, 0.15, 0.15))
	var body := StaticBody3D.new()
	body.position = at
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = 1.0
	cs.shape = cyl
	cs.position.y = 0.5
	body.add_child(cs)
	add_child(body)
	var lasi := Juomalasit.poytaan(roundi(at.x * 3.0 + at.z * 5.0), kind == "marilyn")
	lasi.position = at + Vector3(0.15, 0.775, 0.1)
	add_child(lasi)
	B.mesh(self, B.cyl(0.08, 0.08, 0.02, 10), at + Vector3(-0.15, 0.785, -0.1), Color(0.75, 0.75, 0.75))  # tuhkakuppi


## Jakkara (ilman selkänojaa) solmuna paikassa at; -Z = istujan etupuoli (face). Seat.spot: istuimen yläpinta SEAT_Y,
## kappaleina jakkaran osat ja pöytä (table = pöydän juuri baarin avaruudessa, INF = ei pöytää), joten Pose.sit pitää
## jalat ja kädet niiden ulkopuolella ja läpimenotesti (Seat.registry) löytää istumapaikan.
func _chair(at: Vector3, col := Color(0.35, 0.2, 0.12), face := Vector3(0, 0, -1), table := Vector3.INF, table_r := 0.5) -> Node3D:
	var root := Node3D.new()
	root.name = "Tuoli"
	root.position = at
	root.rotation.y = B.yaw_to(face)
	add_child(root)
	# Puinen istuinlevy ja sen päällä vinyylipehmuste. Pehmuste joustaa: istujan pakarat ja reidet painuvat siihen
	# (Pose.sit: Contact.settle_seat painaa pakaraa pintaan Elastic.sink("pakara") verran, n. 3–4 cm), joten
	# läpimenotarkistus (Asento.solids) sallii 2 cm:n painuman; syvempi on vika.
	B.mesh(root, B.boxm(Vector3(0.45, 0.025, 0.45)), Vector3(0, SEAT_Y - 0.0525, 0), Color(0.2, 0.13, 0.08))
	var tyyny := B.mesh(root, B.boxm(Vector3(0.43, 0.04, 0.43)), Vector3(0, SEAT_Y - 0.02, 0), col)
	tyyny.name = "Pehmuste"
	tyyny.set_meta("pehmea", 0.02)
	for dx in [-0.18, 0.18]:
		for dz in [-0.18, 0.18]:
			B.mesh(root, B.cyl(0.02, 0.02, 0.45, 6), Vector3(dx, 0.22, dz), Color(0.2, 0.2, 0.2))
	var solids := Seat.collect(root)
	if table != Vector3.INF:  # pöydän kansi ja jalka (_table) tuolin avaruudessa
		var inv := root.transform.affine_inverse()
		solids.append([inv * Transform3D(Basis.IDENTITY, table + Vector3(0, 0.75, 0)), "cyl", Vector3(table_r, 0.05, 0)])
		solids.append([inv * Transform3D(Basis.IDENTITY, table + Vector3(0, 0.37, 0)), "cyl", Vector3(0.06, 0.75, 0)])
	Seat.spot(root, {"seat": Vector3(0, SEAT_Y, 0), "front": Vector3(0, 0, -1), "ground": 0.0, "width": 0.45, "depth": 0.45,
		"solids": solids})
	return root


func _light(at: Vector3, col: Color, energy := 0.8, rng := 8.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.omni_range = rng
	l.light_energy = energy
	l.light_color = col
	add_child(l)
	return l


## Pöytä ja tuolit sen ympärillä: palauttaa istujille [paikka, katse, tuoli]. Katse on pöytää kohti tai, jos face_to
## on annettu, sitä pistettä kohti (Titty Twister: lavan tanko); jakkara käännetään katseen suuntaan.
func _table_set(at: Vector3, dirs: Array, col := Color(0.3, 0.18, 0.1), chair_col := Color(0.35, 0.2, 0.12), face_to := Vector3.INF) -> Array:
	_table(at, 0.5, col)
	var out := []
	for d: Vector3 in dirs:
		var cp := at + d * 0.8
		var face := -d if face_to == Vector3.INF else ((face_to - cp) * Vector3(1, 0, 1)).normalized()
		out.append([cp, face, _chair(cp, chair_col, face, at)])
	return out


func _build_domino() -> void:
	# Jukeboksi -X-seinällä.
	var jb := Vector3(-HALF.x + 0.45, 0, -1.8)
	var kone := Baaripelit.jukeboksi(self, "JUKEBOX")
	kone.position = jb - Vector3(0.35, 0, 0)
	kone.rotation.y = PI / 2.0
	_lights.append(_light(jb + Vector3(0.8, 1.4, 0), Color(1.0, 0.55, 0.2), 0.7, 3.5))
	# Pajatso +X-seinällä.
	_pajatso(Vector3(HALF.x - 0.35, 0, -1.2))
	# Vessan ovi takanurkassa: "EPÄKUNNOSSA"-lappu.
	B.mesh(self, B.boxm(Vector3(0.9, 2.0, 0.06)), Vector3(HALF.x - 1.0, 1.0, -HALF.y + 0.1), Color(0.35, 0.4, 0.35))
	var wc := B.sign_plate(self, "WC", Color(0.95, 0.95, 0.93), Color(0.1, 0.1, 0.1), 0.18, 30)
	wc.position = Vector3(HALF.x - 1.0, 2.15, -HALF.y + 0.14)
	var lappu := B.sign_plate(self, "EPÄKUNNOSSA", Color(0.97, 0.97, 0.9), Color(0.8, 0.1, 0.1), 0.1, 20)
	lappu.position = Vector3(HALF.x - 1.0, 1.5, -HALF.y + 0.15)
	lappu.rotation.z = 0.12
	# Pöydät: kantapöytä ja pari muuta, lasinsiruja lattialla.
	var seats := _table_set(Vector3(-2.6, 0, 1.8), [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)])
	seats += _table_set(Vector3(3.0, 0, 2.0), [Vector3(-1, 0, 0), Vector3(1, 0, 0)])  # varusmiesten pöytä
	_tanssilattia(Vector3(1.6, 0, -0.6), 3, 2, 2.1)
	_table_set(Vector3(-5.0, 0, 2.6), [Vector3(1, 0, 0)])
	set_meta("seats", seats)
	for k in 6:
		B.mesh(self, B.boxm(Vector3(0.05, 0.01, 0.03)), Vector3(1.0 + k * 0.17, 0.012, 3.2 - k * 0.09), Color(0.7, 0.85, 0.8), Vector3(0, k * 37, 0))
	# Loisteputki, joka välkkyy, ja himmeä yleisvalo.
	var tube := B.mesh(self, B.boxm(Vector3(1.4, 0.06, 0.14)), Vector3(0, _wall_h() - 0.1, 0.5), Color.WHITE)
	tube.material_override = B.unshaded(Color(0.9, 0.95, 1.0))
	_tube = _light(Vector3(0, _wall_h() - 0.4, 0.5), Color(0.9, 0.95, 1.0), 0.7, 9.0)
	_light(Vector3(0, 2.1, -2.6), Color(1.0, 0.75, 0.45), 0.6, 6.0)


func _pajatso(at: Vector3) -> void:
	var kone := Baaripelit.pajatso(self, "RAY · PAJATSO", Color(0.75, 0.1, 0.1), Color(1.0, 0.95, 0.8))
	kone.position = at + Vector3(0.25, 0, 0)  # at = kaapin entinen keskikohta 35 cm seinästä, selkä seinän sisäpinnassa
	kone.rotation.y = -PI / 2.0


## Tanssilattia: valaistut ruudut (nx × nz, 0,8 m), peilipallo korkeudella pallo_y katosta riippuen ja kolme värivaloa.
func _tanssilattia(df: Vector3, nx: int, nz: int, pallo_y: float) -> void:
	var cols := [Color(0.95, 0.2, 0.5), Color(0.25, 0.45, 1.0), Color(1.0, 0.8, 0.2), Color(0.3, 0.9, 0.5)]
	for ix in nx:
		for iz in nz:
			var tile := MeshInstance3D.new()
			tile.mesh = B.boxm(Vector3(0.78, 0.02, 0.78))
			tile.position = df + Vector3((ix - (nx - 1) / 2.0) * 0.8, 0.012, (iz - (nz - 1) / 2.0) * 0.8)
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var c: Color = cols[(ix + iz * 2) % 4]
			m.albedo_color = c
			tile.material_override = m
			tile.set_meta("col", c)
			add_child(tile)
			_tiles.append(tile)
	_ball = Node3D.new()
	_ball.position = df + Vector3(0, pallo_y, 0)
	add_child(_ball)
	var ballm := B.mesh(_ball, B.sphere(0.25 if nx > 3 else 0.18, 12), Vector3.ZERO, Color(0.85, 0.85, 0.9))
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.85, 0.87, 0.92)
	bm.metallic = 1.0
	bm.roughness = 0.1
	ballm.material_override = bm
	var vaijeri := _wall_h() - pallo_y
	B.mesh(self, B.cyl(0.01, 0.01, vaijeri, 4), df + Vector3(0, pallo_y + vaijeri / 2.0, 0), Color(0.3, 0.3, 0.3))
	for i in 3:
		_lights.append(_light(df + Vector3((i - 1) * nx * 0.3, pallo_y - 0.2, -0.6), [Color(1.0, 0.25, 0.6), Color(0.3, 0.4, 1.0), Color(1.0, 0.8, 0.3)][i], 0.9, 4.0))


func _build_marilyn() -> void:
	_tanssilattia(Vector3(-2.6, 0, 1.0), 5, 3, 2.6)
	# DJ-koppi -X-nurkassa: pöytä, levysoittimet ja kaiuttimet.
	var dj := Vector3(-HALF.x + 0.9, 0, -2.4)
	B.solid(self, Vector3(1.0, 1.05, 1.6), dj + Vector3(-0.1, 0.52, 0), Color(0.12, 0.12, 0.14))
	for dz: float in [-0.4, 0.4]:
		B.mesh(self, B.cyl(0.17, 0.17, 0.03, 18), dj + Vector3(-0.1, 1.08, dz), Color(0.05, 0.05, 0.05))
		B.mesh(self, B.cyl(0.05, 0.05, 0.035, 10), dj + Vector3(-0.1, 1.09, dz), Color(0.9, 0.2, 0.2))
	for dz: float in [-1.2, 1.2]:
		B.solid(self, Vector3(0.5, 1.2, 0.5), dj + Vector3(-0.2, 0.6, dz), Color(0.08, 0.08, 0.09))
		B.mesh(self, B.cyl(0.15, 0.15, 0.03, 14), dj + Vector3(0.06, 0.8, dz), Color(0.25, 0.25, 0.27), Vector3(0, 0, 90))
	var djs := B.sign_plate(self, "DJ", Color(0.1, 0.06, 0.1), Color(0.4, 0.9, 1.0), 0.2, 34)
	djs.position = Vector3(-HALF.x + 0.13, 2.2, -2.4)
	djs.rotation.y = PI / 2.0
	# Sohvaryhmät +X-puolella: punainen sametti, matala pöytä.
	var velvet := Color(0.6, 0.06, 0.12)
	var seats := []
	for sz: float in [-0.6, 2.4]:
		var sc := Vector3(4.6, 0, sz)
		B.solid(self, Vector3(2.4, 0.45, 0.5), sc + Vector3(0, 0.225, -0.85), velvet)  # sohva taka
		B.mesh(self, B.boxm(Vector3(2.4, 0.6, 0.18)), sc + Vector3(0, 0.75, -1.14), velvet.darkened(0.2))
		_table(sc, 0.45, Color(0.12, 0.1, 0.1))
		seats.append([sc + Vector3(-0.6, 0, -0.82), Vector3(0, 0, 1)])  # pohkeet irti sohvan etureunasta
		seats.append([sc + Vector3(0.6, 0, -0.82), Vector3(0, 0, 1)])
	set_meta("seats", seats)
	set_meta("sofa", true)
	# Kehystetty juliste: vaalea kiharapää tähtien keskellä ja nimi (tyylitelty, ei kuva oikeasta ihmisestä).
	var px := 4.6
	B.mesh(self, B.boxm(Vector3(1.4, 1.2, 0.05)), Vector3(px, 1.9, -HALF.y + 0.1), Color(0.8, 0.65, 0.25))
	B.mesh(self, B.boxm(Vector3(1.25, 1.05, 0.06)), Vector3(px, 1.9, -HALF.y + 0.11), Color(0.95, 0.3, 0.55))
	B.mesh(self, B.sphere(0.24, 12), Vector3(px, 2.0, -HALF.y + 0.18), Color(0.98, 0.88, 0.5), Vector3.ZERO)
	B.mesh(self, B.sphere(0.16, 10), Vector3(px, 1.95, -HALF.y + 0.28), Color(0.98, 0.82, 0.72))
	B.mesh(self, B.boxm(Vector3(0.08, 0.03, 0.02)), Vector3(px, 1.88, -HALF.y + 0.43), Color(0.85, 0.1, 0.2))
	var pl := B.sign_plate(self, "MARILYN", Color(0.95, 0.3, 0.55), Color(1.0, 0.95, 0.95), 0.14, 28)
	pl.position = Vector3(px, 1.52, -HALF.y + 0.16)
	# Narikka oven vieressä.
	B.solid(self, Vector3(0.5, 1.0, 1.4), Vector3(HALF.x - 0.35, 0.5, HALF.y - 2.4), Color(0.2, 0.1, 0.12))
	var nr := B.sign_plate(self, "NARIKKA 5 MK", Color(0.97, 0.95, 0.9), Color(0.3, 0.05, 0.1), 0.13, 24)
	nr.position = Vector3(HALF.x - 0.13, 1.8, HALF.y - 2.4)
	nr.rotation.y = -PI / 2.0
	_light(Vector3(0, 2.5, -2.6), Color(1.0, 0.6, 0.7), 0.6, 6.0)
	_light(Vector3(4.6, 2.4, 1.0), Color(1.0, 0.5, 0.4), 0.5, 5.0)


func _build_kympin() -> void:
	# Liitutaulu: hinnat.
	B.mesh(self, B.boxm(Vector3(1.4, 1.0, 0.05)), Vector3(-4.6, 1.9, -HALF.y + 0.1), Color(0.45, 0.3, 0.15))
	B.mesh(self, B.boxm(Vector3(1.28, 0.88, 0.06)), Vector3(-4.6, 1.9, -HALF.y + 0.11), Color(0.08, 0.12, 0.08))
	var chalk := B.label(self, "TUOPPI 12 MK\nKAKS 24 MK\nMAKKARA 12 MK", Vector3(-4.6, 1.9, -HALF.y + 0.16), 22, Color(0.95, 0.95, 0.9))
	chalk.outline_size = 0
	# Telkkari seinätelineessä +X-takanurkassa: ravit.
	var tv := Vector3(4.4, 2.2, -HALF.y + 0.5)
	B.mesh(self, B.boxm(Vector3(0.9, 0.7, 0.6)), tv, Color(0.12, 0.12, 0.13))
	var scr := B.mesh(self, B.boxm(Vector3(0.75, 0.55, 0.02)), tv + Vector3(0, 0, 0.31), Color.WHITE)
	scr.material_override = B.unshaded(Color(0.25, 0.45, 0.3))
	B.mesh(self, B.boxm(Vector3(0.1, 0.1, 0.6)), tv + Vector3(0, 0.4, -0.3), Color(0.3, 0.3, 0.3))
	_tv = B.label(self, "TOTO · RAVIT", tv + Vector3(0, 0, 0.33), 14, Color(1.0, 1.0, 0.8))
	_tv.pixel_size = 0.0035
	_tv.width = 200.0
	_tv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pajatso(Vector3(HALF.x - 0.35, 0, -0.4))
	# Naulakko ja takit oven vieressä.
	B.mesh(self, B.boxm(Vector3(0.06, 0.06, 1.2)), Vector3(HALF.x - 0.15, 1.8, HALF.y - 2.3), Color(0.35, 0.22, 0.12))
	for k in 3:
		B.mesh(self, B.boxm(Vector3(0.12, 0.8, 0.35)), Vector3(HALF.x - 0.22, 1.35, HALF.y - 2.7 + k * 0.4),
			[Color(0.2, 0.25, 0.35), Color(0.35, 0.3, 0.2), Color(0.15, 0.15, 0.15)][k])
	var seats := _table_set(Vector3(-2.8, 0, 1.8), [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)], Color(0.4, 0.25, 0.12))
	_table_set(Vector3(1.0, 0, 1.6), [Vector3(-1, 0, 0), Vector3(1, 0, 0)], Color(0.4, 0.25, 0.12))
	_table_set(Vector3(3.6, 0, 0.2), [Vector3(0, 0, -1)], Color(0.4, 0.25, 0.12))
	set_meta("seats", seats)
	for l in [Vector3(-3.0, 2.6, 0.5), Vector3(2.0, 2.6, 0.5), Vector3(0, 2.6, -2.6)]:
		_light(l, Color(1.0, 0.88, 0.65), 0.7, 7.0)


func _build_titty() -> void:
	# Lava: musta kiiltävä taso, reunassa valonauha ja portaat; peilit takaseinällä ja tanko keskellä.
	var sc := Vector3(STAGE.get_center().x, 0, STAGE.get_center().y)
	B.solid(self, Vector3(STAGE.size.x, STAGE_Y, STAGE.size.y), sc + Vector3(0, STAGE_Y / 2.0, 0), Color(0.05, 0.04, 0.05))
	var top := B.mesh(self, B.boxm(Vector3(STAGE.size.x, 0.01, STAGE.size.y)), sc + Vector3(0, STAGE_Y + 0.005, 0), Color.WHITE)
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.06, 0.04, 0.06)
	tm.roughness = 0.08
	tm.metallic_specular = 1.0
	top.material_override = tm
	for k in 14:  # valonauha lavan etureunassa
		var bulb := B.mesh(self, B.sphere(0.035, 8), Vector3(STAGE.end.x + 0.01, STAGE_Y - 0.08, STAGE.position.y + 0.2 + k * 0.4), Color.WHITE)
		bulb.material_override = B.unshaded(Color(1.0, 0.85, 0.4))
	B.mesh(self, B.boxm(Vector3(0.4, 0.2, 1.0)), Vector3(STAGE.end.x + 0.2, 0.1, STAGE.end.y - 0.7), Color(0.1, 0.08, 0.1))  # porras
	var mirror := B.mesh(self, B.boxm(Vector3(0.03, 2.2, 4.4)), Vector3(-HALF.x + 0.12, STAGE_Y + 1.3, sc.z), Color.WHITE)
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.55, 0.5, 0.6)
	mm.metallic = 0.9
	mm.roughness = 0.05
	mirror.material_override = mm
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.9, 0.9, 0.93)
	pm.metallic = 1.0
	pm.roughness = 0.12
	var pole := B.mesh(self, B.cyl(0.025, 0.025, _wall_h() - STAGE_Y, 14), POLE + Vector3(0, STAGE_Y + (_wall_h() - STAGE_Y) / 2.0, 0), Color.WHITE)
	pole.material_override = pm
	for y: float in [STAGE_Y + 0.01, _wall_h() - 0.02]:
		var flange := B.mesh(self, B.cyl(0.08, 0.08, 0.03, 16), POLE + Vector3(0, y, 0), Color.WHITE)
		flange.material_override = pm
	# Valoraide: alapinta näkyy vain alhaalta (lavan kamerat), jotta salin yläkamera näkee lavalle ja tanssijan.
	var raide := B.mesh(self, PlaneMesh.new(), sc + Vector3(0, _wall_h() - 0.12, 0), Color(0.06, 0.05, 0.06))
	(raide.mesh as PlaneMesh).size = Vector2(STAGE.size.x + 0.4, STAGE.size.y + 0.4)
	raide.rotation.x = PI
	B.mesh(self, B.boxm(Vector3(0.05, 0.12, STAGE.size.y + 0.4)), Vector3(STAGE.end.x + 0.2, _wall_h() - 0.06, sc.z), Color(0.06, 0.05, 0.06))
	# Neonputket seinillä ja verhot lavan sivuilla.
	for z: float in [STAGE.position.y + 0.1, STAGE.end.y - 0.1]:
		B.mesh(self, B.boxm(Vector3(STAGE.size.x - 0.4, 2.4, 0.08)), Vector3(sc.x, STAGE_Y + 1.2, z), Color(0.45, 0.02, 0.1))
	for i in 3:
		var neon := B.mesh(self, B.boxm(Vector3(2.4, 0.05, 0.05)), Vector3(1.0 + i * 0.1, 2.2 - i * 0.18, HALF.y - 0.12), Color.WHITE)
		neon.material_override = B.unshaded([Color(1.0, 0.2, 0.6), Color(0.3, 0.6, 1.0), Color(1.0, 0.2, 0.6)][i])
	var cocktail := B.sign_plate(self, "SHOW 22.00", Color(0.08, 0.02, 0.06), Color(1.0, 0.3, 0.55), 0.22, 40, Color(1.0, 0.3, 0.55))
	cocktail.position = Vector3(HALF.x - 0.13, 2.0, -1.0)  # kabinetin etuseinän (z -2,0) edessä
	cocktail.rotation.y = -PI / 2.0
	var rules := B.sign_plate(self, "EI KOSKETA ESIINTYJÄÄ", Color(0.97, 0.95, 0.9), Color(0.6, 0.05, 0.1), 0.12, 22)
	rules.position = Vector3(STAGE.end.x - 0.2, STAGE_Y + 2.1, STAGE.end.y + 0.02)
	# Yleisön pöydät lavan edessä, tuolit lavaan päin (-X = lava).
	var seats := []
	for t: Vector3 in [Vector3(-1.9, 0, -1.6), Vector3(-1.9, 0, 0.8), Vector3(0.4, 0, -0.4), Vector3(0.6, 0, 2.0)]:
		seats.append_array(_table_set(t, [Vector3(1, 0, 0)] if t.x < 0.0 else [Vector3(1, 0, 0), Vector3(0, 0, 1)], Color(0.1, 0.06, 0.08),
			Color(0.45, 0.05, 0.1), Vector3.INF if t.x < 0.0 else POLE))
	set_meta("seats", seats)
	for i in 3:
		_lights.append(_light(POLE + Vector3(1.2, 2.6, -1.4 + i * 1.4), [Color(1.0, 0.15, 0.4), Color(0.6, 0.2, 1.0), Color(1.0, 0.3, 0.2)][i], 1.0, 4.5))
	_light(Vector3(0, 2.5, -2.6), Color(1.0, 0.35, 0.45), 0.5, 6.0)
	_light(Vector3(2.0, 2.5, 1.5), Color(0.9, 0.3, 0.5), 0.4, 6.0)
	kabinetti = Kabinetti.new()
	add_child(kabinetti)
	kabinetti.rakenna()


## Kabinetin E-piste (Maken pelastuksen jälkeen samana iltana, main.gd _kabinetti_day).
func kabinetti_auki(on: bool) -> void:
	if kabinetti == null:
		return
	if on:
		spots["kabinetti"] = [Kabinetti.PISTE, "[E] Kabinetti (Tiffany odottaa)"]
	else:
		spots.erase("kabinetti")


## Amatööriesitys alkaa tai loppuu: tanssija väistää lavan takanurkkaan (ja palaa tankoon).
func set_show(on: bool) -> void:
	if stage_dancer == null:
		return
	stage_dancer.position = (Vector3(STAGE.position.x + 0.5, STAGE_Y, STAGE.position.y + 0.6) if on else POLE + Vector3(0.55, STAGE_Y, 0.2))
	stage_dancer.rotation.y = B.yaw_to(Vector3(1, 0, 0.3))
	var body: Node3D = stage_dancer.get_meta("tormays", null)
	if body != null:
		body.position = stage_dancer.position
	if stage_snake != null:
		stage_snake.dancing = not on
		stage_snake.new_show()
	else:
		stage_dancer.play("Idle" if on else "Dance", 0.3)


## Riisutun yläosan heittokohta: lavan etureuna 0,25 m sisäpuolella tanssijan katsesuunnassa (lavan pinnalla).
func _throw_target() -> Vector3:
	var p := POLE + Vector3(0.55, STAGE_Y, 0.2)
	var dir := Vector3(1, 0, 0.3).normalized()
	var t := (STAGE.end.x - 0.25 - p.x) / dir.x
	return Vector3(p.x + dir.x * t, STAGE_Y, p.z + dir.z * t)


## Käärmetanssin vaiheet: yleisö huutaa (kaarmetanssi.gd vaihe).
func _on_show_vaihe(nimi: String) -> void:
	if _seated.is_empty() or not active:
		return
	var lines := {"riisuu": ["Wuuu!", "Jeee!", "Nyt alkaa show!"], "heitto": ["Tänne päin!", "Heitä mulle!"],
		"tupsut": ["Pyöritä!", "Ne pyörii!", "Kato, propellit!"]}
	if not lines.has(nimi):
		return
	var who := _seated.duplicate()
	who.shuffle()
	for i in mini(2, who.size()):
		say(who[i], (lines[nimi] as Array).pick_random(), 2.6)


# --- Väki -------------------------------------------------------------------------

## Istuja: alustava asento heti (Pose.seat), ja jakkaralla (chair, Seat.spot) Pose.sit tarkentaa kontaktit, kun verkko
## on paistettavissa (_tarkenna_istujat). Sohvalla (Marilyn) ei ole Seat.spotia, se jää alustavaan asentoon.
func _seat(look: Dictionary, at: Vector3, face: Vector3, sofa := false, chair: Node3D = null) -> Node3D:
	var c := Looks.make(self, look)
	c.play("Sitting_Idle", 0.0)
	c.anim.advance(randf_range(0.0, 2.0))
	c.set_meta("sitting", true)
	Pose.seat(c, face, at + Vector3(0, 0.45 if sofa else SEAT_Y, 0))
	Pose.feet_to_floor(c, at.y, face)
	if chair != null:
		c.set_meta("tuoli", chair)
		_tarkennus.append(c)
	var body := StaticBody3D.new()
	body.position = at
	body.add_child(B.capsule_shape(0.3, 1.4))
	add_child(body)
	_bubbles[c] = B.bubble(c, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
	_seated.append(c)
	return c


## Jakkaran istujat Pose.sit:llä, kun hahmo on ollut puussa 4 ruutua (verkko paistuu, ks. kamppa_interior.gd
## _tarkenna_vieraat). Ajetaan _process:ssa: vapautettu istuja putoaa listalta.
func _tarkenna_istujat() -> void:
	if _tarkennus.is_empty():
		return
	var f := Engine.get_process_frames()
	var lista := _tarkennus
	_tarkennus = []
	for c in lista:
		if not is_instance_valid(c) or c.is_queued_for_deletion():
			continue
		if not c.is_inside_tree() or f < int(c.get("born_frame")) + 4:
			_tarkennus.append(c)
			continue
		var chair: Node3D = c.get_meta("tuoli")
		Pose.sit(c, chair, Pose.SUORA)
		c.set_meta("istuu_valmis", true)


func _stand(look: Dictionary, at: Vector3, face: Vector3, anim := "Idle") -> Node3D:
	var c := Looks.make(self, look)
	c.position = at
	c.rotation.y = B.yaw_to(face)
	c.play(anim, 0.0)
	c.anim.advance(randf_range(0.0, 2.0))
	var body := StaticBody3D.new()
	body.position = at
	body.add_child(B.capsule_shape(0.3, 1.6))
	add_child(body)
	c.set_meta("tormays", body)  # set_show siirtää törmäyskappaleen hahmon mukana
	_bubbles[c] = B.bubble(c, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
	return c


## Kainuun prikaatin varusmies iltalomalla palvelusasussa (värit kuten rikos/lomamiehet.gd), baretti taskussa.
static func _varusmies(tukka: Color, pituus: float) -> Dictionary:
	return {"shirt": Color(0.42, 0.44, 0.34), "pants": Color(0.29, 0.31, 0.23), "shoes": Color(0.08, 0.08, 0.08), "shoe": "tyokenka",
		"hair": "Hair_Buzzed", "hair_color": tukka, "height": pituus}


func _build_people() -> void:
	var seats: Array = get_meta("seats", [])
	var sofa: bool = get_meta("sofa", false)
	var bz := -HALF.y + 0.55
	match kind:
		"domino":
			bartender = _stand({"shirt": Color(0.15, 0.15, 0.17), "pants": Color(0.1, 0.1, 0.12), "shoes": Color(0.05, 0.05, 0.05),
				"hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.25, 0.2), "beard": true, "height": 1.86, "belly": 0.6}, Vector3(0.6, 0, bz), Vector3(0, 0, 1))
			var looks := [
				{"shirt": Color(0.2, 0.22, 0.35), "pants": Color(0.18, 0.2, 0.3), "shoes": Color(0.1, 0.08, 0.06), "shoe": "tyokenka",
					"hair": "Hair_SimpleParted", "hair_color": Color(0.35, 0.3, 0.25), "beard": true, "height": 1.8, "belly": 0.7},
				{"shirt": Color(0.08, 0.08, 0.08), "pants": Color(0.15, 0.2, 0.35), "shoes": Color(0.1, 0.1, 0.1), "shoe": "saapas",
					"hair": "Hair_Long", "hair_color": Color(0.25, 0.18, 0.1), "height": 1.82},
				{"model": "female", "shirt": Color(0.55, 0.1, 0.15), "pants": Color(0.12, 0.12, 0.2), "shoes": Color(0.1, 0.1, 0.1),
					"hair": "Hair_Long", "hair_color": Color(0.8, 0.7, 0.45), "height": 1.64},
				_varusmies(Color(0.35, 0.25, 0.15), 1.8), _varusmies(Color(0.6, 0.45, 0.25), 1.75),
			]
			for d: Array in [[_varusmies(Color(0.2, 0.14, 0.1), 1.83), Vector3(1.1, 0.02, -0.6), Vector3(1, 0, 0.4)],
				[{"model": "female", "shirt": Color(0.9, 0.2, 0.55), "pants": Color(0.1, 0.1, 0.15), "shoes": Color(0.9, 0.9, 0.9),
					"hair": "Hair_Buns", "hair_color": Color(0.9, 0.8, 0.5), "height": 1.66}, Vector3(2.2, 0.02, -0.6), Vector3(-1, 0, 0.4)]]:
				var c := _stand(d[0], d[1], d[2], "Dance")
				_dancers.append(c)
				_people.append(c)
			for i in mini(seats.size(), looks.size()):
				_seat(looks[i], seats[i][0], seats[i][1], false, seats[i][2] if (seats[i] as Array).size() > 2 else null)
		"marilyn":
			bartender = _stand({"model": "female", "shirt": Color(0.95, 0.95, 0.95), "pants": Color(0.08, 0.08, 0.1), "shoes": Color(0.05, 0.05, 0.05),
				"hair": "Hair_Buns", "hair_color": Color(0.9, 0.8, 0.5), "height": 1.68}, Vector3(0.6, 0, bz), Vector3(0, 0, 1))
			_people.append(_stand({"shirt": Color(0.1, 0.1, 0.12), "pants": Color(0.1, 0.1, 0.12), "shoes": Color(0.9, 0.9, 0.9), "shoe": "lenkkari",
				"hair": "Hair_SimpleParted", "hair_color": Color(0.15, 0.1, 0.08), "height": 1.78}, Vector3(-HALF.x + 0.35, 0, -2.4), Vector3(1, 0, 0)))
			var dancers := [
				[{"model": "female", "shirt": Color(0.9, 0.2, 0.55), "pants": Color(0.1, 0.1, 0.15), "shoes": Color(0.9, 0.9, 0.9),
					"hair": "Hair_Long", "hair_color": Color(0.95, 0.85, 0.5), "height": 1.66}, Vector3(-3.4, 0, 0.6), Vector3(1, 0, 0.3)],
				[{"shirt": Color(0.2, 0.45, 0.8), "pants": Color(0.15, 0.2, 0.35), "shoes": Color(0.15, 0.1, 0.08),
					"hair": "Hair_Buzzed", "hair_color": Color(0.4, 0.3, 0.2), "height": 1.82}, Vector3(-2.2, 0, 0.4), Vector3(-1, 0, 0.3)],
				[{"model": "female", "shirt": Color(0.3, 0.75, 0.6), "pants": Color(0.12, 0.12, 0.2), "shoes": Color(0.1, 0.1, 0.1),
					"hair": "Hair_Buns", "hair_color": Color(0.35, 0.2, 0.1), "height": 1.62}, Vector3(-2.0, 0, 1.6), Vector3(-0.5, 0, -1)],
			]
			for d: Array in dancers:
				var c := _stand(d[0], d[1], d[2], "Dance")
				_dancers.append(c)
				_people.append(c)
			var looks := [
				{"model": "female", "shirt": Color(0.95, 0.75, 0.2), "pants": Color(0.1, 0.1, 0.1), "shoes": Color(0.1, 0.1, 0.1),
					"hair": "Hair_Long", "hair_color": Color(0.2, 0.12, 0.08), "height": 1.65},
				{"shirt": Color(0.55, 0.55, 0.58), "pants": Color(0.1, 0.1, 0.12), "shoes": Color(0.05, 0.05, 0.05), "shoe": "nauhakenka",
					"hair": "Hair_SimpleParted", "hair_color": Color(0.5, 0.35, 0.2), "height": 1.8},
				{"model": "female", "shirt": Color(0.15, 0.15, 0.4), "pants": Color(0.1, 0.1, 0.12), "shoes": Color(0.1, 0.1, 0.1),
					"hair": "Hair_Buns", "hair_color": Color(0.85, 0.5, 0.25), "height": 1.67},
			]
			for i in mini(seats.size(), looks.size()):
				_seat(looks[i], seats[i][0], seats[i][1], sofa, seats[i][2] if (seats[i] as Array).size() > 2 else null)
		"kympin_paikka":
			bartender = _stand({"model": "female", "shirt": Color(0.5, 0.15, 0.2), "pants": Color(0.2, 0.2, 0.25), "shoes": Color(0.15, 0.12, 0.1),
				"hair": "Hair_Buns", "iakas": true, "hair_color": Color(0.75, 0.72, 0.68), "height": 1.62, "belly": 0.5}, Vector3(0.6, 0, bz), Vector3(0, 0, 1))
			var looks := [Looks.GRANDPAS[0], Looks.GRANDPAS[1],
				{"shirt": Color(0.4, 0.45, 0.3), "pants": Color(0.25, 0.25, 0.3), "shoes": Color(0.15, 0.1, 0.08), "shoe": "tyokenka",
					"hair": "Hair_Buzzed", "old": true, "hair_color": Color(0.6, 0.6, 0.58), "beard": true, "height": 1.76, "belly": 0.8}]
			for i in mini(seats.size(), looks.size()):
				_seat(looks[i], seats[i][0], seats[i][1], false, seats[i][2] if (seats[i] as Array).size() > 2 else null)
		"titty_twister":
			bartender = _stand({"shirt": Color(0.08, 0.08, 0.1), "pants": Color(0.08, 0.08, 0.1), "shoes": Color(0.05, 0.05, 0.05),
				"hair": "Hair_Long", "hair_color": Color(0.1, 0.08, 0.06), "height": 1.8}, Vector3(0.6, 0, bz), Vector3(0, 0, 1))
			bouncer = _stand({"shirt": Color(0.05, 0.05, 0.06), "pants": Color(0.06, 0.06, 0.07), "shoes": Color(0.03, 0.03, 0.03), "shoe": "saapas",
				"hair": "Hair_Buzzed", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.92, "bulk": 0.6, "shoulders": 0.6, "muscle": 0.4},
				Vector3(HALF.x - 1.6, 0, HALF.y - 1.9), Vector3(-1, 0, 0))
			_people.append(bouncer)
			stage_dancer = _stand(STRIPPARI_LOOK,
				POLE + Vector3(0.55, STAGE_Y, 0.2), Vector3(1, 0, 0.3), "Dance")
			_dancers.append(stage_dancer)
			stage_snake = Kaarmetanssi.new()  # käärmetanssi pyyttonin kanssa
			stage_snake.setup(stage_dancer)
			stage_snake.land_target = _throw_target()
			stage_snake.tanko = Vector3(POLE.x, STAGE_Y, POLE.z)  # tankokävely tangon ympäri
			stage_snake.vaihe.connect(_on_show_vaihe)
			kuristus = MakenKuristus.new()
			add_child(kuristus)
			kuristus.setup(self)
			var looks := [
				{"shirt": Color(0.35, 0.35, 0.4), "pants": Color(0.2, 0.22, 0.35), "shoes": Color(0.1, 0.08, 0.06), "shoe": "tyokenka",
					"hair": "Hair_SimpleParted", "hair_color": Color(0.4, 0.32, 0.22), "beard": true, "height": 1.78, "belly": 0.6},
				{"shirt": Color(0.6, 0.15, 0.1), "pants": Color(0.15, 0.2, 0.35), "shoes": Color(0.9, 0.9, 0.9), "shoe": "lenkkari",
					"hair": "Hair_Buzzed", "hair_color": Color(0.7, 0.55, 0.3), "height": 1.84},
				Looks.GRANDPAS[2],
				{"shirt": Color(0.15, 0.3, 0.2), "pants": Color(0.12, 0.12, 0.14), "shoes": Color(0.1, 0.1, 0.1), "shoe": "nauhakenka",
					"hair": "Hair_SimpleParted", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.76},
				{"model": "female", "shirt": Color(0.9, 0.85, 0.3), "pants": Color(0.1, 0.1, 0.15), "shoes": Color(0.1, 0.1, 0.1),
					"hair": "Hair_Buns", "hair_color": Color(0.5, 0.25, 0.12), "height": 1.66},
			]
			for i in mini(seats.size(), looks.size()):
				_seat(looks[i], seats[i][0], seats[i][1], false, seats[i][2] if (seats[i] as Array).size() > 2 else null)
	_people.append(bartender)
