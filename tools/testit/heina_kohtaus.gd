extends Node
## Heinätalkoiden kohtaus (cutscene.gd maatila_talkoot, V-238): rajaus. Ajo: aja.sh scene heina_kohtaus.
## --laji=sato tai --laji=kylvo ajaa saman sadonkorjuun (maatila_sato) tai kylvöjen (maatila_kylvot) kohtaukselle: kuvat ja
## kasvot (ilmeet.gd: isännällä on kasvot ja hän puhuu), ei rajaustarkistusta (kyykyssä pään arvio jalat + 1,8 m ei päde).
## Kohtauksen aikana mitataan joka ruudussa hahmojen päälaen paikka ruudulla (Camera3D.unproject_position): puhuvan
## hahmon pää ei saa rajautua yläreunan mustan palkin taakse (päälaki = jalat + 1,8 m). Kuvat shot_dir-kansioon
## sekunnin välein.

var main
var shot_dir := ""
var vikoja := 0
var laji := "heina"


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _kuva(nimi: String) -> void:
	if shot_dir == "" or DisplayServer.get_name() == "headless":
		return
	await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join(nimi + ".png"))


## Kohtauksen hahmot (Looks.make -> character.gd) kohtauksen esineiden alta.
func _hahmot() -> Array:
	var out: Array = []
	var pino: Array = [main.cutscene]
	while not pino.is_empty():
		var n: Node = pino.pop_back()
		if n.has_method("bone_position") and n is Node3D and (n as Node3D).is_visible_in_tree():
			out.append(n)
			continue
		pino.append_array(n.get_children())
	return out


func run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--laji="):
			laji = a.substr(7)
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var m = main.mokki
	m.ensure_built()
	tw = 0
	while not m.kaisua.built and tw < 3000:
		await get_tree().process_frame
		tw += 1
	var k: Node3D = m.kaisua
	main.clock_min = 13.0 * 60.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kello="):  # esim. --kello=0.33: yökohtaus lyhdyn valossa (V-636)
			main.clock_min = a.substr(8).to_float() * 60.0
			for i in 10:  # aurinko ja taivas kellon mukaan ennen kohtausta (main.gd _day_rhythm seisoo sen ajan)
				await get_tree().process_frame
	var lid := ""
	for job in k.site.legends:
		if k.LEGEND_KIND.get(job, "") == laji:
			lid = k.site.legends[job]
	var wait0: Array = k.tila.legend_wait.duplicate()
	var legends0: Dictionary = k.tila.legends.duplicate()
	if not lid in k.tila.legend_wait:
		k.tila.legend_wait.append(lid)
	if laji == "kylvo":
		# Pelissä kohtaus tulee kylvön jälkeen: viljapellot kylvetyksi, muuten lähikuvat täyttyvät täysikasvuisesta viljasta.
		for pe in k.pellot:
			if pe.kind() != "vilja":
				continue
			var f: Dictionary = k.tila.cells_of(pe.index)
			var ruudut: PackedByteArray = f.cells
			for i in ruudut.size():
				if ruudut[i] != k.tila.NONE:
					ruudut[i] = k.tila.V_KYLVETTY
			f.cells = ruudut
			pe.refresh_all()
			print("TESTI pelto %s kylvetyksi: %s" % [pe.field_name(), k.tila.census(pe.index)])
	main._farm_legend(k, laji)
	var kasvot := {}  # kasvotunnus -> [suun suurin avaus, puhui]
	var cam: Camera3D = main.cutscene._cam
	var vp := get_viewport().get_visible_rect().size
	var palkki := vp.y * 0.11  # cutscene.gd _layout_bars: musta palkki ylhäällä
	var t0 := Time.get_ticks_msec()
	var seuraava := 0.0
	var pahin := {}  # hahmon indeksi -> pienin päälaen y (px) kuvassa, kun hahmo on ruudun leveydellä ja edessä
	# Aika on peliaikaa: hitaalla koneella ja --nopea-ajossa kello eteni seinäkelloa eri tahtia, ja 60 s loppui kesken kohtauksen.
	var s := 0.0
	while main.cutscene.busy and s < 60.0 and Time.get_ticks_msec() - t0 < 900000:
		await get_tree().process_frame
		s += get_process_delta_time()
		var hs := _hahmot()
		for i in hs.size():
			var ch: Node3D = hs[i]
			var il: Node = ch.get_node_or_null("Ilmeet")
			if il != null:
				var kv: Array = kasvot.get(il.kuka, [0.0, false])
				kasvot[il.kuka] = [maxf(kv[0], il.arvo("suu_auki")), kv[1] or il.puhe_t > 0.0]
			var paa: Vector3 = ch.global_position + Vector3(0, 1.8, 0)
			var jalka: Vector3 = ch.global_position
			if cam.is_position_behind(paa):
				continue
			var p := cam.unproject_position(paa)
			var pj := cam.unproject_position(jalka)
			if p.x < 0.0 or p.x > vp.x or pj.y < 0.0:
				continue  # sivussa tai kokonaan yläpuolella: ei rajausta vaan pois kuvasta
			if not pahin.has(i) or p.y < pahin[i][0]:
				pahin[i] = [p.y, s]
		if s >= seuraava:
			await _kuva("%s_%04.1f" % [laji, s])
			var rivi := []
			for i in hs.size():
				if not is_instance_valid(hs[i]):  # kohtaus päättyi kuvanoton aikana
					continue
				var ch: Node3D = hs[i]
				var paa: Vector3 = ch.global_position + Vector3(0, 1.8, 0)
				rivi.append("%d:%s" % [i, "taka" if cam.is_position_behind(paa) else str(cam.unproject_position(paa).round())])
			print("HK %.1f s kamera %s päät %s" % [s, cam.global_position.round(), rivi])
			seuraava += 1.0
	if main.cutscene.busy:
		_vika("kohtaus ei päättynyt (%.1f s peliaikaa)" % s)
	print("HK kesto %.1f s, legenda kirjattu %s" % [s, k.tila.legends.has(lid)])
	for i in pahin:
		print("HK hahmo %d: päälaki ylimmillään y=%.0f px (%.1f s)" % [i, pahin[i][0], pahin[i][1]])
		if laji == "heina" and pahin[i][0] < palkki:
			_vika("hahmon %d pää rajautuu yläreunasta (y %.0f px, %.1f s)" % [i, pahin[i][0], pahin[i][1]])
	print("HK kasvot (tunnus: [suun suurin avaus, puhui]): ", kasvot)
	var isa: Array = kasvot.get("isanta_kaisua", [])
	if isa.is_empty():
		_vika("Kaisuan isännällä ei ole kasvoja kohtauksessa %s" % laji)
	elif not isa[1] or isa[0] < 0.1:
		_vika("Kaisuan isännän suu ei liiku kohtauksessa %s (avaus %.2f, puhui %s)" % [laji, isa[0], isa[1]])
	if laji == "heina" and not kasvot.has("emanta_kaisua"):
		_vika("Kaisuan emännällä ei ole kasvoja talkookohtauksessa")
	k.tila.legend_wait = wait0
	k.tila.legends = legends0
	print("HK valmis, vikoja %d" % vikoja)

