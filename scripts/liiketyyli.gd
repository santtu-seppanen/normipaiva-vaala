extends RefCounted
## Liiketyyli: hahmon oma tapa kävellä ja seistä valmiin animaation päällä (docs/liiketyyli.md).
##
## Yleinen kerros, ei hahmokohtainen: tyyli on taulukko lukuja (TYYLIT), ja sama laskenta käy jokaiselle hahmolle ja
## vartalolle, koska mitat otetaan hahmon omasta luurangosta (lonkkien väli hw, jalan pituus). Hahmo saa tyylin
## look-sanakirjan avaimella "tyyli" (Looks.make) tai kutsulla Character.set_tyyli(nimi, paino).
##
## Joka ruudulla animaation jälkeen ja ennen ohituksia ja IK:ta (character.gd _update_pose):
##  1. Animaation asento talteen (lantio, selkä, pää, jalat) luurangon avaruudessa.
##  2. Lantio siirtyy, kallistuu ja kiertyy kävelyn vaiheen (kävely) tai painojalan (seisonta) mukaan.
##  3. Selkä jakaa eron lantion ja rintakehän välillä kolmelle nikamalle; pää pitää animaation suunnan (vakaa katse).
##  4. Jalkaterät viedään kohteisiinsa kahden luun IK:lla (Character.ik_ratkaise): tukijalka pysyy maassa paikallaan,
##     vaikka lantio liikkuu. Kävelyssä raide kapenee (jalat lähes samalle viivalle) ja heilahtava jalka kiertää
##     tukijalan ohi animaation leveydeltä. Jos jalka ei yletä, lantio laskee tarvittavan verran (st.kurotus).
##  5. Nivelrajat (Nivelet) tyylin muuttamille luille: st.rajattu kertoo rajattujen määrän (0 = tyyli mahtuu rajoihin).
##
## Tyyli väistyy pehmeästi (HAIVYTYS), kun kohtaus ohjaa itse runkoa tai jalkoja (Character.runko_ohjattu) tai
## animaatio ei ole kävelyä (KAVELY) eikä seisontaa (SEISONTA): istuminen, tanssi ja esitysten koreografia ovat ennallaan.
## Kulmalla 0 asetettu rungon ohitus ei ole ohjausta: tyyli on päällä, kun koreografian voimakkuus on nolla.
## Kohtaus, joka rakentaa koreografiansa seisonnan perusasennon päälle ennen ensimmäistä ohitustaan (mittaa jalkojen
## paikat, asettaa IK-kohteet), ottaa seisonnan pois kutsulla Character.set_tyyli_osat(true, false).
##
## Suunnat (hahmon avaruus): eteen -Z, oikea +X. Kulmien etumerkit: kallistus + = oikea lonkka alas, kierto + = oikea
## lonkka eteen, ryhti + = lantion yläreuna eteen ja rinta ylös.

const Nivelet := preload("res://scripts/nivelet.gd")

## TYYLI_POIS=1: tyylit pois kaikilta (vertailuajot ja -kuvat ilman tyyliä, kuten NIVEL_POIS ja LAPIMENOT_POIS).
static var pois := OS.has_environment("TYYLI_POIS")
## TYYLI_LOKI=1: rivi aina, kun tyyli alkaa vaikuttaa hahmoon tai väistyy kokonaan (TYYLI <polku> ...).
static var loki := OS.has_environment("TYYLI_LOKI")

## Kävelyanimaatiot: v0 = animaation kohta (0..1), jossa vasen jalka osuu maahan (vasen on tukijalka v0..v0+0,5),
## ohi = kohta tukivaiheen alusta, jossa heilahtava jalka ohittaa tukijalan (mitattu: tools/testit/liiketyyli.gd).
const KAVELY := {"Walk": {"v0": 0.0, "ohi": 0.27}, "Walk_Formal": {"v0": 0.0, "ohi": 0.27}}
const SEISONTA := ["Idle", "Idle_Talking"]
## Luut, joiden ohitus kertoo, että kohtaus ohjaa runkoa (Character.runko_ohjattu).
const RUNKO := ["pelvis", "spine_01", "spine_02", "spine_03"]
const HAIVYTYS := 0.5  # s: tyylin häivytys sisään ja ulos (pehmeä alku ja loppu, tämän jälkeen kokonaan päällä tai pois)
const OHI_LEVEYS := 0.12  # vaihetta: kuinka pitkään heilahtava jalka on animaation leveydellä ohituksen ympärillä
## Osuus lantion ja rintakehän erosta nikamille spine_01 ja spine_02 (spine_03 saa loput): alaselkä seuraa lantiota ja
## taive on rintarangassa, jolloin rintakehä ja pää palaavat keskilinjalle, vaikka lantio työntyy sivulle.
const SELKA := [0.15, 0.5]
const LUUT := ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "upperarm_l", "upperarm_r",
	"thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]

## Tyylit. Kulmat asteina, siirrot osuutena lonkkien puolivälistä (hw), osuudet 0..1.
## Kävely: kapeus (0 = animaation raide, 1 = jalat samalla viivalla), keinu (lantio tukijalan päälle), kallistus
## (heilahtavan puolen lonkka alas), kierto (heilahtavan puolen lonkka eteen), pito (keinun viipymä ääriasennossa,
## 0 = sini, enintään 0,11), hartiat ja hartia_kallistus (hartioiden vastaliike lantion kierrosta ja kallistuksesta).
## Seisonta (s_): painojalan puolelle keinu, vapaan puolen lonkka alas (kallistus) ja eteen (kierto), jalat lähemmäs
## (kapeus sivusuunnassa, porras etu-takasuunnassa), polvi (astetta: vapaan jalan polvi kääntyy sisään), vaihto (s,
## painonsiirtojen väli).
## Yhteiset: ryhti (lantion kallistus eteen ja rinnan nosto), paa (osuus, jolla pää pitää animaation suunnan),
## kadet (astetta: olkavarret ulos +, vartaloa kohti -; väli vartaloon säilyy tämän lisäksi laskemalla) ja sormet
## (osuus, jolla sormet aukeavat nyrkistä kohti lepoasentoa). Vapaaehtoiset (vanhukset): kumara (astetta: yläselkä
## pyöristyy eteen, pää nousee katsomaan eteenpäin), polvet (lantion lasku osuutena jalan pituudesta: polvet koukussa) ja
## vaimea (osuus, jolla käsien heilunta eteen ja taakse vaimenee kävellessä).
const TYYLIT := {
	"viehkea": {
		"kapeus": 0.8, "keinu": 0.15, "kallistus": 9.0, "kierto": 8.0, "pito": 0.1, "hartiat": 0.6, "hartia_kallistus": 0.25,
		"s_keinu": 0.5, "s_kallistus": 9.0, "s_kierto": 4.0, "s_kapeus": 0.5, "s_porras": 0.6, "s_polvi": 12.0, "s_vaihto": 6.0,
		"ryhti": 4.0, "paa": 0.85, "kadet": 0.0, "sormet": 0.6,
	},
	"rento": {  # miesten arkiseisonta: jalat hartioiden alla, paino hieman toisella jalalla; kävely on animaation oma
		"kapeus": 0.0, "keinu": 0.0, "kallistus": 0.0, "kierto": 0.0, "pito": 0.0, "hartiat": 0.6, "hartia_kallistus": 0.25,
		"s_keinu": 0.28, "s_kallistus": 2.5, "s_kierto": 3.0, "s_kapeus": 0.6, "s_porras": 0.45, "s_polvi": 0.0, "s_vaihto": 9.0,
		"ryhti": 0.0, "paa": 0.85, "kadet": -4.0, "sormet": 0.5,
	},
	"vanha": {  # vanhukset (vanhuus.gd): kumara yläselkä, polvet hieman koukussa, jalat lähekkäin, paino vaihtuu harvoin
		"kapeus": 0.0, "keinu": 0.22, "kallistus": 1.5, "kierto": 0.0, "pito": 0.0, "hartiat": 0.3, "hartia_kallistus": 0.1,
		"s_keinu": 0.12, "s_kallistus": 1.0, "s_kierto": 2.0, "s_kapeus": 0.62, "s_porras": 0.6, "s_polvi": 0.0, "s_vaihto": 14.0,
		"ryhti": -3.0, "paa": 0.9, "kadet": -3.0, "sormet": 0.75, "kumara": 3.0, "polvet": 0.006, "vaimea": 0.55,
	},
}


## Asettaa hahmolle tyylin nimi painolla 0..1. Tuntematon tai tyhjä nimi poistaa tyylin.
static func aseta(ch: Node3D, nimi: String, paino := 1.0) -> void:
	if not ch.tyyli.is_empty():
		palauta(ch)
	if pois or not TYYLIT.has(nimi):
		ch.tyyli = {}
		return
	var sk: Skeleton3D = ch.skeleton
	var l := {}
	for n: String in LUUT:
		l[n] = sk.find_bone(n)
		if l[n] < 0:
			ch.tyyli = {}
			return
	var sormiluut := []  # [luu, lepokierto, osuus]
	for lr: String in ["_l", "_r"]:
		for f: String in ["thumb", "index", "middle", "ring", "pinky"]:
			for k: String in ["01", "02", "03"]:
				var i := sk.find_bone("%s_%s%s" % [f, k, lr])
				if i >= 0:
					sormiluut.append([i, sk.get_bone_rest(i).basis.get_rotation_quaternion(), 0.5 if f == "thumb" else 1.0])
	ch.tyyli = {
		"nimi": nimi, "sormiluut": sormiluut, "p": TYYLIT[nimi], "paino": clampf(paino, 0.0, 1.0), "luut": l,
		"hw": sk.get_bone_global_rest(l.thigh_l).origin.distance_to(sk.get_bone_global_rest(l.thigh_r).origin) * 0.5,
		"kavely": true, "seisonta": true,  # osat käytössä (Character.set_tyyli_osat)
		"wk": 0.0, "ws": 0.0,  # kävelyn ja seisonnan häivytyksen eteneminen 0..1 (paino = smoothstep)
		"vaihe": 0.0, "nopeus": 0.0, "ohi": 0.27,  # kävelyn vaihe 0..1 (0 = vasen jalka maahan) ja sen nopeus 1/s
		"t": 0.0, "puoli": 0.0, "p0": 0.0, "p1": 0.0, "pt": -1.0, "vaihto": 0.0,  # seisonnan painojalka: -1 vasen .. +1 oikea
		"alku": {},  # luu -> [paikka, kierto] ennen tyyliä (palauta)
		"kurotus": 0.0, "rajattu": 0,  # testeille: lantion lasku jalan ylettämiseksi (luurangon yksikköä), rajatut luut
	}


## Rento seisonta heti täydellä painolla (kohtaukset ja minipelit, joissa hahmo luodaan juuri ennen kuvaa): ilman häivytystä
## jalat liukuisivat ensimmäisen puolen sekunnin ajan lähemmäs toisiaan. Hahmon oma tyyli (look) pysyy.
static func rento(ch: Node3D) -> void:
	if ch.tyyli.is_empty():
		aseta(ch, "rento")
	if not ch.tyyli.is_empty() and ch.current() in SEISONTA:
		ch.tyyli.ws = 1.0


## Edellisen ruudun tyyli pois: luut takaisin siihen, mistä kayta() ne otti. Animaatio kirjoittaa raitansa tämän päälle;
## ilman raitaa (tai pysäytetyllä animaatiolla) luu ei jää tyylin asentoon eikä tyyli kerry ruutu ruudulta.
static func palauta(ch: Node3D) -> void:
	var alku: Dictionary = ch.tyyli.alku
	if alku.is_empty():
		return
	var sk: Skeleton3D = ch.skeleton
	for i: int in alku:
		sk.set_bone_pose_position(i, alku[i][0])
		sk.set_bone_pose_rotation(i, alku[i][1])
	alku.clear()


## Häivytyksen eteneminen 0..1 tasaisella nopeudella: perillä tasan HAIVYTYS sekunnissa. Paino on tästä smoothstep.
static func _kohti(w: float, tavoite: float, delta: float) -> float:
	return move_toward(w, tavoite, delta / HAIVYTYS)


## Seisonnan painojalka -1..+1: aluksi taaempi jalka, sitten vaihto p.s_vaihto sekunnin välein (hahmokohtainen
## vaihtelu), siirtymä 1,6 s pehmeästi.
static func _puoli(st: Dictionary, taka_oikea: bool, id: int) -> float:
	var t: float = st.t
	if st.pt < 0.0:
		st.p0 = 1.0 if taka_oikea else -1.0
		st.p1 = st.p0
		st.pt = t
		st.vaihto = t + float(st.p.s_vaihto) * (0.7 + 0.6 * float(id % 97) / 97.0)
	if t >= st.vaihto:
		st.p0 = st.p1
		st.p1 = -st.p1
		st.pt = t
		st.vaihto = t + float(st.p.s_vaihto) * (0.8 + 0.4 * float((id / 97 + int(t * 10.0)) % 89) / 89.0)
	var u := smoothstep(0.0, 1.0, clampf((t - float(st.pt)) / 1.6, 0.0, 1.0))
	st.puoli = lerpf(st.p0, st.p1, u)
	return st.puoli


static func _rot(sk: Skeleton3D, i: int, gbasis: Basis) -> void:
	var parent := sk.get_bone_parent(i)
	var pg := sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis()
	sk.set_bone_pose_rotation(i, (pg.orthonormalized().inverse() * gbasis.orthonormalized()).get_rotation_quaternion())


## Tyyli animaation päälle. delta = ruudun aika (0 = asento uudelleen ilman ajan kulkua, Character.refresh_pose).
static func kayta(ch: Node3D, delta: float) -> void:
	var st: Dictionary = ch.tyyli
	var p: Dictionary = st.p
	var sk: Skeleton3D = ch.skeleton
	var l: Dictionary = st.luut
	var cur: String = ch.current()
	var vapaa: bool = not ch.runko_ohjattu()
	var gait: Dictionary = KAVELY.get(cur, {})
	st.wk = _kohti(st.wk, 1.0 if vapaa and st.kavely and not gait.is_empty() else 0.0, delta)
	st.ws = _kohti(st.ws, 1.0 if vapaa and st.seisonta and cur in SEISONTA else 0.0, delta)
	if not gait.is_empty() and ch.anim.is_playing():
		var pituus: float = ch.anim.current_animation_length
		st.vaihe = fposmod(ch.anim.current_animation_position / pituus - float(gait.v0), 1.0)
		st.nopeus = ch.anim.speed_scale / pituus
		st.ohi = gait.ohi
	else:
		st.vaihe = fposmod(st.vaihe + delta * float(st.nopeus), 1.0)  # häivytyksen ajan vaihe jatkaa samaa tahtia
	st.t += delta
	st.kurotus = 0.0
	var wk: float = smoothstep(0.0, 1.0, st.wk) * float(st.paino)
	var ws: float = smoothstep(0.0, 1.0, st.ws) * float(st.paino)
	if loki and (wk > 0.0 or ws > 0.0) != bool(st.get("paalla", false)):
		st.paalla = wk > 0.0 or ws > 0.0
		print("TYYLI %s %s: %s (%s, t %.2f s)" % [ch.get_path(), st.nimi, "päälle" if st.paalla else "pois", cur, st.t])
	if wk <= 0.0 and ws <= 0.0:
		return

	var to_skel: Basis = (ch.model.transform * sk.transform).basis.inverse()
	var R := (to_skel * Vector3.RIGHT).normalized()
	var U := (to_skel * Vector3.UP).normalized()
	var F := (to_skel * Vector3.FORWARD).normalized()
	var hw: float = st.hw
	var g := {}
	var alku: Dictionary = st.alku
	for n: String in LUUT:
		var i: int = l[n]
		g[n] = sk.get_bone_global_pose(i)
		alku[i] = [sk.get_bone_pose_position(i), sk.get_bone_pose_rotation(i)]

	# Kävely: sig > 0 vasemman tukivaiheessa (huippu, kun oikea jalka ohittaa), sig < 0 oikean.
	var x := TAU * float(st.vaihe)
	var pito: float = minf(float(p.pito), 0.11)
	var sig := (sin(x) + pito * sin(3.0 * x)) / (1.0 - pito)
	var kal := deg_to_rad(float(p.kallistus))
	var dx := wk * -sig * float(p.keinu) * hw
	var list := wk * sig * kal
	var yaw := wk * -cos(x) * deg_to_rad(float(p.kierto))
	var dy := wk * -hw * sin(kal) * sig * sig  # kallistus tukijalan lonkan ympäri: tukijalan lonkka ei nouse
	# Seisonta: paino jalalla s (-1 vasen, +1 oikea).
	var fl: Vector3 = g.foot_l.origin
	var fr: Vector3 = g.foot_r.origin
	var s := 0.0
	if ws > 0.0:
		s = _puoli(st, fr.dot(F) < fl.dot(F), ch.get_instance_id())
		var skal := deg_to_rad(float(p.s_kallistus))
		dx += ws * s * float(p.s_keinu) * hw
		list += ws * -s * skal
		yaw += ws * -s * deg_to_rad(float(p.s_kierto))
		dy += ws * -hw * sin(skal) * s * s
	var ryhti := (wk + ws) * deg_to_rad(float(p.ryhti))
	var kumara := (wk + ws) * deg_to_rad(float(p.get("kumara", 0.0)))

	var gp: Transform3D = g.pelvis
	var Q := Basis(U, yaw) * Basis(F, list) * Basis(R, -ryhti)
	var origin := gp.origin + R * dx + U * dy
	# Jalkaterien kohteet (nilkka) ja polven suunta animaatiosta (ennen kuin luita muutetaan).
	var mid_lat := (fl.dot(R) + fr.dot(R)) * 0.5
	var mid_fa := (fl.dot(F) + fr.dot(F)) * 0.5
	var kohde := {}
	var polvi := {}
	var lasku := 0.0
	for lr: String in ["_l", "_r"]:
		var a0: Vector3 = g["thigh" + lr].origin
		var b0: Vector3 = g["calf" + lr].origin
		var f0: Vector3 = g["foot" + lr].origin
		var lat := f0.dot(R)
		var ohi: float = float(st.ohi) + (0.5 if lr == "_l" else 0.0)  # vasen heilahtaa oikean tukivaiheessa
		var dv := fposmod(float(st.vaihe) - ohi + 0.5, 1.0) - 0.5
		var auki := exp(-(dv / OHI_LEVEYS) * (dv / OHI_LEVEYS))
		var t := f0 + R * (wk * -lat * float(p.kapeus) * (1.0 - auki) + ws * (mid_lat - lat) * float(p.s_kapeus))
		t += F * ws * (mid_fa - f0.dot(F)) * float(p.s_porras)
		kohde[lr] = t
		# Polven suunta saranan akselista (ei luiden paikoista: suoralla jalalla polven sivupoikkeama linjasta on
		# millejä mihin tahansa suuntaan, ja IK taivuttaisi polven sivulle). Polvi osoittaa aina eteen.
		var bd := (to_skel * Nivelet.flex_axis(ch, "calf" + lr)).cross(f0 - a0)
		polvi[lr] = (bd if bd.dot(F) > 0.0 else -bd).normalized()
		# Yltääkö jalka? Jos ei, lantio laskee sen verran, että ylettää.
		var hip := origin + Q * (a0 - gp.origin)
		var maxlen := (a0.distance_to(b0) + b0.distance_to(f0)) * 0.998
		var v := (hip - t).dot(U)
		var h2 := (hip - t).length_squared() - v * v
		if h2 < maxlen * maxlen:
			lasku = maxf(lasku, v - sqrt(maxlen * maxlen - h2))
	if p.has("polvet"):
		lasku += (wk + ws) * float(p.polvet) * ((g.thigh_l.origin as Vector3).distance_to(g.calf_l.origin) + (g.calf_l.origin as Vector3).distance_to(g.foot_l.origin))
	origin -= U * lasku
	st.kurotus = lasku

	var ip: int = l.pelvis
	var par := sk.get_bone_parent(ip)
	var pg := sk.get_bone_global_pose(par) if par >= 0 else Transform3D()
	sk.set_bone_pose_position(ip, pg.affine_inverse() * origin)
	_rot(sk, ip, Q * gp.basis)
	# Selkä: rintakehä kiertyy ja kallistuu lantiota vastaan, ero jaetaan nikamille. Pää pitää animaation suunnan.
	var qQ := Q.get_rotation_quaternion()
	var qC := (Basis(U, -yaw * float(p.hartiat)) * Basis(F, -list * float(p.hartia_kallistus)) * Basis(R, ryhti - kumara)).get_rotation_quaternion()
	_rot(sk, l.spine_01, Basis(qQ.slerp(qC, SELKA[0])) * g.spine_01.basis)
	_rot(sk, l.spine_02, Basis(qQ.slerp(qC, SELKA[1])) * g.spine_02.basis)
	_rot(sk, l.spine_03, Basis(qC) * g.spine_03.basis)
	var qH := qC.slerp(Quaternion.IDENTITY, float(p.paa))
	_rot(sk, l.neck_01, Basis(qC.slerp(qH, 0.5)) * g.neck_01.basis)
	_rot(sk, l.Head, Basis(qH) * g.Head.basis)
	# Käsivarret roikkuvat olkapäistä animaation suunnassa (eivät käänny rintakehän kallistuksen mukana vartaloon) ja
	# säilyttävät animaation välin vartaloon: kun vyötärö tai lonkka siirtyy tyylin takia olkapään suhteen käden puolelle
	# matkan d, olkavarsi kääntyy ulos kulman atan(d / korkeusero) verran, jolloin käsivarsi on sillä korkeudella yhtä
	# kaukana vartalosta kuin animaatiossa. Laskettu luista, joten pätee jokaiselle vartalolle.
	# (+kulma F:n ympäri vie roikkuvan käden vasemmalle.)
	for lr: String in ["_l", "_r"]:
		var puoli := -1.0 if lr == "_l" else 1.0
		var ia: int = l["upperarm" + lr]
		var ga: Transform3D = sk.get_bone_global_pose(ia)
		var s0: Vector3 = g["upperarm" + lr].origin
		var ulos := 0.0
		for n: String in ["spine_01", "pelvis", "thigh" + lr]:
			var p0: Vector3 = g[n].origin
			var p1: Vector3 = sk.get_bone_global_pose(l[n]).origin
			var d := puoli * ((p1 - ga.origin).dot(R) - (p0 - s0).dot(R))
			ulos = maxf(ulos, atan2(d, maxf((ga.origin - p1).dot(U), hw)))
		ulos += (wk + ws) * deg_to_rad(float(p.kadet))
		var kasi := Basis(F, -puoli * ulos)
		if p.has("vaimea"):  # olkavarren kulma pystystä eteen pienenee (+kulma R:n ympäri vie roikkuvan käden eteen)
			var ov: Vector3 = sk.get_bone_global_rest(ia).affine_inverse() * sk.get_bone_global_rest(sk.find_bone("lowerarm" + lr)).origin
			ov = (g["upperarm" + lr] as Transform3D).basis * ov
			kasi = Basis(R, -wk * float(p.vaimea) * clampf(atan2(ov.dot(F), maxf(-ov.dot(U), 0.01)), -1.0, 1.0)) * kasi
		_rot(sk, ia, kasi * g["upperarm" + lr].basis)
	var sormet := (wk + ws) * float(p.sormet)
	if sormet > 0.0:
		for e: Array in st.sormiluut:
			# Alkuasento talteen kuten muilla luilla: klipissä ei välttämättä ole sormien raitaa, jolloin avaus kertautuisi.
			alku[e[0]] = [sk.get_bone_pose_position(e[0]), sk.get_bone_pose_rotation(e[0])]
			sk.set_bone_pose_rotation(e[0], sk.get_bone_pose_rotation(e[0]).slerp(e[1], sormet * float(e[2])))
	# Jalat: reisi ja sääri animaation suuntaan (lantion kierto ei kierrä polvea), IK kohteeseen, jalkaterä animaation asentoon.
	var raja: bool = not ch.vapaat_nivelet and not Nivelet.pois
	var n_raja := 0
	for lr: String in ["_l", "_r"]:
		var ia: int = l["thigh" + lr]
		var ib: int = l["calf" + lr]
		var ic: int = l["foot" + lr]
		_rot(sk, ia, g["thigh" + lr].basis)
		_rot(sk, ib, g["calf" + lr].basis)
		ch.ik_ratkaise(ia, ib, ic, kohde[lr], sk.get_bone_global_pose(ia).origin + polvi[lr])
		# Seisonnan vapaan jalan polvi sisään: koko jalka kiertyy lonkka–nilkka-akselin ympäri (nilkka pysyy paikallaan,
		# polven sarana kääntyy mukana). +kulma alaspäin osoittavan akselin ympäri vie polven oikealle.
		var kaanto := ws * maxf(0.0, s if lr == "_l" else -s) * deg_to_rad(float(p.s_polvi)) * (1.0 if lr == "_l" else -1.0)
		if kaanto != 0.0:
			var ga: Transform3D = sk.get_bone_global_pose(ia)
			_rot(sk, ia, Basis((sk.get_bone_global_pose(ic).origin - ga.origin).normalized(), kaanto) * ga.basis)
		_rot(sk, ic, g["foot" + lr].basis)
		if raja:
			n_raja += Nivelet.rajaa_ketju(ch, "thigh" + lr, "calf" + lr, "foot" + lr)
	if raja:
		# Luu, jonka jo animaatio vie rajan yli, jätetään animaation varaan: tyyli ei ole sen syy.
		var frs := Nivelet.frames(ch)
		for n: String in ["spine_01", "spine_02", "spine_03", "neck_01", "Head", "upperarm_l", "upperarm_r"]:
			var i: int = l[n]
			if frs.has(i) and not Nivelet.excess(frs[i], sk.get_bone_pose_rotation(i)).is_empty() and Nivelet.excess(frs[i], alku[i][1]).is_empty():
				n_raja += Nivelet.rajaa_kohti(ch, i, alku[i][1])
	st.rajattu = n_raja
