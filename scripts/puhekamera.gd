extends RefCounted
## Keskustelun oma kamera ulkona (V-627, #382): puhuja ja pelaaja samaan kuvaan pelaajan olan takaa, päät puhelaatikon
## yläpuolelle, eikä väliin jää tolppaa, kaidetta tai puuta. Paikka haetaan pienestä joukosta kulmia ja etäisyyksiä: fysiikka-
## säteet löytävät seinät ja rungot, piirtopalvelimen säde esineet, joilla ei ole törmäystä (kaiteet, penkit). Jos puhujaa ei
## saa näkyviin mistään, kuva jää kävelijän kameralle. main.gd avaa (_talk_open), päivittää (_talk_watch) ja sulkee (_talk_end).

const FOV := 42.0
const KULMAT := [55.0, -55.0, 70.0, -70.0, 42.0, -42.0, 88.0, -88.0, 110.0, -110.0]  # pelaajan suunnasta puhujasta katsoen
const MATKAT := [2.9, 3.5, 2.4, 4.3]
const KORKEUDET := [0.1, 0.55]
const YLA := 26.0  # px ruudun yläreunasta
const PIENI := 7.0  # m: tätä isommat verkot (maasto, talon kuori) jätetään törmäyssäteille

var cam: Camera3D
var _paa: Vector3  # puhujan pää
var _oma: Vector3  # pelaajan pää
var _ylin := 0.0  # puhelaatikon yläreuna, johon kuva on sovitettu
var tulos := {}  # testille: kulma, matka, esteet


static func paa(n: Node3D) -> Vector3:
	if n.has_method("bone_position") and n.get("skeleton") != null:
		return n.to_global(n.bone_position("Head")) + Vector3(0, 0.08, 0)
	for ominaisuus in ["_body", "_rider"]:
		var k = n.get(ominaisuus)
		if k is Node3D and k.has_method("bone_position"):
			return paa(k)
	return n.global_position + Vector3(0, 1.6, 0)


## true = kamera löytyi ja on käytössä. ylin = puhelaatikon yläreuna (px).
func avaa(isanta: Node3D, puhuja: Node3D, pelaaja: Node3D, ylin: float) -> bool:
	_paa = paa(puhuja)
	_oma = paa(pelaaja)
	var vali := _oma - _paa
	vali.y = 0.0
	if vali.length() < 0.4 or vali.length() > 6.8:
		return false
	cam = Camera3D.new()
	cam.fov = FOV
	cam.near = 0.1
	cam.far = Settings.view_far()
	isanta.add_child(cam)
	var maailma := isanta.get_world_3d()
	var omat := _verkot(puhuja)
	omat.merge(_verkot(pelaaja))
	var rids: Array[RID] = []
	for n: Node3D in [puhuja, pelaaja, puhuja.get_parent()]:
		if n is CollisionObject3D:
			rids.append((n as CollisionObject3D).get_rid())
	var vp := isanta.get_viewport().get_visible_rect().size
	var paras := INF
	var paikka := Vector3.ZERO
	var keski := _paa.lerp(_oma, 0.42)
	for i in KULMAT.size():
		for j in MATKAT.size():
			for h: float in KORKEUDET:
				var p := keski + vali.normalized().rotated(Vector3.UP, deg_to_rad(KULMAT[i])) * (float(MATKAT[j]) + vali.length() * 0.35) + Vector3(0, h, 0)
				var pisteet := i * 0.35 + j * 0.3 + h * 0.5
				var e := _esteet(maailma, p, omat, rids)
				if e.x > 0:
					continue  # puhujan pää tai kamera itse on peitossa
				pisteet += e.y * 1.6
				_aseta(p, ylin, vp)
				var a := cam.unproject_position(_paa)
				var b := cam.unproject_position(_oma)
				if cam.is_position_behind(_oma) or absf(a.x - b.x) < vp.x * 0.13:
					pisteet += 4.0  # pelaaja puhujan edessä
				for q: Vector2 in [a, b]:
					if q.x < vp.x * 0.1 or q.x > vp.x * 0.9 or q.y < YLA:
						pisteet += 3.0
				if pisteet < paras:
					paras = pisteet
					paikka = p
					tulos = {"kulma": KULMAT[i], "matka": MATKAT[j], "esteet": e.y, "pisteet": pisteet}
	if paras == INF:
		cam.queue_free()
		cam = null
		return false
	_ylin = ylin
	_aseta(paikka, ylin, vp)
	cam.current = true
	return true


## Puhelaatikko kasvoi tai kutistui (uusi vastaus): sama paikka, uusi kallistus.
func paivita(ylin: float) -> void:
	if cam == null or not is_instance_valid(cam) or absf(ylin - _ylin) < 24.0:
		return
	_ylin = ylin
	_aseta(cam.global_position, ylin, cam.get_viewport().get_visible_rect().size)


## Kamera paikkaan p niin, että päiden väli on puhelaatikon yläpuolisen kaistan yläosassa.
func _aseta(p: Vector3, ylin: float, vp: Vector2) -> void:
	var kohde := _paa.lerp(_oma, 0.42)
	cam.look_at_from_position(p, kohde)
	var focal := vp.y / 2.0 / tan(deg_to_rad(FOV) / 2.0)
	var y := YLA + maxf(ylin - YLA, 60.0) * 0.4
	cam.rotate_object_local(Vector3.RIGHT, -atan((vp.y / 2.0 - y) / focal))
	# Istuva tai lyhyt puhuja (Kaisuan isäntä penkillä) jäi laatikon alle: hänen leukansa vähintään laatikon yläreunan yläpuolelle.
	var leuka := cam.unproject_position(_paa - Vector3(0, 0.3, 0)).y
	if leuka > ylin - 8.0:
		cam.rotate_object_local(Vector3.RIGHT, -atan((leuka - ylin + 8.0) / focal))


## [estyykö puhujan pää (tai kamera on esteen sisällä), kevyiden esteiden määrä].
func _esteet(maailma: World3D, p: Vector3, omat: Dictionary, rids: Array[RID]) -> Vector2i:
	var tila := maailma.direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.exclude = rids
	q.hit_from_inside = true
	var kevyet := 0
	var sivu := (p - _paa).cross(Vector3.UP).normalized() * 0.24  # hartioiden reunat: kapea tolppa ei saa leikata puhujaa
	var rinta := _paa - Vector3(0, 0.4, 0)
	for k: Array in [[_paa, true], [rinta, false], [rinta + sivu, false], [rinta - sivu, false], [_oma, false]]:
		q.from = p
		q.to = p.lerp(k[0], 0.94)
		if not tila.intersect_ray(q).is_empty():
			if k[1]:
				return Vector2i(1, 0)
			kevyet += 1
		for id in RenderingServer.instances_cull_ray(p, k[0], maailma.scenario):
			var o := instance_from_id(id)
			if omat.has(id) or not (o is GeometryInstance3D) or not (o as Node3D).is_visible_in_tree() or o is GPUParticles3D or o is CPUParticles3D or o is Label3D:
				continue
			var koko: Vector3 = (o as GeometryInstance3D).get_aabb().size
			if maxf(koko.x, maxf(koko.y, koko.z)) < PIENI and koko.length() > 0.15:
				kevyet += 1
	return Vector2i(0, kevyet)


static func _verkot(n: Node3D) -> Dictionary:
	var r := {}
	for m in n.find_children("*", "GeometryInstance3D", true, false):
		r[m.get_instance_id()] = true
	return r


func sulje() -> void:
	if cam != null and is_instance_valid(cam):
		cam.queue_free()
	cam = null
