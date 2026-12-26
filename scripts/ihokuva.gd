extends RefCounted
## Kuva hahmon ihossa: pala käden omaa verkkoa (kämmenselkä tai kämmen) samoine luineen ja painoineen, joten kuva taipuu ihon
## mukana eikä leiju sen päällä. Kuvan paikka lasketaan käden tasossa (metreinä): u = pikkusormesta etusormeen, v = ranteesta
## rystysiin. Käyttö: var p := IhoKuva.tee(ch, "_l", 1, 0.034, materiaali); p.keski on kuvan keskikohta käden luun
## avaruudessa, p.ulos ihon suunta siitä ulos ja p.u ja p.v tason akselit. Verkon UV on tason piste metreinä keskeltä.
## Räkäleima (rakaleima_game.gd): leima teinin kädessä, peilikuva omassa kämmenessä ja kopio omassa kämmenselässä.

const Pose := preload("res://scripts/pose.gd")


## puoli +1 = kämmenselkä, -1 = kämmen. sade = palan säde tasossa (m). siirto = keskikohta tasossa keskisormen metakarpaalin
## puolivälistä (u, v). s = hahmon mittakaava. Tyhjä sanakirja, jos hahmolla ei ole käden luita.
static func tee(ch: Node3D, lr: String, puoli: int, sade: float, mat: Material, siirto := Vector2.ZERO) -> Dictionary:
	var ax: Array = Pose.hand_axes(ch, lr)
	var mi: MeshInstance3D = ch.body_mi
	if ax.is_empty() or mi == null or mi.skin == null:
		return {}
	var sk: Skeleton3D = ch.skeleton
	var mitta: float = (ch.model.transform * sk.transform).basis.get_scale().x  # hahmon pituus skaalaa mallin: tason mitat oikeina metreinä
	sade /= mitta
	siirto /= mitta
	var luu := sk.find_bone("hand" + lr)
	var v_aks: Vector3 = ax[0]
	var kammen: Vector3 = ax[1]
	kammen = (kammen - v_aks * kammen.dot(v_aks)).normalized()
	var ulos := -kammen * puoli
	# Etusormen puoli: rystyslinja lepoasennosta.
	var hi := sk.get_bone_global_rest(luu).affine_inverse()
	var r := hi * sk.get_bone_global_rest(sk.find_bone("index_01" + lr)).origin - hi * sk.get_bone_global_rest(sk.find_bone("pinky_01" + lr)).origin
	var u_aks := (r - v_aks * r.dot(v_aks) - kammen * r.dot(kammen)).normalized()
	var rysty := hi * sk.get_bone_global_rest(sk.find_bone("middle_01" + lr)).origin
	var keski := rysty * 0.56 + u_aks * siirto.x + v_aks * siirto.y

	# Verkko lepoasennossa käden luun avaruuteen: bind-asennon käänteismatriisi vie suoraan luun kehykseen.
	var src: Dictionary = Pose._src_arrays(mi)
	if src.is_empty():
		return {}
	var skin := mi.skin
	var kasi_bind := -1
	var omat := {}  # sidokset, jotka kuuluvat käteen (käsi ja sormien tyvet)
	for b in skin.get_bind_count():
		var nm := str(skin.get_bind_name(b))
		if nm == "":
			nm = sk.get_bone_name(skin.get_bind_bone(b))
		if nm == "hand" + lr:
			kasi_bind = b
		if nm.ends_with(lr) and nm.get_slice("_", 0) in ["hand", "lowerarm", "thumb", "index", "middle", "ring", "pinky"]:
			omat[b] = true
	if kasi_bind < 0:
		return {}
	var m := skin.get_bind_pose(kasi_bind)
	var vs: PackedVector3Array = src.vs
	var ns: PackedVector3Array = src.ns
	var bi: PackedInt32Array = src.bi
	var bw: PackedFloat32Array = src.bw
	var per: int = src.per
	var ix: PackedInt32Array = src.ix
	if ix.is_empty():
		ix = PackedInt32Array(range(vs.size()))
	var taso := {}  # kärki -> [piste, kuuluu käteen]
	var piste := func(i: int) -> Array:
		if not taso.has(i):
			var paras := 0
			for k in range(1, per):
				if bw[i * per + k] > bw[i * per + paras]:
					paras = k
			taso[i] = [m * vs[i], omat.has(bi[i * per + paras])]
		return taso[i]
	# Pinnan korkeus keskellä: lähin osuma ulospäin osoittavista kolmioista, jotta keski on ihon pinnassa.
	var kolmiot := PackedInt32Array()
	var pinta := -INF
	for t in range(0, ix.size() - 2, 3):
		var ids := [ix[t], ix[t + 1], ix[t + 2]]
		var p: Array[Vector3] = []
		var ok := true
		for i: int in ids:
			var e: Array = piste.call(i)
			if not e[1]:
				ok = false
				break
			p.append(e[0])
		if not ok:
			continue
		var n := (m.basis * (ns[ids[0]] + ns[ids[1]] + ns[ids[2]])).normalized()
		if n.dot(ulos) < 0.15:
			continue
		var c := (p[0] + p[1] + p[2]) / 3.0 - keski
		var reuna := 0.0
		for q in p:
			reuna = maxf(reuna, Vector2((q - p[0]).dot(u_aks), (q - p[0]).dot(v_aks)).length())
		if Vector2(c.dot(u_aks), c.dot(v_aks)).length() > sade + reuna:
			continue
		kolmiot.append_array(PackedInt32Array(ids))
		var a := Vector2((p[0] - keski).dot(u_aks), (p[0] - keski).dot(v_aks))
		var b := Vector2((p[1] - keski).dot(u_aks), (p[1] - keski).dot(v_aks))
		var d := Vector2((p[2] - keski).dot(u_aks), (p[2] - keski).dot(v_aks))
		if Geometry2D.point_is_inside_triangle(Vector2.ZERO, a, b, d):
			var ala := (b - a).cross(d - a)
			if absf(ala) > 1e-12:
				var w1 := (-a).cross(d - a) / ala
				var w2 := (b - a).cross(-a) / ala
				pinta = maxf(pinta, (p[0] + (p[1] - p[0]) * w1 + (p[2] - p[0]) * w2 - keski).dot(ulos))
	if kolmiot.is_empty():
		return {}
	if pinta > -1.0:
		keski += ulos * pinta

	var uusi := {}
	var ovs := PackedVector3Array()
	var ons := PackedVector3Array()
	var ouv := PackedVector2Array()
	var obi := PackedInt32Array()
	var obw := PackedFloat32Array()
	var oix := PackedInt32Array()
	for i in kolmiot:
		if not uusi.has(i):
			uusi[i] = ovs.size()
			ovs.append(vs[i])
			ons.append(ns[i])
			var q: Vector3 = (taso[i][0] as Vector3) - keski
			ouv.append(Vector2(q.dot(u_aks), q.dot(v_aks)) * mitta)
			for k in per:
				obi.append(bi[i * per + k])
				obw.append(bw[i * per + k])
		oix.append(uusi[i])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = ovs
	arr[Mesh.ARRAY_NORMAL] = ons
	arr[Mesh.ARRAY_TEX_UV] = ouv
	arr[Mesh.ARRAY_BONES] = obi
	arr[Mesh.ARRAY_WEIGHTS] = obw
	arr[Mesh.ARRAY_INDEX] = oix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	var uusi_mi := MeshInstance3D.new()
	uusi_mi.name = "IhoKuva" + lr + ("_s" if puoli > 0 else "_k")
	uusi_mi.mesh = am
	uusi_mi.skin = skin
	uusi_mi.material_override = mat
	uusi_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sk.add_child(uusi_mi)
	uusi_mi.transform = mi.transform
	uusi_mi.skeleton = uusi_mi.get_path_to(sk)
	return {"mi": uusi_mi, "keski": keski, "ulos": ulos, "u": u_aks, "v": v_aks, "luu": "hand" + lr, "s": mitta}


## Kuvan keskikohdan kehys nyt solmun tila avaruudessa: x = u, y = v, z = ihosta ulos (kätisyys ei säily peilikuvakädessä:
## siksi palautetaan pisteet eikä kantaa). [keski, u, v, ulos]
static func kehys(ch: Node3D, p: Dictionary, tila: Node3D) -> Array:
	var sk: Skeleton3D = ch.skeleton
	var t: Transform3D = Pose.rel_xf(sk, tila) * sk.get_bone_global_pose(sk.find_bone(p.luu))
	var b := t.basis.orthonormalized()
	return [t * (p.keski as Vector3), b * (p.u as Vector3), b * (p.v as Vector3), b * (p.ulos as Vector3)]
