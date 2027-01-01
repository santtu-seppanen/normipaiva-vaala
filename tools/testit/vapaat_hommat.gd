extends Node
## Vapaat pihahommat logiikkana (docs/pelin-sisalto.md, Santun hommat; santun_hommat.gd lisat, kunnossa, lisa_kertyma).
## Ajo: aja.sh scene vapaat_hommat (logiikkakohtaukset.txt: ei kuvia). Rivit VH OK / TESTI VIKA. Tarkistaa pelin omien
## polkujen kautta (aamu _hommat_morning, _hommat_complete, Santun puhe, keitin, tiskit, kalja, tallennus ja lataus,
## kerrossänky):
##   V1 lisähommat auki hommapäivänä, ei prologissa; saunakorjaus ei koskaan lisähomma, savusauna vain korjatussa saunassa
##   V2 lisähomman teko: lisat, raha +LISA_PALKKA heti (luottamus ei heti), HUD " · lisät 1", tähdet ennallaan, hermot
##      laskevat puolet listahomman verran, viesti, piha tehty, ei toista maksua
##   V3 luottamus illan arviossa: +1,5 enintään LISA_LUOTTAMUS_MAX lisähommasta, vain kun listasta vähintään puolet
##      (3 tähteä); raha jokaisesta heti
##   V4 lepo: tehty homma levossa seuraavina päivinä (pesä piilossa, nurmi lyhyt, laituri ehjä), lista arvotaan levossa
##      olemattomista ja täydentyy levossa olevista (koko HOMMIA_N), lepo vanhenee; korjaamattoman saunan lämmitys ei nouse
##      listalle joka aamu (arvottu paikka kuten ennen lepoa); saunakorjauksen päivänä ampiaispesä ei lisähomma (pesä korjattavan oven vieressä)
##   V5 heippapäivä: lisähomma Santun ollessa Vaalassa -> palkka paluussa klo 12, listan palkkion kanssa samaan
##      viestiin, ja aamulla, jos nukutaan ennen klo 12 (arvostelu mainitsee lisähomman; lista tekemättä: ei luottamusta)
##   V6 kahvi lisähommana Santun ollessa kotona (oma kuppi ensin, Santun kuppi toisella keitolla, tiskipeli), ei Vaalassa
##      ollessa (keitin, vihje, repun rivi); tiskien rikkoutuminen ja sangon läikkyminen lisähommana eivät nosta hermoja
##   V7 tallennus ja lataus: lisat (vain saman päivän jatko), kunnossa ja lisa_kertyma; vanha tallennus ilman avaimia
##   V8 kalja Santulle tekee vain listahomman (ja sekin jää levolle)
##   V9 arvosteluteksti mainitsee lisähommat ("Teki vielä kaksi lisähommaa pyytämättä.")
##   V10 "Mitä hommia vielä on?" ja "Mitäs nyt tehtäis?" ehdottavat lisähommaa listan jälkeen, muuten "Piha on kunnossa"
##   V11 vihjeen pääte "  · lisähomma" (leikkuri, puupaikka, huussi, tuvan PA ja tiskit), listahommassa ja levossa ei;
##      ampiaispesän kehote ei peitä savusaunan oviaukkoa, kun sylissä on halot
##   V12 hermot nousevat vain listasta: savusaunan tuli sammuu, palju tulvii ja sanko läikkyy lisähommana -> ei hermoja
##      (Santun moite tulee), listahommana kuten ennen
##   V13 kaksi asiaa samassa paikassa: valmis savusauna ja ampiaispesä (E löyly, Q pesä; listahommana toisin päin), laiturin korjaus
##      ja laiturilla seisova Santtu (Q juttelu)
##   V14 aloitettu halkopino vähenee sylin otosta, kasvaa palautuksesta ja halkomisesta, Santtu täydentää yöllä, säilyy tallennuksessa

const Mokki := preload("res://scripts/mokki.gd")
const Hommat := preload("res://scripts/santun_hommat.gd")
const ArkiRepliikit := preload("res://scripts/arki_repliikit.gd")
const Luottamus := preload("res://scripts/luottamus.gd")
const MokkiInterior := preload("res://scripts/mokki_interior.gd")
const TiskiGame := preload("res://scripts/tiski_game.gd")
const AmpiaisGame := preload("res://scripts/ampiais_game.gd")
const PAATE := "  · lisähomma"
const OTSIKKO := "Lisähommat (Santtu maksaa 3,00 mk/kpl)"

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("VH OK " + t)
	else:
		_vika(t)


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _odota_ulkona(max_s: float) -> bool:
	var t := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t < max_s:
		await _odota(0.1)
		t += 0.1
	return main.state == "ulkona" and not main.cutscene.busy


func _pos(local: Vector3) -> void:
	var m = main.mokki
	main.walker_out.global_position = m.to_global(Vector3(local.x, m.h(local.x, local.z) + 0.4, local.z))
	main.walker_out.velocity = Vector3.ZERO


func _near(kohta: Vector3) -> Callable:
	return func(l: Vector3, _r: float) -> bool: return l == kohta


## Viesti ruudulla tai jonossa (--nohud-ajossa HUD on piilossa, jolloin viestit odottavat jonossa).
func _viesteissa(osa: String) -> bool:
	return osa in main._msg.text or main._msg_queue.any(func(v: Array) -> bool: return osa in String(v[0]))


func _viestit_pois() -> void:
	main._msg_queue.clear()
	main._msg.text = ""
	main._msg_time = 0.0


func _luott() -> float:
	return main.quests.tarina.arvo("luottamus")


## Päivän kertakirjaukset, jotka testi käyttää uudestaan: lisähomman luottamus ja keittimen kerta.
func _today_pois() -> void:
	main._today = main._today.filter(func(x: String) -> bool: return not x.begins_with("luottamus_lisahomma") and x != "kahvi")


## Hommapäivä annetulla listalla: Santtu kotona (ei heippapäivää), klo 10, luottamus 40, ei lepoa eikä lisähommia.
func _paiva(tasks: Array) -> void:
	var h = main.hommat
	var a = main.arki
	a.heippa_day = -1
	a.palannut = false
	a.paluu_sanottu = false
	a.palkkio = false
	main.clock_min = 10.0 * 60.0
	h.active = true
	h.tasks = tasks.duplicate()
	h.done = []
	h.lisat = []
	h.kunnossa = {}
	h.lisa_kertyma = {}
	h.progress.clear()
	h.hermo = 0.0
	h.beer_used = false
	main._set_carry("")
	main.quests.tarina.aseta("luottamus", 40.0)
	_today_pois()
	_viestit_pois()
	main._hommat_prepare()


## Nukkuminen kerrossängyssä kuten E sängyllä: sisälle, sänky, odotus pihalle.
func _nuku() -> void:
	main._enter_mokki("ovi")
	await _odota(0.3)
	main.mokki_int.slept.emit()
	await _odota(1.0)
	await _odota_ulkona(40.0)
	await _odota(1.2)
	if main._note._tw != null:
		main._note._tw.kill()
	main._note._holder.modulate.a = 0.0


func _lisarivi() -> String:
	var info: Dictionary = main.inventory_info()
	var lst: Array = info.get("lisa_list", [])
	return String(lst[0]) if info.get("lisa_title", "") == OTSIKKO and not lst.is_empty() else ""


func run() -> void:
	await _odota_ulkona(60.0)
	main.mokki.ensure_built()
	main.tilat.firsts = main.tilat.firsts.filter(func(x): return not x in ["siitari", "lava", "mopokisa_voitto", "kajaani"])
	var q = main.quests.tarina
	var h = main.hommat
	q.aseta_lippu("heippalappu")  # testin öinä ei heippalappua (V5 asettaa heippapäivän itse)
	h.reviews = []  # jaetun testitallennuksen arvostelut eivät saa täyttää luvun 1 ehtoa (prologi V1:ssä)
	h.banned_day = -1
	h.carry = 0.0
	main.mokki.set_sauna_fixed(true)  # saunakorjaus ei listalle: lista ja lisähommat ennustettavat
	h.sauna_fixed = true
	_pos(Mokki.SANTTU_LOCAL + Vector3(1.5, 0, 4.0))
	print("VH alku: päivä %d, näytös %d, prologi %s, yöt %d" % [main.day, q.naytos, main.arki.prologi(), h.nights])
	_v1()
	_v2_v3()
	_v4()
	_v12()
	await _v6()
	_v8()
	_v9()
	_v10()
	await _v11()
	await _v13()
	_v14()
	_v7()
	await _v5()  # viimeisenä: nukkuminen vaihtaa päivän
	main.arki.vastaan_ok = false
	print("VH tulos: %d vikaa" % vikoja if vikoja > 0 else "VH tulos: kaikki kunnossa")


## V1: prologissa (ensimmäinen ilta) hommat eivät ole päällä, joten ei lisähommiakaan; hommapäivänä kaikki muut pihahommat.
func _v1() -> void:
	var q = main.quests.tarina
	var h = main.hommat
	var a = main.arki
	q.aseta_lippu("yo_1", false)
	h.nights = 0
	h.kunnossa = {}
	main._hommat_morning()
	var pro: bool = a.prologi()
	var auki_pro: Array = h.lisa_avoimet(main.day)
	var nurmi_pro: float = main.mokki_lawn.lengths[0]
	var pesa_pro: bool = main.mokki.wasp_nest.visible
	main._update_hud()
	var hud_pro: String = main._stats.text
	q.aseta_lippu("yo_1")
	_ok(pro and not h.active and auki_pro.is_empty() and nurmi_pro < 0.1 and not pesa_pro and not "lisät" in hud_pro,
		"V1 prologissa ei lisähommia (prologi %s, auki %s, nurmi %.2f, pesä %s)" % [pro, auki_pro, nurmi_pro, pesa_pro])
	h.nights = 2
	main._hommat_morning()
	var d: int = main.day
	var auki: Array = h.lisa_avoimet(d)
	var odotus: Array = Hommat.TASKS.keys().filter(func(t: String) -> bool: return t != "saunakorjaus" and not t in h.tasks)
	print("VH V1 hommapäivä: lista %s, lisähommat %s" % [h.tasks, auki])
	_ok(h.active and h.tasks.size() == 3 and not "saunakorjaus" in h.tasks and auki == odotus,
		"V1 hommapäivä: 3 listahommaa, muut %d pihahommaa lisähommina" % auki.size())
	_ok(auki.all(func(t: String) -> bool: return h.avoin(t, d) and not h.pending(t))
		and h.tasks.all(func(t: String) -> bool: return h.avoin(t, d) and not h.lisa_auki(t, d)),
		"V1 avoin = listahommat (pending) + lisähommat (lisa_auki)")
	_ok(main.mokki_lawn.lengths[0] > 0.3 and main.mokki.wasp_nest.visible and main.mokki.huussi_flies.emitting
		and main.mokki.palju_dirt > 0.5 and not main._dock_state.is_empty(),
		"V1 aamun piha: auki olevat hommat tekemättöminä (nurmi pitkä, pesä, kärpäset, likainen palju, lahot laudat)")
	h.sauna_fixed = false
	var sk: bool = h.lisa_auki("saunakorjaus", d)
	var ss: bool = h.lisa_auki("savusauna", d)
	h.sauna_fixed = true
	var ss_korjattu: bool = h.lisa_auki("savusauna", d) or "savusauna" in h.tasks
	_ok(not sk and not ss and ss_korjattu, "V1 saunakorjaus ei lisähomma (%s), savusauna vain korjatussa saunassa (%s / %s)" % [
		sk, ss, ss_korjattu])


## V2 ja V3: lisähomman teko pelin polulla (_hommat_complete) ja luottamuksen katto.
func _v2_v3() -> void:
	var h = main.hommat
	_paiva(["puut", "kahvi", "palju"])
	_pos(Mokki.SANTTU_LOCAL + Vector3(1.5, 0, 4.0))
	h.hermo = 30.0
	var d: int = main.day
	var raha0: float = main.money
	var l0: float = _luott()
	var tahdet0: int = h.stars_now()
	var done0: Array = h.done.duplicate()
	var nurmi0: float = main.mokki_lawn.lengths[0]
	main._hommat_complete("nurmi")
	var hermo1: float = h.hermo
	var raha1: float = main.money
	var l1: float = _luott()
	main._update_hud()
	var hud: String = main._stats.text
	print("VH V2: lisat %s, raha %+.2f, luottamus %+.2f, hermot 30 -> %.1f, HUD '%s'" % [h.lisat, raha1 - raha0, l1 - l0, hermo1,
		hud.replace("\n", " | ")])
	_ok(h.lisat == ["nurmi"] and h.done == done0, "V2 lisähomma lisat-listaan, ei done-listaan (%s / %s)" % [h.lisat, h.done])
	_ok(is_equal_approx(raha1 - raha0, Hommat.LISA_PALKKA) and is_equal_approx(Hommat.LISA_PALKKA, 3.0),
		"V2 Santtu maksoi heti %.2f mk" % (raha1 - raha0))
	_ok(is_equal_approx(l1 - l0, 0.0) and is_equal_approx(Luottamus.SYYT.lisahomma.d, 1.5),
		"V2 luottamus ei heti %+.2f (tulee arviossa)" % (l1 - l0))
	_ok(("Santun hommat 0 / 3 · hermot %s · lisät 1" % h.bar()) in hud, "V2 HUD lisät 1: '%s'" % hud.replace("\n", " | "))
	_ok(h.stars_now() == tahdet0 and not h.all_done(), "V2 tähdet ennallaan (%d -> %d)" % [tahdet0, h.stars_now()])
	_ok(is_equal_approx(hermo1, 30.0 - Hommat.HERMO_DONE / 2.0), "V2 hermot laskevat puolet listahommasta (30 -> %.1f)" % hermo1)
	_ok(_viesteissa("Lisähomma tehty: Nurmikko! Santtu maksoi 3,00 mk."), "V2 viesti 'Lisähomma tehty: Nurmikko! Santtu maksoi 3,00 mk.'")
	_ok(nurmi0 > 0.3 and main.mokki_lawn.lengths[0] < 0.1 and not h.avoin("nurmi", d) and int(h.kunnossa.get("nurmi", -1)) == d + 2,
		"V2 nurmi leikattu (%.2f -> %.2f), ei enää auki, lepo päivään %s" % [nurmi0, main.mokki_lawn.lengths[0], h.kunnossa.get("nurmi")])
	var r2: float = main.money
	main._hommat_complete("nurmi")
	_ok(main.money == r2 and h.lisat == ["nurmi"], "V2 sama lisähomma uudestaan: ei toista maksua")
	# V3: raha jokaisesta heti, luottamus vasta arviossa.
	var muutokset: Array = []
	for id in ["ranni", "laituri", "ampiaiset"]:
		var rb: float = main.money
		var lb: float = _luott()
		main._hommat_complete(id)
		muutokset.append([snappedf(main.money - rb, 0.01), snappedf(_luott() - lb, 0.01)])
	main._update_hud()
	print("VH V3: (raha, luottamus) 2.–4. lisähomma %s, lisat %s" % [muutokset, h.lisat])
	_ok(muutokset == [[3.0, 0.0], [3.0, 0.0], [3.0, 0.0]], "V3 2.–4. lisähomma: raha heti, ei luottamusta: %s" % [muutokset])
	# Arvio: 4 lisähommaa, luottamus enintään kolmesta (+4,5) ja vain, kun listasta on tehty vähintään puolet (3 tähteä).
	var n_rev: int = h.reviews.size()
	var arvio_d: Array = []
	for st in [2, 3]:
		_today_pois()
		var la: float = _luott()
		main._santtu_arvio(st)
		arvio_d.append(_luott() - la)
	h.reviews.resize(n_rev)
	print("VH V3 arvio: 2 tähteä %+.2f, 3 tähteä %+.2f" % arvio_d)
	_ok(Hommat.LISA_LUOTTAMUS_MAX == 3 and is_equal_approx(arvio_d[0], Luottamus.SYYT.tahti_2.d)
		and is_equal_approx(arvio_d[1], Luottamus.SYYT.tahti_3.d + 3.0 * Luottamus.SYYT.lisahomma.d),
		"V3 arvio: 2 tähteä vain tahti (%+.2f), 3 tähteä tahti + 3 × 1,5 (%+.2f)" % arvio_d)
	_ok(h.lisat.size() == 4 and "· lisät 4" in main._stats.text and not main.mokki.wasp_nest.visible,
		"V3 lisät 4 HUDissa, pesä hävitetty")


## V4: lepo. Jatkaa V2/V3:n päivästä (nurmi, ranni, laituri ja ampiaiset lisänä); puut listalta.
func _v4() -> void:
	var h = main.hommat
	var d: int = main.day
	main._hommat_complete("puut")
	var kn: Dictionary = h.kunnossa.duplicate()
	_ok(kn == {"nurmi": d + 2, "ranni": d + 3, "laituri": d + 4, "ampiaiset": d + 4, "puut": d + 1},
		"V4 lepo listalta ja lisänä (LEPO): %s" % [kn])
	main.day = d + 1
	h.nights = 3  # 4 hommaa
	main._hommat_morning()
	var lepo := ["nurmi", "ranni", "laituri", "ampiaiset", "puut"]
	print("VH V4 päivä +1: lista %s, kunnossa %s" % [h.tasks, h.kunnossa])
	_ok(h.tasks.size() == 4 and not h.tasks.any(func(t: String) -> bool: return t in lepo),
		"V4 seuraava aamu: lista levossa olemattomista %s" % [h.tasks])
	_ok(main.mokki_lawn.lengths[0] < 0.1 and not main.mokki.wasp_nest.visible and main._dock_state.is_empty()
		and not lepo.any(func(t: String) -> bool: return h.avoin(t, main.day)) and h.lisat.is_empty(),
		"V4 seuraavana päivänä nurmi lyhyt, pesä piilossa, laituri ehjä, levossa olevat eivät auki")
	main.day = d + 3
	main._hommat_morning()
	print("VH V4 päivä +3: lista %s, kunnossa %s" % [h.tasks, h.kunnossa])
	_ok(not h.kunnossa.has("nurmi") and not h.kunnossa.has("puut") and h.levossa("ranni", main.day)
		and h.levossa("ampiaiset", main.day) and h.avoin("nurmi", main.day) and main.mokki_lawn.lengths[0] > 0.3,
		"V4 lepo vanhenee: päivänä +3 nurmi ja puut taas auki, rännit ja pesä levossa")
	# Lista täydentyy levossa olevista, jos levossa olemattomia ei riitä (koko aina HOMMIA_N).
	var kaikki: Array = Hommat.TASKS.keys().filter(func(t: String) -> bool: return t != "saunakorjaus")
	var viat: Array = []
	for i in 12:
		var sek: Array = kaikki.duplicate()
		sek.shuffle()
		var vapaat: Array = sek.slice(0, 4)
		h.kunnossa = {}
		for t in sek.slice(4):
			h.kunnossa[t] = main.day + 2
		h.start_day(main.day)
		if h.tasks.size() != 4 or not h.tasks.all(func(t: String) -> bool: return t in vapaat) or h.kunnossa.size() != 8:
			viat.append("A %s / %s" % [h.tasks, vapaat])
		var nv := i % 3  # 0, 1 tai 2 levossa olematonta
		sek.shuffle()
		vapaat = sek.slice(0, nv)
		h.kunnossa = {}
		for t in sek.slice(nv):
			h.kunnossa[t] = main.day + 2
		h.start_day(main.day)
		var lisatyt: Array = h.tasks.filter(func(t: String) -> bool: return not t in vapaat)
		if h.tasks.size() != 4 or not vapaat.all(func(t: String) -> bool: return t in h.tasks) or lisatyt.size() != 4 - nv \
				or lisatyt.any(func(t: String) -> bool: return h.kunnossa.has(t)) or h.kunnossa.size() != kaikki.size() - 4:
			viat.append("B%d %s / %s, kunnossa %d" % [nv, h.tasks, vapaat, h.kunnossa.size()])
	_ok(viat.is_empty(), "V4 lista levossa olemattomista, täydennys levossa olevista (koko HOMMIA_N, 24 arvontaa) %s" % [viat])
	# Sauna rikki ja muut tehty lisähommina (levossa): korjaamattoman saunan lämmitys pysyy arvotussa paikassaan (2 / 12
	# listapaikkaa kuten ennen lepoa), ei lepojärjestyksen kärkeen (ennen korjausta lista lähes aina [saunakorjaus, kahvi,
	# savusauna]).
	h.sauna_fixed = false
	var ss_viat: Array = []
	var ss_n := 0
	var kierroksia := 240
	for i in kierroksia:
		h.kunnossa = {}
		for t in kaikki:
			if not t in ["kahvi", "savusauna"]:
				h.kunnossa[t] = main.day + 2
		h.nights = 2
		h.start_day(main.day)
		if h.tasks.size() != 3 or h.tasks[0] != "saunakorjaus" or not "kahvi" in h.tasks:
			ss_viat.append(str(h.tasks))
		if "savusauna" in h.tasks:
			ss_n += 1
	var lista_sk: Array = h.tasks.duplicate()
	h.sauna_fixed = true
	h.nights = 3
	var osuus: float = float(ss_n) / kierroksia
	print("VH V4 sauna rikki: savusauna listalla %d / %d (odotus n. 1/6)" % [ss_n, kierroksia])
	_ok(ss_viat.is_empty() and osuus < 0.4, "V4 sauna rikki: lämmitys listalla %.0f %% (odotus n. 17 %%, ei joka aamu) %s" % [
		osuus * 100.0, ss_viat])
	# Saunakorjauksen päivänä pesä ei ole lisähomma (korjattavan oven vieressä): vain listalta, kuten ennen vapaita hommia.
	h.kunnossa = {}
	h.tasks = ["saunakorjaus", "puut", "nurmi"]
	h.done = []
	h.lisat = []
	var pesa_sk: bool = h.lisa_auki("ampiaiset", main.day)
	h.tasks = ["saunakorjaus", "ampiaiset", "nurmi"]
	var pesa_listalla: bool = h.avoin("ampiaiset", main.day) and h.pending("ampiaiset")
	h.tasks = ["puut", "nurmi", "palju"]
	var pesa_korjattu: bool = h.lisa_auki("ampiaiset", main.day)
	_ok(not pesa_sk and pesa_listalla and pesa_korjattu,
		"V4 saunakorjauksen päivänä pesä ei lisähomma (%s), listalla auki (%s), korjauksen jälkeen lisähomma (%s), lista %s" % [
		pesa_sk, pesa_listalla, pesa_korjattu, lista_sk])
	main.day = d


## V12: hermot nousevat vain listasta (santun_hommat.gd: "hermojen nousu tulee yhä vain listasta"). Lisähommana
## epäonnistuminen tuo Santun moitteen, mutta ei hermoja.
func _v12() -> void:
	var h = main.hommat
	var tulos: Array = []
	for lista in [["puut", "nurmi", "ranni"], ["savusauna", "huussi", "palju"]]:  # 1. savusauna, huussi, palju lisähommina
		_paiva(lista)
		var r := {}
		h.hermo = 10.0
		main._on_sauna_event("sammui")
		r["sammui"] = snappedf(h.hermo - 10.0, 0.01)
		h.hermo = 10.0
		main._set_carry("sanko")
		main._spill()
		r["sanko"] = snappedf(h.hermo - 10.0, 0.01)
		h.hermo = 10.0
		h.progress.erase("tulva")
		main.mokki.palju_dirt = 0.0
		main.mokki.palju_level = 1.2
		main.mokki.pump_on = true
		main._palju_overflow = 5.5
		main._hommat_tick(0.0)
		r["tulva"] = snappedf(h.hermo - 10.0, 0.01)
		main.mokki.set_pump(false)
		main.mokki.palju_level = 1.0
		main._palju_overflow = 0.0
		tulos.append(r)
	print("VH V12: lisähommana %s, listalla %s" % tulos)
	_ok(tulos[0] == {"sammui": 0.0, "sanko": 0.0, "tulva": 0.0}, "V12 lisähommana ei hermoja: %s" % [tulos[0]])
	_ok(tulos[1] == {"sammui": 3.0, "sanko": 4.0, "tulva": 8.0}, "V12 listalla hermot kuten ennen: %s" % [tulos[1]])
	_paiva(["puut", "nurmi", "palju"])


## V6: kahvi lisähommana. Santtu kotona: keitin, kuppi Santulle, tiskipeli -> lisähomma. Vaalassa: ei kuppia.
func _v6() -> void:
	var h = main.hommat
	var mi = main.mokki_int
	_paiva(["puut", "nurmi", "palju"])
	_ok(h.lisa_auki("kahvi", main.day) and mi.dishes == TiskiGame.DISHES.size(),
		"V6 kahvi lisähommana: tiskit tuvassa (%d)" % mi.dishes)
	main._enter_mokki("ovi")
	await _odota(0.3)
	# Ensimmäinen keitto on pelaajan oma (vireys): ei Santun kuppia käteen.
	var ulos0: bool = mi.kahvi_ulos_fn.call()
	main._on_mokki_acted("kahvi")
	var viesti0: String = main._msg.text
	_ok(not ulos0 and not h.progress.get("kahvi_keitetty", false) and viesti0.contains("Keitä toinen kupillinen"),
		"V6 ensimmäinen keitto oma: ei Santun kuppia (ulos %s), viesti '%s'" % [ulos0, viesti0.left(70)])
	var ulos: bool = mi.kahvi_ulos_fn.call()
	main._on_mokki_acted("kahvi")
	var viesti: String = main._msg.text
	var vihje: String = main._lisa_vihje_sisalla("kahvi")
	main._on_mokki_exited()
	_ok(ulos and h.progress.get("kahvi_keitetty", false) and main._carry == "kahvi" and viesti.contains("vie se pihalle") and vihje == PAATE,
		"V6 toinen keitto: kuppi käteen ulos (%s), viesti '%s', vihjeen pääte '%s'" % [main._carry, viesti.left(50), vihje])
	_pos(Mokki.SANTTU_LOCAL + Vector3(0, 0, 1.6))
	var ids: Array = main._talk_options("santtu").map(func(o: Dictionary) -> String: return o.id)
	var raha0: float = main.money
	var r: Array = main._on_santtu_menu("kahvi") if "kahvi" in ids else ["", ""]
	_ok(r[0].contains("Tiskit vielä") and main._carry == "" and h.lisat.is_empty(), "V6 kahvit Santulle: '%s'" % r[0])
	main._enter_mokki("ovi")
	await _odota(0.3)
	main._start_tiskit()
	var g: Node = null
	for c in mi.get_children():
		if c.get_script() == TiskiGame:
			g = c
	if g == null:
		_vika("V6 tiskipeli ei alkanut")
	else:
		h.hermo = 20.0
		g.dishes_left = 0
		g.finished.emit(TiskiGame.DISHES.size() - 2, 2)  # kaksi rikki: lisähommana ei hermoja
		g.queue_free()
	await _odota(0.2)
	main._on_mokki_exited()
	_ok(absf(h.hermo - (20.0 - Hommat.HERMO_DONE / 2.0)) < 0.5,  # tick kiristää hiukan odotuksen aikana
		"V6 rikotut astiat lisähommana: hermot 20 -> %.1f (vain lisähomman lasku, ei 2 × 4)" % h.hermo)
	_ok(h.lisat == ["kahvi"] and is_equal_approx(main.money - raha0, Hommat.LISA_PALKKA) and mi.dishes == 0
		and int(h.kunnossa.get("kahvi", -1)) == main.day and not h.levossa("kahvi", main.day + 1),
		"V6 tiskien jälkeen lisähomma tehty (lisat %s, raha %+.2f), kahvi taas huomenna (lepo 0)" % [h.lisat, main.money - raha0])
	# Santtu Vaalassa (heippapäivä ennen klo 12): kahvia ei tarjota lisähommaksi.
	_paiva(["puut", "nurmi", "palju"])
	var a = main.arki
	a.heippa_day = main.day
	main.clock_min = 9.0 * 60.0
	main._enter_mokki("ovi")
	await _odota(0.3)
	main._on_mokki_acted("kahvi")
	var vihje2: String = main._lisa_vihje_sisalla("kahvi")
	main._on_mokki_exited()
	var rivi := _lisarivi()
	_ok(a.santtu_poissa() and main._carry == "" and not h.progress.get("kahvi_keitetty", false) and _viesteissa("Vaalassa klo 12")
		and vihje2 == "" and rivi != "" and not "Kahvit" in rivi,
		"V6 Santtu Vaalassa: ei kuppia (kantamus '%s'), ei päätettä ('%s'), repun rivi ilman kahvia ('%s')" % [main._carry, vihje2, rivi])
	# V-341: tiskit ennen kahvia. Santtu Vaalassa: ei odota kahveja pihalla.
	await _tiskaa()
	_ok(_viesteissa("Tiskit tehty") and _viesteissa("Santtu tulee Vaalasta klo 12") and not _viesteissa("odottaa vielä kahveja"),
		"V6 tiskit Santun ollessa Vaalassa: '%s'" % main._msg.text)
	a.heippa_day = -1
	main.clock_min = 10.0 * 60.0
	# Santtu kotona, kahvi lisähommana ja keittämättä: hän ei ole pyytänyt kahvia.
	_paiva(["puut", "nurmi", "palju"])
	await _tiskaa()
	_ok(_viesteissa("Tiskit tehty") and _viesteissa("Jos viet Santullekin kahvit") and not _viesteissa("odottaa vielä kahveja"),
		"V6 tiskit lisähommana ennen kahvia: '%s'" % main._msg.text)
	# Listan kahvi: Santtu odottaa.
	_paiva(["puut", "kahvi", "palju"])
	await _tiskaa()
	_ok(_viesteissa("Santtu odottaa vielä kahveja pihalla"), "V6 tiskit, kahvi listalla: '%s'" % main._msg.text)


## Tiskit kerralla puhtaiksi tiskipelin kautta (edelliset viestit pois ensin).
func _tiskaa() -> void:
	main._msg_queue.clear()
	main._msg.text = ""
	main._enter_mokki("ovi")
	await _odota(0.3)
	main._start_tiskit()
	for c in main.mokki_int.get_children():
		if c.get_script() == TiskiGame:
			c.dishes_left = 0
			c.finished.emit(TiskiGame.DISHES.size(), 0)
			c.queue_free()
	await _odota(0.2)
	main._on_mokki_exited()


## V8: kalja Santulle tekee vain listahomman (ei lisähommaa), ja sekin jää levolle.
func _v8() -> void:
	var h = main.hommat
	var lista := ["puut", "nurmi", "palju"]
	_paiva(lista)
	var auki: Array = h.lisa_avoimet(main.day)
	var bt: Array = h.beer_tasks()
	_ok(bt.size() == 3 and bt.all(func(t: String) -> bool: return t in lista) and not bt.any(func(t: String) -> bool: return t in auki),
		"V8 kaljan hommat vain listalta %s" % [bt])
	var viat: Array = []
	for i in 6:
		_paiva(lista)
		main.beers = 1
		var r: Array = main._on_santtu_menu("kalja")
		var t: String = h.done[0] if h.done.size() == 1 else ""
		if not t in lista or not h.lisat.is_empty() or int(h.kunnossa.get(t, -1)) != main.day + int(Hommat.LEPO.get(t, -99)) \
				or not String(r[1]).contains("hoiti homman"):
			viat.append("%s %s %s" % [h.done, h.lisat, h.kunnossa])
	_ok(viat.is_empty(), "V8 kalja: Santtu teki listahomman ja se jäi levolle (6 kertaa) %s" % [viat])


## V9: arvosteluteksti mainitsee lisähommat (luonteva suomi), yhden tähden "ei tehnyt mitään" ei tule lisähommien kanssa.
func _v9() -> void:
	var h = main.hommat
	_paiva(["puut", "nurmi", "palju"])
	var n0: int = h.reviews.size()
	h.lisat = ["ranni", "laituri"]
	var t3: String = h.add_review(main.day, 3)
	h.lisat = ["ranni"]
	var t1: String = h.add_review(main.day, 1)
	h.lisat = []
	var t0: String = h.add_review(main.day, 1)
	var th: String = h.add_review(main.day, 1, "pekka")
	var tl: String = h.add_review(main.day, 1, "lato")
	h.reviews.resize(n0)
	print("VH V9: '%s' / '%s' / '%s' / häätö '%s' / '%s'" % [t3, t1, t0, th, tl])
	# V-343: yöunen yhden tähden teksti ei kerro häädöstä; häädössä lause perään (Pekka tai lato).
	var haato_sanat := ["Pekka", "Hermot", "lado"]
	_ok(not haato_sanat.any(func(w: String) -> bool: return w in t0 or w in t1)
		and Hommat.HAATO.pekka.any(func(x: String) -> bool: return th.ends_with(" " + x))
		and Hommat.HAATO.lato.any(func(x: String) -> bool: return tl.ends_with(" " + x)),
		"V9 yksi tähti ilman häätöä ei mainitse häätöä, häädössä lause perään ('%s' / '%s')" % [t0, th])
	_ok(t3.ends_with(" Teki vielä kaksi lisähommaa pyytämättä."), "V9 kolme tähteä ja kaksi lisähommaa: '%s'" % t3)
	var muut: Array = Hommat.REVIEWS[1] + Hommat.REVIEWS[-1]
	_ok("yhden lisähomman" in t1 and Hommat.REVIEWS[-2].any(func(x: String) -> bool: return t1 == x % "yhden lisähomman")
		and not muut.any(func(x: String) -> bool: return t1.begins_with(x)),
		"V9 yksi tähti ja vain lisähomma: oma teksti, ei 'ei tehnyt mitään' eikä häätöä ('%s')" % t1)
	_ok(not "lisähomm" in t0 and Hommat.lisa_lause(12) == "Teki vielä 12 lisähommaa pyytämättä.", "V9 ilman lisähommia ei mainintaa")


## V10: Santun ehdotus listan jälkeen ("Mitä hommia vielä on?" ja näytöksen 1 "Mitäs nyt tehtäis?").
func _v10() -> void:
	var h = main.hommat
	var a = main.arki
	_paiva(["puut", "nurmi", "palju"])
	_pos(Mokki.SANTTU_LOCAL + Vector3(0, 0, 1.6))
	var ids: Array = main._talk_options("santtu").map(func(o: Dictionary) -> String: return o.id)
	var kesken: Array = main._on_santtu_menu("hommat")
	var mitas_kesken: String = a.mitas_nyt("")
	h.done = h.tasks.duplicate()
	var auki: Array = h.lisa_avoimet(main.day)
	var r: Array = main._on_santtu_menu("hommat")
	var mitas: String = a.mitas_nyt("")
	var odotus := "Lista on tehty. Jos vielä jaksat, %s – maksan erikseen." % Hommat.LISA_EHDOTUS[auki[0]]
	print("VH V10: kesken '%s', valmis '%s', mitäs nyt '%s'" % [kesken[0], r[0], mitas])
	_ok("hommat" in ids and "mitas_nyt" in ids, "V10 valinnat 'Mitä hommia vielä on?' ja 'Mitäs nyt tehtäis?' %s" % [ids])
	_ok(not kesken[0].begins_with("Lista on tehty") and String(kesken[1]).begins_with("Hommat: ") and mitas_kesken == kesken[0],
		"V10 lista kesken: kumpikin neuvoo ensimmäisen tekemättömän homman ('%s', mitäs nyt '%s')" % [kesken[0], mitas_kesken.left(30)])
	_ok(r[0] == odotus and mitas == odotus and h.lisa_auki(auki[0], main.day), "V10 lista tehty: ehdotus '%s'" % r[0])
	_ok(Hommat.TASKS.keys().all(func(t: String) -> bool: return t == "saunakorjaus" or Hommat.LISA_EHDOTUS.has(t)),
		"V10 jokaiselle lisähommalle ehdotuslause")
	for t in auki:
		h.kunnossa[t] = main.day + 1
	var r2: Array = main._on_santtu_menu("hommat")
	_ok(r2[0] == Hommat.LISA_VALMIS and a.mitas_nyt("") == Hommat.LISA_VALMIS, "V10 kaikki tehty tai levossa: '%s'" % r2[0])


## V11: vihjeen pääte lisähommassa (piha ja tupa), ei listahommassa eikä levossa olevassa.
func _v11() -> void:
	var h = main.hommat
	_paiva(["puut", "palju", "ranni"])  # nurmi, huussi ja PA lisähommina
	var mower: Vector3 = main.mokki.to_local(main.mokki_lawn.mower.global_position)
	main._hommat_logic(false, _near(mower))
	var v_nurmi: String = main._hint.text
	main._hommat_logic(false, _near(Mokki.HUUSSI_HATCH_LOCAL))
	var v_huussi: String = main._hint.text
	main._hommat_logic(false, _near(Mokki.PUU_CHOP_LOCAL))
	var v_puut: String = main._hint.text
	main._hommat_logic(false, _near(Mokki.LADDER_LOCAL))
	var v_ranni: String = main._hint.text
	print("VH V11: '%s' / '%s' / '%s' / '%s'" % [v_nurmi, v_huussi, v_puut, v_ranni])
	_ok(v_nurmi == "[E] Käynnistä Santun vanha leikkuri (leikattu 0 %)" + PAATE, "V11 leikkuri lisähommana: '%s'" % v_nurmi)
	_ok(v_huussi.begins_with("[E] Ota täysi sanko huussin takaluukusta") and v_huussi.ends_with(PAATE), "V11 huussi: '%s'" % v_huussi)
	_ok(v_puut.begins_with("[E] Halko pölkkyjä") and not "lisähomma" in v_puut and v_ranni.begins_with("[E] Kiipeä tikkaille")
		and not "lisähomma" in v_ranni, "V11 listahommissa ei päätettä")
	_paiva(["nurmi", "palju", "ranni"])  # puut lisähommana: saha ja halkaisu
	main._hommat_logic(false, _near(Mokki.PUU_SAW_LOCAL))
	var v_saha: String = main._hint.text
	main._hommat_logic(false, _near(Mokki.PUU_CHOP_LOCAL))
	var v_halko: String = main._hint.text
	_ok(v_saha.begins_with("[E] Sahaa saunapuita") and PAATE in v_saha and v_halko.ends_with(PAATE),
		"V11 puut lisähommana: saha '%s', halkaisu '%s'" % [v_saha, v_halko])
	h.done = ["nurmi"]  # nurmi tehty listalta, huussi levossa
	h.kunnossa["huussi"] = main.day + 1
	main._hommat_prepare()
	main._hommat_logic(false, _near(mower))
	var v_leikattu: String = main._hint.text
	main._hommat_logic(false, _near(Mokki.HUUSSI_HATCH_LOCAL))
	var v_huussi2: String = main._hint.text
	_ok(not h.avoin("nurmi", main.day) and v_leikattu == "Santun vanha leikkuri. Päädyn nurmikko on leikattu."
		and not "huussin takaluukusta" in v_huussi2, "V11 listalla tehty ja levossa oleva: ei vihjettä ('%s')" % v_leikattu)
	# Ampiaispesä (lisähommana auki) savusaunan oviaukon edessä: halot sylissä kehote kuuluu saunalle, ei pesälle.
	_paiva(["puut", "palju", "ranni"])
	main._hint.text = ""
	main._hommat_logic(false, _near(Mokki.WASP_STAND_LOCAL))
	var v_pesa: String = main._hint.text
	main._set_carry("halot")
	main._hint.text = ""
	var otti: bool = main._hommat_logic(false, _near(Mokki.WASP_STAND_LOCAL))
	var v_pesa_halot: String = main._hint.text
	main._set_carry("")
	_ok(v_pesa.begins_with("[E] Hävitä ampiaispesä") and v_pesa.ends_with(PAATE) and not otti and v_pesa_halot == "",
		"V11 pesä lisähommana: '%s', halot sylissä ei pesän kehotetta ('%s')" % [v_pesa, v_pesa_halot])
	# Tupa: PA ja tiskit (kahvi) mokki_interior-vihjeen perässä (main.gd _process, _lisa_vihje_sisalla).
	_paiva(["puut", "palju", "ranni"])
	main._enter_mokki("ovi")
	await _odota(0.3)
	var wi = main.mokki_int.walker
	wi.position = MokkiInterior.SPOTS.pa[0] + Vector3(0, 0, 0.5)
	await _odota(0.5)
	var v_pa: String = main._hint.text
	wi.position = MokkiInterior.SPOTS.tiskit[0] + Vector3(0, 0, 0.7)
	await _odota(0.5)
	var v_tiskit: String = main._hint.text
	main._on_mokki_exited()
	print("VH V11 tupa: '%s' / '%s'" % [v_pa, v_tiskit])
	_ok(v_pa == "[E] Kytke Santun PA-laitteet" + PAATE, "V11 tuvan PA: '%s'" % v_pa)
	_ok(v_tiskit.begins_with("[E] Tiskaa astiat (") and v_tiskit.ends_with(PAATE), "V11 tuvan tiskit: '%s'" % v_tiskit)


## V13: E ja Q, kun samassa paikassa on kaksi asiaa. Q painetaan ja luetaan samassa ruudussa.
func _v13() -> void:
	var m = main.mokki
	_paiva(["puut", "palju", "ranni"])  # ampiaiset ja laituri lisähommina
	_ok(main.hommat.avoin("ampiaiset", main.day) and main.hommat.avoin("laituri", main.day), "V13 pesä ja laituri auki")
	m.sauna_heated = true
	m.sauna_fire_on = false
	m.sauna_smoke = 0.0
	m.sauna_heat = 1.0
	m._sauna_cut = false
	main._hommat_logic(false, _near(Mokki.WASP_STAND_LOCAL))
	var v_lisa: String = main._hint.text
	main.hommat.tasks = ["ampiaiset", "puut", "ranni"]
	main._hommat_logic(false, _near(Mokki.WASP_STAND_LOCAL))
	var v_lista: String = main._hint.text
	_ok(v_lisa == "[E] Käy löylyssä   [Q] Hävitä ampiaispesä" + PAATE, "V13 valmis sauna, pesä lisähommana: '%s'" % v_lisa)
	_ok(v_lista.begins_with("[E] Hävitä ampiaispesä") and v_lista.ends_with("[Q] Käy löylyssä"), "V13 valmis sauna, pesä listalla: '%s'" % v_lista)
	main.hommat.tasks = ["puut", "palju", "ranni"]
	Input.action_press("bell")
	main._hommat_logic(false, _near(Mokki.WASP_STAND_LOCAL))
	Input.action_release("bell")
	var pesapeli: Array = m.get_children().filter(func(c: Node) -> bool: return c.get_script() == AmpiaisGame)
	_ok(pesapeli.size() == 1 and main.state != "cutscene", "V13 Q avaa pesän hävityksen, ei löylyjä (tila %s)" % main.state)
	for g in pesapeli:
		g.result = "kesken"
		g.finished.emit()
	await _odota(0.5)
	await _odota_ulkona(20.0)
	m.sauna_heated = false
	m.sauna_heat = 0.0
	# Laituri: Santtu korjauskohdan vieressä.
	var koti: Vector3 = m.santtu.position
	var kohta: Vector3 = main._dock_fix_local()
	m.santtu.position = kohta + Vector3(0.9, 0, 0)
	var lahella := func(l: Vector3, sade: float) -> bool: return Vector2(l.x - kohta.x, l.z - kohta.z).length() < sade
	main._hommat_logic(false, lahella)
	var v_santtu: String = main._hint.text
	Input.action_press("bell")
	main._hommat_logic(false, lahella)
	Input.action_release("bell")
	var puhe: bool = main._talk_box.is_open()
	if puhe:
		main._talk_box.close()
	m.santtu.position = koti
	main._hommat_logic(false, lahella)
	var v_yksin: String = main._hint.text
	_ok(v_santtu.ends_with("[Q] Juttele Santulle") and puhe and not "[Q]" in v_yksin,
		"V13 laituri: '%s', puhe auki %s, ilman Santtua '%s'" % [v_santtu, puhe, v_yksin])
	await _odota(0.5)


## V14: aloitettu halkopino (mokki.gd halkoja).
func _v14() -> void:
	var m = main.mokki
	_paiva(["puut", "palju", "ranni"])
	m.aseta_halot(30)
	main._hommat_logic(true, _near(Mokki.HALKO_LOCAL))
	var otto: int = m.halot_pinossa
	main._hommat_logic(true, _near(Mokki.HALKO_LOCAL))
	var palautus: int = m.halot_pinossa
	_ok(otto == 30 - Mokki.HALKOSYLI and palautus == 30 and main._carry == "", "V14 syli pinosta %d, takaisin %d" % [otto, palautus])
	m.aseta_halot(2)
	main._hommat_logic(true, _near(Mokki.HALKO_LOCAL))
	_ok(m.halot_pinossa == 0 and main._carry == "halot" and m._halot_avoin.mesh == null, "V14 vajaastakin saa sylin (jäljellä %d)" % m.halot_pinossa)
	main._set_carry("")
	main._save_game()
	m.aseta_halot(40)
	main._load_game()
	_ok(m.halot_pinossa == 0, "V14 pino säilyy tallennuksessa (%d)" % m.halot_pinossa)
	main._resume_at_mokki()
	_ok(m.halot_pinossa == 0, "V14 saman päivän jatko ei täydennä (%d)" % m.halot_pinossa)
	main.day += 1
	main._hommat_prepare()
	_ok(m.halot_pinossa == Mokki.HALOT_AAMULLA, "V14 aamulla Santtu on täydentänyt (%d)" % m.halot_pinossa)
	main.day -= 1
	main._hommat_prepare()
	m.aseta_halot(30)


## V7: tallennus ja lataus (lisat vain saman päivän jatkossa, kunnossa ja lisa_kertyma aina) ja vanha tallennus.
func _v7() -> void:
	var h = main.hommat
	_paiva(["puut", "nurmi", "palju"])
	var d: int = main.day
	main._hommat_complete("ranni")
	h.lisa_kertyma = {"mk": 6.0, "paiva": d}
	main._save_game()
	var cfg := ConfigFile.new()
	if cfg.load(main.SAVE_PATH) != OK:
		_vika("V7 tallennusta ei voi lukea")
		return
	var hm: Dictionary = cfg.get_value("mokki", "hommat", {})
	print("VH V7 tallennus: lisat %s, kunnossa %s, lisa_kertyma %s" % [hm.get("lisat"), hm.get("kunnossa"), hm.get("lisa_kertyma")])
	_ok(hm.get("lisat", []) == ["ranni"] and hm.get("kunnossa", {}) == {"ranni": d + 3}
		and float(hm.get("lisa_kertyma", {}).get("mk", 0.0)) == 6.0, "V7 [mokki] hommat: lisat, kunnossa ja lisa_kertyma tallessa")
	h.lisat = []
	h.kunnossa = {}
	h.lisa_kertyma = {}
	main._load_game()
	h = main.hommat
	var kn: Dictionary = h.kunnossa.duplicate()
	var km: Dictionary = h.lisa_kertyma.duplicate(true)
	main._resume_at_mokki()
	_ok(kn == {"ranni": d + 3} and float(km.get("mk", 0.0)) == 6.0 and int(km.get("paiva", -1)) == d,
		"V7 lataus: kunnossa %s, lisa_kertyma %s" % [kn, km])
	_ok(h.lisat == ["ranni"] and h.tasks == ["puut", "nurmi", "palju"] and not h.avoin("ranni", d) and h.lisa_auki("laituri", d),
		"V7 saman päivän jatko: lisat %s, lista %s" % [h.lisat, h.tasks])
	# Eri päivän tallennus: päivän lisat eivät jatku, lepo ja odottava palkka säilyvät.
	var c2 := ConfigFile.new()
	c2.parse(cfg.encode_to_text())
	var hm2: Dictionary = hm.duplicate(true)
	hm2["paiva"] = d - 1
	c2.set_value("mokki", "hommat", hm2)
	c2.save(main.SAVE_PATH)
	main._load_game()
	main._resume_at_mokki()
	h = main.hommat
	_ok(h.lisat.is_empty() and h.kunnossa == {"ranni": d + 3} and float(h.lisa_kertyma.get("mk", 0.0)) == 6.0,
		"V7 eilinen tallennus: lisat tyhjä, kunnossa %s ja kertymä %s säilyvät" % [h.kunnossa, h.lisa_kertyma])
	# Vanha tallennus ilman uusia avaimia.
	var c3 := ConfigFile.new()
	c3.parse(cfg.encode_to_text())
	var hm3: Dictionary = hm.duplicate(true)
	for k in ["lisat", "kunnossa", "lisa_kertyma"]:
		hm3.erase(k)
	c3.set_value("mokki", "hommat", hm3)
	c3.save(main.SAVE_PATH)
	main._load_game()
	main._resume_at_mokki()
	h = main.hommat
	_ok(h.lisat.is_empty() and h.kunnossa.is_empty() and h.lisa_kertyma.is_empty() and h.tasks == ["puut", "nurmi", "palju"]
		and h.lisa_auki("ranni", d), "V7 vanha tallennus ilman avaimia: tyhjät, lista %s, rännit auki" % [h.tasks])
	main._save_game()


## V5: heippapäivä. Lisähommat Santun ollessa Vaalassa: palkka ja luottamus paluussa, listan palkkion kanssa yhteen
## viestiin, ja aamulla, jos nukutaan ennen klo 12.
func _v5() -> void:
	await _odota_ulkona(20.0)
	var h = main.hommat
	var a = main.arki
	_paiva(["puut", "nurmi"])
	a.heippa_day = main.day
	main.clock_min = 9.0 * 60.0
	_pos(Mokki.SANTTU_LOCAL + Vector3(1.5, 0, 5.0))
	var raha0: float = main.money
	var l0: float = _luott()
	main._hommat_complete("ranni")
	main._hommat_complete("laituri")
	var k: Dictionary = h.lisa_kertyma.duplicate(true)
	main._update_hud()
	var hud: String = main._stats.text
	print("VH V5 poissa: kertymä %s, HUD '%s'" % [k, hud.replace("\n", " | ")])
	_ok(a.santtu_poissa() and main.money == raha0 and _luott() == l0 and float(k.get("mk", 0.0)) == 6.0
		and int(k.get("paiva", -1)) == main.day, "V5 Vaalassa: ei rahaa eikä luottamusta heti, kertymä %s" % [k])
	_ok(_viesteissa("Lisähomma tehty: Rännit! Santtu maksaa, kun tulee Vaalasta klo 12."), "V5 viesti: Santtu maksaa palatessaan")
	_ok("Santun hommat 0 / 2 · Santtu tulee klo 12 · lisät 2" in hud, "V5 heippapäivän HUD: '%s'" % hud.replace("\n", " | "))
	var rivi := _lisarivi()
	_ok(rivi.contains("Rännit ✔") and rivi.contains("Laituri ✔") and not "Kahvit" in rivi, "V5 repun rivi '%s'" % rivi)
	_viestit_pois()
	main.clock_min = 12.0 * 60.0 - 0.2
	var t := 0.0
	while not a.palannut and t < 5.0:
		await _odota(0.1)
		t += 0.1
	print("VH V5 paluu: palannut %s (%.1f s), raha %+.2f, luottamus %+.2f" % [a.palannut, t, main.money - raha0, _luott() - l0])
	_ok(a.palannut and is_equal_approx(main.money - raha0, 6.0) and is_equal_approx(_luott() - l0, 0.0) and h.lisa_kertyma.is_empty(),
		"V5 paluu klo 12: 6 mk (kaksi lisähommaa), luottamus vasta arviossa")
	_ok(_viesteissa("Santtu tuli Vaalasta ja katsoi pihan: lisähommista 6,00 mk."), "V5 paluun viesti lisähommista")
	# Listan palkkio ja lisähomma samaan viestiin.
	_paiva(["puut"])
	a.heippa_day = main.day
	main.clock_min = 9.0 * 60.0
	main._hommat_complete("nurmi")
	main._hommat_complete("puut")
	var palkkio: bool = a.palkkio
	_viestit_pois()
	raha0 = main.money
	main.clock_min = 12.0 * 60.0 - 0.2
	t = 0.0
	while not a.palannut and t < 5.0:
		await _odota(0.1)
		t += 0.1
	_ok(palkkio and a.palannut and is_equal_approx(main.money - raha0, main.PEKKA_RIDE_PRICE + Hommat.LISA_PALKKA)
		and _viesteissa("pullon pontikkaa. Lisähommista vielä 3,00 mk."),
		"V5 kaikki listahommat ja lisähomma Vaalassa ollessa: palkkio ja lisät yhdessä viestissä (%+.2f mk)" % (main.money - raha0))
	# Aamulla: lisähomma Vaalassa ollessa ja nukkumaan ennen klo 12.
	_paiva(["puut", "nurmi", "palju"])
	a.heippa_day = main.day
	main.clock_min = 9.0 * 60.0
	main._hommat_complete("ranni")
	var d0: int = main.day
	raha0 = main.money
	l0 = _luott()
	await _nuku()
	var rv: Dictionary = h.reviews[-1] if not h.reviews.is_empty() else {}
	var tahti: float = Luottamus.SYYT.get("tahti_%d" % int(rv.get("stars", 0)), {"d": 0.0}).d
	print("VH V5 aamu: päivä %d -> %d, raha %+.2f, luottamus %+.2f (tähdet %s %+.1f), arvio '%s'" % [d0, main.day,
		main.money - raha0, _luott() - l0, rv.get("stars"), tahti, rv.get("text", "")])
	_ok(main.day == d0 + 1 and h.lisa_kertyma.is_empty() and is_equal_approx(main.money - raha0, Hommat.LISA_PALKKA),
		"V5 nukuttu ennen klo 12: lisähomma maksettu aamulla (%+.2f mk)" % (main.money - raha0))
	_ok(int(rv.get("stars", 0)) < 3 and is_equal_approx(_luott() - l0, tahti),
		"V5 lista tekemättä: luottamus vain arviosta %+.1f, ei lisähommasta (yhteensä %+.2f)" % [tahti, _luott() - l0])
	_ok(int(rv.get("day", -1)) == d0 and Hommat.lisa_maara(1) in String(rv.get("text", "")),
		"V5 heippapäivän arvio mainitsee lisähomman: '%s'" % rv.get("text", ""))
	_ok(h.active and h.levossa("ranni", main.day) and not "ranni" in h.tasks and h.lisat.is_empty(),
		"V5 uusi päivä: rännit levossa, lista %s" % [h.tasks])
