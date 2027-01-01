extends RefCounted
## Tuomattomat tiedostot, kun peli ajetaan suoraan projektikansiosta (`godot .`). Uusi biisi, ääni tai kuva tulee gitistä, mutta
## Godot lukee siitä tuodun version kansiosta `.godot/imported`, jonka vain editori tai `godot --headless --import` tekee.
## ResourceLoader.exists sanoo tuomattomallekin true (se katsoo vain .import-tiedoston), mutta load() antaa null: Walkman näytti
## uuden kasetin soivan ja oli hiljaa. Biisit luetaan siksi tarvittaessa suoraan tiedostosta (aani), ja muista tulee ilmoitus
## valikkoon (tarkista, viesti). Viedyssä pelissä (Windows, selain) kaikki on tuotu, eikä täällä tehdä mitään.

static var _aloitettu := false  # kerran käynnistystä kohden: uusi peli lataa kentän uudelleen
static var _tehtava := -1
static var _puuttuu := PackedStringArray()


## Onko tiedoston tuotu versio olemassa? Tiedosto, jota ei tuoda (.gd, .json), on aina.
static func tuotu(polku: String) -> bool:
	if OS.has_feature("template"):
		return true
	var c := ConfigFile.new()
	if c.load(polku + ".import") != OK:
		return true
	for p: String in c.get_value("deps", "dest_files", []):
		if not FileAccess.file_exists(p):
			return false
	return true


## Ääni tuotuna, tai tuomaton mp3 ja ogg suoraan tiedostosta. null, jos tiedostoa ei saa auki.
static func aani(polku: String) -> AudioStream:
	if tuotu(polku):
		return load(polku) as AudioStream
	match polku.get_extension().to_lower():
		"mp3":
			return AudioStreamMP3.load_from_file(polku)
		"ogg":
			return AudioStreamOggVorbis.load_from_file(polku)
	return null


## Etsii tuomattomat taustasäikeessä pelin latautuessa (n. 1100 tiedostoa).
static func tarkista() -> void:
	if not _aloitettu and not OS.has_feature("template"):
		_aloitettu = true
		_tehtava = WorkerThreadPool.add_task(func() -> void: _puuttuu = _etsi("res://assets"))


## Haku kuitataan valmiiksi, myös kun peli suljetaan ennen valikkoa (main.gd _notification): kuittaamaton tehtävä jäi säiealtaaseen, joka
## tuhotaan vasta GDScriptin jälkeen, ja sen lambda kaatoi Godotin sulkiessa (V-997).
static func odota() -> void:
	if _tehtava >= 0:
		WorkerThreadPool.wait_for_task_completion(_tehtava)
		_tehtava = -1


## Ilmoitus pelaajalle tai tyhjä. Odottaa haun loppuun.
static func viesti() -> String:
	if _tehtava < 0:
		return ""
	odota()
	if _puuttuu.is_empty():
		return ""
	push_warning("Tuomatta: %s" % ", ".join(_puuttuu))
	return "%d uutta tiedostoa on tuomatta, joten osa kuvista ja äänistä voi puuttua. Sulje peli ja aja kerran: godot --headless --import" % _puuttuu.size()


static func _etsi(kansio: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(kansio):
		if f.ends_with(".import"):
			var polku := kansio.path_join(f.trim_suffix(".import"))
			if FileAccess.file_exists(polku) and not tuotu(polku):
				out.append(polku)
	for d in DirAccess.get_directories_at(kansio):
		out.append_array(_etsi(kansio.path_join(d)))
	return out
