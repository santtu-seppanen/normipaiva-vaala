extends MeshInstance3D
## Pyyttoni tanssijan käsivarsilla ja harteilla (kaarmetanssi.gd, Titty Twister): albiinotiikeripyton, 2,35 m,
## kermanvalkoinen, voinkeltaiset laikut ja punaiset silmät. Runko on köysi (verlet, N nivelpistettä) luurangon
## avaruudessa: solmu on luurangon lapsi, joten hahmon siirtely ei heiluta käärmettä eikä maailman kaukaiset koordinaatit
## (Kajaani on kilometrien päässä origosta) tuo kohinaa. Häntä kiertyy vasemman kyynärvarren ympäri ja kaula oikean
## kyynärvarren ympäri (kiinteät pisteet kierteellä), väli makaa harteilla niskan takana painovoiman ja vartalon
## varassa: nivelpisteet työnnetään vartalon kappaleiden pinnalle (Lapimenot.parts, mitattu verkosta). Pää ja kaula
## nousevat oikean käden edestä ohjattuun asentoon (head_target), kieli lipoo.
## Putki rakennetaan joka ruutu Catmull-Rom-käyrälle; laikut on laskettu kerran pinnan (pituus, kehä) pisteille.
##
## Kiinteät pisteet ovat painoja (_pin_w, _pin_at), jotka _targets_tanssi tai _targets_kurista täyttää joka ruutu.
## Tila "kurista" (Maken kuristus, docs/pelin-sisalto.md): kierre kaulan ympäri. Kaulan, hiusten, hartioiden ja rinnan
## pinta mitataan kerran paistetusta verkosta (_mittaa_kaula) kulma- ja korkeustauluihin, joissa putken paksuus on
## mukana, joten kierre ja vapaat pisteet kulkevat ihon päällä. Kierteen avaus (_avaus 1..0) on venymätön spiraali:
## käärme kiertyy auki-asennosta kiinni. Pelastus kuorii kierrettä pään päästä (vapautus 0..3), ja pelastajan oikea
## käsi pitää päätä (kahva).

const Lapimenot := preload("res://scripts/lapimenot.gd")
const Pose := preload("res://scripts/pose.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")

const N := 48  # nivelpisteet hännästä päähän
const SEG := 0.05  # m nivelväli (pituus 2,35 m)
const R_MAX := 0.04  # m rungon paksuin säde
const SIDES := 14  # putken kehän pisteet
const SUB := 3  # käyräpisteitä nivelväliä kohti
const ITER := 6
const DAMP := 0.9  # verletin vaimennus askeleella (käärme on raskas ja kiinni ihossa)
const BEND := 0.08  # taivutusjäykkyys (suoristaa kulmia)
const TAIL_PIN := 10  # hännän kiinteät pisteet vasemman kyynärvarren kierteellä
## Vapaan välin pehmeät tukipisteet (indeksi TAIL_PIN:stä): vasen olka, niskan takana, oikea olka. Käärme pitää kiinni
## harteista; ilman tukea väli valui lenkeiksi käsivarsien alle.
## [indeksi hännästä, luu, siirto ylös, siirto taakse (m), paino]
const ANCHORS := [[17, "upperarm_l", 0.1, 0.0, 1.0], [21, "neck_01", 0.03, 0.1, 1.0], [25, "upperarm_r", 0.1, 0.0, 1.0]]
const ANCHOR_PULL := 0.45
const NECK_PIN := 6  # kaulan kiinteät pisteet oikean kyynärvarren kierteellä ennen ohjattua kaulaa
const HEAD_N := 9  # ohjattu kaula ja pää (viimeiset pisteet)
const CREAM := Color(0.95, 0.92, 0.83)
const BUTTER := Color(0.97, 0.78, 0.3)
const BELLY := Color(0.98, 0.96, 0.9)
const BODY_PARTS := ["spine_02", "spine_03", "neck_01", "Head", "upperarm_l", "lowerarm_l", "hand_l", "upperarm_r",
	"lowerarm_r", "hand_r", "pelvis", "spine_01"]
## Kuristuksessa kaula, pää ja rintakehä tulevat mitatuista tauluista (_mittaa_kaula), muut Lapimenot-kappaleista.
const BODY_KURISTA := ["upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r", "pelvis", "spine_01",
	"thigh_l", "thigh_r"]

# --- Kuristuksen kierre ---
const LOPPU_I := N - HEAD_N - 1  # kierteen viimeinen indeksi (38), siitä eteenpäin kaula ja pää
const KAHVA_I := N - 3  # pelastajan oikean käden ote pään takana (45)
const KIERROKSIA := 1.35  # kierroksia kaulan ympäri: kaksinkertainen osa jää niskaan ja oikealle, edessä yksi kierros
const KULMA0 := deg_to_rad(135.0)  # kierteen alku takana vasemmalla (0 = edessä, + = tanssijan vasen)
const NOUSU := 2.12  # kierrosten väli putken säteinä
const AVAUS_K := 0.62  # auki-asennon säteen kasvu metriä köyden metriä kohti (_avaus = 1)
const AVAUS_ALKU := 0.75
const KIERTO_T := 2.6  # s kierteen kiinni luikertelu
const KAULA_R := 0.075  # m kaulan suurin säde tyvessä: leveämmät pisteet ovat hartiaa
const NA := 36  # taulujen kulmajako
const DT := 0.01  # m taulujen korkeus- ja sädejako
const T_ALA := -0.45  # m taulujen alin korkeus kaulan tyvestä
const NT := 78
const NR := 42
const HIUS_PAINUMA := 0.012  # m hiukset painuvat käärmeen alla
const RAAJA_VARA := 0.008  # m raajan pinta mitatun kappaleen ulkopuolella
const NOPEUS_VAPAA := 4.5  # m/s vapaan pisteen suurin nopeus (kiinnityksen irrotessa köysi ei sinkoa)
const NOPEUS := 2.4  # m/s kierteen pisteiden ja pään suurin nopeus: ylimenot liukuvat eivätkä hyppää

var ch: Node3D  # tanssija (character.gd)
var head_target := Vector3.ZERO  # pään paikka luurangon avaruudessa (kaarmetanssi.gd)
var head_look := Vector3(0, 0, 1)  # pään suunta luurangon avaruudessa (pää pidetään tähän suuntaan vaakasuorana)
## Kierteiden paikka: 0 = kyynärvarren ympäri (tavallinen), 1 = liukunut olkavarren ympäri (kaarmetanssi.gd riisuu:
## kädet selän taakse ja yläosan heitto, kyynärvarret vapaina). Hännän kierre vasemmalla, kaulan oikealla.
var slide_l := 0.0
var slide_r := 0.0
var _p := PackedVector3Array()
var _pv := PackedVector3Array()
var _k := 1.0  # metristä luurangon yksiköihin
var _cols := PackedColorArray()
var _st: SurfaceTool
var _eyes: Array[MeshInstance3D] = []
var _tongue: MeshInstance3D
var _t := 0.0
var _flick := 0.0
var _pin_w := PackedFloat32Array()  # kiinnityksen paino 0..1 pisteittäin
var _pin_at := PackedVector3Array()
var _anchors: Array = ANCHORS

var tila := "tanssi"  # "tanssi" | "kurista" | "piilossa"
var kiristys := 0.0  # 0..1 puristus (kaarmetanssi.gd tai kuristus_game.gd)
var vapautus := 0.0  # 0..3 auki kierrettyä segmenttiä
var kahva := Callable()  # -> [paikka, suunta] luurangon avaruudessa: pelastajan ote pään takaa (KAHVA_I)
var kieli_tiheys := 1.0  # kielen lipomisen tiheys (ennakkovaroitus 2)
var process_us := 0.0  # _process-ajan liukuva keskiarvo (testi)
var _avaus := 1.0  # kierre: 1 = auki, 0 = kiinni
var _siirto := 0.0  # s kuristuksen alusta
var _c0 := 19  # kierteen ensimmäinen indeksi (lasketaan kehän mukaan)
var _kierre := PackedVector3Array()  # kierteen pisteet (kaulan kehys), indeksit _c0..N-1
var _kulmat := PackedFloat32Array()  # niiden kulmat (rad, kasvaa päätä kohti)
var _kt := {}  # kaulan taulut (_mittaa_kaula)
var _paa := Vector3.ZERO  # ohjatun pään paikka ja suunta, liukuvat kohteeseen NOPEUS:lla (kuristus)
var _katse := Vector3(0, 0, 1)
var _nop := 0.0  # suurin pisteen nopeus m/s tällä ruudulla
var _edell := PackedVector3Array()


func setup(dancer: Node3D) -> void:
	ch = dancer
	var sk: Skeleton3D = ch.skeleton
	sk.add_child(self)
	transform = Transform3D.IDENTITY
	if ch.heilunta != null:
		ch.heilunta.voima = 0.35  # käärme painaa tukkaa hartioilla: vain latvat heiluvat (heilunta.gd)
	_k = 1.0 / sk.global_transform.basis.get_scale().y
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.32
	mat.metallic_specular = 0.7
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_build_pattern()
	for i in 2:
		var e := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.0045 * _k
		sm.height = 0.008 * _k
		sm.radial_segments = 10
		sm.rings = 6
		e.mesh = sm
		var em := StandardMaterial3D.new()
		em.albedo_color = Color(0.85, 0.12, 0.15)
		em.roughness = 0.05
		em.metallic_specular = 1.0
		e.material_override = em
		add_child(e)
		_eyes.append(e)
	_tongue = MeshInstance3D.new()
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.25, 0.05, 0.1)
	tm.roughness = 0.4
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tongue.material_override = tm
	add_child(_tongue)


const HEAD_L := 0.085  # m pään pituus
const NECK_L := 0.16  # m kaulan kapeneminen pään takana


## Paksuus hännästä (u = 0) päähän (u = 1): [leveys, korkeus] (säteet metreinä).
func _radius(u: float) -> Vector2:
	var L := SEG * (N - 1)
	var uh := 1.0 - HEAD_L / L
	var un := uh - NECK_L / L
	var r: float
	if u < 0.35:
		r = lerpf(0.004, R_MAX, pow(u / 0.35, 0.7))
	elif u < un:
		r = R_MAX
	elif u < uh:
		r = lerpf(R_MAX, 0.02, smoothstep(un, uh, u))  # kaula
	else:
		# Pää (hu 0 = niska, 1 = kuonon kärki): leuan kulmat leveimmät, päälaki litteä, kuono kapenee ja pyöristyy.
		var hu := (u - uh) / (1.0 - uh)
		var w := lerpf(0.02, 0.029, smoothstep(0.0, 0.3, hu)) if hu < 0.3 else lerpf(0.029, 0.013, (hu - 0.3) / 0.6)
		if hu > 0.9:
			w = 0.013 * sqrt(maxf(1.0 - (hu - 0.9) / 0.1, 0.0)) + 0.002
		return Vector2(w, w * lerpf(0.66, 0.55, hu))
	return Vector2(r, r * 0.92)


## Laikut: albiinotiikeripytonin voinkeltaiset, epäsäännölliset laikut selässä ja kyljissä, vatsa vaalea.
func _build_pattern() -> void:
	var rings := (N - 1) * SUB + 1
	_cols.resize(rings * (SIDES + 1))
	for i in rings:
		var s := float(i) / float(SUB) * SEG  # m hännästä
		for j in SIDES + 1:
			var a := float(j) / float(SIDES) * TAU  # 0 = selkä, PI = vatsa
			var dorsal := cos(a)
			var c := CREAM
			if dorsal > -0.35:
				# Laikkukenttä: kaksi siniaaltoa ja hajautus antavat epäsäännölliset, toistumattomat laikut.
				var side := sin(a)
				var f := sin(s * 23.0 + 1.7 * sin(s * 5.3)) * 0.6 + sin(s * 11.0 + side * 2.4 + 0.9) * 0.4
				f += 0.35 * sin(side * 5.0 + s * 3.0)
				var edge := smoothstep(0.15, 0.4, f)
				c = CREAM.lerp(BUTTER, edge * smoothstep(-0.35, 0.1, dorsal))
				if absf(side) > 0.6 and dorsal < 0.4:  # kylkien pienet laikut
					var g := sin(s * 37.0 + side * 3.0)
					c = c.lerp(BUTTER.darkened(0.08), smoothstep(0.55, 0.8, g) * 0.8)
			else:
				c = BELLY
			var u := s / (SEG * (N - 1))
			if u > 0.93:  # pää: päälaella vaalea, kuonon kärki ja kylki keltaisempi
				c = c.lerp(BUTTER, 0.35 * smoothstep(0.93, 1.0, u))
			_cols[i * (SIDES + 1) + j] = c


func _init_chain() -> void:
	var tail := _helix("_l", TAIL_PIN, true)
	var neck := _helix("_r", NECK_PIN, false)
	_p.resize(N)
	var a := tail[TAIL_PIN - 1]
	var b := neck[0]
	var mid0 := TAIL_PIN
	var mid1 := N - HEAD_N - NECK_PIN
	var back := _bone("neck_01") - _fwd() * 0.12 * _k
	for i in N:
		if i < TAIL_PIN:
			_p[i] = tail[i]
		elif i < mid1:
			var u := float(i - mid0) / float(mid1 - mid0)
			var q := a.lerp(back, u * 2.0) if u < 0.5 else back.lerp(b, u * 2.0 - 1.0)
			_p[i] = q
		elif i < mid1 + NECK_PIN:
			_p[i] = neck[i - mid1]
		else:
			_p[i] = neck[NECK_PIN - 1] + _fwd() * SEG * _k * (i - mid1 - NECK_PIN + 1)
	_pv = _p.duplicate()


func _bone(nm: String) -> Vector3:
	var sk: Skeleton3D = ch.skeleton
	return sk.get_bone_global_pose(sk.find_bone(nm)).origin


func _fwd() -> Vector3:
	var sk: Skeleton3D = ch.skeleton
	return (sk.global_transform.basis.inverse() * (ch.global_basis * Vector3(0, 0, -1))).normalized()


## Kiinteät pisteet kierteellä kyynärvarren ympäri: ranteesta kyynärpäätä kohti (häntä) tai kyynärpäästä ranteeseen
## (kaula), yksi kierros, säde = varren pinta + käärmeen säde. slide_l/slide_r siirtää kierteen pitkin kättä olkavarren
## ympäri (paikka murtoviivalla olka 0 - kyynärpää 1 - ranne 2, akseli murtoviivan suunta kohdassa).
func _helix(lr: String, n: int, from_wrist: bool) -> PackedVector3Array:
	var sk: Skeleton3D = ch.skeleton
	var sh := _bone("upperarm" + lr)
	var e := _bone("lowerarm" + lr)
	var w := _bone("hand" + lr)
	var sl := clampf(slide_l if lr == "_l" else slide_r, 0.0, 1.0)
	sl = sl * sl * (3.0 - 2.0 * sl)
	var up := sk.global_transform.basis.inverse() * Vector3.UP
	var out := PackedVector3Array()
	var span := (0.55 if from_wrist else 0.5)  # osuus varresta
	var rr0 := (0.034 + 0.03) * _k
	var turns := maxf(float(n - 1) * SEG * _k - span * (w - e).length() * 0.5, 0.05) / (TAU * rr0)  # kierroksia nivelvälin mukaan
	var arm := func(x: float) -> Vector3:
		return sh.lerp(e, clampf(x, 0.0, 1.0)) if x < 1.0 else e.lerp(w, clampf(x - 1.0, 0.0, 1.0))
	for i in n:
		var f := float(i) / float(n - 1)
		var t := (0.85 - f * span) if from_wrist else (0.35 + f * span)  # osuus kyynärpäästä ranteeseen
		var x := lerpf(1.0 + t, t + 0.05, sl)
		var c: Vector3 = arm.call(x)
		var ax: Vector3 = ((arm.call(x + 0.12) as Vector3) - (arm.call(x - 0.12) as Vector3)).normalized()
		var u := up - ax * up.dot(ax)
		if u.length() < 0.3:
			u = _fwd() - ax * _fwd().dot(ax)
		u = u.normalized()
		var v := ax.cross(u)
		var rr := lerpf(0.047, 0.034, smoothstep(0.75, 1.25, x)) * _k + 0.03 * _k
		var ang := f * TAU * turns * (1.0 if lr == "_r" else -1.0) + PI * 0.5
		out.append(c + (u * cos(ang) + v * sin(ang)) * rr)
	return out


## Tanssin kohteet: häntä vasemman ja kaula oikean kyynärvarren kierteellä, tuet harteilla.
func _targets_tanssi() -> void:
	_pin_w.fill(0.0)
	var tail := _helix("_l", TAIL_PIN, true)
	for i in TAIL_PIN:
		_pin_w[i] = 1.0
		_pin_at[i] = tail[i]
	var neck := _helix("_r", NECK_PIN, false)
	var n0 := N - HEAD_N - NECK_PIN
	for i in NECK_PIN:
		_pin_w[n0 + i] = 1.0
		_pin_at[n0 + i] = neck[i]


func _process(delta: float) -> void:
	if ch == null or ch.skeleton == null or not is_visible_in_tree():
		return
	var t_us := Time.get_ticks_usec()
	_t += delta
	var sk: Skeleton3D = ch.skeleton
	if _pin_w.size() != N:
		_pin_w.resize(N)
		_pin_at.resize(N)
	if _p.size() != N:
		_init_chain()
	_edell = _p.duplicate()
	var dt := minf(delta, 0.05)
	var g := (sk.global_transform.basis.inverse() * Vector3(0, -9.8, 0)) * dt * dt
	var kur := tila == "kurista"
	if kur:
		_targets_kurista(delta)
	else:
		_targets_tanssi()
	var n1 := N - HEAD_N  # ohjatun kaulan ensimmäinen piste
	# Ohjattu kaula ja pää: neliöllinen Bézier kaulan kierteen lopusta niskaan, josta pää (kaksi viimeistä väliä)
	# jatkaa katsesuuntaan head_look (vaakasuoraan).
	var w0 := _pin_at[n1 - 1] if _pin_w[n1 - 1] > 0.99 else _p[n1 - 1]
	var hl := _katse if kur else head_look.normalized()
	var paa := _paa if kur else head_target
	var nape := paa - hl * SEG * 2.0 * _k
	# Kuutiollinen Bézier: kaula nousee kädestä ylös ja kaartuu niskaan katsesuunnan takaa (ei taitetta pään alle).
	var upv := (sk.global_transform.basis.inverse() * Vector3.UP).normalized()
	var c1 := w0 + upv * 0.13 * _k + (nape - w0) * 0.15
	var c2 := nape - hl * 0.12 * _k
	var head_pts := PackedVector3Array()
	for i in HEAD_N - 2:
		var f := float(i + 1) / float(HEAD_N - 2)
		var e := 1.0 - f
		head_pts.append(w0 * e * e * e + c1 * 3.0 * e * e * f + c2 * 3.0 * e * f * f + nape * f * f * f)
	head_pts.append(nape + hl * SEG * _k)
	head_pts.append(paa)
	var pidossa: bool = kur and kahva.is_valid()  # pää pelastajan kädessä: kaula roikkuu vapaana
	for i in N:
		if _pin_w[i] > 0.999:
			_pv[i] = _p[i]  # kiinteän pisteen nopeus nollaan: vapautettu piste ei sinkoa
			continue
		var v := (_p[i] - _pv[i]) * DAMP
		_pv[i] = _p[i]
		_p[i] += v + g
		if i >= n1 and not pidossa:  # kaula ja pää vetävät kohti ohjattua asentoa (lihakset)
			if kur:
				_p[i] = _p[i].move_toward(head_pts[i - n1], NOPEUS * _k * dt)
			else:
				_p[i] = _p[i].lerp(head_pts[i - n1], 0.35 if i < N - 3 else 0.8)
	var ps: Dictionary = Lapimenot.parts(ch)
	var bodies := []
	for nm: String in (BODY_KURISTA if kur else BODY_PARTS):
		if ps.has(nm):
			var pt: Dictionary = ps[nm]
			var gp := sk.get_bone_global_pose(pt.bi)
			bodies.append([pt, gp, gp.affine_inverse()])
	var seg := SEG * _k
	var up := upv
	var back := -_fwd()
	var anc := []
	for a: Array in _anchors:
		anc.append([a[0], _bone(a[1]) + (up * float(a[2]) + back * float(a[3])) * _k, ANCHOR_PULL * float(a[4])])
	var kx := _kaulan_kehys() if kur else Transform3D.IDENTITY
	var lattia: Vector3 = (ch.model.transform * sk.transform).affine_inverse() * Vector3.ZERO  # tanssijan jalkojen taso
	var kxi := kx.affine_inverse()
	for _it in ITER:
		for a: Array in anc:
			_p[a[0]] = _p[a[0]].lerp(a[1], a[2])
		for i in N:
			if _pin_w[i] > 0.0:
				_p[i] = _p[i].lerp(_pin_at[i], _pin_w[i])
		for i in range(1, N):  # nivelvälit: korjaus jaetaan vapaiden painojen suhteessa
			var d := _p[i] - _p[i - 1]
			var l := d.length()
			if l < 0.000001:
				continue
			var m0 := 1.0 - _pin_w[i - 1]
			var m1 := 1.0 - _pin_w[i]
			if m0 + m1 < 0.001:
				continue
			var corr := d * (1.0 - seg / l) / (m0 + m1)
			_p[i - 1] += corr * m0
			_p[i] -= corr * m1
		for i in range(1, N - 1):  # taivutus: keskipiste kohti naapurien keskiarvoa
			if _pin_w[i] > 0.999:
				continue
			_p[i] = _p[i].lerp((_p[i - 1] + _p[i + 1]) * 0.5, BEND)
		for i in N:  # vartalon pinnalle
			if _pin_w[i] > 0.999:
				continue
			var rs := _radius(float(i) / float(N - 1)).x * _k
			# Lapimenot-kappale on lihan sisällä: kuristuksessa olkavarsille lisävaraa
			_p[i] = _push_out(_p[i], bodies, rs + (RAAJA_VARA * _k if kur else 0.0))
			if kur and not _kt.is_empty():  # mitattu pinta viimeisenä: raajan kappale ei työnnä rintakehän sisään
				_p[i] = kx * _taulu_ulos(kxi * _p[i], rs)
			if kur:
				_p[i] += upv * maxf(0.0, rs - (_p[i] - lattia).dot(upv))
	if kur:
		for i in N:
			if _pin_w[i] < 0.999:
				_p[i] = _edell[i].move_toward(_p[i], NOPEUS_VAPAA * _k * maxf(dt, 0.0001))
	_nop = 0.0
	if delta > 0.0001:
		for i in N:
			_nop = maxf(_nop, _p[i].distance_to(_edell[i]) / _k / delta)
	_rebuild()
	process_us = lerpf(process_us, float(Time.get_ticks_usec() - t_us), 0.05)


# --- Kuristus ---------------------------------------------------------------------

## Kaulan kehys luurangon avaruudessa: origo kaulan tyvessä, x = tanssijan vasen, y = ylös kaulaa pitkin, z = eteen.
## Suunnat seuraavat ylintä selkänikamaa (spine_03), joten hartiat pysyvät tauluissa paikallaan pään kääntyessä.
func _kaulan_kehys() -> Transform3D:
	var sk: Skeleton3D = ch.skeleton
	var b: Basis = sk.get_bone_global_pose(sk.find_bone("spine_03")).basis.orthonormalized() * (_kt.get("kanta", Basis()) as Basis)
	return Transform3D(b, _bone("neck_01"))


## Mittaa kaulan, hiusten, hartioiden ja rintakehän pinnan nykyasennosta (kerran kuristuksen alussa, asento valmiina).
## Taulut kaulan kehyksessä (luurangon yksiköissä), putken säde rs mukana (Minkowskin summa), joten käärmeen keskilinja
## saa olla tasan taulun arvossa:
##   kaula[t][kulma] = pienin sallittu säde akselista (kaulan ja pään iho, hiukset HIUS_PAINUMA syvemmällä)
##   rinta[t][kulma] = sama rintakehälle (rinnat ja yläosa mukana), hartia[kulma][r] = pienin sallittu korkeus hartialla.
func _mittaa_kaula() -> void:
	_kt = {}
	var sk: Skeleton3D = ch.skeleton
	var sp := sk.get_bone_global_pose(sk.find_bone("spine_03")).basis.orthonormalized()
	var a := (_bone("Head") - _bone("neck_01")).normalized()
	var up := (sk.global_transform.basis.inverse() * Vector3.UP).normalized()
	a = a.slerp(up, 0.5).normalized()
	var z := _fwd()
	z = (z - a * z.dot(a)).normalized()
	_kt["kanta"] = sp.inverse() * Basis(a.cross(z), a, z)
	var rs := R_MAX * _k * 1.03
	var kaula := PackedFloat32Array()
	var rinta := PackedFloat32Array()
	kaula.resize(NT * NA)
	rinta.resize(NT * NA)
	var hartia := PackedFloat32Array()
	hartia.resize(NA * NR)
	hartia.fill(-1000.0)
	var kbones := []
	var tbones := ["spine_01", "spine_02", "spine_03"]
	for i in sk.get_bone_count():
		var nm := sk.get_bone_name(i)
		var low := nm.to_lower()
		if low.begins_with("neck") or low.begins_with("head") or low.begins_with("jaw") or low.begins_with("eye"):
			kbones.append(nm)
		elif low.contains("clavicle") or low.contains("shoulder") or low.begins_with("upperarm") or low.contains("breast"):
			tbones.append(nm)
	var inv := _kaulan_kehys().affine_inverse()
	var kw: Array = []
	var kp := _pisteet(kbones, false, kw)
	var hp := _pisteet(kbones + tbones, true)
	var tp := _pisteet(tbones, false)
	if kp.is_empty():  # headless: verkkoa ei ole, karkea varalla (Lapimenot-kappaleiden mitat)
		print("KAARME PINTA ei tarkistettu (verkkoa ei paisteta ilman näyttöä)")
		for ti in NT:
			for b in NA:
				kaula[ti * NA + b] = 0.085 * _k + rs
				rinta[ti * NA + b] = 0.15 * _k + rs
		for b in NA:
			for ri in NR:
				hartia[b * NR + ri] = (0.0 if ri < 18 else -10.0) * _k + rs
	else:
		# Epäkäslihas (kaulan luun pisteet kaulan ulkopuolella) kuuluu hartiaan: käärme lepää sen päällä.
		var hart := PackedVector3Array()
		for ki in kp.size():
			var q := inv * kp[ki]
			var luu := ""  # hallitseva luu: leuka (pää) ei ole hartiaa, vaikka se on matalalla
			var bw := -1.0
			for bn: String in kw[ki]:
				if float(kw[ki][bn]) > bw:
					bw = kw[ki][bn]
					luu = bn
			if luu.begins_with("neck") and q.y < 0.05 * _k and Vector2(q.x, q.z).length() > KAULA_R * _k:
				hart.append(q)
			else:
				_kartuta(kaula, q, rs, 0.0)
		for q in hp:
			_kartuta(kaula, inv * q, rs, HIUS_PAINUMA * _k)
		for q0 in tp:
			hart.append(inv * q0)
		for q in hart:
			_kartuta(rinta, q, rs, 0.0)
			var r := Vector2(q.x, q.z).length()
			var ab := _kulmabin(atan2(q.x, q.z))
			for ri in range(maxi(int((r - rs) / (DT * _k)), 0), mini(int((r + rs) / (DT * _k)) + 2, NR)):
				var dr := ri * DT * _k - r
				if absf(dr) >= rs:
					continue
				var h := q.y + sqrt(rs * rs - dr * dr)
				for db in [-1, 0, 1]:
					var ix := posmod(ab + db, NA) * NR + ri
					hartia[ix] = maxf(hartia[ix], h)
	# Kulmasuunnassa tasoitus: käärme ei seuraa painanteita (kolmen lokeron suurin, sitten keskiarvo).
	for tb: PackedFloat32Array in [kaula, rinta]:
		for ti in NT:
			var row := tb.slice(ti * NA, ti * NA + NA)
			var mx := PackedFloat32Array()
			for b in NA:
				mx.append(maxf(row[b], maxf(row[posmod(b - 1, NA)], row[(b + 1) % NA])))
			for b in NA:
				tb[ti * NA + b] = maxf(row[b], (mx[posmod(b - 1, NA)] + mx[b] + mx[(b + 1) % NA]) / 3.0)
	_kt["kaula"] = kaula
	_kt["rinta"] = rinta
	_kt["hartia"] = hartia
	_kt["rs"] = rs
	# Alempi kierros hartioiden päällä: korkeus ja säde kulmittain (kiintopiste, sitten tasoitus).
	var tl := PackedFloat32Array()
	for b in NA:
		var th := float(b) / NA * TAU
		var t := -0.03 * _k
		for _k2 in 4:
			var r := _lue(kaula, t, th)
			t = maxf(-0.03 * _k, _lue_hartia(th, r))
		tl.append(t)
	for _s in 3:
		var tl2 := tl.duplicate()
		for b in NA:
			tl2[b] = maxf(tl[b], (tl[posmod(b - 2, NA)] + tl[posmod(b - 1, NA)] + tl[b] + tl[(b + 1) % NA] + tl[(b + 2) % NA]) / 5.0)
		tl = tl2
	_kt["ala"] = tl
	# Kierteen pisteiden määrä: KIERROKSIA kierrosta kiinni-asennossa, loppu on häntää.
	_c0 = 0
	_laske_kierre(0.0)
	var n := 1
	while n < _kulmat.size() and _kulmat[n] - KULMA0 < KIERROKSIA * TAU:
		n += 1
	_c0 = maxi(LOPPU_I - n + 1, 8)
	if OS.get_environment("KAARME_LOKI") != "":
		print("KAARME taulut: pisteitä kaula %d hiukset %d vartalo %d, kierre %d pistettä alkaen %d" % [kp.size(), hp.size(), tp.size(), n, _c0])
		for b in range(0, NA, 3):
			var th := float(b) / NA * TAU
			print("  kulma %3d: ala %.3f m, säde %.3f m" % [b * 360 / NA, tl[b] / _k, _lue(kaula, tl[b], th) / _k])


## Hahmon pinnan pisteet luurangon avaruudessa: vain hiukset tai vain iho ja vaatteet (MPFB:n hiusverkko erotetaan nimellä).
func _pisteet(bones: Array, hiukset: bool, weights: Variant = null) -> PackedVector3Array:
	var piilo := []
	for mi in ch.skeleton.get_children():
		if mi is MeshInstance3D and mi.visible and mi != self:
			var hius: bool = mi.has_meta("hair_press") or String(mi.name).trim_prefix("Human_") in Mpfb.HAIR.values()
			if hius != hiukset:
				mi.visible = false
				piilo.append(mi)
	var out := Pose.limb_points(ch, ch.skeleton, bones, 0, weights)
	for mi: MeshInstance3D in piilo:
		mi.visible = true
	return out


func _kulmabin(th: float) -> int:
	return posmod(int(round(th / TAU * NA)), NA)


## Pinnan piste säteittäiseen tauluun: putken keskilinjan pienin säde korkeuksilla |t - q.y| < rs. pehmeä = sallittu painuma.
func _kartuta(tb: PackedFloat32Array, q: Vector3, rs: float, pehmea: float) -> void:
	var r := Vector2(q.x, q.z).length() - pehmea
	var b := _kulmabin(atan2(q.x, q.z))
	var t0 := T_ALA * _k
	var dt := DT * _k
	for ti in range(maxi(int((q.y - rs - t0) / dt), 0), mini(int((q.y + rs - t0) / dt) + 2, NT)):
		var d := t0 + ti * dt - q.y
		if absf(d) >= rs:
			continue
		var v := r + sqrt(rs * rs - d * d)
		for db in [-1, 0, 1]:
			var ix := ti * NA + posmod(b + db, NA)
			if v > tb[ix]:
				tb[ix] = v


func _lue(tb: PackedFloat32Array, t: float, th: float) -> float:
	var ft := clampf((t - T_ALA * _k) / (DT * _k), 0.0, NT - 1.001)
	var i := int(ft)
	ft -= i
	var fb := fposmod(th / TAU * NA, float(NA))
	var b := int(fb) % NA
	var b1 := (b + 1) % NA
	fb -= floorf(fb)
	return lerpf(lerpf(tb[i * NA + b], tb[i * NA + b1], fb), lerpf(tb[(i + 1) * NA + b], tb[(i + 1) * NA + b1], fb), ft)


func _lue_hartia(th: float, r: float) -> float:
	var tb: PackedFloat32Array = _kt.hartia
	var ri := int(r / (DT * _k) + 0.5)
	if ri >= NR:
		return -1000.0
	var fb := fposmod(th / TAU * NA, float(NA))
	var b := int(fb) % NA
	var x := tb[b * NR + ri]
	var y := tb[((b + 1) % NA) * NR + ri]
	if x < -900.0 or y < -900.0:
		return maxf(x, y)
	return lerpf(x, y, fb - floorf(fb))


## Vapaa piste (kaulan kehys) pinnan ulkopuolelle: kaulan, pään ja hiusten taulu säteittäin, rintakehä joko ylös
## hartian päälle tai säteittäin sen mukaan, kumpi on lyhyempi matka. rs = putken säde tässä kohdassa.
func _taulu_ulos(q: Vector3, rs: float) -> Vector3:
	var r := Vector2(q.x, q.z).length()
	if r < 0.0001 or r > NR * DT * _k or q.y < T_ALA * _k:
		return q
	var th := atan2(q.x, q.z)
	var ohut: float = float(_kt.rs) - rs  # taulut on laskettu paksuimmalle kohdalle
	var ylin := (T_ALA + (NT - 1) * DT) * _k
	if q.y < ylin:
		var rk := _lue(_kt.kaula, q.y, th) - ohut
		if r < rk and r > 0.0:
			q = Vector3(q.x / r * rk, q.y, q.z / r * rk)
			r = rk
	var hy := _lue_hartia(th, r) - ohut
	if q.y < hy:
		var rr := _lue(_kt.rinta, q.y, th) - ohut
		if r < rr:
			if hy - q.y < rr - r:
				q.y = hy
			else:
				q = Vector3(q.x / r * rr, q.y, q.z / r * rr)
	return q


## Kierteen piste kulmassa phi (kasvaa päätä kohti), ulos = lisäsäde: [paikka kaulan kehyksessä].
func _kierre_piste(phi: float, ulos: float) -> Vector3:
	var rs: float = _kt.rs
	var tl: PackedFloat32Array = _kt.ala
	var fb := fposmod(phi / TAU * NA, float(NA))
	var b := int(fb) % NA
	var t := lerpf(tl[b], tl[(b + 1) % NA], fb - floorf(fb))
	# Nousu ylemmälle kierrokselle vasemmalla kyljellä juuri ennen kuin kierre tulee alkunsa päälle. Kiinteä 75° riittää,
	# kun niskassa on hiukset (kierteen säde n. 10 cm); paljaalla kaulalla (säde 8 cm) nouseva kierros menee alkunsa
	# sisään (itseväli 0,81, docs/avoimet-viat.md).
	t += smoothstep(KULMA0 + TAU - deg_to_rad(75.0), KULMA0 + TAU - deg_to_rad(2.0), phi) * NOUSU * rs
	var r := _lue(_kt.kaula, t, phi) + ulos
	var avoin := smoothstep(0.006, 0.03, ulos / _k)  # auki-asennossa hartioiden ja rinnan yli
	if avoin > 0.0:
		t = lerpf(t, maxf(t, _lue_hartia(phi, r)), avoin)
		r = maxf(r, _lue(_kt.kaula, t, phi))
	return Vector3(sin(phi) * r, t, cos(phi) * r)


## Kierre pisteväleittäin indeksistä _c0 päähän asti: venymätön spiraali, jonka säde kasvaa avaus * AVAUS_K metriä
## köyden metriä kohti (0 = kiinni kaulalla, 1 = auki).
func _laske_kierre(avaus: float) -> void:
	var n := N - _c0
	_kierre.resize(n)
	_kulmat.resize(n)
	var seg := SEG * _k
	var lisa := kiristys * 0.06 * R_MAX * _k  # lihas paksunee puristaessa
	var phi := KULMA0
	var p := _kierre_piste(phi, lisa)
	_kierre[0] = p
	_kulmat[0] = phi
	for j in range(1, n):
		var ulos := lisa + avaus * AVAUS_K * SEG * _k * j
		var dphi := seg / maxf(Vector2(p.x, p.z).length(), 0.01)
		var q := p
		for _it in 4:
			q = _kierre_piste(phi + dphi, ulos)
			var l := q.distance_to(p)
			if l < 0.00001:
				break
			dphi *= clampf(seg / l, 0.5, 2.0)
		phi += dphi
		p = q
		_kierre[j] = p
		_kulmat[j] = phi


## Kuristus alkaa: pinta mitataan nykyasennosta (kutsuja on asettanut kaulan ja selän kuristusasentoon), ja käärme
## luikertelee auki-spiraalista kiinni KIERTO_T sekunnissa.
func aloita_kurista() -> void:
	_mittaa_kaula()
	if ch.heilunta != null:
		ch.heilunta.voima = 0.0  # kierteet on mitattu tukan päälle
	tila = "kurista"
	kiristys = 0.0
	vapautus = 0.0
	kahva = Callable()
	_avaus = 1.0
	_siirto = 0.0
	_anchors = []
	_paa = _p[N - 1] if _p.size() == N else head_target
	_katse = head_look


func _targets_kurista(delta: float) -> void:
	_siirto += delta
	_pin_w.fill(0.0)
	var u := clampf((_siirto - 0.35) / (KIERTO_T - 0.35), 0.0, 1.0)
	_avaus = pow(1.0 - smoothstep(0.0, 1.0, u), 1.5) * AVAUS_ALKU
	_laske_kierre(_avaus)
	var kx := _kaulan_kehys()
	var n := LOPPU_I - _c0 + 1
	var askel := NOPEUS * _k * maxf(delta, 0.0001)
	# Häntä irtoaa käsivarresta ja jää roikkumaan selän taakse, kaula vapautuu kyynärvarresta.
	if _siirto < 0.4:
		var tail := _helix("_l", TAIL_PIN, true)
		for i in TAIL_PIN:
			_pin_w[i] = pow(1.0 - _siirto / 0.4, 2.0) * 0.3
			_pin_at[i] = tail[i]
	for j in _kierre.size():
		var i := _c0 + j
		var w := 1.0
		if i > LOPPU_I:  # kaula ja pää johtavat kiertymistä, sitten ne siirtyvät ohjattuun asentoon
			w = 1.0 - smoothstep(0.55, 0.85, u)
			w = w if w > 0.98 else w * 0.2
		var r := _irti(i, n)
		w *= (1.0 - r) * (1.0 - r)
		var at := _kierre[j]
		if r > 0.0:
			at += Vector3(at.x, 0, at.z).normalized() * 0.035 * _k * r
		_pin_w[i] = w
		_pin_at[i] = _p[i].move_toward(kx * at, askel)
	if kahva.is_valid():  # pelastajan käsi pitää päätä
		var h: Array = kahva.call()
		var ax: Vector3 = (h[1] as Vector3).normalized()
		_katse = ax
		_paa = (h[0] as Vector3) + ax * 2.0 * SEG * _k
		for i in range(KAHVA_I - 1, N):  # myös kämmenen pikkusormen puoli suorana: runko ei taitu käden läpi
			_pin_w[i] = 1.0
			_pin_at[i] = _p[i].move_toward((h[0] as Vector3) + ax * float(i - KAHVA_I) * SEG * _k, askel * 1.5)
	else:  # ohjattu pää liukuu kohteeseen
		_paa = _paa.move_toward(head_target, askel) if u > 0.5 else _p[N - 1]
		_katse = _katse.slerp(head_look.normalized(), minf(1.0, delta * 6.0)).normalized() if u > 0.5 \
			else (_p[N - 1] - _p[N - 3]).normalized()


## Pisteen i irtoaminen 0..1 (vapautus 0..3 kuorii kierrettä pään päästä häntää kohti).
func _irti(i: int, n: int) -> float:
	if vapautus <= 0.0 or i < _c0:
		return 0.0
	if i > LOPPU_I:
		return smoothstep(0.0, 0.15, vapautus)
	var si := 3.0 * (LOPPU_I - i + 0.5) / float(n)
	return smoothstep(0.0, 1.0, (vapautus - si) / 0.45 + 0.5)


## Käärme pois näkyvistä (lava jää tanssijalle, Make on laatikossaan).
func piiloon() -> void:
	tila = "piilossa"
	if ch.heilunta != null:
		ch.heilunta.voima = 1.0
	visible = false
	set_process(false)
	kahva = Callable()


## Takaisin tanssin asentoon alusta.
func reset_tanssi() -> void:
	tila = "tanssi"
	if ch.heilunta != null:
		ch.heilunta.voima = 0.35
	_p = PackedVector3Array()
	_anchors = ANCHORS
	kiristys = 0.0
	vapautus = 0.0
	kahva = Callable()
	visible = true
	set_process(true)


## Kieli heti ulos (Make nuolaisee).
func nuolaise() -> void:
	_flick = -0.01


## Keskilinjan piste i solmun space avaruudessa.
func point_in(i: int, space: Node3D) -> Vector3:
	return Pose.rel_xf(ch.skeleton, space) * _p[clampi(i, 0, N - 1)]


## Rungon suunta päätä kohti pisteessä i (space-avaruus, yksikkövektori).
func suunta_in(i: int, space: Node3D) -> Vector3:
	var d := _p[mini(i + 1, N - 1)] - _p[maxi(i - 1, 0)]
	return (Pose.rel_xf(ch.skeleton, space).basis * d).normalized()


## Kaulan akselista ulospäin osoittava normaali pisteessä i (space-avaruus, yksikkövektori).
func ulos_in(i: int, space: Node3D) -> Vector3:
	var kx := _kaulan_kehys()
	var q := kx.affine_inverse() * _p[clampi(i, 0, N - 1)]
	return (Pose.rel_xf(ch.skeleton, space).basis * (kx.basis * Vector3(q.x, 0, q.z))).normalized()


## Kaulan keskipiste (kierteen korkeudella) solmun space avaruudessa.
func kaula_in(space: Node3D) -> Vector3:
	return Pose.rel_xf(ch.skeleton, space) * (_kaulan_kehys() * Vector3(0, 0.03 * _k, 0))


## Säde (m) pisteessä i.
func sade(i: int) -> float:
	return _radius(float(i) / float(N - 1)).x


## Kiinni olevan kierteen viimeinen piste (irtoamisrintama).
func front_index() -> int:
	var n := LOPPU_I - _c0 + 1
	return clampi(LOPPU_I - int(round(vapautus / 3.0 * n)), _c0 - 1, LOPPU_I)


## Kierteen piste, joka on lähimpänä kulmaa th (rad, 0 = edessä, + = tanssijan vasen) ja yhä kiinni; -1 = irronnut.
func kierre_kulmassa(th: float) -> int:
	var best := -1
	var bd := 0.25
	for j in _kulmat.size():
		var i := _c0 + j
		if i > LOPPU_I or _pin_w[i] < 0.5:
			continue
		var d := absf(wrapf(_kulmat[j] - th, -PI, PI))
		if d < bd:
			bd = d
			best = i
	return best


## Kiinni olevan kierteen kierrokset.
func kierrokset() -> float:
	var f := front_index() - _c0
	return (_kulmat[f] - _kulmat[0]) / TAU if f > 0 and f < _kulmat.size() else 0.0


## Suurin nivelväli suhteessa lepoväliin (1 = ei venymää) ja sen indeksi: Vector2(venymä, indeksi).
func venyma() -> Vector2:
	var m := Vector2.ZERO
	for i in range(1, N):
		var v := _p[i].distance_to(_p[i - 1]) / (SEG * _k)
		if v > m.x:
			m = Vector2(v, i)
	return m


## Kierteen omat kierrokset: pienin ei-naapurivälien etäisyys säteiden summana (alle 1 = käärme itsensä sisällä).
func itsevali() -> float:
	var m := INF
	var mi_ := -1
	var mj_ := -1
	for i in range(_c0, LOPPU_I):
		if _pin_w[i] < 0.5 or _pin_w[i + 1] < 0.5:
			continue
		for j in range(i + 5, LOPPU_I):
			if _pin_w[j] < 0.5 or _pin_w[j + 1] < 0.5:
				continue
			var c := Geometry3D.get_closest_points_between_segments(_p[i], _p[i + 1], _p[j], _p[j + 1])
			var d := c[0].distance_to(c[1]) / (2.0 * R_MAX * _k)
			if d < m:
				m = d
				mi_ = i
				mj_ = j
	if OS.get_environment("KAARME_LOKI") != "" and mi_ >= 0:
		var inv := _kaulan_kehys().affine_inverse()
		var qa: Vector3 = inv * _p[mi_]
		var qb: Vector3 = inv * _p[mj_]
		print("KAARME itseväli %.2f: pisteet %d ja %d, kulma %.0f / %.0f, korkeus %.3f / %.3f m, säde %.3f / %.3f m" % [m, mi_, mj_,
			rad_to_deg(atan2(qa.x, qa.z)), rad_to_deg(atan2(qb.x, qb.z)), qa.y / _k, qb.y / _k,
			Vector2(qa.x, qa.z).length() / _k, Vector2(qb.x, qb.z).length() / _k])
	return m


func max_nopeus() -> float:
	return _nop


## Tarkka läpimeno paistetusta verkosta: ihon ja hiusten pisteiden suurin syvyys putken sisällä (mm), pisteet TAIL_PIN:stä
## päähän (häntä kiertää kyynärvartta, V-303). Kyynärvarret ja kädet eivät ole mukana (kämmenen rako mitataan erikseen).
func syvyys_iho() -> Dictionary:
	var out := {"iho_mm": 0.0, "hius_mm": 0.0, "iho_i": -1, "iho_luu": "", "hius_i": -1}
	var sk: Skeleton3D = ch.skeleton
	var bones := []
	for i in sk.get_bone_count():
		var nm := sk.get_bone_name(i)
		if not (nm.begins_with("lowerarm") or nm.begins_with("hand") or nm.begins_with("thumb") or nm.begins_with("index")
				or nm.begins_with("middle") or nm.begins_with("ring") or nm.begins_with("pinky") or nm.begins_with("calf")
				or nm.begins_with("foot") or nm.begins_with("ball") or nm.begins_with("toe")):
			bones.append(nm)
	var box := AABB(_p[TAIL_PIN], Vector3.ZERO)
	for i in range(TAIL_PIN, N):
		box = box.expand(_p[i])
	box = box.grow(0.05 * _k)
	for mesh_i in [1, 2]:
		var w: Array = []
		var pts := _pisteet(bones, mesh_i == 2, w)
		if pts.is_empty() and mesh_i == 1:
			print("KAARME SYVYYS IHO ei tarkistettu (verkkoa ei paisteta ilman näyttöä)")
			return out
		var key := "iho_mm" if mesh_i == 1 else "hius_mm"
		for qi in pts.size():
			var q := pts[qi]
			if not box.has_point(q):
				continue
			for i in range(TAIL_PIN, N - 1):
				var a := _p[i]
				var b := _p[i + 1]
				if absf(q.y - a.y) > 0.1 * _k and absf(q.y - b.y) > 0.1 * _k:
					continue
				var c := Geometry3D.get_closest_point_to_segment(q, a, b)
				var f := c.distance_to(a) / maxf(a.distance_to(b), 0.0001)
				var d := (lerpf(sade(i), sade(i + 1), f) * _k - q.distance_to(c)) / _k * 1000.0
				if d > float(out[key]):
					out[key] = d
					if mesh_i == 2:
						out.hius_i = i
					else:
						out.iho_i = i
						var bw := -1.0
						for bn: String in w[qi]:
							if float(w[qi][bn]) > bw:
								bw = w[qi][bn]
								out.iho_luu = bn
	return out


func _push_out(q: Vector3, bodies: Array, rs: float) -> Vector3:
	for b: Array in bodies:
		var pt: Dictionary = b[0]
		var gp: Transform3D = b[1]
		var d: Vector3 = (b[2] as Transform3D) * q - (pt.c as Vector3)
		var ax: Vector3 = pt.a
		var tt := d.dot(ax)
		var t0: float = pt.t0
		var t1: float = pt.t1
		if tt < t0 - rs or tt > t1 + rs:
			continue
		var radial := d - ax * tt
		var rl := radial.length()
		if rl > float(pt.rmax) + rs:  # säteiden ulkopuolella: ei säteen hakua
			continue
		if rl < 0.00001:
			continue
		var r := Lapimenot._radius(pt, clampf(tt, t0, t1), d) + rs
		if tt < t0 or tt > t1:  # pään yli: pallomainen pääty
			var over := (t0 - tt) if tt < t0 else (tt - t1)
			r = sqrt(maxf(r * r - over * over, 0.0))
		if rl < r:
			q = gp * ((pt.c as Vector3) + ax * tt + radial / rl * r)
	return q


## Suurin läpimeno vartalon kappaleisiin (Lapimenot.parts, sama malli kuin _push_out), myös kiinteille pisteille:
## {vapaat_mm, pinnatut_mm, i_max}. Halpa osapohjainen mittari testeille (ihon tarkka mittaus: syvyys_iho).
func syvyys() -> Dictionary:
	var out := {"vapaat_mm": 0.0, "pinnatut_mm": 0.0, "i_max": -1}
	if ch == null or _p.size() != N:
		return out
	var sk: Skeleton3D = ch.skeleton
	var ps: Dictionary = Lapimenot.parts(ch)
	var bodies := []
	for nm: String in BODY_PARTS:
		if ps.has(nm):
			var gp := sk.get_bone_global_pose(ps[nm].bi)
			bodies.append([ps[nm], gp, gp.affine_inverse()])
	var worst := 0.0
	for i in N:
		var rs := _radius(float(i) / float(N - 1)).x * _k
		var d := 0.0
		for b: Array in bodies:
			d = maxf(d, _push_out(_p[i], [b], rs).distance_to(_p[i]) / _k * 1000.0)
		var key := "pinnatut_mm" if _pin_w[i] > 0.999 else "vapaat_mm"
		out[key] = maxf(out[key], d)
		if d > worst:
			worst = d
			out.i_max = i
	return out


## Putki Catmull-Rom-käyrälle, kehän kehys kuljetetaan pitkin rungon selkäpuoli ylöspäin (laikut pysyvät selässä).
func _rebuild() -> void:
	var sk: Skeleton3D = ch.skeleton
	var up := (sk.global_transform.basis.inverse() * Vector3.UP).normalized()
	var pts := PackedVector3Array()
	for i in N - 1:
		var p0 := _p[maxi(i - 1, 0)]
		var p1 := _p[i]
		var p2 := _p[i + 1]
		var p3 := _p[mini(i + 2, N - 1)]
		for s in SUB:
			var t := float(s) / float(SUB)
			var t2 := t * t
			var t3 := t2 * t
			pts.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	pts.append(_p[N - 1])
	var m := pts.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nrm := Vector3.ZERO
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	verts.resize(m * (SIDES + 1))
	norms.resize(m * (SIDES + 1))
	var head_dir := Vector3.ZERO
	var head_up := up
	for i in m:
		var tdir := (pts[mini(i + 1, m - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if i == 0:
			nrm = (up - tdir * up.dot(tdir)).normalized()
		else:
			nrm = (nrm - tdir * nrm.dot(tdir)).normalized()
			var want := (up - tdir * up.dot(tdir))
			if want.length() > 0.2:
				nrm = nrm.slerp(want.normalized(), 0.08).normalized()  # selkä hiljalleen ylöspäin
		var bi := tdir.cross(nrm)
		var u := float(i) / float(m - 1)
		var r := _radius(u) * _k
		for j in SIDES + 1:
			var a := float(j) / float(SIDES) * TAU
			var off := nrm * cos(a) * r.y + bi * sin(a) * r.x
			verts[i * (SIDES + 1) + j] = pts[i] + off
			norms[i * (SIDES + 1) + j] = (nrm * cos(a) / r.y + bi * sin(a) / r.x).normalized()
		if i == m - 4:
			head_dir = tdir
			head_up = nrm
	for i in m - 1:
		for j in SIDES:
			var a0 := i * (SIDES + 1) + j
			var a1 := a0 + 1
			var b0 := a0 + SIDES + 1
			var b1 := b0 + 1
			for idx: int in [a0, b0, a1, a1, b0, b1]:
				st.set_color(_cols[idx])
				st.set_normal(norms[idx])
				st.add_vertex(verts[idx])
	# Kuonon kärki umpeen.
	var tip := pts[m - 1]
	var last := (m - 1) * (SIDES + 1)
	for j in SIDES:
		for idx: int in [last + j + 1, last + j]:  # kiertosuunta kuten kyljissä (muuten kuono näytti ontolta putkelta)
			st.set_color(_cols[idx])
			st.set_normal(norms[idx])
			st.add_vertex(verts[idx])
		st.set_color(_cols[last])
		st.set_normal(head_dir)
		st.add_vertex(tip + head_dir * 0.004 * _k)
	mesh = st.commit()
	# Silmät pään sivuilla, kieli kuonosta.
	var hi := m - 1 - int(round(0.032 / SEG * SUB))
	var hp := pts[clampi(hi, 0, m - 1)]
	var side := head_dir.cross(head_up).normalized()
	var hr := _radius(float(hi) / float(m - 1)) * _k
	for k in 2:
		var sg := 1.0 if k == 0 else -1.0
		_eyes[k].position = hp + side * sg * hr.x * 0.9 + head_up * hr.y * 0.3
	_update_tongue(tip, head_dir, head_up)


## Kieli: haarukkapää lipoo ulos ja sisään noin kahden sekunnin välein.
func _update_tongue(tip: Vector3, dir: Vector3, up: Vector3) -> void:
	_flick -= get_process_delta_time()
	if _flick < -0.5:
		_flick = randf_range(1.2, 2.8) / kieli_tiheys
	var out := clampf(sin(clampf(-_flick / 0.5, 0.0, 1.0) * PI), 0.0, 1.0) if _flick < 0.0 else 0.0
	if out <= 0.01:
		_tongue.visible = false
		return
	_tongue.visible = true
	var side := dir.cross(up).normalized()
	var L := 0.045 * _k * out
	var w := 0.0025 * _k
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := tip - dir * 0.004 * _k
	var fork := base + dir * L * 0.75 + up * sin(_t * 40.0) * 0.003 * _k
	var tris := [[base - side * w, base + side * w, fork + side * w * 0.6], [base - side * w, fork + side * w * 0.6, fork - side * w * 0.6]]
	for sgn: float in [-1.0, 1.0]:
		var e := fork + dir * L * 0.25 + side * sgn * 0.008 * _k * out
		tris.append([fork - side * w * 0.6 * -sgn, fork + side * w * 0.6 * sgn, e])
	for tri: Array in tris:
		for q: Vector3 in tri:
			st.set_normal(up)
			st.add_vertex(q)
	_tongue.mesh = st.commit()
