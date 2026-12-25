extends Node3D
## Kajaanin sillat (kajaani.gd _bridge, _bridge_laser, _silta_ramppi): ajopinnan portaat kaistoittain 10 m ennen siltaa,
## kannella ja 10 m sen jälkeen (kävelysilta: 5 m polkua pitkin). Porras yli RAJA pysäyttää mopon (V-691). Pinta mitataan säteellä törmäyskappaleista.
## Ajo: tools/testit/aja.sh --headless tscn tools/testit/kajaani_sillat.tscn

const Kajaani := preload("res://scripts/kajaani.gd")
const RAJA := 0.14  # m 0,25 m:n matkalla (mopo nousee reunakiven, 0,12 m)
const ASKEL := 0.25

var k: Node3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	k = Kajaani.new()
	add_child(k)
	k.ensure_built()
	for i in 4:
		await get_tree().physics_frame
	var sp := get_world_3d().direct_space_state
	var siltoja := 0
	var vikoja := 0
	var pr: Rect2 = k.play_rect()
	for ra: Dictionary in k.data.roads:
		if int(ra.get("bridge", 0)) != 1:
			continue
		var pts := PackedVector2Array()
		for q in ra.pts:
			pts.append(Vector2(q[0], q[1]))
		if pts.size() < 2 or not pr.has_point(pts[0]) or not pr.has_point(pts[-1]):
			continue
		if k._on_linnansilta(pts, ra.type in Kajaani.CAR_TYPES) and not ra.type in Kajaani.CAR_TYPES:
			continue  # linnasaaren kävelysiltaa ei tehdä (Linnansillan jalkakäytävä)
		siltoja += 1
		var car: bool = ra.type in Kajaani.CAR_TYPES
		var d0 := (pts[0] - pts[1]).normalized()
		var d1 := (pts[-1] - pts[-2]).normalized()
		if not car:  # kävellään sillalta polkua pitkin, ei suoraan penkan yli (V-766)
			d0 = k.polun_jatko(pts[0], d0) if _ramppi(pts[0]) else d0
			d1 = k.polun_jatko(pts[-1], d1) if _ramppi(pts[-1]) else d1
		var ulos := 10.0 if car else 5.0  # kävelysillan ramppi on 4 m, ja polku voi kääntyä heti sen jälkeen
		var alku := pts[0] + d0 * ulos
		var loppu := pts[-1] + d1 * ulos
		var linja := PackedVector2Array([alku])
		linja.append_array(pts)
		linja.append(loppu)
		var rivit: Array[String] = []
		for sivu: float in ([-2.0, 0.0, 2.0] if float(ra.w) > 5.0 else [0.0]):
			var ed := INF
			var ed_kannella := false
			var pahin := 0.0
			var kohta := Vector2.ZERO
			for i in linja.size() - 1:
				var a := linja[i]
				var b := linja[i + 1]
				var pit := a.distance_to(b)
				if pit < 0.05:
					continue
				var d := (b - a) / pit
				var s := 0.0
				while s < pit:
					var q := a + d * s + Vector2(-d.y, d.x) * sivu
					var y := _pinta(sp, q)
					# Kävelysillan päässä polku kääntyy: pelkkä luiska suoralla jatkeella ei ole sillan porras.
					var kannella: bool = y > k.h(q.x, q.y) + 0.02
					if ed != INF and absf(y - ed) > absf(pahin) and (car or kannella or ed_kannella):
						pahin = y - ed
						kohta = q
					ed = y
					ed_kannella = kannella
					s += ASKEL
			if absf(pahin) > RAJA:
				rivit.append("%+.0f m: %+.2f m (%.0f, %.0f)" % [sivu, pahin, kohta.x, kohta.y])
				if "--profiili" in OS.get_cmdline_user_args():
					rivit.append(_profiili(sp, linja, kohta))
		if not rivit.is_empty():
			vikoja += 1
			print("TESTI VIKA %s %d %s: %s" % [ra.get("name", "?"), int(ra.id), ra.type, ", ".join(rivit)])
	print("KAJAANIN SILLAT %s: %d siltaa, portaita %d" % ["OK" if vikoja == 0 else "TESTI VIKA", siltoja, vikoja])
	get_tree().quit()


## Alkaako ramppi tien päästä p (pidennetyn kannen ramppi alkaa kauempaa, kajaani.gd _kannen_jatko).
func _ramppi(p: Vector2) -> bool:
	return k._bridges.any(func(b: Array) -> bool: return Vector2(b[0].x, b[0].z).distance_to(p) < 0.1)


## Pinta, maasto ja drive_y 1 m:n välein kohdan ympärillä (--profiili).
func _profiili(sp: PhysicsDirectSpaceState3D, linja: PackedVector2Array, kohta: Vector2) -> String:
	var i0 := 0
	for i in linja.size() - 1:
		if Geometry2D.get_closest_point_to_segment(kohta, linja[i], linja[i + 1]).distance_to(kohta) \
				< Geometry2D.get_closest_point_to_segment(kohta, linja[i0], linja[i0 + 1]).distance_to(kohta):
			i0 = i
	var d := (linja[i0 + 1] - linja[i0]).normalized()
	var o := " [jana %d/%d]" % [i0, linja.size() - 2]
	for m in range(-6, 7):
		var q := kohta + d * float(m)
		o += "\n   %+d: pinta %.2f maa %.2f ajo %.2f" % [m, _pinta(sp, q), k.h(q.x, q.y), k.drive_y(q.x, q.y)]
	return o + "\n"


func _pinta(sp: PhysicsDirectSpaceState3D, q: Vector2) -> float:
	var maa: float = k.h(q.x, q.y)
	var yla := Vector3(q.x, maxf(maa, k.drive_y(q.x, q.y)) + 1.5, q.y)
	var osuma := sp.intersect_ray(PhysicsRayQueryParameters3D.create(k.to_global(yla), k.to_global(yla + Vector3(0, -8, 0)), 1))
	return maa if osuma.is_empty() else maxf(maa, k.to_local(osuma.position).y)  # rampin ulkopää on maan alla
