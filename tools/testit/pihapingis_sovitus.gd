extends Node3D
## Pihapingiksen asentojen sovitus (pingis_pelaaja.gd): hakee osuma- ja avainasennot, joissa lapa on oikein päin ja nivelet ovat
## rentoina, eli kaukana nivelet.gd:n rajoista. Avainasennot haetaan lisäksi lähelle lyönnin osuma-asentoa nivelkulmissa, jotta
## käsi kulkee niiden välillä lyhintä reittiä. Tulostaa SOVITUS-rivit, jotka kopioidaan taulukoihin (OSUMA, IHANNE, _tee_avaimet).
## Ajo: tools/testit/aja.sh tscn tools/testit/pihapingis_sovitus.tscn --osumat | --avaimet [--osa=0/4] [--vain=nimi,nimi]
## Ensin --osumat, taulukot koodiin, ja vasta sitten --avaimet (avaimet verrataan osuma-asentoihin).
const Looks := preload("res://scripts/looks.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Pelaaja := preload("res://scripts/pingis_pelaaja.gd")
const Nivelet := preload("res://scripts/nivelet.gd")

## Haun lähtökohta: laji -> [korkeus, psi, oikealle, eteen, hartioiden kierto].
const LAHTO := {
	"kammen": [[0.35, -30.0, 0.62, 0.55, -0.35], [0.7, -15.0, 0.68, 0.48, -0.30], [1.05, 8.0, 0.70, 0.44, -0.25], [1.4, 35.0, 0.62, 0.42, -0.20], [1.75, 70.0, 0.45, 0.40, -0.15]],
	"rysty": [[0.35, -40.0, -0.45, 0.60, 0.70], [0.7, -20.0, -0.50, 0.52, 0.65], [1.05, 8.0, -0.52, 0.48, 0.60], [1.4, 35.0, -0.45, 0.46, 0.60], [1.75, 60.0, -0.30, 0.44, 0.60]],
	"yla": [[1.6, 80.0, 0.30, 0.40, -0.10], [1.95, 90.0, 0.26, 0.36, 0.0], [2.2, 95.0, 0.24, 0.32, 0.05]],
}
## Avainasento -> asento, jota lähellä nivelten pitää pysyä: ["osuma", laji, korkeus] tai ["avain", nimi], ja paino.
const LAHELLE := {
	"valmis": [["osuma", "kammen", 1.05], 0.10], "kammen_taka": [["osuma", "kammen", 1.1], 0.14], "kammen_taka_ala": [["osuma", "kammen", 0.6], 0.14],
	"kammen_loppu": [["osuma", "kammen", 1.1], 0.22], "rysty_taka": [["osuma", "rysty", 1.1], 0.22], "rysty_taka_ala": [["osuma", "rysty", 0.6], 0.22],
	"rysty_loppu": [["osuma", "rysty", 1.1], 0.22], "yla_taka": [["osuma", "yla", 1.95], 0.22], "yla_loppu": [["osuma", "yla", 1.95], 0.22],
	"syotto": [["osuma", "kammen", 1.15], 0.18], "heitto": [["osuma", "kammen", 1.15], 0.14], "ilo": [["osuma", "yla", 1.95], 0.05],
	"voitto": [["osuma", "yla", 1.95], 0.05], "suru": [["osuma", "kammen", 0.6], 0.05],
}
## Rento asento: käden koukistus, sivu ja kierto sekä olkavarren kierto (asteina) ja niiden sallittu väljyys.
const RENTO := [[-20.0, 35.0], [-5.0, 18.0], [15.0, 50.0], [35.0, 45.0]]

var pelaajat: Array = []
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	var osa := 0
	var osia := 1
	var vain := PackedStringArray()
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--osa="):
			osa = int(a.trim_prefix("--osa=").get_slice("/", 0))
			osia = int(a.get_slice("/", 1))
		elif a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=").split(",")
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.4, 4)
	cam.current = true
	for look: Dictionary in [Looks.player(), Mokki.SANTTU_LOOK]:
		var b := Looks.make(self, look)
		pelaajat.append(Pelaaja.new(b, pelaajat.size() * 2.0 - 1.0, 1.0, Color.WHITE))
		b.set_process(false)
	for i in 4:
		await get_tree().process_frame
	var tyot: Array = []
	if args.has("--osumat"):
		for laji: String in LAHTO:
			for r: Array in LAHTO[laji]:
				tyot.append([laji, r])
	if args.has("--avaimet"):
		for nimi: String in LAHELLE:
			tyot.append([nimi])
	for i in tyot.size():
		if i % osia != osa or (not vain.is_empty() and not vain.has(tyot[i][0])):
			continue
		if tyot[i].size() == 2:
			_osuma(tyot[i][0], tyot[i][1])
		else:
			_avain(tyot[i][0])
		await get_tree().process_frame
	print("TESTI valmis")
	get_tree().quit()


## Asento a ja mailan kierto q pelaajalle: [paikkavirhe m, kulmavirhe rad, epämukavuus].
func _mittaa(p: RefCounted, a: PackedFloat32Array, q: Quaternion) -> Array:
	p._a = a
	p._q = q
	p._l = {}
	p._nosto = 0.0
	p.ch.position = p.juuri
	p._vartalo(a)
	p.ch.refresh_pose()
	p._kadet_ik()
	p.ch.refresh_pose()
	var ik: Array = p.ch._ik["arm_r"]
	var sk: Skeleton3D = p.ch.skeleton
	var kb: Basis = ((p.ch.model.transform * sk.transform) as Transform3D).basis.orthonormalized() * sk.get_bone_global_pose(sk.find_bone("hand_r")).basis.orthonormalized()
	var frs := Nivelet.frames(p.ch)
	var n: Array = p._nivelet_nyt()
	var kasi := Nivelet.angles(frs[sk.find_bone("hand_r")], n[2])
	var olka := Nivelet.angles(frs[sk.find_bone("upperarm_r")], n[0])
	var epa := 0.0
	var arvot := [kasi.x, kasi.y, kasi.z, olka.z]
	for i in 4:
		epa += pow((arvot[i] - RENTO[i][0]) / RENTO[i][1], 2)
	return [(p.ch.bone_position("hand_r") as Vector3).distance_to(ik[3]), kb.get_rotation_quaternion().angle_to((ik[6] as Basis).get_rotation_quaternion()), epa, n]


## Osuma-asento, kun lapa kohtaa pallon korkeudella h: c = [psi, k, hartiat, oikealle, eteen].
func _yksi(p: RefCounted, laji: String, h: float, c: Array, kall: float) -> Array:
	var r: Array = Pelaaja._rivi(Pelaaja.OSUMA[laji], h)
	var n := Vector3(0, sin(kall), -cos(kall))  # lapa kohti menosuuntaa: tavallinen lyönti hieman ylös, pään yltä alas
	var oik := n.cross(Vector3.UP).normalized()
	var ylos := oik.cross(n).normalized()
	var varsi := (oik if laji != "rysty" else -oik) * cos(deg_to_rad(c[0])) + ylos * sin(deg_to_rad(c[0]))
	var kb: Basis = Pelaaja.kanta(varsi, n if laji != "rysty" else -n)
	var a := PackedFloat32Array([float(r[1]) * p.koko, r[2], r[3], r[4], c[2], c[1], 0, 0, 0, -0.2, -0.3, -0.2, 0.5])
	p._vartalo(a)
	p.ch.refresh_pose()
	var paikka: Vector3 = Vector3(c[3], h + float(r[1]), -c[4]) * p.koko - n * (Pelaaja.PALLO_R + Pelaaja.LAPA_PAKSUUS / 2.0)
	var k: Vector3 = Transform3D(Basis(Vector3.UP, a[4]), p._olat()).affine_inverse() * paikka
	a[6] = k.x
	a[7] = k.y
	a[8] = k.z
	return _mittaa(p, a, (Basis(Vector3.UP, -a[4]) * kb).get_rotation_quaternion())


func _osuma(laji: String, l: Array) -> void:
	var h: float = l[0]
	rng.seed = hash(laji) + int(h * 100)
	var p0 := [l[1], 0.5, l[4], l[2], l[3]]
	var hajo := [35.0, 0.6, 0.25, 0.14, 0.12]
	var vapaus := [40.0, 1.2, 0.35, 0.16, 0.14]  # poikkeama, jonka hinta on 0,1
	var paras := p0.duplicate()
	var ph := INF
	var teksti := ""
	for i in 520:
		var c: Array = paras.duplicate() if i > 180 else p0.duplicate()
		if i > 0:
			for j in 5:
				c[j] += rng.randfn() * hajo[j] * (1.0 if i <= 180 else lerpf(0.4, 0.04, (i - 180) / 340.0))
		var hinta := 0.0
		for j in 5:
			hinta += 0.1 * pow((c[j] - p0[j]) / vapaus[j], 2)
		var t := ""
		for p: RefCounted in pelaajat:
			for kall: float in ([0.12, 0.45] if laji != "yla" else [-0.2, 0.1]):
				if hinta > ph:
					break
				var m := _yksi(p, laji, h, c, kall)
				hinta += float(m[0]) * 6.0 + float(m[1]) * 1.5 + float(m[2]) * 0.05
				t += " %.0fcm/%.0f°/%.1f" % [float(m[0]) * 100.0, rad_to_deg(m[1]), m[2]]
		if hinta < ph:
			ph = hinta
			paras = c
			teksti = t
	print("SOVITUS osuma %s %.2f: psi %.0f k %.2f hartiat %.2f oikealle %.2f eteen %.2f | hinta %.2f |%s" % [laji, h, paras[0], paras[1], paras[2], paras[3], paras[4], ph, teksti])


func _avain(nimi: String) -> void:
	rng.seed = hash(nimi)
	var a0: PackedFloat32Array = pelaajat[0].mitat[nimi][0]
	var q0: Quaternion = pelaajat[0].mitat[nimi][1]
	var koko0: float = pelaajat[0].koko
	var c0 := Vector3(a0[6], a0[7], a0[8]) / koko0
	var viite: Array = LAHELLE[nimi][0]
	var paino: float = LAHELLE[nimi][1]
	var viitteet: Array = []
	for p: RefCounted in pelaajat:
		var ih: Vector3 = p._ihanne(viite[1], float(viite[2]) * p.koko) / p.koko
		var r: Array = Pelaaja._rivi(Pelaaja.OSUMA[viite[1]], viite[2])
		viitteet.append(_yksi(p, viite[1], viite[2], [r[6], r[7], r[5], ih.x, -ih.z], 0.3 if viite[1] != "yla" else -0.1)[3])
	var paras := [q0, a0[5], c0]
	var ph := INF
	var teksti := ""
	for i in 620:
		var q := q0
		var k := a0[5]
		var c := c0
		if i > 0 and i < 240:
			q = (q0 * Quaternion(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(), rng.randf_range(0, 2.4))).normalized()
			k = rng.randf_range(-0.6, 1.8)
			c = c0 + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.07
		elif i >= 240:
			var s := lerpf(0.5, 0.05, (i - 240) / 380.0)
			q = ((paras[0] as Quaternion) * Quaternion(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(), rng.randf_range(0, s))).normalized()
			k = float(paras[1]) + rng.randf_range(-s, s)
			c = (paras[2] as Vector3) + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.08 * s
		var hinta := q.angle_to(q0) * 0.10 + (c - c0).length() * 4.0 + absf(k - 0.5) * 0.03
		var t := ""
		for x in pelaajat.size():
			if hinta > ph:
				break
			var p: RefCounted = pelaajat[x]
			var a := a0.duplicate()
			a[5] = k
			a[6] = c.x * p.koko
			a[7] = c.y * p.koko
			a[8] = c.z * p.koko
			var m := _mittaa(p, a, q)
			var matka := 0.0
			var mt := ""
			for j in 3:
				var kulma: float = (m[3][j] as Quaternion).angle_to(viitteet[x][j])
				matka += kulma
				mt += " %.0f" % rad_to_deg(kulma)
			hinta += float(m[0]) * 6.0 + float(m[1]) * 1.5 + float(m[2]) * 0.04 + matka * paino
			t += " %.0fcm/%.0f°/%.1f matka%s;" % [float(m[0]) * 100.0, rad_to_deg(m[1]), m[2], mt]
		if hinta < ph:
			ph = hinta
			paras = [q, k, c]
			teksti = t
	var b := Basis(paras[0] as Quaternion)
	print("SOVITUS avain %s: k %.2f lapa (%.2f, %.2f, %.2f) varsi (%.2f, %.2f, %.2f) kammen (%.2f, %.2f, %.2f) | hinta %.2f |%s" % [nimi, paras[1], paras[2].x, paras[2].y, paras[2].z,
		b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z, ph, teksti])
