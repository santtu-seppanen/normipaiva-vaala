extends RefCounted
## Amatööri-illan esiintymisasu (Titty Twister, tanko_game.gd; main.gd _start_tanko: baarimikko sanoo "Esiintymisasu
## tulee talon puolesta."): avonainen musta kiiltävä nahkaliivi paljaan rinnan päällä, musta nahkainen
## munakuppistringi (muotoiltu pussi edessä, ohut nauha sivuilla ja pakaroiden välissä), musta nahkainen koppalakki
## (biker- eli Muir-lakki: matala nauha, leveä litteä kupu, kiiltävä lippa ja kromiketju) ja pilottiaurinkolasit
## (Looks.add_pilotit). Paljain jaloin: tangossa pito tulee paljaista jalkapohjista ja sääristä (saksiote), eikä
## MPFB:ssä ole saappaita (shoes01 on nauhakenkä, joka näyttäisi toimistokengältä nahkastringien kanssa).
## Asu on vain esityksen hahmossa (tanko_game.gd _me): pelaajan oma ulkonäkö (Looks.player, Looks.outfit ja hat) ja
## tallennus eivät muutu, ja asu katoaa hahmon mukana esityksen lopussa.
##
## Liivi ja stringi leikataan vartalon verkon pinnasta lepoasennossa (T-asento, verkon avaruus: Y ylös, +Z eteen, m)
## implisiittisellä rajalla f(p) > 0: reunan ylittävät kolmiot leikataan rajaa pitkin (puolitushaku reunalla), joten
## reuna on sileä verkon tiheydestä riippumatta, ja uudet pisteet saavat reunan päiden luupainot lineaarisesti
## (_shell). Kuori paisutetaan normaalin suuntaan: ulkopinta, vuori ja reunan paksuus nauhana, ja luupainot ovat
## vartalon, joten asu seuraa ihoa kaikissa liikkeissä. Sukuelinten verkkoa ei lisätä (look.genitals = false): pussi on
## muotoiltu kupu stringin omassa kuoressa, joten mikään ei tule sen läpi. Läpimenot mitataan numeroina (lapimenot).

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")

const NAHKA := Color(0.03, 0.028, 0.03)
const KROMI := Color(0.88, 0.88, 0.9)
const LINSSI := Color(0.05, 0.06, 0.055)
## Liivi: ulkopinta ja vuori ihosta (m). Stringi: nauha ja pussin pohja, pussin kupu (PUSSI_D) lisää.
const LIIVI_ULKO := 0.009
const LIIVI_SISA := 0.004
const STRINGI_ULKO := 0.0032
const STRINGI_SISA := 0.0008
const PUSSI_D := 0.04
const NAUHA_H := 0.013  # stringin vyönauhan leveys
## Asun alla iho painuu sisään (tiukka nahka, _inset_body, _iho_d): liivin ja stringin keskellä näin paljon. Liivin
## reunalla ei lainkaan; stringin reunalla ja sen vieressä IHO_REUNA, joka häviää REUNA_LEVEYS:n matkalla (ei pussin
## alaosassa eikä kiilassa, al alle REUNA_AL).
const IHO_LIIVI := 0.006
const IHO_STRINGI := 0.007
const IHO_REUNA := 0.005
const REUNA_LEVEYS := 0.035
const REUNA_AL := 92.0
## Luupainojen tasoitus asun reunan ympäriltä (_smooth_weights): kaistan puolileveys ja kierrokset.
const PAINO_KAISTA := 0.05
const PAINO_KIERROKSET := 30
const NARU_W := 0.0065  # takanauhan puolileveys pakaroiden välissä
const KIILA_W := 0.008  # haarakiilan puolileveys haaran alla
const KIILA_AL := 70.0  # haaran alapinta ulottuu tähän kulmaan asti (al, astetta), siitä ylöspäin etukappale
## Kapeat osat (haarakiila, pussin alareuna haaran alla ja takanauha pakaroiden välissä) ovat "pehmeitä": oikea
## stringi painuu haarassa ja pakaroiden välissä pehmytkudokseen, ja reidet ja pakarat painuvat sen päälle liikkeessä.
## Lapimenot laskee niiden alle painuvan ihon erikseen (sallittu PEHMEA_MM asti, ulkoa ei näy: haara34/haarasivu-kuvat).
## Haaran alla keskiviivalla skinnattu iho (pelvis) laskeutuu kävellessä ja tanssiessa 7-9 mm kiilan alle.
const PEHMEA_MM := 9.0
const PEHMEA_AL := KIILA_AL + 8.0  # pussin alareuna kiilan yläpuolella kuuluu vielä haaran alle
## Koppalakki lippiksen avaruudessa (Looks.CAP_OFFSET pääluun lepopaikasta, -Z eteen, kallon keskipiste Looks.CAP_C).
const LAKKI_ETU_Y := -0.002  # nauhan alareuna otsalla
const LAKKI_TAKA_Y := -0.034  # ja niskassa
const LAKKI_NAUHA := 0.04  # nauhan korkeus
const LAKKI_LIPPA := 0.055  # lipan pituus keskeltä
const LAKKI_LIPPA_KULMA := 34.0  # lipan kallistus vaakatasosta alas (astetta)
const LAKKI_LIPPA_KAARI := 62.0  # lipan kiinnityskaari keskeltä sivuille (astetta)

static var _cache := {}


## Esityksen look pelaajan lookista: ei paitaa, housuja eikä sukuelinten verkkoa (asu tuo omat), paljaat jalat, ei
## pelaajan lippistä. Pelaajan vartalo, iho, hiukset, parta, kello ja rannekoru pysyvät.
static func look(base: Dictionary) -> Dictionary:
	var l: Dictionary = base.duplicate(true)
	for k in ["tracksuit", "stripe_color", "jeans", "belt_y", "belt_col", "pants_puff", "shirt_puff", "flannel", "workwear",
			"net_shirt", "suspenders", "ski_suit", "vest_open", "sleeve_x", "triple_stripe", "grime"]:
		l.erase(k)
	l.merge({"mpfb_shirt": "none", "mpfb_pants": "none", "genitals": false, "shoe": "paljas", "barefoot": true,
		"stripes": false, "cap": "", "amatoori_asu": true}, true)
	return l


## Pukee asun hahmolle (Looks.make(parent, look(...))): lakki ensin (tukka painetaan nauhan alle), sitten lasit, liivi
## ja stringi. Palauttaa lisätyt solmut.
static func pue(c: Node3D) -> Array:
	var out: Array = []
	out.append(add_lakki(c))
	out.append(Looks.add_pilotit(c, KROMI, LINSSI))
	var L := _landmarks(c)
	c.set_meta("asu_L", L)  # lapimenot: mitat alkuperäisestä verkosta (iho painetaan myöhemmin sisään)
	var key := "%s/%s" % [c.get("_mpfb_kind"), c.body_mi.mesh.get_rid()]
	if not Lukko.on(_cache, key):
		var w := _smooth_weights(c.body_mi.mesh, L)
		var liivi := _vest_mesh(c.body_mi.mesh, L, w)
		var stringi := _thong_mesh(c.body_mi.mesh, L, w)
		_materials(liivi, true)
		_materials(stringi, false)
		Lukko.aseta(_cache, key, {"liivi": liivi, "stringi": stringi, "painot": w})
	var meshes: Dictionary = Lukko.hae(_cache, key)
	_inset_body(c, L, key, meshes.painot)
	out.append(_skinned(c, "Nahkaliivi", meshes.liivi))
	out.append(_skinned(c, "Munakuppistringi", meshes.stringi))
	c.set_meta("amatoori_asu", true)
	return out


static func _mat(vest: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/nahka.gdshader")
	m.set_shader_parameter("nahka", NAHKA)
	if vest:
		m.set_shader_parameter("tikki", 0.0065)
		m.set_shader_parameter("kaanne", 0.0035)
		m.set_shader_parameter("sivusauma", 1.0)
	else:
		m.set_shader_parameter("tikki", 0.0026)
		m.set_shader_parameter("kaanne", 0.0012)
	return m


## Ihon luupainoilla kulkeva osa luurangon lapseksi (kuten character.gd:n nännipala): sama Skin ja paikka kuin rungolla.
## Materiaalit ovat verkon pinnoissa (_materials, välimuistissa verkon mukana): hahmokohtainen material_override tai
## pinnan ohitus antoi hahmon vapautuksessa "material is null" -virheitä.
static func _skinned(c: Node3D, nm: String, mesh: ArrayMesh) -> MeshInstance3D:
	var body: MeshInstance3D = c.body_mi
	var sk: Skeleton3D = c.skeleton
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.skin = body.skin
	mi.transform = body.transform
	sk.add_child(mi)
	mi.skeleton = mi.get_path_to(sk)
	mi.set_meta("asu", true)
	return mi


## Asun alla oleva iho painetaan sisään kuin tiukan nahan alla: haaran ja olkapään taipeissa skinnatun ihon poimu ei
## nouse asun läpi. Vain tämän hahmon vartalon verkko vaihtuu kopioon (välimuistissa avaimella), siirtymä on asun
## keskellä IHO_LIIVI/IHO_STRINGI ja reunoilla nolla (f:n mukaan), joten iho kohtaa asun reunan. Normaali on saman
## paikan pisteiden keskiarvo, ettei UV-saumaan tule rakoa.
static func _inset_body(c: Node3D, L: Dictionary, key: String, w: Array) -> void:
	var src: ArrayMesh = c.body_mi.mesh
	var ik := key + "/iho"
	if not Lukko.on(_cache, ik):
		var out := ArrayMesh.new()
		for s in src.get_surface_count():
			var arr := src.surface_get_arrays(s)
			if s == 0:
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				var acc := {}
				for i in vs.size():
					var kk := Vector3i(roundi(vs[i].x * 20000.0), roundi(vs[i].y * 20000.0), roundi(vs[i].z * 20000.0))
					acc[kk] = (acc.get(kk, Vector3.ZERO) as Vector3) + ns[i]
				var moved := PackedVector3Array(vs)
				for i in vs.size():
					var d := _iho_d(vs[i], L)
					if d > 0.0:
						var kk := Vector3i(roundi(vs[i].x * 20000.0), roundi(vs[i].y * 20000.0), roundi(vs[i].z * 20000.0))
						moved[i] = vs[i] - (acc[kk] as Vector3).normalized() * d
				arr[Mesh.ARRAY_VERTEX] = moved
				arr[Mesh.ARRAY_BONES] = w[0]
				arr[Mesh.ARRAY_WEIGHTS] = w[1]
			var fmt := src.surface_get_format(s)
			var flags := fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			for sh in [Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT,
					Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT]:
				flags |= fmt & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << sh)
			out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr, [], {}, flags)
			out.surface_set_material(s, src.surface_get_material(s))
		out.shadow_mesh = src.shadow_mesh
		for mk in src.get_meta_list():
			out.set_meta(mk, src.get_meta(mk))
		Lukko.aseta(_cache, ik, out)
	c.body_mi.mesh = Lukko.hae(_cache, ik)


## Ihon sisäänpainuma pisteessä p (m): liivin alla keskellä IHO_LIIVI ja reunalla nolla; stringin alla IHO_STRINGI
## jo 8 mm reunasta (kapea vyönauha ja pussin yläreuna ovat kokonaan painuneen ihon päällä), reunalla IHO_REUNA ja
## stringin ulkopuolella IHO_REUNA vähenee nollaan REUNA_LEVEYS:n matkalla: tiukka nauha painaa vierestä ihoa, joten
## nivustaipeen ja lonkan poimu ei nouse nauhan reunan yli. Reunan rako peittyy nauhan reunapinnalla (commit edge_drop).
static func _iho_d(p: Vector3, L: Dictionary) -> float:
	var tf := _thong_f(p, L)
	var r := _reuna_d(p, L)
	var dt := 0.0
	if tf >= 0.0:
		dt = r + (IHO_STRINGI - r) * smoothstep(0.0, 0.008, tf)
	elif tf > -REUNA_LEVEYS:
		dt = r * (1.0 - smoothstep(0.0, REUNA_LEVEYS, -tf))
	return maxf(IHO_LIIVI * smoothstep(0.004, 0.03, _vest_f(p, L)), dt)


## Reunan painuma: vyönauhan ja pussin yläosan ympärillä IHO_REUNA, mutta ei pussin alaosassa eikä haarakiilassa
## (al -35...92°): siellä reisi ei nouse nauhan yli, ja painuman vuoksi syvempi reunapinta näkyisi alhaalta evänä.
static func _reuna_d(p: Vector3, L: Dictionary) -> float:
	var al := _al(p, L)
	return IHO_REUNA * (1.0 - smoothstep(-50.0, -35.0, al) * (1.0 - smoothstep(REUNA_AL, REUNA_AL + 14.0, al)))


## Luupainot tasoitetaan asun reunojen ympäriltä (PAINO_KAISTA reunan molemmin puolin) vartalon verkkoa pitkin, ja
## samoja painoja käyttävät sekä asu (Kuori) että asun alla oleva iho (_inset_body). Vartalon painoissa on nivustaipeen,
## vyötärön ja rinnan kohdalla jyrkkiä eroja (reiden paino 0,25 -> 0,14 puolessatoista sentissä): kun reisi tai selkä
## taipuu, reunan vieressä oleva iho liukuu eri tavalla kuin asun reuna ja poimuuntuu sen päälle (2-6 mm). Tasoitettuna
## reunan molemmin puolin oleva iho ja asu liikkuvat yhdessä, ja poimu siirtyy paljaalle iholle kaistan ulkopuolelle.
## Tasoitus kulkee verkon särmiä pitkin (ei 3D-etäisyyden mukaan), joten reisien sisäpintojen painot eivät sekoitu
## haaran yli. Palauttaa [luut, painot] vartalon pinnalle 0 (sama luiden määrä pistettä kohti kuin verkossa).
static func _smooth_weights(src: Mesh, L: Dictionary) -> Array:
	var a := src.surface_get_arrays(0)
	var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var BI: PackedInt32Array = PackedInt32Array(a[Mesh.ARRAY_BONES])
	var BW: PackedFloat32Array = PackedFloat32Array(a[Mesh.ARRAY_WEIGHTS])
	var IX: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var n := V.size()
	var per := BI.size() / n
	var canon := PackedInt32Array()
	canon.resize(n)
	var seen := {}
	for i in n:
		var k := Vector3i(roundi(V[i].x * 20000.0), roundi(V[i].y * 20000.0), roundi(V[i].z * 20000.0))
		canon[i] = seen.get(k, i)
		if canon[i] == i:
			seen[k] = i
	# Kaista: |f| < PAINO_KAISTA liivin tai stringin reunasta (vain vartalon keskiosa: kädet ja jalat eivät kuulu).
	var s := PackedFloat32Array()
	s.resize(n)
	var slot := {}  # kaistan piste -> paikka taulukoissa
	var band := PackedInt32Array()
	for i in n:
		if canon[i] != i or absf(V[i].x) > 0.26 or V[i].y < float(L.yb) - 0.1 or V[i].y > float(L.N) + 0.06:
			continue
		var sv := 1.0 - smoothstep(0.0, PAINO_KAISTA, absf(_vest_f(V[i], L)))
		var st := 1.0 - smoothstep(0.0, PAINO_KAISTA, absf(_thong_f(V[i], L)))
		s[i] = maxf(sv, st)
		if s[i] > 0.0:
			slot[i] = band.size()
			band.append(i)
	# Naapurit (topologiset pisteet) ja kaistan ulkopuoliset naapurit kiinteinä ankkureina.
	var nb := {}
	for t in range(0, IX.size(), 3):
		for e in 3:
			var ca := canon[IX[t + e]]
			var cb := canon[IX[t + (e + 1) % 3]]
			if slot.has(ca):
				if not nb.has(ca):
					nb[ca] = {}
				nb[ca][cb] = true
			if slot.has(cb):
				if not nb.has(cb):
					nb[cb] = {}
				nb[cb][ca] = true
	var nodes := PackedInt32Array(band)  # kaista + ankkurit
	var idx := slot.duplicate()
	for v: int in nb:
		for u: int in nb[v]:
			if not idx.has(u):
				idx[u] = nodes.size()
				nodes.append(u)
	var bones := {}
	for v in nodes:
		for k in per:
			if BW[v * per + k] > 0.0 and not bones.has(BI[v * per + k]):
				bones[BI[v * per + k]] = bones.size()
	var K := bones.size()
	var W := PackedFloat32Array()
	W.resize(nodes.size() * K)
	for r in nodes.size():
		var v := nodes[r]
		for k in per:
			if BW[v * per + k] > 0.0:
				W[r * K + int(bones[BI[v * per + k]])] += BW[v * per + k]
	var nbr: Array = []
	nbr.resize(band.size())
	for r in band.size():
		var lst := PackedInt32Array()
		for u: int in nb.get(band[r], {}):
			lst.append(int(idx[u]))
		nbr[r] = lst
	var W2 := PackedFloat32Array(W)
	for it in PAINO_KIERROKSET:
		for r in band.size():
			var lst: PackedInt32Array = nbr[r]
			if lst.is_empty():
				continue
			var lam := 0.5 * s[band[r]] / float(lst.size())
			for b in K:
				var avg := 0.0
				for q in lst:
					avg += W[q * K + b]
				W2[r * K + b] = W[r * K + b] * (1.0 - 0.5 * s[band[r]]) + avg * lam
		for r in band.size():
			for b in K:
				W[r * K + b] = W2[r * K + b]
	var bone_of := PackedInt32Array()
	bone_of.resize(K)
	for bi: int in bones:
		bone_of[int(bones[bi])] = bi
	var out_bi := {}
	var out_bw := {}
	for r in band.size():
		var order := range(K)
		order.sort_custom(func(x: int, y: int) -> bool: return W[r * K + x] > W[r * K + y])
		var tot := 0.0
		for k in mini(per, K):
			tot += W[r * K + int(order[k])]
		var obi := PackedInt32Array()
		var obw := PackedFloat32Array()
		for k in per:
			var ok := k < K and W[r * K + int(order[k])] > 0.0
			obi.append(bone_of[int(order[k])] if ok else 0)
			obw.append(W[r * K + int(order[k])] / tot if ok else 0.0)
		out_bi[band[r]] = obi
		out_bw[band[r]] = obw
	for i in n:
		var c := canon[i]
		if out_bi.has(c):
			var obi: PackedInt32Array = out_bi[c]
			var obw: PackedFloat32Array = out_bw[c]
			for k in per:
				BI[i * per + k] = obi[k]
				BW[i * per + k] = obw[k]
	return [BI, BW]


## Nahka pintaan 0 ja kromi muihin (liivin painonapit, stringin renkaat).
static func _materials(mesh: ArrayMesh, vest: bool) -> void:
	mesh.surface_set_material(0, _mat(vest))
	for s in range(1, mesh.get_surface_count()):
		var cm := StandardMaterial3D.new()
		cm.albedo_color = KROMI
		cm.metallic = 1.0
		cm.roughness = 0.16
		mesh.surface_set_material(s, cm)


## Vartalon mitat lepoasennossa (verkon avaruus): luiden paikat ja haaran alin kohta verkosta.
static func _landmarks(c: Node3D) -> Dictionary:
	var sk: Skeleton3D = c.skeleton
	var bone := func(n: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(n)).origin
	var P: float = (bone.call("pelvis") as Vector3).y
	var N: float = (bone.call("neck_01") as Vector3).y
	var ua: Vector3 = bone.call("upperarm_l")
	var vs: PackedVector3Array = c.body_mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# Haaran pohja keskiviivalla (|x| alle 1,5 mm): reisien sisäpinnat ulottuvat haaran alla lähes keskiviivaan asti
	# (kapea rako), joten väljempi raja antaisi reisien välin.
	var yb := INF
	var zb := 0.0
	for v in vs:
		if absf(v.x) < 0.0015 and v.y > P - 0.3 and v.y < P and v.y < yb:
			yb = v.y
			zb = v.z
	var L := {"P": P, "N": N, "nz": (bone.call("neck_01") as Vector3).z, "sx": absf(ua.x), "sy": ua.y, "sz": ua.z,
		"yb": yb, "zb": zb}
	# Liivi: helma vyötäröllä, kädentiet soikiona olkanivelen alla, etuaukko levenee vatsaa kohti.
	L.merge({"hem": P + 0.065, "ax": absf(ua.x) - 0.072, "ax2": absf(ua.x) - 0.012, "ay": ua.y - 0.068, "az": ua.z - 0.01,
		"open_z": 0.03})
	# Stringi: vyönauha lantion ympäri (edessä matalalla, takana pakaroiden yläpäässä), pussin kulmakeskus haarassa.
	L.merge({"wf": P - 0.022, "wb": P + 0.038, "hz": zb - 0.028, "cy": yb + 0.015, "cz": zb - 0.026})
	return L


## Liivin alue: helma, kaula-aukko, etuaukko ja kädentiet (f > 0 = liiviä, arvot noin metreinä).
static func _vest_f(p: Vector3, L: Dictionary) -> float:
	var x := absf(p.x)
	var f_hem: float = p.y - float(L.hem)
	var f_top: float = float(L.N) - p.y
	var ell := sqrt(pow(p.x / 0.08, 2.0) + pow((p.z - float(L.nz)) / 0.074, 2.0)) - 1.0
	var f_neck := maxf(ell * 0.075, (float(L.N) - 0.075) - p.y)
	var f_open := 1.0
	if p.z > float(L.open_z):
		f_open = x - lerpf(0.118, 0.068, smoothstep(float(L.hem), float(L.hem) + 0.24, p.y))  # nännit liivin alla
	var dy := (p.y - float(L.ay)) / 0.125  # syvä kädentie: ylös nostettu käsi ei osu sivukappaleeseen
	var dz := (p.z - float(L.az)) / 0.125
	var f_arm := maxf(float(L.ax) - x, (sqrt(dy * dy + dz * dz) - 1.0) * 0.1)
	var f_arm2: float = maxf(float(L.ax2) - x, (float(L.sy) - 0.06) - p.y)  # olkasauma ei ulotu olkapään päälle
	return minf(minf(minf(f_hem, f_top), minf(f_neck, f_open)), minf(f_arm, f_arm2))


## Pussin puolileveys pisteessä p (kulma al astetta haaran keskuksesta: 0 = alas, + = eteen, - = taakse; haaran
## alapinta noin -50..76, häpyluun etupinta 76..120): edessä V nivustaipeita pitkin vyönauhan kulmista (±6,8 cm) haaran
## etureunaan, haaran alla (al alle KIILA_AL) kapea kiila (KIILA_W), joka ei ulotu reisien sisäpinnoille (reidet ovat
## haaran alla aivan keskiviivan vieressä), ja takana pakaroiden välissä kapea nauha.
static func _pouch_hw(p: Vector3, L: Dictionary) -> float:
	var al := _al(p, L)
	if al < -18.0:
		return NARU_W
	if al < 2.0:
		return lerpf(NARU_W, KIILA_W, (al + 18.0) / 20.0)
	return KIILA_W + 0.06 * pow(smoothstep(KIILA_AL, 116.0, al), 0.7)


static func _waist_top(p: Vector3, L: Dictionary) -> float:
	var phi := atan2(p.x, p.z - float(L.hz))
	return float(L.wf) + (float(L.wb) - float(L.wf)) * (1.0 - cos(phi)) * 0.5 + 0.012 * pow(sin(phi), 2.0)


static func _al(p: Vector3, L: Dictionary) -> float:
	return rad_to_deg(atan2(p.z - float(L.cz), float(L.cy) - p.y))


## Stringin alue: vyönauha (yhdiste) etukappale, haarakiila ja takanauha (f > 0 = stringiä).
static func _thong_f(p: Vector3, L: Dictionary) -> float:
	var top := _waist_top(p, L)
	var f_band := NAUHA_H * 0.5 - absf(p.y - (top - NAUHA_H * 0.5))
	var f_p := minf(minf(_pouch_hw(p, L) - absf(p.x), top - p.y), p.y - (float(L.yb) - 0.003))
	return maxf(f_band, f_p) if p.y > float(L.yb) - 0.12 and p.y < float(L.P) + 0.15 else -1.0


## Pussin kupu: etukappaleen keskeltä eteen ja hieman alas (sileä suunta haaran keskuksesta ja eteenpäin, ei pisteen
## normaalia, joka tekisi kuprun), reunoilla nolla (d = etäisyys kuoren reunasta). Kupu on nivusten välissä edessä,
## ei haaran alla, ettei se osu reisiin askeleessa.
static func _pouch_push(p: Vector3, _n: Vector3, d: float, L: Dictionary) -> Vector3:
	var al := _al(p, L)
	var v := (al - 90.0) / 30.0
	if absf(v) >= 1.0:
		return Vector3.ZERO
	var lat := absf(p.x) / maxf(_pouch_hw(p, L), 0.03)
	if lat >= 1.0:
		return Vector3.ZERO
	var b := pow(1.0 - v * v, 1.1) * pow(1.0 - lat * lat, 1.3) * smoothstep(0.0, 0.03, d)
	var rad := Vector3(0.0, p.y - float(L.cy), p.z - float(L.cz)).normalized()
	return (rad * 0.4 + Vector3(0.0, -0.3, 0.95).normalized() * 0.6).normalized() * PUSSI_D * b


static func _vest_mesh(src: Mesh, L: Dictionary, w: Array) -> ArrayMesh:
	var k := Kuori.new()
	k.build(src, func(p: Vector3) -> float: return _vest_f(p, L), 1, w)
	# Reunassa paksumpi kantti (1,2 cm).
	var mesh := k.commit(func(_p: Vector3, d: float) -> float:
		return LIIVI_ULKO + 0.003 * (1.0 - smoothstep(0.0, 0.012, d)),
		LIIVI_SISA, Callable(), Callable())
	# Painonapit etukappaleiden reunoissa (kromi): kolme kummallakin puolella, 2 cm reunasta.
	var studs := SurfaceTool.new()
	studs.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
	studs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		for y: float in [float(L.hem) + 0.06, float(L.hem) + 0.16, float(L.hem) + 0.26]:
			var o := k.find_outer(func(p: Vector3, d: float) -> float:
				return absf(p.y - y) * 3.0 + absf(d - 0.02) * 4.0 + (0.0 if p.z > 0.06 and signf(p.x) == s else 10.0))
			if o >= 0:
				k.add_stud(studs, o, 0.0062, 0.0028)
	mesh = studs.commit(mesh)
	mesh.set_meta("paksuus", k.thick)
	return mesh


static func _thong_mesh(src: Mesh, L: Dictionary, w: Array) -> ArrayMesh:
	var k := Kuori.new()
	k.build(src, func(p: Vector3) -> float: return _thong_f(p, L), 2, w)
	# Reunoissa pyöristetty kantti (+1,5 mm), takana pakaroiden välissä paksumpi nauha.
	var mesh := k.commit(func(p: Vector3, d: float) -> float:
		return STRINGI_ULKO + 0.0018 * smoothstep(-0.02, -0.06, p.z) + 0.0015 * (1.0 - smoothstep(0.0, 0.006, d)), STRINGI_SISA,
		func(p: Vector3, n: Vector3, d: float) -> Vector3: return _pouch_push(p, n, d, L),
		func(p: Vector3) -> bool: return _al(p, L) > 4.0 and p.y < _waist_top(p, L) - NAUHA_H * 0.6 and absf(p.x) < _pouch_hw(p, L) - 0.001, 8,
		func(p: Vector3) -> float: return _reuna_d(p, L) + 0.001 * signf(_reuna_d(p, L)))
	# Kromirenkaat etukappaleen yläkulmissa, joissa sivunauha kiinnittyy (O-rengasstringi).
	var rings := SurfaceTool.new()
	rings.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
	rings.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		var o := k.find_outer(func(p: Vector3, _d: float) -> float:
			var top := _waist_top(p, L)
			return absf(p.x - s * (KIILA_W + 0.068)) * 4.0 + absf(p.y - (top - NAUHA_H * 0.5)) * 6.0 + (0.0 if p.z > 0.0 else 10.0))
		if o >= 0:
			k.add_ring(rings, o, 0.0085, 0.0016)
	mesh = rings.commit(mesh)
	mesh.set_meta("paksuus", k.thick)
	return mesh


## Vartalon pinnasta leikattu kuori (ks. tiedoston alku). build: leikkaus rajaa pitkin; commit: ulkopinta (osa 0 tai
## pussi 3), vuori (1) ja reunan paksuus (2) samaan pintaan, UV2 = (etäisyys reunasta, matka reunaa pitkin), CUSTOM0 =
## (lepopaikka, osa). Godotin etupinnat kiertävät myötäpäivään: ristitulo osoittaa poispäin katsojasta.
class Kuori:
	var V: PackedVector3Array
	var N: PackedVector3Array
	var UV: PackedVector2Array
	var BI: PackedInt32Array
	var BW: PackedFloat32Array
	var per := 4
	var canon := PackedInt32Array()
	var cn := PackedVector3Array()
	var f := PackedFloat32Array()
	var inside: Callable
	var ov := PackedVector3Array()  # leikattu pinta ihon tasolla (lepoasento)
	var on := PackedVector3Array()
	var ouv := PackedVector2Array()
	var obi := PackedInt32Array()
	var obw := PackedFloat32Array()
	var otopo := PackedInt32Array()  # topologinen piste (UV-saumojen kaksoispisteet yhdeksi)
	var vmap := PackedInt32Array()
	var emap := {}
	var etopo := {}
	var tris := PackedInt32Array()
	var dist := PackedFloat32Array()
	var arc := PackedFloat32Array()
	var outer := PackedVector3Array()  # ulkopinnan paikat (commit)
	var onrm := PackedVector3Array()
	var thick := PackedFloat32Array()  # ulkopinnan etäisyys ihosta
	var face_sign := -1.0

	## levels: tihennyskierrokset rajan lähellä (_refine), jotta kapeat osat (vyönauha, takanauha) eivät putoa harvan
	## verkon kolmioiden väliin.
	func build(src: Mesh, f_in: Callable, levels := 0, w: Array = []) -> void:
		inside = f_in
		var a := src.surface_get_arrays(0)
		V = a[Mesh.ARRAY_VERTEX]
		N = a[Mesh.ARRAY_NORMAL]
		UV = a[Mesh.ARRAY_TEX_UV]
		BI = a[Mesh.ARRAY_BONES] if w.is_empty() else (w[0] as PackedInt32Array).duplicate()  # pakatut taulukot ovat viittauksia
		BW = a[Mesh.ARRAY_WEIGHTS] if w.is_empty() else (w[1] as PackedFloat32Array).duplicate()
		var IX: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		per = BI.size() / V.size()
		_weld()
		IX = _fill_holes(IX)
		_weld()
		for lev in levels:
			IX = _refine(IX)
			_weld()
		var nv := V.size()
		f.resize(nv)
		for i in nv:
			f[i] = inside.call(V[i])
		vmap.resize(nv)
		vmap.fill(-1)
		var sgn := 0.0
		for t in range(0, IX.size(), 3):
			var i0 := IX[t]
			var i1 := IX[t + 1]
			var i2 := IX[t + 2]
			if t < 3000:
				sgn += signf((V[i1] - V[i0]).cross(V[i2] - V[i0]).dot(N[i0] + N[i1] + N[i2]))
			var a0 := f[i0] >= 0.0
			var a1 := f[i1] >= 0.0
			var a2 := f[i2] >= 0.0
			if not (a0 or a1 or a2):
				continue
			if a0 and a1 and a2:
				_tri(_vert(i0), _vert(i1), _vert(i2))
				continue
			var poly: Array[int] = []
			var ring := [i0, i1, i2]
			for e in 3:
				var p: int = ring[e]
				var q: int = ring[(e + 1) % 3]
				if f[p] >= 0.0:
					poly.append(_vert(p))
				if (f[p] >= 0.0) != (f[q] >= 0.0):
					poly.append(_edge(p, q) if f[p] >= 0.0 else _edge(q, p))
			for e in range(1, poly.size() - 1):
				_tri(poly[0], poly[e], poly[e + 1])
		face_sign = signf(sgn) if sgn != 0.0 else -1.0
		_drop_islands()
		_edges()

	## Saman paikan pisteet (UV-saumojen kaksoispisteet) yhdeksi: canon ja yhteinen normaali cn.
	func _weld() -> void:
		var nv := V.size()
		canon.resize(nv)
		cn = PackedVector3Array()
		cn.resize(nv)
		var seen := {}
		for i in nv:
			var key := Vector3i(roundi(V[i].x * 20000.0), roundi(V[i].y * 20000.0), roundi(V[i].z * 20000.0))
			canon[i] = seen.get(key, i)
			if canon[i] == i:
				seen[key] = i
		for i in nv:
			cn[canon[i]] += N[i]

	## Uusi lähdepiste pisteiden ids painotettuna (ws): paikka, normaali, UV ja luupainot (suurimmat per kpl).
	func _new_vert(ids: Array, ws: Array) -> int:
		var p := Vector3.ZERO
		var n := Vector3.ZERO
		var uv := Vector2.ZERO
		var wd := {}
		for k in ids.size():
			var i: int = ids[k]
			var w: float = ws[k]
			p += V[i] * w
			n += N[i] * w
			uv += UV[i] * w
			for j in per:
				wd[BI[i * per + j]] = float(wd.get(BI[i * per + j], 0.0)) + BW[i * per + j] * w
		var ks := wd.keys()
		ks.sort_custom(func(x: int, y: int) -> bool: return wd[x] > wd[y])
		var tot := 0.0
		for j in mini(per, ks.size()):
			tot += float(wd[ks[j]])
		V.append(p)
		N.append(n.normalized())
		UV.append(uv)
		for j in per:
			BI.append(ks[j] if j < ks.size() else 0)
			BW.append(float(wd[ks[j]]) / tot if j < ks.size() else 0.0)
		return V.size() - 1

	## Vartalon verkon pienet aukot (nännien kohdalla on aukko, jonka character.gd:n nännipala peittää) täytetään
	## viuhkalla keskipisteeseen, ettei asuun jää reikää. Reunasilmukat alle 25 cm.
	func _fill_holes(IX: PackedInt32Array) -> PackedInt32Array:
		var cnt := {}
		for t in range(0, IX.size(), 3):
			for e in 3:
				var ca := canon[IX[t + e]]
				var cb := canon[IX[t + (e + 1) % 3]]
				var k := Vector2i(mini(ca, cb), maxi(ca, cb))
				cnt[k] = int(cnt.get(k, 0)) + 1
		var open := {}  # canon a -> [a, b]: avoin särmä kolmion kiertosuunnassa
		for t in range(0, IX.size(), 3):
			for e in 3:
				var ia := IX[t + e]
				var ib := IX[t + (e + 1) % 3]
				if int(cnt[Vector2i(mini(canon[ia], canon[ib]), maxi(canon[ia], canon[ib]))]) == 1:
					open[canon[ia]] = [ia, ib]
		var used := {}
		var out := IX.duplicate()
		for start: int in open.keys():
			if used.has(start):
				continue
			var loop: Array = []
			var cur := start
			while open.has(cur) and not used.has(cur):
				used[cur] = true
				loop.append(open[cur])
				cur = canon[open[cur][1]]
			if cur != start or loop.size() < 3:
				continue
			var perim := 0.0
			for e: Array in loop:
				perim += V[e[0]].distance_to(V[e[1]])
			if perim > 0.25:
				continue
			var ids: Array = []
			var ws: Array = []
			for e: Array in loop:
				ids.append(e[0])
				ws.append(1.0 / loop.size())
			var ci := _new_vert(ids, ws)
			for e: Array in loop:
				out.append_array([e[1], e[0], ci])
		return out

	## Yksi tihennyskierros: rajan lähellä olevat kolmiot (myös kapean osan sisältävät, kun kaikki kärjet ovat ulkona)
	## jaetaan neljään, ja naapurit jaetaan jaettujen särmien mukaan kahteen tai kolmeen (ei T-liitoksia). Särmän
	## jako päätetään paikan mukaan (canon), joten UV-sauman molemmat puolet jakautuvat samoin.
	func _refine(IX: PackedInt32Array) -> PackedInt32Array:
		var fv := PackedFloat32Array()
		fv.resize(V.size())
		for i in V.size():
			fv[i] = inside.call(V[i])
		var split := {}
		for t in range(0, IX.size(), 3):
			var i0 := IX[t]
			var i1 := IX[t + 1]
			var i2 := IX[t + 2]
			var fmax := maxf(fv[i0], maxf(fv[i1], fv[i2]))
			var fmin := minf(fv[i0], minf(fv[i1], fv[i2]))
			var L := maxf(V[i0].distance_to(V[i1]), maxf(V[i1].distance_to(V[i2]), V[i2].distance_to(V[i0])))
			if fmax > -1.5 * L and fmin < 1.5 * L:
				for e in 3:
					var ca := canon[IX[t + e]]
					var cb := canon[IX[t + (e + 1) % 3]]
					split[Vector2i(mini(ca, cb), maxi(ca, cb))] = true
		if split.is_empty():
			return IX
		var mids := {}
		var out := PackedInt32Array()
		for t in range(0, IX.size(), 3):
			var v := [IX[t], IX[t + 1], IX[t + 2]]
			var m := [-1, -1, -1]
			var ns := 0
			for e in 3:
				var ia: int = v[e]
				var ib: int = v[(e + 1) % 3]
				if split.has(Vector2i(mini(canon[ia], canon[ib]), maxi(canon[ia], canon[ib]))):
					var mk := Vector2i(mini(ia, ib), maxi(ia, ib))
					if not mids.has(mk):
						mids[mk] = _new_vert([ia, ib], [0.5, 0.5])
					m[e] = mids[mk]
					ns += 1
			if ns == 0:
				out.append_array(v)
			elif ns == 3:
				out.append_array([v[0], m[0], m[2], m[0], v[1], m[1], m[2], m[1], v[2], m[0], m[1], m[2]])
			elif ns == 1:
				var k := 0 if m[0] >= 0 else (1 if m[1] >= 0 else 2)
				out.append_array([v[k], m[k], v[(k + 2) % 3], m[k], v[(k + 1) % 3], v[(k + 2) % 3]])
			else:
				var r := (m.find(-1) + 1) % 3  # jakamaton särmä on c-a
				var va: int = v[r]
				var vb: int = v[(r + 1) % 3]
				var vc: int = v[(r + 2) % 3]
				var mab: int = m[r]
				var mbc: int = m[(r + 1) % 3]
				out.append_array([mab, vb, mbc, va, mab, mbc, va, mbc, vc])
		return out

	func _tri(a: int, b: int, c: int) -> void:
		if (ov[b] - ov[a]).cross(ov[c] - ov[a]).length_squared() < 1e-14:
			return
		tris.append_array([a, b, c])

	func _vert(i: int) -> int:
		if vmap[i] >= 0:
			return vmap[i]
		vmap[i] = ov.size()
		ov.append(V[i])
		on.append(cn[canon[i]].normalized())
		ouv.append(UV[i])
		for k in 4:
			obi.append(BI[i * per + k] if k < per else 0)
			obw.append(BW[i * per + k] if k < per else 0.0)
		otopo.append(canon[i])
		return vmap[i]

	## Reunapiste kärjestä i (sisällä) kärkeen j (ulkona): raja puolitushaulla, luupainot lineaarisesti.
	func _edge(i: int, j: int) -> int:
		var key := Vector2i(i, j)
		if emap.has(key):
			return emap[key]
		var lo := 0.0
		var hi := 1.0
		for it in 12:
			var mid := (lo + hi) * 0.5
			if float(inside.call(V[i].lerp(V[j], mid))) >= 0.0:
				lo = mid
			else:
				hi = mid
		var t := (lo + hi) * 0.5
		var o := ov.size()
		emap[key] = o
		ov.append(V[i].lerp(V[j], t))
		on.append(cn[canon[i]].normalized().lerp(cn[canon[j]].normalized(), t).normalized())
		ouv.append(UV[i].lerp(UV[j], t))
		var wd := {}
		for k in per:
			wd[BI[i * per + k]] = float(wd.get(BI[i * per + k], 0.0)) + BW[i * per + k] * (1.0 - t)
			wd[BI[j * per + k]] = float(wd.get(BI[j * per + k], 0.0)) + BW[j * per + k] * t
		var ks := wd.keys()
		ks.sort_custom(func(x: int, y: int) -> bool: return wd[x] > wd[y])
		var tot := 0.0
		for k in mini(4, ks.size()):
			tot += float(wd[ks[k]])
		for k in 4:
			obi.append(ks[k] if k < ks.size() else 0)
			obw.append(float(wd[ks[k]]) / tot if k < ks.size() else 0.0)
		var tk := Vector2i(mini(canon[i], canon[j]), maxi(canon[i], canon[j]))
		if not etopo.has(tk):
			etopo[tk] = V.size() + etopo.size()
		otopo.append(etopo[tk])
		return o

	## Pienet irralliset palat pois (muualta vartalosta rajan sisään osuneet kolmiot): alle 6 cm².
	func _drop_islands() -> void:
		var par := {}
		var find := func(x: int) -> int:
			var r := x
			while par.get(r, r) != r:
				r = par[r]
			return r
		for t in range(0, tris.size(), 3):
			var r0: int = find.call(otopo[tris[t]])
			for e in [1, 2]:
				var r1: int = find.call(otopo[tris[t + e]])
				if r1 != r0:
					par[r1] = r0
		var area := {}
		for t in range(0, tris.size(), 3):
			var r: int = find.call(otopo[tris[t]])
			area[r] = float(area.get(r, 0.0)) + (ov[tris[t + 1]] - ov[tris[t]]).cross(ov[tris[t + 2]] - ov[tris[t]]).length() * 0.5
		var keep := PackedInt32Array()
		for t in range(0, tris.size(), 3):
			if float(area[find.call(otopo[tris[t]])]) >= 0.0006:
				keep.append_array([tris[t], tris[t + 1], tris[t + 2]])
		tris = keep

	var bedges: Array = []  # [a, b, kolmion kolmas piste] ulkopinnan kiertosuunnassa

	## Reunat (topologisesti yhden kolmion särmät), reunasilmukoiden matka ja jokaisen pisteen etäisyys reunasta.
	func _edges() -> void:
		var cnt := {}
		for t in range(0, tris.size(), 3):
			for e in 3:
				var a := tris[t + e]
				var b := tris[t + (e + 1) % 3]
				var k := Vector2i(mini(otopo[a], otopo[b]), maxi(otopo[a], otopo[b]))
				if cnt.has(k):
					cnt[k] = [-1]
				else:
					cnt[k] = [a, b, tris[t + (e + 2) % 3]]
		var nxt := {}
		for k in cnt:
			if (cnt[k] as Array).size() == 3:
				bedges.append(cnt[k])
				nxt[otopo[cnt[k][0]]] = bedges.size() - 1
		# Matka silmukkaa pitkin.
		var arc0 := PackedFloat32Array()
		arc0.resize(bedges.size())
		var done := {}
		for s in bedges.size():
			if done.has(s):
				continue
			var acc := 0.0
			var e := s
			while e >= 0 and not done.has(e):
				done[e] = true
				arc0[e] = acc
				acc += ov[bedges[e][0]].distance_to(ov[bedges[e][1]])
				e = nxt.get(otopo[bedges[e][1]], -1)
		# Etäisyys lähimpään reunasärmään (ruudukko 2 cm).
		var cell := 0.02
		var grid := {}
		for e in bedges.size():
			var pa: Vector3 = ov[bedges[e][0]]
			var pb: Vector3 = ov[bedges[e][1]]
			var lo := Vector3i((pa.min(pb) / cell).floor())
			var hi := Vector3i((pa.max(pb) / cell).floor())
			for x in range(lo.x, hi.x + 1):
				for y in range(lo.y, hi.y + 1):
					for z in range(lo.z, hi.z + 1):
						var gk := Vector3i(x, y, z)
						if not grid.has(gk):
							grid[gk] = []
						(grid[gk] as Array).append(e)
		dist.resize(ov.size())
		arc.resize(ov.size())
		for o in ov.size():
			var p := ov[o]
			var c := Vector3i((p / cell).floor())
			var best := 0.05
			var best_arc := 0.0
			for x in range(c.x - 1, c.x + 2):
				for y in range(c.y - 1, c.y + 2):
					for z in range(c.z - 1, c.z + 2):
						for e: int in grid.get(Vector3i(x, y, z), []):
							var pa: Vector3 = ov[bedges[e][0]]
							var pb: Vector3 = ov[bedges[e][1]]
							var ab := pb - pa
							var u := clampf((p - pa).dot(ab) / maxf(ab.length_squared(), 1e-12), 0.0, 1.0)
							var d := p.distance_to(pa + ab * u)
							if d < best:
								best = d
								best_arc = arc0[e] + ab.length() * u
			dist[o] = best
			arc[o] = best_arc

	## Ulkopinnan piste, jolla score(lepopaikka, etäisyys reunasta) on pienin (painonapit, renkaat).
	func find_outer(score: Callable) -> int:
		var best := -1
		var bs := INF
		for o in ov.size():
			var s: float = score.call(ov[o], dist[o])
			if s < bs:
				bs = s
				best = o
		return best

	var fv := PackedVector3Array()
	var fnm := PackedVector3Array()
	var fuv := PackedVector2Array()
	var fuv2 := PackedVector2Array()
	var fc0 := PackedFloat32Array()
	var fbi := PackedInt32Array()
	var fbw := PackedFloat32Array()

	func _add(p: Vector3, nm: Vector3, src: int, part: float, d: float, ar: float) -> void:
		fv.append(p)
		fnm.append(nm)
		fuv.append(ouv[src])
		fuv2.append(Vector2(d, ar))
		fc0.append_array([ov[src].x, ov[src].y, ov[src].z, part])
		for k in 4:
			fbi.append(obi[src * 4 + k])
			fbw.append(obw[src * 4 + k])

	## Pussin ulkopinta tasoitetaan (Taubin: lambda/mu vuorotellen, ei kutistu): vartalon pinnan muodot ja kuprut eivät
	## näy nahan läpi, reuna pysyy paikallaan ja pinta pysyy vähintään out_off ihon yllä.
	func _smooth_pouch(pouch: Callable, out_off: Callable, iters: int) -> void:
		var pos := {}
		var mov := {}
		var nb := {}
		for o in ov.size():
			var t := otopo[o]
			pos[t] = outer[o]
			if bool(pouch.call(ov[o])) and dist[o] > 0.004:
				mov[t] = smoothstep(0.004, 0.02, dist[o])
		for i in range(0, tris.size(), 3):
			for e in 3:
				var a := otopo[tris[i + e]]
				var b := otopo[tris[i + (e + 1) % 3]]
				if not nb.has(a):
					nb[a] = {}
				if not nb.has(b):
					nb[b] = {}
				nb[a][b] = true
				nb[b][a] = true
		for it in iters * 2:
			var lam := 0.5 if it % 2 == 0 else -0.53
			var np := {}
			for t: int in mov:
				var avg := Vector3.ZERO
				for q: int in nb[t]:
					avg += pos[q]
				avg /= float((nb[t] as Dictionary).size())
				np[t] = (pos[t] as Vector3) + (avg - pos[t]) * lam * float(mov[t])
			for t: int in np:
				pos[t] = np[t]
		for o in ov.size():
			if mov.has(otopo[o]):
				var p: Vector3 = pos[otopo[o]]
				var off: float = out_off.call(ov[o], dist[o])
				var h := (p - ov[o]).dot(on[o])
				if h < off:
					p += on[o] * (off - h)
				outer[o] = p
				thick[o] = (p - ov[o]).length()

	func commit(out_off: Callable, in_off: float, push: Callable, pouch: Callable, smooth := 0, edge_drop := Callable()) -> ArrayMesh:
		var n := ov.size()
		outer.resize(n)
		thick.resize(n)
		for o in n:
			var d: Vector3 = push.call(ov[o], on[o], dist[o]) if push.is_valid() else Vector3.ZERO
			var off: float = out_off.call(ov[o], dist[o])
			outer[o] = ov[o] + on[o] * off + d
			thick[o] = off + d.length()
		if smooth > 0 and pouch.is_valid():
			_smooth_pouch(pouch, out_off, smooth)
		# Ulkopinnan normaalit muodosta (pussin kupu), topologisittain keskiarvona.
		var acc := {}
		for t in range(0, tris.size(), 3):
			var a := tris[t]
			var b := tris[t + 1]
			var c := tris[t + 2]
			var fn := (outer[b] - outer[a]).cross(outer[c] - outer[a])
			if fn.dot(on[a] + on[b] + on[c]) < 0.0:
				fn = -fn
			for v in [a, b, c]:
				acc[otopo[v]] = (acc.get(otopo[v], Vector3.ZERO) as Vector3) + fn
		onrm.resize(n)
		for o in n:
			var s: Vector3 = acc.get(otopo[o], on[o])
			onrm[o] = s.normalized() if s.length_squared() > 0.0 else on[o]
		fv.clear()
		fnm.clear()
		fuv.clear()
		fuv2.clear()
		fc0.clear()
		fbi.clear()
		fbw.clear()
		var fix := PackedInt32Array()
		for o in n:  # ulkopinta
			var part := 3.0 if pouch.is_valid() and bool(pouch.call(ov[o])) else 0.0
			_add(outer[o], onrm[o], o, part, dist[o], arc[o])
		for t in range(0, tris.size(), 3):
			fix.append_array([tris[t], tris[t + 1], tris[t + 2]])
		for o in n:  # vuori
			_add(ov[o] + on[o] * in_off, -on[o], o, 1.0, dist[o], arc[o])
		for t in range(0, tris.size(), 3):
			fix.append_array([n + tris[t], n + tris[t + 2], n + tris[t + 1]])
		for be: Array in bedges:  # reunan paksuus
			var a: int = be[0]
			var b: int = be[1]
			var e := ov[b] - ov[a]
			var nm := (on[a] + on[b]).normalized()
			var od := e.cross(nm).normalized()
			if od.dot((ov[a] + ov[b]) * 0.5 - ov[be[2]]) < 0.0:
				od = -od
			var q := fv.size()
			_add(outer[a], od, a, 2.0, 0.0, arc[a])
			_add(outer[b], od, b, 2.0, 0.0, arc[b])
			var dra: float = edge_drop.call(ov[a]) if edge_drop.is_valid() else 0.0
			var drb: float = edge_drop.call(ov[b]) if edge_drop.is_valid() else 0.0
			_add(ov[b] + on[b] * (in_off - drb), od, b, 2.0, 0.0, arc[b])
			_add(ov[a] + on[a] * (in_off - dra), od, a, 2.0, 0.0, arc[a])
			var ccw := signf((fv[q + 1] - fv[q]).cross(fv[q + 2] - fv[q]).dot(od)) == face_sign
			fix.append_array([q, q + 1, q + 2, q, q + 2, q + 3] if ccw else [q, q + 2, q + 1, q, q + 3, q + 2])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = fv
		arr[Mesh.ARRAY_NORMAL] = fnm
		arr[Mesh.ARRAY_TEX_UV] = fuv
		arr[Mesh.ARRAY_TEX_UV2] = fuv2
		arr[Mesh.ARRAY_CUSTOM0] = fc0
		arr[Mesh.ARRAY_BONES] = fbi
		arr[Mesh.ARRAY_WEIGHTS] = fbw
		arr[Mesh.ARRAY_INDEX] = fix
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
			Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		mesh.set_meta("ulko", n)  # ulkopinnan pisteet ovat verkon alussa (lapimenot)
		return mesh

	## Kupera kromipainonappi ulkopinnan pisteeseen o (luupainot pisteen mukaan).
	func add_stud(st: SurfaceTool, o: int, r: float, h: float) -> void:
		var nrm := onrm[o]
		var t1 := nrm.cross(Vector3.UP if absf(nrm.y) < 0.9 else Vector3.RIGHT).normalized()
		var t2 := nrm.cross(t1)
		var base := outer[o] - nrm * 0.0005
		var seg := 16
		var rings := [[0.0, r], [h * 0.55, r], [h * 0.85, r * 0.75], [h, r * 0.35], [h * 1.02, 0.0]]
		for i in seg:
			var a0 := TAU * i / seg
			var a1 := TAU * (i + 1) / seg
			for j in rings.size() - 1:
				var q := []
				for rr in [[j, a0], [j, a1], [j + 1, a1], [j + 1, a0]]:
					var ring: Array = rings[rr[0]]
					var dirv: Vector3 = t1 * cos(rr[1]) + t2 * sin(rr[1])
					q.append(base + nrm * float(ring[0]) + dirv * float(ring[1]))
				_quad(st, q, o, nrm)

	## Kromirengas pinnan suuntaisena (renkaan taso pinnan tangenttitaso) ulkopinnan pisteeseen o.
	func add_ring(st: SurfaceTool, o: int, R: float, r: float) -> void:
		var nrm := onrm[o]
		var t1 := nrm.cross(Vector3.UP).normalized()
		var t2 := nrm.cross(t1)
		var cen := outer[o] + nrm * (r + 0.0004)
		var seg := 20
		var sides := 6
		for i in seg:
			for j in sides:
				var q := []
				for ij in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var a: float = TAU * float(ij[0]) / seg
					var b: float = TAU * float(ij[1]) / sides
					var radial: Vector3 = t1 * cos(a) + t2 * sin(a)
					q.append(cen + radial * (R + r * cos(b)) + nrm * r * sin(b))
				_quad(st, q, o, nrm)

	func _quad(st: SurfaceTool, q: Array, o: int, out_dir: Vector3) -> void:
		var bones := PackedInt32Array([obi[o * 4], obi[o * 4 + 1], obi[o * 4 + 2], obi[o * 4 + 3]])
		var wts := PackedFloat32Array([obw[o * 4], obw[o * 4 + 1], obw[o * 4 + 2], obw[o * 4 + 3]])
		var c: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
		var fn: Vector3 = (q[1] - q[0]).cross(q[2] - q[0])
		var mid: Vector3 = outer[o] if (c - outer[o]).length() > 0.0001 else c - out_dir
		var outward := (c - mid + out_dir * 0.0001)
		var flip := signf(fn.dot(outward)) != face_sign
		var order := [0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]
		for k in order:
			var p: Vector3 = q[k]
			var nn := (p - mid).normalized() if (p - mid).length() > 1e-6 else out_dir
			st.set_normal(nn.lerp(out_dir, 0.3).normalized())
			st.set_bones(bones)
			st.set_weights(wts)
			st.add_vertex(p)


## Koppalakki (Muir- eli biker-lakki): kallon pinnasta mitoitettu matala nahkanauha (tukka painetaan alle kuten
## lippiksessä), sen päällä pehmeä kupu, joka levenee litteäksi lakiosaksi (reunassa paspatuuri), kiiltävä lakattu lippa
## alaviistoon, kromiketju lipan yllä ja sivunapit. Mitat lippiksen avaruudessa (-Z eteen).
static func add_lakki(c: Node3D) -> Node3D:
	Looks.tuck_hair(c)
	var sk: Skeleton3D = c.skeleton
	var body: MeshInstance3D = null
	for mi in sk.get_children():
		if mi is MeshInstance3D and (body == null or mi.mesh.surface_get_array_len(0) > body.mesh.surface_get_array_len(0)):
			body = mi
	var grid: Array = Lukko.hae(Looks._cap_cache, "grid/" + str(body.mesh.get_rid()))
	var CC: Vector3 = Looks.CAP_C
	var nt := 48
	var bot := []
	var band_top := []
	var hds := []
	for i in nt:
		var th := TAU * i / nt
		var p := _lakki_rim(grid, th)
		var hd := Vector3(p.x - CC.x, 0.0, p.z - CC.z).normalized()
		hds.append(hd)
		bot.append(p)
		band_top.append(p + Vector3.UP * LAKKI_NAUHA + hd * 0.002)
	var skull_top: float = Looks._cap_point(grid, 0.0, PI * 0.5).y
	var mid := []
	var e1 := []
	var tr := []
	var e2 := []
	var e3 := []
	for i in nt:
		var th := TAU * i / nt
		var hd: Vector3 = hds[i]
		var bt: Vector3 = band_top[i]
		var ov := 0.017 + 0.012 * pow(maxf(cos(th), 0.0), 2.0) + 0.004 * pow(sin(th), 2.0)  # ylitys: edessä ja sivuilla
		var y_top := skull_top + 0.024 + 0.006 * cos(th)
		var t := Vector3(bt.x, y_top, bt.z) + hd * ov
		mid.append(bt.lerp(t, 0.5) + hd * ov * 0.25 + Vector3.UP * -0.004)
		e1.append(t + hd * 0.003 - Vector3.UP * 0.006)
		tr.append(t)
		e2.append(t - hd * 0.007 + Vector3.UP * 0.0025)
		e3.append(t.lerp(Vector3(CC.x, y_top, CC.z), 0.45) + Vector3.UP * 0.0045)
	var top_c := Vector3(CC.x, skull_top + 0.024 + 0.006, CC.z) + Vector3.UP * 0.005
	var cap := Node3D.new()
	cap.name = "Koppalakki"
	var leather := StandardMaterial3D.new()
	leather.albedo_color = NAHKA
	leather.roughness = 0.34
	leather.clearcoat_enabled = true
	leather.clearcoat = 0.7
	leather.clearcoat_roughness = 0.2
	leather.cull_mode = BaseMaterial3D.CULL_DISABLED
	var band := Looks._loft([bot, band_top], null, NAHKA, 0.34)
	band.material_override = leather
	cap.add_child(band)
	var crown := Looks._loft([band_top, mid, e1, tr, e2, e3], top_c, NAHKA, 0.34)
	crown.material_override = leather
	cap.add_child(crown)
	# Paspatuurit: nauhan yläreuna ja lakiosan reuna (nahkaputki).
	for ring: Array in [band_top, tr]:
		var path := PackedVector3Array(ring)
		path.append(ring[0])
		path.append(ring[1])
		var tube := Looks._sweep_tube(cap, path, 0.0024, NAHKA, 8)
		tube.material_override = leather
	_lakki_lippa(cap, grid)
	_lakki_ketju(cap, grid)
	c.attach("Head", cap, Looks.CAP_OFFSET + Looks.cap_delta(c))
	return cap


## Nauhan alareunan piste kulmassa th (0 = eteen, lippiksen avaruus): kallon pinta + väli, korkeus otsalta niskaan.
static func _lakki_rim(grid: Array, th: float) -> Vector3:
	var y := lerpf(LAKKI_ETU_Y, LAKKI_TAKA_Y, (1.0 - cos(th)) * 0.5)
	var ps := 0.0
	for it in 5:
		ps = asin(clampf((y - Looks.CAP_C.y) / (Looks._skull_r(grid, th, ps) + Looks.CAP_MARGIN), -0.95, 0.95))
	var p: Vector3 = Looks._cap_point(grid, th, ps)
	var hd := Vector3(p.x - Looks.CAP_C.x, 0.0, p.z - Looks.CAP_C.z).normalized()
	return Vector3(p.x, y, p.z) + hd * 0.003


## Lakattu lippa: D-muotoinen, kiinni nauhan alareunassa ±LAKKI_LIPPA_KAARI, kallistuu alas ja kaartuu pituussuunnassa.
static func _lakki_lippa(cap: Node3D, grid: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	var rows := 6
	var thick := 0.0035
	var tilt := deg_to_rad(LAKKI_LIPPA_KULMA)
	var g := []
	for r in rows + 1:
		var t := float(r) / rows
		var row := []
		for k in n + 1:
			var a := deg_to_rad(lerpf(-LAKKI_LIPPA_KAARI, LAKKI_LIPPA_KAARI, float(k) / n))
			var p_in := _lakki_rim(grid, a) + Vector3(0, 0.001, 0)
			var d := Vector3(sin(a), 0.0, -cos(a))
			var reach := LAKKI_LIPPA * pow(maxf(cos(a * 90.0 / LAKKI_LIPPA_KAARI * 0.985), 0.0), 0.55) + 0.003
			var l := reach * t
			var droop := sin(t * PI * 0.5) * 0.004 * (1.0 - pow(sin(a), 2.0))  # pituussuunnan kaari alas
			row.append(p_in + d * l * cos(tilt) + Vector3.DOWN * (l * sin(tilt) + droop))
		g.append(row)
	var dn := Vector3.DOWN * thick
	# Pistenormaalit viereisten ruutujen keskiarvona: kiiltävä lakkapinta ilman tahkoja.
	var gn := []
	for r in rows + 1:
		var row := []
		for k in n + 1:
			var r0 := maxi(r - 1, 0)
			var r1 := mini(r + 1, rows)
			var k0 := maxi(k - 1, 0)
			var k1 := mini(k + 1, n)
			var up := ((g[r1][k] as Vector3) - (g[r0][k] as Vector3)).cross((g[r][k1] as Vector3) - (g[r][k0] as Vector3)).normalized()
			row.append(up if up.y >= 0.0 else -up)
		gn.append(row)
	for r in rows:
		for k in n:
			var q := [[r, k], [r + 1, k], [r + 1, k + 1], [r, k + 1]]
			for tri in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				for ij: Array in tri:
					st.set_normal(gn[ij[0]][ij[1]])
					st.add_vertex(g[ij[0]][ij[1]])
				for ij: Array in [tri[0], tri[2], tri[1]]:
					st.set_normal(-(gn[ij[0]][ij[1]] as Vector3))
					st.add_vertex((g[ij[0]][ij[1]] as Vector3) + dn)
	for k in n:  # etureunan paksuus
		var b0: Vector3 = g[rows][k]
		var b1: Vector3 = g[rows][k + 1]
		var fwd := (b0 - (g[rows - 1][k] as Vector3)).normalized()
		for v in [b0, b0 + dn, b1 + dn, b0, b1 + dn, b1]:
			st.set_normal(fwd)
			st.add_vertex(v)
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.02, 0.022)
	m.roughness = 0.07
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.05
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.name = "Lippa"
	cap.add_child(mi)


## Kromiketju lipan yllä sivunapista sivunappiin (lenkit vuorotellen pinnan suuntaisina ja poikittain).
static func _lakki_ketju(cap: Node3D, grid: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span := 74.0
	var path: Array = []
	for k in 41:
		var a := deg_to_rad(lerpf(-span, span, k / 40.0))
		var p := _lakki_rim(grid, a)
		var hd := Vector3(p.x - Looks.CAP_C.x, 0.0, p.z - Looks.CAP_C.z).normalized()
		var sag := 0.004 * (1.0 - pow(k / 20.0 - 1.0, 2.0))  # ketju notkahtaa keskeltä
		path.append(p + Vector3.UP * (0.012 - sag) + hd * 0.0035)
	var lens := [0.0]
	for k in range(1, path.size()):
		lens.append(float(lens[k - 1]) + (path[k] as Vector3).distance_to(path[k - 1]))
	var total: float = lens[lens.size() - 1]
	var pitch := 0.0058
	var nl := int(total / pitch)
	for li in nl:
		var s := (li + 0.5) * total / nl
		var k := clampi(lens.bsearch(s), 1, path.size() - 1)
		var u: float = (s - float(lens[k - 1])) / maxf(float(lens[k]) - float(lens[k - 1]), 1e-6)
		var cen: Vector3 = (path[k - 1] as Vector3).lerp(path[k], u)
		var tan: Vector3 = ((path[k] as Vector3) - (path[k - 1] as Vector3)).normalized()
		var hd := Vector3(cen.x - Looks.CAP_C.x, 0.0, cen.z - Looks.CAP_C.z).normalized()
		var nrm := hd if li % 2 == 0 else Vector3.UP
		nrm = (nrm - tan * nrm.dot(tan)).normalized()
		var m := nrm.cross(tan)
		_torus(st, cen, tan, m, nrm, 0.0036, 0.0021, 0.0008)
	for s: float in [-1.0, 1.0]:  # sivunapit
		var a := deg_to_rad(s * (span + 3.0))
		var p := _lakki_rim(grid, a)
		var hd := Vector3(p.x - Looks.CAP_C.x, 0.0, p.z - Looks.CAP_C.z).normalized()
		var t1 := hd.cross(Vector3.UP).normalized()
		_torus(st, p + Vector3.UP * 0.012 + hd * 0.002, t1, Vector3.UP, hd, 0.0035, 0.0035, 0.0018)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var cm := StandardMaterial3D.new()
	cm.albedo_color = KROMI
	cm.metallic = 1.0
	cm.roughness = 0.15
	mi.material_override = cm
	mi.name = "Ketju"
	cap.add_child(mi)


## Soikea rengas (lenkki): keskipiste cen, akselit a (pitkä puoli A) ja b (B), normaali nrm, putken säde r.
static func _torus(st: SurfaceTool, cen: Vector3, a: Vector3, b: Vector3, nrm: Vector3, A: float, Bm: float, r: float) -> void:
	var seg := 10
	var sides := 6
	var pt := func(i: int, j: int) -> Vector3:
		var u := TAU * i / seg
		var v := TAU * j / sides
		var radial := (a * cos(u) * Bm + b * sin(u) * A).normalized()
		return cen + a * (A * cos(u)) + b * (Bm * sin(u)) + radial * (r * cos(v)) + nrm * (r * sin(v))
	for i in seg:
		for j in sides:
			var q := [pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1)]
			var cq: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
			var outward := cq - (cen + a * (A * cos(TAU * (i + 0.5) / seg)) + b * (Bm * sin(TAU * (i + 0.5) / seg)))
			var fn: Vector3 = (q[1] - q[0]).cross(q[2] - q[0])
			var order := [0, 1, 2, 0, 2, 3] if fn.dot(outward) < 0.0 else [0, 2, 1, 0, 3, 2]
			for o in order:
				st.add_vertex(q[o])


## Läpimenot asun ja vartalon välillä nykyasennossa (luuston avaruus, CPU-skinnaus kuten Pose.limb_points):
## (a) iho asun läpi: asun ulkopinnan piste vartalon sisällä (lähimmän ihopisteen normaalin takana yli tol);
## (b) raaja asun alle: vartalon piste, joka ei ole asun alla lepoasennossa (kädet, reidet), on asun ulkopinnan ja ihon
## välissä. Palauttaa {"iho": määrä, "iho_mm": syvin, "raaja": määrä, "raaja_mm": syvin, "missa": [osa ja luu]}.
static func lapimenot(c: Node3D, tol := 0.0015) -> Dictionary:
	var sk: Skeleton3D = c.skeleton
	var body: MeshInstance3D = c.body_mi
	var bpos: Array = _skin_now(body, sk)
	var bp: PackedVector3Array = bpos[0]
	var bn: PackedVector3Array = bpos[1]
	var cell := 0.015
	var grid := {}
	for i in bp.size():
		var k := Vector3i((bp[i] / cell).floor())
		if not grid.has(k):
			grid[k] = PackedInt32Array()
		var arr: PackedInt32Array = grid[k]
		arr.append(i)
		grid[k] = arr
	var res := {"iho": 0, "iho_mm": 0.0, "raaja": 0, "raaja_mm": 0.0, "missa": [], "pehmea": 0, "pehmea_mm": 0.0,
		"pahin": Vector3.ZERO, "pahin_n": Vector3.ZERO, "pahin_mm": 0.0, "osat": {}}
	var L: Dictionary = c.get_meta("asu_L") if c.has_meta("asu_L") else _landmarks(c)
	var src_v: PackedVector3Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var src_bi: PackedInt32Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES]
	var src_bw: PackedFloat32Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS]
	var per := src_bi.size() / src_v.size()
	for mi in sk.get_children():
		if not (mi is MeshInstance3D) or not mi.has_meta("asu"):
			continue
		var mesh: ArrayMesh = mi.mesh
		var n_out: int = mesh.get_meta("ulko", 0)
		var thick: PackedFloat32Array = mesh.get_meta("paksuus", PackedFloat32Array())
		var cp: Array = _skin_now(mi, sk, n_out)
		var pp: PackedVector3Array = cp[0]
		var pn: PackedVector3Array = cp[1]
		# (a) asun ulkopinta ihon sisällä
		var rest: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var c0s: PackedFloat32Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
		var thong := String(mi.name) == "Munakuppistringi"
		var hits: Array = []
		var by_bone := {}
		for i in pp.size():
			var best := INF
			var depth := 0.0
			var bj := -1
			var c0 := Vector3i((pp[i] / cell).floor())
			for x in range(c0.x - 1, c0.x + 2):
				for y in range(c0.y - 1, c0.y + 2):
					for z in range(c0.z - 1, c0.z + 2):
						for j: int in grid.get(Vector3i(x, y, z), PackedInt32Array()):
							var dd := pp[i].distance_squared_to(bp[j])
							if dd < best:
								best = dd
								depth = -(pp[i] - bp[j]).dot(bn[j])
								bj = j
			if best < INF and depth > tol:
				var p0 := Vector3(c0s[i * 4], c0s[i * 4 + 1], c0s[i * 4 + 2])
				if thong and _al(p0, L) < PEHMEA_AL and p0.y < _waist_top(p0, L) - NAUHA_H and depth * 1000.0 < PEHMEA_MM:
					res.pehmea += 1  # haarakiila tai takanauha: reisi tai pakara painuu kapean osan päälle (sallittu)
					res.pehmea_mm = maxf(res.pehmea_mm, depth * 1000.0)
					continue
				var bone := _main_bone(body, sk, src_bi, src_bw, per, bj)
				by_bone[bone] = int(by_bone.get(bone, 0)) + 1
				hits.append([depth, "%s iho %.1f mm lepo%s iho:%s" % [mi.name, depth * 1000.0, _round(rest[i]), bone], i])
				if depth * 1000.0 > res.pahin_mm:
					res.pahin_mm = depth * 1000.0
					res.pahin = sk.global_transform * pp[i]
					res.pahin_n = (sk.global_basis * pn[i]).normalized()
		hits.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		res.osat[String(mi.name)] = {"iho": hits.size(), "iho_mm": float(hits[0][0]) * 1000.0 if not hits.is_empty() else 0.0, "raaja": 0, "raaja_mm": 0.0}
		res.iho += hits.size()
		if not hits.is_empty():
			res.iho_mm = maxf(res.iho_mm, float(hits[0][0]) * 1000.0)
			(res.missa as Array).append("%s iho luittain %s" % [mi.name, str(by_bone)])
			for h in mini(6, hits.size()):
				(res.missa as Array).append(hits[h][1])
		# (b) vartalon piste asun ja ihon välissä (pisteet, jotka eivät lepoasennossa ole tämän asun alla)
		var region := (func(p: Vector3) -> float: return _vest_f(p, L)) if String(mi.name) == "Nahkaliivi" else (func(p: Vector3) -> float: return _thong_f(p, L))
		var cgrid := {}
		for i in pp.size():
			var k := Vector3i((pp[i] / cell).floor())
			if not cgrid.has(k):
				cgrid[k] = PackedInt32Array()
			var arr: PackedInt32Array = cgrid[k]
			arr.append(i)
			cgrid[k] = arr
		for j in bp.size():
			var c0 := Vector3i((bp[j] / cell).floor())
			if not cgrid.has(c0):
				continue
			if float(region.call(src_v[j])) > -0.03:
				continue  # asun alla tai sen reunassa lepoasennossa: iho kuuluu olla asun alla
			var best := INF
			var bi := -1
			for x in range(c0.x - 1, c0.x + 2):
				for y in range(c0.y - 1, c0.y + 2):
					for z in range(c0.z - 1, c0.z + 2):
						for i: int in cgrid.get(Vector3i(x, y, z), PackedInt32Array()):
							var dd := bp[j].distance_squared_to(pp[i])
							if dd < best:
								best = dd
								bi = i
			if bi < 0:
				continue
			var under := -(bp[j] - pp[bi]).dot(pn[bi])
			var lat := ((bp[j] - pp[bi]) + pn[bi] * under).length()
			var th: float = thick[bi] if bi < thick.size() else 0.01
			if under > tol and under < th + 0.004 and lat < 0.008:
				res.raaja += 1
				res.raaja_mm = maxf(res.raaja_mm, under * 1000.0)
				res.osat[String(mi.name)].raaja += 1
				res.osat[String(mi.name)].raaja_mm = maxf(res.osat[String(mi.name)].raaja_mm, under * 1000.0)
				if (res.missa as Array).size() < 12:
					var wb := 0
					for k in per:
						if src_bw[j * per + k] > src_bw[j * per + wb]:
							wb = k
					(res.missa as Array).append("%s raaja %.1f mm %s @%s" % [mi.name, under * 1000.0,
						sk.get_bone_name(body.skin.get_bind_bone(src_bi[j * per + wb])) if body.skin.get_bind_name(src_bi[j * per + wb]) == "" else str(body.skin.get_bind_name(src_bi[j * per + wb])), _round(bp[j])])
	return res


## Koppalakin ja pilottilasien läpimenot nykyasennossa (luuston avaruus kuten lapimenot): lakin tai lasien
## ulospäin osoittava pinta pään ihon tai tukan sisällä (lähimmän pisteen normaalin takana yli tol) tarkoittaa, että
## iho tai tukka näkyy lakin tai sangan läpi. Kiinnitykset (BoneAttachment3D) lasketaan luun asennosta itse, ettei
## mittaus riipu siitä, onko kiinnityksen globaali muunnos jo päivittynyt. Palauttaa {"Koppalakki": {"n", "mm",
## "missa"}, "Pilotit": {...}}.
static func paa_lapimenot(c: Node3D, tol := 0.0015) -> Dictionary:
	var sk: Skeleton3D = c.skeleton
	var res := {}
	var acc := {}
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for nm: String in ["Koppalakki", "Pilotit"]:
		var root := c.find_child(nm, true, false) as Node3D
		res[nm] = {"n": 0, "mm": 0.0, "missa": [], "pisteet": 0}
		if root == null:
			continue
		var ba := root.get_parent() as BoneAttachment3D
		if ba == null:
			continue
		var bone_pose := sk.get_bone_global_pose(sk.find_bone(ba.bone_name))
		var pts := PackedVector3Array()
		var nrm := PackedVector3Array()
		var mis: Array = root.find_children("*", "MeshInstance3D", true, false)
		if root is MeshInstance3D:
			mis.append(root)
		for mi: MeshInstance3D in mis:
			if mi.mesh == null:
				continue
			var t := Transform3D.IDENTITY
			var n: Node = mi
			while n != ba and n != null:
				t = (n as Node3D).transform * t
				n = n.get_parent()
			var m := bone_pose * t
			for si in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(si)
				var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				for v in vs.size():
					var q := m * vs[v]
					pts.append(q)
					nrm.append((m.basis * ns[v]).normalized() if v < ns.size() else Vector3.ZERO)
					lo = lo.min(q)
					hi = hi.max(q)
		acc[nm] = [pts, nrm]

		res[nm].pisteet = pts.size()
	if acc.is_empty():
		return res
	lo -= Vector3.ONE * 0.03
	hi += Vector3.ONE * 0.03
	# Pään iho (vartalon verkosta vain lakin ja lasien ympäriltä) ja tukka.
	var rp := PackedVector3Array()
	var rn := PackedVector3Array()
	var rw := PackedStringArray()
	var refs: Array = [c.body_mi]
	var hairs: Array = c.get("hair_mis") if c.get("hair_mis") != null else []
	for h in hairs:
		if is_instance_valid(h) and (h as MeshInstance3D).visible and (h as MeshInstance3D).skin != null:
			refs.append(h)
	for mi: MeshInstance3D in refs:
		var sp: Array = _skin_now(mi, sk)
		var pp: PackedVector3Array = sp[0]
		var pn: PackedVector3Array = sp[1]
		var label := "iho" if mi == c.body_mi else "tukka"
		for i in pp.size():
			var q := pp[i]
			if q.x > lo.x and q.y > lo.y and q.z > lo.z and q.x < hi.x and q.y < hi.y and q.z < hi.z:
				rp.append(q)
				rn.append(pn[i])
				rw.append(label)
	var cell := 0.012
	var grid := {}
	for i in rp.size():
		var k := Vector3i((rp[i] / cell).floor())
		if not grid.has(k):
			grid[k] = PackedInt32Array()
		var arr: PackedInt32Array = grid[k]
		arr.append(i)
		grid[k] = arr
	for nm: String in acc:
		var pts: PackedVector3Array = acc[nm][0]
		var nrm: PackedVector3Array = acc[nm][1]
		var worst := []
		for i in pts.size():
			# Neljä lähintä pinnan pistettä: piste on sisällä vain, jos se on kaikkien niiden tasojen takana (yksittäisen
			# pisteen normaali kulmissa, kuten kulmakaaren päässä, osoittaa sivuun ja antaisi väärän osuman).
			var near: Array = []  # [etäisyys², indeksi], lähin ensin
			var c0 := Vector3i((pts[i] / cell).floor())
			for x in range(c0.x - 1, c0.x + 2):
				for y in range(c0.y - 1, c0.y + 2):
					for z in range(c0.z - 1, c0.z + 2):
						for j: int in grid.get(Vector3i(x, y, z), PackedInt32Array()):
							var dd := pts[i].distance_squared_to(rp[j])
							if near.size() < 4 or dd < float(near[near.size() - 1][0]):
								var at := near.size()
								while at > 0 and float(near[at - 1][0]) > dd:
									at -= 1
								near.insert(at, [dd, j])
								if near.size() > 4:
									near.pop_back()
			if near.is_empty():
				continue
			var bj: int = near[0][1]
			if nrm[i].dot(rn[bj]) <= 0.0:
				continue  # vain ulospäin osoittava pinta (sisäpinta saa olla ihoa ja painettua tukkaa vasten)
			var depth := INF
			for e: Array in near:
				depth = minf(depth, -(pts[i] - rp[int(e[1])]).dot(rn[int(e[1])]))
			if depth > tol:
				res[nm].n += 1
				res[nm].mm = maxf(res[nm].mm, depth * 1000.0)
				worst.append([depth, "%s %s %.1f mm @%s" % [nm, rw[bj], depth * 1000.0, _round(pts[i])], bj])
		worst.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		for w in mini(4, worst.size()):
			(res[nm].missa as Array).append(worst[w][1])
	return res


## Vartalon pisteen j suurimman painon luu (nimi).
static func _main_bone(body: MeshInstance3D, sk: Skeleton3D, bi: PackedInt32Array, bw: PackedFloat32Array, per: int, j: int) -> String:
	var wb := 0
	for k in per:
		if bw[j * per + k] > bw[j * per + wb]:
			wb = k
	var b := bi[j * per + wb]
	var nm := str(body.skin.get_bind_name(b))
	return nm if nm != "" else sk.get_bone_name(body.skin.get_bind_bone(b))


static func _round(p: Vector3) -> String:
	return "(%.3f, %.3f, %.3f)" % [p.x, p.y, p.z]


## Verkon pisteet ja normaalit nykyasennossa luuston avaruudessa (ensimmäiset count pistettä; 0 = kaikki).
static func _skin_now(mi: MeshInstance3D, sk: Skeleton3D, count := 0) -> Array:
	var a := mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var bi: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var bw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bi.size() / vs.size()
	var skin: Skin = mi.skin
	var mats := []
	for b in skin.get_bind_count():
		var nm := str(skin.get_bind_name(b))
		var bone := skin.get_bind_bone(b) if nm == "" else sk.find_bone(nm)
		mats.append(sk.get_bone_global_pose(bone) * skin.get_bind_pose(b))
	var n := vs.size() if count <= 0 else mini(count, vs.size())
	var op := PackedVector3Array()
	var on := PackedVector3Array()
	op.resize(n)
	on.resize(n)
	var to_sk := mi.transform
	for v in n:
		var p := Vector3.ZERO
		var q := Vector3.ZERO
		for k in per:
			var w := bw[v * per + k]
			if w <= 0.0:
				continue
			var m: Transform3D = mats[bi[v * per + k]]
			p += (m * vs[v]) * w
			q += (m.basis * ns[v]) * w
		op[v] = to_sk * p
		on[v] = (to_sk.basis * q).normalized()
	return [op, on]
