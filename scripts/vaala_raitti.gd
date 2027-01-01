extends RefCounted
## Vaalan kylänraitti (Vaalantie kunnantalon kohdalla) kuvien mukaan: Commons File:Vaala_municipality.JPG (SeppVei
## 29.6.2008, PD; kamera matkustajakodin vierestä länteen) ja Laskumiehen kuvat (Wikipedia 2022, hannuasikainen.fi).
## - Matkustajakoti, Vaalantie 16 (OSM way 508285462; puuttui 1:1-datasta): punainen kaksikerroksinen puutalo,
##   tumma harjakatto tien suuntaan, tienpuoleisella pitkällä sivulla kaksi kärrynpyörää, markiisit ja hyllylista
##   (käyttäjän talvikuvat), etelään siipi jonka länsisivulla viisi markiisi-ikkunaa, länsipäädyssä parveke (2022).
##   Laser 2022: harja 9–10 m. Purettiin 2024 uuden viraston tieltä. Siiven länsisivun ovesta on Gasthaus (käyttäjä:
##   90-luvun Gasthaus oli punaisen talon takasiivessä; käyttäjä antoi osoitteeksi Vaalantie 21, OSM:ssä talo on 16):
##   kyltti lipan yllä, hinnat ja ruokalista oven pielessä, main.gd ovi "gasthaus" (_gasthaus).
## - Pohjoispuolella lännestä itään: Osuuspankin talo (Vaalantie 19, 225699564; ruskea tasakattoinen pankkiosa,
##   katolla OSUUSPANKKI, markiisit, lipputangot, itäpäässä korkeampi beige tiiliosa OP-merkillä, Otto; Commons
##   Vaalantie_19_Vaala_0971-2.jpg 2019 näyttää saman talon apteekkina) ja punatiilinen liiketalo, jossa tumma
##   yläkerta, markiisit ja i-kyltti (225699582).
## Nämä OSM-talot jätetään yleiseltä rakentajalta pois (vaala.gd _build_buildings, IDS).

const Kyltit := preload("res://scripts/kyltit.gd")
const Ketjumerkit := preload("res://scripts/ketjumerkit.gd")
const B := preload("res://scripts/build.gd")
const KT := preload("res://scripts/vaala_kunnantalo.gd")

const OSUUSPANKKI_ID := 225699564  # Vaalantie 19: Osuuspankki ja itäpään beige tiiliosa (posti 2008, apteekki 2019)
const INFO_ID := 225699582         # punatiilinen liiketalo, tumma yläkerta (Lahjapuoti, Oulujärvi-info 2008)
const VAALANTIE3_ID := 225699579   # Vaalantie 3: tiilitorninen toimistotalo (Commons Vaalantie_3_Vaala_0975-1.jpg 2019)
const KRAUTA_ID := -101651         # K-Rauta Maastotietokannassa: yleinen varastohalli jäi _krauta-mallin sisään ja sen nosto-ovi peitti kyltin
const IDS := [OSUUSPANKKI_ID, INFO_ID, VAALANTIE3_ID, KRAUTA_ID]
const T := preload("res://scripts/vaala_talot.gd")
const Ikkunat := preload("res://scripts/ikkunat.gd")
const Atm := preload("res://scripts/atm.gd")

## Vaalantien keskiviiva (OSM 5108927) kunnantalon kohdalla: talojen julkisivut sitä kohti.
const ROAD := [Vector2(8110.0, -5909.0), Vector2(8140.0, -5932.0), Vector2(8192.0, -5968.0), Vector2(8262.0, -6018.0), Vector2(8308.0, -6052.0)]

const WOOD_RED := Color(0.56, 0.15, 0.12)
const ROOF_DARK := Color(0.2, 0.2, 0.22)
const FRAME := Color(0.95, 0.95, 0.93)


## Vaalantien katulyhdyt kylänraitilla: vuorotellen tien kummallakin puolella pyörätien ulkoreunalla. Paikat ovat
## arvio (kartta-aineistossa ei ole pylväitä). Yögolfin rata (yogolf_rata.gd) lukee samat paikat ja sytyttää lamput.
const LYHTY_VALI := 34.0
const LYHTY_ALKU := 22.0
const LYHTY_SIVU := 7.5  # pylväs tien keskeltä (pyörätien keskilinja kulkee noin 5,3 metrissä)
const LYHTY_KORKEUS := 6.6
const LYHTY_VARSI := 2.2


## [{"at": pylvään juuri maassa, "pää": lampun paikka, "tie": suunta tielle}]. Risteyksissä ja talojen kohdalla ei pylvästä.
static func lyhdyt(v: Node3D) -> Array:
	var ulos: Array = []
	var matka := LYHTY_ALKU
	var puoli := 1.0
	for i in ROAD.size() - 1:
		var a: Vector2 = ROAD[i]
		var b: Vector2 = ROAD[i + 1]
		var d := (b - a).normalized()
		while matka < a.distance_to(b):
			var oikea := Vector2(-d.y, d.x) * puoli
			for siirto: Vector2 in [Vector2.ZERO, Vector2(0, 1.0), Vector2(4, 0), Vector2(-4, 0), Vector2(8, 0), Vector2(-8, 0), Vector2(0, -2.1)]:  # tieliittymän kohdalla pylväs siirtyy sen viereen
				var q := a + d * (matka + siirto.x) + oikea * (LYHTY_SIVU + siirto.y)
				if v._in_building(q, 0.8) or v.wet(q.x, q.y, 1.0) or _liittyma(v, q):
					continue
				var at := Vector3(q.x, v.h(q.x, q.y), q.y)
				var tie := Vector3(-oikea.x, 0, -oikea.y)
				ulos.append({"at": at, "pää": at + Vector3(0, LYHTY_KORKEUS, 0) + tie * LYHTY_VARSI, "tie": tie})
				break
			puoli = -puoli
			matka += LYHTY_VALI
		matka -= a.distance_to(b)
	return ulos


static func _liittyma(v: Node3D, q: Vector2) -> bool:
	for r in v.data.side_roads:
		if r.kind == "rail" or r.name == "Vaalantie":
			continue
		var raja: float = 4.6 if v._ajotie(r) else 1.3  # ajotie tai jalkakäytävä
		for k in r.pts.size() - 1:
			if Geometry2D.get_closest_point_to_segment(q, Vector2(r.pts[k][0], r.pts[k][1]), Vector2(r.pts[k + 1][0], r.pts[k + 1][1])).distance_to(q) < raja:
				return true
	return false


## Pylväät kartalle (vaala.gd _build_lamps: talot ja tiet on silloin jo rakennettu). Paikat talteen yögolfia varten.
static func rakenna_lyhdyt(v: Node3D) -> void:
	var metalli := Color(0.5, 0.52, 0.55)
	var paikat := lyhdyt(v)
	v.set_meta("raitin_lyhdyt", paikat)
	for l: Dictionary in paikat:
		var at: Vector3 = l.at
		B.mesh(v, B.cyl(0.13, 0.13, 0.5, 10), at + Vector3(0, 0.2, 0), Color(0.42, 0.43, 0.45))
		B.mesh(v, B.cyl(0.055, 0.09, LYHTY_KORKEUS, 10), at + Vector3(0, LYHTY_KORKEUS / 2.0, 0), metalli)
		B.tube(v, at + Vector3(0, LYHTY_KORKEUS - 0.03, 0), (l["pää"] as Vector3) + Vector3(0, 0.03, 0), 0.04, metalli)
		var yaw := rad_to_deg(B.yaw_to(l.tie))
		B.mesh(v, B.boxm(Vector3(0.26, 0.1, 0.62)), (l["pää"] as Vector3) + Vector3(0, 0.03, 0), Color(0.62, 0.64, 0.66), Vector3(0, yaw, 0))
		B.mesh(v, B.boxm(Vector3(0.2, 0.04, 0.5)), (l["pää"] as Vector3) + Vector3(0, -0.03, 0), Color(0.88, 0.87, 0.8), Vector3(0, yaw, 0))


static func build(v: Node3D) -> Array:
	var polys: Array = []
	polys.append(_matkustajakoti(v))
	polys.append_array(_vaalantie3(v))
	polys.append_array(_krauta(v))
	for bd in v.data.buildings:
		if not int(bd.id) in IDS:
			continue
		var pts := PackedVector2Array()
		for q in bd.pts:
			pts.append(Vector2(q[0], q[1]))
		polys.append(pts)
		var fr := _frame(v, pts)
		match int(bd.id):
			OSUUSPANKKI_ID:
				_osuuspankki(v, fr)
			INFO_ID:
				_info(v, fr)
	return polys


## Suorakaiteen kehys: root (StaticBody3D) keskellä maanpinnan mediaanin tasossa, x pitkä sivu, -z = julkisivu tielle.
static func _frame(v: Node3D, pts: PackedVector2Array) -> Dictionary:
	var ob: Dictionary = v.call("_obb", pts)
	var c: Vector2 = ob.center
	var ax: Vector2 = ob.ax
	var ay: Vector2 = ob.ay
	var size: Vector2 = ob.size
	var near := _road_near(c)
	var n := ay if ay.dot(near - c) > 0.0 else -ay  # julkisivun normaali tielle
	var zw := -n
	var xw := Vector2(zw.y, -zw.x)  # Y × Z
	# Lattian taso: maanpinnan ylin kohta pohjan reunalla (90. persentiili 1 m välein, ettei yksi piste ratkaise), ei
	# alin kulma. Osuuspankin maa nousee laserin (2022) mukaan lännestä itään 131,2 → 133,1 m: alimman kulman mukaan koko
	# talo upposi, mediaanilla itäpää jäi 0,4 m maan sisään. Kuvissa pankkiosan ovilla on portaat, eli lattia on maata
	# ylempänä siellä, missä maa on matalampi. Alemmalle puolelle jää näkyviin sokkeli (alla).
	var hs: Array = []
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var n_s := maxi(1, int(a.distance_to(b)))
		for k in n_s:
			var q := a.lerp(b, float(k) / n_s)
			hs.append(v.h(q.x, q.y))
	hs.sort()
	var base: float = hs[mini(hs.size() - 1, int(hs.size() * 0.9))]
	if B.diag():  # vain testiajoissa
		print("RAITTI pohja: lattia %.2f, alin %.2f, ylin %.2f" % [base, hs[0], hs[hs.size() - 1]])
	var root := StaticBody3D.new()
	root.transform = Transform3D(Basis(Vector3(xw.x, 0, xw.y), Vector3.UP, Vector3(zw.x, 0, zw.y)), Vector3(c.x, base - 0.05, c.y))
	v.add_child(root)
	var L := size.x if absf(ax.dot(xw)) > 0.7 else size.y
	var D := size.y if absf(ax.dot(xw)) > 0.7 else size.x
	B.mesh(root, B.boxm(Vector3(L - 0.05, 2.6, D - 0.05)), Vector3(0, -1.25, 0), Color(0.5, 0.49, 0.46))  # betonisokkeli
	return {"root": root, "L": L, "D": D}


static func _road_near(p: Vector2) -> Vector2:
	var best := Vector2.INF
	for i in ROAD.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, ROAD[i], ROAD[i + 1])
		if q.distance_to(p) < best.distance_to(p):
			best = q
	return best


static func _commit(root: Node3D, walls: SurfaceTool, roofs: SurfaceTool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = walls.commit()
	mi.material_override = B.shader_mat("res://shaders/facade.gdshader")
	root.add_child(mi)
	var mr := MeshInstance3D.new()
	mr.mesh = roofs.commit()
	mr.material_override = B.shader_mat("res://shaders/roof.gdshader")
	root.add_child(mr)


static func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## Markiisi: kalteva kangas ja etuhelma, raidat vuorovärein (col2 = Color.TRANSPARENT: yksivärinen).
static func _awning(root: Node3D, x: float, y: float, z: float, w: float, col: Color, col2 := Color.TRANSPARENT) -> void:
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	root.add_child(n)
	var stripes := 1 if col2 == Color.TRANSPARENT else int(w / 0.3)
	for k in stripes:
		var cc := col if k % 2 == 0 else col2
		var sw := w / stripes
		var sx := -w / 2.0 + sw * (k + 0.5)
		var top := B.mesh(n, B.boxm(Vector3(sw, 0.03, 1.0)), Vector3(sx, -0.25, -0.45), cc)
		top.rotation.x = deg_to_rad(-28.0)
		B.mesh(n, B.boxm(Vector3(sw, 0.22, 0.03)), Vector3(sx, -0.6, -0.9), cc)


static func _shop_window(root: Node3D, x: float, z: float, w: float, hh: float, y := 1.4) -> void:
	Ikkunat.laita(root, Vector3(x, y, z), Vector3(0, 0, -1), w, hh, FRAME, maxi(1, roundi(w / 1.6)), 1, 0.0, true)


# --- Matkustajakoti ------------------------------------------------------------------------------------------------

## Kehys: X = itään (Vaalantien suuntaan), Z = etelään tieltä pois; origo siiven luoteiskulmassa (kunnantalon kehyksessä
## 74,6 / −15,1; OSM-pohja käännetty: a = 0,992 AX + 0,127 AZ). Talvikuvat (käyttäjä) ja Commons 2008: tien puolella pitkä
## sivu, harja tien suuntaan ja päädyt sivuilla.
## Pohjoisosa X −6,2–11,3, Z −0,3–7,3: julkisivu tielle; länsipäädyssä parveke (Wikipedia 2022), itäpäädyssä markiisi.
## Siipi X 0–11,3, Z 7,3–22,2 etelään: harja Z-suunnassa, länsisivulla viisi markiisi-ikkunaa (2022), pääty etelään.
## Matkustajakodin kehys: [origo, paikallinen x maailmassa, paikallinen z maailmassa] (Vaalan xz).
static func _mk_frame() -> Array:
	var ka := Vector2(0.992, 0.127)
	var kb := Vector2(-0.127, 0.992)
	return [KT.to_world(74.6, -15.1), KT.AX * ka.x + KT.AZ * ka.y, KT.AX * kb.x + KT.AZ * kb.y]


## Gasthausin ovi siiven länsisivulla (paikallinen x 0, z 14,8): Vaalan xz (paperikartta, testit).
const GASTHAUS_OVI := Vector2(0.0, 14.8)


static func gasthaus_xz() -> Vector2:
	var f := _mk_frame()
	return (f[0] as Vector2) + (f[1] as Vector2) * GASTHAUS_OVI.x + (f[2] as Vector2) * GASTHAUS_OVI.y


static func _matkustajakoti(v: Node3D) -> PackedVector2Array:
	var f := _mk_frame()
	var o: Vector2 = f[0]
	var a_w: Vector2 = f[1]
	var b_w: Vector2 = f[2]
	var at := func(x: float, z: float) -> Vector2:
		return o + a_w * x + b_w * z
	var corners := [Vector2(-6.2, -0.3), Vector2(11.3, -0.3), Vector2(11.3, 22.2), Vector2(0.0, 22.2), Vector2(0.0, 7.3), Vector2(-6.2, 7.3)]
	var poly := PackedVector2Array()
	var base := INF
	for c: Vector2 in corners:
		var w: Vector2 = at.call(c.x, c.y)
		poly.append(w)
		base = minf(base, v.h(w.x, w.y))
	var root := StaticBody3D.new()
	root.name = "Matkustajakoti"
	root.transform = Transform3D(Basis(Vector3(a_w.x, 0, a_w.y), Vector3.UP, Vector3(b_w.x, 0, b_w.y)), Vector3(o.x, base - 0.1, o.y))
	v.add_child(root)
	var walls := _st()
	var roofs := _st()
	KT._wall_box(walls, -6.2, 11.3, -0.3, 7.3, 0.0, 6.3, WOOD_RED, 1.0)
	KT._gable_roof_x(roofs, walls, -6.2, 11.3, -0.3, 7.3, 6.3, 9.0, 0.5, WOOD_RED, ROOF_DARK, 1.0, 1.0)
	KT._wall_box(walls, 0.0, 11.3, 7.3, 22.2, 0.0, 6.3, WOOD_RED, 1.0)
	KT._gable_roof_z(roofs, walls, 0.0, 11.3, 7.3, 22.2, 6.3, 9.6, 0.5, WOOD_RED, false, ROOF_DARK, 1.0, 1.0)
	_commit(root, walls, roofs)
	B.mesh(root, B.boxm(Vector3(17.7, 0.5, 7.8)), Vector3(2.55, 0.25, 3.5), Color(0.4, 0.38, 0.36))
	B.mesh(root, B.boxm(Vector3(11.5, 0.5, 15.1)), Vector3(5.65, 0.25, 14.75), Color(0.4, 0.38, 0.36))
	for part: Array in [[Vector3(17.5, 6.3, 7.6), Vector3(2.55, 3.15, 3.5)], [Vector3(11.3, 6.3, 14.9), Vector3(5.65, 3.15, 14.75)]]:
		root.add_child(B.box_shape(part[0], part[1]))
	B.mesh(root, B.boxm(Vector3(0.6, 1.2, 0.6)), Vector3(5.0, 9.3, 3.5), Color(0.5, 0.22, 0.17))  # piippu
	# Valkoiset nurkkalaudat ja syöksytorvet.
	for c: Vector2 in [Vector2(11.3, -0.3), Vector2(-6.2, -0.3), Vector2(11.3, 22.2), Vector2(0.0, 22.2), Vector2(-6.2, 7.3)]:
		B.mesh(root, B.boxm(Vector3(0.2, 6.3, 0.2)), Vector3(c.x, 3.15, c.y), FRAME)
	# Tienpuoleinen julkisivu (Z = -0,3, katsoo -z:aan), idästä länteen kuten kelkkakuvassa.
	var fz := -0.3
	_door(root, 9.3, fz)
	_door(root, 2.0, fz)
	for wx in [10.6, 7.0, 4.6]:
		KT._win(root, wx, 1.9, fz, 1.4, 1.3, "z-", true, true)
	_shop_window(root, -0.8, fz, 2.4, 1.7)
	KT._win(root, -4.2, 1.9, fz, 1.4, 1.3, "z-", true, true)
	for wx in [6.9, 4.3]:
		KT._win(root, wx, 4.6, fz, 1.5, 1.2, "z-", true, true)
		for k in 2:  # ruutujako
			B.mesh(root, B.boxm(Vector3(1.4, 0.04, 0.04)), Vector3(wx, 4.4 + k * 0.4, fz - 0.12), FRAME)
	for wx in [10.4, -0.8, -4.2]:
		KT._win(root, wx, 4.6, fz, 1.2, 1.1, "z-", true, true)
		_awning(root, wx, 5.5, fz - 0.05, 1.6, Color(0.55, 0.5, 0.42))
	for wx in [8.6, 2.0]:
		_wheel(root, Vector3(wx, 4.6, fz - 0.15))
	B.mesh(root, B.boxm(Vector3(8.2, 0.12, 0.35)), Vector3(5.6, 3.35, fz - 0.2), WOOD_RED.darkened(0.1))  # hyllylista
	B.mesh(root, B.boxm(Vector3(8.2, 0.05, 0.05)), Vector3(5.6, 3.42, fz - 0.37), FRAME)
	# Itäpääty (X = 11,3): kaksi kerrosta ikkunoita, ullakon ikkuna markiisilla (kelkkakuva).
	for zz in [2.0, 5.3]:
		KT._win(root, zz, 1.9, 11.3, 1.0, 1.3, "x+", true, true)
		KT._win(root, zz, 4.6, 11.3, 1.0, 1.3, "x+", true, true)
	KT._win(root, 3.5, 7.4, 11.3, 0.7, 0.8, "x+", true, true)
	var ea := Node3D.new()
	ea.position = Vector3(11.35, 0, 3.5)
	ea.rotation.y = -PI / 2.0  # markiisin -z (ulos) itään (+X)
	root.add_child(ea)
	_awning(ea, 0.0, 8.15, 0.0, 1.0, Color(0.55, 0.5, 0.42))
	# Länsipääty (X = -6,2) parvekkeineen (valkoinen kaide) ja alakerran ikkunat.
	KT._win(root, 1.5, 1.9, -6.2, 1.2, 1.3, "x-", true, true)
	KT._win(root, 5.5, 1.9, -6.2, 1.2, 1.3, "x-", true, true)
	B.mesh(root, B.boxm(Vector3(0.08, 2.1, 1.0)), Vector3(-6.25, 4.3, 3.5), FRAME)
	B.mesh(root, B.boxm(Vector3(0.1, 1.9, 0.8)), Vector3(-6.3, 4.3, 3.5), Color(0.4, 0.3, 0.22))
	B.mesh(root, B.boxm(Vector3(1.3, 0.15, 3.4)), Vector3(-6.85, 3.25, 3.5), Color(0.5, 0.45, 0.4))
	for k in 12:
		B.mesh(root, B.boxm(Vector3(0.04, 0.9, 0.04)), Vector3(-7.45, 3.8, 1.9 + k * 0.29), FRAME)
	B.mesh(root, B.boxm(Vector3(0.06, 0.06, 3.4)), Vector3(-7.45, 4.25, 3.5), FRAME)
	for sd in [-1.0, 1.0]:
		B.mesh(root, B.boxm(Vector3(1.2, 0.06, 0.06)), Vector3(-6.85, 4.25, 3.5 + sd * 1.7), FRAME)
	KT._win(root, 3.5, 7.2, -6.2, 0.7, 0.7, "x-", false, true)
	# Siiven länsisivu (X = 0, Z 7,3–22,2): yläkerran viisi ikkunaa raidallisin markiisein, alakerrassa ovi ja ikkunat.
	for k in 5:
		var zz := 9.0 + k * 2.9
		KT._win(root, zz, 4.5, 0.0, 1.1, 1.3, "x-", true, true)
		var aw := Node3D.new()
		aw.position = Vector3(-0.05, 0, zz)
		aw.rotation.y = PI / 2.0  # markiisin -z (ulos) länteen (-X)
		root.add_child(aw)
		_awning(aw, 0.0, 5.55, 0.0, 1.4, Color(0.92, 0.88, 0.78), Color(0.75, 0.62, 0.45))
	for zz in [9.5, 12.0, 17.5, 20.0]:
		KT._win(root, zz, 1.9, 0.0, 1.2, 1.3, "x-", true, true)
	B.mesh(root, B.boxm(Vector3(0.08, 2.2, 1.1)), Vector3(-0.05, 1.6, 14.8), FRAME)
	B.mesh(root, B.boxm(Vector3(0.08, 2.0, 0.9)), Vector3(-0.08, 1.55, 14.8), Color(0.45, 0.35, 0.25))
	B.kamerakatto_verkosta(B.mesh(root, B.boxm(Vector3(2.0, 0.08, 1.6)), Vector3(-0.8, 2.9, 14.8), ROOF_DARK))  # oven lippa
	_gasthaus(v, root, at, a_w)
	# Siiven itäsivu ja eteläpääty.
	for k in 4:
		KT._win(root, 9.0 + k * 3.4, 1.9, 11.3, 1.2, 1.3, "x+", true, true)
		KT._win(root, 9.0 + k * 3.4, 4.6, 11.3, 1.2, 1.3, "x+", true, true)
	for wx in [3.0, 8.3]:
		KT._win(root, wx, 1.9, 22.2, 1.2, 1.3, "z+", true, true)
		KT._win(root, wx, 4.6, 22.2, 1.2, 1.3, "z+", true, true)
	var clear := PackedVector2Array()
	for c: Vector2 in [Vector2(-9.0, -4.0), Vector2(14.0, -4.0), Vector2(14.0, 25.0), Vector2(-9.0, 25.0)]:
		clear.append(at.call(c.x, c.y))
	v.call("clear_trees_poly", clear)
	return poly


## Gasthaus siiven länsiovella (X = 0, katsoo -X:ään): kyltti lipan yllä, "HUONEET 10 mk" ja ruokalista oven pielessä
## (hinnat main.gd GASTHAUS_MENU), lamppu, porras ja ovi "gasthaus" Vaalan ovilistaan (herätys oven edessä pihalla).
static func _gasthaus(v: Node3D, root: Node3D, at: Callable, a_w: Vector2) -> void:
	var z: float = GASTHAUS_OVI.y
	var face := -PI / 2.0  # kyltin +Z -> -X
	var plate := B.sign_plate(root, "GASTHAUS", Color(0.16, 0.24, 0.16), Color(0.98, 0.9, 0.62), 0.6, 90,
		Color(0.6, 0.5, 0.2), "cooper", {"laji": Kyltit.PUU})
	plate.position = Vector3(-0.052, 3.45, z)
	plate.rotation.y = face
	var price := B.sign_plate(root, "HUONEET 10 mk", Color(0.95, 0.93, 0.86), Color(0.16, 0.24, 0.16), 0.22, 36,
		Color(0.16, 0.24, 0.16), "Georgia")
	# Oven karmi on 1,1 m leveä (z 14,25–15,35): kyltit sen eteläpuolelle (+z), levyn sisäreuna 0,12 m karmista.
	# Karmin ja ikkunan väli on 1,6 m: kyltit kapeammiksi, etteivät ne peitä ikkunaa.
	var pw := 1.4
	Kyltit.skaalaa(price, pw / float(price.get_meta("width")))
	price.position = Vector3(-0.1, 2.1, z + 0.67 + pw / 2.0)
	price.rotation.y = face
	var menu := B.sign_plate(root, "RUOKALISTA\nKalakeitto 9,50\nKukkoleipä 7,00\nTalkkuna 4,00\nRieska 3,50",
		Color(0.95, 0.93, 0.86), Color(0.16, 0.24, 0.16), 0.2, 30, Color(0.16, 0.24, 0.16), "Georgia", {"otsikko": true, "laji": Kyltit.EMALI})
	Kyltit.skaalaa(menu, pw / float(menu.get_meta("width")))
	menu.position = Vector3(-0.1, 1.35, z + 0.67 + pw / 2.0)
	menu.rotation.y = face
	var lamp := B.mesh(root, B.sphere(0.12, 8), Vector3(-0.35, 2.6, z - 0.75), Color.WHITE)
	lamp.material_override = B.unshaded(Color(1.0, 0.85, 0.55))
	B.mesh(root, B.boxm(Vector3(0.7, 0.18, 1.5)), Vector3(-0.4, 0.4, z), Color(0.55, 0.54, 0.52))  # porras
	var dq: Vector2 = at.call(-0.05, z)
	var out := Vector3(-a_w.x, 0, -a_w.y)
	var front := Vector3(dq.x, v.h(dq.x, dq.y), dq.y) + out * 2.2
	v.doors.append({"id": "gasthaus", "pos": front, "out": out, "hint": "Gasthausiin (huone yöksi 10 mk)"})


## Puuovi valkoisin karmein ja porras (tienpuoleinen julkisivu z = fz).
static func _door(root: Node3D, x: float, fz: float) -> void:
	B.mesh(root, B.boxm(Vector3(1.15, 2.25, 0.08)), Vector3(x, 1.6, fz - 0.04), FRAME)
	B.mesh(root, B.boxm(Vector3(0.9, 2.05, 0.08)), Vector3(x, 1.55, fz - 0.08), Color(0.18, 0.16, 0.14))
	B.mesh(root, B.boxm(Vector3(0.5, 0.7, 0.04)), Vector3(x, 2.0, fz - 0.13), Color(0.3, 0.36, 0.4))
	B.mesh(root, B.boxm(Vector3(1.4, 0.18, 0.6)), Vector3(x, 0.4, fz - 0.35), Color(0.55, 0.54, 0.52))


## Vanha kärrynpyörä seinällä (kehä, puolat, napa).
static func _wheel(root: Node3D, pos: Vector3) -> void:
	var wheel := Node3D.new()
	wheel.position = pos
	root.add_child(wheel)
	for k in 16:
		var a := TAU * k / 16.0
		B.mesh(wheel, B.boxm(Vector3(0.24, 0.09, 0.08)), Vector3(cos(a) * 0.6, sin(a) * 0.6, 0), Color(0.48, 0.36, 0.24), Vector3(0, 0, rad_to_deg(a) + 90.0))
	for k in 6:
		B.mesh(wheel, B.boxm(Vector3(1.15, 0.05, 0.05)), Vector3.ZERO, Color(0.48, 0.36, 0.24), Vector3(0, 0, k * 30.0))
	B.mesh(wheel, B.cyl(0.09, 0.09, 0.12, 10), Vector3.ZERO, Color(0.25, 0.2, 0.15), Vector3(90, 0, 0))


# --- Pohjoispuolen liiketalot ---------------------------------------------------------------------------------------

## Tasakattoinen laatikko räystäslistoineen kehykseen fr ({root, L, D}), julkisivu z = -D/2.
static func _box_house(fr: Dictionary, h: float, col: Color, kind: float) -> void:
	var root: Node3D = fr.root
	var L: float = fr.L
	var D: float = fr.D
	var walls := _st()
	var roofs := _st()
	KT._wall_box(walls, -L / 2.0, L / 2.0, -D / 2.0, D / 2.0, 0.0, h, col, kind)
	KT._quad(roofs, Vector3(-L / 2.0, h, -D / 2.0), Vector3(-L / 2.0, h, D / 2.0), Vector3(L / 2.0, h, D / 2.0), Vector3(L / 2.0, h, -D / 2.0), Vector3.UP, Color(0.25, 0.25, 0.26), 0.0)
	_commit(root, walls, roofs)
	B.mesh(root, B.boxm(Vector3(L + 0.3, 0.35, D + 0.3)), Vector3(0, h + 0.1, 0), col.darkened(0.25))  # räystäslista
	root.add_child(B.box_shape(Vector3(L, h, D), Vector3(0, h / 2.0, 0)))


## Osuuspankin talo (Vaalantie 19; käyttäjä: Osuuspankki oli siinä, missä apteekki on Commonsin kuvassa 2019). Käyttäjän
## katukuvien (Street View n. 2009) mukaan, kehyksen +x on länteen (itäpää -x):
## - itäpäässä 9 m korkeampi beige tiiliosa ilman ovia: oranssi OP-merkki, pieni keltainen Otto-kyltti, yksi ikkuna
##   alhaalla lännen puolella, ylhäällä ilmanvaihtosäleikkö;
## - keskellä matalampi sisäänkäyntiosa: ylhäällä ruskea vaakapaneeli ja pieni ikkunarivi, alla syvennys, jossa lasiovet,
##   seinässä keltainen Otto-automaatti harmaine lippoineen (pelissä toimiva, main.gd _atm_use), tumma tasakatos ja sen
##   reunassa digitaalinen kello, ikkunan yllä sininen markiisi;
## - länsiosa: kaksikerroksinen tummanruskea vaakapaneeli, idän puolella kerroksen korkuinen beige tiilipilari ja
##   lännessä kapea tiilireuna, yläkerrassa valkoinen ikkunanauha, alakerrassa näyteikkunat kolmen sinisen markiisin alla,
##   katolla sininen OSUUSPANKKI-kirjainkyltti ja antennimasto, edessä kolme valkoista lipputankoa.
static func _osuuspankki(v: Node3D, fr: Dictionary) -> void:
	var root: Node3D = fr.root
	var L: float = fr.L
	var D: float = fr.D
	var z := -D / 2.0
	var bx := -L / 2.0 + 9.0  # beigen osan länsiraja
	var mx := bx + 7.0         # keskiosan länsiraja
	var walls := _st()
	var roofs := _st()
	var brown := Color(0.3, 0.22, 0.17)
	var beige := Color(0.84, 0.74, 0.56)
	var dark := Color(0.22, 0.18, 0.16)
	var blue := Color(0.1, 0.3, 0.72)
	var hb := 6.6  # pankkiosa
	var hm := 5.4  # sisäänkäyntiosa
	var he := 7.4  # tiiliosa
	var rec := 1.6  # sisäänkäynnin syvennys
	KT._wall_box(walls, mx, L / 2.0, -D / 2.0, D / 2.0, 0.0, hb, brown, 1.0)
	KT._wall_box(walls, bx, mx, -D / 2.0 + rec, D / 2.0, 0.0, 3.0, dark, 0.25)  # syvennyksen takaseinä
	KT._wall_box(walls, bx, mx, -D / 2.0, D / 2.0, 3.0, hm, brown, 1.0)
	KT._wall_box(walls, -L / 2.0, bx, -D / 2.0, D / 2.0, 0.0, he, beige, 0.5)
	for seg: Array in [[mx, L / 2.0, hb], [bx, mx, hm], [-L / 2.0, bx, he]]:
		KT._quad(roofs, Vector3(seg[0], seg[2], -D / 2.0), Vector3(seg[0], seg[2], D / 2.0), Vector3(seg[1], seg[2], D / 2.0), Vector3(seg[1], seg[2], -D / 2.0), Vector3.UP, Color(0.25, 0.25, 0.26), 0.0)
	_commit(root, walls, roofs)
	# Tummat räystäsnauhat (uritettu pelti) ja tiiliosan reunapelti.
	B.mesh(root, B.boxm(Vector3(L / 2.0 - mx + 0.1, 0.45, D + 0.1)), Vector3((mx + L / 2.0) / 2.0, hb - 0.2, 0), dark)
	B.mesh(root, B.boxm(Vector3(mx - bx, 0.4, D + 0.1)), Vector3((bx + mx) / 2.0, hm - 0.18, 0), dark)
	B.mesh(root, B.boxm(Vector3(9.1, 0.18, D + 0.1)), Vector3(-L / 2.0 + 4.5, he + 0.05, 0), Color(0.4, 0.38, 0.35))
	root.add_child(B.box_shape(Vector3(L / 2.0 - mx, hb, D), Vector3((mx + L / 2.0) / 2.0, hb / 2.0, 0)))
	root.add_child(B.box_shape(Vector3(9.0, he, D), Vector3(-L / 2.0 + 4.5, he / 2.0, 0)))
	root.add_child(B.box_shape(Vector3(mx - bx, hm, D - rec), Vector3((bx + mx) / 2.0, hm / 2.0, rec / 2.0)))
	# Pankkiosa: beige tiilipilari idässä ja kapea reuna lännessä, yläkerran ikkunanauha, alakerran ikkunat markiiseineen.
	for col: Array in [[mx + 1.0, 2.0], [L / 2.0 - 0.3, 0.6]]:
		var pc := B.mesh(root, B.boxm(Vector3(col[1], hb - 0.45, 0.12)), Vector3(col[0], (hb - 0.45) / 2.0, z - 0.06), beige)
		pc.material_override = B.shader_mat("res://shaders/bricks.gdshader", {"brick": beige, "mortar": beige.lightened(0.25)})
	var w0 := mx + 2.3
	var w1 := L / 2.0 - 0.8
	var nu := int((w1 - w0) / 1.5)
	for k in nu:
		KT._win(root, w0 + 0.75 + k * (w1 - w0) / nu, 4.65, z, 1.25, 1.1, "z-", false, true)
	B.mesh(root, B.boxm(Vector3(w1 - w0, 0.12, 0.2)), Vector3((w0 + w1) / 2.0, 4.0, z - 0.1), Color(0.85, 0.85, 0.82))  # ikkunalauta
	var nl := 3
	for k in nl:
		var x := w0 + (w1 - w0) * (k + 0.5) / nl
		var ww := (w1 - w0) / nl - 0.4
		_shop_window(root, x, z, ww, 2.0)
		_awning(root, x, 2.75, z - 0.05, ww + 0.2, blue)
	# Länsipääty (käyttäjän kuva lännestä): beige tiili, kaksi khakinruskeaa uritettua vyötä (kerrosväli ja räystäs),
	# kaksi ikkunaa kummassakin kerroksessa takaosan puolella. Maa laskee päädyssä (laser: notko 131,2 m, lattia n.
	# 132,6 m), joten kellarin tiiliseinä näkyy: rivi matalia ikkunoita ja valkoinen ovi takanurkassa, edessä betoninen
	# tukimuuri. Julkisivun sisäänkäynneillä betoniportaat.
	var khaki := Color(0.5, 0.45, 0.32)
	v.set_meta("pankki", [root.transform, L, D])  # testikuva länsipäädystä (main.gd vaalan_kunnantalo)
	var ew := B.mesh(root, B.boxm(Vector3(0.12, hb + 2.6, D + 0.12)), Vector3(L / 2.0 + 0.06, (hb - 2.6) / 2.0, 0), beige)
	ew.material_override = B.shader_mat("res://shaders/bricks.gdshader", {"brick": beige, "mortar": beige.lightened(0.25)})
	for band: Array in [[2.0, 3.3], [5.0, hb]]:
		B.mesh(root, B.boxm(Vector3(0.16, band[1] - band[0], D + 0.16)), Vector3(L / 2.0 + 0.08, (band[0] + band[1]) / 2.0, 0), khaki)
		for k in int((band[1] - band[0]) / 0.25):
			B.mesh(root, B.boxm(Vector3(0.18, 0.03, D + 0.17)), Vector3(L / 2.0 + 0.08, band[0] + 0.12 + k * 0.25, 0), khaki.darkened(0.25))
	for wz in [D / 2.0 - 2.2, D / 2.0 - 3.9]:
		KT._win(root, wz, 1.4, L / 2.0 + 0.12, 1.2, 1.0, "x+", true, true)
		KT._win(root, wz, 4.15, L / 2.0 + 0.12, 1.2, 1.0, "x+", true, true)
	var nb := int((D - 2.6) / 1.0)
	for k in nb:
		KT._win(root, -D / 2.0 + 1.0 + k * 1.0, -0.9, L / 2.0 + 0.12, 0.6, 0.55, "x+", false, true)
	B.mesh(root, B.boxm(Vector3(0.08, 2.0, 0.9)), Vector3(L / 2.0 + 0.14, -0.95, D / 2.0 - 0.8), Color(0.95, 0.95, 0.93))  # kellarin ovi
	B.mesh(root, B.boxm(Vector3(0.1, 0.5, 0.4)), Vector3(L / 2.0 + 0.16, -0.5, D / 2.0 - 0.8), Color(0.75, 0.8, 0.85))
	B.mesh(root, B.boxm(Vector3(0.3, 2.0, 4.0)), Vector3(L / 2.0 + 0.5, -0.9, z - 2.0), Color(0.62, 0.61, 0.58))  # tukimuuri
	for dxr in [0.35, 0.76]:
		var sx2: float = L / 2.0 - dxr * (L / 2.0 - mx)  # kaksi askelmaa maasta lattiaan: alempi edessä, ylempi seinällä
		B.mesh(root, B.boxm(Vector3(2.0, 1.0, 1.0)), Vector3(sx2, -0.68, z - 0.5), Color(0.62, 0.61, 0.58))
		B.mesh(root, B.boxm(Vector3(1.7, 1.0, 0.55)), Vector3(sx2, -0.5, z - 0.275), Color(0.62, 0.61, 0.58))
	# Katolla OSUUSPANKKI-kirjaimet telineessä ja antennimasto.
	var sign := Kyltit.valolaatikko(root, "OSUUSPANKKI", Color(0.95, 0.96, 0.98), blue, {"font": 130, "kork": 1.1, "kaksi": true, "syv": 0.22})
	sign.position = Vector3(mx + 6.0, hb + 0.85, z + 0.6)
	sign.rotation.y = PI
	for sx in [-1.6, 1.6]:
		B.mesh(root, B.boxm(Vector3(0.06, 0.4, 0.06)), Vector3(mx + 6.0 + sx, hb + 0.15, z + 0.65), dark)
	B.mesh(root, B.cyl(0.04, 0.05, 6.0, 6), Vector3(mx + 4.2, hb + 3.0, 1.0), Color(0.7, 0.7, 0.7))
	for k in 3:
		B.mesh(root, B.boxm(Vector3(1.5 - k * 0.3, 0.03, 0.03)), Vector3(mx + 4.2, hb + 3.6 + k * 1.0, 1.0), Color(0.7, 0.7, 0.7))
	for k in 3:
		B.mesh(root, B.cyl(0.05, 0.07, 10.0, 8), Vector3(mx + 4.0 + k * 3.0, 5.0, z - 3.5), Color(0.93, 0.93, 0.93))
	# Sisäänkäyntiosa: ikkunarivi ylhäällä, syvennyksessä lasiovet ja ikkuna, tumma katos kelloineen, markiisi.
	for k in 6:
		KT._win(root, bx + 0.8 + k * 1.1, 3.8, z, 0.8, 0.5, "z-", false)
	var zr := z + rec
	var dx := bx + 3.1
	B.mesh(root, B.boxm(Vector3(1.9, 2.4, 0.08)), Vector3(dx, 1.2, zr - 0.05), Ikkunat.julkilasi(1.9))
	B.mesh(root, B.boxm(Vector3(2.1, 2.55, 0.06)), Vector3(dx, 1.27, zr - 0.02), dark)
	B.mesh(root, B.boxm(Vector3(0.06, 2.4, 0.1)), Vector3(dx, 1.2, zr - 0.1), dark)
	for hx in [-0.12, 0.12]:
		B.mesh(root, B.boxm(Vector3(0.03, 0.5, 0.05)), Vector3(dx + hx, 1.1, zr - 0.15), Color(0.8, 0.8, 0.8))
	_shop_window(root, bx + 5.6, zr, 2.0, 2.0)
	B.mesh(root, B.boxm(Vector3(mx - bx, 1.2, rec + 0.3)), Vector3((bx + mx) / 2.0, -0.6, z + rec / 2.0 - 0.15), Color(0.55, 0.54, 0.51))  # syvennyksen laatta lattian tasossa
	_awning(root, bx + 5.6, 2.85, z - 0.05, 2.3, blue)
	B.mesh(root, B.boxm(Vector3(mx - bx - 1.6, 0.45, rec + 1.2)), Vector3(bx + (mx - bx - 1.6) / 2.0, 3.15, z + rec / 2.0 - 0.6), dark)  # katos
	var clock := B.sign_plate(root, "13.23", Color(0.04, 0.04, 0.04), Color(1.0, 0.55, 0.1), 0.32, 40, Color(0.15, 0.15, 0.15), "naytto", {"ruuvit": 0.0, "kuluma": 0.1, "hehku": 1})
	clock.position = Vector3(bx + 3.1, 3.15, z - 1.22)  # katoksen otsalaudassa
	clock.rotation.y = PI
	var ds := B.sign_plate(root, "OSUUSPANKKI", Color(0.95, 0.96, 0.98), blue, 0.22, 28, blue, "lihava", {"laji": Kyltit.EMALI, "kuluma": 0.1, "yksi": true})
	ds.position = Vector3(dx, 2.73, zr - 0.02)  # oven karmin ja katoksen väliin, ei ovipuitteen päälle
	ds.rotation.y = PI
	# Otto-automaatti syvennyksen seinässä oven itäpuolella: keltainen kotelo, harmaa lippa.
	var ap := Vector3(bx + 1.05, 0.0, zr + 0.3)
	Atm.build(root, ap, 0.0, false, Color(0.96, 0.76, 0.1))
	var hood := B.mesh(root, B.boxm(Vector3(1.1, 0.06, 0.6)), Vector3(ap.x, 2.35, zr - 0.25), Color(0.55, 0.56, 0.58))
	hood.rotation.x = deg_to_rad(-15.0)
	for sx in [-0.55, 0.55]:
		B.mesh(root, B.boxm(Vector3(0.04, 0.5, 0.5)), Vector3(ap.x + sx, 2.15, zr - 0.25), Color(0.55, 0.56, 0.58))
	v.atm_extra.append(root.transform * (ap + Vector3(0, 0, -1.3)))  # v:n kehyksessä kuten atm_pos
	# Tiiliosa: OP-merkki (oranssi pyöreä, valkoiset o ja p yhteisellä varrella, ketjumerkit.gd), keltainen Otto-kyltti, ikkuna, säleikkö.
	var lx := bx - 2.2  # kuvassa merkki tiiliosan sisäänkäynnin puoleisessa reunassa
	B.mesh(root, B.cyl(0.62, 0.62, 0.09, 36), Vector3(lx, 4.8, z - 0.045), Color(0.70, 0.71, 0.72), Vector3(90, 0, 0))  # kotelon kehys
	var logo := Ketjumerkit.merkki(root, "op", 1.2)
	logo.position = Vector3(lx, 4.8, z - 0.088)
	logo.rotation.y = PI
	var otto := Kyltit.valolaatikko(root, "Otto.", Color(0.97, 0.78, 0.1), Color(0.05, 0.2, 0.55), {"font": 40, "syv": 0.12})
	otto.position = Vector3(lx, 3.7, z - 0.01)
	otto.rotation.y = PI
	KT._win(root, -L / 2.0 + 1.8, 1.6, z, 1.1, 1.4, "z-", false)  # kuvassa tiiliosan ulkoreunassa
	B.mesh(root, B.boxm(Vector3(0.9, 0.3, 0.06)), Vector3(-L / 2.0 + 3.5, he - 0.4, z - 0.03), Color(0.45, 0.43, 0.4))
	for sx in [-1.0, 1.0]:
		B.mesh(root, B.boxm(Vector3(0.12, 0.7, 0.16)), Vector3((bx + mx) / 2.0 + sx * 3.0, 0.35, z - 1.2), Color(0.3, 0.3, 0.32))  # pylväät
	# Asfaltoitu piha talon edessä tiehen asti (kuvissa autot vinossa rivissä seinää vasten) ja pari 90-luvun autoa.
	var near := _road_near(Vector2(root.position.x, root.position.z))
	var depth := clampf(Vector2(root.position.x, root.position.z).distance_to(near) - D / 2.0 - 4.5, 4.0, 16.0)
	var lot := PackedVector2Array()
	# Asfaltti myös sisäänkäynnin syvennykseen (maanpinta voi olla juuren yllä, laatta jäisi sen alle).
	for k: Vector2 in [Vector2(-L / 2.0 - 2.0, z + 0.05), Vector2(bx, z + 0.05), Vector2(bx, z + rec), Vector2(mx, z + rec), Vector2(mx, z + 0.05),
			Vector2(L / 2.0 + 2.0, z + 0.05), Vector2(L / 2.0 + 2.0, z - depth), Vector2(-L / 2.0 - 2.0, z - depth)]:
		var w := root.transform * Vector3(k.x, 0, k.y)
		lot.append(Vector2(w.x, w.z))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	v._poly_surface(st, lot, 0.045)  # vaala.gd LIFT_ASPHALT
	var lm := MeshInstance3D.new()
	lm.mesh = st.commit()
	lm.material_override = v._surf_mat("asphalt")
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.add_child(lm)
	if depth > 7.0:
		for cr: Array in [[mx + 3.0, Color(0.55, 0.12, 0.1)], [mx + 9.5, Color(0.75, 0.76, 0.78)]]:
			var cp := root.transform * Vector3(float(cr[0]), 0, z - 3.2)
			cp.y = v.h(cp.x, cp.z)
			B.parked_car(v, cp, rad_to_deg(root.rotation.y), cr[1])


## Liiketalo: punatiilinen alakerta liiketiloineen (raidalliset markiisit, nimikyltit), tumma ruskea yläkerta
## kapein tummin ikkunoin, katolla vihreä i-kyltti (matkailuinfo).
static func _info(v: Node3D, fr: Dictionary) -> void:
	var root: Node3D = fr.root
	var L: float = fr.L
	var D: float = fr.D
	_box_house(fr, 7.2, Color(0.6, 0.28, 0.2), 0.5)
	var z := -D / 2.0
	B.mesh(root, B.boxm(Vector3(L + 0.1, 3.6, 0.2)), Vector3(0, 5.3, z - 0.1), Color(0.28, 0.2, 0.16, B.PINTA_PYSTY))  # yläkerran verhous
	for k in int(L / 1.6):
		var x := -L / 2.0 + 0.9 + k * 1.6
		var g := B.mesh(root, B.boxm(Vector3(0.8, 2.6, 0.06)), Vector3(x, 5.3, z - 0.22), Color.BLACK)
		g.material_override = B.aine(Ikkunat.julkilasi(0.8, fposmod(k * 0.37, 1.0)))
		for sx: float in [-0.43, 0.43]:  # puitteet
			B.mesh(root, B.boxm(Vector3(0.07, 2.7, 0.09)), Vector3(x + sx, 5.3, z - 0.22), Color(0.2, 0.14, 0.11))
		B.mesh(root, B.boxm(Vector3(0.8, 0.06, 0.09)), Vector3(x, 5.9, z - 0.22), Color(0.2, 0.14, 0.11))
	for k in 3:
		var x := -L / 2.0 + 3.0 + k * (L - 6.0) / 2.0
		_shop_window(root, x, z, 3.6, 2.0)
		_awning(root, x, 3.25, z - 0.05, 4.0, Color(0.95, 0.95, 0.93), Color(0.75, 0.12, 0.12))
	var s1 := Kyltit.valolaatikko(root, "Lahjapuoti", Color(0.95, 0.95, 0.9), Color(0.6, 0.08, 0.2), {"font": 48, "fontti": "sivellin", "syv": 0.14, "lev": 2.2})
	s1.position = Vector3(-L / 2.0 + 3.0, 3.74, z - 0.2)  # yläkerran verhouksessa ikkunoiden alla: seinässä verhous ja markiisi peittivät sen
	s1.rotation.y = PI
	var s2 := Kyltit.valolaatikko(root, "Oulujärvi-info", Color(0.12, 0.28, 0.6), Color.WHITE, {"font": 44, "syv": 0.14, "lev": 2.2})
	s2.position = Vector3(L / 2.0 - 3.0, 3.74, z - 0.2)
	s2.rotation.y = PI
	var ib := Kyltit.valolaatikko(root, "i", Color(0.1, 0.55, 0.3), Color.WHITE, {"font": 150, "fontti": "antiikva", "kaksi": true, "lev": 1.0, "kork": 1.0})
	ib.position = Vector3(-L / 2.0 + 1.5, 8.2, z + 0.6)
	ib.rotation.y = PI
	B.mesh(root, B.cyl(0.06, 0.06, 1.4, 10), ib.position - Vector3(0, float(ib.get_meta("height")) / 2.0 + 0.68, 0), Color(0.3, 0.3, 0.32))  # tolppa katolle: ennen kyltti leijui


# --- Vaalantien länsipää: Vaalantie 3 ja K-Rauta (Vaalantie 4) ------------------------------------------------------

## Vaalantie 3 (OSM 225699579; Commons 2019: Eltel, seinässä OP:n logo): 36,4 × 12,7 m, valkoinen rappaus ja
## porrastettu punatiilinen alaosa, punainen tiilikatto (laser räystäs 4,6 / harja 7,8 m), keskellä poikittainen
## tiilitorni kahdella pyöreällä ikkunalla ja aumakatolla (laser 8–9 m), lasinen tuulikaappi pyramidikatolla ja
## punainen katos. Julkisivu tielle v = 12,7 (+z). Ei kylttejä: 90-luvun käyttäjä ei ole tiedossa.
static func _vaalantie3(v: Node3D) -> Array:
	var o := Vector2(7830.4, -5774.4)
	var ax := Vector2(0.9066, -0.4219)
	var root := T._root(v, "Vaalantie3", o, ax, [Vector2(0, 0), Vector2(36.4, 0), Vector2(36.4, 12.7), Vector2(0, 12.7)])
	var walls := _st()
	var roofs := _st()
	var white := Color(0.93, 0.92, 0.88)
	var brick := Color(0.62, 0.28, 0.2)
	var tile := Color(0.66, 0.3, 0.2)
	KT._wall_box(walls, 0.0, 36.4, 0.0, 12.7, 0.0, 4.6, white, 0.25)
	KT._gable_roof_x(roofs, walls, 0.0, 36.4, 0.0, 12.7, 4.6, 7.8, 0.5, white, tile, 0.5, 0.25)
	KT._wall_box(walls, 22.6, 27.6, -0.4, 13.4, 0.0, 7.0, brick, 0.5)
	KT._hip_roof(roofs, 22.6, 27.6, -0.4, 13.4, 7.0, 9.0, 0.4)
	_commit(root, walls, roofs)
	root.add_child(B.box_shape(Vector3(36.4, 4.6, 12.7), Vector3(18.2, 2.3, 6.35)))
	root.add_child(B.box_shape(Vector3(5.0, 7.0, 13.8), Vector3(25.1, 3.5, 6.5)))
	# Porrastettu tiilialaosa julkisivussa (kuvassa punatiili nousee portaittain kohti tornia) ja valkoiset vaakanauhat.
	for st: Array in [[16.0, 22.6, 1.4], [27.6, 33.0, 2.2], [18.5, 22.6, 2.6]]:
		B.mesh(root, B.boxm(Vector3(st[1] - st[0], st[2], 0.06)), Vector3((st[0] + st[1]) / 2.0, st[2] / 2.0 + 0.3, 12.74), brick)
	for y in [2.6, 5.4]:
		B.mesh(root, B.boxm(Vector3(5.1, 0.25, 0.08)), Vector3(25.1, y, 13.45), white)
	for y in [3.9, 6.2]:
		var ring := B.mesh(root, B.cyl(0.65, 0.65, 0.08, 20), Vector3(25.1, y, 13.44), white, Vector3(90, 0, 0))
		B.mesh(ring, B.cyl(0.5, 0.5, 0.1, 20), Vector3(0, 0.02, 0), Ikkunat.julkilasi(1.0))
	B.mesh(root, B.boxm(Vector3(1.6, 2.2, 0.08)), Vector3(25.1, 1.2, 13.45), Color(0.4, 0.3, 0.22))
	B.mesh(root, B.boxm(Vector3(2.6, 0.2, 1.4)), Vector3(25.1, 2.5, 14.1), Color(0.75, 0.25, 0.15))  # punainen katos
	# Lasinen tuulikaappi pyramidikatolla tornin vasemmalla puolella (tieltä katsoen).
	B.mesh(root, B.boxm(Vector3(2.4, 2.4, 2.0)), Vector3(19.6, 1.2, 13.7), Ikkunat.julkilasi(2.4))
	var pyr := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 1.75
	cone.height = 1.0
	cone.radial_segments = 4
	pyr.mesh = cone
	pyr.material_override = B.mat(Color(0.55, 0.6, 0.62))
	pyr.position = Vector3(19.6, 2.9, 13.7)
	pyr.rotation.y = PI / 4.0
	root.add_child(pyr)
	for k in 8:
		var x := 2.0 + k * 2.5
		if x > 18.0:
			continue
		KT._win(root, x, 2.2, 12.7, 1.2, 1.3, "z+")
	for x in [29.5, 32.0, 34.5]:
		KT._win(root, x, 2.2, 12.7, 1.0, 1.3, "z+")
	for k in 10:
		KT._win(root, 2.0 + k * 3.5, 2.2, 0.0, 1.2, 1.3, "z-")
	var rect := T._world_rect(o, ax, 0.0, 36.4, -0.4, 13.4)
	T._clear(v, T._world_rect(o, ax, -2.0, 38.0, -2.0, 16.0), 0.0)
	return [rect]


## K-Rauta, Vaalantie 4 (ei OSM:ssä; laser 2022 ja Commons Vaalantie_4_Vaala_0973-1.jpg 2019): tien suuntainen keltainen
## aaltopeltihalli, tummanruskea harjakatto (laser räystäs 5,2 / harja 7,2 m), länsiosa varastohallia, itäpäässä matalampi
## beige myymäläosa pienine päätyineen, näyteikkunat ja raidallinen katos, tienvarressa K-RAUTA-pylväs ja lavoja.
## Kehys tien suuntaan: u itään, v etelään tieltä pois (julkisivu v = 24, -z).
static func _krauta(v: Node3D) -> Array:
	var ax := Vector2(0.897, -0.441)
	var o := Vector2(7800.0, -5730.0)
	var root := T._root(v, "KRauta", o, ax, [Vector2(7, 24), Vector2(49, 24), Vector2(49, 48), Vector2(7, 48)])
	var walls := _st()
	var roofs := _st()
	var yel := Color(0.93, 0.8, 0.2)
	var beige := Color(0.86, 0.82, 0.7)
	var roof := Color(0.25, 0.2, 0.17)
	KT._wall_box(walls, 7.0, 37.0, 24.0, 48.0, 0.0, 5.2, yel, 0.75)
	KT._gable_roof_x(roofs, walls, 7.0, 37.0, 24.0, 48.0, 5.2, 7.2, 0.6, yel, roof, 1.0, 0.75)
	KT._wall_box(walls, 37.0, 49.0, 24.0, 48.0, 0.0, 3.8, beige, 0.75)
	KT._gable_roof_x(roofs, walls, 37.0, 49.0, 24.0, 48.0, 3.8, 6.0, 0.6, beige, roof, 1.0, 0.75)
	for gx in [40.0, 45.5]:  # pienet päätykolmiot myymäläosan katolla
		KT._gable_roof_z(roofs, walls, gx - 1.6, gx + 1.6, 23.6, 27.0, 3.8, 5.3, 0.3, beige, false, roof, 1.0, 0.75)
	_commit(root, walls, roofs)
	root.add_child(B.box_shape(Vector3(42.0, 5.2, 24.0), Vector3(28.0, 2.6, 36.0)))
	# Myymälän julkisivu: näyteikkunat ja ovet, aukioloaikakyltti; hallin julkisivussa näyteikkunanauha ja raidallinen katos.
	for x in [39.0, 43.0, 47.0]:
		_shop_window(root, x, 24.0, 2.6, 1.8, 1.3)
	var pal := B.sign_plate(root, "Palvelemme\n8-17  9-14", Color(0.12, 0.2, 0.45), Color.WHITE, 0.25, 30, Color(0.95, 0.95, 0.95), "virallinen", {"laji": Kyltit.EMALI})
	pal.position = Vector3(41.0, 2.8, 23.98)
	pal.rotation.y = PI
	for k in 5:
		_shop_window(root, 22.0 + k * 2.8, 24.0, 2.4, 1.6, 1.3)
	_awning(root, 27.6, 2.8, 23.95, 14.5, Color(0.12, 0.2, 0.5), Color(0.95, 0.95, 0.93))
	B.mesh(root, B.boxm(Vector3(16.0, 0.2, 1.2)), Vector3(27.6, 3.3, 23.4), Color(0.3, 0.25, 0.2))
	for x in [9.5, 11.5]:
		B.mesh(root, B.boxm(Vector3(3.4, 3.6, 0.08)), Vector3(x + 1.0, 1.8, 23.95), Color(0.75, 0.7, 0.45))  # varaston nosto-ovi
	# K-RAUTA-pylväs tien varressa ja lavoja (lannoitesäkit, putket).
	var pp := Vector3(33.0, 0.0, 14.0)
	for sx in [-0.3, 0.3]:
		B.mesh(root, B.boxm(Vector3(0.18, 7.0, 0.18)), pp + Vector3(sx, 3.5, 0), Color(0.15, 0.3, 0.75))
	var ks := Ketjumerkit.kotelo(root, "k-rauta", 0.62, {"merkki": 0.56, "kaksi": true, "syv": 0.24})
	ks.position = pp + Vector3(0, 5.6, 0)
	ks.rotation.y = PI
	var kk := Ketjumerkit.kotelo(root, "k", 1.15, {"merkki": 0.96, "kaksi": true, "syv": 0.24})
	kk.position = pp + Vector3(0, 7.4, 0)
	kk.rotation.y = PI
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for k in 6:
		var lp := Vector3(14.0 + k * 3.2 + rng.randf() * 0.6, 0.0, 18.5 + rng.randf() * 2.0)
		B.mesh(root, B.boxm(Vector3(1.2, 0.15, 1.0)), lp + Vector3(0, 0.07, 0), Color(0.55, 0.42, 0.28))
		B.mesh(root, B.boxm(Vector3(1.1, 0.9 + rng.randf() * 0.5, 0.9)), lp + Vector3(0, 0.6, 0), Color(0.85, 0.88, 0.85) if k % 2 == 0 else Color(0.2, 0.35, 0.7))
	var asph := B.mesh(root, B.boxm(Vector3(44.0, 0.05, 12.0)), Vector3(28.0, 0.1, 18.0), Color(0.33, 0.33, 0.34))
	asph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rect := T._world_rect(o, ax, 7.0, 49.0, 24.0, 48.0)
	T._clear(v, T._world_rect(o, ax, 4.0, 52.0, 12.0, 51.0), 0.0)
	return [rect]

