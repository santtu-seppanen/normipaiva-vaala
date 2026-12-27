extends Node
## Keskusteluikkunan sovitus (scripts/dialogue_box.gd) ilman koko peliä: jokainen teksti ikkunan sisällä ja ikkuna ruudulla,
## kun repliikki, hintarivi tai valintalista on pitkä. aja.sh tscn tools/testit/puheikkuna.tscn

const DialogueBox := preload("res://scripts/dialogue_box.gd")

var out := "user://puheikkuna"
var vikoja := 0


func _opt(text: String, enabled := true, reason := "") -> Dictionary:
	return {"id": text, "text": text, "enabled": enabled, "reason": reason}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and not args[0].begins_with("--"):
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var bg := ColorRect.new()
	bg.color = Color(0.35, 0.45, 0.35)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box = DialogueBox.new()
	add_child(box)
	await get_tree().process_frame
	var kauppa := [_opt("Anna 2 l mustikoita piirakkaan", false, "ämpärissä 0 l mustikoita"), _opt("Myy puolukoita (2 l × 0,60 mk)"),
		_opt("Myy mustikoita (2 l × 0,80 mk)"), _opt("Myy hilloja (2 l × 4,20 mk)"), _opt("Myy kantarelleja (1 l × 1,80 mk)"),
		_opt("Myy herkkutatteja (3 l × 1,50 mk)", false, "Eila ei ota tänään enempää"), _opt("Kuutonen keskiolutta (14,50 mk)"),
		_opt("Grillimakkara (3,90 mk)", false, "on jo mukana"), _opt("Tulitikut (1,30 mk)"), _opt("Korvapuusti (1,80 mk)"),
		_opt("Lihapiirakka (2,50 mk)"), _opt("Sokeri 1 kg (kotiviiniin) (1,90 mk)"), _opt("Turbohiiva (kotiviiniin) (5,50 mk)"),
		_opt("Iltalehti (1,50 mk)"), _opt("Matopurkki (onkimadot) (2,00 mk)"), _opt("Hyttysmyrkky (5 päivää) (4,50 mk)"),
		_opt("Marjapoimuri (puolukoille) (24,90 mk)", false, "rahat ei riitä"), _opt("Mitä kuuluu?"), _opt("Lopeta")]
	var lyhyt := [_opt("Mitä kuuluu?"), _opt("Lopeta")]
	var toivo := [_opt("Perkaa marjat pöydällä ensin (roskaa 15 %, 10 min)"), _opt("Lajittele tatit pöydällä: sappitatit pois (10 min)"),
		_opt("Punnitse puolukoita (2 l ≈ 1,3 kg × 1,80 mk/kg)"), _opt("Punnitse mustikoita (3 l ≈ 1,86 kg × 2,65 mk/kg)"),
		_opt("Punnitse hilloja (3 l ≈ 1,8 kg × 14,40 mk/kg)"), _opt("Punnitse kantarelleja (1 l ≈ 0,35 kg × 11,45 mk/kg)"),
		_opt("Punnitse herkkutatteja (3 l ≈ 1,2 kg × 8,10 mk/kg)", false, "ei tatteja sulta tänään"), _opt("Mitä kuuluu?"), _opt("Lopeta")]
	var pitka := "Voi hyvä ihminen, sappitatteja! Kato nyt: tumma verkko ja punaset pillit. Nää lentää ojaan. Lopuista annan puolet, ku pitää joka jalka syynätä. Ja ens kerralla katot ite, ennen ku tuut tänne niitten kans."
	var tieto := "Tänään mk/kg: puolukka 1,80 · mustikka 2,65 · hilla 14,40 · kantarelli 11,45 · herkkutatti 8,10"
	var kolmetoista := kauppa.slice(0, 13)
	var tapaukset := [["lyhyt", "Moi.", lyhyt, ""], ["ilman_repliikkia", "", lyhyt, "+17 mk"], ["toivo", "Seis!", toivo, "Rahaa 79,75 mk\n" + tieto],
		["kauppa", "Kas, Santun vieras.", kauppa, "Rahaa 100,00 mk"], ["kauppa_vastaus", pitka, kauppa, tieto + " · Eila ottaa tänään vielä 3 l"],
		["kolmetoista", pitka, kolmetoista, ""], ["kaksitoista", pitka, kauppa.slice(0, 12), tieto], ["pitka_rivi", "Hetkinen.", [_opt("Lainaan tämän kirjan (Pikkukaupungin unelmia ja muita kertomuksia Kainuusta)", false, "ota kirja ensin hyllystä (kotiseutuosasto takaseinällä)"),
			_opt("Palautan kirjan", false, "sinulla ei ole lainaa"), _opt("Lopeta")], ""], ["lyhyt_taas", "No moi.", lyhyt, ""]]
	for t: Array in tapaukset:
		if box.is_open():
			box.reply(t[1], t[2], t[3])
		else:
			box.open("Kauppa-auton Eila", Color(0.5, 0.75, 1.0), t[1], t[2], t[3])
		for i in 4:
			await get_tree().process_frame
		await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("pi_%s.png" % t[0]))
		_tarkista(box, t[0])
	box.say_lines(["Eka rivi.", pitka], lyhyt)
	for i in 4:
		await get_tree().process_frame
	_tarkista(box, "sivut")
	# Nimi kerran (V-642): alun nimi pois, kun se on jo otsikossa; muu puhuja ja kerronta ennallaan.
	for t: Array in [["Emäntä: \"Hyvää ruokahalua.\"", "Gasthausin emäntä", "Hyvää ruokahalua."],
			["Baarimikko: \"Kippis.\"", "Baarimikko", "Kippis."], ["Jussi: \"Moi.\"", "Baarimikko", "Jussi: \"Moi.\""],
			["Baarimikko: \"Kippis.\" Tuoppi kolahtaa.", "Baarimikko", "Baarimikko: \"Kippis.\" Tuoppi kolahtaa."],
			["Terassilta näkyy silta.", "Baarimikko", "Terassilta näkyy silta."], ["", "Baarimikko", ""]]:
		var sai: String = DialogueBox.ilman_nimea(t[0], t[1])
		if sai != t[2]:
			print("TESTI VIKA nimi otsikossa ja tekstissä: '%s' -> '%s'" % [t[0], sai])
			vikoja += 1
	box.open("Gasthausin emäntä", Color(0.75, 0.9, 0.6), "Emäntä: \"Hiljaisuus kymmenestä. Ja mopot pihaan, ei rappuun.\"", lyhyt)
	for i in 4:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("pi_nimi.png"))
	_tarkista(box, "nimi")
	print("PI valmis, vikoja %d, kuvat: %s" % [vikoja, out])
	get_tree().quit(1 if vikoja > 0 else 0)


func _tarkista(box, nimi: String) -> void:
	var pr: Rect2 = box._panel.get_global_rect()
	var ruutu := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	var ok := ruutu.encloses(pr)
	if not ok:
		print("TESTI VIKA %s: ikkuna %s ei mahdu ruutuun" % [nimi, pr])
		vikoja += 1
	var alin := 0.0
	var pienin := 99
	for l: Label in ([box._name, box._text, box._info_label, box._help] + box._rows):
		if not l.visible:
			continue
		var r := l.get_global_rect()
		var fs := l.get_theme_font_size("font_size")
		var leveys := r.size.x
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			leveys = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		alin = maxf(alin, r.end.y)
		if l in box._rows:
			pienin = mini(pienin, fs)
		if not pr.grow(-4.0).encloses(Rect2(r.position, Vector2(leveys, r.size.y))):
			print("TESTI VIKA %s: teksti '%s' (%s, leveys %.0f) ikkunan %s ulkopuolella" % [nimi, l.text.left(40), r, leveys, pr])
			vikoja += 1
	print("PI %s: ikkuna %s, valintojen fontti %d, tyhjää alla %.0f px" % [nimi, pr, pienin, pr.end.y - alin])
	if pr.end.y - alin > 30.0:  # lankkukehys ja paperin reunus (dialogue_box.gd PAD)
		print("TESTI VIKA %s: ikkunan alaosa tyhjä (%.0f px)" % [nimi, pr.end.y - alin])
		vikoja += 1
