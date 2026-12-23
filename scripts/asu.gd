extends RefCounted
## Asut MPFB-vartalolle (look "asu": "<nimi>", ASUT): valmiit vaatteet saavat kuvionsa varjostimessa.
## "hevari" (Katja): bändipaita ja kivipestyt revityt farkut. "pommi" (Sinikka): resorineuleinen tuubitoppi ja
## farkuista leikatut rispaantuneet minishortsit. "raita" (Helena): merimiesraitainen neuletuubi (look "raita" = raidan
## väri) ja siistit korkeavyötäröiset shortsit käännetyin lahkein. "pentti" (Pentti ja pelaajan nahkaliiviasu): ehjät farkut, lahkeet
## bootsien varsissa; vyö, bootsit ja korut pentin_asu.gd.
##
## Esikuva: 80- ja 90-luvun hevarityttö: hihaton, saksilla lyhyeksi ja väljäkauluksiseksi leikattu musta bändipaita, tiukat
## kivipestyt farkut, joissa polvet rikki, niittivyö ja -rannekkeet (niitit.gd) ja mustat saappaat. Paidan painatus on
## pelin oman bändin Routasielun (bandikamppa_interior.gd) logo: kulmikkaat piikkikirjaimet, miekkaviiva, jääkiteen päällä
## pääkallo, jonka silmäkuopissa hehkuu punainen. Oikeiden bändien logoja ei käytetä.
## Toteutus: MPFB:n valmiit vaatteet (Shirt_short, Pants_long: vartalon pinnan paisutettuja kopioita) saavat varjostimen
## shaders/mpfb_asu.gdshader, joka laskee leikkaukset, painatuksen, pesun, saumat ja repeämät lepoasennon paikasta.
## Lepoasennon paikka on verkon kopiossa pistekohtaisena tietona (CUSTOM0, rungon verkon avaruus), ja mitat (olkapää, kaula,
## polvi, haara, vyötärö) luetaan hahmon omasta luurangosta ja housuista, joten asu sopii eri ruumiintyypeille.
const VARJOSTIN := preload("res://shaders/mpfb_asu.gdshader")
const Mpfb := preload("res://scripts/mpfb_rig.gd")
const PentinAsu := preload("res://scripts/pentin_asu.gd")
const AVAIN := "hevari_v1"  # verkon kopion välimuisti (lähdeverkon metassa)
## yla: "bandi" (leikattu bändipaita painatuksella) tai "neule" (resorineule); ala: "farkut" (pitkät, revityt) tai
## "shortsit" (leikatut farkkushortsit; lahje = sisäsauman pituus haarasta, m).
const ASUT := {
	"hevari": {"yla": "bandi", "ala": "farkut"},
	"pommi": {"yla": "neule", "ala": "shortsit", "lahje": 0.03},
	"pentti": {"ala": "farkut", "ehja": true},
	"raita": {"yla": "neule", "raita": true, "ala": "shortsit", "lahje": 0.03, "siisti": true},
}
const SHORTSI_LAHJE := 0.04
const LAHJE_LISA := 0.05  # lahkeen jatko saappaan varren päälle (m)
const HELMA := 0.055  # m: paidan leikattu helma housujen yläreunan yläpuolella (napa näkyy)
const KUVA := 384  # painatuksen koko kuvapisteinä
const LUU := Color(0.9, 0.88, 0.8)
const JAA := Color(0.5, 0.72, 0.9)
const VERI := Color(0.85, 0.1, 0.06)
const TYHJA := Color(0.0, 0.0, 0.0, 0.0)  # pyyhkii painatuksen (silmäkuopat, hampaiden välit)
# Viivakirjaimet 4 x 6 -ruudukossa (y alas): murtoviivat. Kulmikas riimumainen muoto, päissä piikit (_kirjain).
const KIRJAIMET := {
	"R": [[[0, 6], [0, 0], [3, 0.5], [3.3, 2.5], [0, 3.2]], [[1.2, 3.1], [3.8, 6]]],
	"O": [[[2, 0], [4, 1.3], [4, 4.7], [2, 6], [0, 4.7], [0, 1.3], [2, 0]]],
	"U": [[[0, 0], [0, 4.7], [2, 6], [4, 4.7], [4, 0]]],
	"T": [[[0, 0], [4, 0]], [[2, 0], [2, 6]]],
	"A": [[[0, 6], [2, 0], [4, 6]], [[0.9, 3.9], [3.1, 3.9]]],
	"S": [[[4, 0.7], [3, 0], [0.9, 0], [0, 1], [0, 2.2], [4, 3.8], [4, 5], [3.1, 6], [1, 6], [0, 5.3]]],
	"I": [[[2, 0], [2, 6]], [[1, 0], [3, 0]], [[1, 6], [3, 6]]],
	"E": [[[4, 0], [0, 0], [0, 6], [4, 6]], [[0, 3], [3, 3]]],
	"L": [[[0, 0], [0, 6], [4, 6]]],
}
static var _painatus: ImageTexture = null


## Pukee asun: paita = näkyvä MPFB-paita (Shirt_short), housut = näkyvät pitkät housut. Kumpikin voi olla null.
static func pue(c: Node3D, paita: MeshInstance3D, housut: MeshInstance3D, look: Dictionary) -> void:
	var asu: Dictionary = ASUT.get(String(look.get("asu", "")), {})
	var body: MeshInstance3D = c.body_mi
	var sk: Skeleton3D = c.skeleton
	if asu.is_empty() or body == null or sk == null:
		return
	for nm: String in ["upperarm_l", "neck_01", "thigh_l", "calf_l", "foot_l"]:
		if sk.find_bone(nm) < 0:
			push_warning("asu: luu %s puuttuu" % nm)
			return
	var to_mesh := body.transform.affine_inverse()
	var luu := func(nm: String) -> Vector3:
		return to_mesh * sk.get_bone_global_rest(sk.find_bone(nm)).origin
	var olka: Vector3 = luu.call("upperarm_l")
	var kaula: Vector3 = luu.call("neck_01")
	var reisi: Vector3 = luu.call("thigh_l")
	var polvi: Vector3 = luu.call("calf_l")
	var nilkka: Vector3 = luu.call("foot_l")
	# Housujen yläreuna ja haara housujen verkosta (rungon avaruudessa).
	var yla := reisi.y + 0.1
	var haara := reisi.y - 0.08
	var lahje := INF  # lahkeen alareuna
	if housut != null and housut.mesh != null:
		var siirto := to_mesh * housut.transform
		yla = -INF
		haara = INF
		for v in (housut.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var p := siirto * v
			yla = maxf(yla, p.y)
			lahje = minf(lahje, p.y)
			if absf(p.x) < 0.008:
				haara = minf(haara, p.y)
		if haara == INF:
			haara = reisi.y - 0.08
	var yla_laji := String(asu.get("yla", ""))
	if paita != null and paita.mesh != null and yla_laji != "":
		# Paidan ylä- ja alareuna (rungon avaruudessa): neuleen resorit.
		var p_ylin := -INF
		var p_alin := INF
		for v in (paita.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var py := (to_mesh * paita.transform * v).y
			p_ylin = maxf(p_ylin, py)
			p_alin = minf(p_alin, py)
		_lepo_kopio(paita, to_mesh * paita.transform)
		var m := ShaderMaterial.new()
		m.shader = VARJOSTIN
		m.set_shader_parameter("color", look.get("shirt", Color(0.045, 0.043, 0.048)))
		m.set_shader_parameter("etu_z", olka.z)
		m.set_shader_parameter("olka", Vector2(absf(olka.x), olka.y))
		m.set_shader_parameter("kaula", Vector3(0.0, kaula.y, kaula.z))
		if yla_laji == "bandi":
			m.set_shader_parameter("laji", 0)
			m.set_shader_parameter("painatus", painatus())
			# Painatus kaula-aukon alareunasta rinnan alakaarelle: sen alla kangas kääntyy alaspäin eikä etuprojektio näy.
			var p_yla := kaula.y - 0.094
			var nanni: float = Mpfb.hair_landmarks(String(c._mpfb_kind), body).nipple
			var p_kork := clampf(p_yla - (nanni - 0.085), 0.16, 0.25)
			m.set_shader_parameter("painatus_alue", Vector4(0.0, p_yla, minf(0.25, p_kork * 1.25), p_kork))
			m.set_shader_parameter("helma_y", yla + HELMA)
		else:  # neule: resorineuleinen tuubitoppi tai toppi
			m.set_shader_parameter("laji", 2)
			m.set_shader_parameter("reunat", Vector2(p_ylin, p_alin))
			if asu.get("raita", false):
				m.set_shader_parameter("raita_vari", look.get("raita", Color(0.07, 0.1, 0.28)))
		paita.material_override = m
	var ala_laji := String(asu.get("ala", ""))
	if housut != null and housut.mesh != null and ala_laji != "":
		var m := ShaderMaterial.new()
		m.shader = VARJOSTIN
		m.set_shader_parameter("laji", 1)
		m.set_shader_parameter("color", look.get("pants", Color(0.3, 0.4, 0.56)))
		m.set_shader_parameter("jalka", Vector3(absf(reisi.x), polvi.y, (reisi.z + polvi.z) * 0.5))
		m.set_shader_parameter("vyotaro_y", yla)
		m.set_shader_parameter("haara_y", haara)
		if ala_laji == "farkut" and asu.get("ehja", false):
			_lepo_kopio(housut, to_mesh * housut.transform)
			var vyo := yla - PentinAsu.VYO_ALLA + PentinAsu.VYO_LEV * 0.5  # vyön yläreuna
			m.set_shader_parameter("yla_y", vyo - 0.002)
			m.set_shader_parameter("vyotaro_y", vyo)
			m.set_shader_parameter("revitty", 0.0)
			m.set_shader_parameter("pesu", 0.8)
		elif ala_laji == "farkut":
			# Lahje saappaan varren päälle: MPFB:n housut loppuvat varren suun korkeudelle, jolloin väliin jää rako ihoa.
			# Alin 14 cm venytetään säären suuntaan LAHJE_LISA verran (verkon kopiossa, painot ennallaan).
			var lahje_y := lahje if lahje < INF else nilkka.y + 0.13
			_lepo_kopio(housut, to_mesh * housut.transform, Vector3(lahje_y + 0.14, 0.14, LAHJE_LISA), polvi, (nilkka - polvi).normalized())
			housut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # reikien iho ei jää kankaan varjoon (varjokartta ei erota 3 cm reikää); maan varjon tekee vartalo
			m.set_shader_parameter("lahje_y", lahje_y - LAHJE_LISA)  # lahkeen suu: päärmeen tikkaus tästä ylöspäin
			m.set_shader_parameter("revitty", 1.0)
		else:  # shortsit: polvipituiset housut leikattu minishortseiksi, reuna rispaantunut
			_lepo_kopio(housut, to_mesh * housut.transform)
			m.set_shader_parameter("katko_y", haara - float(asu.get("lahje", SHORTSI_LAHJE)))
			m.set_shader_parameter("revitty", 0.0)
			if asu.get("siisti", false):
				m.set_shader_parameter("siisti", 1.0)
				m.set_shader_parameter("pesu", 0.25)
				m.set_shader_parameter("tikkaus", Color(0.95, 0.93, 0.88))  # valkoinen koristetikkaus
		housut.material_override = m


## venytys = (yläraja y, matka, lisäpituus): tämän rajan alla kärjet siirtyvät suuntaan `suunta` (vasemman säären akseli,
## peilataan toiselle puolelle; `puoli` = vasemman polven paikka) lineaarisesti kasvavan matkan, alimmillaan lisäpituuden.
static func _lepo_kopio(mi: MeshInstance3D, siirto: Transform3D, venytys := Vector3.ZERO, puoli := Vector3.ZERO, suunta := Vector3.DOWN) -> void:
	var src := mi.mesh as ArrayMesh
	if src == null or src.has_meta("hevari_lepo"):
		return
	var out: ArrayMesh = src.get_meta(AVAIN) if src.has_meta(AVAIN) else null
	if out == null:
		out = ArrayMesh.new()
		for s in src.get_surface_count():
			var arr := src.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var lepo := PackedFloat32Array()
			lepo.resize(vs.size() * 3)
			var takaisin := siirto.affine_inverse()
			for k in vs.size():
				var p := siirto * vs[k]
				if venytys.z > 0.0 and p.y < venytys.x:
					var sama := signf(p.x) == signf(puoli.x)
					p += Vector3(suunta.x if sama else -suunta.x, suunta.y, suunta.z) * (venytys.z * clampf((venytys.x - p.y) / venytys.y, 0.0, 1.0))
					vs[k] = takaisin * p
				lepo[k * 3] = p.x
				lepo[k * 3 + 1] = p.y
				lepo[k * 3 + 2] = p.z
			arr[Mesh.ARRAY_VERTEX] = vs
			arr[Mesh.ARRAY_CUSTOM0] = lepo
			var fmt: int = src.surface_get_format(s)
			var liput := (fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			# Muut lisäkanavat (hyllynnän painot CUSTOM1) säilyvät omassa muodossaan.
			for pari: Array in [[Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT], [Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT],
					[Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT]]:
				if arr[int(pari[0])] != null:
					liput |= ((fmt >> int(pari[1])) & Mesh.ARRAY_FORMAT_CUSTOM_MASK) << int(pari[1])
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, liput)
			out.surface_set_material(s, src.surface_get_material(s))
		out.set_meta("hevari_lepo", true)
		if src.has_meta("fit_id"):
			out.set_meta("fit_id", str(src.get_meta("fit_id")) + "|lepo")
		elif src.resource_path != "":
			out.set_meta("fit_id", src.resource_path + "|lepo")
		src.set_meta(AVAIN, out)
	mi.mesh = out


## Routasielun paitapainatus (RGBA, läpinäkyvä tausta): piirretään kerran ja jaetaan.
static func painatus() -> ImageTexture:
	if _painatus != null:
		return _painatus
	var img := Image.create(KUVA, KUVA, false, Image.FORMAT_RGBA8)
	var k := KUVA / 384.0
	# Jääkide pääkallon takana: kuusi sakaraa, kussakin kaksi haaraparia.
	var kc := Vector2(192.0, 242.0) * k
	for i in 6:
		var suunta := Vector2.from_angle(TAU * i / 6.0 + PI / 6.0)
		_viiva(img, kc, kc + suunta * 104.0 * k, 3.2 * k, 0.6 * k, JAA)
		for haara: Array in [[0.5, 30.0], [0.74, 20.0]]:
			var juuri := kc + suunta * 104.0 * k * float(haara[0])
			for sv: float in [-1.0, 1.0]:
				_viiva(img, juuri, juuri + suunta.rotated(sv * 1.0) * float(haara[1]) * k, 2.0 * k, 0.4 * k, JAA)
	_rengas(img, kc, 66.0 * k, 2.4 * k, JAA)
	# Pääkallo: kallo, poskiluut ja leuka luunvärisinä; silmäkuopat, nenäaukko ja hampaiden välit pyyhitään.
	_soikio(img, kc + Vector2(0.0, -8.0) * k, Vector2(41.0, 43.0) * k, LUU)
	_monikulmio(img, [kc + Vector2(-33.0, 14.0) * k, kc + Vector2(33.0, 14.0) * k, kc + Vector2(22.0, 58.0) * k, kc + Vector2(-22.0, 58.0) * k], LUU)
	for sv: float in [-1.0, 1.0]:
		_soikio(img, kc + Vector2(sv * 17.0, 2.0) * k, Vector2(11.5, 12.5) * k, TYHJA)
		_soikio(img, kc + Vector2(sv * 17.0, 3.0) * k, Vector2(3.4, 3.4) * k, VERI)  # hehkuva silmä
		_viiva(img, kc + Vector2(sv * 30.0, 30.0) * k, kc + Vector2(sv * 24.0, 44.0) * k, 3.5 * k, 1.0 * k, TYHJA)  # posken kuoppa
	_monikulmio(img, [kc + Vector2(0.0, 14.0) * k, kc + Vector2(6.5, 29.0) * k, kc + Vector2(-6.5, 29.0) * k], TYHJA)
	_viiva(img, kc + Vector2(-19.0, 40.0) * k, kc + Vector2(19.0, 40.0) * k, 1.3 * k, 1.3 * k, TYHJA)
	for i in 6:
		var x := -17.5 + 7.0 * i
		_viiva(img, kc + Vector2(x, 34.0) * k, kc + Vector2(x, 57.0) * k, 1.0 * k, 1.0 * k, TYHJA)
	# Logo: ensimmäinen ja viimeinen kirjain isompina ja alaspäin venytettyinä, alla miekkaviiva.
	var sana := "ROUTASIELU"
	var lev := 27.0 * k
	var vali := 7.5 * k
	var x0 := (KUVA - (sana.length() * (lev + vali) - vali)) * 0.5
	for i in sana.length():
		var reuna := i == 0 or i == sana.length() - 1
		_kirjain(img, sana[i], Vector2(x0 + i * (lev + vali), (26.0 if reuna else 34.0) * k), Vector2(lev, (88.0 if reuna else 64.0) * k), 3.1 * k, LUU)
	var vy := 112.0 * k
	_viiva(img, Vector2(192.0 * k, vy), Vector2(52.0 * k, vy), 2.6 * k, 0.4 * k, LUU)
	_viiva(img, Vector2(192.0 * k, vy), Vector2(332.0 * k, vy), 2.6 * k, 0.4 * k, LUU)
	img.generate_mipmaps()
	_painatus = ImageTexture.create_from_image(img)
	return _painatus


## Kirjain murtoviivoina laatikkoon (paikka = vasen yläkulma, koko). Vapaat päät jatkuvat piikkeinä.
static func _kirjain(img: Image, merkki: String, paikka: Vector2, koko: Vector2, r: float, col: Color) -> void:
	if not KIRJAIMET.has(merkki):
		return
	for viiva: Array in KIRJAIMET[merkki]:
		var pts := PackedVector2Array()
		for q: Array in viiva:
			pts.append(paikka + Vector2(float(q[0]) / 4.0 * koko.x, float(q[1]) / 6.0 * koko.y))
		for i in pts.size() - 1:
			_viiva(img, pts[i], pts[i + 1], r, r, col)
		if pts[0].distance_to(pts[pts.size() - 1]) > 1.0:  # avoin viiva: piikit päihin
			_viiva(img, pts[0], pts[0] + (pts[0] - pts[1]).normalized() * r * 2.6, r, 0.2, col)
			var n := pts.size()
			_viiva(img, pts[n - 1], pts[n - 1] + (pts[n - 1] - pts[n - 2]).normalized() * r * 2.6, r, 0.2, col)


## Sekoittaa värin kuvapisteeseen peitolla (0..1). TYHJA (alfa 0) pyyhkii.
static func _piste(img: Image, x: int, y: int, col: Color, peitto: float) -> void:
	if peitto <= 0.0:
		return
	var d := img.get_pixel(x, y)
	if col.a <= 0.0:
		d.a *= 1.0 - peitto
		img.set_pixel(x, y, d)
		return
	var a := peitto + d.a * (1.0 - peitto)
	var t := peitto / maxf(a, 0.0001)
	img.set_pixel(x, y, Color(lerpf(d.r, col.r, t), lerpf(d.g, col.g, t), lerpf(d.b, col.b, t), a))


## Viiva a -> b, jonka säde muuttuu r0 -> r1 (pyöreät päät; r1 pieni = piikki).
static func _viiva(img: Image, a: Vector2, b: Vector2, r0: float, r1: float, col: Color) -> void:
	var rm := maxf(r0, r1) + 1.0
	var ab := b - a
	var l2 := maxf(ab.length_squared(), 0.0001)
	for y in range(maxi(0, floori(minf(a.y, b.y) - rm)), mini(img.get_height() - 1, ceili(maxf(a.y, b.y) + rm)) + 1):
		for x in range(maxi(0, floori(minf(a.x, b.x) - rm)), mini(img.get_width() - 1, ceili(maxf(a.x, b.x) + rm)) + 1):
			var p := Vector2(x + 0.5, y + 0.5)
			var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
			_piste(img, x, y, col, clampf(lerpf(r0, r1, t) - p.distance_to(a + ab * t) + 0.5, 0.0, 1.0))


static func _soikio(img: Image, c: Vector2, r: Vector2, col: Color) -> void:
	for y in range(maxi(0, floori(c.y - r.y - 1.0)), mini(img.get_height() - 1, ceili(c.y + r.y + 1.0)) + 1):
		for x in range(maxi(0, floori(c.x - r.x - 1.0)), mini(img.get_width() - 1, ceili(c.x + r.x + 1.0)) + 1):
			var d := (Vector2(x + 0.5, y + 0.5) - c) / r
			_piste(img, x, y, col, clampf((1.0 - d.length()) * minf(r.x, r.y) + 0.5, 0.0, 1.0))


static func _rengas(img: Image, c: Vector2, r: float, paksuus: float, col: Color) -> void:
	var rm := r + paksuus + 1.0
	for y in range(maxi(0, floori(c.y - rm)), mini(img.get_height() - 1, ceili(c.y + rm)) + 1):
		for x in range(maxi(0, floori(c.x - rm)), mini(img.get_width() - 1, ceili(c.x + rm)) + 1):
			_piste(img, x, y, col, clampf(paksuus - absf(Vector2(x + 0.5, y + 0.5).distance_to(c) - r) + 0.5, 0.0, 1.0))


## Kupera monikulmio (pisteet kummin päin tahansa), reunat pehmennetty.
static func _monikulmio(img: Image, pts: Array, col: Color) -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var keski := Vector2.ZERO
	for q: Vector2 in pts:
		lo = lo.min(q)
		hi = hi.max(q)
		keski += q
	keski /= pts.size()
	var n := pts.size()
	for y in range(maxi(0, floori(lo.y - 1.0)), mini(img.get_height() - 1, ceili(hi.y + 1.0)) + 1):
		for x in range(maxi(0, floori(lo.x - 1.0)), mini(img.get_width() - 1, ceili(hi.x + 1.0)) + 1):
			var p := Vector2(x + 0.5, y + 0.5)
			var sisalla := INF  # pienin etäisyys reunoihin sisäpuolelta (negatiivinen = ulkona)
			for i in n:
				var a: Vector2 = pts[i]
				var b: Vector2 = pts[(i + 1) % n]
				var nrm := (b - a).orthogonal().normalized()
				if nrm.dot(keski - a) < 0.0:
					nrm = -nrm
				sisalla = minf(sisalla, nrm.dot(p - a))
			_piste(img, x, y, col, clampf(sisalla + 0.5, 0.0, 1.0))
