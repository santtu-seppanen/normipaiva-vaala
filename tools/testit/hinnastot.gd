extends Node3D
## Baarien liitutaulut ja repliikit samoissa hinnoissa kuin kassa (main.gd KAJ_TISKIT, SIITARI_MENU), rivit taulun leveydellä.
## Kuva jokaisesta taulusta läheltä. Ajo: tools/testit/aja.sh tscn tools/testit/hinnastot.tscn

const Ruutu := preload("res://tools/testit/ruutu.gd")

var _vikoja := 0
var _out := "user://hinnastot"
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	_aja.call_deferred()


func _aja() -> void:
	var main: GDScript = load("res://scripts/main.gd")
	var kymppi: Dictionary = main.KAJ_TISKIT.kympin_paikka.menu
	var siitari: Dictionary = main.SIITARI_MENU
	var baari: Node3D = load("res://scripts/kajaani_baari_interior.gd").new()
	baari.set("kind", "kympin_paikka")
	await _sali("kymppi", baari, {"Tuoppi": kymppi.kymppi[1], "Kaks": kymppi.kaks[1], "Makkara": kymppi.makkara[1]})
	var asema: Dictionary = main.KAJ_TISKIT.asemanbaari.menu
	var asemabaari: Node3D = load("res://scripts/kajaani_baari_interior.gd").new()
	asemabaari.set("kind", "asemanbaari")
	await _sali("asemanbaari", asemabaari, {"Kahvi": asema.kahvi[1], "Kahvi ja munkki": asema.munkki[1], "Lihapiirakka": asema.piirakka[1], "Tuoppi": asema.tuoppi[1]})
	await _sali("siitari", load("res://scripts/siitari_interior.gd").new(), {"Tuoppi": siitari.karhu[1], "Lonkero": siitari.lonkero[1], "Kahvi ja munkki": siitari.kahvi[1]})
	# Pienoispelin taulu piirtyy kesken pelin: hinnat lähdekoodista.
	for f: String in ["bar_game"]:
		var koodi := FileAccess.get_file_as_string("res://scripts/%s.gd" % f)
		for t: Array in [["Tuoppi", siitari.karhu[1]], ["Lonkero", siitari.lonkero[1]], ["Jallu", siitari.jallu[1]]]:
			if not koodi.contains("[\"%s\", \"%s\"]" % [t[0], _mk(t[1])]):
				_vika("%s: %s ei ole %s" % [f, t[0], _mk(t[1])])
	for koodi: String in [FileAccess.get_file_as_string("res://scripts/kajaani_baari_interior.gd"), FileAccess.get_file_as_string("res://scripts/main.gd")]:
		if koodi.contains("Kakstoista markkaa tuoppi"):
			_vika("repliikki sanoo tuopin hinnaksi kakstoista")
	print("TESTI valmis, vikoja %d" % _vikoja)
	get_tree().quit(1 if _vikoja > 0 else 0)


func _sali(nimi: String, sali: Node3D, hinnat: Dictionary) -> void:
	add_child(sali)
	sali.ensure_built()
	for i in 4:
		await get_tree().process_frame
	var tauluja := 0
	for t: Node in sali.find_children("Liitutaulu*", "", true, false):
		var luettu := {}
		var rivi := ""
		var lev := 0.0
		for l: Label3D in t.find_children("*", "Label3D", true, false):
			lev = maxf(lev, l.get_aabb().size.x)
			if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT:
				rivi = l.text
			elif rivi != "":
				luettu[rivi] = l.text
				rivi = ""
		print("HINNASTO %s %s, levein teksti %.2f m" % [nimi, luettu, lev])
		if not luettu.has(hinnat.keys()[0]):
			continue
		tauluja += 1
		for h: String in hinnat:
			if str(luettu.get(h, "")) != _mk(hinnat[h]):
				_vika("%s: %s taulussa %s, kassalla %s" % [nimi, h, luettu.get(h, "ei ole"), _mk(hinnat[h])])
		var p: Transform3D = (t as Node3D).global_transform
		_cam.look_at_from_position(p.origin + p.basis.z * 1.7 + p.basis.x * 0.2, p.origin, Vector3.UP)
		_cam.current = true
		await Ruutu.kuva(self, "%s/%s_%d.png" % [_out, nimi, tauluja])
	if tauluja == 0:
		_vika("%s: hinnastoa ei löytynyt" % nimi)
	sali.queue_free()
	await get_tree().process_frame


func _mk(v: float) -> String:
	return ("%.2f" % v).replace(".", ",")


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA " + t)
