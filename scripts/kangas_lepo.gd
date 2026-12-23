extends RefCounted
## Kankaan kuosi pysyy kiinni kankaassa (V-572). Godot taivuttaa verkon ennen varjostimen vertex()-funktiota, joten VERTEX ja
## NORMAL ovat siellä jo asennon mukaisia: istuvan reiden raidat ja flanellin ruudut laskettiin väärästä suunnasta ja
## levisivät läikiksi. Paidan ja housujen lepoasennon paikka ja normaali tallennetaan verkkoon (CUSTOM2.xyz ja CUSTOM3.xyz,
## CUSTOM2.w = 1), ja mpfb_cloth.gdshader laskee kuosin niistä. CUSTOM3.w = kuinka ulkosivulla piste on raajan akseliin
## nähden (1 = ulkosivu, -1 = sisäsivu): sivuraidat piirretään vain ulkosivulle.
## Lepoasento on T-asento: jalat pystyssä, kädet ±X-suuntaan, kämmenet alas, joten hihan ulkosivu on ylhäällä.

const Lukko := preload("res://scripts/lukko.gd")
const MUOTO := (Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)

static var _verkot := {}


## Korvaa paidan tai housujen verkon kopiolla, jossa on lepoasento, ja asettaa raidan akselin materiaaliin.
static func lisaa(mi: MeshInstance3D, sk: Skeleton3D, hiha: bool) -> void:
	var src := mi.mesh as ArrayMesh
	var sm := mi.material_override as ShaderMaterial
	if src == null or sm == null:
		return
	var a := sk.get_bone_global_rest(sk.find_bone("upperarm_l" if hiha else "thigh_l")).origin
	sm.set_shader_parameter("raita_hiha", 1.0 if hiha else 0.0)
	sm.set_shader_parameter("raita_z", a.z)
	var avain := str(src.get_rid())
	if not Lukko.on(_verkot, avain):
		Lukko.aseta(_verkot, avain, [_tee(src, a, hiha), src])  # lähde pidetään elossa: vapautettu RID voisi tulla uudelle verkolle
	mi.mesh = Lukko.hae(_verkot, avain)[0]


static func _tee(src: ArrayMesh, a: Vector3, hiha: bool) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ulko := PackedFloat32Array()
		ulko.resize(v.size())
		for i in v.size():
			var d := Vector2(v[i].y - a.y, v[i].z - a.z) if hiha else Vector2(absf(v[i].x) - absf(a.x), v[i].z - a.z)
			ulko[i] = d.x / maxf(d.length(), 0.001)
		var muoto := src.surface_get_format(s)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, kanavat(arr, ulko), [], load("res://scripts/character.gd")._source_lods("lepo|%s" % src.get_rid(), src, s, v.size()),
			(muoto & (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))) | MUOTO)
		out.surface_set_material(s, src.surface_get_material(s))
	out.shadow_mesh = src.shadow_mesh
	if src.has_meta("fit_id"):
		out.set_meta("fit_id", src.get_meta("fit_id"))
	return out


## Lisää taulukoihin lepoasennon kanavat (verkon pisteet ovat lepoasennossa).
static func kanavat(arr: Array, ulko := PackedFloat32Array()) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c2 := PackedFloat32Array()
	var c3 := PackedFloat32Array()
	c2.resize(v.size() * 4)
	c3.resize(v.size() * 4)
	for i in v.size():
		for k in 3:
			c2[i * 4 + k] = v[i][k]
			c3[i * 4 + k] = n[i][k]
		c2[i * 4 + 3] = 1.0
		c3[i * 4 + 3] = ulko[i] if not ulko.is_empty() else -1.0
	# RGBA_HALF annetaan tavuina.
	arr[Mesh.ARRAY_CUSTOM2] = _puolikkaat(c2)
	arr[Mesh.ARRAY_CUSTOM3] = _puolikkaat(c3)
	return arr


static func _puolikkaat(a: PackedFloat32Array) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(a.size() * 2)
	for i in a.size():
		b.encode_half(i * 2, a[i])
	return b
