extends RefCounted
## Meikki MPFB-hahmolle (look "meikki": {"huulet": Color, "luomi": Color, "kynnet": Color}; Katja, looks.gd).
##
## Maski rungon UV-avaruudessa (r huulet, g luomiväri, b kynnet), jonka ihon varjostin (mpfb_skin.gdshader meikki_*)
## sekoittaa ihon väriin: huulipuna huulten pinnalle (rungon verkon pinta "lips"), tumma savuinen luomiväri silmän
## ympärille (soikio silmän keskipisteestä: ylös kulmakaaren alle, alas ohut rajaus, ulkonurkassa pidempi ja ylempänä) ja
## kynsilakka sormenkynsiin (pinta "fingernails"). Maski on sama kaikille saman ruumiintyypin hahmoille (välimuisti
## rungon verkon metassa); värit tulevat lookista ja värin alfa on voimakkuus (0 = ei meikkiä siinä kohdassa).
const UvMaalaus := preload("res://scripts/uv_maalaus.gd")
const AVAIN := "meikki_v1"
const KOKO := 1024
# Rungon verkon pinnat (tools/blender/luo_hahmot.py): 0 iho, 1 nännit, 2 huulet, 3 sormenkynnet, 4 korvat.
const PINTA_HUULET := 2
const PINTA_KYNNET := 3
const NIMET := ["huulet", "luomi", "kynnet"]


## Meikki hahmon iholle. silmat = silmämunien verkko (MPFB "low-poly"): silmien paikka luetaan siitä.
static func liita(c: Node3D, m: Dictionary, silmat: MeshInstance3D) -> void:
	var body: MeshInstance3D = c.body_mi
	var iho: ShaderMaterial = c.body_mat
	if body == null or body.mesh == null or iho == null or silmat == null or silmat.mesh == null or m.is_empty():
		return
	var maski: ImageTexture = body.mesh.get_meta(AVAIN) if body.mesh.has_meta(AVAIN) else null
	if maski == null:
		maski = _maski(body, silmat)
		if maski == null:
			return
		body.mesh.set_meta(AVAIN, maski)
	iho.set_shader_parameter("meikki_mask", maski)
	for nimi: String in NIMET:
		iho.set_shader_parameter("meikki_" + nimi, m.get(nimi, Color(0.0, 0.0, 0.0, 0.0)))


static func _maski(body: MeshInstance3D, silmat: MeshInstance3D) -> ImageTexture:
	var mesh := body.mesh
	if mesh.get_surface_count() <= PINTA_KYNNET:
		return null
	# Silmien keskipisteet rungon verkon avaruudessa (+Z eteen): silmämunien pisteiden keskiarvo puolittain.
	var siirto := body.transform.affine_inverse() * silmat.transform
	var summa: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var maara: Array[int] = [0, 0]
	for v in (silmat.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		var p := siirto * v
		var k := 0 if p.x < 0.0 else 1
		summa[k] += p
		maara[k] += 1
	if maara[0] == 0 or maara[1] == 0:
		return null
	var e0 := summa[0] / maara[0]
	var e1 := summa[1] / maara[1]
	var img := Image.create(KOKO, KOKO, false, Image.FORMAT_RGB8)
	var tila := PackedByteArray()
	# Luomiväri (g): vain silmien lähellä olevat ihon kolmiot.
	var a0 := mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a0[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a0[Mesh.ARRAY_INDEX]
	if a0[Mesh.ARRAY_TEX_UV] == null or ix.is_empty():
		return null
	var osa := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		for k in 3:
			var p := vs[ix[t + k]]
			if p.distance_squared_to(e0) < 0.0016 or p.distance_squared_to(e1) < 0.0016:  # 4 cm silmästä
				osa.append_array(PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]]))
				break
	var luomi := func(p: Vector3) -> Variant:
		var w := maxf(_luomi(p, e0, -1.0), _luomi(p, e1, 1.0))
		if w <= 0.003:
			return null
		return Color(0.0, w, 0.0)
	tila = UvMaalaus.piirra(img, tila, vs, a0[Mesh.ARRAY_TEX_UV], osa, luomi, Transform3D(), 0.0)
	# Huulet (r) ja kynnet (b): koko pinta. Huulissa ei piirretä reunan yli: huulipuna ei leviä iholle.
	for pari: Array in [[PINTA_HUULET, Color(1.0, 0.0, 0.0), 0.0], [PINTA_KYNNET, Color(0.0, 0.0, 1.0), 0.3]]:
		var a := mesh.surface_get_arrays(int(pari[0]))
		if a[Mesh.ARRAY_TEX_UV] == null or a[Mesh.ARRAY_INDEX] == null:
			continue
		var col: Color = pari[1]
		var koko_pinta := func(_p: Vector3) -> Variant:
			return col
		tila = UvMaalaus.piirra(img, tila, a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_TEX_UV], a[Mesh.ARRAY_INDEX], koko_pinta, Transform3D(), float(pari[2]))
	return ImageTexture.create_from_image(img)


## Luomivärin paino pisteelle p. e = silmän keskipiste, puoli = +1 kun ulkonurkka on +X:n suunnassa (hahmon vasen silmä).
## Soikio: sisänurkkaan 19 mm ja ulkonurkkaan 26 mm, yläluomella 17 mm (kulmakaaren alle), alaluomella 8 mm (rajaus);
## akseli nousee ulkonurkkaa kohti (kissansilmä). Silmämunan taakse jäävä silmäkuopan sisäpinta jää pois.
static func _luomi(p: Vector3, e: Vector3, puoli: float) -> float:
	if p.z < e.z - 0.004 or absf(p.z - e.z) > 0.035:
		return 0.0
	var dx := (p.x - e.x) * puoli
	var dy := p.y - e.y
	var u := (dx - 0.003) / (0.026 if dx > 0.003 else 0.019)
	var ylos := dy - 0.002 - maxf(dx, 0.0) * 0.18
	var v := ylos / (0.0165 if ylos > 0.0 else 0.0085)
	return 1.0 - smoothstep(0.55, 1.0, sqrt(u * u + v * v))
