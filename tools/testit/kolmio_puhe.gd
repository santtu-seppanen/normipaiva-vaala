extends Node3D
## Kolmiomittauksen kohtaukset (scripts/kolmio_kohtaus.gd) ääneen luettuina ilman muuta peliä: oikea ovi lahjojen kanssa ja ilman
## pelaajan lahjaa, väärät ovet ja aamu jokaisen iltakivan jälkeen. Rivi vaihtuu, kun sen puhe on loppunut. Jokaisella puhutulla
## rivillä pitää olla äänitiedosto (rivi AANI kertoo keston), muuten TESTI VIKA.
## Ajo: tools/testit/aja.sh --video tscn tools/testit/kolmio_puhe.tscn [--osa=ovi|vaara|aamu]
const Kolmio := preload("res://scripts/kolmiomittaus.gd")
const Kohtaus := preload("res://scripts/kolmio_kohtaus.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const TAUKO := 0.5  # s puheen jälkeen
const HILJAINEN := 1.2  # s kerronta- ja lahjarivillä

var out := "user://kolmio_puhe"
var _viat := 0
var _rivit := 0
var _nro := 0  # kuvan numero: yksi kuva kohtauksesta


func _ready() -> void:
	var osa := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	if osa in ["", "ovi"]:
		await _nayta("ovi", {})
		await _nayta("ovi", {"missing": Kolmio.SITES["vaala"].gift_me})
	if osa in ["", "vaara"]:
		for r: Dictionary in Kolmio.WRONG_DOORS["vaala"]:
			await _nayta("vaara", {"resident": r})
	if osa in ["", "aamu"]:
		await _nayta("aamu", {})
		for k: String in Kohtaus.KIVA_AAMU["vaala"]:
			await _nayta("aamu", {"kiva": k})
	print("KOLMIOPUHE %s: %d puhuttua riviä, %d vikaa" % ["OK" if _viat == 0 else "TESTI VIKA", _rivit, _viat])
	print("VALMIS")
	get_tree().quit()


func _nayta(tila: String, lisat: Dictionary) -> void:
	var info: Dictionary = Kolmio.SITES["vaala"]
	var ui: Node = Kohtaus.new()
	ui.mode = tila
	ui.woman = info.woman
	ui.friends = info.friends
	ui.gifts = info.gifts
	ui.auto = false
	for k: String in lisat:
		ui.set(k, lisat[k])
	add_child(ui)
	while is_instance_valid(ui) and ui._line < ui.lines.size():
		var r: Array = ui.lines[ui._line]
		var kesto := HILJAINEN
		if not r[0] in ["", "lahja"]:
			_rivit += 1
			kesto = Sfx.voice_length(Sfx.aaniryhma(r[0]), r[1])
			print("AANI %.1f s | %s | %s" % [kesto, r[0], r[1]])
			if kesto <= 0.0:
				_viat += 1
				print("TESTI VIKA: ei ääntä: ", r[0], " | ", r[1])
			kesto = maxf(kesto, HILJAINEN) + TAUKO
		await get_tree().create_timer(kesto).timeout
		if ui._line == 1:
			_nro += 1
			await Ruutu.kuva(self, out.path_join("kp_%02d_%s.png" % [_nro, tila]))
		if ui._line == ui.lines.size() - 1:
			break  # viimeisen rivin jälkeen kohtaus sulkeutuisi peliin
		ui._next()
	ui.queue_free()
	await get_tree().process_frame
