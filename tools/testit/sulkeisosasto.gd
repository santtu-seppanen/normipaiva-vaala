extends Node3D
## Osaston liikkeet (scripts/sulkeis_osasto.gd) Sulkeisjärjestysoppaan kohtien 2.4, 2.10–2.12 ja 2.14–2.17 mukaan
## kahdeksalla sotilaalla, numeroina ja kuvina. Ajo:
##   AJO_KANSIO=<kansio> NIVEL_LOKI=1 tools/testit/aja.sh --kiintea tscn tools/testit/sulkeisosasto.tscn [--osa=o|p|k|j|l]
## Osat: o ojennus rivissä ja jonossa, p muodonmuutokset paikalla, k marssi ja kaarto, j tahtijuoksu ja muodonmuutos
## liikkeessä, l poistuminen ja järjestyminen. Tarkistaa (TESTI VIKA -rivit): nyrkki ja kämmen naapurissa, jokainen lopussa
## paikallaan muodossa (< 6 cm), ei törmäyksiä (keskipisteiden väli > 0,38 m), tukijalka ei luista (< 45 mm), osasto pysyy
## samassa suunnassa. Kuvat yläviistosta ja ylhäältä: <osa>_<vaihe>.png.

const Looks := preload("res://scripts/looks.gd")
const Sotilas := preload("res://scripts/sotilas.gd")
const Sulkeis := preload("res://scripts/sulkeis.gd")
const Osasto := preload("res://scripts/sulkeis_osasto.gd")

const N := 8
const PITUUDET := [1.88, 1.86, 1.84, 1.82, 1.80, 1.80, 1.77, 1.75]
const LUISTO_RAJA := 0.045
const POLVI_RAJA := 40.0
const TORMAYS := 0.38

var out := "user://sulkeisosasto"
var cam: Camera3D
var sul: Array = []
var os: RefCounted
var aika := 1.0
var kello := 0.0
var vikoja := 0
var lahin := INF
var lahin_t := ""
var luisto := 0.0
var luisto_t := ""
var polvi := 0.0  # tukijalan polven koukistus enintään (astetta): kyykyssä marssiva osasto näkyy tästä
var polvi_t := ""
var _tuki := {}
var _vaihe := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.82, 0.84, 0.86)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.9, 0.92)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var maa := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	maa.mesh = pm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.66, 0.6, 0.5)
	maa.material_override = mm
	add_child(maa)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	_run.call_deferred()


func _process(delta: float) -> void:
	if os == null or aika <= 0.0:
		return
	kello += delta
	os.paivita(delta)
	_mittaa()


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("OK " + t)
	else:
		_vika(t)


## Lähin pari ja tukijalkojen luisto joka ruudulla.
func _mittaa() -> void:
	for i in N:
		var c: Node3D = sul[i].ch
		for j in range(i + 1, N):
			var q: Vector3 = sul[j].ch.position
			var d := Vector2(c.position.x - q.x, c.position.z - q.z).length()
			if d < lahin:
				lahin = d
				lahin_t = "%d ja %d, %s" % [i, j, _vaihe]
		var tila := String(sul[i].tila)
		for lr: String in ["_l", "_r"]:
			var av := "%d%s" % [i, lr]
			var f := fposmod(float(sul[i].vaihe) - (0.0 if lr == "_l" else 0.5), 1.0)
			var raja := 0.48 if tila == "mars" else 0.16
			if (tila == "mars" or tila == "juoksu") and int(sul[i].vasen_n) >= 2 and f > 0.06 and f < raja:
				var w: Vector3 = c.transform * (c.bone_position("foot" + lr) as Vector3)
				if tila == "mars" and f < 0.45 and (sul[i]._yh as Dictionary).is_empty():  # juoksusta tultaessa ensimmäinen askel joustaa
					var pv: Vector3 = c.bone_position("calf" + lr)
					var ko := rad_to_deg((pv - (c.bone_position("thigh" + lr) as Vector3)).angle_to((c.bone_position("foot" + lr) as Vector3) - pv))
					if ko > polvi:
						polvi = ko
						polvi_t = "sotilas %d %s, %s, vaihe %.2f, askel %.2f, nousu %.0f mm" % [i, lr, _vaihe, f, sul[i]._ak, float(sul[i]._pros_y) * 1000.0]
				if _tuki.has(av) and String(_tuki[av][1]) == tila:
					var l := Vector2(w.x - _tuki[av][0].x, w.z - _tuki[av][0].z).length()
					if l > luisto:
						luisto = l
						luisto_t = "sotilas %d %s, %s, %s%s" % [i, lr, tila, _vaihe, _lukko(sul[i], lr, w, f)]
				else:
					_tuki[av] = [w, tila]
			else:
				_tuki.erase(av)


## Mistä luisto tulee: nilkan etäisyys lukituspisteestä (iso = jalka ei yllä tai nivelraja), askeleen osuus ja lukituksen paino.
func _lukko(su: RefCounted, lr: String, w: Vector3, f: float) -> String:
	var jp: Dictionary = su._pros[lr]
	if jp.is_empty():
		return ", ei lukossa"
	var lw: Vector3 = jp.w
	return ", lukosta %.0f mm, askel %.2f, paino %.2f, vaihe %.2f, jalka vartaloon %.0f°" % [Vector2(w.x - lw.x, w.z - lw.z).length() * 1000.0,
		su._ak, float(su._pros_w) * float(jp.n), f, rad_to_deg(wrapf(float(jp.yaw) - su.ch.rotation.y, -PI, PI))]


func _odota(sek: float) -> void:
	var t := kello + sek
	while kello < t:
		await get_tree().process_frame


func _kunnes(ehto: Callable, enint := 25.0) -> bool:
	var t := kello + enint
	while not ehto.call() and kello < t:
		await get_tree().process_frame
	return ehto.call()


func _kuva(tunnus: String, etaisyys := 6.5, yla := false) -> void:
	aika = 0.0
	var nop: Array = []
	for s: RefCounted in sul:
		nop.append(s.ch.anim.speed_scale)
		s.ch.anim.speed_scale = 0.0
	var c: Vector3 = os.keskipaikka() + Vector3(0, 0.9, 0)
	var y: float = sul[0].ch.rotation.y
	var b := Basis(Vector3.UP, y)
	cam.fov = 40.0
	cam.look_at_from_position(c + b * Vector3(-0.45, 0.62, -1.0).normalized() * etaisyys, c)
	await _talleta(tunnus)
	if yla:
		cam.look_at_from_position(c + Vector3(0, etaisyys * 1.15, 0.01), c, -b.z)
		await _talleta(tunnus + "_yla")
	for i in N:
		sul[i].ch.anim.speed_scale = nop[i]
	aika = 1.0


func _talleta(tunnus: String) -> void:
	await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(out.path_join(tunnus + ".png"))


func _aloita(muoto: String, vaihe: String) -> void:
	_vaihe = vaihe
	_tuki.clear()
	for s: RefCounted in sul:
		s.katse_eteen()
		s.asento(true)
	os.aseta(muoto, Vector3.ZERO, 0.0)
	await _odota(0.5)


## Jokaisen poikkeama omasta paikastaan muodossa ja suunnasta.
func _paikoillaan(tunnus: String, raja := 0.06) -> void:
	os.paivita_kehys()
	var pahin := 0.0
	var kuka := 0
	var kulma := 0.0
	for i in range(1, N):
		var p: Vector3 = os.kehys * (os.paikka(i) as Vector3)
		var q: Vector3 = sul[i].ch.position
		var d := Vector2(p.x - q.x, p.z - q.z).length()
		if d > pahin:
			pahin = d
			kuka = i
		kulma = maxf(kulma, absf(wrapf(sul[i].ch.rotation.y - sul[0].ch.rotation.y, -PI, PI)))
	_ok(pahin < raja, "%s: muoto %s, suurin poikkeama %.0f mm (sotilas %d)" % [tunnus, os.muoto, pahin * 1000.0, kuka])
	_ok(kulma < 0.02, "%s: sama suunta (%.1f°)" % [tunnus, rad_to_deg(kulma)])


func _run() -> void:
	var osa := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = a.substr(6)
	for i in N:
		var c := Looks.make(self, Sotilas.look({"skin": Color(1.0, 0.86, 0.76), "hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.27, 0.18), "height": PITUUDET[i],
			"belly": float((i * 3) % 4) * 0.2}))
		Sotilas.dress(c, false, false)
		var s := Sulkeis.new(c)
		s.lakki = Sotilas.cap(c)
		sul.append(s)
	os = Osasto.new(sul, {"askel": 0.66})
	os.aseta("rivi", Vector3.ZERO, 0.0)
	await get_tree().process_frame
	for s: RefCounted in sul:
		s.asento(true)
	for o: Array in [["o", _ojennukset], ["p", _paikalla], ["k", _kaarrot], ["j", _juoksu], ["l", _poistuminen]]:
		if osa == "" or String(o[0]) in osa:
			lahin = INF
			luisto = 0.0
			await (o[1] as Callable).call()
			if lahin < INF:
				_raportoi(String(o[0]))
	print("SULKEISOSASTO valmis, vikoja ", vikoja)
	get_tree().quit()


## Lähin väli ja luisto edellisestä raportista tähän.
func _raportoi(tunnus: String) -> void:
	_ok(lahin > TORMAYS, "%s: lähin väli %.2f m (%s)" % [tunnus, lahin, lahin_t])
	_ok(luisto < LUISTO_RAJA, "%s: tukijalan luisto enintään %.0f mm (%s)" % [tunnus, luisto * 1000.0, luisto_t])
	if polvi > 0.0:
		_ok(polvi < POLVI_RAJA, "%s: tukijalan polvi koukussa enintään %.0f° (%s)" % [tunnus, polvi, polvi_t])
	lahin = INF
	luisto = 0.0
	luisto_t = ""
	polvi = 0.0


func _kasi_naapurissa(tunnus: String) -> void:
	for i in N:
		var o: Array = os.osuus(i)
		if int(o[2]) < 0:
			continue
		var c: Node3D = sul[i].ch
		var nb: Node3D = sul[int(o[2])].ch
		var h: Vector3 = c.transform * (c.bone_position("hand_l" if String(o[0]) == "nyrkki" else "middle_03_l") as Vector3)
		var olka: Vector3 = nb.transform * (nb.bone_position("upperarm_r" if String(o[0]) == "nyrkki" else "upperarm_l") as Vector3)
		var d := h.distance_to(olka)
		_ok(d < 0.24, "%s: sotilaan %d %s naapurin %d hartialla (%.0f mm olkanivelestä)" % [tunnus, i, o[0], int(o[2]), d * 1000.0])


func _ojennukset() -> void:
	for m: String in ["rivi", "paririvi", "jono", "parijono"]:
		await _aloita(m, "ojennus " + m)
		os.ojennus()
		await _odota(0.9)
		await _kuva("o_%s" % m, 7.5 if m in ["rivi", "jono"] else 5.0, m == "paririvi")
		_kasi_naapurissa("ojennus " + m)
		os.katse_eteen()
		await _odota(0.6)
		_paikoillaan("ojennus " + m)


func _paikalla() -> void:
	await _aloita("rivi", "rivi - paririvi")
	for x: Array in [["paririvi", 1.4], ["rivi", 1.4]]:
		_vaihe = "muodoksi " + String(x[0])
		os.muutos(x[0])
		await _odota(float(x[1]))
		await _kuva("p_%s_kesken" % x[0], 7.5)
		_ok(await _kunnes(func() -> bool: return os.levossa()), "muodonmuutos %s valmis" % x[0])
		await _kuva("p_%s_valmis" % x[0], 6.5)
		_paikoillaan("muodonmuutos " + String(x[0]))
		_raportoi("muodonmuutos " + String(x[0]))
	await _aloita("jono", "jono - parijono")
	for x: Array in [["parijono", 1.6], ["jono", 2.2]]:
		_vaihe = "muodoksi " + String(x[0])
		os.muutos(x[0])
		await _odota(float(x[1]))
		await _kuva("p_%s_kesken" % x[0], 7.5)
		_ok(await _kunnes(func() -> bool: return os.levossa()), "muodonmuutos %s valmis" % x[0])
		await _kuva("p_%s_valmis" % x[0], 6.5)
		_paikoillaan("muodonmuutos " + String(x[0]))
		_raportoi("muodonmuutos " + String(x[0]))
	_vaihe = "siirtyminen neljä askelta"
	var p0: Vector3 = sul[0].ch.position
	os.siirry_askelia(4)
	await _kunnes(func() -> bool: return os.levossa())
	print("SIIRTYMINEN neljä askelta: %.2f m" % p0.distance_to(sul[0].ch.position))
	_paikoillaan("siirtyminen")


func _kaarrot() -> void:
	for x: Array in [["jono", 1.0], ["parijono", 1.0], ["parijono", -1.0]]:
		var tunnus := "%s_%s" % [x[0], "vas" if float(x[1]) > 0.0 else "oik"]
		await _aloita(x[0], "kaarto " + tunnus)
		os.mars()
		await _kunnes(func() -> bool: return int(sul[0].vasen_n) >= 2)
		os.kaarto(float(x[1]))
		await _kunnes(func() -> bool: return os._rata.size() > 1)
		await _odota(0.9)
		await _kuva("k_%s_0" % tunnus, 6.5, true)
		await _odota(1.1)
		await _kuva("k_%s_1" % tunnus, 6.5, true)
		_ok(await _kunnes(func() -> bool: return os.puolin_askelin()), "%s: kaarron jälkeen puolin askelin" % tunnus)
		await _odota(0.7)
		os.eteenpain()
		_ok(await _kunnes(func() -> bool: return os.suorassa() and not os.puolin_askelin()), "%s: koko osasto suoralla täysin askelin" % tunnus)
		await _odota(1.2)
		await _kuva("k_%s_2" % tunnus, 6.5)
		os.seis()
		await _kunnes(func() -> bool: return os.levossa())
		_ok(absf(wrapf(sul[0].ch.rotation.y - float(x[1]) * PI * 0.5, -PI, PI)) < 0.02, "%s: suunta kääntyi 90° (%.1f°)" % [tunnus, rad_to_deg(sul[0].ch.rotation.y)])
		_paikoillaan("kaarto " + tunnus)
		_raportoi("kaarto " + tunnus)


func _juoksu() -> void:
	await _aloita("parijono", "tahtijuoksu")
	os.juoksuun()
	await _odota(1.6)
	await _kuva("j_juoksu", 5.5)
	os.kayntiin()
	_ok(await _kunnes(func() -> bool: return sul[N - 1].tila == "mars"), "juoksusta käyntiin")
	await _odota(1.2)
	await _kuva("j_kaynti", 5.5)
	_raportoi("juoksu ja käyntiin")
	_vaihe = "jonoon liikkeessä"
	os.muutos_liikkeessa("jono")
	await _odota(2.2)
	await _kuva("j_jonoon_kesken", 7.0, true)
	_ok(await _kunnes(func() -> bool: return not os.vaihtuu()), "liikkeessä jonoon")
	await _odota(1.0)
	await _kuva("j_jono", 7.5, true)
	_vaihe = "parijonoon liikkeessä"
	os.muutos_liikkeessa("parijono")
	await _odota(2.2)
	await _kuva("j_parijonoon_kesken", 7.0, true)
	_ok(await _kunnes(func() -> bool: return not os.vaihtuu()), "liikkeessä parijonoon")
	await _odota(1.2)
	os.seis()
	await _kunnes(func() -> bool: return os.levossa())
	await _kuva("j_parijono", 5.5, true)
	_paikoillaan("muodonmuutos liikkeessä")


func _poistuminen() -> void:
	await _aloita("rivi", "poistuminen")
	var p0: Vector3 = sul[0].ch.position
	os.poistu(10)
	await _odota(1.6)
	await _kuva("l_poistuu", 9.0)
	_ok(await _kunnes(func() -> bool: return os.levossa()), "poistuttu lepoon")
	await _kuva("l_poistunut", 9.0)
	for i in N:
		_ok(sul[i].tila == "lepo", "sotilas %d levossa, %.1f m päässä" % [i, absf(sul[i].ch.position.z - p0.z)])
	_vaihe = "järjestyminen"
	os.jarjesty("rivi", Vector3(0.5, 0, 0), 0.0)
	await _odota(3.0)
	await _kuva("l_jarjestyy", 9.0)
	_ok(await _kunnes(func() -> bool: return os.levossa()), "järjestynyt")
	await _kuva("l_jarjestynyt", 7.5)
	_paikoillaan("järjestyminen")
