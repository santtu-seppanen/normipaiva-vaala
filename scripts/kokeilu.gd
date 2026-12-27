extends RefCounted
## Selaimen kokeiluversio ("Try in browser", #526): vain Paapeli (tarinan näytös I). Lähtö eteenpäin avaa lähtöikkunan
## (menu.gd open_lahto), joka ehdottaa asennuspaketteja ja antaa tallennuksen tiedostona. Päällä Web-viennissä
## (export_presets.cfg custom_features="kokeilu") ja työpöydällä lipulla `-- --kokeilu`. Vaalan, Kajaanin ja retkien
## tiedostoja ei ole Web-paketissa, joten niihin ei saa päästä mistään: main.gd _kokeilu_esto, testi `scene kokeilu`.

const TarinaTila := preload("res://scripts/tarina_tila.gd")
const LATAUS := "https://github.com/santtu-seppanen/normipaiva-vaala/releases/latest/download/"
## Asennusohjelmat (release.yml, sama lista tools/web/index.html): [tunnus, nimi, tiedosto].
const PAKETIT := [["windows", "Windows", "Normipaiva-Windows-asennus.exe"], ["macos", "Mac", "Normipaiva-Mac.dmg"],
	["linuxbsd", "Linux", "Normipaiva-Linux.AppImage"]]
const TIEDOSTO := "normipaiva-tallennus.cfg"
const TUONTI_MAX := 16 * 1024 * 1024


static func paalla() -> bool:
	return OS.has_feature("kokeilu") or "--kokeilu" in OS.get_cmdline_user_args()


## Paketit, pelaajan oma käyttöjärjestelmä ensimmäisenä (selaimessa Godotin web_windows, web_macos ja web_linuxbsd).
static func paketit() -> Array:
	var oma := []
	var muut := []
	for p: Array in PAKETIT:
		(oma if OS.has_feature("web_" + p[0]) or OS.has_feature(p[0]) else muut).append(p)
	return oma + muut


static func avaa_lataus(p: Array) -> void:
	OS.shell_open(LATAUS + p[2])


## Tallennus selaimen lataukseksi. Muualla kuin selaimessa (testi --kokeilu) ei tehdä mitään.
static func lataa_tallennus(tavut: PackedByteArray) -> void:
	if OS.has_feature("web") and not tavut.is_empty():
		JavaScriptBridge.download_buffer(tavut, TIEDOSTO, "application/octet-stream")


## Jatkuuko tallennus paikasta, jota kokeiluversiossa ei ole: Vaala, Kajaani, retki, oma kämppä tai näytös III?
static func ulkona(cfg: ConfigFile) -> bool:
	if int(cfg.get_value(TarinaTila.OSIO, "naytos", 1)) >= 3 or str(cfg.get_value("rikos_kamppa", "kamppa", "")) != "":
		return true
	var p = cfg.get_value("paikka", "tiedot", {})
	if not p is Dictionary:
		return false
	match str(p.get("maailma", "")):
		"", "mokki":
			return false
		"vaala":  # myös Neittävän tiet mopolla: siellä Vaala rakennettaisiin, jos se oli jo rakennettu tai ollaan sisällä
			return str(p.get("alue", "neittava")) != "neittava" or str(p.get("sisatila", "")) != "" \
				or bool(p.get("vaala_rakennettu", false))
	return true


static func tiedosto_ulkona(polku: String) -> bool:
	var cfg := ConfigFile.new()
	return FileAccess.file_exists(polku) and cfg.load(polku) == OK and ulkona(cfg)


## Tuotu tallennus: "" = kelpaa, muuten syy pelaajalle. ConfigFile osaa luoda olioita ja ladata resursseja (skriptin
## kanssa myös ajaa koodia), joten tiedosto, jossa on niitä, hylätään ennen lukemista. Samoin pakattu aamun tallennus.
static func tuonti_vika(tavut: PackedByteArray) -> String:
	const VAARA := "Tiedosto ei ole Normipäivän tallennus."
	if tavut.is_empty() or tavut.size() > TUONTI_MAX or tavut.has(0):
		return VAARA
	var txt := tavut.get_string_from_utf8()
	if not txt.contains("[peli]") or _olioita(txt):
		return VAARA
	var cfg := ConfigFile.new()
	if cfg.parse(txt) != OK:
		return "Tallennus on viallinen: tiedostoa ei voi lukea."
	for k in ["paiva", "rahat", "kello"]:
		var v = cfg.get_value("peli", k, "")
		if not (v is int or v is float):
			return "Tallennus on viallinen: siitä puuttuu tietoja."
	var data = cfg.get_value("aamu", "data", "")
	var koko = cfg.get_value("aamu", "koko", 0)
	if not data is String or not koko is int or koko < 0 or koko > TUONTI_MAX:
		return "Tallennus on viallinen: aamun tallennus ei kelpaa."
	if data != "":
		var raaka := Marshalls.base64_to_raw(data)
		if raaka.is_empty() or _olioita(raaka.decompress(koko, FileAccess.COMPRESSION_ZSTD).get_string_from_utf8()):
			return "Tallennus on viallinen: aamun tallennus ei kelpaa."
	return ""


static func _olioita(txt: String) -> bool:
	return RegEx.create_from_string("\\b(Object|Resource|SubResource|ExtResource)\\s*\\(").search(txt) != null
