extends Node
## Paapelin alueen esittelyvideon otokset: kamera kulkee mökin pihalla aamusta iltaan ilman tekstejä (tekstit, leikkaus ja ääni:
## tools/traileri/paapeli.py). Jokaisen otoksen ruudut tulostuvat riville "OTOS <nimi> <alku> <loppu>" (Movie Makerin ruutuina).
## Ajo: tools/traileri/paapeli.sh tai yksi osa: aja.sh --video scene paapeli_video -- --tr-osa=jarvi,tie
## Rajausten tarkistus kuvina (alku, puoliväli ja loppu): aja.sh scene paapeli_video -- --kuvat [--tr-osa=...]

const Ruutu := preload("res://tools/testit/ruutu.gd")
const FPS := 30.0
const LAMMITTELY := 70  # ruutua ennen otosta: kasvit, varjot ja valo ehtivät paikoilleen

## [nimi, kellonaika, kesto s, kuvakulma, kameran pisteet, katseen pisteet] mökin kehyksessä (järvi +Z); y = korkeus maasta tai vedestä
## ensimmäisen pisteen kohdalla, seuraavat samassa tasossa kuin oma maansa.
const OTOKSET := [
	["aamu", 4.9, 8.0, 56.0, [Vector3(4.2, 1.6, 37.5), Vector3(6.4, 1.6, 44.5)], [Vector3(8, 1.2, 60), Vector3(9, 2.6, 90)]],
	["jarvi", 7.2, 8.0, 50.0, [Vector3(2, 1.3, 84), Vector3(4, 1.9, 70), Vector3(6.0, 2.8, 58)], [Vector3(6, 3.0, 30), Vector3(4, 3.4, 12), Vector3(3, 3.4, 5)]],
	["savusauna", 16.2, 7.0, 54.0, [Vector3(1.2, 1.7, 27.2), Vector3(-1.2, 1.7, 24.6), Vector3(-2.2, 1.8, 21.4)], [Vector3(5.5, 1.6, 20.5), Vector3(5.5, 1.6, 19.8), Vector3(5.5, 1.6, 19)]],
	["mokki", 9.8, 8.0, 52.0, [Vector3(-10.5, 1.5, 9.0), Vector3(-2.5, 1.7, 12.5), Vector3(6.5, 1.8, 10.5)], [Vector3(-0.5, 1.7, 0), Vector3(0, 1.8, 0), Vector3(0.5, 1.8, 0)]],
	["kuisti", 10.2, 5.5, 46.0, [Vector3(8.4, 1.5, 6.2), Vector3(6.6, 1.6, 5.2)], [Vector3(2.6, 1.7, 1.6), Vector3(1.2, 1.7, 1.4)]],
	["ilma", 11.0, 10.0, 55.0, [Vector3(27, 21, 82), Vector3(21, 18, 60), Vector3(15, 13.5, 38)], [Vector3(2, 1, 12), Vector3(1.5, 1, 9), Vector3(1, 1.5, 6)]],
	["nurmi", 12.5, 5.5, 50.0, [Vector3(12.4, 0.5, -4.6), Vector3(10.6, 0.55, -0.8)], [Vector3(6, 0.5, 2), Vector3(3, 0.9, 6)]],
	["metsa", 14.5, 6.5, 58.0, [Vector3(41, 1.6, -43), Vector3(44, 1.7, -37.8)], [Vector3(49, 1.8, -29), Vector3(52, 5.0, -24)]],
	["terva", 15.0, 6.0, 50.0, [Vector3(75.0, 1.7, -18.6), Vector3(73.0, 1.9, -17.8)], [Vector3(71.8, 0.5, -12.6), Vector3(71.3, 0.5, -12.4)]],
	["tie", 15.5, 7.0, 55.0, [Vector3(-5.6, 1.6, -38), Vector3(-4.2, 1.7, -26), Vector3(-2.6, 1.9, -15.5)], [Vector3(-2, 2.0, -10), Vector3(-0.5, 2.0, -2), Vector3(0.5, 2.0, 0)]],
	["huussi", 17.6, 5.0, 48.0, [Vector3(-6.8, 1.5, 4.2), Vector3(-9.6, 1.6, 2.6)], [Vector3(-12.5, 1.3, -2), Vector3(-12.6, 1.4, -2)]],
	["halot", 18.3, 6.0, 52.0, [Vector3(-8.2, 1.6, 21.5), Vector3(-8.8, 1.7, 14.0)], [Vector3(-14.0, 1.1, 17), Vector3(-14.0, 1.1, 15)]],
	["nuotio", 22.0, 8.0, 46.0, [Vector3(-7.4, 1.7, 16.6), Vector3(-5.6, 1.5, 15.4), Vector3(-3.9, 1.2, 14.0)], [Vector3(-0.2, 0.9, 9.6), Vector3(-0.2, 0.8, 9.8), Vector3(-0.3, 0.7, 10.0)]],
	["loppu", 21.9, 10.0, 54.0, [Vector3(2.4, 1.7, 17), Vector3(1.6, 4.5, 21.5), Vector3(0.6, 9.0, 24.5)], [Vector3(0, 1.6, 2), Vector3(0, 1.6, 2), Vector3(0, 0.8, 3)]]]

var main: Node3D
var _cam: Camera3D


var _klo := 12.0


## Pelin oma kamera ottaa näkymän ajoittain takaisin: videokamera asetetaan ruudussa viimeisenä. Samoin valo: peli herättää aamuyöllä
## valvovan pelaajan klo 10, joten pelin kello pidetään päivässä (_aseta) ja aurinko ja taivas käännetään vasta sen jälkeen.
func _process(_delta: float) -> void:
	if _cam != null:
		main.clock_min = _klo * 60.0
		main._day_rhythm(true)
		_cam.current = true
		main._hud.visible = false
		main.walker_out.visible = false
		main.mokki._bubble.visible = false  # Santun puhekupla ei kuulu videoon


func run() -> void:
	var osat := PackedStringArray()
	var kuvat := false
	var kansio := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tr-osa="):
			osat = a.get_slice("=", 1).split(",")
		elif a == "--kuvat":
			kuvat = true
		elif a.begins_with("--shot="):
			kansio = a.get_slice("=", 1).get_base_dir()
	process_priority = 1000
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var m: Node3D = main.mokki
	m.ensure_built()
	main._hud.visible = false
	main._ensure_mokki_lawn()
	_cam = Camera3D.new()
	_cam.far = Settings.view_far()
	_cam.near = 0.08
	main.add_child(_cam)
	if OS.has_environment("ETSI"):
		var pt := PackedVector2Array()
		for q: Vector3 in _puut(m.gpos(Vector3(40, 0, -25)), 60.0):
			var l := m.to_local(q)
			pt.append(Vector2(l.x, l.z))
		print("RUNGOT ", ",".join(Array(pt).map(func(v: Vector2) -> String: return "%.1f %.1f" % [v.x, v.y])))
	for o: Array in OTOKSET:
		if not osat.is_empty() and o[0] not in osat:
			continue
		if o[0] in ["nuotio", "loppu"]:
			m.nuotio_aika = 0.0
			for i in 3:
				m.nuotio_lisaa()
		_leikkuu(m)
		_cam.fov = o[3]
		var paikat := _maahan(m, o[4])
		var katse := _maahan(m, o[5])
		var n := int(float(o[2]) * FPS)
		for i in 6 if kuvat else LAMMITTELY:
			await _aseta(paikat, katse, 0.0, o[1])
		if kuvat:
			for j in 3:
				for i in 4:
					await _aseta(paikat, katse, j / 2.0, o[1])
				await Ruutu.kuva(self, kansio.path_join("%s_%d.png" % [o[0], j]))
				var pu := _puut(_cam.global_position, 6.0)
				var lahin := 99.0
				var edessa := 99.0
				for q: Vector3 in pu:
					var v := (q - _cam.global_position) * Vector3(1, 0, 1)
					lahin = minf(lahin, v.length())
					if v.normalized().dot((-_cam.global_basis.z * Vector3(1, 0, 1)).normalized()) > 0.66:
						edessa = minf(edessa, v.length())
				print("KUVA %s %d: lähin puu %.1f m, edessä %.1f m, kello %.0f" % [o[0], j, lahin, edessa, main.clock_min])
			continue
		var alku := Engine.get_process_frames()
		var kello := Time.get_ticks_msec()
		for i in n:
			await _aseta(paikat, katse, float(i) / (n - 1), o[1])
		print("OTOS %s %d %d (%.2f s ruutua kohden)" % [o[0], alku, Engine.get_process_frames(), (Time.get_ticks_msec() - kello) / 1000.0 / n])
	print("TESTI paapeli_video valmis")


## Nurmikon leikkuu on puolivälissä: mökin puoli pitkänä, uloin puoli ajettu. Joka otoksen alussa, koska päivän vaihto täyttää nurmikon.
func _leikkuu(m: Node3D) -> void:
	var nurmi: Node3D = main.mokki_lawn
	nurmi.lengths.fill(0.42)
	var r: Rect2 = m.LAWN_RECT
	for kz in int(r.size.y / 0.2) + 1:
		for kx in 5:
			var q: Vector3 = m.to_global(Vector3(r.end.x - 0.15 - kx * 0.42, 0, r.position.y + kz * 0.2))
			nurmi.cut(Vector2(q.x, q.z), 0.27)


## Runkojen paikat säteellä r (rajausten tarkistus: lähellä oleva runko häipyy rasterina, eikä saa osua kuvaan).
func _puut(p: Vector3, r: float) -> PackedVector3Array:
	var ulos := PackedVector3Array()
	for f in main.find_children("*", "", true, false):
		if f.has_method("trunks_near") and (f as Node3D).is_visible_in_tree():
			for t: Vector4 in f.trunks_near(p, r, 0.8):
				ulos.append(Vector3(t.x, t.y, t.z))
	return ulos


## Pisteet maailmaan; korkeus maasta (vedellä vedenpinnasta) kunkin pisteen kohdalla.
func _maahan(m: Node3D, pisteet: Array) -> PackedVector3Array:
	var ulos := PackedVector3Array()
	for p: Vector3 in pisteet:
		ulos.append(m.gpos(p))
	return ulos


## Kamera reitin kohtaan t (0..1): tasainen lähtö ja pysähdys, Catmull-Rom pisteiden läpi.
func _aseta(paikat: PackedVector3Array, katse: PackedVector3Array, t: float, klo: float) -> void:
	var s := lerpf(t, smoothstep(0.0, 1.0, t), 0.55)
	_klo = klo
	main.clock_min = maxf(klo, 10.1) * 60.0
	var p := _kayra(paikat, s)
	_cam.look_at_from_position(p, _kayra(katse, s))
	# Pelaaja seuraa piilossa kameran takana (kasvien ja hahmojen tarkkuus lasketaan myös siitä), mutta ei veteen.
	var m: Node3D = main.mokki
	var l := m.to_local(p + _cam.global_basis.z * Vector3(1, 0, 1) * 4.0)
	main.walker_out.global_position = m.gpos(Vector3(l.x, 0.05, minf(l.z, 34.0)))
	main.walker_out.velocity = Vector3.ZERO
	await get_tree().process_frame


static func _kayra(q: PackedVector3Array, t: float) -> Vector3:
	var n := q.size() - 1
	var i := clampi(int(t * n), 0, n - 1)
	var u := t * n - i
	var a := q[i - 1] if i > 0 else q[0] * 2.0 - q[1]
	var d := q[i + 2] if i + 2 <= n else q[n] * 2.0 - q[n - 1]
	return q[i].cubic_interpolate(q[i + 1], a, d, u)
