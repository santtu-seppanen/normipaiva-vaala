extends Node
## Välianimaatioiden läpikäynti: ajaa nimetyt välianimaatiot (cutscene.gd ja tarinan loput) oikeissa paikoissa peräkkäin ja
## kuvaa ne (cut_kuvaaja.gd). Ajo: tools/testit/aja.sh scene cutscenet --cut=juna_kajaani,mopo_vaala
## Ryhmät: matkat, mokki, neittava, vaala, kajaani. Laavun porukan, golfin, Openin ja tuparien kohtaukset kuvautuvat omista
## testeistään (porukka, porukka_golf, neittavan_open, tuparit), kun CUT_KUVAT on asetettu.

const Cutscene := preload("res://scripts/cutscene.gd")
const Looks := preload("res://scripts/looks.gd")
const Mokki := preload("res://scripts/mokki.gd")
const TynnyriSauna := preload("res://scripts/tynnyrisauna.gd")
const KaisuaTila := preload("res://scripts/kaisua_tila.gd")
const Korpikeittaja := preload("res://scripts/korpikeittaja.gd")
const ArkiRepliikit := preload("res://scripts/arki_repliikit.gd")
const RYHMAT := {
	"matkat": ["taksi_taneliin", "taksi_retki", "taksi_kotiin", "juna_kajaani", "juna_vaala", "bussi_vaala", "bussi_kajaani",
		"auto_kajaani", "auto_vaala", "mopo_vaala", "mopo_neittava"],
	"mokki": ["wasted", "bileet", "mopon_avaimet", "kuisti", "sato", "talkoot", "kylvo"],
	"neittava": ["makkara", "uinti", "kuljetus", "tynnyri_saapuu"],
	"vaala": ["muutto"],
	"kajaani": ["linna", "loppu1", "loppu2", "loppu3", "loppu4", "loppu5", "loppu6", "loppu7"],
}
const AUTO := {"malli": "volvo", "vari": Color(0.62, 0.1, 0.1), "kilpi": "OKA-412", "title": "MATKALLA",
	"repliikit": ["Oma auto. Radio toimii ja lämppäri melkein.", "Mopo kulkee perässä kärryssä."]}

var main
var shot_dir := ""
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ruutuja(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ei() -> void:
	pass


const RAJA_S := 420  # seinäkelloa: junamatka (27 s peliaikaa) vie ohjelmallisella piirrolla rinnakkaisajossa yli 150 s

## Käynnistää kohtauksen ja odottaa sen loppuun.
func _aja(nimi: String, aloita: Callable, piilota: Array = []) -> void:
	var cs: Node = main.cutscene
	print("CUTSCENE %s alkaa" % nimi)
	cs.hide_nodes = piilota
	for n in piilota:
		if is_instance_valid(n):
			n.visible = false
	cs.set_meta("cut_nimi", nimi)
	main._day_rhythm()  # aurinko testin kellonaikaan: välianimaation aikana valo ei muutu
	aloita.call()
	await _ruutuja(3)
	if not cs.busy:
		_vika("%s ei käynnistynyt" % nimi)
	var t0 := Time.get_ticks_msec()
	while cs.busy and Time.get_ticks_msec() - t0 < RAJA_S * 1000:
		await get_tree().process_frame
	if cs.busy:
		_vika("%s ei päättynyt %d sekunnissa" % [nimi, RAJA_S])
	cs.remove_meta("cut_nimi")
	cs.hide_nodes = []
	for n in piilota:
		if is_instance_valid(n):
			n.visible = true
	await _ruutuja(90)


func _maa(w: Node3D) -> Callable:
	return func(p: Vector3) -> Vector3:
		var l: Vector3 = w.to_local(p)
		return w.to_global(Vector3(l.x, w.h(l.x, l.z), l.z))


func _maa_mokki(p: Vector3) -> Vector3:
	var l: Vector3 = main.mokki.to_local(p)
	return main.mokki.to_global(Vector3(l.x, Mokki.h(l.x, l.z), l.z))


func run() -> void:
	var nimet: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cut="):
			for x in a.substr(6).split(","):
				nimet.append_array(RYHMAT.get(x, [x]))
	if nimet.is_empty():
		for r in RYHMAT.values():
			nimet.append_array(r)
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	if not OS.has_environment("CUT_KUVAT"):
		OS.set_environment("CUT_KUVAT", shot_dir)
	main._hud.visible = false
	for n: String in nimet:
		await _yksi(n)
	await _ruutuja(60)  # kuvien tallennus säikeissä ehtii loppuun
	print("TESTI valmis, vikoja %d" % vikoja)


## Matkan kohdekartta saapumiskuvaan (main.gd _saapumiskartta) kuten pelissä.
func _nayta(n: String) -> Callable:
	return func() -> Node3D:
		main._ensure_kajaani()
		return main._saapumiskartta(n.get_slice("_", 1))


func _yksi(n: String) -> void:
	var cs: Node = main.cutscene
	var hide: Array = [main.walker_out]
	if n in ["juna_vaala", "bussi_vaala"] and main.mopo_trip == null:  # Vaalan kartta saapumiskuvaan (pelissä aina olemassa)
		main._start_mopo(false)
		await _ruutuja(5)
	if n in ["juna_vaala", "bussi_vaala"]:
		await main.mopo_trip.vaala_rakenna(func(_t: String, _o: float) -> void: pass)
	match n:
		"taksi_taneliin":
			await _aja(n, func() -> void: cs.taxi_to_taneli(_ei))
		"taksi_retki":
			await _aja(n, func() -> void: cs.taxi_ride("HOIKANKANKAALLE", "Taksi ajaa Sotkamontietä etelään.",
				["Varuskuntaan vai? Kertaamaan, vai muuten vaan?", "Portilla on vartiomies."], _ei))
		"taksi_kotiin":
			main.mokki.ensure_built()
			await _aja(n, func() -> void: cs.taxi_home(main._koti_spawn(), "Ilta Pitkässä Tanelissa. Taksi 280 mk.\nMielihyvä 60 · Maine 40", _ei), hide)
		"juna_kajaani", "juna_vaala":
			await _aja(n, func() -> void: cs.train_ride(n.trim_prefix("juna_"), _ei, Callable(), _nayta(n)))
		"bussi_vaala", "bussi_kajaani":
			await _aja(n, func() -> void: cs.bus_ride(n.trim_prefix("bussi_"), _ei, Callable(), _nayta(n)))
		"auto_kajaani", "auto_vaala":
			await _aja(n, func() -> void: cs.oma_auto_ajo(n.trim_prefix("auto_"), AUTO, _ei))
		"mopo_vaala", "mopo_neittava":
			var kyyti: Dictionary = Mokki.SANTTU_LOOK if n == "mopo_vaala" else Cutscene.HELENA
			await _aja(n, func() -> void: cs.mopo_ride(n.trim_prefix("mopo_"), kyyti, _ei))
		"wasted", "bileet", "mopon_avaimet", "kuisti", "sato", "talkoot", "kylvo":
			await _mokki(n, hide)
		"makkara", "uinti", "kuljetus", "tynnyri_saapuu":
			await _neittava(n, hide)
		"muutto":
			await _muutto()
		_:
			await _kajaani(n)


func _mokki(n: String, hide: Array) -> void:
	var cs: Node = main.cutscene
	var m: Node3D = main.mokki
	m.ensure_built()
	var tw := 0
	while not m.kaisua.built and tw < 3000:
		await get_tree().process_frame
		tw += 1
	if m.santtu != null:
		hide = hide + [m.santtu]
	match n:
		"wasted":
			main.clock_min = 22.0 * 60.0
			var wake: Vector3 = main._koti_spawn()
			var face: Vector3 = wake - m.gpos(Vector3(Mokki.COTTAGE_LOCAL.x, 0, Mokki.COTTAGE_LOCAL.y))
			face.y = 0.0
			var at: Vector3 = _maa_mokki(m.to_global(Vector3(-7.0, 0, -24.0)))
			await _aja(n, func() -> void: cs.wasted_phone(at, "Rekka oli isompi.", "auto", wake, face,
				"Aamu Paapelin kuistilla. Kaikki paikat on kipeinä.", _ei), hide)
		"bileet":
			main.clock_min = 22.0 * 60.0
			await _aja(n, func() -> void: cs.mokki_party(m.porch_pos(6.0), m.global_rotation.y,
				"Paapelin kotiviiniä 9 päivän käymisen jälkeen  ·  Santtu, Sinikka, Korpi-Kalle, Joni ja Esa", _ei, true), hide + [main.kalle])
		"mopon_avaimet":
			main.clock_min = 12.0 * 60.0
			var sp: Vector3 = _maa_mokki(m.to_global(Mokki.MOPO_LOCAL + Vector3(1.6, 0, 0.9)))
			var hp: Vector3 = _maa_mokki(m.to_global(Mokki.MOPO_LOCAL + Vector3(1.6, 0, 2.3)))
			await _aja(n, func() -> void: cs.mopon_avaimet(sp, hp, _maa_mokki, Mokki.SANTTU_LOOK, TynnyriSauna.SANTTU_VALMIS,
				"NÄYTÖS II: VAALA", "Mopon avaimet. Vaala, retket ja juna aukeavat.", _ei), hide)
		"kuisti":
			main.clock_min = 20.0 * 60.0
			await _aja(n, func() -> void: cs.kuisti_ilta(m.kuisti_lay(), "makkara", ArkiRepliikit.KUISTI_JUTTU, _ei), hide)
		_:
			main.clock_min = 13.0 * 60.0
			var laji: String = {"sato": "sato", "talkoot": "heina", "kylvo": "kylvo"}[n]
			var k: Node3D = m.kaisua
			var lid := ""
			for job in k.site.legends:
				if k.LEGEND_KIND.get(job, "") == laji:
					lid = k.site.legends[job]
			if not lid in k.tila.legend_wait:
				k.tila.legend_wait.append(lid)
			if n == "kylvo":  # legenda katsotaan juuri kylvetyllä pellolla
				for id in k.tila.fields:
					var ruudut: PackedByteArray = k.tila.fields[id].cells
					for i in ruudut.size():
						if ruudut[i] == KaisuaTila.V_KYPSA:
							ruudut[i] = KaisuaTila.V_KYLVETTY
					k.tila.fields[id].cells = ruudut
				for p in k.pellot:
					p.refresh_all()
				await _ruutuja(5)
			await _aja(n, func() -> void: main._farm_legend(k, laji), [])


func _neittava(n: String, hide: Array) -> void:
	var cs: Node = main.cutscene
	main.mokki.ensure_built()
	main._ensure_mopo_trip()
	main.mopo_trip.ensure_built()
	await _ruutuja(20)
	var vl: Node3D = main.mopo_trip.neittava
	if main.mokki.santtu != null:
		hide = hide + [main.mokki.santtu]
	var maa := _maa(vl)
	match n:
		"makkara":
			main.clock_min = 21.0 * 60.0
			var lake: Vector3 = vl.global_basis * Vector3(vl.laavu_lake.x, 0, vl.laavu_lake.y)
			await _aja(n, func() -> void: cs.makkara(vl.to_global(vl.laavu_fire), lake, _ei), hide)
		"uinti":
			main.clock_min = 14.0 * 60.0
			var wl: float = vl.to_global(Vector3(0, vl.beach_wl, 0)).y
			for z in range(4, 18, 2):  # uimari ui oikeassa pinnassa eikä pohjan alla
				var l: Vector3 = vl.to_local(vl.beach_frame() * Vector3(0, 0, z))
				var ero: float = vl.water_y(l.x, l.z) - vl.beach_wl
				if absf(ero) > 0.1:
					_vika("uinti: vedenpinta %.2f m pielessä kohdassa z %d" % [ero, z])
			await _aja(n, func() -> void: cs.swim_dive(vl.beach_frame(), wl, func(g: Vector3) -> float: return maa.call(g).y, _ei), hide)
		"kuljetus":
			main.clock_min = 13.0 * 60.0
			while not main.mokki.kaisua.built:
				await get_tree().process_frame
			await _aja(n, func() -> void: main._tynnyri_kuljetus(), [])
		"tynnyri_saapuu":
			main.clock_min = 20.0 * 60.0
			var cast := {"santtu_look": Mokki.SANTTU_LOOK, "kalle_look": Korpikeittaja.KALLE, "puut": main._laavun_puut}
			await _aja(n, func() -> void: cs.tynnyri_saapuminen(vl.barrel_frame(), maa, cast, TynnyriSauna.SAAPUU_REPLIIKIT, _ei), hide)


func _muutto() -> void:
	main.clock_min = 12.0 * 60.0
	main._ensure_mopo_trip()
	main.mopo_trip.ensure_built()
	main.mopo_trip.vaala_solmu()
	await _ruutuja(20)
	var ko = main.rikos_osa("kamppa")
	ko.kamppa = "kiertotie"
	var od: Array = main._kamppa_ovi_paikka()
	if od.is_empty():
		_vika("muutto: kämpän ovea ei löydy")
		return
	var cast := {"pelaaja": Looks.player(), "santtu": Mokki.SANTTU_LOOK, "talbot": true, "kamppa": "kiertotie",
		"masa": preload("res://scripts/rikos/amikset.gd").LOOKS.masa}
	await _aja("muutto", func() -> void: main.cutscene.muuttopaiva(main.mopo_trip.to_global(od[0]), od[1], cast, _ei), [])


func _kajaani(n: String) -> void:
	main.clock_min = 18.0 * 60.0
	if main.state != "in_kajaani":
		main._ensure_kajaani()
		main.kajaani.ensure_built()
		main._enter_kajaani()
		await _ruutuja(40)
	main._hud.visible = false
	var k: Node3D = main.kajaani
	if n == "linna":
		main.clock_min = 21.0 * 60.0
		await _aja(n, func() -> void: main.cutscene.helena_linna(main.rikos_osa("helena").linna_paikat(), Looks.player(), _ei), [k.walker])
	elif n.begins_with("loppu"):
		var mk = main.rikos_osa("muutto_kajaani")
		await _aja(n, func() -> void: mk.esita(int(n.trim_prefix("loppu")), "keskusta", _ei, {"talbot": true}), [k.walker, k.mopo])
	else:
		_vika("tuntematon välianimaatio %s" % n)
