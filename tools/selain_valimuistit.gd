extends SceneTree
## Selainversion valmiit välimuistit (docs/kehitys.md, Selainversio): ajaa pelin, rakentaa Neittävän, mökin, Vaalan ja
## Kajaanin hahmoineen ja kopioi syntyneet user://cache- ja user://hahmot-tiedostot kansioon res://valmis_valimuisti
## (mesh_bundle.gd VALMIS), joka viedään selainversion mukana. Selain lukee ne, kun omaa välimuistia ei vielä ole.
##
## Aja tuoreella HOMEella (muuten mukaan tulee vanhoja tiedostoja) ja renderöinnin kanssa: --headless käyttää
## dummy-renderöijää, jolloin meshien taulukot ovat tyhjiä. CI (pages.yml): xvfb-run godot --rendering-driver opengl3.
##   HOME=$(mktemp -d) godot --path . --script tools/selain_valimuistit.gd -- --kokeilu
## --kokeilu = vain Paapeli (selaimen kokeiluversio, #526); ilman sitä myös Vaala ja Kajaani.
const Taustarakennus := preload("res://scripts/taustarakennus.gd")
const MeshBundle := preload("res://scripts/mesh_bundle.gd")
const Kokeilu := preload("res://scripts/kokeilu.gd")
const AIKARAJA_MS := 600000

var main: Node
var vaihe := 0
var t0 := 0


func _initialize() -> void:
	t0 = Time.get_ticks_msec()
	MeshBundle.leivonta = true
	# Tuore HOME = ei tallennusta: päävalikko odottaisi valintaa eikä rakentaisi maailmaa (V-229). Latausruutu rakentaa.
	load("res://scripts/main.gd").skip_menu = true
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main


func _process(_d: float) -> bool:
	if Time.get_ticks_msec() - t0 > AIKARAJA_MS:
		printerr("VALIMUISTI aikaraja")
		quit(1)
		return true
	match vaihe:
		0:
			if main.get("ladattu"):
				print("VALIMUISTI peli ladattu %d ms" % (Time.get_ticks_msec() - t0))
				vaihe = 1
		1:
			vaihe = 2
			if Kokeilu.paalla():
				return false  # selaimen kokeiluversio: vain Paapeli
			main._ensure_mopo_trip()
			if not main.mopo_trip._vaala_valmis:
				main.mopo_trip._rakenna_vaala_nyt()
			print("VALIMUISTI Vaala %d ms" % (Time.get_ticks_msec() - t0))
			main._ensure_kajaani()
			main.kajaani.ensure_built()
			print("VALIMUISTI Kajaani %d ms" % (Time.get_ticks_msec() - t0))
		2:
			if not main._farm_deferred and Taustarakennus.kaynnissa == 0:
				var ok := _kopioi()
				quit(0 if ok else 1)
				return true
	return false


## user://cache/*.res tiiviimmin pakattuna (mesh_bundle.gd pakkaa), user://hahmot/<tunniste>_<avaimen tiiviste>.res -> hahmot/<avaimen tiiviste>.res
## (character.gd _lue_valimuisti).
func _kopioi() -> bool:
	var kohde := ProjectSettings.globalize_path(MeshBundle.VALMIS)
	DirAccess.make_dir_recursive_absolute(kohde + "/hahmot")
	var n := 0
	var tavut := 0
	for f in DirAccess.get_files_at("user://cache"):
		if f.ends_with(".res"):
			var pakattu := kohde + "/" + f + MeshBundle.PAKATTU
			MeshBundle.pakkaa(ResourceLoader.load("user://cache/" + f, "", ResourceLoader.CACHE_MODE_IGNORE), pakattu)
			n += 1
			tavut += FileAccess.get_file_as_bytes(pakattu).size()
	# Avaimissa käytettyjen skriptien tiivisteet: vientipaketissa ei ole lähdekoodia (mesh_bundle.gd lahde_md5).
	var l := MeshBundle.new()
	l.by_key = MeshBundle.lahteet
	ResourceSaver.save(l, MeshBundle.LAHTEET)
	print("VALIMUISTI lähteet: ", ", ".join(MeshBundle.lahteet.keys()))
	var h := 0
	if DirAccess.dir_exists_absolute("user://hahmot"):
		for f in DirAccess.get_files_at("user://hahmot"):
			if f.ends_with(".res"):
				DirAccess.copy_absolute(ProjectSettings.globalize_path("user://hahmot/" + f),
					kohde + "/hahmot/" + f.get_slice("_", f.get_slice_count("_") - 1))
				h += 1
				tavut += FileAccess.get_file_as_bytes("user://hahmot/" + f).size()
	print("VALIMUISTI kopioitu %d nippua ja %d hahmoverkkoa (%.1f Mt) -> %s, %d ms" % [n, h, tavut / 1048576.0, kohde,
		Time.get_ticks_msec() - t0])
	return n > 0
