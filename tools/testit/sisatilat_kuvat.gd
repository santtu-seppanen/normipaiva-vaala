extends Node3D
## Pelin sisätilat (scripts/*_interior.gd) kuvina ilman muuta maailmaa, kaikki samoilla kameroilla ja samassa valossa, jotta niitä
## voi verrata toisiinsa ja kämppiin (kamppa_interior.gd), jotka ovat tason mitta (docs/sisatilat.md).
## Ajo: tools/testit/aja.sh tscn tools/testit/sisatilat_kuvat.tscn [--vain=siitari,asema] [--lahi]
## Kuvat <paikka>_<nimi>.png: yla (koko huone ylhäältä), peli_<n> (pelikamera, kävelijä kohdan vieressä), silma_v, silma_k ja
## silma_o (etuseinältä silmän korkeudelta vasemmalle, keskelle ja oikealle). --lahi: lisäksi lähikuva jokaisesta kohdasta.
## Rivi KULKU: kävelijän kapselilla täytetään lattia sisääntulopaikasta 15 cm:n ruuduin; jokaisen toimintopisteen (spots tai skriptin
## *_SPOT-vakiot, DOOR ja ENTRY) viereen (alle 1 m) pitää päästä. Rivi SISATILA: rakennuksen kesto, solmut, meshit ja valot. Viat: TESTI VIKA (kohtaan ei pääse kävellen, sisätila ei rakennu).

const B := preload("res://scripts/build.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const CAM_OFFSET := Vector3(0, 10, 5.5)  # player_walker.gd
## Paikka -> [skripti, puolikas (x, z), asetukset ennen puuhun lisäämistä]. Puolikas = kuvattavan alueen koko.
const PAIKAT := {
	"kiertotie": ["kamppa_interior", Vector2(3.0, 2.6), {"variant": "kiertotie"}],
	"gasthaus": ["kamppa_interior", Vector2(2.4, 2.4), {"variant": "gasthaus"}],
	"siitari": ["siitari_interior", Vector2(8.0, 5.5), {}],
	"apteekki": ["apteekki_interior", Vector2(6.0, 4.5), {}],
	"urheilutalo": ["urheilutalo_interior", Vector2(8.0, 6.0), {}],
	"asema": ["station_interior", Vector2(7.0, 4.5), {}],
	"kauppa": ["shop_interior", Vector2(12.0, 9.0), {"vaala": true}],
	"taneli": ["taneli_interior", Vector2(8.0, 5.0), {}],
	"kirjasto": ["kirjasto_interior", Vector2(10.0, 6.5), {}],
	"taidemuseo": ["taidemuseo_interior", Vector2(8.0, 5.0), {}],
	"valjus": ["hotelli_valjus_interior", Vector2(9.0, 5.5), {}],
	"linja": ["linja_autoasema_interior", Vector2(9.0, 5.5), {}],
	"kasarmi": ["kasarmi_interior", Vector2(6.0, 4.5), {}],
	"sisu": ["kino_sisu_interior", Vector2(9.0, 7.0), {}],
	"kalevala": ["kino_kalevala_interior", Vector2(8.0, 7.0), {}],
	"bandi": ["bandikamppa_interior", Vector2(4.5, 3.6), {}],
	"domino": ["kajaani_baari_interior", Vector2(7.5, 4.6), {"kind": "domino"}],
	"marilyn": ["kajaani_baari_interior", Vector2(7.5, 4.6), {"kind": "marilyn"}],
	"kymppi": ["kajaani_baari_interior", Vector2(7.5, 4.6), {"kind": "kympin_paikka"}],
	"titty": ["kajaani_baari_interior", Vector2(7.5, 4.6), {"kind": "titty_twister"}],
}

var _out := ""
var _cam: Camera3D
var _lahi := false


var _viat := 0
var clock_min := 640.0  # huoneiden kellot ja ikkunoiden taivas lukevat tämän kuten main.gd:stä


func _ready() -> void:
	var vain: PackedStringArray = []
	_out = "user://sisatilat"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.substr(7).split(",")
		elif a == "--lahi":
			_lahi = true
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	_env()
	_cam = Camera3D.new()
	_cam.top_level = true
	add_child(_cam)
	_aja.call_deferred(vain)


## Pelin päivävalo sisätilassa (main.gd: taivas, iltapäivän aurinko, SSAO).
func _env() -> void:
	var sky := Sky.new()
	sky.sky_material = B.shader_mat("res://shaders/sky.gdshader")
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.8
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 145, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)


func _snap(nimi: String, pos: Vector3, at: Vector3, fov := 60.0) -> void:
	_cam.fov = fov
	_cam.global_position = pos
	_cam.look_at(at, Vector3.UP)
	_cam.current = true
	for i in 2:
		await get_tree().process_frame
	await Ruutu.kuva(self, "%s/%s.png" % [_out, nimi])
	print("kuva ", nimi)


func _aja(vain: PackedStringArray) -> void:
	for id: String in PAIKAT:
		if not vain.is_empty() and not id in vain:
			continue
		await _paikka(id)
	print("SISATILAT %s: %d vikaa" % ["OK" if _viat == 0 else "VIKA", _viat])
	get_tree().quit(0 if _viat == 0 else 1)


## Toimintopisteet: id -> paikka.
func _kohdat(s: Node3D) -> Dictionary:
	var out := {}
	var sp: Variant = s.get("spots")
	if sp is Dictionary:
		for k: String in sp:
			var p: Variant = sp[k][0] if sp[k] is Array else sp[k]
			if p is Vector3:
				out[k] = p
	else:
		var vakiot: Dictionary = (s.get_script() as Script).get_script_constant_map()
		for k: String in vakiot:
			if vakiot[k] is Vector3 and (k.ends_with("_SPOT") or k in ["DOOR", "ENTRY", "QUEUE_FRONT"]):
				out[k] = vakiot[k]
	return out


## Pääseekö kävelijä jokaiselle toimintopisteelle? Täyttö sisääntulopaikasta törmäyskappaleiden välistä.
func _kulku(id: String, s: Node3D, h: Vector2) -> void:
	var w: CharacterBody3D = s.get("walker") as CharacterBody3D
	var kohdat := _kohdat(s)
	if w == null or kohdat.is_empty():
		print("KULKU %s: ei tarkistettu (ei kävelijää tai kohtia)" % id)
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	var muoto: CollisionShape3D = w.find_children("*", "CollisionShape3D", true, false)[0]
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = muoto.shape
	q.collision_mask = w.collision_mask
	q.exclude = [w.get_rid()]
	var tila := get_world_3d().direct_space_state
	const R := 0.15
	var vapaa := func(c: Vector2i) -> bool:
		if absf(c.x * R) > h.x + 0.5 or absf(c.y * R) > h.y + 0.5:
			return false
		q.transform = Transform3D(Basis.IDENTITY, s.to_global(Vector3(c.x * R, 0.06, c.y * R)) + muoto.position)
		return tila.intersect_shape(q, 1).is_empty()
	var alku := Vector2i(roundi(w.position.x / R), roundi(w.position.z / R))
	var nahty := {alku: true}
	var jono: Array[Vector2i] = [alku]
	while not jono.is_empty():
		var c: Vector2i = jono.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not nahty.has(c + d) and vapaa.call(c + d):
				nahty[c + d] = true
				jono.append(c + d)
	var puuttuu: Array[String] = []
	for k: String in kohdat:
		var p: Vector3 = kohdat[k]
		var paras := INF
		for c: Vector2i in nahty:
			paras = minf(paras, Vector2(c.x * R - p.x, c.y * R - p.z).length())
		if paras > 1.0:
			puuttuu.append("%s (%.1f m)" % [k, paras])
	print("KULKU %s: %d / %d kohtaa, lattiaa %.0f m2%s" % [id, kohdat.size() - puuttuu.size(), kohdat.size(), nahty.size() * R * R,
		"" if puuttuu.is_empty() else ", ei pääse: " + ", ".join(puuttuu)])
	if not puuttuu.is_empty():
		_viat += 1
		print("TESTI VIKA kulku %s" % id)


func _paikka(id: String) -> void:
	var e: Array = PAIKAT[id]
	var t0 := Time.get_ticks_msec()
	var s: Node3D = load("res://scripts/%s.gd" % e[0]).new()
	for k: String in e[2]:
		s.set(k, e[2][k])
	add_child(s)
	if s.has_method("set_kalusteet"):
		s.set_kalusteet({"sanky": true, "poyta": true, "jaakaappi": true, "nojatuoli": true})
	if s.has_method("ensure_built"):
		s.ensure_built()
	var rak := Time.get_ticks_msec() - t0
	if s.has_method("enter"):
		if id == "asema":
			s.enter("Vaala")
		else:
			s.enter()
	for i in 6:
		await get_tree().process_frame
	var valot := s.find_children("*", "Light3D", true, false).size()
	print("SISATILA %s: rakennus %d ms, kaikkiaan %d ms, solmuja %d, meshejä %d, valoja %d" % [id, rak, Time.get_ticks_msec() - t0,
		s.find_children("*", "", true, false).size(), s.find_children("*", "MeshInstance3D", true, false).size(), valot])
	var h: Vector2 = e[1]
	await _kulku(id, s, h)
	await _snap(id + "_yla", Vector3(0, maxf(h.x * 1.05, h.y * 1.7) + 2.5, h.y + 3.0), Vector3(0, 0.4, 0.2), 62.0)
	# Pelikamera: enintään kolme kohtaa mahdollisimman kaukana toisistaan.
	var kohdat: Array[Vector3] = []
	var sp: Variant = s.get("spots")
	if sp is Dictionary:
		for k: String in sp:
			var p: Vector3 = sp[k][0] if sp[k] is Array else (sp[k] if sp[k] is Vector3 else Vector3.ZERO)
			if absf(p.x) > h.x + 1.0 or absf(p.z) > h.y + 1.0:
				continue
			var lahella := false
			for q in kohdat:
				lahella = lahella or Vector2(q.x - p.x, q.z - p.z).length() < (1.2 if _lahi else h.x * 0.55)
			if not lahella:
				kohdat.append(p)
	if kohdat.is_empty():
		kohdat = [Vector3(-h.x * 0.5, 0, 0), Vector3(h.x * 0.5, 0, 0)]
	for i in kohdat.size():
		if i < 3:
			await _snap("%s_peli_%d" % [id, i], kohdat[i] + CAM_OFFSET, kohdat[i] + Vector3.UP * 0.8)
	var w: Variant = s.get("walker")
	if w is Node3D:
		w.visible = false
	for k: Array in [["silma_v", -0.75, -0.9], ["silma_k", 0.0, 0.0], ["silma_o", 0.75, 0.9]]:
		await _snap("%s_%s" % [id, k[0]], Vector3(k[1] * h.x * 0.35, 1.75, h.y - 0.35), Vector3(k[2] * h.x, 1.0, -h.y * 0.75), 68.0)
	if _lahi:
		for i in kohdat.size():
			var p := kohdat[i]
			await _snap("%s_lahi_%d" % [id, i], Vector3(p.x * 0.8, 1.7, minf(p.z + 2.6, h.y - 0.2)), Vector3(p.x, 0.9, p.z - 0.8), 55.0)
	s.queue_free()
	for i in 3:
		await get_tree().process_frame
