extends Node3D
## Pihapingiksen liikkeet (pingis_game.gd, pingis_pelaaja.gd): kaksi tietokonetta pelaa ottelua. Mittaa mailan ja pallon
## etäisyyden joka osumassa, jalkojen luiston, nivelrajat (NIVEL_LOKI) ja kuvaa osumat.
## Ajo: tools/testit/aja.sh [--video] tscn tools/testit/pihapingis.tscn [--ruutuja=900] [--siemen=7] [--napit]
## --napit: pelaajaa ohjataan oikeilla näppäimillä (A/D, W, J, K) ihmisen viiveellä ja epätarkkuudella.
const Pingis := preload("res://scripts/pingis_game.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
var g: Node3D
var out := "user://pihapingis"
var ruutuja := 900
var virheet: Array[float] = []
var luisto := 0.0


func _ready() -> void:
	var siemen := 7
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ruutuja="):
			ruutuja = int(a.trim_prefix("--ruutuja="))
		elif a.begins_with("--siemen="):
			siemen = int(a.trim_prefix("--siemen="))
		elif not a.begins_with("--"):
			out = a
	seed(siemen)
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.76, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 0.9)
	env.ambient_light_energy = 0.6
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.shadow_enabled = true
	add_child(sun)
	g = Pingis.new()
	var napit := OS.get_cmdline_user_args().has("--napit")
	g.botti = not napit
	add_child(g)
	var osumia := 0
	var jalat := {}
	var ennen := {}  # nivel -> kaksi edellistä paikkaa (nykäykset)
	var nykays := {}
	for i in ruutuja:
		await get_tree().process_frame
		if napit:
			_ihminen()
		elif g._phase == "serve" and g._server == 0 and g._t > 0.7:
			g._serve(0)
		for k in 2:
			var p: RefCounted = g._pl[k].pel
			# Nykäys: paikan toinen erotus ruutujen välillä (cm). Nopea lyönti on n. 2–4 cm, yhden ruudun hyppy enemmän.
			for luu: String in ["hand_r", "hand_l", "Head", "pelvis", "foot_l", "foot_r"]:
				var nyt: Vector3 = p.ch.to_global(p.ch.bone_position(luu))
				var av := "%d %s" % [k, luu]
				if ennen.has(av) and (ennen[av] as Array).size() == 2:
					var d: float = (nyt - ennen[av][1] * 2.0 + ennen[av][0]).length()
					if d > float(nykays.get(av, [0.0])[0]):
						nykays[av] = [d, "%s, lyönti %s t %.3f/%.2f, tila %s" % [g._phase, p._l.get("laji", "-"), p._l.get("t", 0.0), p._l.get("aika", 0.0), p.tila]]
				ennen[av] = (ennen[av] as Array).slice(-1) + [nyt] if ennen.has(av) and i > 10 else [nyt]
			# Luisto: maassa olevan jalan nilkka ei saa liikkua.
			for lr: String in ["_l", "_r"]:
				var j: Dictionary = p._jalka[lr]
				var luu: Vector3 = p.ch.to_global(p.ch.bone_position("foot" + lr))
				var avain := "%d%s" % [k, lr]
				var maassa: bool = not j.askel and p.y <= 0.0 and p._hop < 0.0 and j.kanta < 0.2
				if maassa and jalat.has(avain) and i > 20:  # alussa hahmo vasta asettuu
					var li := Vector2(luu.x - jalat[avain].x, luu.z - jalat[avain].z).length()
					if li > 0.03 and li > luisto:
						print("LUISTO %s %.3f m: tila %s lyönti %s, jalka %s, nosto %.2f lasku %.2f" % [avain, li, g._phase, p._l.get("laji", "-"), p._juureen(j.p), p._nosto, p._a[0]])
					luisto = maxf(luisto, li)
				if maassa:
					jalat[avain] = luu
				else:
					jalat.erase(avain)
		if g._rally > osumia:
			osumia = g._rally
			var p2: RefCounted = g._pl[g._last].pel
			var plan: Dictionary = p2._l
			var lapa: Transform3D = p2.lapa_nyt()
			var n: Vector3 = plan.n
			# Sivuun lavan tasossa: kuva on enintään ruudun osuman jälkeen, jolloin lapa on jo jatkanut lyöntisuuntaan.
			var ero: Vector3 = lapa.origin - (plan.piste - n * (Pingis.Pelaaja.PALLO_R + 0.007))
			var e: float = (ero - n * ero.dot(n)).length()
			virheet.append(e)
			print("OSUMA %d %s %s h %.2f aika %.2f laatu %.2f: lapa pallosta %.3f m, kulma %.0f°, siirto %.2f" % [osumia, "pelaaja" if g._last == 0 else "santtu",
				plan.laji, plan.h, plan.aika, plan.laatu, e, rad_to_deg(acos(clampf(absf(lapa.basis.z.dot(n)), 0, 1))), (plan.x1 as Vector3).distance_to(plan.x0)])
			if e > 0.08 and not OS.has_feature("movie"):  # mistä ero tulee
				print("OSUMA ERO: juuri %s (suunniteltu %s), hyppy %.2f (suunniteltu %.2f), pomppu %.2f, lantio %.2f (suunniteltu %.2f), n %s" % [p2.juuri, plan.x1, p2.y,
					plan.hyppy, p2._hop_y, p2._lasku, plan.d1, n])
			if not OS.has_feature("movie") and DisplayServer.get_name() != "headless":
				await Ruutu.kuva(self, "%s/osuma_%02d_%s_%s.png" % [out, virheet.size(), "p" if g._last == 0 else "s", plan.laji])
		elif g._rally == 0:
			osumia = 0
		if g._phase == "done":
			break
	for av: String in nykays:
		print("PIHAPINGIS nykäys %s: %.1f cm (%s)" % [av, float(nykays[av][0]) * 100.0, nykays[av][1]])
		if float(nykays[av][0]) > 0.20 and not OS.has_feature("movie"):  # raja on 60 ruudulle sekunnissa
			print("TESTI VIKA nykäys %s: %.1f cm yhdessä ruudussa" % [av, float(nykays[av][0]) * 100.0])
	virheet.sort()
	print("PIHAPINGIS osumia %d, lapa pallosta mediaani %.3f suurin %.3f, luisto suurin %.3f m, erät %s" % [virheet.size(), virheet[virheet.size() / 2] if virheet.size() else -1.0,
		virheet[-1] if virheet.size() else -1.0, luisto, g._rounds])
	print("TESTI valmis")
	get_tree().quit()


# --- Ihmisen kaltainen pelaaja näppäimillä ---------------------------------------------------------

var _nahty := -1  # ralli, johon on reagoitu
var _viive := 0
var _virhe := 0.0
var _hetki := 0.3
var _hyppaa := false
var _pohjassa := {}


func _nappi(k: Key, alas: bool) -> void:
	if _pohjassa.get(k, false) == alas:
		return
	_pohjassa[k] = alas
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = alas
	Input.parse_input_event(ev)


func _ihminen() -> void:
	for k: Key in [KEY_J, KEY_K, KEY_W]:
		_nappi(k, false)
	var p: RefCounted = g._pl[0].pel
	if g._phase == "serve" and g._server == 0 and g._t > 0.7:
		_nappi(KEY_J, true)
	if g._phase != "rally" or g._last != 1:
		_nappi(KEY_A, g._phase == "rally" and p.juuri.x > -2.5)
		_nappi(KEY_D, false)
		return
	if _nahty != g._rally:  # Santtu löi: ihminen reagoi 0,2 s kuluttua ja arvioi paikan sinnepäin
		_nahty = g._rally
		_viive = 12
		_virhe = randfn(0.0, 0.18)
		_hetki = randf_range(0.20, 0.42)
		_hyppaa = randf() < 0.25
	_viive -= 1
	if _viive > 0 or p.lyomassa():
		return
	var h: float = 1.98 if _hyppaa else g.HIT_Y
	var x: float = g._land_x(h) - 0.45 + _virhe
	_nappi(KEY_D, x > p.juuri.x + 0.12)
	_nappi(KEY_A, x < p.juuri.x - 0.12)
	# Lyönti, kun pallo on lähellä: jäljellä oleva aika pelaajan kohdalle.
	var aika: float = (g._ball.x - (p.juuri.x + 0.45)) / maxf(0.5, -g._vel.x)
	if _hyppaa and aika < 0.34 and p.y <= 0.0:
		_nappi(KEY_W, true)
	if aika < _hetki:
		_nappi(KEY_K if _hyppaa else KEY_J, true)
