extends "res://scripts/rikos/osa.gd"
## Vaalan amikset ja Talbot Horizon (#104). Ammattikoulun auto-osaston pihalla Teollisuustiellä (vaala_amis.gd) Masa,
## Pertza, Make ja Jipe yrittävät saada romun Talbot Horizonin kuntoon. Pelaaja auttaa: korjaus (horizon_korjaus_game.gd:
## akku, tulpanjohdot, kiilahihna), sitten auto pohjamaalataan ja pelaaja maalaa sen vapaalla kädellä pihalla
## (horizon_maalaus_game.gd). Maalattu kuva (HorizonMaali-atlas) on auton väritys: se tallentuu ja sama auto ajaa sen
## jälkeen liikenteessä Vaalan tiellä (mopo_trip.gd) ja Kajaanin kaduilla (kajaani.gd), Masa ratissa.
## Vaiheet: 0 = romu pihalla, 1 = korjaus kesken (korjattu = tehtyjen korjausvaiheiden määrä), 2 = korjattu ja
## pohjamaalattu (maalaus tekemättä tai kesken), 3 = valmis ja liikenteessä. Hahmot ja paikan yksityiskohdat ovat keksittyjä.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Maali := preload("res://scripts/horizon_maali.gd")
const VaalaAmis := preload("res://scripts/vaala_amis.gd")
const MaalausPeli := preload("res://scripts/horizon_maalaus_game.gd")
const Moottori := preload("res://scripts/horizon_moottori.gd")
const KORJAUS_POLKU := "res://scripts/horizon_korjaus_game.gd"

const KILPI := "VAA-104"
const HAALARI := Color(0.13, 0.2, 0.42)
const LOOKS := {
	# Masa: porukan pomo, haalarin yläosa vyötäröllä (valkoinen t-paita), siilitukka.
	"masa": {"kuka": "masa", "shirt": Color(0.9, 0.9, 0.86), "pants": HAALARI, "shoes": Color(0.08, 0.07, 0.06), "shoe": "saapas", "hair": "Hair_Buzzed",
		"hair_color": Color(0.35, 0.25, 0.14), "height": 1.8, "belly": 0.25, "bulk": 0.25, "skin": Color(0.97, 0.82, 0.72)},
	# Pertza: pitkä ja laiha, pitkä tukka, koko haalari.
	"pertza": {"kuka": "pertza", "shirt": HAALARI, "pants": HAALARI, "shoes": Color(0.08, 0.07, 0.06), "shoe": "saapas", "hair": "Hair_Long",
		"hair_color": Color(0.16, 0.11, 0.07), "long_hair": true, "height": 1.86, "belly": 0.0, "bulk": -0.25, "skin": Color(0.98, 0.85, 0.76)},
	# Make: lyhyt ja tanakka, punainen flanelli haalarin alla.
	"make": {"kuka": "make_amis", "shirt": Color(0.6, 0.12, 0.1), "flannel": true, "pants": HAALARI, "shoes": Color(0.1, 0.08, 0.06), "shoe": "saapas",
		"hair": "Hair_SimpleParted", "hair_color": Color(0.55, 0.42, 0.22), "height": 1.7, "belly": 0.55, "bulk": 0.3, "skin": Color(0.98, 0.83, 0.74)},
	# Jipe: nuorin, vaalea tukka, haalari ja lenkkarit.
	"jipe": {"kuka": "jipe", "shirt": HAALARI, "pants": HAALARI, "shoes": Color(0.9, 0.9, 0.88), "shoe": "lenkkari", "hair": "Hair_SimpleParted",
		"hair_color": Color(0.82, 0.7, 0.4), "height": 1.74, "belly": 0.1, "bulk": -0.1, "skin": Color(0.99, 0.86, 0.78)},
}
const JUTUT := {
	"pertza": ["Talbot Horizon. Vuoden auto aikanaan, usko tai älä. Tää yksilö on vuoden ruostein.",
		"Opettaja sano, että jos tää menee katsastuksesta läpi, kaikki saa kiitettävän. Ei mee."],
	"make": ["Mä hitsasin helmat. Älä potki niitä.", "Ranskalainen auto, Uudessakaupungissa koottu. Kumpikaan ei oo eduksi."],
	"jipe": ["Mä oon vasta ekalla. Mä saan pitää lamppua.", "Masa sano, että kun tää on valmis, ajetaan Kajaaniin pillurallia."],
}

var vaihe := 0
## Akku (#169 luku 4: "löytynyt" vai ostettu): ennen korjausta valitaan, mistä uusi akku tulee. "loytynyt" = Pertzan akku
## halvalla, ei kysellä mistä (harmaa: kuumuus +5, lippu akku_loytynyt); "ostettu" = uusi K-Marketista (rehellinen).
## Korjaus aukeaa vasta valinnan jälkeen.
const AKKU_LOYTYNYT := 22.0  # puoleen hintaan (tarinarunko luku 4)
const AKKU_UUSI := 45.0
var akku := ""
var korjattu := 0  # tehdyt korjausvaiheet (0–3)
var maali: Image  # maalikuva (vaiheesta 2 alkaen)
var maalauksia := 0  # montako kertaa maalaus on viety valmiiksi

var _piha := {}  # {world, root, gy, npc: {nimi: hahmo}}
var _auto: Node3D  # pihan Horizon
var _auto_tila := ""  # "romu", "pohja" tai "" (ei autoa pihalla)
var _tex: ImageTexture  # maalikuva tekstuurina (pihan auto ja liikenteen autot jakavat sen)
var _mat: ShaderMaterial
var _peli: Node  # käynnissä oleva minipeli (korjaus tai maalaus)
var _lahella := ""
var _uusinta := false  # valmis auto tuotu pihalle uutta maalausta varten


func _init() -> void:
	talkers = ["amis_masa", "amis_pertza", "amis_make", "amis_jipe"]  # main.gd TALKERS: "make" on jo toisen hahmon tunnus


func kaynnissa() -> bool:
	return _peli != null and is_instance_valid(_peli)


# --- Piha, hahmot ja auto ----------------------------------------------------------------------------------------------

func _varmista_piha(world: Node3D) -> bool:
	if not _piha.is_empty() and _piha.world == world and is_instance_valid(_piha.root):
		return true
	var a: Dictionary = world.get("amis") if world.get("amis") != null else {}
	if a.is_empty():
		return false
	_piha = {"world": world, "root": a.root, "gy": a.gy, "npc": {}}
	var root: Node3D = a.root
	for nimi: String in VaalaAmis.PAIKAT:
		var ch := Looks.make(root, LOOKS[nimi])
		ch.name = nimi.capitalize()
		_piha.npc[nimi] = ch
	_auto = null
	_auto_tila = ""
	_paikoilleen(false)
	_paivita_auto()
	return true


## Hahmot paikoilleen: työssä auton ympärillä tai katsojina sivussa (maalauksen ajan). Masa on ratissa, kun auto on valmis.
func _paikoilleen(katsojina: bool) -> void:
	if _piha.is_empty():
		return
	var gy: Callable = _piha.gy
	var i := 0
	for nimi: String in VaalaAmis.PAIKAT:
		var ch: Node3D = _piha.npc[nimi]
		var at: Vector3 = VaalaAmis.KATSOJAT[i] if katsojina else VaalaAmis.PAIKAT[nimi][0]
		var face: Vector3 = (VaalaAmis.AUTO_AT - at) if katsojina else VaalaAmis.PAIKAT[nimi][1]
		ch.position = Vector3(at.x, float(gy.call(at.x, at.z)) + 0.02, at.z)
		ch.rotation.y = B.yaw_to(Vector3(face.x, 0, face.z))
		ch.play("Crouch_Idle" if nimi == "make" and not katsojina and vaihe < 3 else "Idle", 0.2)
		ch.visible = not (nimi == "masa" and vaihe >= 3 and not _uusinta)
		i += 1


func _tekstuuri() -> ImageTexture:
	if maali == null:
		maali = Maali.pohja()
	if _tex == null:
		_tex = ImageTexture.create_from_image(maali)
		_mat = Maali.materiaali(_tex)
	return _tex


## Pihan auto vaiheen mukaan: romu (konepelti auki), pohjamaalattu tai maalattu, tai ei autoa (valmis: liikenteessä).
func _paivita_auto() -> void:
	if _piha.is_empty():
		return
	var tila := "romu" if vaihe < 2 else ("pohja" if vaihe == 2 or _uusinta else "")
	if tila == _auto_tila and (tila == "" or (_auto != null and is_instance_valid(_auto))):
		return
	if _auto != null and is_instance_valid(_auto):
		_auto.queue_free()
	_auto = null
	_auto_tila = tila
	if tila == "":
		return
	var root: Node3D = _piha.root
	_auto = Node3D.new()
	_auto.name = "Horizon"
	root.add_child(_auto)
	var at: Vector3 = VaalaAmis.AUTO_AT
	_auto.position = Vector3(at.x, float((_piha.gy as Callable).call(at.x, at.z)), at.z)
	_auto.rotation.y = VaalaAmis.AUTO_YAW
	if tila == "romu":
		Vehicles.horizon(_auto, Color.WHITE, KILPI, Maali.materiaali(ImageTexture.create_from_image(Maali.romu())), true)
		var d: Dictionary = _auto.get_meta("moottoritila")
		if akku != "":
			Moottori.vaihda_uusi(d, akku)
		Moottori.aseta(d, korjattu)
	else:
		_tekstuuri()
		Vehicles.horizon(_auto, Color.WHITE, KILPI, _mat)
	var body := StaticBody3D.new()
	body.add_child(B.box_shape(Vector3(1.66, 1.4, 3.96), Vector3(0, 0.7, 0)))
	_auto.add_child(body)


# --- Tikit -----------------------------------------------------------------------------------------------------------

func tick(_e: bool) -> void:
	var mt: Node = game.mopo_trip
	if mt == null or not mt.active or kaynnissa():
		return
	if vaihe >= 3:
		_liikenteeseen(mt._cars)
	if mt.alue != "vaala":
		return
	var world: Node3D = mt.world_node("vaala")
	if world == null or not world.get("built") or not _varmista_piha(world):
		return
	if game._talk_box.is_open() or game._hint.text != "":
		return
	var walk: Node3D = mt.on_foot if mt.on_foot != null else mt.mopo
	var paras := ""
	var d_min := 2.6
	for nimi: String in _piha.npc:
		var ch: Node3D = _piha.npc[nimi]
		if not ch.visible:
			continue
		var d := Vector2(walk.global_position.x - ch.global_position.x, walk.global_position.z - ch.global_position.z).length()
		if d < d_min:
			d_min = d
			paras = nimi
	if paras != "":
		_lahella = paras
		game._talk_hint("amis_" + paras, _piha.npc[paras], mt.on_foot != null)


func tick_kajaani(_e: bool) -> void:
	var k: Node3D = game.kajaani
	if vaihe >= 3 and k != null and k.built:
		_liikenteeseen(k.cars)


## Yksi liikenteen henkilöauto vaihdetaan pelaajan maalaamaksi Horizoniksi (Masa ratissa). Autot elävät kartan mukana,
## joten vaihto tehdään kerran per auto (meta "horizon").
func _liikenteeseen(cars: Array) -> void:
	for car in cars:
		if is_instance_valid(car) and car.has_meta("horizon"):
			return
	for car in cars:
		if not is_instance_valid(car) or not car.is_inside_tree() or bool(car.get("pentti")) or int(car.get("tuunattu")) >= 0:
			continue
		_tekstuuri()
		var mat := _mat
		car.vaihda_kori(func(c: Node3D) -> void:
			Vehicles.horizon(c, Color.WHITE, KILPI, mat)
			c.kuski_node = Vehicles.kuski(c, "horizon", LOOKS.masa), "horizon")
		car.set_meta("horizon", true)
		return


# --- Puhe ------------------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	if not who in talkers:
		return ""
	who = who.trim_prefix("amis_")
	if who != "masa":
		var j: Array = JUTUT[who]
		if vaihe >= 3:
			return "Se lähti omin voimin pihasta! Masa ajelee sillä nyt kylillä. Sun maalaus näkyy Kajaaniin asti."
		return j[game.day % j.size()]
	match vaihe:
		0:
			if akku != "":
				return "Akku on. Nyt konepellin alle: tulpanjohdot ja hihna."
			return "Morjens. Mä oon Masa, tuo on Pertza, tuolla Make ja Jipe. Tää Talbot Horizon pitäis saada käyntiin ja maaliin, " + \
				"ennen kuin ope palaa. Akku on kuollut, tulpanjohdot sekasin ja hihna vinkuu. Uus akku pitäis ensin saada. " + \
				"Pertzalla ois yks... löytynyt."
		1:
			return "Jatketaanko? Vielä on hommaa konepellin alla."
		2:
			return "Kone käy! Me hiottiin ja vedettiin pohjamaali. Sä saat maalata sen, meillä loppu taide tähän. Purkit on telineessä."
	return "Talbotti on tien päällä. Jos kaduttaa, tuodaan se takas pihaan ja maalaat uusiksi."


func options(who: String, o: Array) -> void:
	if not who in talkers:
		return
	who = who.trim_prefix("amis_")
	if who == "masa" or who == "pertza":
		match vaihe:
			0:
				if akku == "":
					var m: float = game.money
					o.append(game._opt("amikset_akku_loytynyt", "Ota Pertzan \"löytynyt\" akku (%d mk, ei kysellä mistä)" % int(AKKU_LOYTYNYT),
						m >= AKKU_LOYTYNYT, "Rahat ei riitä", true))
					o.append(game._opt("amikset_akku_ostettu", "Osta uusi akku K-Marketista (%d mk)" % int(AKKU_UUSI),
						m >= AKKU_UUSI, "Rahat ei riitä", true))
				else:
					o.append(game._opt("amikset_korjaa", "Auta korjaamaan Talbot (akku, tulpanjohdot, kiilahihna)", true, "", true))
			1:
				o.append(game._opt("amikset_korjaa", "Jatka korjausta (%d / 3 tehty)" % korjattu, true, "", true))
			2:
				o.append(game._opt("amikset_maalaa", "Maalaa Talbot vapaalla kädellä", true, "", true))
			_:
				o.append(game._opt("amikset_uusiksi", "Maalaa Talbot uusiksi (auto tuodaan pihaan)"))
	if who != "masa":
		o.append(game._opt("amikset_juttu", "Mitä kuuluu?"))


func choose(id: String) -> bool:
	if not id.begins_with("amikset_"):
		return false
	match id:
		"amikset_akku_loytynyt", "amikset_akku_ostettu":
			valitse_akku(id.trim_prefix("amikset_akku_"))
			game._talk_box.reply(hello("amis_masa"), game._talk_options())
		"amikset_korjaa":
			game._talk_box.close()
			_aloita_korjaus()
		"amikset_maalaa":
			game._talk_box.close()
			_aloita_maalaus()
		"amikset_uusiksi":
			game._talk_box.close()
			_uusinta = true
			_aloita_maalaus()
		"amikset_juttu":
			var j: Array = JUTUT.get(_lahella, JUTUT.pertza)
			game._talk_box.reply(j[(game.day + 1) % j.size()], game._talk_options())
	return true


# --- Minipelit -------------------------------------------------------------------------------------------------------

func _pysayta() -> void:
	var mt: Node = game.mopo_trip
	mt.stop()
	game._mopo_foot_inside()
	game.state = "mopokisa"
	game._mopo_label.visible = false
	game._compass.visible = false
	game._hud.visible = false


func _jatka() -> void:
	game._hud.visible = true
	game.state = game._vaala_state
	game._mopo_label.visible = true
	game._compass.visible = true
	game._mopo_resume()
	game.mopo_trip._resume_frame = Engine.get_process_frames()
	game._talk_end_frame = Engine.get_process_frames()


## Akun valinta: maksu ja tarinan seuraus. Pertzan akku on harmaata (kuumuus), K-Marketin akku rehellinen.
func valitse_akku(mista: String) -> void:
	if akku != "" or vaihe > 0:
		return
	var t = game.quests.tarina
	if mista == "loytynyt":
		game.money -= AKKU_LOYTYNYT
		akku = "loytynyt"
		t.aseta_lippu("akku_loytynyt")
		t.muuta("kuumuus", 5.0)
		game._show_message("Pertza kaivaa akun takakontista. Kyljessä on raaputettu tarra: \"SAHAN TYÖMAA\". Pertza: \"Älä kysy.\" (%d mk)" %
			int(AKKU_LOYTYNYT), 5.0)
	else:
		game.money -= AKKU_UUSI
		akku = "ostettu"
		t.aseta_lippu("akku_ostettu")
		game._show_message("Haet K-Marketista uuden akun, kuitti taskussa. Masa: \"Tää on niinku virallinen auto nyt.\" (%d mk)" %
			int(AKKU_UUSI), 5.0)
	game._save_game()


func _aloita_korjaus(bot := false) -> void:
	if kaynnissa() or _piha.is_empty() or vaihe >= 2 or akku == "":
		return
	vaihe = 1
	_pysayta()
	_peli = (load(KORJAUS_POLKU) as GDScript).new()
	_peli.aloitus = korjattu
	_peli.bot = bot
	_peli.akku_laji = akku
	_peli.amikset = _piha.npc
	_peli.maa = _maa_autossa
	_peli.vaihe_valmis.connect(func(n: int) -> void: korjattu = maxi(korjattu, n + 1))
	var p := _peli
	_peli.finished.connect(func() -> void: _korjaus_loppu(p.valmis))
	_auto.add_child(_peli)
	game.tilat.first("amikset", 0.2)


## Maan korkeus auton kehyksessä (korjauspelin laatikko, vanha akku ja amisten jalat).
func _maa_autossa(x: float, z: float) -> float:
	var p := _auto.transform * Vector3(x, 0, z)
	return float((_piha.gy as Callable).call(p.x, p.z)) - _auto.position.y


func _korjaus_loppu(ok: bool) -> void:
	if _peli != null and is_instance_valid(_peli):
		_peli.queue_free()
	_peli = null
	_jatka()
	if not ok:
		_paikoilleen(false)
		game._show_message("Jätit korjauksen kesken (%d / 3 tehty). Masa: \"Tuu jatkaan, ei tää itsestään korjaannu.\"" % korjattu, 4.0)
		game._save_game()
		return
	korjattu = 3
	vaihe = 2
	maali = Maali.pohja()
	_tex = null
	_tekstuuri()
	_paivita_auto()
	_paikoilleen(false)
	game.maine = clampf(game.maine + 1.0, 0.0, 100.0)
	var sivu := " Pertza: \"Ja se akku... se on aina ollu tässä autossa, eiks nii?\"" if akku == "loytynyt" else ""
	game._show_message("Talbot käy! Amikset hioivat korin ja vetivät pohjamaalin. Maine +1. Masa: \"Nyt se pitää vielä maalata. Sä saat kunnian.\"" + sivu, 6.0)
	game._save_game()


func _aloita_maalaus(bot := false) -> void:
	if kaynnissa() or _piha.is_empty() or vaihe < 2:
		return
	_tekstuuri()
	_paivita_auto()
	_paikoilleen(true)
	_pysayta()
	var p := MaalausPeli.new()
	p.img = maali
	p.tex = _tex
	p.auto = _auto
	p.bot = bot
	p.transform = _auto.transform
	p.finished.connect(_maalaus_loppu)
	_peli = p
	(_piha.root as Node3D).add_child(p)


func _maalaus_loppu(valmis: bool) -> void:
	var osuus := 0.0
	if _peli != null and is_instance_valid(_peli):
		osuus = _peli.maalattu_osuus
		_peli.queue_free()
	_peli = null
	_jatka()
	if not valmis:
		_uusinta = false
		_paivita_auto()
		_paikoilleen(false)
		game._show_message("Jätit maalauksen kesken. Maalit jäävät autoon: jatka, kun huvittaa." if vaihe < 3
			else "Talbot lähti takaisin tien päälle sillä maalilla, joka siinä nyt on.", 4.0)
		game._save_game()
		return
	var eka := vaihe < 3
	vaihe = 3
	_uusinta = false
	maalauksia += 1
	_paivita_auto()
	_paikoilleen(false)
	Sfx.play("auto_lahto", -2.0)
	Sfx.palaute("voitto")
	if eka:
		game.maine = clampf(game.maine + 2.0, 0.0, 100.0)
		game.mielihyva = clampf(game.mielihyva + 6.0, 0.0, 100.0)
		game.tilat.first("talbot_maalattu", 0.4)
		game._show_message("TALBOT ON VALMIS! Masa hyppäsi rattiin ja kaasutti pihasta. Sinun maalauksesi ajaa nyt Vaalan ja Kajaanin teillä. " +
			"Maine +2, mielihyvä +6.", 7.0)
	else:
		game._show_message("Uusi maali pinnassa. Masa lähti näyttämään sitä kylille.", 4.5)
	game._save_game()
	if B.diag():
		print("AMIKSET maalaus valmis: maalattu osuus %.3f, värejä %d" % [osuus, Maali.vareja(maali)])


# --- Päiväkirja ja tallennus -----------------------------------------------------------------------------------------

func riskit() -> Dictionary:
	if vaihe == 0:
		return {}
	var rivit: Array = ["Akku: " + {"loytynyt": "Pertzan \"löytynyt\"", "ostettu": "uusi K-Marketista", "": "valitsematta"}[akku],
		"Korjaus: %d / 3 (akku, tulpanjohdot, kiilahihna)" % korjattu]
	rivit.append("Maalaus: " + ("valmis, Masa ajaa sillä Vaalassa ja Kajaanissa" if vaihe >= 3 else ("kesken" if vaihe == 2 else "odottaa korjausta")))
	return {"otsikko": "Amisten Talbot Horizon", "rivit": rivit}


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_amikset", "tila", {"vaihe": vaihe, "korjattu": korjattu, "maalauksia": maalauksia, "akku": akku})
	cfg.set_value("rikos_amikset", "maali", Maali.pakkaa(maali) if vaihe >= 2 else "")


func load_from(cfg: ConfigFile) -> void:
	var d: Dictionary = cfg.get_value("rikos_amikset", "tila", {})
	vaihe = int(d.get("vaihe", 0))
	korjattu = int(d.get("korjattu", 0))
	akku = str(d.get("akku", "ostettu" if vaihe > 0 else ""))  # vanha tallennus: korjaus aloitettu = akku hankittu
	maalauksia = int(d.get("maalauksia", 0))
	var img := Maali.pura(str(cfg.get_value("rikos_amikset", "maali", "")))
	if vaihe >= 2:
		maali = img if img != null else Maali.pohja()
	else:
		maali = null
	if _tex != null and maali != null:
		_tex.update(maali)  # jo rakennetut autot (piha, liikenne) saavat ladatun kuvan
	elif maali == null:
		_tex = null
		_mat = null
	_uusinta = false
	_paivita_auto()
	_paikoilleen(false)


# --- Testi (--scene=amikset | amikset_kajaani) ---------------------------------------------------------------------------

var _vikoja := 0


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA amikset: " + t)


func _tf(n: int) -> void:
	for i in n:
		await game.get_tree().process_frame


func _kuva(suffix: String) -> void:
	var path := "user://amikset%s.png" % suffix
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			path = a.substr(7).replace(".png", "%s.png" % suffix)
	await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png(path)
	print("AMIKSET kuva " + path)


func _lahikuva(suffix: String, from: Vector3, at: Vector3, fov := 45.0) -> void:
	var prev: Camera3D = game.get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.far = 3000.0
	game.add_child(cam)
	cam.fov = fov
	cam.look_at_from_position(from, at, Vector3.UP if absf((at - from).normalized().y) < 0.95 else Vector3.FORWARD)
	cam.make_current()
	await _tf(4)
	await _kuva(suffix)
	cam.queue_free()
	if prev != null and is_instance_valid(prev):
		prev.make_current()


func _odota(ehto: Callable, max_f := 3000) -> bool:
	var n := 0
	while n < max_f:
		if ehto.call():
			return true
		await game.get_tree().process_frame
		n += 1
	return false


## Ruutuajan mediaani (ms) n ruudulta.
func _ruutuaika(n: int) -> float:
	var ajat: Array[float] = []
	var t := Time.get_ticks_usec()
	for i in n:
		await game.get_tree().process_frame
		var t2 := Time.get_ticks_usec()
		ajat.append((t2 - t) / 1000.0)
		t = t2
	ajat.sort()
	return ajat[ajat.size() / 2]


## Liikenteen Horizon listasta (meta "horizon") tai null.
func _liikenne_horizon(cars: Array) -> Node3D:
	for car in cars:
		if is_instance_valid(car) and car.has_meta("horizon"):
			return car
	return null


## K12/K13: liikenteessä on tasan yksi Horizon, sen kori käyttää pelaajan maalikuvaa ja se liikkuu vähintään 20 m 10 s:ssa.
func _testi_liikenne(cars: Array, paikka: String, kuva: String) -> void:
	await _odota(func() -> bool: return _liikenne_horizon(cars) != null, 600)
	var car := _liikenne_horizon(cars)
	if car == null:
		_vika("%s: liikenteessä ei ole Horizonia (autoja %d)" % [paikka, cars.size()])
		return
	var n := 0
	for c in cars:
		if is_instance_valid(c) and c.has_meta("horizon"):
			n += 1
	var maali_ok := false
	var pyoria := 0
	for c in car.get_children():
		var mi := c as MeshInstance3D
		if mi != null and mi.mesh is ArrayMesh:
			for s in mi.mesh.get_surface_count():
				var m: Material = mi.mesh.surface_get_material(s)
				if m is ShaderMaterial and (m as ShaderMaterial).get_shader_parameter("maali") == _tex:
					maali_ok = true
		elif c is Node3D and c.get_child_count() == 1 and c.get_child(0) is MeshInstance3D and absf((c as Node3D).position.y - 0.29) < 0.01:
			pyoria += 1
	if n != 1 or not maali_ok or car.malli != "horizon" or car.kuski_node == null:
		_vika("%s: Horizon liikenteessä väärin (kpl %d, maali %s, malli %s, kuski %s)" % [paikka, n, maali_ok, car.malli, car.kuski_node != null])
	if pyoria != 4:
		_vika("%s: Horizonilla %d pyörää" % [paikka, pyoria])
	var p0 := car.global_position
	var matka := 0.0
	var t0 := Time.get_ticks_msec()
	var ed := p0
	while Time.get_ticks_msec() - t0 < 10000:
		await game.get_tree().process_frame
		var d := car.global_position.distance_to(ed)
		if d < 30.0:  # tien päässä auto siirretään uuteen paikkaan: hyppyä ei lasketa matkaksi
			matka += d
		ed = car.global_position
	print("AMIKSET %s: Horizon liikenteessä, ajoi %.0f m / 10 s, paikka %s" % [paikka, matka, car.global_position.round()])
	if matka < 20.0:
		_vika("%s: Horizon ajoi vain %.1f m 10 sekunnissa" % [paikka, matka])
	var fwd := -car.global_basis.z.normalized()
	var sivu := car.global_basis.x.normalized()
	car.set_physics_process(false)
	await _lahikuva(kuva, car.global_position - sivu * 5.5 + fwd * 3.6 + Vector3(0, 1.9, 0), car.global_position + Vector3(0, 0.7, 0), 40.0)
	await _lahikuva(kuva + "_oikea", car.global_position + sivu * 5.5 - fwd * 3.6 + Vector3(0, 1.9, 0), car.global_position + Vector3(0, 0.7, 0), 40.0)
	car.set_physics_process(true)


## Testimaalaus ilman minipeliä (Kajaanin testi): raidat ja pallot pohjamaalin päälle.
func _testimaali() -> Image:
	var img := Maali.pohja()
	for a in 5:
		var r := Maali.alue_rect(a)
		for i in 40:
			var q := r.position + Vector2(float(i) / 39.0, 0.5 + 0.18 * sin(i * 0.5)) * r.size
			Maali.tayta(img, a, q, 0.16, Color(0.85, 0.07, 0.05, 1), 1.0, 0.6)
			Maali.tayta(img, a, q + Vector2(0, 0.2), 0.05, Color(0.98, 0.82, 0.06, 1), 1.0, 0.7)
	return img


func testi(arg: String) -> void:
	_vikoja = 0
	var tw := 0
	while (game.cutscene.busy or game.state != "ulkona") and tw < 600:
		await game.get_tree().process_frame
		tw += 1
	game.trailer_safe = true
	game.clock_min = 13.0 * 60.0
	game._ratsia_stage = "done"
	game._tutka_stage = "done"
	vaihe = 0
	korjattu = 0
	maali = null
	maalauksia = 0
	if arg == "kajaani":
		vaihe = 3
		maali = _testimaali()
		_tex = null
		_tekstuuri()
		game._ensure_kajaani()
		game.kajaani.ensure_built()
		game._enter_kajaani()
		await _tf(30)
		await _testi_liikenne(game.kajaani.cars, "Kajaani", "_40_kajaani")
		print("AMIKSET Kajaani: ruutuaika mediaani %.1f ms" % await _ruutuaika(200))
		game.trailer_safe = false
		print("AMIKSET valmis, vikoja %d" % _vikoja)
		return
	game.mokki.ensure_built()
	game._start_mopo()
	await _tf(20)
	var mt: Node = game.mopo_trip
	var vl: Node3D = mt.vaala
	mt.siirra("vaala", vl.siitari_door, 0.0)
	if not await _odota(func() -> bool: return not _piha.is_empty(), 8000):
		_vika("pihaa ei rakennettu (built %s, amis %s)" % [vl.get("built"), vl.get("amis")])
		print("AMIKSET valmis, vikoja %d" % _vikoja)
		return
	var root: Node3D = _piha.root
	var raha0: float = game.money
	# K14: ennen valmistumista Horizon ei ole liikenteessä eikä mallilistassa.
	if "horizon" in Vehicles.MALLIT or _liikenne_horizon(mt._cars) != null:
		_vika("Horizon liikenteessä ennen valmistumista")
	# K4: pihapiirin talot ovat kartalla, auto on sorakentällä eikä talon sisällä.
	var talot := 0
	for bd in vl.data.buildings:
		if int(bd.id) in [-101016, -101058, -101240]:
			talot += 1
	if talot != 3:
		_vika("pihapiirin taloja kartalla %d / 3" % talot)
	var auto_w := root.to_global(VaalaAmis.AUTO_AT)
	var auto_l := vl.to_local(auto_w)
	print("AMIKSET piha: ovi %s, auto %s, maan korkeus autolla %.2f, reitille %.0f m, talot %d" % [vl.to_local(root.global_position).round(),
		auto_l.round(), vl.h(auto_l.x, auto_l.z), vl.route_dist(Vector2(auto_l.x, auto_l.z)), talot])
	if _auto == null or _auto_tila != "romu":
		_vika("romua ei ole pihalla (tila '%s')" % _auto_tila)
	# Pelaaja mopolla pihalle ja jalan Masan viereen.
	mt.siirra("vaala", vl.to_local(root.to_global(Vector3(6.0, 0.3, 15.0))), 0.0)
	await _tf(10)
	if vl.to_local(mt.mopo.global_position).distance_to(vl.to_local(root.to_global(Vector3(6.0, 0.3, 15.0)))) > 6.0:
		_vika("mopo ei pysy pihalla (reach_clamp siirsi sen %s)" % vl.to_local(mt.mopo.global_position).round())
	if mt.on_foot == null:
		game._mopo_dismount()
	var masa: Node3D = _piha.npc.masa
	game.walker_out.global_position = root.to_global(Vector3(-2.6, 0.3, 5.2))
	await _tf(40)
	game.clock_min = 13.0 * 60.0
	var c := auto_w
	var zf := root.global_basis.z.normalized()
	var xr := root.global_basis.x.normalized()
	await _lahikuva("_01_piha", c + zf * 17.0 - xr * 9.0 + Vector3(0, 6.5, 0), c - zf * 3.0 + Vector3(0, 1.0, 0), 55.0)
	await _lahikuva("_02_ylhaalta", c + Vector3(0, 34.0, 0) - zf * 0.1, c, 60.0)
	await _lahikuva("_03_ovi_kyltti", root.to_global(Vector3(1.0, 2.0, 7.0)), root.to_global(Vector3(1.2, 1.7, 0.0)), 55.0)
	await _lahikuva("_04_romu", c + zf * 4.6 - xr * 4.4 + Vector3(0, 2.2, 0), c + Vector3(0, 0.7, 0) - xr * 0.4, 45.0)
	await _lahikuva("_05_hahmot_edesta", c + zf * 7.5 + Vector3(0, 1.7, 0), c + Vector3(0, 0.9, 0), 50.0)
	await _lahikuva("_06_hahmot_paadysta", c - xr * 8.0 + Vector3(0, 1.7, 0) - zf * 2.0, c + Vector3(0, 0.9, 0) - zf * 2.0, 50.0)
	await _lahikuva("_07_tyopoyta", root.to_global(Vector3(0.5, 1.7, 4.6)), root.to_global(Vector3(3.2, 0.9, 0.9)), 50.0)
	await _lahikuva("_08_kadulta", root.to_global(Vector3(10.0, 1.7, 36.0)), c + Vector3(0, 1.2, 0), 55.0)
	# K5: hahmot oikeita 3D-hahmoja, ei läpimenoja.
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	for nimi: String in _piha.npc:
		var la: int = Asento.solids(_piha.npc[nimi], vl, 2.5)
		if la > 0:
			_vika("%s: läpimenoja %d" % [nimi, la])
	# K6: puhevihje Masalle ja korjausvalinta.
	await _tf(10)
	print("AMIKSET vihje '%s', lähellä '%s', tervehdys '%s'" % [game._hint.text, _lahella, hello("amis_masa")])
	if _lahella != "masa":
		_vika("Masan puhevihje ei auennut (lähellä '%s')" % _lahella)
	_lahella = "masa"
	# K6b: akku valitaan ennen korjausta (luku 4: "löytynyt" vai ostettu).
	akku = ""
	var ids: Array = game._talk_options("amis_masa").map(func(o: Dictionary) -> String: return o.id)
	if not ("amikset_akku_loytynyt" in ids and "amikset_akku_ostettu" in ids) or "amikset_korjaa" in ids:
		_vika("akun valinta ei tarjolla ennen korjausta (%s)" % [ids])
	game.money = maxf(game.money, 100.0)
	var r0: float = game.money
	var k0kuum: float = game.quests.tarina.arvo("kuumuus")
	valitse_akku("loytynyt")
	if akku != "loytynyt" or not is_equal_approx(game.money, r0 - AKKU_LOYTYNYT) or game.quests.tarina.arvo("kuumuus") < k0kuum + 4.9 \
			or not game.quests.tarina.lippu("akku_loytynyt"):
		_vika("löytynyt akku: akku '%s', raha %.0f, kuumuus %.0f" % [akku, game.money, game.quests.tarina.arvo("kuumuus")])
	print("AMIKSET akku '%s', viesti '%s'" % [akku, game._msg.text])
	raha0 = game.money
	var loytyi := false
	for o: Dictionary in game._talk_options("amis_masa"):
		if o.id == "amikset_korjaa" and o.enabled:
			loytyi = true
		if o.id == "amikset_maalaa":
			_vika("maalaus tarjolla ennen korjausta")
	if not loytyi:
		_vika("korjausta ei tarjottu")
	var hud0: bool = game._hud.visible
	# K7: korjaus. Ensin keskeytys ensimmäisen vaiheen jälkeen, sitten jatko samasta kohdasta loppuun.
	_aloita_korjaus(true)
	await _tf(40)
	if not kaynnissa():
		_vika("korjaus ei käynnistynyt")
	await _kuva("_10_korjaus_akku")
	await _odota(func() -> bool: return korjattu >= 1, 9000)
	await _tf(30)
	await _kuva("_11_korjaus_tulpat")
	var ev := InputEventAction.new()  # minipeli lukee keskeytyksen _input:ssa: tapahtuma, ei Input.action_press
	ev.action = "mount"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _tf(3)
	await _tf(15)
	if kaynnissa() or vaihe != 1 or korjattu < 1:
		_vika("korjauksen keskeytys: käynnissä %s, vaihe %d, korjattu %d" % [kaynnissa(), vaihe, korjattu])
	if game.state != game._vaala_state or game._hud.visible != hud0:
		_vika("korjauksen keskeytys: tila ei palautunut (%s)" % game.state)
	print("AMIKSET korjaus keskeytetty: korjattu %d, viesti '%s'" % [korjattu, game._msg.text])
	var k0 := korjattu
	_aloita_korjaus(true)
	await _tf(20)
	if kaynnissa() and int(_peli.vaihe) != k0:
		_vika("korjaus ei jatkunut vaiheesta %d (vaihe %d)" % [k0, int(_peli.vaihe)])
	await _odota(func() -> bool: return korjattu >= 2, 9000)
	await _tf(30)
	await _kuva("_12_korjaus_hihna")
	await _odota(func() -> bool: return not kaynnissa(), 9000)
	await _tf(10)
	print("AMIKSET korjaus valmis: vaihe %d, korjattu %d, auto '%s', viesti '%s'" % [vaihe, korjattu, _auto_tila, game._msg.text])
	if vaihe != 2 or korjattu != 3 or _auto_tila != "pohja" or maali == null:
		_vika("korjauksen jälkeen väärä tila (vaihe %d, korjattu %d, auto '%s')" % [vaihe, korjattu, _auto_tila])
		print("AMIKSET valmis, vikoja %d" % _vikoja)
		return
	await _lahikuva("_13_pohjamaalattu", c + zf * 5.0 - xr * 4.6 + Vector3(0, 2.0, 0), c + Vector3(0, 0.7, 0), 45.0)
	loytyi = false
	for o: Dictionary in game._talk_options("amis_masa"):
		if o.id == "amikset_maalaa" and o.enabled:
			loytyi = true
	if not loytyi:
		_vika("maalausta ei tarjottu korjauksen jälkeen")
	# K8–K10: maalaus.
	_aloita_maalaus(true)
	for i in 6:
		await game.get_tree().physics_frame
	await _tf(10)
	var p: Node3D = _peli
	if not kaynnissa():
		_vika("maalaus ei käynnistynyt")
		print("AMIKSET valmis, vikoja %d" % _vikoja)
		return
	await _kuva("_20_maalaus_alku")
	for nimi: String in _piha.npc:
		var la2: int = Asento.solids(_piha.npc[nimi], vl, 2.5)
		if la2 > 0:
			_vika("%s katsojana: läpimenoja %d" % [nimi, la2])
	p.testi_valmis()
	await _tf(3)
	if not kaynnissa():
		_vika("maalaamaton auto kelpasi valmiiksi")
		print("AMIKSET valmis, vikoja %d" % _vikoja)
		return
	# K9: punainen tussiviiva vasemman kyljen yli: kuvan piste viivan kohdalla on punainen, vieressä pohjamaali.
	var pun: Color = MaalausPeli.VARIT[0][1]
	p.testi_nakyma(0)
	p.testi_vari(0)
	p.testi_suutin(0)
	await _tf(3)
	var osumia: int = p.testi_veto(Vector2(0.3, 0.56), Vector2(0.7, 0.56), 40)
	var o1: Dictionary = p.testi_osuma(Vector2(0.5, 0.56))
	var o2: Dictionary = p.testi_osuma(Vector2(0.5, 0.5))
	var lasi: Dictionary = p.testi_osuma(Vector2(0.58, 0.42))  # etuoven lasin keskeltä (A-pilari on 0,45:n kohdalla)
	if o1.is_empty() or not o1.kori or o2.is_empty() or not o2.kori:
		_vika("säde ei osu koriin vasemman kyljen keskellä (%s / %s)" % [o1, o2])
	else:
		var m1 := Maali.uv_m(o1.p, o1.n) * Maali.PX
		var m2 := Maali.uv_m(o2.p, o2.n) * Maali.PX
		var c1 := maali.get_pixel(int(m1.x), int(m1.y))
		var c2 := maali.get_pixel(int(m2.x), int(m2.y))
		print("AMIKSET tussiviiva: osumia %d / 41, osuma %s n %s -> kuvan piste %s = %s; vieressä %s = %s" % [osumia, (o1.p as Vector3).snapped(Vector3.ONE * 0.01),
			(o1.n as Vector3).snapped(Vector3.ONE * 0.01), m1.round(), c1, m2.round(), c2])
		if absf(c1.r - pun.r) > 8.0 / 255.0 or absf(c1.g - pun.g) > 8.0 / 255.0 or absf(c1.b - pun.b) > 8.0 / 255.0 or c1.a < 0.95:
			_vika("viivan kohdalla kuvan piste ei ole punainen (%s)" % c1)
		if c2.a > 0.05 or absf(c2.r - Maali.POHJAMAALI.r) > 0.06:
			_vika("maalaamaton kohta ei ole pohjamaalia (%s)" % c2)
	print("AMIKSET lasi: osuma %s" % [lasi])
	if lasi.is_empty() or lasi.kori:
		_vika("ikkunan kohdalla säde osuu koriin tai ohi (lasin pitää pysäyttää eikä maalautua)")
	await _kuva("_21_maalaus_tussi")
	# Kumoa: veto pois.
	var ennen := maali.get_data().duplicate()
	p.testi_vari(5)
	p.testi_suutin(2)
	p.testi_veto(Vector2(0.3, 0.6), Vector2(0.7, 0.62), 30)
	if maali.get_data() == ennen:
		_vika("maaliruiskun veto ei muuttanut kuvaa")
	p.testi_kumoa()
	if maali.get_data() != ennen:
		_vika("kumoa ei palauttanut kuvaa")
	# Maalaus joka näkymässä: iso pohjaväri maaliruiskulla, raidat spraylla ja kuviot tussilla.
	var ms0 := Time.get_ticks_msec()
	var varit := [[5, 1, 2], [3, 2, 7], [0, 7, 8], [6, 4, 8], [1, 8, 7]]
	for v in MaalausPeli.NAKYMAT.size():
		p.testi_nakyma(v)
		await _tf(2)
		p.testi_vari(varit[v][0])
		p.testi_suutin(2)
		for k in 9:
			var y := 0.34 + k * 0.045
			p.testi_veto(Vector2(0.14, y), Vector2(0.86, y), 44)
		p.testi_vari(varit[v][1])
		p.testi_suutin(1)
		for k in 3:
			var pts: Array[Vector2] = []
			for i in 30:
				pts.append(Vector2(0.2 + i * 0.02, 0.5 + k * 0.05 + 0.03 * sin(i * 0.7 + k)))
			for i in pts.size() - 1:
				p.testi_veto(pts[i], pts[i + 1], 2)
		p.testi_vari(varit[v][2])
		p.testi_suutin(0)
		for k in 6:
			var kc := Vector2(0.3 + k * 0.08, 0.47)
			for i in 12:
				p.testi_veto(kc + Vector2(cos(i * TAU / 12.0), sin(i * TAU / 12.0) * 1.7) * 0.012,
					kc + Vector2(cos((i + 1) * TAU / 12.0), sin((i + 1) * TAU / 12.0) * 1.7) * 0.012, 2)
		await _tf(3)
		await _kuva("_22_maalaus_nakyma%d" % v)
	print("AMIKSET maalaus: %d ms viidelle näkymälle, värejä kuvassa %d, ruutuaika maalauksessa %.1f ms" % [Time.get_ticks_msec() - ms0, Maali.vareja(maali),
		await _ruutuaika(120)])
	maali.save_png(_atlas_polku())
	if Maali.vareja(maali) < 3:
		_vika("maalattu kuva on lähes yksivärinen (%d väriä)" % Maali.vareja(maali))
	var m0: float = game.maine
	p.testi_valmis()
	await _tf(10)
	print("AMIKSET maalaus valmis: vaihe %d, pihan auto '%s', Masa näkyy %s, maine %+.1f, viesti '%s'" % [vaihe, _auto_tila, masa.visible, game.maine - m0, game._msg.text])
	if kaynnissa() or vaihe != 3 or _auto != null or masa.visible or maalauksia != 1:
		_vika("maalauksen jälkeen väärä tila (vaihe %d, auto '%s', Masa %s)" % [vaihe, _auto_tila, masa.visible])
	if game.state != game._vaala_state or game._hud.visible != hud0:
		_vika("maalauksen jälkeen tila ei palautunut (%s)" % game.state)
	if absf(game.maine - m0 - 2.0) > 0.01 and game.maine < 99.9:
		_vika("maine %+.2f, piti olla +2" % (game.maine - m0))
	await _lahikuva("_30_piha_valmis", c + zf * 15.0 - xr * 8.0 + Vector3(0, 5.5, 0), c - zf * 3.0 + Vector3(0, 1.0, 0), 55.0)
	# K11: tallennus ja lataus palauttavat saman kuvan.
	var data0 := maali.get_data().duplicate()
	var cfg := ConfigFile.new()
	save_to(cfg)
	vaihe = 0
	maali = null
	load_from(cfg)
	if vaihe != 3 or korjattu != 3 or maali == null or maali.get_data() != data0:
		_vika("tallennus ja lataus ei palauta maalausta (vaihe %d, kuva %s)" % [vaihe, maali != null])
	print("AMIKSET tallennus: maalikuva %d merkkiä, päiväkirja %s" % [str(cfg.get_value("rikos_amikset", "maali", "")).length(), str(riskit())])
	# K12: maalattu auto liikenteessä Vaalan tiellä.
	mt.siirra("vaala", vl.siitari_door, 0.0)
	await _tf(30)
	await _testi_liikenne(mt._cars, "Vaala", "_31_vaala_liikenne")
	print("AMIKSET Vaala: ruutuaika mediaani %.1f ms" % await _ruutuaika(200))
	# Uusintamaalaus: auto tuodaan pihaan, keskeytys vie sen takaisin tielle.
	mt.siirra("vaala", vl.to_local(root.to_global(Vector3(6.0, 0.3, 15.0))), 0.0)
	await _tf(20)
	_uusinta = true
	_aloita_maalaus(true)
	await _tf(10)
	if not kaynnissa() or _auto == null:
		_vika("uusintamaalaus ei käynnistynyt")
	else:
		await _kuva("_32_uusinta")
		_peli.testi_keskeyta()
		await _tf(10)
		if kaynnissa() or _auto != null or vaihe != 3:
			_vika("uusinnan keskeytys jätti auton pihaan (vaihe %d)" % vaihe)
	game.money = raha0
	game.trailer_safe = false
	print("AMIKSET valmis, vikoja %d" % _vikoja)


func _atlas_polku() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_atlas.png")
	return "user://amikset_atlas.png"
