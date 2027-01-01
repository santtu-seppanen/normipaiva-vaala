extends RefCounted
## Kaksipuolisten talopintojen (facade, roof, talo_kaksi) kiertosuunta: jos kolmion kierto ja verteksinormaali ovat eri puolilla, Godot kääntää
## normaalin takapinnalla ja esimerkiksi katto valaistaan alta (Vaalan kirkon ja koulun katot olivat tummia ja vihertäviä 1.1.2027 asti).
## Palauttaa vialliset solmut: [solmun polku, varjostin, väärin päin olevaa pintaa m2, koko pinta m2].

const VARJOSTIMET := ["facade.gdshader", "roof.gdshader", "talo_kaksi.gdshader"]
const RAJA := 0.5  # m2


static func tarkista(juuri: Node) -> Array:
	var out: Array = []
	var kehys: Transform3D = (juuri as Node3D).global_transform.affine_inverse()
	for mi: MeshInstance3D in juuri.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.material_override if mi.material_override != null else mi.get_active_material(s)
			if not (m is ShaderMaterial and (m as ShaderMaterial).shader != null):
				continue
			var nimi: String = (m as ShaderMaterial).shader.resource_path.get_file()
			if not VARJOSTIMET.has(nimi):
				continue
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var vaarin := 0.0
			var kaikki := 0.0
			var maara := ind.size() if not ind.is_empty() else v.size()
			var kohdat: Array = []  # suurimmat vialliset kolmiot [ala, paikka juuren kehyksessä, normaali]
			for i in range(0, maara - 2, 3):
				var a := ind[i] if not ind.is_empty() else i
				var b := ind[i + 1] if not ind.is_empty() else i + 1
				var c := ind[i + 2] if not ind.is_empty() else i + 2
				var x := (v[b] - v[a]).cross(v[c] - v[a])
				var ala := x.length() / 2.0
				kaikki += ala
				if x.dot(n[a]) > 0.0:
					vaarin += ala
					if ala > 0.05:
						kohdat.append([snappedf(ala, 0.1), (kehys * mi.global_transform * ((v[a] + v[b] + v[c]) / 3.0)).snappedf(0.1), n[a].snappedf(0.01)])
			if vaarin > RAJA:
				kohdat.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
				out.append([str(juuri.get_path_to(mi)), nimi, vaarin, kaikki, kohdat.slice(0, 5)])
	return out


static func raportti(juuri: Node) -> int:
	var viat := tarkista(juuri)
	for r: Array in viat:
		print("KIERTOSUUNTA väärin: %s (%s) %.0f / %.0f m2, esim. %s" % r)
	print("KIERTOSUUNTA %d solmua väärin päin" % viat.size())
	return viat.size()
