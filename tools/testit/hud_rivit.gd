extends Node
## Ruudun rivit eivät mene toistensa alle (V-626, #381), 1280 × 720. Ajo: aja.sh scene hud_rivit
## Paalaimen tilarivi ja tilapalkit, pitkä vihje ja minikartta, "PURTU" ja pitkä viesti, kellon päivä 10 ja 123 sekä
## PA-pelin tehtävärivi ja Santun hermot. Mittaa suorakulmiot ja ottaa kuvan jokaisesta.

const Ruutu := preload("res://tools/testit/ruutu.gd")
const TILA := "Traktori 14 km/h  ·  diesel 86 %  ·  Pyöröpaalain: paali 63 %  ·  TYÖSSÄ  ·  Tienvarsipelto: karhotettu, 38 % paalattu  ·  sataa (poutaa klo 17.30)"
const VIHJE := "[E] Kiipeä metsästyslavalle odottamaan riistaa (illalla klo 18–22 hirvi, aamulla klo 5–8 metso ja jänis, tuuli kaakosta)   [Q] Ota kiikari esiin ja tähystä suon reunaa"
const VIESTI := "Kyy puri nilkkaan! Haava pitää puhdistaa ja sitoa ennen iltaa: mökin lääkekaapissa on kyypakkaus, tai aja Vaalan apteekkiin ennen kello viittä."

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	print(("HR OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _kuva(nimi: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await Ruutu.kuva(self, a.substr(7).replace(".png", "_hr_%s.png" % nimi))


## Ruudun viimeisen piirretyn rivin alue: Labelin teksti voi olla omaa kokoaan kapeampi, joten leveys lasketaan tekstistä.
func _rivien_alue(l: Label) -> Rect2:
	return Rect2(l.global_position, Vector2(l.size.x, l.get_line_count() * l.get_line_height()))


func run() -> void:
	for i in 20:
		await get_tree().process_frame
	main.clock_min = 13.0 * 60.0
	main._note.visible = false
	main.mokki.ensure_built()
	main._start_mopo()  # pelaaja mökin pihalle (kuvien tausta)
	await get_tree().create_timer(1.5).timeout
	main._testi_hud = true  # aja.sh kuvaa --nohud: HUD näkyviin mittausten ja kuvien ajaksi
	main._hud.visible = true
	var vp := get_viewport().get_visible_rect().size
	# 1. Paalaimen tilarivi: main.gd:n tilakone piilottaa rivin jalan, joten se asetetaan joka ruutu.
	main.set_process(false)
	for i in 4:
		main._mopo_label.text = TILA
		main._mopo_label.visible = true
		main._update_hud()
		await get_tree().process_frame
	_ok(main._hud.visible, "HUD näkyy kuvissa")
	var ml: Rect2 = _rivien_alue(main._mopo_label)
	var palkit: Rect2 = main._stat_bars.get_global_rect()
	_ok(ml.end.x <= palkit.position.x and ml.end.x <= vp.x, "tilarivi ennen tilapalkkeja (%.0f <= %.0f), rivejä %d" % [ml.end.x, palkit.position.x, main._mopo_label.get_line_count()])
	_ok(main._stats.text == "" or main._stats.position.y >= ml.end.y - 2.0, "matkatiedot tilarivin alla (%.0f, %.0f)" % [main._stats.position.y, ml.end.y])
	await _kuva("paalain")
	main._mopo_label.visible = false
	# 2. Pitkä vihje minikartan vieressä.
	for i in 30:
		main._hint.text = VIHJE
		main._update_hud()
		main._hint_bar.set_text(VIHJE)
		await get_tree().process_frame
	var pilli: Rect2 = main._hint_bar._pill.get_global_rect()
	var kartta := Rect2(main._minimap.global_position, main._minimap.size)
	_ok(main._minimap.visible and not pilli.intersects(kartta) and pilli.position.x >= 0.0 and pilli.end.x <= vp.x,
		"vihje ei minikartan alla (%s, kartta %s)" % [pilli, kartta])
	await _kuva("vihje")
	main._hint.text = ""
	main._hint_bar.set_text("")
	# 3. Purema ja pitkä viesti.
	main.bitten = true
	main._show_message(VIESTI, 6.0)
	for i in 6:
		main._msg.visible = true
		main._msg.text = VIESTI
		main._update_hud()
		await get_tree().process_frame
	var tila: Label = main._status
	var ala: float = tila.global_position.y + tila.size.y * 0.5 + tila.get_line_count() * tila.get_line_height() * 0.5
	_ok(tila.text != "" and main._msg_rect().position.y >= ala - 0.5, "viesti PURTU-rivin alla (%.0f >= %.0f)" % [main._msg_rect().position.y, ala])
	await _kuva("purtu")
	main.bitten = false
	main._msg.text = ""
	# 4. Kellon päivä.
	for d: int in [10, 123]:
		main.day = d
		main._update_hud()
		await get_tree().process_frame
		await get_tree().process_frame
		var fs := 11 if d < 100 else 9
		var lev := ThemeDB.fallback_font.get_string_size("PV%d" % d, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_ok(6.0 + lev <= 46.0 - 9.5, "PV%d ennen aurinkoa (%.1f <= 36,5)" % [d, 6.0 + lev])
		await _kuva("pv%d" % d)
	main.set_process(true)
	# 5. PA-peli.
	var pg = preload("res://scripts/pa_game.gd").new()
	pg.tupa = main.mokki_int
	main.mokki_int.add_child(pg)
	for i in 10:
		await get_tree().process_frame
	var f: Font = pg._task.get_theme_font("font")
	var tw: float = f.get_string_size(pg._task.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	var hw: float = f.get_string_size(pg._strike_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_ok(vp.x / 2.0 - tw / 2.0 >= 0.0 and vp.x / 2.0 + tw / 2.0 <= vp.x - 20.0 - hw, "PA-pelin tehtävä mahtuu hermojen viereen ('%s', %.0f px)" % [pg._task.text, tw])
	await _kuva("pa")
	main._testi_hud = false
	print("HR valmis, vikoja %d" % vikoja)
