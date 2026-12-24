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


## Avaimella key tallennettu nippu omasta välimuistista tai (vientiversiossa) valmiista, tai null.
static func _lataa(name: String, key: String) -> MeshBundle:
	var kansiot := [DIR, VALMIS] if kayta_valmista() else [DIR]
	for d: String in kansiot:
		var path := "%s/%s.res" % [d, name]
		if ResourceLoader.exists(path):
			var b := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MeshBundle
			if b != null and b.key == key:
				return b
	return null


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
