extends RefCounted
## Olkaimeton vartalonmyötäinen mekko polviin yhtenä verkkona (Minttu; looks.gd add_gown, MPFB-hahmot).
##
## Mekko lasketaan vartaloverkosta lepoasennossa (T-asento, etu +Z, rungon verkon avaruus):
## 1. Vartalo leikataan vaakatasoilla rintojen yläpuolelta polven yläpuolelle (kädet pois). Jokaisen leikkeen kupera
##    verho on kireä kangas sillä korkeudella: se kulkee rintojen välin ja reisien välin yli yhtenä pintana.
## 2. Verho näytteistetään SEGS suuntaan rivin keskipisteestä ja nostetaan pinnasta (OFF_*).
## 3. Kangas on kireä myös pystysuunnassa: rinnan alla se laskeutuu rinnan kärjestä vyötärölle viistosti (K_RINTA) eikä
##    käänny rinnan alle, ristiselän notko jää osin sillaksi (K_SELKA) ja lantion leveimmän kohdan alla hame on
##    kynähame: se ei levene ja kapenee korkeintaan K_HAME (pakaran alle ei tule hyllyä).
## 4. Halkio vasemman reiden edessä: verkon sauma on halkion suunnassa (sarake 0 = sarake SEGS), ja halkion riveillä
##    sauman reunat erkanevat V-aukoksi helmaa kohti.
## 5. Luupainot tulevat verhon kosketuspisteistä: leikkeen piste on vartalon särmällä, ja sen painot ovat särmän päiden
##    painojen väliarvo. Sillan kohdalla (reisien väli) paino vaihtuu tasaisesti reidestä toiseen, joten kangas venyy
##    askeleessa eikä repeä. Painot tasoitetaan vielä verkon yli.
## 6. Rintojen hyllyntä: sama painokenttä kuin iholla (CUSTOM1.r, Character._mpfb_bust_w) ja samat uniformit
##    (jig_mats), joten yläosa liikkuu rinnan mukana eikä rinta tule läpi.
## Mekon alla ei ole toppia eikä shortseja (look: mpfb_shirt "none", mpfb_pants "bikini" = alushousut).
const SHADER := "res://shaders/mpfb_mekko.gdshader"
const AVAIN := "mekko_v1"  # välimuistin avain rungon verkon metassa: vaihda, kun verkon laskenta muuttuu
const SEGS := 72  # sarakkeita kehällä
const DY_YLA := 0.011  # rivien väli ylävartalolla (rinnan muoto) ja haaraan asti
const DY_HAME := 0.02  # rivien väli haarasta helmaan
const OFF_REUNA := 0.004  # yläreuna lähes ihossa (ei rakoa, josta näkisi mekon sisään)
const OFF_YLA := 0.008  # ylävartalo: kuten tiukka toppi (6–8 mm)
const OFF_ALA := 0.014  # lantio ja hame: alushousujen yli
const K_RINTA := 1.5  # säteen pienenemisen yläraja alaspäin mentäessä rinnan alla (1 = 45°)
const NOSTO_T := 0.02  # kiristyksen nosto (m), jolla kohta seuraa kokonaan jännityksen lähtökohtaa
const K_SELKA := 0.8  # sama ylöspäin lantiolta vyötärölle (ristiselän notko)
const K_HAME := 0.2  # hameen kapeneminen lantion leveimmän kohdan alla
const HALKIO := 0.58  # halkion korkeus matkasta helma -> lantion levein kohta
const HALKIO_W := 0.07  # V-aukon leveys helmassa (m)
const HALKIO_N := 6  # sarakkeita, joille aukon siirto jaetaan kummallakin puolella
const HALKIO_SUUNTA := Vector2(0.77, 0.64)  # (x, z) rivin keskeltä, varalla: vasemman reiden etupuoli (+X = vasen, +Z = etu)
const HALKIO_ULOS := 3.0  # astetta reiden etukeskeltä ulospäin: halkion sisempikin reuna jää reiden päälle
const PEITTO := 0.03  # m: mekon alle jäävä iho ja alushousut vedetään tämän verran sisään (peitto_w)
const PEITTO_ALA := 0.07  # peiton nollakohta haaran alapuolella; halkion yläpää jää vielä PEITTO_HALKIO tämän alle
const PEITTO_HALKIO := 0.012
const SILTA_MIN := 0.04  # m: tätä pidempi verhon jänne on silta (reisien väli, rintojen väli)
const SILTA_KOHO := 0.008  # m: reisien välisen sillan keskikohdan kohouma
const SILTA_KIINNI := 0.3  # sillan pään osuus, jolla kangas seuraa kokonaan omaa päätään
const KADET := ["arm", "hand", "thumb", "index", "middle", "ring", "pinky", "clavicle"]


## Mekon korkeudet rungon verkon avaruudessa (lepoasento): yläreuna rinnan yläpuolella kainalon alla, helma polven
## yläpuolella, haara ja lantion leveimmän kohdan haun yläraja. geo = Character._mpfb_bust_geo (tyhjä: selkärangasta).
static func rajat(sk: Skeleton3D, body: MeshInstance3D, geo: Dictionary) -> Dictionary:
	var to_mesh := body.transform.affine_inverse()
	var by := func(nm: String) -> float: return (to_mesh * sk.get_bone_global_rest(sk.find_bone(nm)).origin).y
	for nm: String in ["upperarm_l", "calf_l", "thigh_l", "pelvis", "spine_03"]:
		if sk.find_bone(nm) < 0:
			return {}
	var tip_y: float = (geo.tip as Vector3).y if not geo.is_empty() else by.call("spine_03")
	var sade: float = float(geo.r) if not geo.is_empty() else 0.08
	return {"tip_y": tip_y, "y_top": minf(by.call("upperarm_l") - 0.055, tip_y + sade * 0.95), "y_hem": by.call("calf_l") + 0.05,
		"y_haara": by.call("thigh_l") - 0.07, "y_lantio_yla": by.call("pelvis") + 0.06,
		# Vasemman reiden luun linja (halkion puoli): reiden etupinta jää näkyväksi halkiosta (peitto_reisi).
		"reisi_yla": to_mesh * sk.get_bone_global_rest(sk.find_bone("thigh_l")).origin,
		"reisi_ala": to_mesh * sk.get_bone_global_rest(sk.find_bone("calf_l")).origin}


## Vaatteen alle jäävän vartalon paino (0..1) korkeudelle y: täysi haaran ja mekon yläreunan välillä, nolla reisissä
## (näkyvät halkiosta ja helman alta) ja yläreunan kohdalla (iho jatkuu näkyvänä reunan yli). Iho vedetään varjostimessa
## tämän verran sisään (mpfb_skin.gdshader peitto, CUSTOM2.r), joten se ei voi tulla kankaan läpi missään asennossa:
## kiinteä luupainotus ei pysty seuraamaan lonkan taitetta eikä hyllyntää millin tarkkuudella. Halkion yläpää pidetään
## nollakohdan alapuolella (PEITTO_HALKIO).
static func peitto_w(y: float, rj: Dictionary) -> float:
	var haara: float = rj.y_haara
	var yla: float = rj.y_top
	return smoothstep(haara - PEITTO_ALA, haara - 0.03, y) * (1.0 - smoothstep(yla - 0.045, yla - 0.012, y))


## Sama tiukemmin (CUSTOM2.g): alue, joka ei saa näkyä mistään suunnasta (haaran yläpuolelta yläreunan alle). Haara ja
## reisien yläosa näkyvät luvallisesti helman alta, kun hahmo istuu polvet erillään. Testin vuototarkistus käyttää tätä
## (mpfb_skin.gdshader peitto_debug).
## Sama reisille hameen alla (haarasta helman yläpuolelle): ristiaskeleessa ja juoksussa reidet liikkuvat toistensa ohi ja
## kiinteästi painotettu kangas reisien välissä jäisi reiden sisään (reisi näkyi hameen takaa aukkona). Näkyväksi jäävät
## helman tuntuma (REISI_HELMA) ja vasemman reiden etupinta halkion kohdalla (REISI_AUKKO astetta reiden luun linjasta
## eteen, halkion yläpään yläpuolelle asti): halkio on aina alempana kuin y_haara - PEITTO_ALA - PEITTO_HALKIO.
const REISI := 0.8  # reiden sisäänveto PEITTO:sta
const REISI_HELMA := 0.025  # m helman yläpuolella paino on vielä nolla, täysi 4,5 cm ylempänä
const REISI_AUKKO := 45.0  # astetta: halkiosta näkyvä reiden etupinta (liuku 30 astetta)
static func peitto_reisi(p: Vector3, rj: Dictionary) -> float:
	var haara: float = rj.y_haara
	var helma: float = rj.y_hem
	if p.y >= haara or not rj.has("reisi_yla"):
		return 0.0
	var w := smoothstep(helma + REISI_HELMA, helma + REISI_HELMA + 0.045, p.y)
	var yla: Vector3 = rj.reisi_yla
	var ala: Vector3 = rj.reisi_ala
	if p.x * yla.x > 0.0 and absf(yla.y - ala.y) > 0.01:
		var akseli := yla.lerp(ala, clampf((yla.y - p.y) / (yla.y - ala.y), 0.0, 1.0))
		var kulma := absf(rad_to_deg(atan2(p.x - akseli.x, p.z - akseli.z)))  # 0 = suoraan reiden edessä (+Z)
		var aukko := (1.0 - smoothstep(REISI_AUKKO, REISI_AUKKO + 30.0, kulma)) * (1.0 - smoothstep(haara - 0.06, haara - 0.03, p.y))
		w *= 1.0 - aukko
	return REISI * w


static func peitto_tiukka(y: float, rj: Dictionary) -> float:
	var haara: float = rj.y_haara
	var yla: float = rj.y_top
	return smoothstep(haara + 0.02, haara + 0.05, y) * (1.0 - smoothstep(yla - 0.06, yla - 0.04, y))


## Mekko hahmolle: verkko luuston alle nimellä "Mekko", sama skin kuin rungolla. Palauttaa solmun (null, jos runkoa ei ole).
static func liita(c: Node3D, col: Color) -> MeshInstance3D:
	var body: MeshInstance3D = c.body_mi
	if body == null or body.mesh == null:
		return null
	var mesh := verkko(c)
	if mesh == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "Mekko"
	mi.mesh = mesh
	mi.skin = body.skin
	mi.transform = body.transform
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	m.set_shader_parameter("color", col)
	mi.material_override = m
	c.skeleton.add_child(mi)
	mi.skeleton = body.skeleton
	c.jig_mats.append(m)  # hyllyntä: samat jiggle_*-uniformit kuin iholla (character.gd _set_jiggle)
	# Mekon alle jäävä iho ja alushousut sisään (peitto_w): eivät tule kankaan läpi kävellessä, istuessa eikä hyllyessä.
	if c.body_mat != null:
		c.body_mat.set_shader_parameter("peitto", PEITTO)
	for ch: Node in c.skeleton.get_children():
		if ch is MeshInstance3D and String(ch.name).begins_with("Pants") and (ch as MeshInstance3D).material_override is ShaderMaterial:
			((ch as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("kutistus", PEITTO)
	return mi


## Säteen ja kuperan monikulmion leikkaus rivin keskeltä suuntaan d: [etäisyys, 1 / cos(säteen ja reunan normaalin
## kulma), reunan indeksi, paikka reunalla 0..1]. Kerroin muuttaa pinnan normaalin suuntaisen noston säteen suuntaiseksi.
static func _osuma(hull: PackedVector2Array, cen: Vector2, d: Vector2) -> Array:
	var best := [0.0, 1.0, 0, 0.0]
	var n := hull.size()
	for e in n:
		var e0 := hull[e]
		var ed := hull[(e + 1) % n] - e0
		var den := d.cross(ed)
		if absf(den) < 1e-9:
			continue
		var w := e0 - cen
		var t := w.cross(ed) / den
		var u := w.cross(d) / den
		if t > float(best[0]) and u >= -1e-4 and u <= 1.0001:
			var nn := Vector2(ed.y, -ed.x).normalized()
			if nn.dot(w + ed * 0.5) < 0.0:
				nn = -nn
			best = [t, 1.0 / maxf(d.dot(nn), 0.5), e, clampf(u, 0.0, 1.0)]
	return best


## Mekon verkko rungon verkon avaruudessa. Lasketaan kerran runkoa kohti (tulos rungon verkon metassa).
static func verkko(c: Node3D) -> ArrayMesh:
	var body: MeshInstance3D = c.body_mi
	if body.mesh.has_meta(AVAIN):
		return body.mesh.get_meta(AVAIN)
	var t0 := Time.get_ticks_usec()
	var sk: Skeleton3D = c.skeleton
	# Kaikki pinnat (runko, nännit, huulet, kynnet, korvat) yhteen: nänni on oma pintansa ja sen pitää jäädä mekon alle.
	var sv := PackedVector3Array()
	var sb := PackedInt32Array()
	var sw := PackedFloat32Array()
	var ix := PackedInt32Array()
	var wpv := 0
	for s in body.mesh.get_surface_count():
		var src := body.mesh.surface_get_arrays(s)
		if src[Mesh.ARRAY_VERTEX] == null or src[Mesh.ARRAY_BONES] == null or src[Mesh.ARRAY_INDEX] == null:
			continue
		var v1: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var b1: PackedInt32Array = src[Mesh.ARRAY_BONES]
		if v1.is_empty() or (wpv != 0 and b1.size() / v1.size() != wpv):
			continue
		wpv = b1.size() / v1.size()
		var base := sv.size()
		sv.append_array(v1)
		sb.append_array(b1)
		sw.append_array(PackedFloat32Array(src[Mesh.ARRAY_WEIGHTS]))
		for i: int in (src[Mesh.ARRAY_INDEX] as PackedInt32Array):
			ix.append(base + i)
	if sv.is_empty() or ix.is_empty():
		push_warning("mekko: rungon verkossa ei ole pisteitä, luita tai indeksejä (%d, %d, %d)" % [sv.size(), sb.size(), ix.size()])
		return null
	var skin: Skin = body.skin
	var kasi := {}  # sidoksen indeksi -> käden luu
	for b in skin.get_bind_count():
		var nm := String(skin.get_bind_name(b))
		if nm == "":
			nm = sk.get_bone_name(skin.get_bind_bone(b))
		nm = nm.to_lower()
		for t: String in KADET:
			if nm.contains(t):
				kasi[b] = true
	var ok := PackedByteArray()
	ok.resize(sv.size())
	for i in sv.size():
		var best := 0
		for k in wpv:
			if sw[i * wpv + k] > sw[i * wpv + best]:
				best = k
		ok[i] = 0 if kasi.has(sb[i * wpv + best]) else 1
	if OS.get_environment("MEKKO_LOKI") != "":
		var okn := 0
		var ymin := INF
		var ymax := -INF
		for i in sv.size():
			okn += ok[i]
			ymin = minf(ymin, sv[i].y)
			ymax = maxf(ymax, sv[i].y)
		var nimet := ""
		for b in mini(skin.get_bind_count(), 6):
			nimet += " '%s'/%d" % [skin.get_bind_name(b), skin.get_bind_bone(b)]
		print("MEKKO pisteitä %d (ok %d), y %.3f..%.3f, kolmioita %d, wpv %d, sidoksia %d (käsiä %d):%s" % [sv.size(), okn, ymin, ymax,
			ix.size() / 3, wpv, skin.get_bind_count(), kasi.size(), nimet])
	# Korkeudet luista ja rinnan kärjestä.
	var to_mesh := body.transform.affine_inverse()
	var geo: Dictionary = c._mpfb_bust_geo(c._mpfb_kind, body)
	var rj := rajat(sk, body, geo)
	if rj.is_empty():
		push_warning("mekko: luustossa ei ole mekon tarvitsemia luita")
		return null
	var tip_y: float = rj.tip_y
	var y_top: float = rj.y_top  # rinnan yläpuoli, kainalon alla
	var y_hem: float = rj.y_hem  # polven yläpuoli
	var y_haara: float = rj.y_haara
	var y_lantio_yla: float = rj.y_lantio_yla
	var ys := PackedFloat32Array()
	var y := y_top
	while y > y_haara:
		ys.append(y)
		y -= DY_YLA
	var n_hame := maxi(2, ceili((y - y_hem) / DY_HAME))
	var y_alku := y
	for k in n_hame + 1:
		ys.append(lerpf(y_alku, y_hem, float(k) / n_hame))
	var n := ys.size()
	if OS.get_environment("MEKKO_LOKI") != "":
		print("MEKKO y_top %.3f, kärki %.3f, y_haara %.3f, y_hem %.3f, rivejä %d" % [y_top, tip_y, y_haara, y_hem, n])
	var asc := ys.duplicate()
	asc.reverse()
	# Leikkeet: kolmion särmien ja rivin tason leikkauspisteet; jokaiselle pisteelle särmän päät ja paikka (painoja varten).
	# Rivien listat ovat tavallisia taulukoita: pakattu taulukko taulukon sisällä kopioituu luettaessa, eikä append jää talteen.
	var leik: Array = []  # rivi -> [Vector2, ...]
	var lahde: Array = []  # rivi -> [ia, ib, t, ia, ib, t, ...]
	for r in n:
		leik.append([])
		lahde.append([])
	for t in range(0, ix.size(), 3):
		var ia := ix[t]
		var ib := ix[t + 1]
		var ic := ix[t + 2]
		if ok[ia] == 0 or ok[ib] == 0 or ok[ic] == 0:
			continue
		var lo := minf(sv[ia].y, minf(sv[ib].y, sv[ic].y))
		var hi := maxf(sv[ia].y, maxf(sv[ib].y, sv[ic].y))
		if hi < y_hem or lo > y_top:
			continue
		var i := asc.bsearch(lo)
		while i < n and asc[i] <= hi:
			var yy := asc[i]
			var r := n - 1 - i
			for e in 3:
				var a := ix[t + e]
				var b := ix[t + (e + 1) % 3]
				var p0 := sv[a]
				var p1 := sv[b]
				if (p0.y - yy) * (p1.y - yy) < 0.0:
					var f := (yy - p0.y) / (p1.y - p0.y)
					(leik[r] as Array).append(Vector2(lerpf(p0.x, p1.x, f), lerpf(p0.z, p1.z, f)))
					(lahde[r] as Array).append_array([a, b, f])
			i += 1
	# Rivien väliin jäävät vartalon pisteet lähimmän rivin verhoon: pieni kohouma (nänni, lonkkaluu) rivien välissä ei jää
	# verhon ulkopuolelle eikä tule kankaan läpi.
	for i in sv.size():
		if ok[i] == 0 or sv[i].y < y_hem - DY_HAME * 0.5 or sv[i].y > y_top + DY_YLA * 0.5:
			continue
		var k := asc.bsearch(sv[i].y)
		if k >= n or (k > 0 and sv[i].y - asc[k - 1] < asc[k] - sv[i].y):
			k -= 1
		var r := n - 1 - clampi(k, 0, n - 1)
		(leik[r] as Array).append(Vector2(sv[i].x, sv[i].z))
		(lahde[r] as Array).append_array([i, i, 0.0])
	# Kupera verho riveittäin ja rivin keskipiste (x = 0, z tasoitettu rivien yli: sarakkeet eivät poukkoile).
	var hullit: Array = []
	var hull_src: Array = []  # rivi -> PackedInt32Array: verhon pisteen indeksi leikkeessä
	var cz := PackedFloat32Array()
	cz.resize(n)
	for r in n:
		var pts := PackedVector2Array(leik[r] as Array)
		var hull := Geometry2D.convex_hull(pts)
		if hull.size() < 4:
			if r == 0:
				push_warning("mekko: ylärivin leike on tyhjä (y %.3f, pisteitä %d)" % [ys[0], pts.size()])
				return null
			hullit.append(hullit[r - 1])
			hull_src.append(hull_src[r - 1])
			leik[r] = leik[r - 1]
			lahde[r] = lahde[r - 1]
			cz[r] = cz[r - 1]
			continue
		hull.remove_at(hull.size() - 1)  # convex_hull sulkee monikulmion toistamalla ensimmäisen pisteen
		var idx := {}
		for i in pts.size():
			idx[pts[i]] = i
		var hs := PackedInt32Array()
		var z0 := INF
		var z1 := -INF
		for q in hull:
			hs.append(int(idx.get(q, 0)))
			z0 = minf(z0, q.y)
			z1 = maxf(z1, q.y)
		hullit.append(hull)
		hull_src.append(hs)
		cz[r] = (z0 + z1) * 0.5
	for it in 3:
		var c2 := cz.duplicate()
		for r in range(1, n - 1):
			cz[r] = (c2[r - 1] + 2.0 * c2[r] + c2[r + 1]) * 0.25
	# Näytteet: säde verhoon ja noston kerroin; painot verhon kosketuspisteestä.
	# Halkion suunta: vasemman reiden etupinnan keskikohta halkion puolivälin korkeudella (reisiluun linja polven ja lonkan
	# välillä, verhon etureuna sillä kohdalla). Reiden päällä kummankin reunan kangas seuraa samaa reittä; reisien välisellä
	# sillalla reunat seuraisivat eri luita ja halkio repeäisi vinoon.
	var a0 := atan2(HALKIO_SUUNTA.y, HALKIO_SUUNTA.x)
	var y_mid := y_hem + 0.09
	var r_mid := n - 1
	for r in n:
		if ys[r] <= y_mid:
			r_mid = r
			break
	var lonkka: Vector3 = to_mesh * sk.get_bone_global_rest(sk.find_bone("thigh_l")).origin
	var polvi: Vector3 = to_mesh * sk.get_bone_global_rest(sk.find_bone("calf_l")).origin
	var x_reisi := lerpf(polvi.x, lonkka.x, clampf((ys[r_mid] - polvi.y) / maxf(lonkka.y - polvi.y, 0.01), 0.0, 1.0))
	var etu := _osuma(hullit[r_mid], Vector2(x_reisi, cz[r_mid]), Vector2(0.0, 1.0))
	if float(etu[0]) > 0.01:
		a0 = atan2(float(etu[0]), x_reisi) - deg_to_rad(HALKIO_ULOS)
	var dirs := PackedVector2Array()
	for j in SEGS:
		var a := a0 + TAU * j / SEGS
		dirs.append(Vector2(cos(a), sin(a)))
	var raw: Array = []  # rivi -> PackedFloat32Array säde verhoon
	var kerroin: Array = []
	var luut := {}  # sidoksen indeksi -> sarake painotaulussa
	var painot: Array = []  # [rivi][sarake] -> Dictionary sidos -> paino
	for r in n:
		var hull: PackedVector2Array = hullit[r]
		var hs: PackedInt32Array = hull_src[r]
		var cen := Vector2(0.0, cz[r])
		var rr := PackedFloat32Array()
		var kk := PackedFloat32Array()
		var pr: Array = []
		for j in SEGS:
			var o := _osuma(hull, cen, dirs[j])
			# Reisien välinen silta kaarelle: askeleessa sillan keskikohta venyy reisien väliin, ja suorana se leikkaisi
			# reiden sisäpintaa haaran alla.
			if ys[r] < y_haara and hull[int(o[2])].distance_to(hull[(int(o[2]) + 1) % hull.size()]) > SILTA_MIN:
				o[0] = float(o[0]) + SILTA_KOHO * sin(PI * float(o[3]))
			rr.append(o[0])
			kk.append(o[1])
			var e: int = o[2]
			var u: float = o[3]
			# Pitkä silta (reisien väli): kangas pysyy sillan päissä kiinni omassa reidessään ja venyy vasta keskeltä. Tasaisesti
			# vaihtuvilla painoilla silta olisi askeleessa suora jänne reidestä toiseen, ja taakse jäävän reiden pyöreä
			# sisätakapinta tulisi sen läpi (jopa 4 cm).
			if hull[e].distance_to(hull[(e + 1) % hull.size()]) > SILTA_MIN:
				u = smoothstep(SILTA_KIINNI, 1.0 - SILTA_KIINNI, u)
			var acc := {}
			for pari: Array in [[hs[e], 1.0 - u], [hs[(e + 1) % hs.size()], u]]:
				var li: int = pari[0]
				var f: float = lahde[r][li * 3 + 2]
				for paa: Array in [[lahde[r][li * 3], 1.0 - f], [lahde[r][li * 3 + 1], f]]:
					var vi: int = paa[0]
					for k in wpv:
						var w := sw[vi * wpv + k] * float(pari[1]) * float(paa[1])
						if w > 0.0:
							var bn := sb[vi * wpv + k]
							acc[bn] = float(acc.get(bn, 0.0)) + w
							if not luut.has(bn):
								luut[bn] = luut.size()
			pr.append(acc)
		raw.append(rr)
		kerroin.append(kk)
		painot.append(pr)
	# Rivit: rinnan kärki, lantion levein kohta ja vyötärö.
	var summa := PackedFloat32Array()
	for r in n:
		var s := 0.0
		for j in SEGS:
			s += (raw[r] as PackedFloat32Array)[j]
		summa.append(s)
	var r_rinta := 0
	var r_lantio := -1
	for r in n:
		if absf(ys[r] - tip_y) < absf(ys[r_rinta] - tip_y):
			r_rinta = r
		if ys[r] <= y_lantio_yla and ys[r] >= y_haara and (r_lantio < 0 or summa[r] > summa[r_lantio]):
			r_lantio = r
	if r_lantio < 0:
		r_lantio = n / 2
	var r_vyotaro := r_rinta
	for r in range(r_rinta, r_lantio):
		if summa[r] < summa[r_vyotaro]:
			r_vyotaro = r
	# Säde nostettuna pinnasta; alaraja (rmin) pitää vartalon mekon sisällä muokkausten jälkeen.
	var R: Array = []
	var rmin: Array = []
	for r in n:
		var off := lerpf(OFF_REUNA, OFF_YLA, smoothstep(0.0, 3.0, float(r)))
		off = lerpf(off, OFF_ALA, smoothstep(float(r_vyotaro), float(r_lantio), float(r)))
		var rr := PackedFloat32Array()
		var mn := PackedFloat32Array()
		for j in SEGS:
			var base: float = (raw[r] as PackedFloat32Array)[j]
			var k: float = (kerroin[r] as PackedFloat32Array)[j]
			rr.append(base + off * k)
			mn.append(base + minf(off, 0.005) * k)
		R.append(rr)
		rmin.append(mn)
	# Painot tauluksi ennen kiristystä: kiristetty kohta perii painonsa sieltä, mistä kangas on jännitetty.
	var y_halkio := minf(y_hem + HALKIO * (ys[r_lantio] - y_hem), y_haara - PEITTO_ALA - PEITTO_HALKIO)
	var r_halkio := n - 1
	for r in n:
		if ys[r] <= y_halkio:
			r_halkio = r
			break
	var nb := luut.size()
	var W: Array = []  # [rivi] -> PackedFloat32Array (SEGS * nb)
	for r in n:
		var row := PackedFloat32Array()
		row.resize(SEGS * nb)
		for j in SEGS:
			var acc: Dictionary = painot[r][j]
			for bn: int in acc:
				row[j * nb + int(luut[bn])] = acc[bn]
		W.append(row)
	# Kireä kangas pystysuunnassa. Kohta, jonka kiristys nostaa irti omasta pinnastaan, liikkuu sen kohdan mukana, josta
	# kangas on jännitetty (rinnan alla rinnan, ei vyötärön mukana): painot peritään nostetun matkan mukaan, täysin
	# NOSTO_T:n kohdalla. Muuten rinta kääntyy asennossa eri luiden mukana kuin kangas ja tulee sen läpi.
	for r in range(r_rinta + 1, r_lantio + 1):  # rinnan alta vyötärölle: ei käänny rinnan alle
		var dy := ys[r - 1] - ys[r]
		for j in SEGS:
			var raja: float = R[r - 1][j] - K_RINTA * dy
			if raja > R[r][j]:
				var f := clampf((raja - R[r][j]) / NOSTO_T, 0.0, 1.0)
				for b in nb:
					W[r][j * nb + b] = lerpf(W[r][j * nb + b], W[r - 1][j * nb + b], f)
				R[r][j] = raja
	for r in range(r_lantio - 1, r_rinta, -1):  # lantiolta ylös: ristiselän notko jää osin sillaksi
		var dy := ys[r] - ys[r + 1]
		for j in SEGS:
			var raja: float = R[r + 1][j] - K_SELKA * dy
			if raja > R[r][j]:
				var f := clampf((raja - R[r][j]) / NOSTO_T, 0.0, 1.0)
				for b in nb:
					W[r][j * nb + b] = lerpf(W[r][j * nb + b], W[r + 1][j * nb + b], f)
				R[r][j] = raja
	for j in SEGS:  # kynähame: sarakkeen leveimmän kohdan alla ei levene ja kapenee korkeintaan K_HAME
		var lev := r_vyotaro
		for r in range(r_vyotaro, n):
			if ys[r] < y_haara - 0.04:
				break
			if R[r][j] > R[lev][j]:
				lev = r
		for r in range(lev + 1, n):
			var dy := ys[r - 1] - ys[r]
			var v: float = maxf(rmin[r][j], minf(R[r][j], R[r - 1][j]))
			# Painot pysyvät omina (reisi): pakaran alla riippuva kangas kulkee reiden mukana. Lantiolta perityillä painoilla
			# taakse heilahtava reisi tulisi kankaan läpi.
			R[r][j] = maxf(v, R[r - 1][j] - K_HAME * dy)
	for it in 2:  # tasoitus kehän suunnassa (verhon kulmat) ja hameessa pystysuunnassa; vartalo pysyy sisällä
		for r in n:
			var o: PackedFloat32Array = (R[r] as PackedFloat32Array).duplicate()
			for j in SEGS:
				R[r][j] = maxf(rmin[r][j], (o[(j + SEGS - 1) % SEGS] + 2.0 * o[j] + o[(j + 1) % SEGS]) * 0.25)
		for j in SEGS:
			var prev: float = R[r_lantio][j]
			for r in range(r_lantio + 1, n - 1):
				var cur: float = R[r][j]
				R[r][j] = maxf(rmin[r][j], (prev + 2.0 * cur + R[r + 1][j]) * 0.25)
				prev = cur
	# Painojen tasoitus verkon yli (sauman yli vain halkion yläpuolella).
	for it in 1:
		var W2: Array = []
		for r in n:
			var cur: PackedFloat32Array = W[r]
			var up: PackedFloat32Array = W[maxi(r - 1, 0)]
			var dn: PackedFloat32Array = W[mini(r + 1, n - 1)]
			var row := PackedFloat32Array()
			row.resize(SEGS * nb)
			var auki := r >= r_halkio
			for j in SEGS:
				var jl := (j + SEGS - 1) % SEGS
				var jr := (j + 1) % SEGS
				if auki and j == 0:
					jl = 0  # halkion reuna: ei tasoitusta toiselta puolelta
				if auki and j == SEGS - 1:
					jr = SEGS - 1
				for b in nb:
					row[j * nb + b] = (cur[j * nb + b] * 2.0 + cur[jl * nb + b] + cur[jr * nb + b] + up[j * nb + b] + dn[j * nb + b]) / 6.0
			W2.append(row)
		W = W2
	var sidokset := PackedInt32Array()
	sidokset.resize(nb)
	for bn: int in luut:
		sidokset[int(luut[bn])] = bn
	# Pisteet: SEGS + 1 saraketta (sauma halkion suunnassa), halkion riveillä reunat erilleen.
	var cols := SEGS + 1
	var P := PackedVector3Array()
	P.resize(n * cols)
	for r in n:
		var auki := 0.0
		if r >= r_halkio:
			auki = HALKIO_W * 0.5 * pow(clampf((y_halkio - ys[r]) / maxf(y_halkio - y_hem, 0.001), 0.0, 1.0), 0.8)
		for j in cols:
			var d := dirs[j % SEGS]
			var rad: float = R[r][j % SEGS]
			var p := Vector3(d.x * rad, ys[r], cz[r] + d.y * rad)
			if auki > 0.0:
				var tan := Vector3(-d.y, 0.0, d.x)  # kasvavan kulman suunta
				if j <= HALKIO_N:
					p += tan * auki * (1.0 - float(j) / HALKIO_N)
				elif j >= SEGS - HALKIO_N:
					p -= tan * auki * (1.0 - float(SEGS - j) / HALKIO_N)
			P[r * cols + j] = p
	var normaalit := PackedVector3Array()
	normaalit.resize(n * cols)
	for r in n:
		var auki := r >= r_halkio
		for j in cols:
			var jl := j - 1
			var jr := j + 1
			if j == 0:
				jl = 0 if auki else SEGS - 1
			if j == SEGS:
				jr = SEGS if auki else 1
			var du := P[r * cols + jr] - P[r * cols + jl]
			var dv := P[maxi(r - 1, 0) * cols + j] - P[mini(r + 1, n - 1) * cols + j]
			var nn := du.cross(dv).normalized()
			var d := dirs[j % SEGS]
			if nn.dot(Vector3(d.x, 0.0, d.y)) < 0.0:
				nn = -nn
			normaalit[r * cols + j] = nn
	var varit := PackedColorArray()
	var uvt := PackedVector2Array()
	var luu_i := PackedInt32Array()
	var luu_w := PackedFloat32Array()
	var jig := PackedByteArray()
	jig.resize(n * cols * 4)
	for r in n:
		for j in cols:
			var sj := j % SEGS
			var vari := Color(0.84, 0.84, 0.84) if r == n - 1 else (Color(0.9, 0.9, 0.9) if r == 0 else Color.WHITE)
			if OS.get_environment("MEKKO_VARIT") != "":  # tunnistus: halkion puolet, rivit ja halkion ylärivi väreinä
				vari = Color(0.2, 1.0, 1.0) if j <= HALKIO_N else (Color(1.0, 0.2, 1.0) if j >= SEGS - HALKIO_N else Color(1, 1, 1))
				if r == r_halkio:
					vari = Color(0.1, 0.9, 0.1)
				vari = vari * (0.75 if r % 2 == 0 else 1.0)
				vari = vari * (0.8 if j % 2 == 0 else 1.0)
			varit.append(vari)
			uvt.append(Vector2(float(j) / SEGS, (y_top - ys[r]) / maxf(y_top - y_hem, 0.001)))
			# Neljä painavinta luuta.
			var row: PackedFloat32Array = W[r]
			# Halkion ulompi reuna (sarake SEGS) on auki eri puolta kuin sarake 0: painot omalta puoleltaan (viereinen sarake),
			# liukuen halkion yläpäässä, jossa reunat vielä yhtyvät.
			var reuna := clampf(float(r - r_halkio + 1) / 3.0, 0.0, 1.0) if j == SEGS and r >= r_halkio else 0.0
			var valitut: Array = []
			for b in nb:
				var w := row[sj * nb + b]
				if reuna > 0.0:
					w = lerpf(w, row[(SEGS - 1) * nb + b], reuna)
				if w > 0.0005:
					valitut.append([w, sidokset[b]])
			valitut.sort_custom(func(x: Array, z: Array) -> bool: return x[0] > z[0])
			var tot := 0.0
			for k in mini(4, valitut.size()):
				tot += float(valitut[k][0])
			for k in 4:
				luu_i.append(int(valitut[k][1]) if k < valitut.size() else 0)
				luu_w.append(float(valitut[k][0]) / tot if k < valitut.size() and tot > 0.0 else 0.0)
			if not geo.is_empty():
				jig[(r * cols + j) * 4] = roundi(c._mpfb_bust_w(P[r * cols + j], geo) * 255.0)
	# Kolmiot: kiertosuunta ulkonormaalin mukaan (Godot: etupuoli myötäpäivään, eli (b-a)x(c-a) osoittaa sisään).
	var kaanna := false
	var qa := P[0]
	var qb := P[1]
	var qc := P[cols]
	if (qb - qa).cross(qc - qa).dot(normaalit[0]) > 0.0:
		kaanna = true
	var ind := PackedInt32Array()
	for r in n - 1:
		for j in SEGS:
			var i00 := r * cols + j
			var i01 := r * cols + j + 1
			var i10 := (r + 1) * cols + j
			var i11 := (r + 1) * cols + j + 1
			if kaanna:
				ind.append_array(PackedInt32Array([i00, i10, i01, i01, i10, i11]))
			else:
				ind.append_array(PackedInt32Array([i00, i01, i10, i01, i11, i10]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = P
	arr[Mesh.ARRAY_NORMAL] = normaalit
	arr[Mesh.ARRAY_COLOR] = varit
	arr[Mesh.ARRAY_TEX_UV] = uvt
	arr[Mesh.ARRAY_BONES] = luu_i
	arr[Mesh.ARRAY_WEIGHTS] = luu_w
	arr[Mesh.ARRAY_CUSTOM1] = jig
	arr[Mesh.ARRAY_INDEX] = ind
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
		Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	# Mitat testeille (hahmotarkistus.gd): rivit, halkion yläpää ja suunta, yläreuna ja helma verkon avaruudessa.
	if OS.get_environment("MEKKO_LOKI") != "":
		for r in n:
			var x1 := 0.0
			var z0 := 0.0
			var z1 := 0.0
			var bx := 0.0
			for j in SEGS:
				var q := P[r * cols + j]
				x1 = maxf(x1, absf(q.x))
				z0 = minf(z0, q.z)
				z1 = maxf(z1, q.z)
			for q2: Vector2 in hullit[r]:
				bx = maxf(bx, absf(q2.x))
			print("MEKKO rivi %2d y %.3f: puolileveys %.1f cm (vartalo %.1f), etu %.1f, taka %.1f%s" % [r, ys[r], x1 * 100.0, bx * 100.0,
				z1 * 100.0, z0 * 100.0, " rinta" if r == r_rinta else (" vyötärö" if r == r_vyotaro else (" lantio" if r == r_lantio else
				(" halkio" if r == r_halkio else "")))])
	mesh.set_meta("mekko", {"y_top": y_top, "y_hem": y_hem, "y_halkio": y_halkio, "halkio_kulma": a0, "rivit": n, "segs": SEGS,
		"ys": ys, "cz": cz,
		"y_rinta": ys[r_rinta], "y_vyotaro": ys[r_vyotaro], "y_lantio": ys[r_lantio], "ms": (Time.get_ticks_usec() - t0) / 1000.0})
	body.mesh.set_meta(AVAIN, mesh)
	return mesh
