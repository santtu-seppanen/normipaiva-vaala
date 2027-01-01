extends Node3D
## Maaston törmäys (terrain.gd tormays): suorakaiteen muotoisesta korkeusruudukosta tehdyssä törmäyskappaleessa ei ole reikiä.
## Pystysäteet satunnaisiin kohtiin ja ruutujen saumoihin: jokaisen pitää osua pintaan laskettuun korkeuteen. Vertailuna
## yksi suorakaide, josta Jolt tekee kolmioverkon (V-928). Ajo: aja.sh --headless tscn tools/testit/maaston_tormays.tscn

const Terrain := preload("res://scripts/terrain.gd")
const SATEITA := 60000
const RUUTU := 4.0

var h := PackedFloat32Array()


func _ready() -> void:
	for koko: Vector2i in [Vector2i(420, 250), Vector2i(180, 430), Vector2i(200, 200)]:
		await _kokeile(koko.x, koko.y)
	get_tree().quit()


func _kokeile(w: int, d: int) -> void:
	var kohina := FastNoiseLite.new()
	kohina.frequency = 0.02
	h.resize(w * d)
	for j in d:
		for i in w:
			h[j * w + i] = kohina.get_noise_2d(i, j) * 30.0
	var x0 := -310.0
	var z0 := 95.0
	var nyt: StaticBody3D = Terrain.tormays(h, w, d, RUUTU, x0, z0)
	var ohi := await _sateet(nyt, w, d, x0, z0)
	var yksi := StaticBody3D.new()
	yksi.collision_layer = Terrain.COLLISION_LAYER
	yksi.position = Vector3(x0 + (w - 1) * RUUTU * 0.5, 0.0, z0 + (d - 1) * RUUTU * 0.5)
	yksi.add_child(Terrain._korkeuskentta(h, w, d, RUUTU))
	var ennen := await _sateet(yksi, w, d, x0, z0)
	print("TORMAYS %d x %d: ohi tai väärällä korkeudella %d / %d, yhtenä suorakaiteena %d" % [w, d, ohi, SATEITA, ennen])
	if ohi > 0:
		print("TESTI VIKA maaston törmäyksessä on reikiä: %d x %d, %d sädettä" % [w, d, ohi])


func _sateet(body: StaticBody3D, w: int, d: int, x0: float, z0: float) -> int:
	add_child(body)
	for i in 3:
		await get_tree().physics_frame
	var tila := get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ohi := 0
	for k in SATEITA:
		var u := rng.randf_range(0.01, w - 1.01)
		var v := rng.randf_range(0.01, d - 1.01)
		match k % 4:  # puolet saumoihin: ruudun reuna x- tai z-suunnassa ja lävistäjä
			1:
				u = clampf(roundf(u), 1.0, w - 2.0)
			2:
				v = clampf(roundf(v), 1.0, d - 2.0)
			3:
				v = clampf(floorf(v) + fposmod(u, 1.0), 0.01, d - 1.01)
		var q := PhysicsRayQueryParameters3D.create(Vector3(x0 + u * RUUTU, 100, z0 + v * RUUTU), Vector3(x0 + u * RUUTU, -100, z0 + v * RUUTU), Terrain.COLLISION_LAYER)
		var osuma := tila.intersect_ray(q)
		if osuma.is_empty() or absf(osuma.position.y - _pinta(u, v, w)) > 0.6:
			ohi += 1
	body.free()
	return ohi


## Ruudun neljän kulman korkeudesta painotettu: kolmiojako poikkeaa tästä enintään muutaman kymmenen senttiä.
func _pinta(u: float, v: float, w: int) -> float:
	var i := int(u)
	var j := int(v)
	return lerpf(lerpf(h[j * w + i], h[j * w + i + 1], u - i), lerpf(h[(j + 1) * w + i], h[(j + 1) * w + i + 1], u - i), v - j)
