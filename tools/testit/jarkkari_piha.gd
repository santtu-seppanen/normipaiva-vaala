extends Node
## Lavan järkkäritappelu käydään lavan pihalla (V-749): kehän paikka on vapaa ja tasainen, jalat maassa, kuvat alusta,
## tappelusta kehän kummassakin päässä ja lopusta. Ajo: aja.sh scene jarkkari_piha

const Asento := preload("res://tools/testit/asento.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var shot_dir := ""
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("JARKKARI OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func run() -> void:
	while main.cutscene.busy or main.state != "ulkona":
		await get_tree().process_frame
	main.clock_min = 21.0 * 60.0
	main._start_mopo()
	var mt: Node3D = main.mopo_trip
	mt.set_world("vaala")
	var vl: Node3D = mt.vaala
	mt.mopo.position = vl.lava_park + Vector3(0, 0.5, 0)
	await _ruudut(20)
	main._mopo_dismount()
	main.walker_out.global_position = mt.to_global(vl.yard_teens_pos + Vector3(0, 0.5, 0))
	vl.set_lava_live(true)
	main._nuoret_yard = true
	await _ruudut(40)
	var ennen: Vector3 = main.walker_out.global_position
	main._start_lava_tappelu()
	var f: Node3D = main.fight
	_ok(f.global_position.distance_to(mt.to_global(vl.lava_center)) < 40.0, "kehä on lavan pihalla (%.0f m lavan keskeltä)" % f.global_position.distance_to(
		mt.to_global(vl.lava_center)))
	# Vapaa tila: kehän ja kameran tilassa ei ole muita törmäyskappaleita kuin maa.
	await get_tree().physics_frame
	var q := PhysicsShapeQueryParameters3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(15.0, 1.6, 2.0)
	q.shape = b
	q.transform = f.global_transform * Transform3D(Basis(), Vector3(0, 1.1, 0))
	q.exclude = [main.walker_out.get_rid()]
	var osumat: Array = f.get_world_3d().direct_space_state.intersect_shape(q, 8).map(func(o: Dictionary) -> String: return str(o.collider.get_path()).right(60))
	_ok(osumat.is_empty(), "kehä on vapaa %s" % [osumat])
	# Maa: kehän taso ja maan pinta.
	var pahin := 0.0
	for ix in range(-7, 8):
		var p: Vector3 = mt.to_local(f.to_global(Vector3(ix, 0, 0)))
		pahin = maxf(pahin, absf(vl.h(p.x, p.z) - p.y))
	_ok(pahin < 0.05, "maa on kehän tasossa (suurin ero %.3f m)" % pahin)
	await _ruudut(30)
	await Ruutu.kuva(self, shot_dir.path_join("1_alku.png"))
	f._phase = "fight"
	var n := 0
	for px: float in [-5.5, 5.0]:
		f._p.position.x = px - 0.9
		f._j.position.x = px + 0.9
		for i in 60:  # kestot ja kello täynnä: hitaalla koneella ottelu ratkesi ennen mittausta, ja mitattiin väärää paikkaa
			f._p.hp = f._p.max_hp
			f._j.hp = f._j.max_hp
			f._time = 60.0
			await get_tree().process_frame
		_ok(f._phase == "fight", "ottelu on kesken, kun mitataan (vaihe %s)" % f._phase)
		var lapi: int = Asento.solids(f._p.body, vl, 3.0)
		_ok(lapi == 0, "pelaaja ei ole maassa eikä esineissä kohdassa x %.1f (%d)" % [px, lapi])
		n += 1
		await Ruutu.kuva(self, shot_dir.path_join("%d_x%d.png" % [n + 1, roundi(px)]))
	for c: Node in f._stages.lava.get_children():
		if c is not Light3D:
			_ok(Asento.solids(c, vl, 3.0) == 0, "katsoja kohdassa %s ei ole kopissa eikä maassa" % (c as Node3D).position)
	f._end()  # päätös tappelun omaa reittiä: finished -> _on_fight_finished
	await _ruudut(20)
	_ok(f.position == main.FIGHT_POS and f.global_basis.is_equal_approx(Basis()), "tappelun solmu palasi paikalleen %s" % f.position)
	_ok(main.state == "ulkona" and main.walker_out.global_position.distance_to(ennen) < 3.0, "pelaaja jatkaa samasta kohdasta (tila %s, %.1f m)" % [
		main.state, main.walker_out.global_position.distance_to(ennen)])
	await _ruudut(30)
	await Ruutu.kuva(self, shot_dir.path_join("4_jalkeen.png"))
	print("JARKKARI valmis, vikoja %d" % vikoja)
