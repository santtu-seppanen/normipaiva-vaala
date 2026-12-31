extends RefCounted
## Kiuaskivet savusaunan korjaukseen (kivet_game.gd rannalla, kiuas_game.gd saunassa, mokki.gd: rannan kivikasa ja kiuas).
## Esikuva (docs/minipelien-grafiikka.md): pyöristynyt, tumma ja tiivis luonnonkivi kelpaa (oliviinidiabaasi, peridotiitti);
## kerroksinen liuske ja haljennut kivi halkeavat kuumassa. Savusaunan kiukaaseen isot kivet (yli 15 cm) alas ja pienemmät päälle.
## Kiven oma kehys: X = pisin akseli (otteen akseli kämmenen poikki), Y = paksuus (maassa ylös), Z = leveys. Origo keskellä,
## meta "puoli" = puoliakselit (m). Kivet ovat umpinaisia kappaleita: liuske on pino laattoja ja rapautunut kivi neljä lohkoa,
## jotka irtoavat toisistaan, kun kivi murenee käteen.

const B := preload("res://scripts/build.gd")

const SHADER := "res://shaders/kiuaskivi.gdshader"
const ISO := Vector3(0.078, 0.062, 0.068)  # 15,6 x 12,4 x 13,6 cm
const PIENI := Vector3(0.05, 0.039, 0.044)  # 10 x 7,8 x 8,8 cm
const LIUSKE_ISO := Vector3(0.088, 0.031, 0.064)
const LIUSKE_PIENI := Vector3(0.058, 0.021, 0.043)
const TUMMAT := [Color(0.17, 0.18, 0.18), Color(0.2, 0.2, 0.21), Color(0.15, 0.18, 0.16), Color(0.21, 0.19, 0.18)]
const LIUSKEET := [Color(0.4, 0.38, 0.35), Color(0.36, 0.36, 0.38), Color(0.43, 0.39, 0.33)]
const SINKKI := Color(0.66, 0.68, 0.7)
const SANKO_R := 0.155  # suun säde (pohja SANKO_POHJA_R): 15 litran sinkkiämpäri
const SANKO_POHJA_R := 0.11
const SANKO_H := 0.28
## Kivien paikat sangossa (sangon kehys, origo pohjan keskellä): laskettu pudottamalla kivi kerrallaan alimpaan kohtaan, jossa se
## ei mene toisen kiven eikä pellin läpi (ellipsoidit puoliakseleilla ISO ja PIENI, vara 1,5 mm). Isot ovat aina alimpina:
## SANGON_PIENET[isoja] = pienten paikat, kun isoja on sen verran. Kun iso kivi putoaa pienten sekaan, pienet asettuvat uudelleen.
const SANGON_ISOT: Array[Transform3D] = [
	Transform3D(Basis(Vector3(1.0000, 0.0000, 0.0000), Vector3(0.0000, 1.0000, 0.0000), Vector3(0.0000, 0.0000, 1.0000)), Vector3(0.0000, 0.0679, 0.0000)),
	Transform3D(Basis(Vector3(0.9553, 0.2059, 0.2120), Vector3(-0.2955, 0.6656, 0.6853), Vector3(0.0000, -0.7174, 0.6967)), Vector3(-0.0066, 0.1790, 0.0638)),
	Transform3D(Basis(Vector3(0.9553, 0.2059, 0.2120), Vector3(-0.2955, 0.6656, 0.6853), Vector3(0.0000, -0.7174, 0.6967)), Vector3(0.0252, 0.1823, -0.0631))]
const SANGON_PIENET: Array = [
	[Transform3D(Basis(Vector3(1.0000, 0.0000, 0.0000), Vector3(0.0000, 1.0000, 0.0000), Vector3(0.0000, 0.0000, 1.0000)), Vector3(0.0000, 0.0449, 0.0000)), Transform3D(Basis(Vector3(1.0000, 0.0000, 0.0000), Vector3(0.0000, 0.3624, 0.9320), Vector3(0.0000, -0.9320, 0.3624)), Vector3(0.0054, 0.0837, 0.0730)), Transform3D(Basis(Vector3(1.0000, 0.0000, 0.0000), Vector3(0.0000, 0.9004, -0.4350), Vector3(0.0000, 0.4350, 0.9004)), Vector3(-0.0154, 0.0863, -0.0724))],
	[Transform3D(Basis(Vector3(0.9553, 0.2059, 0.2120), Vector3(-0.2955, 0.6656, 0.6853), Vector3(0.0000, -0.7174, 0.6967)), Vector3(0.0029, 0.1354, 0.0830)), Transform3D(Basis(Vector3(0.8776, 0.0000, -0.4794), Vector3(0.4468, 0.3624, 0.8179), Vector3(0.1737, -0.9320, 0.3180)), Vector3(-0.0215, 0.1380, -0.0850)), Transform3D(Basis(Vector3(0.4976, 0.0000, -0.8674), Vector3(0.8085, 0.3624, 0.4638), Vector3(0.3143, -0.9320, 0.1803)), Vector3(0.0854, 0.1431, 0.0045))],
	[Transform3D(Basis(Vector3(1.0000, 0.0000, 0.0000), Vector3(0.0000, 0.9004, -0.4350), Vector3(0.0000, 0.4350, 0.9004)), Vector3(0.0162, 0.1358, -0.0806)), Transform3D(Basis(Vector3(0.8776, 0.0000, -0.4794), Vector3(0.0000, 1.0000, 0.0000), Vector3(0.4794, 0.0000, 0.8776)), Vector3(-0.0746, 0.1493, -0.0373)), Transform3D(Basis(Vector3(-0.0292, 0.0000, -0.9996), Vector3(0.9316, 0.3624, -0.0272), Vector3(0.3622, -0.9320, -0.0106)), Vector3(0.0822, 0.1651, -0.0236))],
	[Transform3D(Basis(Vector3(0.9004, 0.4350, 0.0000), Vector3(-0.4350, 0.9004, 0.0000), Vector3(0.0000, 0.0000, 1.0000)), Vector3(-0.0854, 0.2004, -0.0248)), Transform3D(Basis(Vector3(0.4976, 0.0000, -0.8674), Vector3(0.3773, 0.9004, 0.2164), Vector3(0.7811, -0.4350, 0.4480)), Vector3(0.0939, 0.2363, 0.0115)), Transform3D(Basis(Vector3(-0.5048, 0.0000, -0.8632), Vector3(-0.3755, 0.9004, 0.2196), Vector3(0.7773, 0.4350, -0.4546)), Vector3(-0.0866, 0.2545, 0.0493))]]


static func kelpaa(laji: String) -> bool:
	return laji == "hyva"


## Pyöristynyt luonnonkivi: pallo, jota painellaan neljällä aallolla (siemen), skaalattuna niin, että puoliakselit ovat tarkalleen
## puoli. lohkot ja renkaat = tarkkuus (käteen 26 x 16, kasaan 14 x 8).
## kuhmu > 1 = epäsäännöllisempi kivi (rannan keko).
## halki (taso: normaali xyz ja etäisyys w kiven kehyksessä, nolla = ei) painaa pintaan loven halkeaman kohdalle.
static func muoto(siemen: int, puoli: Vector3, lohkot := 26, renkaat := 16, halki := Vector4.ZERO, kuhmu := 1.0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen * 7919 + 17
	var pallo := SphereMesh.new()
	pallo.radius = 1.0
	pallo.height = 2.0
	pallo.radial_segments = lohkot
	pallo.rings = renkaat
	var aallot: Array = []
	for k in 4:
		var suunta := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		aallot.append([suunta * rng.randf_range(1.5, 3.1), rng.randf() * TAU, rng.randf_range(0.035, 0.085) * kuhmu])
	var arr := pallo.get_mesh_arrays()
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var out := PackedVector3Array()
	out.resize(pts.size())
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for i in pts.size():
		var p := pts[i]
		var f := 1.0
		for a: Array in aallot:
			f += float(a[2]) * sin(p.dot(a[0]) + float(a[1]))
		out[i] = p * f
		lo = lo.min(out[i])
		hi = hi.max(out[i])
	var keski := (lo + hi) / 2.0
	var mitta := (hi - lo) / 2.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hn := Vector3(halki.x, halki.y, halki.z)
	for i: int in arr[Mesh.ARRAY_INDEX]:
		var v := (out[i] - keski) / mitta * puoli
		if hn != Vector3.ZERO:
			var d := absf(v.dot(hn) - halki.w)
			v *= 1.0 - 0.05 * pow(maxf(1.0 - d / 0.016, 0.0), 2.0)
		st.add_vertex(v)
	st.index()  # ilman UV:tä pallon sauman pisteet yhdistyvät: normaali on sileä sauman yli
	st.generate_normals()
	return st.commit()


## Liuskeen laatta: epäsäännöllinen monikulmio, viistetyt reunat, tasaiset tahkot (lohkopinta). Puoliakselit puoli.
## Sama siemen = sama kehä: kerrokset ovat saman kiven laattoja, ja lohkeama (siemen, 0 = ei) nakertaa kunkin reunaa erikseen.
## kulmikkuus < 1 vetää kehää suorakaiteeksi (kiukaan kamanakivi ja eduskivi: pitkä laakakivi, päät tylpät).
static func laatta(siemen: int, puoli: Vector3, kulmia := 9, lohkeama := 0, kulmikkuus := 1.0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen * 104729 + 3
	var keha: Array[Vector2] = []
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for k in kulmia:
		var a := TAU * (k + rng.randf_range(-0.3, 0.3)) / kulmia
		var q := Vector2(cos(a), sin(a)) * rng.randf_range(0.7, 1.0)
		if kulmikkuus != 1.0:
			q = Vector2(signf(q.x) * pow(absf(q.x), kulmikkuus), signf(q.y) * pow(absf(q.y), kulmikkuus))
		keha.append(q)
		lo = lo.min(q)
		hi = hi.max(q)
	for k in kulmia:  # kehä keskelle ja mittaan -1..1
		keha[k] = (keha[k] - (lo + hi) / 2.0) / ((hi - lo) / 2.0)
	if lohkeama != 0:
		rng.seed = lohkeama * 7907 + 11
		for k in kulmia:
			keha[k] *= rng.randf_range(0.8, 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Renkaat alhaalta ylös: [säteen kerroin, y]. Ylä- ja alapinta ovat hieman kehää pienemmät (lohkeama viistää reunan).
	var renkaat := [[0.86, -1.0], [1.0, -0.45], [1.0, 0.5], [0.9, 1.0]]
	var piste := func(r: int, k: int) -> Vector3:
		var q: Vector2 = keha[k % kulmia] * float(renkaat[r][0])
		return Vector3(q.x, float(renkaat[r][1]), q.y) * puoli
	for k in kulmia:
		for r in 3:
			_nelio(st, piste.call(r, k), piste.call(r, k + 1), piste.call(r + 1, k + 1), piste.call(r + 1, k))
		_kolmio(st, Vector3(0, -puoli.y, 0), piste.call(0, k), piste.call(0, k + 1))
		_kolmio(st, Vector3(0, puoli.y, 0), piste.call(3, k), piste.call(3, k + 1))
	return st.commit()


## Kiven (muoto) lohko: verkosta jää jäljelle tasojen (normaalit, tasot kulkevat origon kautta) positiivinen puoli, ja
## leikkauspinnat suljetaan viuhkalla origosta: lohko on umpinainen kappale, jolla on omat lohkopintansa. Pinta 0 = kuori
## (pisteväri: 0 leikkauksen reunalla, 1 muualla = säröjen lika), pinta 1 = lohkopinnat. Verkon origo on lohkon painopisteessä:
## palauttaa [verkko, painopiste kiven kehyksessä].
static func lohko(verkko: ArrayMesh, tasot: Array) -> Array:
	var arr := verkko.surface_get_arrays(0)
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var kuori: Array = []  # monikulmiot: [[piste, normaali, väri], ...]
	var leikkaus: Array = []  # [tason numero, a, b]
	for t in range(0, idx.size(), 3):
		var moni: Array = []
		for j in 3:
			moni.append([pts[idx[t + j]], nrm[idx[t + j]], 1.0])
		for k in tasot.size():
			var n: Vector3 = tasot[k]
			var uusi: Array = []
			var rajalla: Array = []
			for j in moni.size():
				var a: Array = moni[j]
				var b: Array = moni[(j + 1) % moni.size()]
				var da := n.dot(a[0])
				var db := n.dot(b[0])
				if da >= 0.0:
					uusi.append(a)
				if (da >= 0.0) != (db >= 0.0):
					var osa := da / (da - db)
					uusi.append([(a[0] as Vector3).lerp(b[0], osa), (a[1] as Vector3).lerp(b[1], osa).normalized(), 0.0])
					rajalla.append(uusi[-1][0])
			moni = uusi
			if rajalla.size() == 2:
				leikkaus.append([k, rajalla[0], rajalla[1]])
			if moni.size() < 3:
				break
		if moni.size() >= 3:
			kuori.append(moni)
	var keski := Vector3.ZERO
	var n_pisteita := 0
	for moni: Array in kuori:
		for q: Array in moni:
			keski += q[0]
			n_pisteita += 1
	keski = keski / maxf(n_pisteita, 1.0) * 0.75  # kuoren pisteiden keskiarvosta kohti kiven keskustaa (lohko on umpinainen)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for moni: Array in kuori:
		for j in range(1, moni.size() - 1):
			for q: Array in [moni[0], moni[j], moni[j + 1]]:
				st.set_normal(q[1])
				st.set_color(Color(q[2], q[2], q[2]))
				st.add_vertex((q[0] as Vector3) - keski)
	var m := st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lohkopintoja := 0
	for l: Array in leikkaus:
		var a: Vector3 = l[1]
		var b: Vector3 = l[2]
		var ok := true
		for k in tasot.size():  # jana leikataan muilla tasoilla
			if k == l[0]:
				continue
			var n: Vector3 = tasot[k]
			var da := n.dot(a)
			var db := n.dot(b)
			if da < 0.0 and db < 0.0:
				ok = false
				break
			if da < 0.0:
				a = a.lerp(b, da / (da - db))
			elif db < 0.0:
				b = b.lerp(a, db / (db - da))
		if not ok or a.distance_squared_to(b) < 1e-12:
			continue
		var ulos: Vector3 = -(tasot[l[0]] as Vector3).normalized()
		var jarj := [Vector3.ZERO, a, b] if a.cross(b).dot(ulos) < 0.0 else [Vector3.ZERO, b, a]  # etupuoli myötäpäivään
		lohkopintoja += 1
		for q: Vector3 in jarj:
			st.set_normal(ulos)
			st.set_color(Color.WHITE if q == Vector3.ZERO else Color.BLACK)  # lohkopinnan ulkoreuna tumma: lika on tunkeutunut säröön
			st.add_vertex(q - keski)
	if lohkopintoja > 0:
		st.commit(m)
	return [m, keski]


## Kolmio tasaisella normaalilla ulospäin (kappaleen keskipiste on origossa); kiertosuunta valitaan normaalin mukaan.
static func _kolmio(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-14:
		return
	if n.dot(a + b + c) < 0.0:
		n = -n
	else:
		var t := b
		b = c
		c = t
	n = n.normalized()
	for p: Vector3 in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(p)


static func _nelio(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_kolmio(st, a, b, c)
	_kolmio(st, a, c, d)


static func _aine(savy: Color, s: int, lisa := {}) -> ShaderMaterial:
	var m := B.shader_mat(SHADER, {"savy": savy, "siemen": float(s % 97)})
	for k: String in lisa:
		m.set_shader_parameter(k, lisa[k])
	return m


## Kiven aine muille kivipinnoille (kiuas.gd: muuri ja röykkiö). Yhdistetyissä verkoissa kuvio lasketaan verkon kehyksessä.
static func aine(savy: Color, s: int, lisa := {}) -> ShaderMaterial:
	return _aine(savy, s, lisa)


## Kiven kaikkien verkkojen pisteet kiven omassa kehyksessä (otteen sovitus: kivet_game.gd _sovita_ote).
static func pisteet(kivi: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for m: MeshInstance3D in kivi.find_children("*", "MeshInstance3D", true, false):
		var t := m.transform
		var isa := m.get_parent()
		while isa != kivi and isa is Node3D:
			t = (isa as Node3D).transform * t
			isa = isa.get_parent()
		for pinta in m.mesh.get_surface_count():
			for v: Vector3 in m.mesh.surface_get_arrays(pinta)[Mesh.ARRAY_VERTEX]:
				out.append(t * v)
	return out


## Kiuaskivi käteen: laji "hyva" (pyöreä, tumma), "liuske" (kerroksinen laattapino), "haljennut" (halkeama ympäri) tai
## "rapautunut" (kiukaan vanha kivi: neljä lohkoa "pala0".."pala3"). noki 0..1 = kiukaassa nokeentunut.
static func tee(laji: String, iso: bool, siemen: int, noki := 0.0) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen * 31 + 7
	var n := Node3D.new()
	n.set_meta("laji", laji)
	n.set_meta("iso", iso)
	var puoli: Vector3 = (ISO if iso else PIENI) * Vector3(rng.randf_range(0.92, 1.0), rng.randf_range(0.93, 1.0), rng.randf_range(0.92, 1.0))
	match laji:
		"liuske":
			puoli = (LIUSKE_ISO if iso else LIUSKE_PIENI) * Vector3(rng.randf_range(0.9, 1.0), 1.0, rng.randf_range(0.9, 1.0))
			var savy: Color = LIUSKEET[siemen % LIUSKEET.size()]
			var laattoja := 4
			var kulmia := 7 + siemen % 3
			var y := -puoli.y
			for k in laattoja:
				var osuus: float = [0.3, 0.22, 0.28, 0.2][k]
				var paksuus := puoli.y * 2.0 * osuus
				# Alin laatta on kiven koko mitta; ylemmät ovat lohkeilleet reunoiltaan ja hieman sivussa (porrastunut reuna).
				var pienennys := 1.0 if k == 0 else rng.randf_range(0.9, 0.98)
				var koko := Vector3(puoli.x * pienennys, paksuus / 2.0, puoli.z * pienennys)
				var m := B.mesh(n, laatta(siemen * 5, koko, kulmia, 0 if k == 0 else siemen * 5 + k), Vector3((puoli.x - koko.x) * rng.randf_range(-1, 1),
					y + paksuus / 2.0, (puoli.z - koko.z) * rng.randf_range(-1, 1)), Color.WHITE)
				m.material_override = _aine(savy.darkened(0.14 * (k % 2)).lerp(Color(0.42, 0.3, 0.2), 0.1 * (k % 3)), siemen + k,
					{"raita": 1.0, "tapla": 0.12, "noki": noki})
				y += paksuus
		"rapautunut":
			var savy := Color(0.4, 0.36, 0.33)
			# Yksi kivi neljänä umpinaisena lohkona: halkaistu tasolla kahtia ja puolikkaat vielä kahtia. Lohkot ovat hieman
			# erillään (säröt näkyvät rakoina) ja irtoavat toisistaan, kun kivi murenee käteen.
			var koko_kivi := muoto(siemen * 7, puoli, 22, 14)
			var ta := Vector3(rng.randf_range(0.6, 1.0), rng.randf_range(-0.35, 0.35), rng.randf_range(-0.6, 0.6)).normalized()
			var tb1 := Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0.5, 1.0), rng.randf_range(-0.7, 0.7)).normalized()
			var tb2 := Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.7, 0.3), rng.randf_range(0.6, 1.0)).normalized()
			var jaot := [[ta, tb1], [ta, -tb1], [-ta, tb2], [-ta, -tb2]]
			var kuori := _aine(savy, siemen, {"rapautuma": 1.0, "tapla": 0.3, "noki": noki})
			var sisus := _aine(Color(0.5, 0.4, 0.32), siemen + 3, {"rapautuma": 0.6, "tapla": 0.5, "noki": noki * 0.35})
			for k in 4:
				var l := lohko(koko_kivi, jaot[k])
				var keski: Vector3 = l[1]
				var m := B.mesh(n, l[0], keski + keski.normalized() * 0.0016, Color.WHITE)
				m.name = "pala%d" % k
				m.material_override = null
				m.set_surface_override_material(0, kuori)
				if (l[0] as ArrayMesh).get_surface_count() > 1:
					m.set_surface_override_material(1, sisus)
		_:
			var lisa := {"tapla": 0.55, "noki": noki}
			var halki := Vector4.ZERO
			if laji == "haljennut":
				lisa["halkeama"] = 1.0
				var nrm := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.25, 0.6), 1.0).normalized()
				halki = Vector4(nrm.x, nrm.y, nrm.z, rng.randf_range(-0.2, 0.2) * puoli.z)  # halkeaman taso: normaali ja etäisyys
				lisa["halki"] = halki
			var m := B.mesh(n, muoto(siemen, puoli, 26, 16, halki), Vector3.ZERO, Color.WHITE)
			m.material_override = _aine(TUMMAT[siemen % TUMMAT.size()], siemen, lisa)
	n.set_meta("puoli", puoli)
	return n


## Tähtäimen alla olevan kiven reunahehku (0 = pois).
static func korosta(kivi: Node3D, maara: float) -> void:
	for n in kivi.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		var aineet: Array = [m.material_override]
		for k in m.get_surface_override_material_count():
			aineet.append(m.get_surface_override_material(k))
		for aine in aineet:
			if aine is ShaderMaterial:
				(aine as ShaderMaterial).set_shader_parameter("korostus", maara)


## Rannan kivikasa: pyöristyneitä luonnonkiviä kekona (n. 1,3 m leveä, 0,45 m korkea), isoimmat reunoilla, seassa muutama liuske.
## Kivet ovat keon pinnalla auringonkukan siementen tapaan (tasainen peitto), ja alla on tumma kumpu, ettei raoista näy hiekka.
## Muutama muoto ja aine jaetaan kivien kesken. Sama keko joka kerta (kiinteä siemen).
static func kasa(parent: Node3D, maara := 66) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var muodot: Array[ArrayMesh] = []
	for k in 8:  # pitkulaisia, litteitä ja kulmikkaampia sekaisin: samanmuotoiset näyttivät palloilta
		muodot.append(muoto(60 + k, Vector3(1.0 + 0.09 * (k % 4), 0.82 - 0.08 * (k % 3), 0.94 - 0.06 * (k % 5)), 16, 9, Vector4.ZERO, 1.9))
	var aineet: Array[ShaderMaterial] = []
	for k in 7:
		var savy: Color = TUMMAT[k % TUMMAT.size()] if k < 4 else [Color(0.34, 0.33, 0.32), Color(0.4, 0.37, 0.34), Color(0.29, 0.3, 0.32)][k - 4]
		aineet.append(_aine(savy, 20 + k, {"tapla": 0.5, "mitta": 0.085}))  # verkko on yksikön kokoinen: kuvio kiven oikeaan kokoon
	var sade := 0.62
	var korkeus := 0.4
	var kumpu := B.mesh(parent, muoto(77, Vector3(sade * 0.86, korkeus * 0.84, sade * 0.86), 14, 8), Vector3.ZERO, Color.WHITE)
	kumpu.material_override = _aine(Color(0.12, 0.12, 0.12), 3, {"tapla": 0.2})
	kumpu.visibility_range_end = 70.0
	for k in maara:
		var f := (k + 0.5) / maara  # 0 = huippu, 1 = reuna
		var keha := sqrt(f) * sade * rng.randf_range(0.94, 1.04)
		var a := k * 2.39996 + rng.randf_range(-0.2, 0.2)
		var r := lerpf(0.074, 0.1, f) * rng.randf_range(0.86, 1.14)
		var pinta := korkeus * (1.0 - pow(keha / (sade * 1.05), 2.0))
		var pos := Vector3(cos(a) * keha, maxf(pinta - r * 0.3, r * 0.5), sin(a) * keha)
		var m := B.mesh(parent, muodot[k % muodot.size()], pos, Color.WHITE)
		m.material_override = aineet[rng.randi() % aineet.size()]
		m.scale = Vector3.ONE * r
		m.rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))
		m.visibility_range_end = 70.0
	for k in 3:  # liuskelaattoja keon reunalla
		var a := 0.9 + k * 2.3
		var l := tee("liuske", true, 90 + k)
		l.position = Vector3(cos(a) * 0.72, 0.03, sin(a) * 0.72)
		l.rotation = Vector3(0.12 * (k - 1), a * 1.7, 0.2)
		parent.add_child(l)
		for m in l.get_children():
			(m as MeshInstance3D).visibility_range_end = 25.0


## Pyörähdyskappale profiilista [(säde, y), ...] y-akselin ympäri. Profiili kierretään kappaleen poikkileikkauksen ympäri vastapäivään
## (säde oikealle, y ylös), jolloin pinnan normaali on kulkusuunnasta oikealle. Kehän suunnassa sileä, profiilin kulmat teräviä.
static func sorvi(profiili: Array, lohkoja := 28) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profiili.size() - 1:
		var p0: Vector2 = profiili[i]
		var p1: Vector2 = profiili[i + 1]
		var n2 := Vector2(p1.y - p0.y, -(p1.x - p0.x)).normalized()
		for k in lohkoja:
			var a0 := TAU * k / lohkoja
			var a1 := TAU * (k + 1) / lohkoja
			var s0 := Vector3(cos(a0), 0, sin(a0))
			var s1 := Vector3(cos(a1), 0, sin(a1))
			var pisteet := [s0 * p0.x + Vector3(0, p0.y, 0), s1 * p0.x + Vector3(0, p0.y, 0), s1 * p1.x + Vector3(0, p1.y, 0), s0 * p1.x + Vector3(0, p1.y, 0)]
			var normaalit := [s0 * n2.x + Vector3(0, n2.y, 0), s1 * n2.x + Vector3(0, n2.y, 0), s1 * n2.x + Vector3(0, n2.y, 0), s0 * n2.x + Vector3(0, n2.y, 0)]
			for kolmio: Array in [[0, 1, 2], [0, 2, 3]]:
				var a: Vector3 = pisteet[kolmio[0]]
				var b: Vector3 = pisteet[kolmio[1]]
				var c: Vector3 = pisteet[kolmio[2]]
				var fn := (b - a).cross(c - a)
				if fn.length_squared() < 1e-16:
					continue
				var jarj: Array = kolmio if fn.dot(normaalit[kolmio[0]]) < 0.0 else [kolmio[0], kolmio[2], kolmio[1]]  # etupuoli myötäpäivään
				for j: int in jarj:
					st.set_normal(normaalit[j])
					st.add_vertex(pisteet[j])
	return st.commit()


## Sinkitty peltisanko: origo pohjan keskellä maassa, suu ylhäällä (säde SANKO_R, korkeus SANKO_H), ontto (kivet näkyvät sisällä).
## sanka_ylos = kantoasento (sanka pystyssä, puukahva suun yläpuolella), muuten sanka lepää reunaa vasten sivulla (+X).
static func sanko(sanka_ylos := false) -> Node3D:
	var n := Node3D.new()
	var pelti := B.shader_mat("res://shaders/sinkki.gdshader", {})
	var t := 0.003  # pellin paksuus
	var r_y := func(y: float) -> float: return lerpf(SANKO_POHJA_R, SANKO_R, y / SANKO_H)
	# Ulkopinta: jalkarengas, kaksi jäykistepalletta ja suun rullattu reuna; sisäpinta sileä.
	var prof: Array = [Vector2(0, 0), Vector2(SANKO_POHJA_R + 0.004, 0), Vector2(SANKO_POHJA_R + 0.004, 0.012), Vector2(r_y.call(0.014), 0.014)]
	for y: float in [SANKO_H * 0.3, SANKO_H * 0.62]:
		prof.append_array([Vector2(r_y.call(y - 0.006), y - 0.006), Vector2(r_y.call(y - 0.003) + 0.004, y - 0.003), Vector2(r_y.call(y + 0.003) + 0.004, y + 0.003),
			Vector2(r_y.call(y + 0.006), y + 0.006)])
	prof.append_array([Vector2(r_y.call(SANKO_H - 0.014), SANKO_H - 0.014), Vector2(SANKO_R + 0.006, SANKO_H - 0.01), Vector2(SANKO_R + 0.006, SANKO_H - 0.002),
		Vector2(SANKO_R + 0.002, SANKO_H), Vector2(SANKO_R - t, SANKO_H), Vector2(SANKO_POHJA_R - t, 0.006), Vector2(0, 0.006)])
	B.mesh(n, sorvi(prof), Vector3.ZERO, Color.WHITE).material_override = pelti
	var rauta := Color(0.3, 0.3, 0.32)
	var korva_y := SANKO_H - 0.034
	for s: float in [-1.0, 1.0]:  # sangan korvat
		B.mesh(n, B.boxm(Vector3(0.03, 0.04, 0.005)), Vector3(0, korva_y, s * (SANKO_R + 0.003)), SINKKI.darkened(0.15))
		B.mesh(n, B.cyl(0.006, 0.006, 0.012, 10), Vector3(0, korva_y, s * (SANKO_R + 0.008)), rauta, Vector3(90, 0, 0))
	# Sanka: puoliympyrä korvasta korvaan, keskellä puukahva. Ylhäällä pystyssä, levossa kaatuneena reunaa vasten (+X-puolelle).
	var sanka := Node3D.new()
	sanka.name = "Sanka"
	sanka.position = Vector3(0, korva_y, 0)
	sanka.rotation.z = 0.0 if sanka_ylos else -1.28
	n.add_child(sanka)
	var kaari := SANKO_R + 0.014
	var ed := Vector3(0, 0, -kaari)
	for k in range(1, 15):
		var a := PI * k / 14.0
		var p := Vector3(0, sin(a) * kaari, -cos(a) * kaari)
		B.tube(sanka, ed, p, 0.0035, rauta)
		ed = p
	B.mesh(sanka, B.cyl(0.013, 0.013, 0.1, 14), Vector3(0, kaari, 0), Color(0.55, 0.4, 0.24), Vector3(90, 0, 0))
	n.set_meta("kahva_y", korva_y + kaari)
	return n


## Kiven paikka sangossa: iso = kolmesta isosta järjestysnumero k; pieni = k. pieni, kun isoja on sangossa isoja kappaletta.
static func sangon_paikka(iso: bool, k: int, isoja: int) -> Transform3D:
	if iso:
		return SANGON_ISOT[clampi(k, 0, 2)]
	return SANGON_PIENET[clampi(isoja, 0, 3)][clampi(k, 0, 2)]


## Valmiit kivet sankoon (kantaminen, kiukaan vieressä): isoja ja pieniä hyviä kiviä annettu määrä.
static func sangon_kivet(parent: Node3D, isoja: int, pienia: int, siemen := 500) -> void:
	for i in isoja + pienia:
		var iso := i < isoja
		var kivi := tee("hyva", iso, siemen + i)
		kivi.transform = sangon_paikka(iso, i if iso else i - isoja, isoja)
		parent.add_child(kivi)
