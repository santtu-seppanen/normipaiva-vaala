extends RefCounted
## Sylinterin muotoisen esineen (tölkki, pullo, muki, pullonkaula) ote minkä tahansa hahmon kädessä.
## Käyttö: const Ote := preload("res://scripts/ote.gd"); Ote.hold(hahmo, "_r", tolkki, 0.033, Vector3(0, 0.06, 0)).
##
## Malli on voimaote (cylindrical power grip, ks. docs/ote.md): kämmen sylinterin kylkeä vasten, sylinterin akseli
## poikittain kämmenen yli hieman vinossa (etusormen tyvestä pikkurillin puolelle kohti rannetta), sormet koukistuvat
## akselin ympäri sylinterin pintaan ja peukalo kiertää vastakkaiselta puolelta (tenarista) eteen. Esineen +Y osoittaa
## peukalon ja etusormen puolelle ("ylös", kun ranne on luonteva), +Z kämmenestä poispäin.
##
## Kaikki lasketaan käden luun lepoavaruudessa luiden paikoista (ei luiden akseleista), joten sama koodi toimii
## Quaterniuksen ja MPFB:n luurangoille ja vasemmalle ja oikealle kädelle: kämmenen normaali on T-asennon alaspäin
## (molemmat luurangot ovat T-asennossa kämmenet alas), sormien suunta ranteesta keskisormen tyveen ja poikkisuunta
## pikkurillin tyvestä etusormen tyveen. Sormien nivelkulmat ratkaistaan kerran (kukin nivel kiertyy sylinterin
## akselin suuntaisen akselin ympäri, kunnes seuraava nivel on sormen paksuuden päässä pinnasta), ja hahmo asettaa
## ne joka ruutu animaation päälle (character.gd set_grip).

const Pose := preload("res://scripts/pose.gd")
const Nivelet := preload("res://scripts/nivelet.gd")

const FINGERS := ["index", "middle", "ring", "pinky"]
## Mitat Quaterniuksen miehen käden mittakaavassa (keskisormen tyvi 0,112 m ranteesta); skaalataan käden pituudella.
## Mitattu tools/testit/ote.gd:llä paistetusta verkosta (sormien ja kämmenen rako esineen pintaan).
const HAND_REF := 0.112
const PALM_H := 0.017  # kämmenen pinta käden luun linjasta (kämmenen puoli)
const FINGER_R := 0.0085  # sormen säde (luu sormen keskellä)
const THUMB_R := 0.010
const GRIP_BACK := 0.22  # sylinterin akseli rystysten linjasta kohti rannetta (osuus käden pituudesta): kämmenen poimu
## Sivuava ote ohuesta varresta: varsi on lähempänä sormien tyveä. Kämmenen poimussa tyvijaos ylettyisi juuri varren kohdalle, jolloin
## keskinivel jäisi suoraksi ja sormet roikkuisivat varren yli. Säteiden välillä paikka siirtyy tasaisesti.
const GRIP_BACK_OHUT := 0.08
const OHUT := [0.02, 0.03]
const MAX_FLEX := [1.75, 1.9, 1.4]  # tyvi-, keski- ja kärkinivelen suurin koukistus (rad)
## Sovitus verkkoon (fit): sormen ja kämmenen lähin piste näin kauas esineen pinnasta (m), korjaus enintään.
const FIT_GAP := 0.001
const FIT_MIN := -0.012
const FIT_MAX := 0.03
const FIT_ROUNDS := 7
const SUORA := 0.12  # sivuava: keski- ja kärkinivel ojentuu lepoasennosta enintään näin paljon (rad)
const PEUKALO_KOUKKU := [0.0, 0.7, 0.45]  # sivuava: peukalon nivelten suurin koukistus (rad); enemmän näyttää taittuneelta
const TENARI_SOFT := -0.003  # peukalon tyven lihas saa painua esinettä vasten (m)
static var _fit_cache := {}  # profiili|käsi|säde|vinous -> korjaukset (fit)


## Ottaa esineen käteen. lr = "_r" tai "_l". radius = esineen säde (m) ottokohdassa. at = esineen omassa avaruudessa
## (+Y akseli) kohta, joka tulee kämmenen keskelle (esim. tölkin puoliväli). opts:
##   oblique (rad, 0,2): akselin vinous kämmenessä; spread (0..1, 1): sormien levitys akselin suuntaan;
##   pysty (0..1, 0): esine pidetään pystyssä ihmisen nivelten rajoissa (character.gd _apply_grip_upright:
##   kyynärvarren kierto, ranteen koukistus ja sivutaivutus, tarvittaessa kyynärpään koukistus);
##   kyynarpaa (true): saako kyynärpää koukistua (false: vain ranne ja kyynärvarsi, kun käsivarsi on asetettu muuten).
##   flip: true = esineen +Y pikkurillin puolelle (esim. pullo suulla alas kaadettaessa);
##   sivuava (oletus true holdissa ja tartussa; suorassa solve- ja fit-kutsussa pyydettävä): sormien jaokset sivuavat pintaa (solve); haro (0..1, 0,25): sormien harotuksesta jäävä osa.
## Palauttaa BoneAttachment3D:n (vapautus: release).
static func hold(ch: Node3D, lr: String, node: Node3D, radius: float, at := Vector3.ZERO, opts := {}) -> BoneAttachment3D:
	var old := release(ch, lr, true)
	if old != null and old != node:
		old.queue_free()
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	opts = opts.merged({"sivuava": true})
	var g := solve(ch, lr, radius, opts, fit(ch, lr, radius, opts))
	if g.is_empty():
		push_warning("Ote: hahmolla ei ole käden luita (%s)" % lr)
		var fb: BoneAttachment3D = ch.attach("hand" + lr, node, Vector3.ZERO)
		return fb
	var sk: Skeleton3D = ch.skeleton
	var ba := BoneAttachment3D.new()
	ba.bone_name = "hand" + lr
	ba.name = "Ote" + lr
	sk.add_child(ba)
	var b: Basis = g.obj_basis
	node.transform = Transform3D(b, g.center - b * at)
	ba.add_child(node)
	var pysty := {}
	if float(opts.get("pysty", 0.0)) > 0.0:
		pysty = {"up": g.up_local, "f": g.f, "n": g.n, "a": g.a, "w": float(opts.pysty), "kyynarpaa": bool(opts.get("kyynarpaa", true))}
	ch.set_grip(lr, g.rots, pysty)
	ch.refresh_pose()
	return ba


## Irrottaa otteen: sormet takaisin animaatiolle ja esine pois kädestä (vapautetaan, ellei keep).
static func release(ch: Node3D, lr: String, keep := false) -> Node3D:
	ch.clear_grip(lr)
	var sk: Skeleton3D = ch.skeleton
	var ba := sk.get_node_or_null("Ote" + lr)
	if ba == null:
		return null
	ba.name = "Ote_pois"
	var obj: Node3D = ba.get_child(0) if ba.get_child_count() > 0 else null
	if keep and obj != null:
		ba.remove_child(obj)
	ba.queue_free()
	return obj


## Käden kehys luun lepoavaruudessa: wrist (origo), f (sormet), n (kämmenestä ulos sormien koukun puolelle),
## a (pikkurillistä etusormeen), len (ranteesta keskisormen tyveen). Tyhjä, jos luita ei ole.
static func hand_frame(sk: Skeleton3D, lr: String) -> Dictionary:
	var hi := sk.find_bone("hand" + lr)
	var ii := sk.find_bone("index_01" + lr)
	var mi := sk.find_bone("middle_01" + lr)
	var pi := sk.find_bone("pinky_01" + lr)
	if hi < 0 or ii < 0 or mi < 0 or pi < 0:
		return {}
	var hg := sk.get_bone_global_rest(hi)
	var inv := hg.affine_inverse()
	var m := inv * sk.get_bone_global_rest(mi).origin
	var idx := inv * sk.get_bone_global_rest(ii).origin
	var pk := inv * sk.get_bone_global_rest(pi).origin
	var f := m.normalized()
	var n0 := hg.basis.inverse() * Vector3.DOWN  # T-asento: kämmen alas
	var n := (n0 - f * f.dot(n0)).normalized()
	var a := n.cross(f).normalized()
	if a.dot(idx - pk) < 0.0:
		a = -a
	return {"hi": hi, "inv": inv, "f": f, "n": n, "a": a, "len": m.length(), "idx": idx, "pk": pk, "mid": m}


## Ratkaisee otteen: sormien paikalliset kierrot (luu -> Quaternion) ja esineen kehys käden luun avaruudessa.
## adj (fit): "palm" = kämmenen etäisyyden lisä (m), "fin" = {sormi: säteen lisä (m)}.
## opts.sivuava: jokainen sormen jaos on pinnan tangentti, joten sormi kiertää esineen ihoa myöten. Ilman sitä nivelet viedään
## kehälle: jaoksen keskikohta painuisi silloin pinnan sisään, joten sovitus työntää sormen irti, ja sormi jää suoraksi.
static func solve(ch: Node3D, lr: String, radius: float, opts := {}, adj := {}) -> Dictionary:
	var sk: Skeleton3D = ch.skeleton
	var fr := hand_frame(sk, lr)
	if fr.is_empty():
		return {}
	var s: float = (ch.model.transform * sk.transform).basis.get_scale().x
	var hs: float = fr.len / HAND_REF
	var r := radius / s
	var f: Vector3 = fr.f
	var n: Vector3 = fr.n
	var a: Vector3 = fr.a
	var ob := float(opts.get("oblique", 0.2))
	var up := (a * cos(ob) + f * sin(ob)).normalized()  # esineen akseli: etusormen pää kauempana ranteesta
	var knuck: Vector3 = (fr.idx + fr.pk) / 2.0
	# Kämmenen taso kulkee rystysten ja ranteen kautta: nostetaan keskipiste kämmenen pinnasta säteen verran.
	var taakse := GRIP_BACK
	if bool(opts.get("sivuava", false)):
		taakse = lerpf(GRIP_BACK_OHUT, GRIP_BACK, smoothstep(OHUT[0], OHUT[1], radius))
	var c: Vector3 = knuck - n * n.dot(knuck) - f * (taakse * fr.len) + n * (PALM_H * hs + r + float(adj.get("palm", 0.0)) / s)
	var fin: Dictionary = adj.get("fin", {})
	# 2D-taso akselia vastaan: e1 (sormien suunta akselia vastaan), e2 = n; koukistus = kierto e1 -> e2.
	var e1 := (f - up * f.dot(up)).normalized()
	var e2 := (n - up * n.dot(up) - e1 * n.dot(e1)).normalized()
	var hinge := e1.cross(e2).normalized()
	var to2 := func(p: Vector3) -> Vector2:
		var d := p - c
		return Vector2(d.dot(e1), d.dot(e2))
	var inv: Transform3D = fr.inv
	var rots := {}
	var spread := float(opts.get("spread", 1.0))
	var sivuava := bool(opts.get("sivuava", false))
	var haro := float(opts.get("haro", 0.25))
	var frs: Dictionary = Nivelet.frames(ch) if sivuava else {}
	var suorana := {}  # sivuava: jaokset, joiden nivel on jo suorana: rako korjataan edellisestä nivelestä (fit)
	for fn in FINGERS + ["thumb"]:
		var chain: Array = []  # luuindeksit tyvestä kärkeen, viimeinen = kärki (leaf tai arvio)
		for k in ["01", "02", "03"]:
			var bi := sk.find_bone("%s_%s%s" % [fn, k, lr])
			if bi >= 0:
				chain.append(bi)
		if chain.size() < 2:
			continue
		var leaf := sk.find_bone("%s_04_leaf%s" % [fn, lr])
		# Luiden kehykset käden avaruudessa (lepo).
		var gs: Array = []
		for bi in chain:
			gs.append(inv * sk.get_bone_global_rest(bi))
		var tip_local: Vector3
		if leaf >= 0:
			tip_local = sk.get_bone_rest(leaf).origin
		else:
			var last: int = chain[chain.size() - 1]
			tip_local = sk.get_bone_rest(last).origin.normalized() * sk.get_bone_rest(last).origin.length() * 0.85
		var thumb: bool = fn == "thumb"
		var rad: float = r + (THUMB_R if thumb else FINGER_R) * hs + float(fin.get(fn, 0.0)) / s
		for j in chain.size():
			if sivuava:  # jokaisella jaoksella oma paksuus: tyvi on paksu ja kärki ohut
				rad = r + (THUMB_R if thumb else FINGER_R) * hs + float(fin.get("%s_%02d" % [fn, j + 1], 0.0)) / s
			var gj: Transform3D = gs[j]
			var child: Vector3 = (gs[j + 1] as Transform3D).origin if j + 1 < chain.size() else gj * tip_local
			var jp := gj.origin
			var q := Basis()
			if thumb and j == 0:
				# Peukalon tyvi (tenari): suunnataan sylinterin tangenttipisteeseen, josta peukalo jatkaa myötäpäivään
				# (sormia vastaan) eteen. Akselin suuntainen osa puolitetaan: peukalo etusormen tasolle.
				var p2: Vector2 = to2.call(jp)
				var d2: float = p2.length()
				var dir2: Vector2
				var rad0 := rad + float(adj.get("thumb0", 0.0)) / s  # tenarin sovitus (fit)
				if d2 > rad0 * 1.001:
					var al := acos(clampf(rad0 / d2, -1.0, 1.0))
					var tp := Vector2.from_angle(p2.angle() - al) * rad0
					dir2 = (tp - p2).normalized()
				else:
					dir2 = Vector2(sin(p2.angle()), -cos(p2.angle()))
				# Akselin suuntainen osa pois: peukalon tyvi on etusormen tyven tasolla, joten peukalo kiertää esineen
				# kylkeä etusormen kohdalla eikä jää sen pään yli (MPFB:n peukalo osoittaa levossa 0,38 etusormen suuntaan).
				var cur := child - jp
				var want := (e1 * dir2.x + e2 * dir2.y) * cur.length()
				q = Basis(_arc(cur, want))
			else:
				var sign := -1.0 if thumb else 1.0
				if sivuava and not thumb and j == 0:
					# Sormet yhteen: suunta kämmenen tasossa kohti keskisormen ja akselin poikkisuunnan puoliväliä.
					var oma := (child - jp) - n * (child - jp).dot(n)
					var yhteinen := (f + e1 - n * e1.dot(n)).normalized()
					q = Basis(n, oma.signed_angle_to(yhteinen, n) * (1.0 - haro))
					child = jp + q * (child - jp)
				var th: float
				var akseli := hinge
				if sivuava and thumb and frs.has(chain[j]):
					# Peukalo taipuu vain oman nivelensä suuntaan, joka on vinossa esineen akseliin nähden.
					var niv: Dictionary = frs[chain[j]]
					akseli = ((gs[j - 1] as Transform3D).basis.orthonormalized() * (niv.y0 as Vector3).cross(niv.f0)).normalized()
					var ks := _kosketuskulma(jp, child, akseli, c, up, rad, PEUKALO_KOUKKU[mini(j, 2)])
					th = ks.x
					if ks.y > rad * 1.3:  # oma akseli ei vie pintaan (Quaterniuksen peukalo): esineen akselin ympäri
						akseli = hinge
						th = _wrap_angle(to2.call(jp), to2.call(child), rad, sign)
					elif ks.y < rad - 0.0002:
						suorana["%s_%02d" % [fn, j + 1]] = "%s_%02d" % [fn, j]
				elif sivuava:
					th = _tangent_angle(to2.call(jp), to2.call(child), rad, sign)
					if j > 0 and th < -SUORA:
						th = -SUORA
						suorana["%s_%02d" % [fn, j + 1]] = "%s_%02d" % [fn, j]
				else:
					th = _wrap_angle(to2.call(jp), to2.call(child), rad, sign)
				th = clampf(th, -MAX_FLEX[mini(j, 2)], MAX_FLEX[mini(j, 2)])
				if not thumb and j == 0 and spread < 1.0:
					# Sormet lähemmäs toisiaan: tyvinivel kääntyy kohti keskisormea kämmenen normaalin ympäri.
					q = Basis(n, -(1.0 - spread) * 0.15 * signf(jp.dot(a) - fr.mid.dot(a)))
				q = Basis(akseli, th) * q
			# Kierretään nivel jp:n ympäri ja kaikki sen jälkeiset kehykset mukana.
			var rot := Transform3D(q, jp - q * jp)
			for k in range(j, gs.size()):
				gs[k] = rot * (gs[k] as Transform3D)
			# Paikallinen kierto: vanhemman (käsi tai edellinen sormiluu) kehykseen.
			var par: Transform3D = Transform3D() if j == 0 else gs[j - 1]
			var loc: Transform3D = par.affine_inverse() * (gs[j] as Transform3D)
			rots[chain[j]] = loc.basis.orthonormalized().get_rotation_quaternion()
	# Nivelten rajoihin jo ratkaisussa (tangon otteessa keskinivelet ojentuivat 1-6° yli): set_grip ei joudu rajaamaan
	# (NIVELRAJA), ja sovitus (fit) mittaa samaa otetta, joka näkyy.
	var nfr: Dictionary = frs if not frs.is_empty() else Nivelet.frames(ch)  # sivuava on jo hakenut kehykset
	for i: int in rots:
		if nfr.has(i):
			rots[i] = Nivelet.clamp_rot(nfr[i], rots[i])
	var yv := -up if bool(opts.get("flip", false)) else up
	var zv := (n - yv * n.dot(yv)).normalized()
	var xv := yv.cross(zv).normalized()
	var obj := Basis(xv / s, yv / s, zv / s)  # esine maailman mitoissa: luurangon mittakaava pois
	return {"rots": rots, "center": c, "obj_basis": obj, "up_local": yv, "up_axis": up, "radius_sk": r, "scale": s,
		"f": f, "n": n, "a": a, "suorana": suorana}


## Käden luun asento, kun otteen (solve) sylinteri on pisteessä p akselin suuntaan ja kämmen painaa suuntaan sisaan:
## Transform3D (origo = käden luu, kanta = set_ik_orient) samassa avaruudessa kuin p (hahmon avaruus). Akselin etumerkki
## valitaan niin, että sormet osoittavat mahdollisimman paljon suuntaan sormet (kyynärpäästä poispäin).
static func kasi(g: Dictionary, p: Vector3, akseli: Vector3, sisaan: Vector3, sormet: Vector3) -> Transform3D:
	var up: Vector3 = (g.up_axis as Vector3).normalized()
	var n: Vector3 = g.n
	n = (n - up * n.dot(up)).normalized()
	var lok := Basis(up, n, up.cross(n))
	var ax := akseli.normalized()
	var nn := (sisaan - ax * sisaan.dot(ax)).normalized()
	var paras := Basis()
	var bd := -INF
	for sg: float in [1.0, -1.0]:
		var u: Vector3 = ax * sg
		var b := Basis(u, nn, u.cross(nn)) * lok.transposed()
		var d := (b * (g.f as Vector3)).dot(sormet)
		if d > bd:
			bd = d
			paras = b
	return Transform3D(paras, p - paras * (g.center as Vector3) * float(g.scale))


## Käsi kiinteään tankoon (mopon kahva, tankotanssin tanko): sormet sovitetaan säteeseen kerran hahmoa kohden, ja käsivarren IK
## tuo käden paikalleen. Kaikki hahmon avaruudessa: p = kohta tangon akselilla, akseli, sisaan = kämmenen painosuunta,
## sormet = suunta kyynärpäästä poispäin, vihje = kyynärpään paikka. Kutsu joka ruutu; irrota: clear_ik ja clear_grip.
static func tartu(ch: Node3D, lr: String, sade: float, p: Vector3, akseli: Vector3, sisaan: Vector3, sormet: Vector3, vihje: Vector3,
		opts := {"oblique": 0.12}) -> void:
	var avain := tartu_avain(lr, sade, opts)
	if not ch.has_meta(avain):
		opts = opts.merged({"sivuava": true})
		ch.set_meta(avain, solve(ch, lr, sade, opts, fit(ch, lr, sade, opts)))
	var g: Dictionary = ch.get_meta(avain)
	ch.set_meta("tanko_ote%s_%d" % [lr, roundi(sade * 10000.0)], g)
	if g.is_empty():
		return
	if not ch.has_grip(lr):
		ch.set_grip(lr, g.rots)
	var k := kasi(g, p, akseli, sisaan, sormet)
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, k.origin, vihje)
	ch.set_ik_orient("arm" + lr, k.basis, 1.0)


## Tällä säteellä viimeksi tartuttu ote (sama sanakirja kuin solve antoi; tyhjä, jos ei ole tartuttu). Kutsu tartun jälkeen.
static func tartuttu(ch: Node3D, lr: String, sade: float) -> Dictionary:
	return ch.get_meta("tanko_ote%s_%d" % [lr, roundi(sade * 10000.0)], {})


## Metatiedon avain, johon tartu tallettaa sovitetun otteen (sama säde eri vinoudella on eri ote). Nimessä ei saa olla miinusta:
## metatiedon nimi on tunniste, ja set_meta hylkää muut.
static func tartu_avain(lr: String, sade: float, opts := {}) -> String:
	return ("tanko_ote%s_%d_%d" % [lr, roundi(sade * 10000.0), roundi(float(opts.get("oblique", 0.12)) * 100.0)]).replace("-", "m")


## Sormien koukistus osittain: rots (solve) painolla w lepoasennosta (suorat sormet) kohti täyttä otetta; peukalon paino
## erikseen (−1 = sama), koska puoliksi koukussa peukalo sojottaa esineen läpi.
static func osittain(ch: Node3D, rots: Dictionary, w: float, peukalo := -1.0) -> Dictionary:
	var out := {}
	for i: int in rots:
		var wi := peukalo if peukalo >= 0.0 and ch.skeleton.get_bone_name(i).begins_with("thumb") else w
		out[i] = ch.skeleton.get_bone_rest(i).basis.get_rotation_quaternion().slerp(rots[i], clampf(wi, 0.0, 1.0))
	return out


## Pinsettiote: ohut tanko (naula, tulitikku, kynä) peukalon ja etusormen päiden välissä, muut sormet löysästi koukussa.
## Etusormi koukistuu PINCH_ETU verran, peukalon kärkinivelen keskikohta viedään sitä vasten (CCD tyvestä kärkeen) ja
## tanko kulkee sormenpäiden välistä. kallistus (rad): 0 = tanko etusormen kärjen suuntainen (kämmen alaspäin, kun tanko on
## pystyssä), PI / 2 = kämmenen poikki (kämmen sivulle). sivu (rad) kiertää otteen etusormen kärjen ympäri: 0 = tanko pehmeällä
## puolella, + = peukalon puoleisella kyljellä. etu ja muut = sormien koukistukset. Palauttaa saman kuin solve; esineen
## +Z = sormien suunta (ranteesta rystysiin) tangon poikki, joten kyynärvarsi tulee -Z:n puolelta. adj kuten solve
## ("fin": index ja thumb). Lisäksi karki, suunta ja pehmea = etusormen pää, suunta ja pehmeä puoli käden luun avaruudessa
## (osoittava sormi, hedelmapeli_game.gd).
const PINCH_ETU := [1.35, 0.5, 0.12]
const PINCH_MUUT := {"middle": [1.2, 0.85, 0.4], "ring": [1.2, 1.05, 0.5], "pinky": [1.15, 1.1, 0.5]}


static func pinch(ch: Node3D, lr: String, radius: float, opts := {}, adj := {}) -> Dictionary:
	var sk: Skeleton3D = ch.skeleton
	var fr := hand_frame(sk, lr)
	if fr.is_empty():
		return {}
	var s: float = (ch.model.transform * sk.transform).basis.get_scale().x
	var hs: float = fr.len / HAND_REF
	var r := radius / s
	var f: Vector3 = fr.f
	var n: Vector3 = fr.n
	var a: Vector3 = fr.a
	var hinge := f.cross(n).normalized()
	var inv: Transform3D = fr.inv
	var fin: Dictionary = adj.get("fin", {})
	var rots := {}
	var ketju := func(fn: String) -> Array:  # [luut, kehykset käden avaruudessa, kärki viimeisen luun avaruudessa]
		var luut: Array = []
		for k in ["01", "02", "03"]:
			var bi := sk.find_bone("%s_%s%s" % [fn, k, lr])
			if bi >= 0:
				luut.append(bi)
		var gs: Array = luut.map(func(bi: int) -> Transform3D: return inv * sk.get_bone_global_rest(bi))
		var leaf := sk.find_bone("%s_04_leaf%s" % [fn, lr])
		var tip: Vector3 = sk.get_bone_rest(leaf).origin if leaf >= 0 else sk.get_bone_rest(luut[-1]).origin * 0.85
		return [luut, gs, tip]
	var kierra := func(gs: Array, j: int, q: Basis) -> void:  # nivel j ja kaikki sen jälkeen
		var jp: Vector3 = (gs[j] as Transform3D).origin
		var rot := Transform3D(q, jp - q * jp)
		for k in range(j, gs.size()):
			gs[k] = rot * (gs[k] as Transform3D)
	var talteen := func(luut: Array, gs: Array) -> void:
		for j in luut.size():
			var par: Transform3D = Transform3D() if j == 0 else gs[j - 1]
			rots[luut[j]] = (par.affine_inverse() * (gs[j] as Transform3D)).basis.orthonormalized().get_rotation_quaternion()
	# Etusormi ja muut sormet: koukistus kämmenen poikkiakselin ympäri.
	var etu: Array = ketju.call("index")
	for fn: String in ["index", "middle", "ring", "pinky"]:
		var c: Array = etu if fn == "index" else ketju.call(fn)
		var kulmat: Array = opts.get("etu", PINCH_ETU) if fn == "index" else opts.get("muut", PINCH_MUUT)[fn]
		for j in (c[0] as Array).size():
			kierra.call(c[1], j, Basis(hinge, kulmat[mini(j, 2)]))
		talteen.call(c[0], c[1])
	var kark: Transform3D = etu[1][-1]
	var tip: Vector3 = kark * (etu[2] as Vector3)
	var suunta := (tip - kark.origin).normalized()  # etusormen kärjen suunta
	var pad := hinge.cross(suunta).normalized()  # sormenpään pehmeän puolen suunta (koukun sisäpuoli)
	var kylki := a
	var sv := float(opts.get("sivu", 0.0))
	if sv != 0.0:
		a = (a - suunta * a.dot(suunta) - pad * a.dot(pad)).normalized()
		kylki = (a * cos(sv) - pad * sin(sv)).normalized()
		pad = (pad * cos(sv) + a * sin(sv)).normalized()
	var q0 := kark.origin.lerp(tip, 0.6)
	var c0 := q0 + pad * (FINGER_R * hs + r + float(fin.get("index", 0.0)) / s)  # tangon akseli
	var kohde := c0 + pad * (THUMB_R * hs + r + float(fin.get("thumb", 0.0)) / s)
	# Peukalo: kärkinivelen keskikohta kohteeseen; tyvi kääntyy vapaasti, muut nivelet vain osan matkasta.
	var peu: Array = ketju.call("thumb")
	var pg: Array = peu[1]
	for it in 40:
		for j in range(pg.size() - 1, -1, -1):
			var g3: Transform3D = pg[-1]
			var kohta := g3.origin.lerp(g3 * (peu[2] as Vector3), 0.6)
			if kohta.distance_to(kohde) < 0.0002:
				break
			var jp: Vector3 = (pg[j] as Transform3D).origin
			var q := Quaternion.IDENTITY.slerp(_arc(kohta - jp, kohde - jp), [1.0, 0.35, 0.25][mini(j, 2)])
			kierra.call(pg, j, Basis(q))
	talteen.call(peu[0], pg)
	var kall := float(opts.get("kallistus", 0.6))
	var up := (-suunta * cos(kall) + kylki * sin(kall)).normalized()
	up = (up - pad * up.dot(pad)).normalized()
	var zv := (f - up * f.dot(up)).normalized()
	var xv := up.cross(zv).normalized()
	var lahin: Transform3D = pg[-1]
	return {"rots": rots, "karki": tip, "suunta": suunta, "pehmea": pad, "center": c0, "obj_basis": Basis(xv / s, up / s, zv / s), "up_local": up, "up_axis": up, "radius_sk": r,
		"scale": s, "f": f, "n": n, "a": a, "vajaa": lahin.origin.lerp(lahin * (peu[2] as Vector3), 0.6).distance_to(kohde) * s}


## pinch paistettuun verkkoon sovitettuna: etusormen ja peukalon iho FIT_GAP päähän tangon pinnasta (kuten fit).
static func pinch_fit(ch: Node3D, lr: String, radius: float, opts := {}) -> Dictionary:
	var adj := {"fin": {"index": 0.0, "thumb": 0.0}}
	var g := pinch(ch, lr, radius, opts, adj)
	if DisplayServer.get_name() == "headless" or g.is_empty():
		return g
	for it in FIT_ROUNDS:
		ch.set_grip(lr, g.rots)
		ch.refresh_pose()
		var raot := gaps(ch, lr, g, 0.01)  # vain sormenpäiden kohta
		if OS.get_environment("OTE_DEBUG") != "":
			print("OTE pinch ", lr, " kierros ", it, " raot ", raot, " korjaus ", adj)
		var valmis := true
		for part in ["index", "thumb"]:
			var corr: float = (FIT_GAP - float(raot.get(part, FIT_GAP))) * 0.85
			if absf(corr) > 0.0005:
				valmis = false
			adj.fin[part] = clampf(float(adj.fin[part]) + corr, FIT_MIN, FIT_MAX)
		if valmis:
			break
		g = pinch(ch, lr, radius, opts, adj)
	ch.clear_grip(lr)
	return g


## Sovittaa otteen hahmon paistettuun verkkoon: luut eivät kulje sormien ja kämmenen keskellä (MPFB: sormen kämmenpuoli
## n. 9 mm paksumpi kuin Quaterniuksella, Quaterniuksen peukalo paksumpi), joten kunkin sormen kiertosäde ja kämmenen
## etäisyys korjataan, kunnes lähin pinnan piste on FIT_GAP päässä esineestä (enintään FIT_ROUNDS kierrosta). Tulos välimuistiin
## hahmon kontaktiprofiilin (malli, pituus, vartalo) mukaan. Ilman näyttöä (headless) verkkoa ei ole: ei korjausta.
static func fit(ch: Node3D, lr: String, radius: float, opts := {}) -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return {}
	var pk: String = ch.profile_key if "profile_key" in ch else ""
	var key := "%s|%s|%d|%.2f" % [pk if pk != "" else str(ch.get_instance_id()), lr, roundi(radius * 1000.0), float(opts.get("oblique", 0.2))]
	if bool(opts.get("sivuava", false)):
		key += "|%.2f" % float(opts.get("haro", 0.25))
	if _fit_cache.has(key):
		return _fit_cache[key]
	var adj := {"palm": 0.0, "fin": {}}
	var had: bool = ch.has_grip(lr)
	var dbg := OS.get_environment("OTE_DEBUG") != ""
	var sivuava := bool(opts.get("sivuava", false))
	for it in FIT_ROUNDS * (2 if sivuava else 1):
		var g := solve(ch, lr, radius, opts, adj)
		if g.is_empty():
			return {}
		ch.set_grip(lr, g.rots)
		ch.refresh_pose()
		var gaps := gaps(ch, lr, g, 0.06, sivuava)
		if dbg:
			print("OTE fit ", lr, " kierros ", it, " raot ", gaps, " korjaus ", adj)
		var done := true
		# Suorana olevan jaoksen painuma korjataan edellisestä nivelestä (ketjua taaksepäin), joka kääntyy loivemmin.
		var siirto := {}
		for part: String in gaps:
			var alku := part
			while (g.suorana as Dictionary).has(alku):
				alku = g.suorana[alku]
			if alku != part and float(gaps[part]) < FIT_GAP:
				siirto[alku] = maxf(float(siirto.get(alku, 0.0)), FIT_GAP - float(gaps[part]))
		for part: String in siirto:
			if not gaps.has(part) or float(gaps[part]) > FIT_GAP - float(siirto[part]):
				gaps[part] = FIT_GAP - float(siirto[part])
		for part in gaps:
			if part == "tenari":
				# Pehmeä: saa painua TENARI_SOFT verran; syvemmällä peukalon tyvi kääntyy loivemmin (tangentti kauempaa).
				var tc: float = (TENARI_SOFT - float(gaps[part])) * 0.85
				var t0 := float(adj.get("thumb0", 0.0))
				if tc > 0.0005 or t0 > 0.0:
					var t1 := clampf(t0 + tc, 0.0, 0.04)
					if absf(t1 - t0) > 0.0005:
						done = false
					adj["thumb0"] = t1
				continue
			var corr: float = (FIT_GAP - float(gaps[part])) * 0.85
			if corr > 0.0 and (g.suorana as Dictionary).has(part):
				continue
			if absf(corr) > 0.0005:
				done = false
			if part == "palm":
				adj.palm = clampf(float(adj.palm) + corr, FIT_MIN, FIT_MAX)
			else:
				adj.fin[part] = clampf(float(adj.fin.get(part, 0.0)) + corr, FIT_MIN, FIT_MAX)
		if done:
			break
	if not had:
		ch.clear_grip(lr)
	_fit_cache[key] = adj
	return adj


## Lähimmän pinnan pisteen rako esineen kylkeen (m) osittain ("palm", "index", ..., "thumb"), solve-tuloksen g mukaan
## (käden nykyinen asento). Vain esineen akselin suunnassa käden kohdalla olevat pisteet (±vali m). jaoksittain: sormien
## avaimet jaoksina ("index_01", "index_02", ...).
static func gaps(ch: Node3D, lr: String, g: Dictionary, vali := 0.06, jaoksittain := false) -> Dictionary:
	var bones: Array = ["hand" + lr]
	for fn in FINGERS + ["thumb"]:
		for k in ["01", "02", "03"]:
			bones.append("%s_%s%s" % [fn, k, lr])
	var w: Array = []
	var pts := Pose.limb_points(ch, ch, bones, 1, w)
	var sk: Skeleton3D = ch.skeleton
	var hand: Transform3D = ch.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))
	var inv: Transform3D = hand.affine_inverse()
	var s: float = g.scale
	var c: Vector3 = g.center
	var up: Vector3 = g.up_axis
	var r: float = g.radius_sk
	var out := {}
	for i in pts.size():
		var d: Vector3 = inv * pts[i] - c
		var t := d.dot(up)
		if absf(t) * s > vali:
			continue
		var gap := ((d - up * t).length() - r) * s
		var best := ""
		var bw := -1.0
		for bn in (w[i] as Dictionary):
			if float(w[i][bn]) > bw:
				bw = float(w[i][bn])
				best = bn
		# Peukalon tyvi (thumb_01) on tenarin pehmeä lihas, joka painuu esinettä vasten: se ei ohjaa sovitusta.
		# Peukalon säteeseen se veti peukalon 3 cm irti ja kämmeneen kämmenen 2 cm irti (Quaternius); erillisenä "tenari".
		if best.begins_with("thumb_01"):
			out["tenari"] = minf(float(out.get("tenari", INF)), gap)
			continue
		var part := "palm" if best.begins_with("hand") else best.get_slice("_", 0)
		if part != "palm" and not part in FINGERS and part != "thumb":
			continue
		if jaoksittain and part != "palm":
			part = best.trim_suffix(lr)
		out[part] = minf(float(out.get(part, INF)), gap)
	for k in out.keys():
		if out[k] == INF:
			out.erase(k)
	return out


## Nivelen kierto (rad, akselin ympäri), jolla lapsipiste osuu etäisyydelle rad akselista. p = nivel ja q = lapsi
## 2D-tasossa (akseli origossa). Kahdesta leikkauspisteestä valitaan se, joka on nivelestä eteenpäin kiertosuuntaan
## sign (sormet vastapäivään, peukalo myötäpäivään): valinta on jatkuva säteen suhteen, joten sovitus ei hypi
## ratkaisujen välillä. Jos ei ulotu pintaan, osoitetaan kohti akselia (tai poispäin, jos nivel on liian lähellä).
static func _wrap_angle(p: Vector2, q: Vector2, rad: float, sign: float) -> float:
	var v := q - p
	var l := v.length()
	var d := p.length()
	if l < 1e-6 or d < 1e-6:
		return 0.0
	var psi0 := v.angle()
	var val := (rad * rad - d * d - l * l) / (2.0 * l * d)
	var psi: float
	if val >= 1.0:
		psi = p.angle()
	elif val <= -1.0:
		psi = p.angle() + PI
	else:
		var ac := acos(val)
		psi = p.angle() + ac
		var x1 := p + Vector2.from_angle(psi) * l
		if sign * p.cross(x1) < 0.0:
			psi = p.angle() - ac
	return wrapf(psi - psi0, -PI, PI)


## Nivelen kierto (rad, akselin ympäri), jolla jaos p -> q sivuaa rad-säteistä ympyrää (akseli origossa) kiertosuuntaan sign:
## akseli jää sormilla (1) vasemmalle, peukalolla (-1) oikealle. Ympyrän sisällä olevasta nivelestä jaos kulkee kehän suuntaan.
static func _tangent_angle(p: Vector2, q: Vector2, rad: float, sign: float) -> float:
	var v := q - p
	var d := p.length()
	if v.length() < 1e-6 or d < 1e-6:
		return 0.0
	return wrapf(p.angle() + PI - sign * asin(clampf(rad / d, 0.0, 1.0)) - v.angle(), -PI, PI)


## Peukalon jaoksen jp -> child kierto (rad) akselin ympäri, jolla jaos ojennuksesta koukkuun kiertyessään ensi kerran koskee
## rad-säteiseen sylinteriin (keskipiste c, akseli up). Jos se ei yllä pintaan, lähimmäksi vievä kulma. Palauttaa [kulma,
## jaoksen etäisyys akselista]: alle rad = jaos on sisällä jo ojennettuna.
static func _kosketuskulma(jp: Vector3, child: Vector3, akseli: Vector3, c: Vector3, up: Vector3, rad: float, koukku: float) -> Vector2:
	var etaisyys := func(th: float) -> float:
		var a := jp - c
		var b := a + Basis(akseli, th) * (child - jp)
		a -= up * a.dot(up)
		b -= up * b.dot(up)
		return Geometry3D.get_closest_point_to_segment(Vector3.ZERO, a, b).length()
	var paras := -SUORA
	var pd: float = etaisyys.call(paras)
	if pd <= rad:
		return Vector2(paras, pd)
	var th := -SUORA
	while th < koukku:
		th += 0.04
		var d: float = etaisyys.call(th)
		if d <= rad:
			var lo := th - 0.04
			for k in 8:
				var m := (lo + th) / 2.0
				if float(etaisyys.call(m)) <= rad:
					th = m
				else:
					lo = m
			return Vector2(th, rad)
		if d < pd - 0.0001:
			pd = d
			paras = th
	return Vector2(paras, pd)


static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	var f := from.normalized()
	var t := to.normalized()
	var d := f.dot(t)
	if d > 0.99999:
		return Quaternion.IDENTITY
	if d < -0.99999:
		var ax := f.cross(Vector3.RIGHT)
		if ax.length() < 0.01:
			ax = f.cross(Vector3.UP)
		return Quaternion(ax.normalized(), PI)
	return Quaternion(f.cross(t).normalized(), acos(d))
