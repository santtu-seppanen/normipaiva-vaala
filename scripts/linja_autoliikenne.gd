extends Node3D
## Linja-autot ajavat Kajaanin vanhan linja-autoaseman pihalle, seisovat laiturissa ovet auki ja ajavat pois
## (kajaani.gd _build_bus_station luo tämän aseman juuren lapseksi). Kehys = aseman paikallinen: +X kaakkoon
## (Sammonkadun suunta), +Z laitureille ja pihalle, origo hallin keskellä.
##
## Kadut leivotusta kartasta (assets/kajaani/kartta.json, muunnettu tähän kehykseen): Lönnrotinkatu on aseman kohdalla
## kaksiajoratainen (läntinen ajorata x ≈ -60 kulkee +Z:aan, itäinen x ≈ -48 -Z:aan, välissä huoltotie pihan ajoliittymän
## kohdalla z ≈ 21), Sammonkatu kulkee hallin takana z ≈ -17,5 ja piha ulottuu hallin itäpään ohi Sammonkadulle.
## Piha on yksisuuntainen kierto: hallin laitureille (1–4, bussi kohti -X, ovet halliin päin) tullaan Lönnrotinkadun
## itäistä ajorataa, Sammonkatua ja hallin itäpäätä, ja lähdetään ajoliittymästä Lönnrotinkadun läntiselle ajoradalle.
## Saarekkeen laitureille (5–8, bussi kohti +X, ovet saarekkeelle) tullaan ajoliittymästä ja lähdetään hallin itäpään
## kautta Sammonkatua Lönnrotinkadulle. Kaikki reitit alkavat ja päättyvät Lönnrotinkadulla Sotkamontien liittymän takana.
##
## Paikat: "L1" (laituri 1, Kajaani–Vaala–Oulu-vuoro: vain kutsuttu bussi, main.gd _bussi_*), "L3" (laituri 3),
## "L5" ja "L7" (saareke). L3, L5 ja L7 täyttyvät itsestään (vakiovuorot Kainuun pitäjiin), paitsi yöllä.
## Bussi jarruttaa, jos edessä on toinen bussi tai pelaaja (ja tööttää pelaajalle).

const LinjaAuto := preload("res://scripts/linja_auto.gd")
const B := preload("res://scripts/build.gd")
const Moottori := preload("res://scripts/moottori.gd")

const YARD_V := 4.5  # pihalla (m/s)
const STREET_V := 9.0  # kadulla
const TURN_V := 3.5  # jyrkässä mutkassa
const ACC := 1.2
const DEC := 1.6
const BRAKE := 4.0
const DOOR_T := 1.2  # ovien aukeaminen (s)
const CALL_BEFORE := 85.0  # kutsuttu bussi lähtee näin monta metriä ennen laituria
const DESTS := ["KUHMO", "SOTKAMO", "SUOMUSSALMI", "NURMES", "PALTAMO", "VUOLIJOKI", "IISALMI", "PUOLANKA", "RISTIJÄRVI"]

var ground: Callable  # (x, z) -> maan korkeus tässä kehyksessä
var player: Callable  # -> pelaajan paikka tässä kehyksessä (Vector3.INF = ei pelaajaa)
var night := false  # main.gd: yöllä ei uusia vakiovuoroja
var slots := {}  # id -> {id, pts, cum, stop_s, heading, bus (agentti tai null), auto, wait}
var buses: Array = []  # agentit: {node, body, slot, s, v, state, dwell, door, honk, blocked_t, called}
var _rng := RandomNumberGenerator.new()
var _hall_z := 12.3
var _isl_z := 20.7


## hall_z = hallin laiturien pysähtymislinja (bussin keskilinja), isl_z = saarekkeen; ground_fn ja player_fn kuten yllä.
## henki (valinn.): odotetaan ennen jokaista bussia, jottei vaiheittainen rakennus pysähdy (kajaani.gd _henki).
func setup(hall_z: float, isl_z: float, ground_fn: Callable, player_fn: Callable, henki := Callable()) -> void:
	_hall_z = hall_z
	_isl_z = isl_z
	ground = ground_fn
	player = player_fn
	_rng.seed = 1968
	# Laiturinumerot kajaani.gd:n tolpista: hallin tolpat x = -28 + 8k, saarekkeen x = -24 + 10k. Bussin etuovi
	# (LinjaAuto.DOOR_FRONT keskeltä keulaan päin) pysähtyy tolpan kohdalle.
	var door := -LinjaAuto.DOOR_FRONT - 0.4
	_add_slot("L1", _hall_route(-28.0 + door), Vector2(-28.0 + door, hall_z), false)
	_add_slot("L3", _hall_route(-12.0 + door), Vector2(-12.0 + door, hall_z), true)
	_add_slot("L5", _isl_route(-24.0 - door), Vector2(-24.0 - door, isl_z), true)
	_add_slot("L7", _isl_route(-4.0 - door), Vector2(-4.0 - door, isl_z), true)
	# Aloitustilanne: kolme bussia jo laitureissa eri vaiheissa.
	for id: String in ["L3", "L5", "L7"]:
		if henki.is_valid():
			await henki.call("bussi " + id)
		var a := _spawn(id, DESTS[_rng.randi_range(0, DESTS.size() - 1)], _rng.randi_range(0, LinjaAuto.LIVERIES.size() - 1))
		a.s = slots[id].stop_s
		a.state = "stop"
		a.door = 1.0
		a.dwell = _rng.randf_range(15.0, 90.0)
		_place(a)


## Hallin laituri: Lönnrotinkadun itäinen ajorata etelään (-Z), oikealle Sammonkadulle (+X), hallin itäpään ohi pihalle
## (+Z) ja oikealle laiturilinjaa länteen (-X) pysähdykseen; sitten ajoliittymästä Lönnrotinkadun läntiselle ajoradalle.
func _hall_route(stop_x: float) -> PackedVector2Array:
	var z := _hall_z
	var pts := PackedVector2Array([Vector2(-54.2, 150.0), Vector2(-54.4, 137.2), Vector2(-54.9, 110.8), Vector2(-52.5, 100.3),
		Vector2(-50.9, 94.8), Vector2(-49.9, 79.3), Vector2(-49.2, 67.0), Vector2(-47.4, 55.2), Vector2(-48.1, 20.3),
		Vector2(-49.4, -6.0), Vector2(-46.5, -13.5), Vector2(-40.0, -15.8), Vector2(-12.0, -16.4), Vector2(30.0, -16.6),
		Vector2(38.0, -15.6), Vector2(42.5, -10.0), Vector2(43.5, -1.0), Vector2(41.5, 7.0), Vector2(35.0, z - 0.2),
		Vector2(24.0, z)])
	var x := 24.0 - 6.0
	while x > stop_x + 3.0:
		pts.append(Vector2(x, z))
		x -= 6.0
	pts.append(Vector2(stop_x, z))
	pts.append_array(PackedVector2Array([Vector2(minf(stop_x - 8.0, -34.0), z), Vector2(-40.0, z + 2.6), Vector2(-46.0, 18.6),
		Vector2(-53.0, 20.6), Vector2(-58.6, 24.5), Vector2(-59.4, 36.0)]))
	pts.append_array(_west_tail())
	return pts


## Saarekkeen laituri: Lönnrotinkadun itäinen ajorata etelään, oikealle ajoliittymästä pihalle (+X) pysähdykseen; sitten
## hallin itäpään ohi Sammonkadulle (-Z), vasemmalle Sammonkatua länteen ja vasemmalle Lönnrotinkadun läntiselle ajoradalle.
func _isl_route(stop_x: float) -> PackedVector2Array:
	var z := _isl_z
	var pts := PackedVector2Array([Vector2(-54.2, 150.0), Vector2(-54.4, 137.2), Vector2(-54.9, 110.8), Vector2(-52.5, 100.3),
		Vector2(-50.9, 94.8), Vector2(-49.9, 79.3), Vector2(-49.2, 67.0), Vector2(-47.4, 55.2), Vector2(-47.6, 36.0),
		Vector2(-46.0, 27.0), Vector2(-40.5, z + 0.6), Vector2(-34.0, z)])
	var x := -34.0 + 6.0
	while x < stop_x - 3.0:
		pts.append(Vector2(x, z))
		x += 6.0
	pts.append(Vector2(stop_x, z))
	pts.append_array(PackedVector2Array([Vector2(maxf(stop_x + 8.0, 14.0), z), Vector2(30.0, z - 0.4), Vector2(42.0, z - 3.0),
		Vector2(47.5, 11.0), Vector2(48.0, 0.0), Vector2(47.0, -11.0), Vector2(42.0, -17.5), Vector2(34.0, -19.2), Vector2(-12.0, -19.3),
		Vector2(-44.0, -19.0), Vector2(-54.5, -19.5), Vector2(-60.2, -13.0), Vector2(-60.6, 8.0), Vector2(-60.5, 36.0)]))
	pts.append_array(_west_tail())
	return pts


## Lönnrotinkadun läntinen ajorata pohjoiseen (+Z) Sotkamontien liittymän ohi kartan sisään piiloon.
func _west_tail() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-59.3, 52.3), Vector2(-59.6, 69.2), Vector2(-60.0, 93.3), Vector2(-57.6, 110.8),
		Vector2(-57.4, 137.2), Vector2(-57.2, 150.0)])


func _add_slot(id: String, ctrl: PackedVector2Array, stop: Vector2, auto: bool) -> void:
	var pts := _spline(ctrl, 1.0)
	var cum := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		cum.append(cum[i - 1] + pts[i].distance_to(pts[i - 1]))
	var best := 0
	var bd := INF
	for i in pts.size():
		var d := pts[i].distance_to(stop)
		if d < bd:
			bd = d
			best = i
	slots[id] = {"id": id, "pts": pts, "cum": cum, "stop_s": cum[best], "bus": null, "auto": auto,
		"wait": _rng.randf_range(10.0, 40.0)}


## Catmull-Rom-käyrä ohjauspisteiden kautta n. step metrin välein (päätepisteet monistetaan).
static func _spline(ctrl: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := ctrl.size()
	for i in n - 1:
		var p0 := ctrl[maxi(i - 1, 0)]
		var p1 := ctrl[i]
		var p2 := ctrl[i + 1]
		var p3 := ctrl[mini(i + 2, n - 1)]
		var k := maxi(int(ceil(p1.distance_to(p2) / step)), 1)
		for j in k:
			var t := float(j) / k
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(ctrl[n - 1])
	return out


## Piste reitillä kaarenpituudella s.
func _at(sl: Dictionary, s: float) -> Vector2:
	var cum: PackedFloat32Array = sl.cum
	var pts: PackedVector2Array = sl.pts
	s = clampf(s, 0.0, cum[cum.size() - 1])
	var i := cum.bsearch(s)
	if i <= 0:
		return pts[0]
	if i >= pts.size():
		return pts[pts.size() - 1]
	var seg := cum[i] - cum[i - 1]
	return pts[i - 1].lerp(pts[i], (s - cum[i - 1]) / maxf(seg, 0.001))


func _spawn(id: String, dest: String, livery: int) -> Dictionary:
	var lv: Array = LinjaAuto.LIVERIES[livery % LinjaAuto.LIVERIES.size()]
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.name = "Bussi_" + id
	add_child(body)
	body.add_child(B.box_shape(Vector3(LinjaAuto.WIDTH, 3.1, LinjaAuto.LENGTH), Vector3(0, 1.75, 0)))
	var node := LinjaAuto.build(body, lv[0], lv[1], lv[2], dest, "%s-%d" % [["KAJ", "KAJ", "OUA", "KUH"][livery % 4], 100 + _rng.randi_range(0, 899)])
	var a := {"node": node, "body": body, "slot": id, "s": 0.0, "v": 0.0, "state": "in", "dwell": 0.0, "door": 0.0, "honk": 0.0,
		"blocked_t": 0.0, "called": false, "dest": dest, "engine": Moottori.silmukka(node, "bussi", -6.0)}
	slots[id].bus = a
	buses.append(a)
	return a


## Kutsuttu vuoro (main.gd): bussi tulee laituriin id ja odottaa ovet auki, kunnes depart() tai dwell loppuu.
func call_bus(id: String, dest: String, dwell := 120.0) -> void:
	var sl: Dictionary = slots[id]
	if sl.bus != null:
		_despawn(sl.bus)
	var a := _spawn(id, dest, 0)
	a.s = maxf(float(sl.stop_s) - CALL_BEFORE, 0.0)
	a.v = YARD_V
	a.called = true
	a.dwell = dwell
	_place(a)


## Bussi laiturissa heti, ovet auki (pelaaja tuli bussilla Kajaaniin): lähtee dwell sekunnin kuluttua.
func park_now(id: String, dest: String, dwell := 20.0) -> void:
	var sl: Dictionary = slots[id]
	if sl.bus != null:
		_despawn(sl.bus)
	var a := _spawn(id, dest, 0)
	a.s = sl.stop_s
	a.state = "stop"
	a.door = 1.0
	a.dwell = dwell
	a.called = true
	_place(a)


## Välianimaation saapumiskuva (matkakohtaus.gd): bussi ajaa laituriin id, pysähdykseen on matka metriä. Muut laiturit
## tyhjenevät bussin reitiltä. Palauttaa pysähtymispaikan (tämän kehyksen xz).
func saavu(id: String, dest: String, matka: float) -> Vector2:
	for o: Dictionary in buses.duplicate():
		var l: Vector2 = _at(slots[o.slot], o.s)
		if o.slot != id and absf(l.y - _at(slots[id], slots[id].stop_s).y) < 3.5:  # sama kaista: laituri 3:n bussi olisi tiellä
			slots[o.slot].wait = 40.0
			_despawn(o)
	call_bus(id, dest, 60.0)
	var a: Dictionary = slots[id].bus
	a.s = maxf(float(slots[id].stop_s) - matka, 0.0)
	_place(a)
	return _at(slots[id], slots[id].stop_s)


## Seisooko laiturissa id bussi ovet auki (nousu mahdollinen).
func boarding(id: String) -> bool:
	var a = slots[id].bus
	return a != null and a.state == "stop" and float(a.door) >= 1.0


## Lähteekö tai lähtikö kutsuttu bussi jo (ei enää laiturissa).
func gone(id: String) -> bool:
	var a = slots[id].bus
	return a == null or a.state in ["out", "closing"]


## Etuoven edusta (maassa) tässä kehyksessä: nousukohta.
func door_point(id: String) -> Vector3:
	var sl: Dictionary = slots[id]
	var s: float = sl.stop_s
	var p := _at(sl, s)
	var d := (_at(sl, s + 2.0) - _at(sl, s - 2.0)).normalized()
	var right := Vector2(-d.y, d.x)  # ajosuunnasta oikealle (ovet)
	var q := p + d * (-LinjaAuto.DOOR_FRONT) + right * (LinjaAuto.WIDTH / 2.0 + 0.9)
	return Vector3(q.x, ground.call(q.x, q.y), q.y)


## Laiturissa seisova bussi lähtee heti (ovet kiinni ja liikkeelle).
func depart(id: String) -> void:
	var a = slots[id].bus
	if a != null and a.state == "stop":
		a.dwell = 0.0


func _despawn(a: Dictionary) -> void:
	if slots[a.slot].bus == a:
		slots[a.slot].bus = null
	buses.erase(a)
	(a.body as Node).queue_free()


func _process(delta: float) -> void:
	# Piilotettu asema ei hurise: 3D-soitin soisi näkymättömänäkin.
	for a: Dictionary in buses:
		(a.engine as AudioStreamPlayer3D).stream_paused = not is_visible_in_tree()
	if not is_visible_in_tree():
		return
	for id: String in slots:
		var sl: Dictionary = slots[id]
		if sl.auto and sl.bus == null and not night:
			sl.wait -= delta
			if sl.wait <= 0.0:
				sl.wait = _rng.randf_range(25.0, 80.0)
				_spawn(id, DESTS[_rng.randi_range(0, DESTS.size() - 1)], _rng.randi_range(0, LinjaAuto.LIVERIES.size() - 1))
				_place(sl.bus)
	var pp: Vector3 = player.call() if player.is_valid() else Vector3.INF
	for a: Dictionary in buses.duplicate():
		_step(a, delta, pp)


func _step(a: Dictionary, delta: float, pp: Vector3) -> void:
	var sl: Dictionary = slots[a.slot]
	var end: float = (sl.cum as PackedFloat32Array)[(sl.cum as PackedFloat32Array).size() - 1]
	a.honk = maxf(float(a.honk) - delta, 0.0)
	match a.state:
		"stop":
			a.door = minf(float(a.door) + delta / DOOR_T, 1.0)
			a.dwell = float(a.dwell) - delta
			if a.dwell <= 0.0:
				a.state = "closing"
				Sfx.play_on(a.node, "whoosh", -10.0, 0.6)
			LinjaAuto.set_doors(a.node, a.door)
			Moottori.aja(a.engine, 0.0, 0.0, delta)
			return
		"closing":
			a.door = maxf(float(a.door) - delta / DOOR_T, 0.0)
			LinjaAuto.set_doors(a.node, a.door)
			if a.door <= 0.0:
				a.state = "out"
			return
	var target: float = float(sl.stop_s) if a.state == "in" else end
	var dist := target - float(a.s)
	var here := _at(sl, a.s)
	var vmax := STREET_V if _on_street(here) else YARD_V
	var turn := _heading(sl, float(a.s) + 4.0).angle_to(_heading(sl, float(a.s) + 12.0))
	if absf(turn) > 0.35:
		vmax = minf(vmax, TURN_V)
	var want := minf(vmax, sqrt(2.0 * DEC * maxf(dist, 0.0)))
	var block := _blocked(a, pp)
	if block != "":
		want = 0.0
		a.blocked_t = float(a.blocked_t) + delta
		if block == "player" and a.honk <= 0.0:
			a.honk = 4.0
			Sfx.play_on(a.node, "torvi", 0.0, 0.85)
	else:
		a.blocked_t = 0.0
	var rate := ACC if want > a.v else (BRAKE if block != "" else DEC)
	a.v = move_toward(float(a.v), want, rate * delta)
	a.s = float(a.s) + float(a.v) * delta
	Moottori.aja(a.engine, a.v, 1.0 if want > a.v else 0.0, delta)
	LinjaAuto.roll(a.node, a.s)
	_place(a)
	if a.state == "in" and dist < 0.15 and a.v < 0.3:
		a.s = target
		a.v = 0.0
		a.state = "stop"
		if not a.called:
			a.dwell = _rng.randf_range(35.0, 90.0)
		Sfx.play_on(a.node, "whoosh", -10.0, 0.5)
		_place(a)
	elif a.state == "out" and float(a.s) >= end - 0.5:
		_despawn(a)


## Ajosuunta reitillä kohdassa s.
func _heading(sl: Dictionary, s: float) -> Vector2:
	return (_at(sl, s + 1.5) - _at(sl, s - 1.5)).normalized()


## Kadulla (pihan ulkopuolella): pihan rajat leivotusta pihasta (kajaani.py bus_station yard) tässä kehyksessä.
func _on_street(p: Vector2) -> bool:
	return p.x < -38.0 or p.y < -9.0 or p.y > 58.0


## Edessä toinen bussi tai pelaaja: "bus", "player" tai "". Kaksi toisiaan odottavaa: pienempi indeksi pääsee ensin,
## ja 10 s seisonut ajaa lopulta joka tapauksessa (ei lukkiutumista risteyksessä).
func _blocked(a: Dictionary, pp: Vector3) -> String:
	if float(a.blocked_t) > 10.0:
		return ""
	var sl: Dictionary = slots[a.slot]
	var ahead: Array[Vector2] = []
	for k in 4:
		ahead.append(_at(sl, float(a.s) + 7.0 + k * 2.5))
	if pp != Vector3.INF:
		var p2 := Vector2(pp.x, pp.z)
		for q in ahead.slice(0, 3):
			if q.distance_to(p2) < 1.9:
				return "player"
	var me := buses.find(a)
	for o: Dictionary in buses:
		if o == a:
			continue
		var t: Transform3D = (o.body as Node3D).transform
		var inv := t.affine_inverse()
		for q in ahead:
			var l := inv * Vector3(q.x, t.origin.y, q.y)
			if absf(l.x) < LinjaAuto.WIDTH / 2.0 + 0.6 and absf(l.z) < LinjaAuto.LENGTH / 2.0 + 0.8:
				if o.state in ["in", "out"] and _sees(o, a) and buses.find(o) > me:
					continue  # molemmat odottaisivat toisiaan: tämä ajaa ensin
				return "bus"
	return ""


## Näkeekö bussi o bussin a edessään (sama testi kuin _blocked ilman pelaajaa ja ajastinta).
func _sees(o: Dictionary, a: Dictionary) -> bool:
	var sl: Dictionary = slots[o.slot]
	var t: Transform3D = (a.body as Node3D).transform
	var inv := t.affine_inverse()
	for k in 4:
		var q := _at(sl, float(o.s) + 7.0 + k * 2.5)
		var l := inv * Vector3(q.x, t.origin.y, q.y)
		if absf(l.x) < LinjaAuto.WIDTH / 2.0 + 0.6 and absf(l.z) < LinjaAuto.LENGTH / 2.0 + 0.8:
			return true
	return false


## Bussi paikalleen: keskipiste reitillä, suunta akselivälin päistä (keula -Z), kallistus maan mukaan.
func _place(a: Dictionary) -> void:
	var sl: Dictionary = slots[a.slot]
	var s: float = a.s
	var f := _at(sl, s + 3.0)
	var r := _at(sl, s - 3.0)
	var c := _at(sl, s)
	var dir := (f - r).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2(0, -1)
	var yf: float = ground.call(f.x, f.y)
	var yr: float = ground.call(r.x, r.y)
	var body: Node3D = a.body
	body.position = Vector3(c.x, (yf + yr) / 2.0, c.y)
	body.rotation = Vector3(atan2(yf - yr, f.distance_to(r)), B.yaw_to(Vector3(dir.x, 0, dir.y)), 0)
