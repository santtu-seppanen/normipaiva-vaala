extends "res://scripts/kota_minigame.gd"
## Tynnyrisaunan korjaus Keskimmäisen laavulla (#165, luku 3): kodan minipelien FPS-pohja (kota_minigame.gd) saunan
## kehyksessä (isäntä tynnyri_laavu.gd: +X = kasan ja laavun puoli, +Z = ovi ja järvi). Santtu istuu kannolla eikä neuvo
## ilman kysymystä; jokainen kysymys (hyppynäppäin) laskee lopputähtiä (TynnyriSauna.tahdet_kysymyksista).
## Vaiheet (maailman rikkinäisen saunan osat haetaan nimellä, mokki.gd _build_barrel):
##   "irti"    – lahot palat ("Laho_k_i") irti sorkkaraudalla: kolme vääntöä. Ehjän laudan vääntö on virhe.
##   "laudat"  – jokaiseen kuuteen reikään (TynnyriSauna.PAIKAT) kaksi lautaa kasasta ja kumpaankin kaksi naulaa:
##               kantaan osuva isku uppoaa (keskelle yhdellä, reunaan kahdella iskulla), ohi lyönti on virhe.
##   "vanteet" – uusi vanne kasasta paikalleen ja kiristys pultista: liika kiristys katkaisee pultin, lukitus vihreällä.
##   "terva"   – kylki (TynnyriSauna.KYLKI) tervataan pitämällä nappia pohjassa; yhteen kohtaan jäänyt pensseli valuttaa.
##   "kiuas"   – oven päädyssä: piippu suoraan, ovi auki, puut pesään ja tuli.
## F pohjassa keskeyttää: maailman sauna palautuu rikkinäiseksi ja korjaus alkaa alusta. Lopussa valmis = true ja peli
## sulkeutuu itse (main.gd _tynnyri_korjaus kirjaa tähdet ja lipun tynnyrisauna_korjattu).

const TS := preload("res://scripts/tynnyrisauna.gd")
const Tupru := preload("res://scripts/tupru.gd")
const SawGame := preload("res://scripts/saw_game.gd")

const R := 1.05  # mokki.gd BARREL_R
const CY := 1.55  # mokki.gd BARREL_CY
const OVI_Z := 1.66  # oven ulkopinta: mokki.gd DOOR_WALL_Z + 0,06
const KIUAS_Z := 1.0  # mokki.gd RIKKI_KIUAS_Z: kylmä kiuas oven takana
const STEP := TAU / 28.0
const VAIHEET := ["irti", "laudat", "vanteet", "terva", "kiuas"]
const VAIHE_NIMI := {"irti": "Lahot palat irti", "laudat": "Uudet laudat", "vanteet": "Vanteet", "terva": "Tervaus",
	"kiuas": "Piippu, ovi ja kiuas"}
const EYE_SIDE := Vector3(2.85, 0, -0.35)  # y = maa + EYE_UP
const EYE_DOOR := Vector3(1.0, 0, 3.7)
const EYE_UP := 1.62
const EYE_KYYKKY := 1.0  # tervatessa kyykyssä
const KASA := Vector3(2.6, 0, 0.9)  # mokki.gd tarvikekasa saunan kehyksessä
const KASA_VANTEET := Vector3(-0.6, 0, 0.3)  # tynnyrisauna.gd tarvikkeet: vanteiden keskipiste kasassa
const LIFT := 0.047  # uuden laudan keskiviiva vanhan pinnan (R + 0,025) päällä
const NAULA_Z := 0.2
const NAULA_OSUMA := 0.045
const NAULA_KESKI := 0.02
const KIREYS_OK := Vector2(0.72, 0.95)
const TERVA_SOLU := 0.4
const TERVA_VALMIS := 0.92

var sauna: Node3D  # maailman tynnyrisauna (vaala.gd barrel_body)
var vaihe := "irti"
var kysymykset := 0
var virheet := 0
var valmis := false
var tahdet := 0
var testi := false  # testikohtaus: ei puuskia; pensseli_pohjassa korvaa napin
var pensseli_pohjassa := false

var _rikki: Node3D
var _kasa: Node3D
var _laho: Array = []  # [{"node", "k", "z", "vaannot", "xf0"}]
var _paikat: Array = []  # [{"k", "z", "laudat": [Node3D], "naulat": [{"node", "lyonnit", "pos"}]}]
var _vanteet: Array = []  # [{"node", "z", "kireys", "lukossa"}]
var _vanne_i := 0  # nostettava / kiristettävä vanne
var _vanne_paalla := false
var _solut := {}  # Vector2i(kylki_i, z_i) -> {"node", "mat", "peitto", "valui"}
var _pensseli_solu := Vector2i(-1, -1)
var _pensseli_aika := 0.0
var _kiuas_vaihe := 0  # 0 piippu, 1 ovi, 2 puut, 3 tuli, 4 valmis
var _restore: Array = []  # [node, transform, visible]
var _tweens: Array[Tween] = []  # _tween(): pysäytetään keskeytyksessä
var _splinters: CPUParticles3D
var _drops: CPUParticles3D
var _fire: Node3D
var _meter: ProgressBar
var _aim_label: Label
var _santtu_cd := 0.0
var _virhe_cd := 0.0
var _loppu_t := -1.0
var pidata := false  # testikoukku: loppu odottaa kuvia (hitaalla koneella 5 s ehtii kulua ennen kuvia)
var _eye_from := Vector3.ZERO
var _eye_to := Vector3.ZERO
var _eye_t := -1.0


func _init() -> void:
	mouse_aims = true
	yaw_limit = 1.35
	pitch_min = -1.2
	pitch_max = 0.6
	lines = {}
	watcher_spots = {}
	help_text = "%s toiminto (pidä pohjassa tervatessa)   %s lukitse vanne   %s kysy Santulta   %s lopeta" % [
		Settings.cap("interact", "Hiiri vasen"), Settings.cap("bell", "Hiiri oikea"), Settings.cap("jump"),
		Lopetus.cap()]


func _start() -> void:
	_rikki = sauna.get_node_or_null("TynnyriRikki")
	_kasa = sauna.get_node_or_null("TynnyriTarvikkeet")
	if _rikki != null:
		_rikki.visible = true
	var ehja := sauna.get_node_or_null("TynnyriEhja")
	if ehja != null:
		_remember(ehja)
		ehja.visible = false
	if _kasa != null:
		_remember(_kasa)
		_kasa.visible = true
		for g in ["Terva", "Laudat", "Vanteet"]:
			var n := _kasa.get_node_or_null(g)
			if n != null:
				for c in n.get_children():
					_remember(c)
	eye = _ground_eye(EYE_SIDE)
	yaw_center = _aim_to(Vector3(R, CY - 0.3, -0.2)).x
	_yaw = yaw_center
	_pitch = _aim_to(Vector3(R, CY - 0.3, -0.2)).y
	_collect_laho()
	_build_paikat()
	_build_solut()
	_build_particles()
	_build_meter()
	_aim_label = _label(18, 0.5, 18, 44)
	_aim_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	if testi:
		_gust_next = 1.0e9
	_omat = OmaKadet.new(self)
	_santtu_line(TS.KORJAUS_ALKU, 5.0)
	_update_task()


## Tween, jonka keskeytys pysäyttää (_cleanup): muuten kesken jäänyt putoaminen siirtää palautetun palan takaisin maahan.
func _tween() -> Tween:
	var tw := create_tween()
	_tweens.append(tw)
	return tw


func _remember(n: Node3D) -> void:
	_restore.append([n, n.transform, n.visible])


func _ground_eye(p: Vector3, up := EYE_UP) -> Vector3:
	return Vector3(p.x, ground_y(Vector2(p.x, p.z)) + up, p.z)


# --- Rakennus ---------------------------------------------------------------------------

## Lahot palat maailman rikkinäisestä saunasta (nimet mokki.gd:ssä: Laho_k_i, i = TS.lauta_palat(k):n indeksi).
func _collect_laho() -> void:
	for pk: Array in TS.PAIKAT:
		if pk[2] != "laho":
			continue
		var k: int = pk[0]
		var palat := TS.lauta_palat(k)
		for i in palat.size():
			if palat[i][2] == "laho" and absf((palat[i][0] + palat[i][1]) / 2.0 - float(pk[1])) < 0.01:
				var n: Node3D = _rikki.get_node_or_null("Laho_%d_%d" % [k, i]) if _rikki != null else null
				if n != null:
					_remember(n)
					n.visible = true
				_laho.append({"node": n, "k": k, "z": float(pk[1]), "vaannot": 0})


## Kuusi paikkaa: kaksi lautaa (piilossa, kunnes nostetaan kasasta) ja kummassakin kaksi naulaa.
func _build_paikat() -> void:
	for pk: Array in TS.PAIKAT:
		var p := {"k": int(pk[0]), "z": float(pk[1]), "laudat": [], "naulat": []}
		for j in 2:
			var b := Node3D.new()
			b.transform = _board_xf(p.k, p.z, -0.06 + 0.12 * j)
			add_child(b)
			SawGame.lauta_mesh(b, TS.PAIKKA_L)
			b.visible = false
			p.laudat.append(b)
			for sz: float in [-1.0, 1.0]:
				var nl := Node3D.new()
				b.add_child(nl)
				B.mesh(nl, B.cyl(0.004, 0.004, 0.06, 6), Vector3(0, -0.03, 0), Color(0.55, 0.55, 0.57))
				B.mesh(nl, B.cyl(0.011, 0.011, 0.004, 10), Vector3(0, 0.002, 0), Color(0.7, 0.7, 0.72))
				nl.position = Vector3(0, SawGame.LAUTA_T / 2.0 + 0.03, sz * NAULA_Z)
				p.naulat.append({"node": nl, "lyonnit": 0, "lauta": j})
		_paikat.append(p)


## Uuden laudan kehys: lauta k:n kohdalla, keskikohta z, sivusiirto x (kyljen suuntaan). Paikallinen +Y ulos.
func _board_xf(k: int, z: float, x: float) -> Transform3D:
	var a := k * STEP
	var b := Basis(Vector3.BACK, a - PI / 2.0)
	var out := Vector3(cos(a), sin(a), 0)
	return Transform3D(b, Vector3(0, CY, z) + out * (R + LIFT) + b.x * x)


## Tervauksen solut kyljen päällä: ohut levy jokaisen laudan ja 0,4 m:n pätkän kohdalla, näkyy vasta siveltäessä.
func _build_solut() -> void:
	for ki in TS.KYLKI.size():
		var k: int = TS.KYLKI[ki]
		var a := k * STEP
		for zi in int(3.2 / TERVA_SOLU):
			var z := -1.6 + (zi + 0.5) * TERVA_SOLU
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.16, 0.09, 0.04, 0.0)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.35
			m.metallic_specular = 0.7
			var mi := MeshInstance3D.new()
			mi.mesh = B.boxm(Vector3(0.24, 0.004, TERVA_SOLU - 0.004))
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.transform = Transform3D(Basis(Vector3.BACK, a - PI / 2.0), Vector3(cos(a) * (R + 0.074), CY + sin(a) * (R + 0.074), z))
			mi.visible = false
			add_child(mi)
			_solut[Vector2i(ki, zi)] = {"node": mi, "mat": m, "peitto": 0.0, "valui": false}


func _build_particles() -> void:
	_splinters = _particles(Color(0.36, 0.3, 0.2), Vector2(0.03, 0.012), 24, 0.9)
	_drops = _particles(Color(0.1, 0.06, 0.03), Vector2(0.012, 0.02), 30, 1.2)
	_drops.initial_velocity_max = 0.6


func _particles(col: Color, size: Vector2, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.9
	p.direction = Vector3(1, 0.4, 0)
	p.spread = 50.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0, -6.0, 0)
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.mesh = q
	add_child(p)
	return p


func _burst(p: CPUParticles3D, at: Vector3, dir: Vector3) -> void:
	p.position = at
	p.direction = dir
	p.restart()
	p.emitting = true


## Vanteen kireysmittari: vihreä alue = lukitus pitää, punainen pää = pultti katkeaa.
func _build_meter() -> void:
	_meter = ProgressBar.new()
	_meter.max_value = 100.0
	_meter.show_percentage = false
	_meter.anchor_left = 0.5
	_meter.anchor_right = 0.5
	_meter.anchor_top = 1.0
	_meter.anchor_bottom = 1.0
	_meter.offset_left = -160
	_meter.offset_right = 160
	_meter.offset_top = -228
	_meter.offset_bottom = -208
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.75, 0.75, 0.78)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	_meter.add_theme_stylebox_override("fill", fill)
	_meter.add_theme_stylebox_override("background", bg)
	_layer.add_child(_meter)
	for spec in [[KIREYS_OK.x, KIREYS_OK.y - KIREYS_OK.x, Color(0.2, 0.8, 0.25, 0.55)], [0.97, 0.03, Color(0.85, 0.15, 0.1, 0.7)]]:
		var r := ColorRect.new()
		r.position = Vector2(320.0 * spec[0], 0)
		r.size = Vector2(320.0 * spec[1], 20)
		r.color = spec[2]
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_meter.add_child(r)
	var cap := Label.new()
	cap.text = "Kireys"
	cap.add_theme_font_size_override("font_size", 16)
	cap.add_theme_color_override("font_outline_color", Color.BLACK)
	cap.add_theme_constant_override("outline_size", 6)
	cap.position = Vector2(-70, -1)
	_meter.add_child(cap)
	_meter.visible = false


# --- Tähtäys ------------------------------------------------------------------------------

## Tähtäimen osuma tynnyrin kuoreen (säde R, akseli Z): {"p", "k", "z"} tai tyhjä.
func _hit_barrel() -> Dictionary:
	var o := _cam.transform.origin
	var d := -_cam.transform.basis.z
	var ox := o.x
	var oy := o.y - CY
	var a := d.x * d.x + d.y * d.y
	if a < 1.0e-6:
		return {}
	var b := 2.0 * (ox * d.x + oy * d.y)
	var c := ox * ox + oy * oy - (R + 0.03) * (R + 0.03)
	var disc := b * b - 4.0 * a * c
	if disc < 0.0:
		return {}
	var t := (-b - sqrt(disc)) / (2.0 * a)
	if t < 0.0 or t > 6.0:
		return {}
	var p := o + d * t
	if absf(p.z) > 1.6:
		return {}
	var ang := fposmod(atan2(p.y - CY, p.x), TAU)
	return {"p": p, "k": int(round(ang / STEP)) % 28, "z": p.z}


## Onko piste tähtäimen säteen lähellä (kohtisuora etäisyys < r) ja edessä.
func _aim_near(p: Vector3, r: float) -> bool:
	var o := _cam.transform.origin
	var d := -_cam.transform.basis.z
	var t := (p - o).dot(d)
	return t > 0.0 and t < 8.0 and (o + d * t).distance_to(p) < r


## Kohdistaa katseen pisteeseen (testikohtaus ja vaiheen alku).
func aim(p: Vector3) -> void:
	var a := _aim_to(p)
	_yaw = a.x
	_pitch = clampf(a.y, pitch_min, pitch_max)
	_update_camera(0.0)


## Testissä ei käsien huojuntaa eikä tärähdyksiä: aim() osuu tarkalleen (pelissä huojunta on osa tähtäystä).
func _update_camera(delta: float) -> void:
	if not testi:
		super(delta)
		return
	_cam.transform = Transform3D(Basis(Vector3.UP, PI + _yaw) * Basis(Vector3.RIGHT, _pitch), eye)
	_cam.fov = Settings.get_v("fov") * 0.95


func _paikka_at(k: int, z: float) -> int:
	for i in _paikat.size():
		if _paikat[i].k == k and absf(z - _paikat[i].z) < TS.PAIKKA_L / 2.0 + 0.03:
			return i
	return -1


# --- Kulku -------------------------------------------------------------------------------

func _update_task() -> void:
	var n := VAIHEET.find(vaihe) + 1
	match vaihe:
		"irti":
			var left := _laho.filter(func(l: Dictionary) -> bool: return l.vaannot < 3).size()
			_task.text = "Väännä lahot palat irti (jäljellä %d)" % left
		"laudat":
			var laudat := 0
			var naulat := 0
			for p: Dictionary in _paikat:
				laudat += p.laudat.filter(func(b: Node3D) -> bool: return b.visible).size()
				naulat += p.naulat.filter(func(nl: Dictionary) -> bool: return nl.lyonnit >= 2).size()
			_task.text = "Laudat reikien päälle ja naulaa (laudat %d / 12, naulat %d / 24)" % [laudat, naulat]
		"vanteet":
			if not _vanne_paalla:
				_task.text = "Nosta vanne kasasta paikalleen (%d / 2)" % (_vanne_i + 1)
			else:
				_task.text = "Kiristä vanteen pultti ja lukitse (%d / 2)" % (_vanne_i + 1)
		"terva":
			_task.text = "Tervaa kylki (%d %%)" % int(round(_terva_peitto() * 100.0))
		"kiuas":
			_task.text = ["Oikaise ruosteinen piippu", "Avaa ovi", "Puut kiukaan pesään", "Sytytä tuli", ""][_kiuas_vaihe]
		"loppu":
			_task.text = "Tynnyrisauna korjattu!  %s" % "★".repeat(tahdet) + "☆".repeat(3 - tahdet)
	if vaihe != "loppu":
		_count.text = "Vaihe %d / 5: %s   ·   kysymyksiä %d   ·   virheitä %d" % [n, VAIHE_NIMI[vaihe], kysymykset, virheet]
	else:
		_count.text = "Kysymyksiä %d, virheitä %d" % [kysymykset, virheet]
	_meter.visible = vaihe == "vanteet" and _vanne_paalla


func _action() -> void:
	if _done:
		return
	if vaihe == "loppu":
		if _loppu_t > 0.8 and not pidata:
			_quit()
		return
	if _eye_t >= 0.0:
		return
	_omat.heilauta()
	match vaihe:
		"irti":
			_irti()
		"laudat":
			_laudat()
		"vanteet":
			_vanne_toiminto()
		"kiuas":
			_kiuas()
	_update_task()


## Oikea nappi / Q: vanteen lukitus.
func _alt_action() -> void:
	if vaihe != "vanteet" or not _vanne_paalla or _done:
		return
	var v: Dictionary = _vanteet[_vanne_i]
	if v.kireys >= KIREYS_OK.x and v.kireys <= KIREYS_OK.y:
		v.lukossa = true
		Sfx.play("bike_clunk", -4.0, 0.7)
		_santtu("vanne")
		_vanne_paalla = false
		_vanne_i += 1
		if _vanne_i >= 2:
			_seuraava("terva")
	else:
		_virhe("loysa")
	_update_task()


func _irti() -> void:
	var h := _hit_barrel()
	if h.is_empty():
		return
	for l: Dictionary in _laho:
		if l.vaannot >= 3 or l.k != h.k or absf(h.z - l.z) > TS.PAIKKA_L / 2.0 + 0.03:
			continue
		l.vaannot += 1
		Sfx.play("puu", -6.0, randf_range(0.9, 1.05))
		_shake = 0.35
		var out := Vector3(cos(l.k * STEP), sin(l.k * STEP), 0)
		_burst(_splinters, h.p, out + Vector3(0, 0.5, 0))
		var n: Node3D = l.node
		if n != null:
			n.position += out * 0.012
			n.rotation.x += 0.05 * (1.0 if l.vaannot % 2 == 0 else -1.0)
			if l.vaannot >= 3:
				_putoaa(n, out)
		if l.vaannot >= 3:
			_santtu("irti")
			if _laho.all(func(x: Dictionary) -> bool: return x.vaannot >= 3):
				_seuraava("laudat")
		return
	if h.k in TS.KYLKI and _paikka_at(h.k, h.z) < 0:
		_virhe("ehja")


## Irronnut pala putoaa maahan kyljen viereen ja jää siihen.
func _putoaa(n: Node3D, out: Vector3) -> void:
	var g := n.position + out * 0.7
	g.y = ground_y(Vector2(g.x, g.z)) + 0.03
	var tw := _tween()
	tw.tween_property(n, "position", g, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(n, "rotation", Vector3(0.0, randf_range(-0.6, 0.6), PI / 2.0 + randf_range(-0.1, 0.1)), 0.45)
	tw.tween_callback(func() -> void: Sfx.play("body_fall", -14.0, 1.6))


func _laudat() -> void:
	# Ensin naulat (tarkka osuma kantaan), sitten laudan nosto reikään.
	for p: Dictionary in _paikat:
		for nl: Dictionary in p.naulat:
			var b: Node3D = p.laudat[nl.lauta]
			if not b.visible or nl.lyonnit >= 2:
				continue
			var pos: Vector3 = (nl.node as Node3D).global_position
			pos = to_local(pos)
			if _aim_near(pos, NAULA_OSUMA):
				nl.lyonnit += 2 if _aim_near(pos, NAULA_KESKI) else 1
				(nl.node as Node3D).position.y = SawGame.LAUTA_T / 2.0 + (0.002 if nl.lyonnit >= 2 else 0.016)
				Sfx.play("vasara_metalli", -3.0)
				_shake = 0.2
				if nl.lyonnit >= 2 and p.naulat.all(func(x: Dictionary) -> bool: return x.lyonnit >= 2):
					_santtu("lauta")
				_tarkista_laudat()
				return
	var h := _hit_barrel()
	if h.is_empty():
		return
	var i := _paikka_at(h.k, h.z)
	if i < 0:
		return
	var p: Dictionary = _paikat[i]
	for j in 2:
		var b: Node3D = p.laudat[j]
		if b.visible:
			continue
		if j == 1 and not _lauta_naulattu(p, 0):
			_virhe("ohi")  # toinen lauta vasta, kun ensimmäinen on naulattu
			return
		b.visible = true
		_nosta_kasasta()
		var final := b.position
		b.position = final + Vector3(cos(p.k * STEP), sin(p.k * STEP), 0) * 0.25
		_tween().tween_property(b, "position", final, 0.25).set_trans(Tween.TRANS_BACK)
		Sfx.play("step_wood", -6.0)
		_tarkista_laudat()
		return
	# Lauta paikallaan, mutta naula ei osunut: isku lautaan.
	_virhe("ohi")


func _lauta_naulattu(p: Dictionary, j: int) -> bool:
	return p.naulat.filter(func(x: Dictionary) -> bool: return x.lauta == j and x.lyonnit >= 2).size() == 2


func _tarkista_laudat() -> void:
	for p: Dictionary in _paikat:
		if not (_lauta_naulattu(p, 0) and _lauta_naulattu(p, 1)):
			return
	_seuraava("vanteet")


## Kasan päällimmäinen lauta pois näkyvistä.
func _nosta_kasasta() -> void:
	var lg := _kasa.get_node_or_null("Laudat") if _kasa != null else null
	if lg == null:
		return
	for i in range(lg.get_child_count() - 1, -1, -1):
		var c := lg.get_child(i) as Node3D
		if c.visible:
			c.visible = false
			return


func _vanne_toiminto() -> void:
	if not _vanne_paalla:
		var c := KASA + KASA_VANTEET
		var p := _ray_plane(ground_y(Vector2(c.x, c.z)) + 0.04)
		var d := Vector2(p.x - c.x, p.z - c.z).length()
		if d < 0.7 or d > 1.35:
			return
		var vg := _kasa.get_node_or_null("Vanteet") if _kasa != null else null
		if vg != null and vg.get_child_count() > _vanne_i:
			(vg.get_child(vg.get_child_count() - 1 - _vanne_i) as Node3D).visible = false
		if _rikki != null:
			var old := _rikki.get_node_or_null("VanneLoysa" if _vanne_i == 0 else "VannePudonnut")
			if old != null:
				_remember(old)
				old.visible = false
		_vanteet.append(_uusi_vanne(-0.9 if _vanne_i == 0 else 0.9))
		_vanne_paalla = true
		Sfx.play("bike_clunk", -6.0, 0.55)
		return
	var v: Dictionary = _vanteet[_vanne_i]
	if _aim_near(pultti_nyt(), 0.09):
		v.kireys += randf_range(0.1, 0.14)
		Sfx.play("bike_clunk", -6.0)
		if v.kireys > 1.0:
			v.kireys = 0.3
			_virhe("naps")
			_burst(_splinters, pultti_nyt(), Vector3.UP)
		_vanne_asento(v)


## Kiristettävän vanteen pultti nyt (löysänä alempana), pelin kehyksessä.
func pultti_nyt() -> Vector3:
	return to_local((_vanteet[_vanne_i].bolt as Node3D).global_position)


func _pultti(z: float) -> Vector3:
	var a := deg_to_rad(18.0)
	return Vector3(cos(a) * (R + 0.11), CY + sin(a) * (R + 0.11), z)


func _uusi_vanne(z: float) -> Dictionary:
	var hoop := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = R + 0.05
	tm.outer_radius = R + 0.085
	tm.rings = 40
	tm.ring_segments = 6
	hoop.mesh = tm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.32, 0.33, 0.35)
	m.metallic = 0.8
	m.roughness = 0.3
	hoop.material_override = m
	add_child(hoop)
	var bolt := B.mesh(hoop, B.boxm(Vector3(0.05, 0.12, 0.05)), Vector3.ZERO, Color(0.55, 0.55, 0.58))
	bolt.name = "Pultti"
	var v := {"node": hoop, "z": z, "kireys": 0.0, "lukossa": false, "bolt": bolt}
	_vanne_asento(v)
	return v


## Löysä vanne roikkuu kuoren alla, kiristyessä se nousee keskelle (vanne R + 0,05 .. R + 0,085 kuoren päällä).
func _vanne_asento(v: Dictionary) -> void:
	var hoop: MeshInstance3D = v.node
	var loose := clampf(1.0 - v.kireys / KIREYS_OK.x, 0.0, 1.0)
	var tm: TorusMesh = hoop.mesh
	tm.inner_radius = R + 0.05 + 0.1 * loose
	tm.outer_radius = tm.inner_radius + 0.035
	hoop.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0 + 0.08 * loose), Vector3(0, CY - 0.1 * loose, v.z))
	(v.bolt as Node3D).global_position = to_global(_pultti(v.z) + Vector3(0, -0.1 * loose, 0))
	_meter.value = v.kireys * 100.0


func _tick(delta: float) -> void:
	_santtu_cd -= delta
	_virhe_cd -= delta
	if _done:
		return
	if Input.is_action_just_pressed("jump"):
		_kysy()
	_aim_hint()
	# Työkalu vaiheen mukaan: vanne nostetaan ja kiuas kootaan tyhjin käsin.
	_omat.tyokalu({"irti": "sorkkarauta", "laudat": "vasara", "vanteet": "avain" if _vanne_paalla else "", "terva": "pensseli"}.get(vaihe, ""))
	_omat.paivita_tyokalu(delta, vaihe == "terva" and _pensseli_solu != Vector2i(-1, -1))
	if _eye_t >= 0.0:
		_eye_t = minf(_eye_t + delta / 1.2, 1.0)
		var u := smoothstep(0.0, 1.0, _eye_t)
		eye = _eye_from.lerp(_eye_to, u)
		if _eye_t >= 1.0:
			_eye_t = -1.0
	if vaihe == "terva":
		_tervaa(delta)
	if _loppu_t >= 0.0:
		_loppu_t += delta
		if _loppu_t > 5.0 and not pidata:
			_quit()


func _aim_hint() -> void:
	var t := ""
	match vaihe:
		"irti", "laudat", "terva":
			if not _hit_barrel().is_empty():
				t = "Saunan kylki"
		"vanteet":
			if _vanne_paalla and _aim_near(pultti_nyt(), 0.09):
				t = "Vanteen pultti"
		"kiuas":
			t = ["Piippu", "Ovi", "Kiuas", "Kiuas", ""][_kiuas_vaihe] if _kiuas_kohde() else ""
	_aim_label.text = t


func _tervaa(delta: float) -> void:
	var down := pensseli_pohjassa or (not testi and (Input.is_action_pressed("interact")
		or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)))
	if not down:
		_pensseli_solu = Vector2i(-1, -1)
		return
	var h := _hit_barrel()
	if h.is_empty():
		return
	var ki := TS.KYLKI.find(h.k)
	if ki < 0:
		return
	var zi := clampi(int((h.z + 1.6) / TERVA_SOLU), 0, int(3.2 / TERVA_SOLU) - 1)
	var key := Vector2i(ki, zi)
	var s: Dictionary = _solut[key]
	if key != _pensseli_solu:
		_pensseli_solu = key
		_pensseli_aika = 0.0
		Sfx.play("cloth", -16.0, randf_range(0.8, 1.1))
	_pensseli_aika += delta
	s.peitto = minf(s.peitto + delta * 1.6, 2.5)
	var mi: MeshInstance3D = s.node
	mi.visible = true
	(s.mat as StandardMaterial3D).albedo_color.a = clampf(s.peitto, 0.0, 1.0) * 0.88
	if randf() < delta * 6.0:
		_burst(_drops, h.p, Vector3(cos(h.k * STEP), sin(h.k * STEP), 0))
	if _pensseli_aika > 1.6 and not s.valui:
		s.valui = true
		_valuma(mi)
		_virhe("valuu")
	if _terva_peitto() >= TERVA_VALMIS:
		for ss: Dictionary in _solut.values():  # loputkin kohdat tasaiseksi
			ss.node.visible = true
			(ss.mat as StandardMaterial3D).albedo_color.a = 0.88
		_santtu("terva")
		Sfx.palaute("onnistuminen")
		_seuraava("kiuas")
	_update_task()


func _terva_peitto() -> float:
	var n := 0
	for s: Dictionary in _solut.values():
		if s.peitto >= 0.95:
			n += 1
	return float(n) / maxf(1.0, float(_solut.size()))


## Valuma: tumma juova solusta alaspäin (solun paikallinen +X on kyljellä alaspäin, Basis(BACK, a - 90°)).
func _valuma(mi: MeshInstance3D) -> void:
	var d := B.mesh(mi, B.boxm(Vector3(0.16, 0.005, 0.025)), Vector3(0.17, 0.003, randf_range(-0.12, 0.12)), Color(0.1, 0.06, 0.03))
	d.scale = Vector3(0.1, 1, 1)
	_tween().tween_property(d, "scale", Vector3.ONE, 1.4)


func _kiuas_kohde() -> bool:
	match _kiuas_vaihe:
		0:
			return _aim_near(_piippu_paikka(), 0.3)
		1:
			return _aim_near(Vector3(0.05, CY - 0.15, OVI_Z), 0.42)
		2, 3:
			return _aim_near(Vector3(0.1, CY - 0.5, KIUAS_Z), 0.4)
	return false


func _piippu_paikka() -> Vector3:
	return Vector3(0.5, CY + R + 0.5, -1.2)


func _kiuas() -> void:
	if not _kiuas_kohde():
		return
	match _kiuas_vaihe:
		0:
			var pipe: Node3D = _rikki.get_node_or_null("Piippu") if _rikki != null else null
			if pipe != null:
				_remember(pipe)
				var tw := _tween()
				tw.tween_property(pipe, "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_BACK)
				tw.parallel().tween_property(pipe, "position:x", 0.45, 0.5)
			Sfx.play("bike_clunk", -4.0)
		1:
			var door: Node3D = _rikki.get_node_or_null("Ovi") if _rikki != null else null
			if door != null:
				_remember(door)
				_tween().tween_property(door, "rotation", Vector3(0, -1.5, 0), 0.6)
			Sfx.play("door", -6.0, 0.8)
		2:
			var st := _stove()
			if st != null:
				for j in 3:
					var log := B.mesh(st, B.cyl(0.035, 0.035, 0.3, 8), Vector3(-0.08 + j * 0.08, 0.17, 0.0), Color(0.55, 0.45, 0.32),
						Vector3(90, 0, 0))
					log.name = "Halko_%d" % j
					_restore.append([log, log.transform, false])  # keskeytyksessä pois
			Sfx.play("step_wood", -6.0, 0.9)
		3:
			_sytyta()
			_santtu("tuli")
	_kiuas_vaihe += 1
	if _kiuas_vaihe >= 4:
		_loppu()


func _stove() -> Node3D:
	return _rikki.get_node_or_null("Kiuas") if _rikki != null else null


func _sytyta() -> void:
	var st := _stove()
	_fire = Node3D.new()
	add_child(_fire)
	_fire.position = Vector3(0.1, CY - 0.55, KIUAS_Z) if st == null else to_local(st.global_position) + Vector3(0, 0.2, 0)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 2.5
	light.omni_range = 2.5
	light.position = Vector3(0, 0.15, 0.25)
	_fire.add_child(light)
	var fl := CPUParticles3D.new()
	fl.amount = 40
	fl.lifetime = 0.6
	fl.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fl.emission_box_extents = Vector3(0.12, 0.02, 0.08)
	fl.direction = Vector3.UP
	fl.spread = 15.0
	fl.initial_velocity_min = 0.3
	fl.initial_velocity_max = 0.6
	fl.gravity = Vector3(0, 0.5, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.11, 0.17)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Tupru.tekstuuri()
	q.material = m
	fl.mesh = q
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.8, 0.35, 0.9))
	ramp.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
	ramp.add_point(0.45, Color(1.0, 0.45, 0.1, 0.8))
	fl.color_ramp = ramp
	var liekki := Curve.new()  # lieska suippenee ylöspäin
	liekki.add_point(Vector2(0.0, 0.8))
	liekki.add_point(Vector2(0.25, 1.0))
	liekki.add_point(Vector2(1.0, 0.2))
	fl.scale_amount_curve = liekki
	_fire.add_child(fl)
	var smoke := CPUParticles3D.new()  # savu piipusta
	smoke.amount = 30
	smoke.lifetime = 3.0
	smoke.position = _fire.to_local(to_global(_piippu_paikka() + Vector3(0, 0.75, 0)))
	smoke.direction = Vector3(0.2, 1, 0)
	smoke.spread = 10.0
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 0.7
	smoke.gravity = Vector3(0.15, 0.2, 0)
	smoke.angle_min = -180.0
	smoke.angle_max = 180.0
	smoke.scale_amount_min = 1.8
	smoke.scale_amount_max = 3.0
	var kasvu := Curve.new()
	kasvu.add_point(Vector2(0.0, 0.3))
	kasvu.add_point(Vector2(1.0, 1.0))
	smoke.scale_amount_curve = kasvu
	var haipyy := Gradient.new()
	haipyy.set_color(0, Color(1, 1, 1, 0.0))
	haipyy.set_color(1, Color(1, 1, 1, 0.0))
	haipyy.add_point(0.12, Color.WHITE)
	smoke.color_ramp = haipyy
	var sq := QuadMesh.new()
	sq.size = Vector2(0.3, 0.3)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.75, 0.75, 0.75, 0.6)
	sm.albedo_texture = Tupru.tekstuuri()
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.billboard_keep_scale = true
	sq.material = sm
	smoke.mesh = sq
	_fire.add_child(smoke)
	Sfx.loop_on(_fire, "nuotio", -10.0)


func _seuraava(v: String) -> void:
	vaihe = v
	if v == "terva":
		# Tervatessa kyykkyyn: seisoma-asennosta kyljen alimmat laudat (k 23–24) jäävät kaarteen taakse.
		_eye_from = eye
		_eye_to = _ground_eye(EYE_SIDE, EYE_KYYKKY)
		_eye_t = 0.0
		var lk := _aim_to_from(_eye_to, Vector3(R, CY - 0.2, -0.2))
		_yaw = lk.x
		_pitch = lk.y
	if v == "kiuas":
		_eye_from = eye
		_eye_to = _ground_eye(EYE_DOOR)
		_eye_t = 0.0
		var look := _aim_to_from(_eye_to, Vector3(0.1, CY - 0.1, 1.4))
		yaw_center = look.x
		_yaw = look.x
		_pitch = look.y
	_update_task()


func _aim_to_from(from: Vector3, p: Vector3) -> Vector2:
	var d := p - from
	return Vector2(atan2(d.x, d.z), -atan2(-d.y, Vector2(d.x, d.z).length()))


func _peli_kesken() -> bool:
	return not valmis


func _loppu() -> void:
	vaihe = "loppu"
	valmis = true
	tahdet = TS.tahdet_kysymyksista(kysymykset)
	_set_crosshair(false)
	_aim_label.text = ""
	set_help("%s jatka" % Settings.cap("interact", "Hiiri vasen"))  # pelin toiminnot pois loppuruudusta (V-241)
	Sfx.palaute("voitto")
	_loppu_t = 0.0
	_update_task()


func _kysy() -> void:
	if vaihe == "loppu":
		return
	kysymykset += 1
	_santtu_line(TS.KORJAUS_KYSY[vaihe], 6.0)
	_update_task()


func _virhe(kind: String) -> void:
	if _virhe_cd > 0.0:
		return
	_virhe_cd = 0.8
	virheet += 1
	_shake = 0.3
	_santtu(kind, true)
	if kind == "ohi":
		Sfx.play("punch", -10.0, 1.3)
	_update_task()


func _santtu(kind: String, force := false) -> void:
	if _santtu_cd > 0.0 and not force:
		return
	var opts: Array = TS.KORJAUS_REAKTIO.get(kind, [])
	if opts.is_empty():
		return
	_santtu_line(opts.pick_random(), 3.0)


func _santtu_line(text: String, secs: float) -> void:
	_santtu_cd = secs
	_watcher_say("santtu", text, secs)
	_sub.text = "Santtu: %s" % text
	_sub_t = secs


func _gust_comment_ok() -> bool:
	return false


## Keskeytys: maailman sauna takaisin ennalleen (rikkinäinen, kasa koossa); valmiina main.gd asettaa ehjän.
func _cleanup() -> void:
	for tw in _tweens:
		if tw.is_valid():
			tw.kill()
	_tweens.clear()
	if valmis:
		for r: Array in _restore:
			if is_instance_valid(r[0]) and (r[0] as Node).name.begins_with("Halko_"):
				(r[0] as Node).queue_free()
		return
	for i in range(_restore.size() - 1, -1, -1):
		var r: Array = _restore[i]
		if not is_instance_valid(r[0]):
			continue
		var n: Node3D = r[0]
		if n.name.begins_with("Halko_"):
			n.queue_free()
			continue
		n.transform = r[1]
		n.visible = r[2]
