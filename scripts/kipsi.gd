extends Object
## Kipsi ranteeseen: kyynärvarresta kämmeneen. Muoto lasketaan hahmon ihon pinnasta (pose.gd limb_points), joten se kulkee käsivarren mukana eikä
## iho tule läpi. Peukalo ja sormet jäävät vapaiksi. Pinnassa kipsisiteen kierteet, päissä pehmuste ja kavereiden tussikirjoitukset.
## Käyttö (hahmo lopullisessa asennossa): Kipsi.ranne(hahmo, "r", ["PETE", "Jonna"]).

const Pose := preload("res://scripts/pose.gd")
const Muoto := preload("res://scripts/muoto.gd")
const S := preload("res://scripts/sisustus.gd")

const PAKSUUS := 0.006  # m ihon päällä
const SIVUT := 32
const VALI := 0.004  # renkaiden väli
const KIERRE := 0.042  # siteen nousu kierrosta kohden
const ALKU := 0.34  # osuus kyynärvarresta kyynärpäästä lukien
const LOPPU := 0.72  # osuus kämmenestä ranteesta rystysiin


static func ranne(c: Node3D, puoli := "r", nimet := []) -> void:
	var sk: Skeleton3D = c.skeleton
	var kv := sk.find_bone("lowerarm_" + puoli)
	var ka := sk.find_bone("hand_" + puoli)
	var ry := sk.find_bone("middle_01_" + puoli)
	if kv < 0 or ka < 0 or ry < 0:
		return
	var luut := ["lowerarm_", "hand_", "thumb_01_", "index_01_", "middle_01_", "ring_01_", "pinky_01_"].map(func(l: String) -> String: return l + puoli)
	var kolmiot := []
	var iho := Pose.limb_points(c, sk, luut, 1, null, kolmiot)
	if iho.size() < 30:
		return  # ilman näyttöä verkkoa ei lasketa
	var e := sk.get_bone_global_pose(kv).origin
	var w := sk.get_bone_global_pose(ka).origin
	var k := sk.get_bone_global_pose(ry).origin
	var a := e.lerp(w, ALKU)
	var b := w.lerp(k, LOPPU)
	var pit := a.distance_to(w) + w.distance_to(b)
	var n := int(pit / VALI)
	var sivu := (w - e).cross(k - w)
	if sivu.length() < 0.0001:
		sivu = (w - e).cross(Vector3.UP)
	# Keskiviiva: suora kyynärvarsi ja kämmen, taite pyöristetty ranteen kohdalla.
	var paikka := func(s: float) -> Vector3:
		var t := s - a.distance_to(w)
		var suora := w + (w - e).normalized() * t
		var kammen := w + (k - w).normalized() * t
		return suora.lerp(kammen, smoothstep(-0.03, 0.03, t))
	var sateet: Array[PackedFloat32Array] = []
	var akselit := []
	for i in n + 1:
		var s := pit * i / n
		var p: Vector3 = paikka.call(s)
		var tan: Vector3 = ((paikka.call(s + 0.002) as Vector3) - (paikka.call(s - 0.002) as Vector3)).normalized()
		var x := sivu.cross(tan).normalized()
		var y := tan.cross(x)
		akselit.append([p, tan, x, y])
		# Ihon kolmioiden leikkaus renkaan tasossa (kärkirivit ovat harvassa) ja sen kupera ulkokehä tukifunktiona.
		var h := PackedFloat32Array()
		h.resize(SIVUT)
		for t in range(0, kolmiot.size() - 2, 3):
			var et := [(iho[kolmiot[t]] - p).dot(tan), (iho[kolmiot[t + 1]] - p).dot(tan), (iho[kolmiot[t + 2]] - p).dot(tan)]
			if (et[0] > 0.0) == (et[1] > 0.0) and (et[1] > 0.0) == (et[2] > 0.0):
				continue
			for m in 3:
				var u: float = et[m]
				var v: float = et[(m + 1) % 3]
				if (u > 0.0) == (v > 0.0):
					continue
				var d := iho[kolmiot[t + m]].lerp(iho[kolmiot[t + (m + 1) % 3]], u / (u - v)) - p
				if d.length() > 0.075:
					continue
				for j in SIVUT:
					h[j] = maxf(h[j], d.dot(x) * cos(TAU * j / SIVUT) + d.dot(y) * sin(TAU * j / SIVUT))
		var r := PackedFloat32Array()
		r.resize(SIVUT)
		for j in SIVUT:
			var pienin := 0.09
			for m in range(-7, 8):  # alle 90°: kosini pysyy positiivisena
				pienin = minf(pienin, h[posmod(j + m, SIVUT)] / cos(TAU * m / SIVUT))
			r[j] = maxf(pienin, 0.012)
		sateet.append(r)
	# Tasoitus pitkin käsivartta, jottei kipsi seuraa jokaista ihon pistettä, eikä kapene ihon sisään.
	var tasa: Array[PackedFloat32Array] = []
	for i in n + 1:
		var r := PackedFloat32Array()
		for j in SIVUT:
			var su := 0.0
			for m in range(-3, 4):
				su += sateet[clampi(i + m, 0, n)][j]
			r.append(maxf(su / 7.0, sateet[i][j] - 0.002))
		tasa.append(r)
	var rengas := func(i: int, lisa: float, siirto: float, kierteet: bool) -> PackedVector3Array:
		var ak: Array = akselit[i]
		var out := PackedVector3Array()
		for j in SIVUT:
			var kul := TAU * j / SIVUT
			var kx := fposmod((pit * i / n) / KIERRE + float(j) / SIVUT, 1.0)
			var rr := tasa[i][j] + lisa + (0.0013 * (1.0 - kx) if kierteet else 0.0)
			out.append(ak[0] + ak[1] * siirto + (ak[2] * cos(kul) + ak[3] * sin(kul)) * rr)
		return out
	var kuori := [rengas.call(0, -0.002, 0.002, false), rengas.call(0, PAKSUUS * 0.7, 0.0, false)]
	for i in range(1, n):
		kuori.append(rengas.call(i, PAKSUUS, 0.0, true))
	kuori.append(rengas.call(n, PAKSUUS * 0.7, 0.0, false))
	kuori.append(rengas.call(n, -0.002, -0.002, false))
	var pehmuste := func(i: int, su: float) -> Array:
		return [rengas.call(i, -0.003, 0.0, false), rengas.call(i, 0.001, su * 0.007, false), rengas.call(i, 0.0035, su * 0.007, false),
			rengas.call(i, 0.0045, su * 0.003, false), rengas.call(i, 0.003, -su * 0.004, false)]
	var juuri := Node3D.new()
	juuri.name = "Kipsi"
	var kipsi := StandardMaterial3D.new()
	kipsi.albedo_color = Color(0.93, 0.92, 0.88)
	kipsi.roughness = 0.95
	var vanu := kipsi.duplicate() as StandardMaterial3D
	vanu.albedo_color = Color(0.97, 0.96, 0.94)
	var mu := Muoto.new()
	mu.loft(kuori, kipsi, false)
	mu.loft(pehmuste.call(0, -1.0), vanu, false)
	mu.loft(pehmuste.call(n, 1.0), vanu, false)
	mu.solmu(juuri)
	# Kirjoitukset pitkin kipsiä siihen kohtaan, joka katsoo ylös ja ulos hahmosta.
	var ylos := (sk.global_transform.basis.inverse() * (Vector3.UP + c.global_basis * Vector3(0, 0, -0.6))).normalized()
	for t in nimet.size():
		var i := int(n * (0.22 + 0.30 * t))
		var ak: Array = akselit[i]
		var kul := atan2(ylos.dot(ak[3]), ylos.dot(ak[2])) + (0.35 if t % 2 == 0 else -0.45)
		var nor: Vector3 = ak[2] * cos(kul) + ak[3] * sin(kul)
		var l := S.teksti(juuri, nimet[t], ak[0] + nor * (tasa[i][posmod(roundi(kul / TAU * SIVUT), SIVUT)] + PAKSUUS + 0.0025), 22,
			[Color(0.1, 0.15, 0.55), Color(0.7, 0.08, 0.1), Color(0.05, 0.05, 0.05)][t % 3])
		S.sovita(l, 0.062)
		var tx: Vector3 = ak[1]
		l.basis = Basis(tx, nor.cross(tx), nor) * Basis(Vector3(0, 0, 1), 0.12 if t % 2 == 0 else -0.16)
	var ba := BoneAttachment3D.new()
	ba.bone_name = "lowerarm_" + puoli
	sk.add_child(ba)
	juuri.transform = sk.get_bone_global_pose(kv).affine_inverse()  # verkko on luurangon avaruudessa
	ba.add_child(juuri)
