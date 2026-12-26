extends RefCounted
## Jonin Sandels-rinkka selkään ja olkahihnat vartalon mukaan (docs/porukan-varusteet.md).
##
## Rinkka on kiinni rintakehän luussa (spine_03): pehmuste lepää paidan selkää vasten (säteet takaa). Hihnat ovat omat
## luustoon sidotut verkot: kulku lähtee laatikon yläreunasta, menee olkapään yli rinnalle, kainalon alta kyljen ympäri ja
## takaisin laatikon alakulmaan. Kulku mitataan lepoasennossa säteillä paidan pintaan ja vedetään kireälle, joten hihna ei
## seuraa kuoppia eikä painu kankaan sisään. Päissä painot ovat rintakehän luulla, joten hihna ei irtoa laatikosta.
## Avaruus: rungon verkko lepoasennossa, +Y ylös, +Z eteen, hahmon vasen +X (kuten henkselit.gd).
const Varusteet := preload("res://scripts/porukan_varusteet.gd")
const PentinAsu := preload("res://scripts/pentin_asu.gd")
const Lukko := preload("res://scripts/lukko.gd")

const LUU := "spine_03"
const LEV := 0.046  # hihnan leveys: monta kerrosta jesaria
const PAKS := 0.0045
const IRTI := 0.0032  # hihnan alapinta paidasta
const X_OLKA := 0.121  # hihnan keskikohta olkapäällä: kauluksen lehden ulkopuolella
const X_RINTA := 0.112
const PEHMUSTE := 0.0955  # rinkan etupinta (pehmuste) laatikon keskeltä
const YLOS := 0.030  # laatikon yläreuna olkanivelen yläpuolella

static var _cache := {}


## Rinkka selkään. Palauttaa rinkan solmun (nimi "Rinkka").
static func pue(c: Node3D) -> Node3D:
	var paita: MeshInstance3D = c.get("_top_mi")
	if String(c.get("_mpfb_kind")) == "" or c.body_mi == null or paita == null or paita.mesh == null:
		var vanha := Varusteet.rinkka(true)  # vanha hahmomalli: löysät hihnat
		c.attach(LUU, vanha, Vector3(0, -0.06, 0.22))
		return vanha
	var rinkka := Varusteet.rinkka()
	c.attach(LUU, rinkka, Vector3.ZERO)
	var avain := "%s/%s/%.3f/%s/%s" % [c.get("_mpfb_kind"), paita.name, c.get("_scale"), paita.mesh.get_meta("fit_id", ""), c.skeleton.has_node("Liivi")]
	if not Lukko.on(_cache, avain):
		Lukko.aseta(_cache, avain, Teko.new(c, paita, rinkka.transform.basis).tulos())
	var d: Dictionary = Lukko.hae(_cache, avain)
	rinkka.transform = d.paikka
	var h := PentinAsu._liita(c, "RinkkaHihnat", d.hihnat)
	h.material_override = Varusteet.nauha_aine(0, Varusteet.HOPEA)
	var p := PentinAsu._liita(c, "RinkkaHiha", d.hiha)
	p.material_override = Varusteet.nauha_aine(1, Varusteet.PUSERO)
	return rinkka


## Tavallinen reppu selkään samoilla mitatuilla hihnoilla kuin rinkka. r: pohja y = 0, korkeus noin 0,5 m, hihnapuoli +Z
## (hyvastit.gd reppu). Palauttaa solmut, joilla repun saa näkyviin ja piiloon.
static func reppu(c: Node3D, r: Node3D, vari: Color) -> Array:
	var paita: MeshInstance3D = c.get("_top_mi")
	if r.get_parent() != null:
		r.get_parent().remove_child(r)
	if String(c.get("_mpfb_kind")) == "" or c.body_mi == null or paita == null or paita.mesh == null:
		c.attach(LUU, r, Vector3(0, -0.3, 0.22))  # vanha hahmomalli
		return [r]
	var kehys := Node3D.new()
	kehys.name = "ReppuSelassa"
	c.attach(LUU, kehys, Vector3.ZERO)
	var d: Dictionary = Teko.new(c, paita, kehys.transform.basis).tulos()
	kehys.transform = d.paikka
	kehys.add_child(r)
	r.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, -0.238, 0))
	var h := PentinAsu._liita(c, "ReppuHihnat", d.hihnat)
	h.material_override = Varusteet.nauha_aine(2, vari)
	return [kehys, h]


class Teko:
	var pinnat: Array[TriangleMesh] = []
	var lahde: PentinAsu.Lahde
	var luu := 0  # rintakehän sidontaluu
	var olka := Vector3.ZERO
	var vaate := 0.0  # neuleliivin paksuus paidan päällä (porukan_asu.gd)
	var paikka := Transform3D()  # rinkka luun kehyksessä
	var runkoon := Transform3D()  # rinkan kehys -> rungon verkko

	func _init(c: Node3D, paita: MeshInstance3D, kanta: Basis) -> void:
		var body: MeshInstance3D = c.body_mi
		var sk: Skeleton3D = c.skeleton
		var inv := body.transform.affine_inverse()
		olka = inv * sk.get_bone_global_rest(sk.find_bone("upperarm_l")).origin
		pinnat.append(paita.mesh.generate_triangle_mesh())
		if sk.has_node("Liivi"):
			vaate = load("res://scripts/porukan_asu.gd").LIIVI_IRTI + 0.0008
		for n in sk.get_children():
			if n is MeshInstance3D and String(n.name).begins_with("Kaarroke") and not n.is_queued_for_deletion():
				pinnat.append((n as MeshInstance3D).mesh.generate_triangle_mesh())
		lahde = PentinAsu.Lahde.new(paita, body)
		lahde.rajaa(AABB(Vector3(-0.24, olka.y - 0.5, -0.5), Vector3(0.48, 0.7, 1.0)))
		for b in body.skin.get_bind_count():
			if String(body.skin.get_bind_name(b)) == LUU or (String(body.skin.get_bind_name(b)) == "" and body.skin.get_bind_bone(b) == sk.find_bone(LUU)):
				luu = b
		# Pehmuste selkää vasten: takimmainen kohta pehmusteen alalta (lapaluut), 2 mm painuneena kankaaseen.
		var koko := Varusteet.KOKO
		var y := olka.y + YLOS - koko.y * 0.5
		var taka := INF
		for i in 9:
			for j in 12:
				var o := Vector3(lerpf(-0.10, 0.10, i / 8.0), y + lerpf(-0.16, 0.16, j / 11.0), olka.z - 0.6)
				taka = minf(taka, osuma(o, Vector3(0, 0, 1)).z)
		var rest := sk.get_bone_global_rest(sk.find_bone(LUU))
		var luusta := inv * rest
		var ko := luusta.basis * kanta  # rinkan akselit rungon avaruudessa
		paikka = Transform3D(kanta, luusta.affine_inverse() * (Vector3(0, y, taka + 0.002 - vaate) + ko.z * PEHMUSTE))  # rinkan +Z on taaksepäin
		runkoon = luusta * paikka

	func osuma(o: Vector3, d: Vector3) -> Vector3:
		var paras := INF
		for tm in pinnat:
			var h := tm.intersect_ray(o, d)
			if not h.is_empty():
				paras = minf(paras, (h.position - o).dot(d))
		return o + d * paras if paras < INF else Vector3(0, 0, INF)

	func tulos() -> Dictionary:
		var k := Varusteet.Pinta.new()
		var hk := Varusteet.Pinta.new()
		for s: float in [1.0, -1.0]:
			var rivit := _rivit(s)
			var w := _painot(rivit)
			k.hihna(rivit, func(_f: float) -> float: return LEV, func(f: float) -> float: return PAKS + 0.0006 * sin(f * 90.0), IRTI + vaate, w)
			if s < 0.0:  # Esan puseron hiha oikeassa hihnassa: lapaluun päältä olkapään yli rinnalle
				var a := int(rivit.size() * 0.10)
				var b := int(rivit.size() * 0.47)
				hk.hihna(rivit.slice(a, b), Varusteet.hiha_lev, Varusteet.hiha_paks, 0.0012 + vaate, w.slice(a, b))
		return {"paikka": paikka, "hihnat": k.verkko(), "hiha": hk.verkko()}

	## Hihnan rivit [paikka, sivusuunta, normaali, reunojen painumat]: säteet akselista pintaan ja kireä kulku.
	func _rivit(s: float) -> Array:
		var p0 := runkoon * Vector3(-s * 0.070, 0.172, -0.0900)
		var p1 := runkoon * Vector3(-s * 0.112, -0.176, -0.0860)
		var yc := olka.y - 0.105
		var zc := olka.z
		var kannat := PackedVector3Array()  # säteen alku akselilla
		var suunnat := PackedVector3Array()
		var a0 := atan2(p0.y - yc, p0.z - zc)
		for i in 30:  # selästä olkapään yli rinnalle
			var f := i / 29.0
			var a := a0 * (1.0 - f)
			var x := lerpf(absf(p0.x), X_OLKA, smoothstep(0.0, 0.45, f)) if f < 0.45 else lerpf(X_OLKA, X_RINTA, smoothstep(0.55, 1.0, f))
			kannat.append(Vector3(s * x, yc, zc))
			suunnat.append(Vector3(0, sin(a), cos(a)))
		var th1 := atan2(absf(p1.x) - 0.02, p1.z - zc)
		for i in range(1, 41):  # rinnalta kainalon alta taakse
			var f := i / 40.0
			var th := th1 * pow(f, 1.25)
			kannat.append(Vector3(s * lerpf(X_RINTA, 0.02, smoothstep(0.0, 0.65, f)), lerpf(yc, p1.y, pow(f, 0.85)), zc))
			suunnat.append(Vector3(s * sin(th), 0, cos(th)))
		var n := kannat.size()
		var pinta := PackedFloat32Array()
		for i in n:
			var o := kannat[i] + suunnat[i] * 0.5
			var q := osuma(o, -suunnat[i])
			pinta.append(0.05 if q.z == INF else maxf((q - kannat[i]).dot(suunnat[i]), 0.0))
		var r := pinta.duplicate()
		r[0] = (p0 - kannat[0]).dot(suunnat[0])
		r[n - 1] = (p1 - kannat[n - 1]).dot(suunnat[n - 1])
		var p := PackedVector3Array()
		for i in n:
			p.append(kannat[i] + suunnat[i] * r[i])
		p[0] = p0
		p[n - 1] = p1
		for kierros in 400:  # kireä: jänne naapurien välillä, ei koskaan pinnan sisään
			for i in range(1, n - 1):
				var keski := (p[i - 1] + p[i + 1]) * 0.5
				p[i] = kannat[i] + suunnat[i] * maxf(pinta[i], (keski - kannat[i]).dot(suunnat[i]))
		# Tasavälein 1 cm.
		var matka := PackedFloat32Array([0.0])
		for i in range(1, n):
			matka.append(matka[i - 1] + p[i].distance_to(p[i - 1]))
		var m := int(matka[-1] / 0.010)
		var tasa := PackedVector3Array()
		var ulos := PackedVector3Array()
		var e := 0
		for i in m + 1:
			var t := matka[-1] * i / m
			while e < n - 2 and matka[e + 1] < t:
				e += 1
			var f := clampf((t - matka[e]) / maxf(matka[e + 1] - matka[e], 0.00001), 0.0, 1.0)
			tasa.append(p[e].lerp(p[e + 1], f))
			ulos.append(suunnat[e].lerp(suunnat[e + 1], f).normalized())
		# Sivusuunta pinnan mukaan: säteet hihnan kummaltakin reunalta.
		var sivut := PackedVector3Array()
		for i in m + 1:
			var ta := (tasa[mini(i + 1, m)] - tasa[maxi(i - 1, 0)]).normalized()
			var no := (ulos[i] - ta * ulos[i].dot(ta)).normalized()
			var si := ta.cross(no).normalized()
			var reuna := func(u: float) -> float:
				var o := tasa[i] + si * (u * LEV * 0.5) + no * 0.06
				var q := osuma(o, -no)
				return 0.0 if q.z == INF else clampf((q - tasa[i]).dot(no), -0.012, 0.012)
			var va: float = reuna.call(-1.0)
			var oi: float = reuna.call(1.0)
			var paassa := smoothstep(0.0, 0.05, minf(i, m - i) * 0.010)
			sivut.append((si * LEV + no * (oi - va) * paassa).normalized())
		for kierros in 5:
			var uusi := sivut.duplicate()
			for i in range(1, m):
				uusi[i] = (sivut[i - 1] + sivut[i] * 2.0 + sivut[i + 1]).normalized()
			sivut = uusi
		var out: Array = []
		for i in m + 1:
			var ta := (tasa[mini(i + 1, m)] - tasa[maxi(i - 1, 0)]).normalized()
			var si := (sivut[i] - ta * sivut[i].dot(ta)).normalized()
			var no := si.cross(ta).normalized()
			if no.dot(ulos[i]) < 0.0:
				no = -no
			# Reunat eivät jää kankaan sisään: painuma vain ulospäin.
			var nosto := 0.0
			for u: float in [-1.0, -0.5, 0.5, 1.0]:
				var o := tasa[i] + si * (u * LEV * 0.5) + no * 0.06
				var q := osuma(o, -no)
				if q.z != INF:
					nosto = maxf(nosto, clampf((q - tasa[i]).dot(no), 0.0, 0.008))
			out.append([tasa[i] + no * nosto * smoothstep(0.0, 0.05, minf(i, m - i) * 0.010), si, no, 0.0, 0.0])
		return out

	func _painot(rivit: Array) -> Array:
		var raaka: Array = []
		for r: Array in rivit:
			var su := {}
			var w: Array = lahde.paino(r[0], 6)
			for e in range(0, w.size(), 2):
				su[int(w[e])] = float(w[e + 1])
			raaka.append(su)
		for kierros in 6:
			var uusi: Array = []
			for i in raaka.size():
				var su := {}
				for e: Array in [[maxi(i - 1, 0), 0.25], [i, 0.5], [mini(i + 1, raaka.size() - 1), 0.25]]:
					for b: int in raaka[e[0]]:
						su[b] = float(su.get(b, 0.0)) + float(raaka[e[0]][b]) * float(e[1])
				uusi.append(su)
			raaka = uusi
		var out: Array = []
		var n := rivit.size() - 1
		for i in raaka.size():
			var kiinni := smoothstep(0.10, 0.01, minf(i, n - i) * 0.010)
			var su := {}
			for b: int in raaka[i]:
				su[b] = float(raaka[i][b]) * (1.0 - kiinni)
			su[luu] = float(su.get(luu, 0.0)) + kiinni
			out.append(PentinAsu.Lahde._tiivis(su))
		return out
