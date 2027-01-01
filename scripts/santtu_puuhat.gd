extends Node
## Santtu puuhastelee mökin pihalla: istuu kannolla kahvikupin kanssa, nousee välillä puuhapaikalle (hommien ja
## minipelien paikat) tekemään paikkaan liittyvää puuhaa ja palaa kannolle tai jatkaa seuraavaan paikkaan.
## Hommien katsominen (main.gd _santtu_watch) menee edelle: main.gd asettaa enabled = false, ja puuha keskeytyy.
## Santtu ei puuhaa paikassa, jossa pelaaja on (väistää), eikä tee tänään annettuja hommia itse (pending).
## mokki.gd:n lapsi; paikat mökin kehyksessä.

const B := preload("res://scripts/build.gd")
const Pose := preload("res://scripts/pose.gd")
const Halkopino := preload("res://scripts/halkopino.gd")
const SanttuTyo := preload("res://scripts/santtu_tyo.gd")
const Tk := preload("res://scripts/pihatyokalut.gd")
const Ruoka := preload("res://scripts/ruoka_mallit.gd")
const PumppuMalli := preload("res://scripts/pumppu_malli.gd")
## Työliikkeen vaihe, josta puuha alkaa (0 = isku): kirves alkaa uuden halon hakemisesta, talikko työnnöstä.
const ALKUVAIHE := {"kirves": 0.12, "saha": 0.35, "talikko": 0.72, "tikat": 0.40, "onki": 0.35}

## main.gd asettaa joka ruudulla: saako puuhata, pelaajan paikka mökin kehyksessä (INF = sisällä tai muualla)
## ja tänään tekemättä olevat Santun hommat.
var enabled := false
var player_local := Vector3.INF
var pending: Array = []

var mokki: Node3D
var _spots: Array = []
var _state := "home"  # home, go (kävelee paikalle), work (puuhaa), back (palaa kannolle)
var _t := 25.0  # home: aika seuraavaan puuhaan, work: aikaa jäljellä
var _spot := {}
var _step := 0
var _beat_t := 0.0
var _beat_len := 1.0  # nykyisen tahdin pituus: työliikkeen vaihe = 1 - _beat_t / _beat_len
var _beat_back := -1.0
var _line_t := 0.0
var _work_t := 0.0
var _last_id := ""
var _hidden := false
var _woodpile: Node3D
var _woodpile_n := 0
var _fx: Array = []  # [node, ttl]


func _ready() -> void:
	_t = randf_range(20.0, 40.0)


# --- Puuhapaikat ----------------------------------------------------------------------------------

## Paikat (mökin kehys): at = seisomapaikka, look = katse, via = välipisteet (laiturille), anim = perusasento,
## beat = tahti (s), kohde = työn kohta mökin kehyksessä (SanttuTyo.KOHTEET, jos puuttuu), beat_anim = tahdissa toistettava liike, sound / fx = tahdin ääni ja efekti, prop = esine
## kädessä, task = Santun homma (ei puuhata, jos se on tänään pelaajan), use = pelaajan toimintopaikka [piste, säde].
func _build_spots() -> void:
	var M := mokki
	var chop: Vector3 = M.PUU_CHOP_LOCAL
	var saw: Vector3 = M.PUU_SAW_LOCAL
	var halko: Vector3 = M.HALKO_LOCAL
	var dock: Vector3 = M.DOCK_LOCAL
	var dock_in := [Vector3(dock.x - 1.8, 0, 28.0), Vector3(dock.x, 0, M.dock_body.position.z + 1.0)] if M.dock_body != null else []
	var dock_out := dock_in.duplicate()
	dock_out.reverse()
	var fix_z: float = M.dock_body.position.z + roundf((M.DOCK_FIX_LOCAL.z - M.dock_body.position.z) / 0.55) * 0.55 \
		if M.dock_body != null else M.DOCK_FIX_LOCAL.z
	var pump: Vector3 = M.pump_local()
	var kitku := _kitkupaikka(M.LAWN_RECT)
	var board: Vector3 = M.dart_board_center()
	# Työn kohdat: pölkyn päällä seisovan halon pää, tukin yläpinta sahauskohdassa, kompostin pinta, mopon moottorin ja pumpun pultti.
	var halon_paa := chop + Vector3(0, M.h(chop.x, chop.z) + M.PUU_CHOP_TOP + 0.30, 0)
	var sahaus: Vector3 = saw + Vector3(0, M.h(saw.x, saw.z) + 1.015, M.PUU_SAHAUS_Z)
	var komposti: Vector3 = M.KOMPOSTI_LOCAL + Vector3(0.05, M.h(M.KOMPOSTI_LOCAL.x, M.KOMPOSTI_LOCAL.z) + 0.6, 0)
	var mopo_etu := Vector3.LEFT  # mopon kyljestä moottoriin, Santun katse
	var mutteri: Vector3 = M.MOPO_LOCAL
	if M.mopo_parked != null:
		var mt: Transform3D = M.mopo_parked.transform
		mopo_etu = mt.basis.x
		mutteri = mt * Vector3(-0.122, 0.35, 0.07)
	var pultti: Vector3 = M.pumppu.transform * PumppuMalli.PULTTI  # äänenvaimentimen suoja
	var sauna_ala: Vector3 = M.SAUNA_C + Vector3(-3.4, 0, 2.2)  # terassin portaiden alapää
	var smoker := Vector3(-12.6, 0, 17.3)
	_spots = [
		{"id": "halko", "task": "puut", "use": [chop, 1.4], "weight": 1.2,
			"steps": [{"at": chop + Vector3(0, 0, -0.88), "look": chop, "anim": "Idle", "beat": 4.6, "kohde": halon_paa,
				"sound": "axe", "fx": "halot", "prop": "kirves"}],
			"lines": ["Pari pölkkyä vielä, ni riittää saunaan.", "Kuivaa koivua. Halkeaa ku ajatus.", "Tällä kirveellä halkasin jo isän kanssa.",
				"Tasainen pää alas, vino ylös. Sitä ei unohda."]},
		{"id": "saha", "task": "puut", "use": [saw, 1.6],
			"steps": [{"at": sahaus + Vector3(-0.55, 0, -0.2), "look": sahaus + Vector3(0, 0, -0.2), "anim": "Idle", "beat": 1.3, "kohde": sahaus,
				"sound": "saw", "fx": "puru", "prop": "saha"}],
			"lines": ["Pitkät vedot, ei hätäilyä.", "Saha on terävä. Mää teroitin sen ite.", "Reilu kolmekymmentä senttiä on hyvä pölkky."]},
		{"id": "syli", "use": [halko, 1.4], "weight": 0.8,
			"steps": [{"at": halko + Vector3(0, 0, -0.3), "look": halko + Vector3(0, 0, 1.0), "anim": "Idle", "once": "PickUp_Table", "dur": 2.4,
				"sound": "cloth", "fx": "pinosta", "prop": "tyhja", "prop_after": "halot"},
				{"at": Vector3(5.2, 0, 16.9), "look": Vector3(5.2, 0, 18.0), "anim": "Idle", "once": "PickUp_Table", "dur": 2.4,
				"sound": "cloth", "fx": "pino", "prop": "halot", "prop_after": ""}],
			"lines": ["Syli halkoja saunan seinälle. Talvella kiittää.", "Puita ei oo koskaan liikaa."]},
		{"id": "sauna", "task": "savusauna", "use": [M.SAUNA_LOCAL, 2.2],
			"steps": [{"via": [sauna_ala], "at": Vector3(5.1, 0, 21.45), "look": Vector3(5.1, 0, 20.4), "anim": "Idle", "beat_anim": "Interact", "beat": 3.5,
				"sound": "water", "fx": "hoyry", "prop": "kiulu"}],
			"back": [Vector3(M.SAUNA_C.x - 2.1, 0, 21.3), sauna_ala],
			"lines": ["Kiuas tarvii vähän vettä, ettei kivet halkea.", "Savusauna on mökin sydän.", "Tuo savun haju. Ei sitä voita mikään."]},
		{"id": "palju", "task": "palju", "use": [M.TUB_LOCAL, 1.7], "cond": "palju",
			"steps": [{"at": M.TUB_LOCAL + Vector3(1.35, 0, -0.5), "look": M.TUB_LOCAL, "anim": "Crouch_Idle", "beat": 6.0,
				"sound": "water"}],
			"lines": ["Vielä kylmää. Illaksi lämpiää.", "Vesi on kirkasta, järvivettä.", "Paljussa tähtiä katellessa, siinä on elämä."]},
		{"id": "savustin", "task": "savustus", "use": [M.KITCHEN_LOCAL, 1.6],
			"steps": [{"at": M.KITCHEN_LOCAL, "look": smoker, "anim": "Idle", "beat_anim": "Interact", "beat": 4.0,
				"sound": "door_close", "fx": "savu"}],
			"lines": ["Savustin on mun lempilapsi.", "Kahdeksankymmentä–sataankakskymmentä astetta, muista.",
				"Lepällä ja koivulla tulee parhaat maut."]},
		{"id": "tikka", "use": [M.DART_LOCAL + Vector3(0, 0, 1.5), 2.8],  # heittopaikka, lentorata ja taulu, josta kisa alkaa
			"steps": [{"at": M.DART_LOCAL, "look": board, "anim": "Idle", "beat": 2.8,
				"sound": "whoosh", "fx": "tikka", "prop": "tikat"}],
			"lines": ["Melkein! Kakskymppi on tuolla ylhäällä.", "Harjottelen, ettet sää voita mua.", "Bullseye! No ei ihan.",
				"Tikka on keskittymislaji. Ja kaljalaji."]},
		{"id": "onki", "use": [dock, 2.2], "weight": 1.2,
			"steps": [{"via": dock_in, "at": dock + Vector3(0.45, 0, 0.75), "look": dock + Vector3(0.45, 0, 6.0), "anim": "Sitting_Idle",
				"sit_deck": true, "beat": 7.0, "sound": "airo", "fx": "kala", "prop": "onki"}],
			"back": dock_out,
			"lines": ["Tärppää, tärppää... ei tärppää.", "Ahvenet on syvällä tänään.", "Onkiminen on meditaatiota.",
				"Täällä on hauki, jonka nimi on Pertti. Ei oo vielä saatu."]},
		{"id": "naputus", "task": "laituri", "use": [Vector3(dock.x, 0, fix_z - 0.6), 1.4],
			"steps": [{"via": dock_in, "at": Vector3(dock.x + 0.14, 0, fix_z - 1.11), "look": Vector3(dock.x + 0.14, 0, fix_z),  # viimeisellä ehjällä laudalla
				"anim": "Fixing_Kneeling", "beat": 1.1, "sound": "vasara_metalli", "prop": "vasara"}],
			"back": dock_out,
			"lines": ["Naula päähän, ei peukaloon.", "Laituri on mun ylpeys.", "Tää lauta narisee. Naputellaan."]},
		{"id": "pingis", "use": [M.PINGIS_LOCAL, 1.8],
			"steps": [{"at": M.PINGIS_LOCAL + Vector3(1.2, 0, 0.1), "look": M.PINGIS_KENTTA + Vector3(-4.0, 0, 0.5), "anim": "Idle",
				"beat": 0.55, "sound": "pingis", "fx": "pallo", "prop": "maila"}],
			"lines": ["Pompotellaan. Syöttö on mun vahvuus.", "Kakskymmentä kertaa putkeen! Ei kun yheksäntoista.",
				"Haasta mut, jos uskallat."]},
		{"id": "huussi", "task": "huussi", "use": [M.HUUSSI_HATCH_LOCAL, 1.3], "weight": 0.6,
			"steps": [{"at": M.HUUSSI_LOCAL + Vector3(0, 0, 1.3), "look": M.HUUSSI_LOCAL, "anim": "Idle", "huussi": true, "dur": 14.0}],
			"lines": ["Mökkiradio soi... no, joku soi.", "Lehti on vuodelta 2009. Hyvä lehti.", "Tää on mökin paras paikka miettiä."]},
		{"id": "komposti", "task": "huussi", "use": [M.KOMPOSTI_LOCAL, 1.9],
			"steps": [{"at": M.KOMPOSTI_LOCAL + Vector3(1.10, 0, 0), "look": M.KOMPOSTI_LOCAL, "anim": "Idle", "beat": 4.4, "kohde": komposti,
				"sound": "step_grass", "fx": "multa", "prop": "talikko"}],
			"lines": ["Komposti tarvii happea.", "Tästä tulee ensi kesänä perunamaa.", "Mullan tuoksu. Ihanaa."]},
		{"id": "nurmi", "task": "nurmi", "use": [M.LAWN_MOWER_LOCAL, 1.6],
			"steps": [{"at": kitku[0], "look": kitku[1], "anim": "Fixing_Kneeling", "beat": 4.0, "sound": "cloth", "prop": "polvi"}],
			"lines": ["Voikukat pois, ennen ku ne leviää.", "Rikkaruohot on sitkeitä ku Vaalan mummot.", "Nurmikko on mökin käyntikortti."]},
		{"id": "ranni", "task": "ranni", "use": [M.LADDER_LOCAL, 1.5],
			"steps": [{"at": M.LADDER_LOCAL + Vector3(0.9, 0, -0.7), "look": M.LADDER_LOCAL + Vector3(0.0, 0, 0.8), "anim": "Idle",
				"beat_anim": "Interact", "beat": 5.0, "sound": "bike_clunk"}],
			"lines": ["Tukossa taas. Koivu pudottaa kaiken rännin.", "Tikkaat on tukevat. Melkein.", "Ensi viikolla putsaan. Tai sää."]},
		{"id": "mopo", "use": [M.MOPO_LOCAL, 1.8], "cond": "mopo",
			"steps": [_kylki(mutteri, mopo_etu).merged({"anim": "Fixing_Kneeling", "beat": 1.9,
				"sound": "bike_clunk", "fx": "mopo", "prop": "jakoavain"})],
			"lines": ["Karburaattori kaipaa säätöä.", "Paapelin mopo on vanhempi ku sää.", "Kun se käy, se käy. Melkein aina."]},
		{"id": "pumppu", "task": "palju", "use": [pump, 1.5],
			"steps": [_kylki(pultti, Vector3.LEFT).merged({"anim": "Fixing_Kneeling", "beat": 2.6, "sound": "bike_clunk",
				"prop": "jakoavain", "varsi": Vector3(-112.0, 26.0, 20.0)})],  # varsi irti ilmansuodattimen kyljestä
			"lines": ["Pumppu on oikukas. Ku Pertti-hauki.", "Bensaa on, kipinää ei.", "Pärähti! No ei sittenkään."]},
		{"id": "lava", "use": [M.HUNT_LOCAL, 2.4], "weight": 0.3,
			"steps": [{"at": M.HUNT_LOCAL + Vector3(0.0, 0, 1.0), "look": Vector3(M.HUNT_GLADE.x, 0, M.HUNT_GLADE.y), "anim": "Idle",
				"beat": 6.0, "prop": "kiikari"}],
			"lines": ["Metso näky! Tai kanto.", "Riistapolulla on jäniksen jälkiä.", "Hirviä ei ammuta. Ei oo lupaa."]},
	]


## Polvipaikka pultin edessä: katse suuntaan etu, pultti SanttuTyo.KOHTEET.jakoavain:n kohdalla (0,08 m oikealla, 0,52 m edessä).
static func _kylki(pultti: Vector3, etu: Vector3) -> Dictionary:
	var k: Vector3 = SanttuTyo.KOHTEET.jakoavain
	var oikea := etu.cross(Vector3.UP)
	var at := pultti - oikea * k.x + etu * k.z
	at.y = 0.0
	return {"at": at, "look": at + etu, "kohde": pultti}


# --- Kulku ----------------------------------------------------------------------------------------

## Puuhaako Santtu jotain juuri nyt (E-juttu kertoo puuhasta).
func working() -> bool:
	return _state == "work" and not _spot.is_empty()


func chat_line() -> String:
	return _rivi() if working() else ""


## Puuhan repliikki: palju "lämpiää" vain, kun kamiina palaa (V-625).
func _rivi() -> String:
	var r: Array = _spot.lines
	if not mokki.tub_fire_on:
		r = r.filter(func(l: String) -> bool: return not "lämpiää" in l)
	return r.pick_random() if not r.is_empty() else ""


func current_id() -> String:
	return _spot.get("id", "") if _state in ["go", "work"] else ""


func _process(delta: float) -> void:
	if mokki == null or not mokki.built or mokki._rakentuu:  # paikat lasketaan valmiista pihasta (laituri, pumppu)
		return
	if _spots.is_empty():
		_build_spots()
	_fx_tick(delta)
	if not enabled:
		if _state != "home":
			_abort()
		return
	match _state:
		"home":
			# Minipelin tai hommien katsomisen jälkeen Santtu voi seistä muualla: takaisin kannolle.
			if mokki.santtu_arrived():
				mokki.santtu_go_home()
				return
			if mokki.santtu_out():
				return
			_t -= delta
			if _t <= 0.0:
				_pick()
		"go":
			if _player_in_use():
				_yield()
			elif mokki.santtu_arrived():
				_begin_step()
		"work":
			_work(delta)
		"back":
			if not mokki.santtu_out():
				_state = "home"
				_t = randf_range(40.0, 80.0)


func _ok(sp: Dictionary) -> bool:
	if sp.has("task") and sp.task in pending:
		return false
	if _near_player(sp.use[0], sp.use[1] + 2.5):
		return false
	match sp.get("cond", ""):
		"palju":
			return mokki.palju_level >= 0.9 and not mokki.pump_on
		"mopo":
			return mokki.mopo_parked != null and mokki.mopo_parked.visible
	return true


func _near_player(p: Vector3, r: float) -> bool:
	if player_local == Vector3.INF:
		return false
	return Vector2(player_local.x - p.x, player_local.z - p.z).length() < r


func _player_in_use() -> bool:
	return _near_player(_spot.use[0], _spot.use[1] + 0.4)


func _pick() -> void:
	var cands: Array = _spots.filter(func(sp): return sp.id != _last_id and _ok(sp))
	if cands.is_empty():
		_t = randf_range(15.0, 30.0)
		_go_home()
		return
	var total := 0.0
	for sp in cands:
		total += sp.get("weight", 1.0)
	var r := randf() * total
	for sp in cands:
		r -= sp.get("weight", 1.0)
		if r <= 0.0:
			_spot = sp
			break
	if _spot.is_empty() or not _spot in cands:
		_spot = cands[-1]
	_last_id = _spot.id
	_step = 0
	_go_step()


func _go_step() -> void:
	var st: Dictionary = _spot.steps[_step]
	var pts: Array = st.get("via", []).duplicate()
	pts.append(st.at)
	mokki.santtu_walk(pts, st.look)
	_state = "go"


func _begin_step() -> void:
	var st: Dictionary = _spot.steps[_step]
	_state = "work"
	_work_t = 0.0
	_t = st.get("dur", randf_range(18.0, 30.0))
	_beat_len = st.get("beat", 1.0)
	_beat_t = 0.6
	if SanttuTyo.KOHTEET.has(st.get("prop", "")) or st.get("prop", "") in ["maila", "tikat"]:
		_beat_t = maxf(_beat_len * (1.0 - float(ALKUVAIHE.get(st.prop, 0.5))), 1.6 if st.anim == "Fixing_Kneeling" else 0.0)
	_beat_back = -1.0
	var s: Node3D = mokki.santtu
	s.rotation.y = B.yaw_to(st.look - s.position)
	s.play(st.anim, 0.3)
	if st.get("sit_deck", false):
		# Laiturin reunalla: pakarat kannen pinnalle ja jalat reunan yli roikkumaan (Pose.seat + jalka-IK lattiana vesi).
		var deck_y: float = mokki.walk_y(s.position.x, s.position.z)
		var front := Vector3(0, 0, 1)
		Pose.seat(s, front, Vector3(s.position.x, deck_y, s.position.z + 0.1))
		Pose.feet_to_floor(s, deck_y - 0.4, front)
	if st.has("prop"):
		var kohde := Vector3.INF
		if st.has("kohde"):
			kohde = s.transform.affine_inverse() * (st.kohde as Vector3)
		elif st.prop == "onki":
			kohde = s.transform.affine_inverse() * Vector3(s.position.x, _vesi(s.position + Vector3(0, 0, 3.3)), s.position.z + 3.3)
		mokki.santtu_prop(st.prop, kohde)
		if st.has("varsi") and mokki.tyo != null:
			mokki.tyo.varsi = st.varsi
	if st.has("once"):
		s.restart(st.once, 0.15)
		_beat_back = s.anim_length(st.once) * 0.9
		_sound(st.get("sound", ""), st.at)
		_beat_t = 999.0
	if st.has("fx") and st.has("once"):
		_effect(st.fx, st)
	if _step == 0 and _near_player(st.at, 30.0):
		_line_t = randf_range(4.0, 8.0)
		mokki.say(_rivi(), 3.8)
	else:
		_line_t = randf_range(8.0, 12.0)


func _work(delta: float) -> void:
	var st: Dictionary = _spot.steps[_step]
	var s: Node3D = mokki.santtu
	_work_t += delta
	_t -= delta
	if _player_in_use():
		_yield()
		return
	if st.get("huussi", false):
		_huussi_tick(st)
	if _beat_back >= 0.0:
		_beat_back -= delta
		if _beat_back < 0.0:
			s.play(st.anim, 0.25)
	_beat_t -= delta
	if _beat_t <= 0.0 and st.has("beat"):
		_beat_len = st.beat * randf_range(0.85, 1.15)
		_beat_t = _beat_len
		if st.has("beat_anim"):
			s.restart(st.beat_anim, 0.12)
			_beat_back = minf(s.anim_length(st.beat_anim), st.beat * 0.8)
		_sound(st.get("sound", ""), st.at)
		if st.has("fx"):
			_effect(st.fx, st)
	if mokki.tyo != null:
		mokki.tyo.paivita(clampf(1.0 - _beat_t / _beat_len, 0.0, 1.0), _work_t)
	_line_t -= delta
	if _line_t <= 0.0:
		_line_t = randf_range(9.0, 14.0)
		if _near_player(st.at, 25.0):
			mokki.say(_rivi(), 3.8)
	if _t <= 0.0:
		_end_step(st)


func _end_step(st: Dictionary) -> void:
	mokki.santtu_prop(st.get("prop_after", ""))  # työkalu jää paikalleen
	if _step + 1 < (_spot.steps as Array).size():
		_step += 1
		_go_step()
		return
	if randf() < 0.6 and not _spot.has("back"):
		_pick()
	else:
		_go_home()


func _go_home() -> void:
	_unhide()
	var via: Array = _spot.get("back", []).duplicate() if _state == "work" else []
	mokki.santtu_go_home(via)
	_state = "back"


## Pelaaja tuli puuhapaikalle: Santtu väistää.
func _yield() -> void:
	mokki.say(["No tee sää, mää meen kahville.", "Ai sää tuut tähän? Ole hyvä vaan.", "Jatka sää, mää lepään vähän."].pick_random(), 3.2)
	_go_home()


## Hommat tai minipeli vievät Santun: puuha pois (paikka jää main.gd:n ohjaukseen).
func _abort() -> void:
	_unhide()
	if _state == "work" and not _spot.is_empty() and _spot.steps[_step].get("sit_deck", false):
		mokki.santtu.clear_ik()  # istumisen jalka-IK pois
	mokki.santtu_prop("")
	_state = "home"
	_spot = {}
	_t = randf_range(20.0, 40.0)


func _unhide() -> void:
	if _hidden:
		_hidden = false
		mokki.santtu.visible = true


## Huussi: ovi auki, Santtu sisään, mökkiradio ja ovi kiinni.
func _huussi_tick(st: Dictionary) -> void:
	var s: Node3D = mokki.santtu
	if not _hidden and _work_t > 1.0 and _work_t < 12.0:
		_hidden = true
		s.visible = false
		_sound("door", st.at)
	if _hidden and _work_t > 5.0 and not _spot.has("_pieru"):
		_spot = _spot.duplicate()
		_spot["_pieru"] = true
		_sound("fart", st.at)
		if _near_player(st.at, 25.0):
			mokki.say(_rivi(), 3.8)
	if _hidden and _work_t >= 12.0:
		_unhide()
		_sound("door_close", st.at)
		s.play("Idle", 0.2)


# --- Äänet ja efektit -----------------------------------------------------------------------------

func _sound(name: String, at: Vector3) -> void:
	if name == "" or player_local == Vector3.INF:
		return
	if Vector2(player_local.x - at.x, player_local.z - at.z).length() > 30.0:
		return
	var g: Vector3 = mokki.to_global(Vector3(at.x, mokki.h(at.x, at.z) + 1.0, at.z))
	Sfx.play_at(g, name, -4.0, randf_range(0.95, 1.05))


func _effect(kind: String, st: Dictionary) -> void:
	var M := mokki
	match kind:
		"halot":
			_puolikkaat(M.PUU_CHOP_LOCAL + Vector3(0, M.h(M.PUU_CHOP_LOCAL.x, M.PUU_CHOP_LOCAL.z) + M.PUU_CHOP_TOP, 0))
		"puru":
			_muruja(st.kohde + Vector3(0, -0.12, 0), Color(0.86, 0.73, 0.50), 0.005)
		"hoyry":
			_puff(Vector3(4.0, 1.4, 19.65), Color(0.95, 0.95, 0.95, 0.4), 0.18)
		"savu":
			_puff(Vector3(-13.15, 1.2, 17.3), Color(0.6, 0.6, 0.62, 0.45), 0.2)
		"multa":
			_muruja(st.kohde + Vector3(0, 0.05, 0), Color(0.13, 0.09, 0.055), 0.011)
		"tikka":
			var c: Vector3 = M.dart_board_center()
			var hit := c + Vector3(randf_range(-0.14, 0.14), randf_range(-0.14, 0.14), 0.0)
			var from: Vector3 = M.santtu.transform * SanttuTyo.TIKKA_LAHTO
			var dart := Tk.tikka()
			M.add_child(dart)
			var lento := func(k: float) -> void:
				# Loiva kaari; kärki (+Y) lentosuuntaan, ja lopuksi kärki 8 mm taulussa.
				var d := (hit - from).normalized()
				var suunta := (d + Vector3(0, 0.10 * (1.0 - 2.0 * k), 0)).normalized()
				var x := suunta.cross(Vector3.UP).normalized()
				dart.transform = Transform3D(Basis(x, suunta, x.cross(suunta)), from.lerp(hit, k) + Vector3(0, 0.24 * k * (1.0 - k), 0) - suunta * 0.052 * k)
			lento.call(0.0)
			dart.create_tween().tween_method(lento, 0.0, 1.0, 0.32)
			_fx.append([dart, 8.0])
			if randf() < 0.3:
				get_tree().create_timer(0.6).timeout.connect(func() -> void:
					if working() and _near_player(st.at, 25.0):
						mokki.say(["Kolmoistuplakakskymppi! Melkein.", "Bullseye!", "Ohi... ei kertota kellekään."].pick_random(), 3.0))
		"kala":
			if randf() < 0.3:
				var kala := Ruoka.savukala()
				if M.tyo != null:
					M.tyo.saalis(kala)
					_fx.append([kala, 1.5])  # takaisin järveen, kun koho laskee
				if _near_player(st.at, 30.0):
					mokki.say(["Ahven! Takasin järveen, pieni oli.", "Särki. Kissalle.", "Pertti? Ei, joku Pertin serkku."].pick_random(), 3.5)
		"pinosta":
			if M.halot_pinossa > M.HALOT_AAMULLA:  # ei vie pelaajan viimeisiä
				M.halkoja(-M.HALKOSYLI)
		"pino":
			if _woodpile == null:
				_woodpile = Node3D.new()
				M.add_child(_woodpile)
				_woodpile.position = Vector3(5.2, M.h(5.2, 17.5), 17.5)
			if _woodpile_n < 40:
				for k in 5:
					var i := _woodpile_n
					var lg := Halkopino.halko(i)  # tiiviisti riveihin (10 vierekkäin)
					lg.position = Vector3(-0.55 + (i % 10) * 0.122, 0.01 + (i / 10) * Halkopino.RIVI, 0)
					_woodpile.add_child(lg)
					_woodpile_n += 1
		"mopo":
			if randf() < 0.25:
				_sound("pedal_creak", st.at)
				if _near_player(st.at, 25.0):
					mokki.say(["Pärähti! Ja sammu.", "Käy se! Hetken.", "Ny se tykkää."].pick_random(), 3.0)


func _puff(at: Vector3, col: Color, size: float) -> void:
	var M := mokki
	var fx := CPUParticles3D.new()
	fx.position = Vector3(at.x, at.y + M.h(at.x, at.z), at.z)
	fx.one_shot = true
	fx.amount = 14
	fx.lifetime = 1.6
	fx.explosiveness = 0.8
	fx.direction = Vector3(0, 1, 0)
	fx.spread = 40.0
	fx.gravity = Vector3(0, 0.2, 0)
	fx.initial_velocity_min = 0.3
	fx.initial_velocity_max = 0.8
	fx.scale_amount_min = 0.8
	fx.scale_amount_max = 1.8
	var m := SphereMesh.new()
	m.radius = size
	m.height = size * 2.0
	m.material = B.unshaded(col)
	fx.mesh = m
	M.add_child(fx)
	fx.emitting = true
	_fx.append([fx, 2.5])


## Pieniä muruja, jotka lentävät työkalusta ja putoavat: sahanpuru ja multa.
func _muruja(at: Vector3, col: Color, koko: float) -> void:
	var fx := CPUParticles3D.new()
	fx.position = at
	fx.one_shot = true
	fx.amount = 22
	fx.lifetime = 0.7
	fx.explosiveness = 0.7
	fx.direction = Vector3.UP
	fx.spread = 60.0
	fx.gravity = Vector3(0, -5.5, 0)
	fx.initial_velocity_min = 0.3
	fx.initial_velocity_max = 1.1
	fx.scale_amount_min = 0.5
	fx.scale_amount_max = 1.6
	var m := BoxMesh.new()
	m.size = Vector3(koko, koko * 0.6, koko * 1.3)
	m.material = B.mat(col)
	fx.mesh = m
	mokki.add_child(fx)
	fx.emitting = true
	_fx.append([fx, 1.5])


## Halkeava pölkky: puolikkaat kaatuvat pölkyltä sivuille ja jäävät hetkeksi maahan halkaisupinta ylöspäin.
func _puolikkaat(top: Vector3) -> void:
	var M := mokki
	for sx: float in [-1.0, 1.0]:
		var n := Tk.puolikas()
		M.add_child(n)
		# Kärryjen puolella (+X) pyörän editse, toisella puolella vapaasti; pölkyn juuri on 0,34 m keskeltä.
		var lepo := top + (Vector3(randf_range(0.42, 0.62), 0, randf_range(0.60, 0.80)) if sx > 0.0 else Vector3(-randf_range(0.58, 0.80), 0, randf_range(-0.05, 0.45)))
		lepo.y = M.pinta_h(lepo.x, lepo.z) + Tk.HALKO_R - 0.004
		var yaw := randf_range(-0.5, 0.5)
		var kanta := Basis(Vector3.UP, 0.0 if sx > 0.0 else PI)
		var liike := func(k: float) -> void:
			var kaato := Basis(Vector3(0, 0, 1), -sx * PI / 2.0 * minf(k * 1.15, 1.0))
			n.basis = Basis(Vector3.UP, yaw * k) * kaato * kanta
			# Hyppää ensin reunan yli: korkeus palaa pölkyn tasolle vasta, kun 60 % matkasta on takana.
			n.position = top.lerp(lepo, k)
			n.position.y = top.y + (top.y - lepo.y) * (1.5 * k - 2.5 * k * k)
		liike.call(0.0)
		n.create_tween().tween_method(liike, 0.0, 1.0, 0.5)
		_fx.append([n, 13.0])


## Vedenpinnan korkeus mökin kehyksessä pisteessä p (onki).
func _vesi(p: Vector3) -> float:
	var i: int = mokki.water_at(p.x, p.z)
	return mokki.water_level(i) if i >= 0 else mokki.water_y()


func _fx_tick(delta: float) -> void:
	for i in range(_fx.size() - 1, -1, -1):
		_fx[i][1] -= delta
		if _fx[i][1] <= 0.0:
			if is_instance_valid(_fx[i][0]):
				_fx[i][0].queue_free()
			_fx.remove_at(i)


## Kitkentäpaikka nurmikolla: [paikka, katseen kohde]. Nurmikko on rinteessä, ja polvistujan etu- ja takajalan väli on noin 0,8 m, joten
## Santtu polvistuu rinteen poikki (korkeuskäyrän suuntaan) ja paikaksi valitaan loivin kuudesta arvotusta: jalat eivät jää maan sisään.
func _kitkupaikka(lawn: Rect2) -> Array:
	var paras := []
	var loivin := INF
	for i in 6:
		var p := Vector3(lawn.position.x + lawn.size.x * randf_range(0.3, 0.7), 0, lawn.position.y + lawn.size.y * randf_range(0.3, 0.7))
		var g := Vector2(mokki.walk_y(p.x + 0.4, p.z) - mokki.walk_y(p.x - 0.4, p.z), mokki.walk_y(p.x, p.z + 0.4) - mokki.walk_y(p.x, p.z - 0.4)) / 0.8
		if g.length() < loivin:
			loivin = g.length()
			var poikki := Vector3(-g.y, 0, g.x).normalized() if g.length() > 0.001 else Vector3.RIGHT
			var keski := Vector3(lawn.get_center().x, 0, lawn.get_center().y)
			paras = [p, p + poikki * (3.0 if poikki.dot(keski - p) >= 0.0 else -3.0)]
	return paras


## Testinäkymä (main.gd mokkipuuhat): Santtu suoraan puuhapaikalle id. Palauttaa false, jos paikkaa ei ole.
func debug_start(id: String) -> bool:
	if _spots.is_empty():
		_build_spots()
	for sp in _spots:
		if sp.id == id:
			_abort()
			_spot = sp
			_last_id = id
			_step = 0
			var st: Dictionary = sp.steps[0]
			mokki.santtu_teleport(st.at, st.look)
			_begin_step()
			return true
	return false


func spot_ids() -> Array:
	if _spots.is_empty():
		_build_spots()
	return _spots.map(func(sp): return sp.id)


func spot_at(id: String) -> Vector3:
	for sp in _spots:
		if sp.id == id:
			return sp.steps[0].at
	return Vector3.ZERO
