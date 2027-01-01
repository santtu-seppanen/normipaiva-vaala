extends Resource
## Laskettujen meshien levyvälimuisti (user://cache): esim. maastolaatat lasketaan GDScriptillä sekunteja, mutta
## valmiin binääriresurssin lataus vie murto-osan. key kertoo, mistä syötteistä meshit on laskettu; jos se ei
## täsmää (korkeusmalli, kartta tai laskentatapa muuttui), lasketaan uudelleen.

const DIR := "user://cache"
## Valmiit välimuistit (selainversio): pages.yml leipoo user://cachen ja user://hahmot tähän kansioon ennen vientiä
## (tools/selain_valimuistit.gd), jotta selain ei laske niitä ensimmäisellä kerralla. Luetaan vain vientiversiossa
## (kayta_valmista), kun oma välimuisti puuttuu tai sen avain ei täsmää; avain tarkistetaan samoin. Kansio ei ole
## gitissä eikä työpöytäpaketeissa (export_presets.cfg exclude_filter).
const VALMIS := "res://valmis_valimuisti"
## Itse skripti (ei class_namea: projekti lataa skriptit preloadilla, ja class_name vaatii editorin luokkalistan).
const MeshBundle := preload("res://scripts/mesh_bundle.gd")

const Ajastus := preload("res://scripts/ajastus.gd")
const Lukko := preload("res://scripts/lukko.gd")
const LAHTEET := VALMIS + "/lahteet.res"
static var lahteet := {}  # lähdetiedosto -> tiiviste (lahde_md5)

@export var key := ""
@export var meshes: Array[ArrayMesh] = []
@export var by_key := {}  # syötteen tiiviste -> ArrayMesh (load_dict / save_dict)


## Avaimella key tallennettu sanakirja (tiiviste -> mesh) tai tyhjä, jos avain ei täsmää.
static func load_dict(name: String, key: String) -> Dictionary:
	var b := _lataa(name, key)
	return b.by_key if b != null else {}


## Valmiit välimuistit käyttöön: vientiversio, tai --valmis-valimuisti (kokeilu editorin Godotilla).
static func kayta_valmista() -> bool:
	return OS.has_feature("template") or "--valmis-valimuisti" in OS.get_cmdline_user_args()


## Selaimen omat nopeutukset (valmiit puut ja vesi välimuistissa, maaston törmäys neliöinä): vain selaimessa, sen
## leivonnassa (tools/selain_valimuistit.gd asettaa leivonta) ja kokeilulipulla. Työpöytäversio laskee nämä itse.
static var leivonta := false


static func selaimelle() -> bool:
	return leivonta or OS.has_feature("web") or "--valmis-valimuisti" in OS.get_cmdline_user_args()


## Avaimella key tallennettu nippu omasta välimuistista tai (vientiversiossa) valmiista, tai null.
static func _lataa(name: String, key: String) -> MeshBundle:
	var t := Time.get_ticks_usec()
	var b := _etsi(name, key)
	if Ajastus.paalla:
		print("AJASTUS välimuisti: %-28s %s %6.0f ms" % [name, "osui" if b != null else "OHI ", (Time.get_ticks_usec() - t) / 1000.0])
	return b


static func _etsi(name: String, key: String) -> MeshBundle:
	var kansiot := [DIR, VALMIS] if kayta_valmista() else [DIR]
	for d: String in kansiot:
		var path := "%s/%s.res" % [d, name]
		var b: MeshBundle
		if ResourceLoader.exists(path):
			b = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MeshBundle
		elif d == VALMIS and FileAccess.file_exists(path + PAKATTU):
			b = _pura(path + PAKATTU)
		if b != null and b.key == key:
			return b
	return null


## Selainpaketin niput pakataan kokonaisina (tools/selain_valimuistit.gd): FLAG_COMPRESS pakkaa 4 kt:n paloissa eikä huomaa
## lohkojen välistä toistoa (Neittävän maasto 14 Mt -> 7 Mt). Tiedosto: pakkaamaton koko (64 bittiä) ja zstd.
const PAKATTU := ".zst"


static func pakkaa(nippu: MeshBundle, kohde: String) -> void:
	var valiaikainen := OS.get_temp_dir().path_join("normipaiva_nippu.res")
	ResourceSaver.save(nippu, valiaikainen)
	var raaka := FileAccess.get_file_as_bytes(valiaikainen)
	DirAccess.remove_absolute(valiaikainen)
	var f := FileAccess.open(kohde, FileAccess.WRITE)
	f.store_64(raaka.size())
	f.store_buffer(raaka.compress(FileAccess.COMPRESSION_ZSTD))


## Resurssin voi ladata vain tiedostosta: selaimen /tmp on muistissa.
static func _pura(polku: String) -> MeshBundle:
	var f := FileAccess.open(polku, FileAccess.READ)
	var koko := f.get_64()
	var raaka := f.get_buffer(f.get_length() - 8).decompress(koko, FileAccess.COMPRESSION_ZSTD)
	var valiaikainen := OS.get_temp_dir().path_join("%s.res" % polku.get_file().get_basename())
	var g := FileAccess.open(valiaikainen, FileAccess.WRITE)
	if g == null or raaka.size() != koko:
		push_warning("Valmis välimuisti ei auennut: " + polku)
		return null
	g.store_buffer(raaka)
	g.close()
	raaka.clear()
	var b := ResourceLoader.load(valiaikainen, "", ResourceLoader.CACHE_MODE_IGNORE) as MeshBundle
	DirAccess.remove_absolute(valiaikainen)
	return b


## Lähdetiedoston (skripti tai aineisto) tiiviste välimuistin avaimeen: kun lähde muuttuu, lasketaan uudelleen. Vientipaketissa
## skriptin lähdettä (.gd) ei ole, vain käännetty .gdc, ja tiiviste on tyhjä: valmiin välimuistin avain ei koskaan täsmännyt
## (selain laski mökin maaston 6 s). Leivonta tallentaa siksi tiivisteet (LAHTEET) selainpaketin mukaan, myös aineistosta,
## jota paketissa ei ole (puut.bin). Työpöytäpaketissa tiiviste on .gdc-tiedostosta: ilman sitä pelkkä laskentatavan muutos ei
## vaihtanut avainta, ja päivitetty peli käytti vanhaa mökin maastoa (V-927).
static func lahde_md5(polku: String) -> String:
	if not selaimelle():
		for p: String in [polku, polku + "c"]:  # .gd tai paketin .gdc
			if FileAccess.file_exists(p):
				return FileAccess.get_md5(p)
		return ""
	if Lukko.on(lahteet, polku):  # myös taustasäie kysyy (mökin metsä)
		return Lukko.hae(lahteet, polku)
	var m := ""
	if FileAccess.file_exists(polku):
		m = FileAccess.get_md5(polku)
	elif kayta_valmista() and ResourceLoader.exists(LAHTEET):
		m = (ResourceLoader.load(LAHTEET) as MeshBundle).by_key.get(polku, "")
	Lukko.aseta(lahteet, polku, m)
	return m


static func save_dict(name: String, key: String, dict: Dictionary) -> void:
	var nb := MeshBundle.new()
	nb.key = key
	nb.by_key = dict
	DirAccess.make_dir_recursive_absolute(DIR)
	var err := ResourceSaver.save(nb, "%s/%s.res" % [DIR, name], ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_warning("Välimuistiin tallennus epäonnistui (%s): %d" % [name, err])


## Meshit välimuistista avaimella key, tai make.call() (palauttaa Array[ArrayMesh]) ja tallennus.
static func get_or_make(name: String, key: String, make: Callable) -> Array[ArrayMesh]:
	var path := "%s/%s.res" % [DIR, name]
	var b := _lataa(name, key)
	if b != null and not b.meshes.is_empty():
		return b.meshes
	var out: Array[ArrayMesh] = make.call()
	var nb := MeshBundle.new()
	nb.key = key
	nb.meshes = out
	DirAccess.make_dir_recursive_absolute(DIR)
	var err := ResourceSaver.save(nb, path, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_warning("Välimuistiin tallennus epäonnistui (%s): %d" % [path, err])
	return out
