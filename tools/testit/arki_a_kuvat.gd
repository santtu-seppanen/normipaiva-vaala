extends Node
## Luku 1 Arki (#161), osa A: kuistin penkki, patja ja vieraan kanto kuvina sekä istujat mitattuina.
## Ajo: aja.sh scene arki_a_kuvat. Kuvat shot_dir-kansioon: penkki ylhäältä ja päädystä, kuisti pihalta, patja, kanto ja
## istujien koottu kuva (Asento.views: edestä, päädyistä, ylhäältä, takaa), ensimmäisen illan vastaantulo (Santtu
## kuplineen alun paikasta) ja Santun oma kanto. Asento.seat_report ja solids: ASENTO-rivit. Ylhäältä-kuvissa kuistin katto
## piilotetaan kuvan ajaksi (_katto), jotta istujat näkyvät.

const Asento := preload("res://tools/testit/asento.gd")
const Looks := preload("res://scripts/looks.gd")
const Mokki := preload("res://scripts/mokki.gd")
const B := preload("res://scripts/build.gd")
const Arki := preload("res://scripts/arki.gd")
const ArkiRepliikit := preload("res://scripts/arki_repliikit.gd")

var main
var shot_dir := "user://arki_a"
var cam: Camera3D


func _odota(n: int) -> void:
	for i in n:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").piirra(self)


func _shot(nimi: String, from_local: Vector3, at_local: Vector3) -> void:
	var m = main.mokki
	var ylos: Vector3 = Vector3.UP if Vector2(from_local.x - at_local.x, from_local.z - at_local.z).length() > 0.01 else m.global_basis.z
	cam.look_at_from_position(m.to_global(from_local), m.to_global(at_local), ylos)
	_kiinni()
	await _odota(4)
	(await load("res://tools/testit/ruutu.gd").otos(self)).save_png(shot_dir.path_join(nimi + ".png"))
	print("kuva ", nimi)


## Mökin katot ja muut yli 2 m kuistin kannen yllä olevat näkyvät meshit (enintään r m päässä kohdasta c) piiloon
## tai takaisin. Palauttaa piilotetut.
func _katto(c: Vector3, kansi_y: float, r: float) -> Array:
	var out := []
	for n in main.mokki.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree():
			continue
		var bb: AABB = mi.global_transform * mi.get_aabb()
		if bb.position.y > kansi_y + 2.0 and Vector2(bb.get_center().x - c.x, bb.get_center().z - c.z).length() < r:
			mi.visible = false
			out.append(mi)
	print("kuva: katto piiloon (%d meshiä)" % out.size())
	return out


## Päiväkirja kiinni (kuvissa oli auki: arvaus, ikkunaan osunut näppäin pysäyttää puun).
func _kiinni() -> void:
	if main._journal.visible:
		main._journal.toggle()


func run() -> void:
	DirAccess.make_dir_recursive_absolute(shot_dir)
	var m = main.mokki
	m.ensure_built()
	main.clock_min = 13.0 * 60.0
	m.santtu_teleport(Vector3(-6.0, 0, 8.0), Vector3(-6.0, 0, 0))  # pihan Santtu pois kuvista
	main.walker_out.global_position = m.gpos(Vector3(6.0, 0.4, 10.0))
	cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 50.0
	await _odota(30)
	var d: float = m.h(Mokki.COTTAGE_LOCAL.x, Mokki.COTTAGE_LOCAL.y) + 0.62  # kuistin kansi (mökin kehys, kuten porch_pos)
	await _shot("penkki_paadysta", Vector3(-1.2, d + 1.0, 2.7), Vector3(1.5, d + 0.3, 2.7))
	await _shot("kuisti_pihalta", Vector3(0.5, d + 1.6, 7.0), Vector3(0.5, d + 0.3, 2.5))
	await _shot("patja", Vector3(-2.5, d + 1.6, 5.6), Vector3(-2.5, d, 3.0))
	# Penkin istujat kuisti_lay:n mukaan (kuten cutscene.kuisti_ilta): pelaaja ja Santtu, Sitting_Idle.
	var lay: Dictionary = m.kuisti_lay()
	var hero: Node3D = Looks.make(m, Looks.player())
	var san: Node3D = Looks.make(m, Mokki.SANTTU_LOOK)
	for pr in [[hero, lay.hero], [san, lay.santtu]]:
		pr[0].global_position = pr[1]
		pr[0].global_rotation.y = B.yaw_to(lay.face)
		pr[0].play("Sitting_Idle", 0.0)
	await _odota(20)
	var face: Vector3 = lay.face
	var vika := 0
	for ch in [hero, san]:
		print("ASENTO penkki ", "pelaaja" if ch == hero else "Santtu")
		vika += Asento.seat_report(ch, main, lay.seat_y, lay.deck_y, face)
		vika += Asento.solids(ch, main)
	var sc: Vector3 = (lay.hero + lay.santtu) / 2.0 + Vector3(0, 0.6, 0)
	var piilo := _katto(sc, lay.deck_y, 8.0)
	var scl: Vector3 = m.to_local(sc)
	await _shot("penkki_ylhaalta", scl + Vector3(0, 3.4, 0), scl - Vector3(0, 0.6, 0))
	_kiinni()
	await Asento.views(cam, shot_dir, "penkki_istujat", sc, 2.0, face, false)
	for mi in piilo:
		mi.visible = true
	hero.queue_free()
	san.queue_free()
	# Vieraan kanto: pelaaja istuu arki.istu:lla (kalja kädessä), Santtu omalla kannollaan.
	m.santtu_go_home()
	main.walker_out.global_position = m.gpos(Mokki.GUEST_LOCAL + Vector3(0, 0.4, -0.7))
	await _odota(10)
	await _santtu_kannolla()
	print("ASENTO vertailu: Santun oma kanto (ennestään, SANTTU_SEAT)")
	var ss: Vector3 = m.santtu_seat()
	vika += Asento.seat_report(m.santtu, main, m.to_global(Vector3(ss.x, ss.y + Mokki.SEAT_OVER_ROOT, ss.z)).y, m.to_global(Vector3(ss.x, ss.y - 0.05, ss.z)).y,
		m.to_global(Mokki.kanto_etu(Mokki.SANTTU_LOCAL)) - m.to_global(Vector3.ZERO))  # kasvot pihan nuotiolle
	vika += Asento.solids(m.santtu, main)
	main.beers = 1
	main.arki.istu(true)
	await _odota(30)
	var w = main.walker_out
	var gs: Vector3 = m.guest_seat()
	var gy: float = m.seat_ground(Mokki.GUEST_LOCAL.x, Mokki.GUEST_LOCAL.z)
	var kanto_y: float = m.to_global(Vector3(gs.x, gs.y + Mokki.SEAT_OVER_ROOT, gs.z)).y
	var maa_y: float = m.to_global(Vector3(gs.x, gs.y - Mokki.SANTTU_SEAT.y, gs.z)).y
	_kiinni()
	var etu: Vector3 = m.to_global(Mokki.kanto_etu(Mokki.GUEST_LOCAL)) - m.to_global(Vector3.ZERO)  # kasvot pihan nuotiolle
	print("ASENTO kanto pelaaja")
	vika += Asento.seat_report(w._body, main, kanto_y, maa_y, etu)
	vika += Asento.solids(w._body, main)
	var kc: Vector3 = m.to_global((Mokki.GUEST_LOCAL + Mokki.SANTTU_LOCAL) / 2.0 + Vector3(0, gy + 0.6, 0))
	_kiinni()
	await Asento.views(cam, shot_dir, "kanto_istujat", kc, 2.0, etu, false)  # takaa-kamera mökin seinän edessä (istujat selin mökkiin)
	await _shot("kanto_lahi", Mokki.GUEST_LOCAL + Vector3(0.9, gy + 1.0, -1.4), Mokki.GUEST_LOCAL + Vector3(0, gy + 0.7, 0))
	main.arki.nouse()
	await _esittely()
	print("ASENTO arki_a yhteensä %d vikaa" % vika if vika > 0 else "ASENTO arki_a kunnossa")
	get_tree().quit()


## Santtu kävelee kannolleen: odotetaan, että hän istuu (Sitting_Idle) ja siirtymä (0,3 s) on ohi. Mittaus kesken
## siirtymän antoi polven lonkan takana (-0,013 m, 04-testi K16c): asento oli vielä seisova.
func _santtu_kannolla() -> void:
	var m = main.mokki
	var kesto := 0.0
	while (m.santtu_out() or m.santtu.current() != "Sitting_Idle") and kesto < 40.0:
		await get_tree().create_timer(0.2).timeout
		kesto += 0.2
	await get_tree().create_timer(1.0).timeout
	await _odota(5)
	print("ASENTO Santtu kannolla %.1f s, animaatio %s, juuri %.3f m paikasta" % [kesto, m.santtu.current(),
		m.santtu.position.distance_to(m.santtu_seat())])


## Ensimmäinen ilta (arki.gd, esittelykävely poistettu): Santtu vastaan takapihalla (VASTAAN_LOCAL) huikkauskuplineen,
## kuva alun paikasta pihatien päästä (pelaajan silmän korkeudelta) ja takaviistosta.
func _esittely() -> void:
	var m = main.mokki
	var q = main.quests.tarina
	var yo0: bool = q.lippu("yo_1")
	q.aseta_lippu("yo_1", false)  # prologi kuvien ajaksi: Santun puuhat pois, ettei hän lähde kävelemään
	var alku: Vector3 = Mokki.RIDE_LOCAL + Vector3(0, 0, 2.2)
	m.santtu_teleport(Arki.VASTAAN_LOCAL, alku)
	m.say(ArkiRepliikit.VASTAAN, 8.0)
	main.walker_out.global_position = m.gpos(alku + Vector3(0, 0.4, 0))
	var y: float = m.h(Arki.VASTAAN_LOCAL.x, Arki.VASTAAN_LOCAL.z)
	var ya: float = m.h(alku.x, alku.z)
	await _odota(20)
	var suunta: Vector3 = (Arki.VASTAAN_LOCAL - alku).normalized()
	var sivu: Vector3 = suunta.cross(Vector3.UP)
	# Pelikameran tapaan pelaajan takaa (alun paikassa on mänty); Santtu takaisin paikalleen ennen kuvaa,
	# koska testissä ilman prologia pihan rutiini kävelyttää hänet kotiin.
	m.santtu_teleport(Arki.VASTAAN_LOCAL, alku)
	await _shot("vastaan_alusta", alku - suunta * 3.0 + Vector3(0, ya + 2.2, 0), Arki.VASTAAN_LOCAL + Vector3(0, y + 1.2, 0))
	m.santtu_teleport(Arki.VASTAAN_LOCAL, alku)
	await _shot("vastaan_lahelta", Arki.VASTAAN_LOCAL - suunta * 5.0 + sivu * 1.5 + Vector3(0, y + 2.0, 0),
		Arki.VASTAAN_LOCAL + Vector3(0, y + 1.2, 0))
	m.say("", 0.1)
	q.aseta_lippu("yo_1", yo0)
	m.santtu_go_home()
