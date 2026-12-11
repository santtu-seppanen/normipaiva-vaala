extends RefCounted
## MPFB/MakeHuman-hahmot (tools/blender/luo_hahmot.py): ruumiintyypin valinta, luuston siistiminen ja Quaterniuksen
## UAL-animaatioiden sovitus MPFB-luurankoon. Luuranko on leivottu T-asentoon kuten Quaterniuksen, joten animaatio
## siirtyy maailmankierron muutoksena lepoasennosta (global delta), ja luuakselien erot (roll) sulavat siihen.
const Lukko := preload("res://scripts/lukko.gd")

const DIR := "res://assets/characters/mpfb/"
const ANIM_FILE := "res://assets/characters/UAL1_Standard.glb"
const KINDS := ["m_norm", "m_heavy", "m_slim", "m_old", "f_norm", "f_slim", "f_heavy", "f_old", "f_bust"]
const TEX := DIR + "tex/"
## Runkojen pituudet (m, luo_hahmot.py:n loki); look.height skaalaa niistä.
const HEIGHT := {"m_norm": 1.793, "m_heavy": 1.781, "m_slim": 1.736, "m_old": 1.724, "f_norm": 1.603, "f_slim": 1.557, "f_heavy": 1.603, "f_old": 1.567, "f_bust": 1.609}
## Jalkapohjan nosto (m, mallin mittakaava) animaatioryhmittäin, mitattu `mpfb_hahmot.tscn maa` (alin jalan/kengän piste y = 0:n alla).
## Avain on animaation nimen alku, "" = muut jaloilla tehtävät. Istuessa, ajaessa ja uidessa ei nostoa (sovitus kontaktilla).
const SOLE := {
	"m_norm": {"": 0.034, "Walk": 0.043, "Jog": 0.037, "Sprint": 0.012, "Crouch": 0.009},
	"m_heavy": {"": 0.033, "Walk": 0.041, "Jog": 0.035, "Sprint": 0.010, "Crouch": 0.010},
	"m_slim": {"": 0.032, "Walk": 0.040, "Jog": 0.036, "Sprint": 0.012, "Crouch": 0.008},
	"m_old": {"": 0.030, "Walk": 0.035, "Jog": 0.025, "Sprint": 0.002, "Crouch": 0.011},
	"f_norm": {"": 0.022, "Walk": 0.033, "Jog": 0.025, "Sprint": 0.004, "Crouch": 0.004},
	"f_slim": {"": 0.020, "Walk": 0.032, "Jog": 0.024, "Sprint": 0.004, "Crouch": 0.004},
	"f_heavy": {"": 0.021, "Walk": 0.033, "Jog": 0.024, "Sprint": 0.003, "Crouch": 0.004},
	"f_bust": {"": 0.022, "Walk": 0.033, "Jog": 0.025, "Sprint": 0.004, "Crouch": 0.004},  # kuten f_norm, mittaa tarkistuksella
	"f_old": {"": 0.020, "Walk": 0.030, "Jog": 0.022, "Sprint": 0.001, "Crouch": 0.004},
}
## look.hair (Quaternius-nimi) -> MPFB-hiusverkko (glb:n verkon nimi). "" = kalju.
const HAIR := {
	"Hair_SimpleParted": "short02", "Hair_Buzzed": "short03", "Hair_BuzzedFemale": "short04", "Hair_Long": "long01",
	"Hair_Buns": "bob02", "long": "long01", "short": "short02", "parted": "short02", "bob": "bob02", "ponytail": "ponytail01",
}
## look.shoe -> MPFB-kenkä (1..6)
const SHOE := {"lenkkari": 5, "saapas": 1, "tyokenka": 1, "kavelykenka": 1, "kuukenka": 5, "kumisaapas": 1}
## Runkoon ja päähän kiinnitettyjen asusteiden luut: paikka on absoluuttinen Quaterniuksen mukaan (attach_shift).
const CORE_BONES := ["Head", "neck_01", "spine_03", "spine_02", "spine_01", "pelvis"]
const LEAF_FINGERS := ["thumb", "index", "middle", "ring", "pinky"]

static var _libs := {}  # tyyppi -> AnimationLibrary
## tyyppi -> PackedScene. Pidetään muistissa: muuten glb luetaan levyltä jokaiselle hahmolle (6 ms/hahmo, kun mikään
## ei pidä kohtausta ladattuna; muistista 0,1 ms). Yhdeksän tyyppiä.
static var _scenes := {}
static var _src_lib: AnimationLibrary
static var _src_rest := {}  # luu -> [parent-nimi, rest-kierto paikallinen, rest-paikka]
static var _src_order: Array = []
static var _src_origin := {}  # luu -> rest-origo mallin avaruudessa


static func enabled(look: Dictionary) -> bool:
	return bool(look.get("mpfb", true))


## Ruumiintyyppi: sukupuoli + vartalo (belly, bulk) ja ikä.
static func kind_for(look: Dictionary) -> String:
	if look.has("mpfb_kind"):
		return String(look.mpfb_kind)
	var sex := "f" if look.get("model", "male") == "female" else "m"
	var belly := float(look.get("belly", 0.0))
	var bulk := float(look.get("bulk", 0.0))
	var shape := "norm"
	if bool(look.get("old", false)) or look.has("perm_col"):
		shape = "old"
	elif belly >= 0.55 or bulk >= 0.45:
		shape = "heavy"
	elif belly <= 0.05 and bulk <= -0.2:
		shape = "slim"
	elif sex == "f" and bulk >= 0.3:
		shape = "heavy"
	return "%s_%s" % [sex, shape]


static func instantiate(kind: String) -> Node3D:
	var ps: PackedScene = Lukko.hae(_scenes, kind)
	if ps == null:
		ps = load(DIR + kind + ".glb")
		Lukko.aseta(_scenes, kind, ps)
	var s: Node3D = ps.instantiate()
	var sk: Skeleton3D = s.find_children("*", "Skeleton3D")[0]
	_fix_skeleton(sk)
	# MPFB-runko on origoon nähden eri syvyydessä kuin Quaterniuksen (lantio 6 cm edessä): siirretään luusto (ja sen verkot)
	# niin, että lantio on Quaterniuksen paikalla. Hahmon pyörähdys, istuinpaikat ja jalan asettelu pysyvät samoina.
	_load_source()
	var pel := sk.get_bone_global_rest(sk.find_bone("pelvis")).origin
	sk.position = Vector3(0.0, 0.0, (_src_origin["pelvis"] as Vector3).z - pel.z)
	return s


static var _lisa := {}  # tyyppi -> {verkon nimi: [Mesh, Skin, Transform3D]} tiedostosta <tyyppi>_lisa.glb


## Miehen sukuelinten painot uudelleen: MakeHumanin apuverkossa reunat seuraavat kumpikin omaa reittään, joten istuessa
## (reidet 90° eteen) verkko litistyi reisien väliin eikä näkynyt saunan kamerasta. Nyt tyvi on lantiossa ja kärki seuraa
## reisien keskiarvoa puoliksi (DRAPE): seistessä ja kävellessä (reidet vastakkain) ennallaan, istuessa laskeutuu eteen
## lauteelle reisien väliin.
const DRAPE := 0.5


static func _genitals_drape(mesh: Mesh, skin: Skin) -> Mesh:
	var bi := {}
	for b in skin.get_bind_count():
		bi[String(skin.get_bind_name(b))] = b
	if not (bi.has("pelvis") and bi.has("thigh_l") and bi.has("thigh_r")):
		return mesh
	var out := ArrayMesh.new()
	for si in mesh.get_surface_count():
		var a: Array = mesh.surface_get_arrays(si)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / maxi(v.size(), 1)
		var top := -INF
		var bot := INF
		for p in v:
			top = maxf(top, p.y)
			bot = minf(bot, p.y)
		for i in v.size():
			var t := clampf((top - v[i].y) / maxf(top - bot, 0.001), 0.0, 1.0)  # 0 tyvi, 1 kärki
			var k := DRAPE * smoothstep(0.0, 1.0, t)
			for j in per:
				bones[i * per + j] = bi.pelvis
				w[i * per + j] = 0.0
			bones[i * per] = bi.pelvis
			w[i * per] = 1.0 - k
			bones[i * per + 1] = bi.thigh_l
			w[i * per + 1] = k * 0.5
			bones[i * per + 2] = bi.thigh_r
			w[i * per + 2] = k * 0.5
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = w
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mesh.surface_get_format(si) & ~Mesh.ARRAY_FORMAT_VERTEX & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(si, mesh.surface_get_material(si))
	return out


## Lisäosien glb: importattuna (editori, vienti) tai, jos importtia ei ole (suoraan ajettu peli pullin jälkeen ennen
## `godot --import`), luetaan glb itse GLTFDocumentilla. Ennen tätä hahmot jäivät ilman paljaita jalkateriä ja
## sukuelimiä, ja load antoi null (instantiate-virhe).
static func _lisa_scene(path: String) -> Node:
	if ResourceLoader.exists(path):
		var ps := load(path) as PackedScene
		if ps != null:
			return ps.instantiate()
	var abs := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(abs):
		return null
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(abs, st) != OK:
		return null
	return doc.generate_scene(st)


## Paljaan vartalon lisäosat (tools/blender/luo_hahmot.py --lisat): "Feet" (paljaat jalkaterät, rungon kengän alta
## poistetut pinnat, sauma pisteestä pisteeseen) ja miehillä "Genitals" (MakeHumanin perusverkon apugeometria, CC0).
## Sama luuranko kuin tyypin glb:ssä; skinin sidonnat luiden nimillä (root, Head kuten _fix_skeleton). Tyhjä, jos tiedostoa
## ei ole.
static func extras(kind: String) -> Dictionary:
	if Lukko.on(_lisa, kind):
		return Lukko.hae(_lisa, kind)
	var out := {}
	var path := DIR + kind + "_lisa.glb"
	var s: Node = _lisa_scene(path)
	if s != null:
		for mi in s.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var skin: Skin = m.skin.duplicate() if m.skin != null else null
			if skin != null:
				var sk := m.get_node_or_null(m.skeleton) as Skeleton3D
				for b in skin.get_bind_count():
					var bn := String(skin.get_bind_name(b))
					if bn == "" and sk != null and skin.get_bind_bone(b) >= 0:
						bn = sk.get_bone_name(skin.get_bind_bone(b))  # GLTFDocumentin skin sitoo luun numerolla, ei nimellä
					skin.set_bind_name(b, "root" if bn == "Root" else "Head" if bn == "head" else bn)
			var mesh: Mesh = m.mesh
			if String(m.name) == "Genitals" and kind.begins_with("m_") and skin != null:
				mesh = _genitals_drape(mesh, skin)
			out[String(m.name)] = [mesh, skin, m.transform]
		s.free()
	Lukko.aseta(_lisa, kind, out)
	return out


## Karvoituksen maski ihon UV-avaruudessa (miehillä alla luetellut alueet, naisilla vain häpykarvat; b ja a = naisen häpy) (shaders/mpfb_skin.gdshader): r = karvojen tiheys, g = kiharuus. Lasketaan
## lepoasennon pisteistä (pituus normitetaan 1,79 m:iin, +Z = etupuoli) ja pisteen pääluusta, ja rasteroidaan
## kolmioittain (MakeHumanin UV on yksikäsitteinen, ei peilattu). Kerran tyyppiä kohden.
static var _hair := {}
static var _tone := {}


## Jalkaterien sävykorjaus UV-avaruudessa (kerroin, valkoinen = ei muutosta; shaders/mpfb_skin.gdshader tone_fix):
## MakeHumanin ihotekstuurissa jalkaterät ovat säärtä vaaleammat ja punertavammat (miehillä n. 10 %, naisilla 5 %), joten
## paljas jalkaterä erottui nilkasta. Kerroin pisteittäin = nilkan ja säären keskisävy / pisteen ympäristön sävy, 75 %
## voimalla; se liukuu nilkan saumasta (1, ei muutosta) 5 cm alemmas täyteen. Jalkapohjassa puolet (luonnostaan vaaleampi).
static func foot_tone(kind: String, mi: MeshInstance3D) -> ImageTexture:
	if Lukko.on(_tone, kind):
		return Lukko.hae(_tone, kind)
	var ex := extras(kind)
	if not ex.has("Feet"):
		Lukko.aseta(_tone, kind, null)
		return null
	var skin := (texture_for("Body", kind) as Texture2D).get_image()
	if skin.is_compressed():
		skin.decompress()
	var sw := skin.get_width()
	var sh := skin.get_height()
	var to_body := mi.transform.affine_inverse() * (ex["Feet"][2] as Transform3D)
	var fa: Array = (ex["Feet"][0] as Mesh).surface_get_arrays(0)
	var fv: PackedVector3Array = fa[Mesh.ARRAY_VERTEX]
	var fn: PackedVector3Array = fa[Mesh.ARRAY_NORMAL]
	var fuv: PackedVector2Array = fa[Mesh.ARRAY_TEX_UV]
	var fidx: PackedInt32Array = fa[Mesh.ARRAY_INDEX]
	var seam := -INF
	for v in fv:
		seam = maxf(seam, (to_body * v).y)
	# Pisteen ympäristön sävy (5 x 5 tekseliä): kerroin lasketaan pisteittäin, jolloin myös punertavat varpaat
	# tasoittuvat, mutta pienet yksityiskohdat (kynnet, rypyt) jäävät, koska kerroin vaihtelee vain pisteiden välillä.
	var local := PackedVector3Array()
	local.resize(fv.size())
	for i in fv.size():
		var cx := clampi(int(fuv[i].x * sw), 2, sw - 3)
		var cy := clampi(int(fuv[i].y * sh), 2, sh - 3)
		var acc := Vector3.ZERO
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var c := skin.get_pixel(cx + dx, cy + dy)
				acc += Vector3(c.r, c.g, c.b)
		local[i] = acc / 25.0
	var ba: Array = mi.mesh.surface_get_arrays(0)
	var bv: PackedVector3Array = ba[Mesh.ARRAY_VERTEX]
	var buv: PackedVector2Array = ba[Mesh.ARRAY_TEX_UV]
	var sum_leg := Vector3.ZERO
	var n_leg := 0
	for i in bv.size():
		if bv[i].y > seam - 0.005 and bv[i].y < seam + 0.1:
			var c := skin.get_pixel(clampi(int(buv[i].x * sw), 0, sw - 1), clampi(int(buv[i].y * sh), 0, sh - 1))
			sum_leg += Vector3(c.r, c.g, c.b)
			n_leg += 1
	if n_leg == 0:
		Lukko.aseta(_tone, kind, null)
		return null
	var leg := sum_leg / n_leg
	var fac := PackedVector3Array()
	fac.resize(fv.size())
	for i in fv.size():
		var y := (to_body * fv[i]).y
		var w := 0.75 * smoothstep(seam, seam - 0.05, y) * lerpf(0.5, 1.0, smoothstep(-0.8, -0.3, fn[i].y))
		var l := local[i]
		var r := Vector3(leg.x / maxf(l.x, 0.05), leg.y / maxf(l.y, 0.05), leg.z / maxf(l.z, 0.05)).clamp(Vector3.ONE * 0.7, Vector3.ONE * 1.3)
		fac[i] = Vector3.ONE.lerp(r, w)
	var size := 512
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for t in range(0, fidx.size(), 3):
		var i0 := fidx[t]
		var i1 := fidx[t + 1]
		var i2 := fidx[t + 2]
		var p0 := fuv[i0] * size
		var p1 := fuv[i1] * size
		var p2 := fuv[i2] * size
		var area := (p1 - p0).cross(p2 - p0)
		if absf(area) < 1e-6:
			continue
		var x0 := maxi(int(floor(minf(p0.x, minf(p1.x, p2.x)))) - 1, 0)
		var x1 := mini(int(ceil(maxf(p0.x, maxf(p1.x, p2.x)))) + 1, size - 1)
		var y0 := maxi(int(floor(minf(p0.y, minf(p1.y, p2.y)))) - 1, 0)
		var y1 := mini(int(ceil(maxf(p0.y, maxf(p1.y, p2.y)))) + 1, size - 1)
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var q := Vector2(x + 0.5, y + 0.5)
				var b0 := (p1 - q).cross(p2 - q) / area
				var b1 := (p2 - q).cross(p0 - q) / area
				var b2 := 1.0 - b0 - b1
				if b0 < -0.05 or b1 < -0.05 or b2 < -0.05:
					continue
				var f := fac[i0] * b0 + fac[i1] * b1 + fac[i2] * b2
				img.set_pixel(x, y, Color(f.x, f.y, f.z))
	var tex := ImageTexture.create_from_image(img)
	Lukko.aseta(_tone, kind, tex)
	return tex


const VULVA_W := 0.052  # häpyn b-kanavan x-alue (m): b = 0,5 + x / VULVA_W (shaders/mpfb_skin.gdshader)


static func hair_mask(kind: String, mi: MeshInstance3D) -> ImageTexture:
	if Lukko.on(_hair, kind):
		return Lukko.hae(_hair, kind)
	var a: Array = mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var bi: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var bw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bi.size() / maxi(vs.size(), 1)
	var bname := {}
	if mi.skin != null:
		for b in mi.skin.get_bind_count():
			bname[b] = String(mi.skin.get_bind_name(b))
	# Paikat maamerkeistä (rungon verkon avaruus, metrit): rungosta puuttuvat jalkaterät, joten pituutta ei voi normittaa
	# rungon korkeudesta (se alkaa nilkasta ja siirsi kaiken ylös).
	var lm := hair_landmarks(kind, mi)
	var root: float = lm.root  # sukuelinten tyvi (häpyluun alareuna)
	var navel: float = lm.navel
	var nip: float = lm.nipple
	var female := kind.begins_with("f_")  # naisilla vain häpykarvat
	var dens := PackedColorArray()
	dens.resize(vs.size())
	for i in vs.size():
		var p := vs[i]
		var n := ns[i]
		var best := 0
		for j in per:
			if bw[i * per + j] > bw[i * per + best]:
				best = j
		var bn: String = bname.get(bi[i * per + best], "")
		var ax := absf(p.x)
		var front := smoothstep(-0.1, 0.35, n.z)
		var d := 0.0
		var curl := 0.0
		# Häpykarvat: tyven ympäriltä n. 7 cm ylöspäin, leveimmillään yläreunassa; ylähelma kaartuu keskeltä hieman
		# ylös (vanaa kohti). Tyven alla karvoja kivespussin juurella ja nivusissa (kapenee).
		var r := p.y - root
		var w := (0.025 if female else 0.03) + clampf(r + 0.02, 0.0, 0.09) * (0.5 if female else 0.55)
		var top := 0.065 + 0.012 * smoothstep(0.05, 0.0, ax)
		var pub := smoothstep(w + 0.015, w - 0.015, ax) * smoothstep(-0.035, -0.015, r) * smoothstep(top + 0.012, top - 0.008, r)
		if pub > 0.0 and (bn.begins_with("pelvis") or bn.begins_with("thigh") or bn.begins_with("spine_01")):
			# Tyven alla myös alaspäin osoittavilla pinnoilla (kivespussin juuri, nivuset), mutta vain haaran etupuolella:
			# muuten karvat jatkuisivat pakaroiden alaosaan.
			d = maxf(d, pub * maxf(front, smoothstep(0.0, -0.02, r) * smoothstep(lm.crotch_z - 0.02, lm.crotch_z, p.z)))
			curl = maxf(curl, pub)
		if female:
			# Häpyn muoto tulee Genitals-osan verkosta (luo_hahmot.py make_vulva). Maski antaa vain halkion varjon:
			# b = 0,5 + x / 5,2 cm (etumerkillinen ja lineaarinen, joten suodatus ei pyöristä keskiviivaa) ja a = verho
			# osan rajauslaatikossa. Sama maski on myös osalla (sama UV).
			var gb: AABB = lm.genitals
			var env := 0.0
			if gb.size != Vector3.ZERO and gb.grow(0.004).has_point(p):
				env = smoothstep(0.045, 0.03, ax)
			dens[i] = Color(d, curl, 0.5 + clampf(p.x / VULVA_W, -0.5, 0.5), env)
			continue
		# Ohut vana navan alta häpykarvoihin ja harva rintakarvoitus rintalastalla nännien tasolla ja vähän yläpuolella.
		d = maxf(d, 0.45 * front * smoothstep(0.016, 0.006, ax) * smoothstep(root + 0.05, root + 0.07, p.y)
			* smoothstep(navel - 0.005, navel - 0.025, p.y))
		d = maxf(d, front * smoothstep(0.1, 0.04, ax) * smoothstep(nip - 0.05, nip - 0.02, p.y) * smoothstep(nip + 0.12, nip + 0.07, p.y)
			* lerpf(0.18, 0.4, smoothstep(0.05, 0.0, ax)))
		# Sääret ja kyynärvarret: hienot, harvat karvat (pohkeen takana vähemmän); reisissä hyvin harvaa.
		if bn.begins_with("calf"):
			d = maxf(d, lerpf(0.18, 0.32, smoothstep(-0.6, 0.2, n.z)))
		elif bn.begins_with("lowerarm"):
			d = maxf(d, 0.22)
		elif bn.begins_with("thigh"):
			d = maxf(d, 0.07 * smoothstep(root - 0.35, root - 0.25, p.y) * smoothstep(root - 0.04, root - 0.12, p.y))
		dens[i] = Color(d, curl, 0.5, 0.0)
	# Miesten paljaat jalkaterät (Feet-lisäosa, sama UV): pääreiden karvoitus jatkuu nilkan yli ja jalkapöydällä on harvaa
	# karvaa (pohjassa ei). Muuten karvaton jalkaterä erottuu sääriä vaaleampana.
	var ex := extras(kind)
	if not female and ex.has("Feet"):
		var to_body := mi.transform.affine_inverse() * (ex["Feet"][2] as Transform3D)
		var fa: Array = (ex["Feet"][0] as Mesh).surface_get_arrays(0)
		var fv: PackedVector3Array = fa[Mesh.ARRAY_VERTEX]
		var fn: PackedVector3Array = fa[Mesh.ARRAY_NORMAL]
		var seam := -INF
		for v in fv:
			seam = maxf(seam, (to_body * v).y)
		var off := uvs.size()
		uvs.append_array(fa[Mesh.ARRAY_TEX_UV])
		dens.resize(off + fv.size())
		for i in fv.size():
			var y := (to_body * fv[i]).y
			var ny := (to_body.basis * fn[i]).normalized().y
			var d := 0.2 * smoothstep(seam - 0.05, seam, y) * smoothstep(-0.6, -0.2, ny)
			d = maxf(d, 0.13 * smoothstep(0.1, 0.5, ny) * smoothstep(0.025, 0.06, y))
			dens[off + i] = Color(d, 0.0, 0.5, 0.0)
		for k in (fa[Mesh.ARRAY_INDEX] as PackedInt32Array):
			idx.append(off + k)
	var size := 512
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for t in range(0, idx.size(), 3):
		var i0 := idx[t]
		var i1 := idx[t + 1]
		var i2 := idx[t + 2]
		var s0: Color = dens[i0] + dens[i1] + dens[i2]
		if s0.r + s0.a <= 0.0:
			continue
		var p0 := uvs[i0] * size
		var p1 := uvs[i1] * size
		var p2 := uvs[i2] * size
		var area := (p1 - p0).cross(p2 - p0)
		if absf(area) < 1e-6:
			continue
		var x0 := maxi(int(floor(minf(p0.x, minf(p1.x, p2.x)))) - 1, 0)
		var x1 := mini(int(ceil(maxf(p0.x, maxf(p1.x, p2.x)))) + 1, size - 1)
		var y0 := maxi(int(floor(minf(p0.y, minf(p1.y, p2.y)))) - 1, 0)
		var y1 := mini(int(ceil(maxf(p0.y, maxf(p1.y, p2.y)))) + 1, size - 1)
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var q := Vector2(x + 0.5, y + 0.5)
				var b0 := (p1 - q).cross(p2 - q) / area
				var b1 := (p2 - q).cross(p0 - q) / area
				var b2 := 1.0 - b0 - b1
				if b0 < -0.08 or b1 < -0.08 or b2 < -0.08:  # pieni ylitys reunoille: ei saumaa kolmioiden väliin
					continue
				var c: Color = dens[i0] * b0 + dens[i1] * b1 + dens[i2] * b2
				var old := img.get_pixel(x, y)
				# b ja a kolmiosta, jonka verho on suurempi (b on etumerkillinen: maksimi ei käy)
				var va := c.a > old.a
				img.set_pixel(x, y, Color(maxf(old.r, c.r), maxf(old.g, c.g), c.b if va else old.b, c.a if va else old.a))
	var tex := ImageTexture.create_from_image(img)
	Lukko.aseta(_hair, kind, tex)
	return tex


## Karvoituksen maamerkit rungon verkon avaruudessa (y metreinä, lattia 0): root = sukuelinten yläreuna (tyvi), navel =
## napa, nipple = nännien korkeus (etupinnan huippu |x| 7–13 cm). Ilman lisäosia tyvi arvioidaan pituudesta.
const CROTCH_TO_ROOT := 0.045  # haarasta sukuelinten tyveen (miehillä 0,040–0,054, karvamitta.gd); naisten tyvi tästä


static func hair_landmarks(kind: String, mi: MeshInstance3D) -> Dictionary:
	var arr: Array = mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var root := NAN
	var gen_box := AABB()
	var ex := extras(kind)
	if ex.has("Genitals"):
		var to_body := mi.transform.affine_inverse() * (ex["Genitals"][2] as Transform3D)
		var gv: PackedVector3Array = (ex["Genitals"][0] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		gen_box = AABB(to_body * gv[0], Vector3.ZERO)
		for v in gv:
			gen_box = gen_box.expand(to_body * v)
		if not kind.begins_with("f_"):
			root = gen_box.end.y  # naisilla häpyosan yläreuna on halkion pää, ei karvoituksen tyvi
	# Haara: keskiviivan alin rungon piste (jalkojen välissä ei ole pisteitä keskiviivalla). Normaali ei saa osoittaa
	# sivulle: lihavilla reisien sisäpinnat painuvat keskiviivalle.
	var crotch := INF
	var crotch_z := 0.0
	for i in vs.size():
		var v := vs[i]
		if absf(v.x) < 0.006 and absf(ns[i].x) < 0.5 and v.y > float(HEIGHT.get(kind, 1.79)) * 0.35 and v.y < crotch:
			crotch = v.y
			crotch_z = v.z
	if is_nan(root):
		root = crotch + CROTCH_TO_ROOT
	# Napa mittasuhteesta (häpyluu n. 0,51 ja napa n. 0,60 pituudesta): verkon muodosta navan kuoppa ei erotu
	# luotettavasti (syvyys alle 1 mm, mahakkailla ei lainkaan).
	var navel := root + 0.17 * float(HEIGHT.get(kind, 1.79)) / 1.79
	var nip := root + 0.42
	var peak := -INF
	for v in vs:
		if absf(v.x) > 0.07 and absf(v.x) < 0.13 and v.z > 0.0 and v.y > root + 0.3 and v.y < root + 0.55 and v.z > peak:
			peak = v.z
			nip = v.y
	return {"root": root, "navel": navel, "nipple": nip, "crotch": crotch, "crotch_z": crotch_z, "genitals": gen_box}


## Luunimet kuten Quaterniuksella (root, Head) ja lehtiluut (ball_leaf, sormien 04_leaf) kosketuslaskentaa varten.
static func _fix_skeleton(sk: Skeleton3D) -> void:
	for pair in [["Root", "root"], ["head", "Head"]]:
		var i := sk.find_bone(pair[0])
		if i >= 0:
			sk.set_bone_name(i, pair[1])
			# Skinin sidonnat viittaavat luuhun nimellä: päivitä ne, muuten verkko jää origoon.
			for mi in sk.get_children():
				if mi is MeshInstance3D and (mi as MeshInstance3D).skin != null:
					var skin: Skin = (mi as MeshInstance3D).skin
					for b in skin.get_bind_count():
						if skin.get_bind_name(b) == pair[0]:
							skin.set_bind_name(b, pair[1])
	for lr in ["_l", "_r"]:
		_add_leaf(sk, "ball" + lr, "ball_leaf" + lr, 0.075)
		for f in LEAF_FINGERS:
			var l3 := sk.find_bone("%s_03%s" % [f, lr])
			if l3 >= 0:
				var parent_len := sk.get_bone_rest(l3).origin.length()
				_add_leaf(sk, "%s_03%s" % [f, lr], "%s_04_leaf%s" % [f, lr], parent_len * 0.9)


static func _add_leaf(sk: Skeleton3D, parent: String, leaf: String, length: float) -> void:
	var p := sk.find_bone(parent)
	if p < 0 or sk.find_bone(leaf) >= 0:
		return
	sk.add_bone(leaf)
	var i := sk.find_bone(leaf)
	sk.set_bone_parent(i, p)
	sk.set_bone_rest(i, Transform3D(Basis(), Vector3(0, length, 0)))
	sk.set_bone_pose_position(i, Vector3(0, length, 0))


## UAL-animaatiot sovitettuna tämän tyypin luurankoon (kerran per tyyppi).
static func library(kind: String, model: Node3D, sk: Skeleton3D, base: AnimationLibrary) -> AnimationLibrary:
	if Lukko.on(_libs, kind):
		return Lukko.hae(_libs, kind)
	_load_source()
	var skpath := str(model.get_path_to(sk))
	var n := sk.get_bone_count()
	# MPFB: rest-kierrot maailmassa (lehtiluut mukana, ne perivät vanhemmaltaan).
	var m_par: Array[int] = []
	var m_rest_local: Array[Quaternion] = []
	var m_rg: Array[Quaternion] = []
	var m_name: Array[String] = []
	for i in n:
		m_par.append(sk.get_bone_parent(i))
		m_rest_local.append(sk.get_bone_rest(i).basis.get_rotation_quaternion())
		m_name.append(sk.get_bone_name(i))
	for i in n:
		var p := m_par[i]
		m_rg.append((m_rg[p] if p >= 0 else Quaternion.IDENTITY) * m_rest_local[i])
	# Lähde: rest-kierrot maailmassa.
	var s_rg := {}
	for nm: String in _src_order:
		var info: Array = _src_rest[nm]
		var p: String = info[0]
		s_rg[nm] = (s_rg[p] if p != "" else Quaternion.IDENTITY) * (info[1] as Quaternion)
	# Pelvis-paikan siirtymä: lähteen lantio vs MPFB:n lantio (korkeuksien suhde).
	var pel_u: Vector3 = _src_rest["pelvis"][2]
	var pel_m := sk.get_bone_rest(sk.find_bone("pelvis")).origin
	var k_pos := pel_m.length() / maxf(pel_u.length(), 0.001)
	var root_u: Quaternion = s_rg["root"]
	var root_m: Quaternion = m_rg[sk.find_bone("root")]
	var lib := AnimationLibrary.new()
	for an in base.get_animation_list():
		var src: Animation = base.get_animation(an)
		var dst := Animation.new()
		dst.length = src.length
		dst.loop_mode = src.loop_mode
		var rot_track := {}
		var pos_track := -1
		for t in src.get_track_count():
			var path := str(src.track_get_path(t))
			var bn := path.get_slice(":", 1)
			if src.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				rot_track[bn] = t
			elif src.track_get_type(t) == Animation.TYPE_POSITION_3D and bn == "pelvis":
				pos_track = t
		var steps := maxi(int(ceil(src.length * 30.0)), 1)
		var tracks: Array[int] = []
		var is_src: Array[bool] = []
		for i in n:
			var has: bool = s_rg.has(m_name[i])
			is_src.append(has)
			var ti := -1
			if has:
				ti = dst.add_track(Animation.TYPE_ROTATION_3D)
				dst.track_set_path(ti, "%s:%s" % [skpath, m_name[i]])
				dst.track_set_interpolation_type(ti, Animation.INTERPOLATION_LINEAR)
			tracks.append(ti)
		var ptrack := -1
		if pos_track >= 0:
			ptrack = dst.add_track(Animation.TYPE_POSITION_3D)
			dst.track_set_path(ptrack, "%s:pelvis" % skpath)
		for s in steps + 1:
			var tm := minf(float(s) / 30.0, src.length)
			# lähteen paikalliset kierrot -> maailman kierrot
			var gu := {}
			for nm: String in _src_order:
				var info: Array = _src_rest[nm]
				var lq: Quaternion = info[1]
				if rot_track.has(nm):
					lq = src.rotation_track_interpolate(rot_track[nm], tm)
				var p: String = info[0]
				gu[nm] = (gu[p] if p != "" else Quaternion.IDENTITY) * lq
			var gm: Array[Quaternion] = []
			for i in n:
				var q: Quaternion
				if is_src[i]:
					q = (gu[m_name[i]] as Quaternion) * (s_rg[m_name[i]] as Quaternion).inverse() * m_rg[i]
				else:
					q = (gm[m_par[i]] if m_par[i] >= 0 else Quaternion.IDENTITY) * m_rest_local[i]
				gm.append(q)
			for i in n:
				if tracks[i] < 0:
					continue
				var pq: Quaternion = gm[m_par[i]] if m_par[i] >= 0 else Quaternion.IDENTITY
				dst.rotation_track_insert_key(tracks[i], tm, (pq.inverse() * gm[i]).normalized())
			if ptrack >= 0:
				var pu := src.position_track_interpolate(pos_track, tm)
				# lähteen siirtymä lepopaikasta maailmaan, skaalaus jalkojen pituuden suhteessa, MPFB:n juuren kehykseen
				var d_world := root_u * (pu - pel_u)
				dst.position_track_insert_key(ptrack, tm, pel_m + root_m.inverse() * d_world * k_pos)
		lib.add_animation(an, dst)
	Lukko.aseta(_libs, kind, lib)
	return lib


static func _load_source() -> void:
	if _src_lib != null:
		return
	var scene: Node = load(ANIM_FILE).instantiate()
	var usk: Skeleton3D = scene.find_children("*", "Skeleton3D")[0]
	for i in usk.get_bone_count():
		var p := usk.get_bone_parent(i)
		var nm := usk.get_bone_name(i)
		_src_order.append(nm)
		_src_rest[nm] = [usk.get_bone_name(p) if p >= 0 else "", usk.get_bone_rest(i).basis.get_rotation_quaternion(), usk.get_bone_rest(i).origin]
		_src_origin[nm] = usk.get_bone_global_rest(i).origin
	_src_lib = AnimationLibrary.new()
	scene.free()


## Näytä vain valitut osat: hius (HAIR-avain), kenkä, paita ja housut. Palauttaa {mesh-nimi: MeshInstance3D}.
static func meshes(sk: Skeleton3D) -> Dictionary:
	var out := {}
	for mi in sk.get_children():
		if mi is MeshInstance3D:
			out[String(mi.name).trim_prefix("Human_")] = mi
	return out


## Mesh-nimestä tekstuuri jaetusta kansiosta (glb:ssä ei ole kuvia).
static func texture_for(mesh_name: String, kind: String) -> Texture2D:
	var f := ""
	if mesh_name == "Body":
		f = "skin_%s.jpg" % kind
	elif mesh_name.begins_with("eyebrow"):
		f = "eyebrow001.png"
	elif mesh_name.begins_with("eyelashes"):
		f = "eyelashes02.png"
	elif mesh_name == "low-poly":
		f = "brown_eye.png"
	elif mesh_name.begins_with("shoes"):
		f = mesh_name + "_diffuse.jpg"
	elif mesh_name.begins_with("Shirt") or mesh_name.begins_with("Pants"):
		return null
	else:
		f = mesh_name + "_diffuse.png"
	var path := TEX + f
	return load(path) if ResourceLoader.exists(path) else null


static func mesh_key(mi: MeshInstance3D) -> String:
	return String(mi.name).trim_prefix("Human_")


## Pään ja kaulan asusteiden (lippis, hatut) mitat on sovitettu Quaterniuksen hahmomallin (male/female) luiden
## lepopaikkoihin; MPFB:n pääluu on eri korkeudella. Kohde on absoluuttinen (Quaterniuksen paikka), joten siirtymä on
## Q-luun paikka - M-luun paikka (luuston siirto mukana).
static var _model_origins := {}  # "male"/"female" -> {luu: origo}


static func _origins_for(sex: String) -> Dictionary:
	if Lukko.on(_model_origins, sex):
		return Lukko.hae(_model_origins, sex)
	var s: Node = load("res://assets/characters/Superhero_%s_FullBody.gltf" % sex.capitalize()).instantiate()
	var usk: Skeleton3D = s.find_children("*", "Skeleton3D")[0]
	var d := {}
	for b in CORE_BONES:
		d[b] = usk.get_bone_global_rest(usk.find_bone(b)).origin
	s.free()
	Lukko.aseta(_model_origins, sex, d)
	return d


static func attach_shift(sk: Skeleton3D, bone: String, kind: String) -> Vector3:
	if not bone in CORE_BONES:
		return Vector3.ZERO
	var i := sk.find_bone(bone)
	if i < 0:
		return Vector3.ZERO
	var q: Vector3 = _origins_for("female" if kind.begins_with("f") else "male")[bone]
	# Quaternius-hahmo on skaalattu look.height / 1,8 ja MPFB-hahmo look.height / runkopituus: Q-paikka muunnetaan MPFB:n mittakaavaan.
	q *= float(HEIGHT.get(kind, 1.8)) / 1.8
	return q - sk.transform * sk.get_bone_global_rest(i).origin
