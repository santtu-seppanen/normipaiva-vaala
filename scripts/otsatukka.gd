extends RefCounted
## Otsatukka silmien päältä (V-542 a). Lyhyt tukka: MakeHumanin short03 (look "Hair_Buzzed") laskee otsatukan oikean kulmakarvan
## ja silmän päälle, joten puolet kasvojen ilmeestä jäi piiloon. Otsan edessä olevat pisteet puristetaan pystysuunnassa niin,
## että tukka loppuu kulmakarvojen yläpuolelle; ohimot ja korvan edusta jäävät ennalleen.
## Polkkatukka (bob02) roikkuu jakauksesta vinosti oikean silmän yli: kasvojen edessä olevat suortuvat siirretään oikealle
## sivulle, niin että tukka kehystää kasvot kummaltakin puolelta.

const Lukko := preload("res://scripts/lukko.gd")
const RAKO := 0.007  # tukan alareuna kulmakarvojen yläreunan yllä (m, 1,8 m:n hahmo)
const YLA := 0.05  # tästä ylöspäin (kulmakarvoista) tukka ei muutu
const KESKI := 0.05  # täysi nosto tähän asti keskiviivasta
const REUNA := 0.078  # ja ei nostoa tästä ulospäin
const KULMA_LEV := 0.122  # kulmakarvojen leveys, johon mitat suhteutetaan

static var _verkot := {}


## mi = hahmon näkyvä tukka, kulmat = kulmakarvojen verkko (sama luuranko ja avaruus: y ylös, kasvot +Z).
static func sovita(mi: MeshInstance3D, kulmat: MeshInstance3D, polkka := false) -> void:
	if mi.mesh == null or kulmat == null or kulmat.mesh == null:
		return
	var avain := str(mi.mesh.get_rid())
	if not Lukko.on(_verkot, avain):
		Lukko.aseta(_verkot, avain, (_sivulle if polkka else _ylos).call(mi.mesh, kulmat.mesh.get_aabb()))
	mi.mesh = Lukko.hae(_verkot, avain)


static func _ylos(src: Mesh, kb: AABB) -> Mesh:
	var k := kb.size.x / KULMA_LEV
	var hi := kb.end.y + YLA * k
	var raja := kb.end.y + RAKO * k
	var arr := src.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var lo := INF  # otsatukan alin kohta silmien edessä
	for p in v:
		if absf(p.x) < KESKI * k and p.z > kb.position.z:
			lo = minf(lo, p.y)
	if lo >= raja:
		return src
	var kerroin := (hi - raja) / (hi - lo)
	for i in v.size():
		var p := v[i]
		if p.y >= hi or p.z < kb.position.z - 0.03 * k:
			continue
		var w := (1.0 - smoothstep(KESKI * k, REUNA * k, absf(p.x))) * smoothstep(kb.position.z - 0.03 * k, kb.position.z, p.z)
		v[i].y = lerpf(p.y, hi - (hi - p.y) * kerroin, w)
	return _verkko(src, arr, v)


const JAKAUS := -0.03  # jakaus on hahmon vasemmalla puolella (u = etäisyys keskiviivasta oikealle)
const SIVU := 0.056  # suortuvien sisäreuna silmien ja posken kohdalla
const ULKO := 0.088  # tästä ulospäin tukka ei siirry

static func _sivulle(src: Mesh, kb: AABB) -> Mesh:
	var k := kb.size.x / KULMA_LEV
	var arr := src.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var p := v[i]
		var u := -p.x / k
		if u <= JAKAUS or u >= ULKO:
			continue
		# Sisäreuna kulkee jakauksesta (75 mm kulmien yllä) vinosti ohimolle (15 mm kulmien alla).
		var raja := lerpf(SIVU, JAKAUS, smoothstep(-0.015, 0.075, (p.y - kb.end.y) / k))
		var w := smoothstep(kb.position.z - 0.08 * k, kb.position.z - 0.04 * k, p.z)
		var u2 := lerpf(u, raja + (u - JAKAUS) * (ULKO - raja) / (ULKO - JAKAUS), w)
		v[i].x = -u2 * k
		v[i].z = p.z - 6.5 * (u2 * u2 - u * u) * k  # pään kaarevuus: sivulla pinta on taaempana
	return _verkko(src, arr, v)


static func _verkko(src: Mesh, arr: Array, v: PackedVector3Array) -> Mesh:
	arr[Mesh.ARRAY_VERTEX] = v
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (src as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	out.surface_set_material(0, src.surface_get_material(0))
	return out
