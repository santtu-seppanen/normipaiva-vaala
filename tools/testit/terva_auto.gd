extends RefCounted
## Savusaunan tervaus (scripts/terva_game.gd) loppuun pelin omilla toiminnoilla: harja tähdätään hirsi kerrallaan, vedetään
## seinän päästä päähän rauhallisella vauhdilla, kastetaan kuivana, ja valumat vedetään auki. Testikohtauksille ja läpipeluulle.

const VETO := 0.95  # m/s
const Kalvo := preload("res://scripts/tervakalvo.gd")


## Tähtäin seinän kohtaan p yhdellä kertaa (kävely mukana, jos kohta on kaukana).
static func tahtaa(g: Node3D, p: Vector2) -> void:
	g.kulje = clampf(p.x, -g.REUNA, g.REUNA)
	var a: Vector2 = g.suunta(p)
	g._yaw = a.x
	g._pitch = a.y


static func odota(g: Node3D, s: float) -> void:
	var t0: float = g._t
	while is_instance_valid(g) and not g._done and g._t - t0 < s:
		await g.get_tree().process_frame


## Harja kohtaan p nappi ylhäällä: kävellään viereen ja odotetaan, että harja on siellä.
static func siirry(g: Node3D, p: Vector2) -> void:
	g.pohjassa = false
	var t0: float = g._t
	while is_instance_valid(g) and not g._done and g._t - t0 < 5.0:
		tahtaa(g, p)
		if absf(g._kulku - g.kulje) < 0.03 and g._p.distance_to(g._rajaa(p)) < 0.03:
			return
		await g.get_tree().process_frame


static func kasta(g: Node3D) -> void:
	g.pohjassa = false
	g._alt_action()
	while is_instance_valid(g) and not g._done and g._kasto_t >= 0.0:
		await g.get_tree().process_frame


## Veto a -> b vauhdilla v nappi pohjassa. Kuiva harja kastetaan matkalla (jos kasta_kuiva).
static func veda(g: Node3D, a: Vector2, b: Vector2, v := VETO, kasta_kuiva := true) -> void:
	await siirry(g, a)
	var s := 0.0
	var pituus := a.distance_to(b)
	while is_instance_valid(g) and not g._done and g._loppu < 0.0 and s < pituus:
		if kasta_kuiva and g._kuorma < 0.3:
			await kasta(g)
			await siirry(g, a.lerp(b, maxf(0.0, s - 0.1) / pituus))
		g.pohjassa = true
		if g._kosketus > 0.8:
			s += v * g.get_process_delta_time()
		tahtaa(g, a.lerp(b, minf(s / pituus, 1.0)))
		await g.get_tree().process_frame
	if is_instance_valid(g):
		g.pohjassa = false


## Seinä valmiiksi tervatuksi korkeuden y yläpuolelta ilman peliä (testi jatkaa kesken jääneestä seinästä).
static func esitayta(k: RefCounted, y: float) -> void:
	var r: float = Kalvo.ALUE.end.y - 0.04
	while r > y:
		for i in 90:
			k.sivele(Vector2(Kalvo.ALUE.position.x + (i + 0.5) * Kalvo.ALUE.size.x / 90.0, r), 0.9, 1.0, 0.033)
		r -= 0.08
	k.paivita()


## Paljain vaakarivi: [korkeus, alku, loppu] rivistä, jossa on eniten tervaamatta, tai tyhjä.
static func paljain(g: Node3D) -> Array:
	var k: RefCounted = g.kalvo
	var paras: Array = []
	var eniten := 0
	for r in 24:
		var y: float = Kalvo.ALUE.position.y + 0.07 + r * (Kalvo.ALUE.size.y - 0.135) / 23.0
		var n := 0
		var x0 := INF
		var x1 := -INF
		for i in 68:
			var x: float = Kalvo.ALUE.position.x + (i + 0.5) * 0.04
			for dy: float in [-0.055, 0.0, 0.055]:
				if k.lue(Vector2(x, y + dy)) < Kalvo.PEITTAA:
					n += 1
					x0 = minf(x0, x)
					x1 = maxf(x1, x)
		if n > eniten:
			eniten = n
			paras = [y, x0 - 0.04, x1 + 0.04]
	return paras


## Koko seinä. valissa(nimi) kutsutaan (ja odotetaan) kuvia varten. true = peli valmistui.
static func pelaa(g: Node3D, valissa := Callable()) -> bool:
	g.set_meta("testi", true)
	while is_instance_valid(g) and g._kasto_t >= 0.0:
		await g.get_tree().process_frame
	var a := Kalvo.ALUE
	var n := 13
	for r in n:
		if not is_instance_valid(g) or g._loppu >= 0.0:
			break
		var y: float = a.end.y - 0.07 - r * (a.size.y - 0.14) / (n - 1)
		var oikealta := r % 2 == 0
		var x0: float = a.end.x if oikealta else a.position.x
		await veda(g, Vector2(x0, y), Vector2(-x0, y))
		if valissa.is_valid():
			await valissa.call("rivi_%d" % r)
	for kierros in 30:
		if not is_instance_valid(g) or g._done or g._loppu >= 0.0:
			break
		if not g.kalvo.valumat.is_empty():
			var v: Dictionary = g.kalvo.valumat[0]
			await veda(g, Vector2(v.x, v.y0 + 0.05), Vector2(v.x, v.y - 0.06), 0.6, false)
			continue
		var p := paljain(g)
		if p.is_empty():
			await odota(g, 0.3)
			continue
		await veda(g, Vector2(p[1], p[0]), Vector2(p[2], p[0]))
	if is_instance_valid(g):
		g.pohjassa = false
	return is_instance_valid(g) and g._loppu >= 0.0
