extends RefCounted
## Kampaukset MPFB:n hiusmalleista (look.kampaus): yksi hiusverkko (long01, bob02, ponytail01, short0x) muotoillaan
## tuuheaksi, laineille ja latvat käännetään, ja se leikataan pituuteen varjostimessa (mpfb_hair.gdshader katko_y).
## Hiusraja, jakaus ja sidonta luustoon ovat mallin omia: tukka kasvaa päänahasta eikä ole irrallinen kupu pään päällä
## (peruukki), sen alla ei ole toista tukkaa, ja pituudet seuraavat selkää ja hartioita, kun pää kääntyy.
##
## Muotoilu tehdään kerran lepoasennon pisteille (rungon verkon avaruus: kasvot +Z, metrit) ja paistetaan verkon kopioon:
## luusto sitoo kopion kuten alkuperäisen. Siirtymä on pelkän paikan funktio (_kentta), joten normaalit saadaan kentän
## derivaatasta eikä mallin omista normaaleista (hiuskorttien normaalit osoittavat pituuksissa minne sattuu).

const Lukko := preload("res://scripts/lukko.gd")
const Heilunta := preload("res://scripts/heilunta.gd")

static var _verkot := {}  # lähdeverkon tunnus + tyyli -> muotoiltu verkko (Lukko: hahmoja rakennetaan myös taustasäikeessä)

## Tyylit. Mitat metreinä päälaelta alaspäin mallin omassa koossa (pää n. 0,22, hartiat n. 0,30, vyötärö n. 0,70):
## - malli: MPFB:n hiusmalli
## - pituus: leikkaus (puuttuu = mallin oma pituus), ripsu: latvojen epätasaisuus, kaari: latvan U-muoto (1/m), aalto:
##   leikkausreunan aaltoilu (1 = n. 1,5 cm, pienempi = suorempi latva)
## - otsa: kasvojen edessä olevan tukan pituuden kerroin (otsatukka kulmakarvoihin)
## - tuuhea: pituuksien paksuus ulospäin, tuuhea_alku: mistä alkaen (täysi 10 cm alempana)
## - laki: päälaen kohotus (hiusrajalla nolla: otsan hiusraja pysyy päänahassa)
## - laine: laineen korkeus, jakso: aallonpituus (verkon pisteväli n. 2 cm: alle 8 cm jakso ei piirry), sivu: suortuvien
##   sivuttaisaalto, alku: mistä laineet alkavat
## - kaanto: latvojen kääntö ulos (+) tai sisään (-) leikkauksen yläpuolella
## - sekaisin: laineen vaiheen vaihtelu pään ympäri (1 = säännöllinen laine, 2 = permanentin kiharat eri tahtiin)
## - nuttura: poninhännän tilalle nuttura (säde), letti: poninhännän tilalle kolmen suortuvan letti (leveys tyvessä)
## - kaarella: laine mitataan päälaelta hiusta pitkin kaarena eikä pystysuoraan (laineet myös päälaella)
## - ylos: leikkausreunan nousu ohimoilla (m)
## - suortuvat: suortuvakuvion vahvuus (0 = vain mallin tekstuuri)
## - takaa: takaraivon tukan kohotus (hännän alta paljastuvassa kohdassa päänahka näkyisi läpi)
## - kiilto, karheus, hohde, hehku: varjostimen arvot (mpfb_hair.gdshader)
## - jaykka: heilunnan taajuuskerroin (heilunta.gd): kiharat ja lakattu tukka heiluvat nopeammin ja vähemmän
const TYYLIT := {
	# Katja: pitkä musta hevaritukka selkään, loivat laineet ja tuuheutta, latvat epätasaiset.
	"hevari": {"malli": "long01", "pituus": 0.6, "ripsu": 0.06, "kaari": 1.2, "tuuhea": 0.016, "laki": 0.008, "laine": 0.008,
		"jakso": 0.17, "sivu": 0.006, "alku": 0.14, "kiilto": 0.16, "hohde": Color(0.27, 0.28, 0.33)},
	# Minttu: pehmeät glamour-kiharat olkapäiden alle (Hollywood-laineet: päälaki sileä, laineet silmien tasolta alas).
	"glamour": {"malli": "long01", "pituus": 0.42, "ripsu": 0.025, "kaari": 2.0, "tuuhea": 0.022, "laki": 0.01, "laine": 0.019,
		"jakso": 0.1, "sivu": 0.014, "alku": 0.09, "kaanto": 0.012, "kiilto": 0.28, "varjo": 0.3, "jaykka": 1.12},
	# Sinikka: iso föönattu vaalea tukka olkapäille, latvat käännetty ulos.
	"pommi": {"malli": "long01", "pituus": 0.33, "ripsu": 0.02, "kaari": 1.0, "tuuhea": 0.028, "tuuhea_alku": 0.03, "laki": 0.016,
		"laine": 0.009, "jakso": 0.14, "sivu": 0.006, "alku": 0.1, "kaanto": 0.02, "kiilto": 0.2, "hehku": 0.12, "jaykka": 1.15},
	# Tanssija: 90-luvun permanentti lapaluille: tiheä laine tyvestä asti ja paljon tuuheutta.
	"permis": {"malli": "long01", "pituus": 0.44, "ripsu": 0.04, "kaari": 1.0, "tuuhea": 0.03, "tuuhea_alku": 0.03, "laki": 0.014,
		"laine": 0.014, "jakso": 0.085, "sivu": 0.012, "alku": 0.05, "sekaisin": 1.5, "kiilto": 0.2, "hehku": 0.12, "varjo": 0.3,
		"jaykka": 1.15},
	# Rambo-peruukki (hatut.gd): olkapäille, takkuinen ja epätasainen, tuuhea nauhan alapuolella.
	"rambo": {"malli": "long01", "pituus": 0.36, "ripsu": 0.05, "kaari": 1.4, "tuuhea": 0.022, "tuuhea_alku": 0.1, "laki": 0.008,
		"laine": 0.011, "jakso": 0.11, "sivu": 0.012, "alku": 0.1, "sekaisin": 1.5, "kiilto": 0.14, "varjo": 0.3},
	# Helena: poninhäntä. Mallin tekstuurissa hiukset kulkevat säteittäin solmuun: suortuvakuvio (UV.y) ei sovi siihen.
	"ponnari": {"malli": "ponytail01", "suortuvat": 0.0},
	# Nuttura: poninhännän päänmyötäinen tukka, hännän tilalla kiepille kierretty nuttura takaraivolla (säde m).
	"nuttura": {"malli": "ponytail01", "suortuvat": 0.0, "nuttura": 0.043, "takaa": 0.004, "varjo": 0.3},
	# Letti: poninhännän solmusta selkään kulkeva kolmen suortuvan palmikko (leveys m).
	"letti": {"malli": "ponytail01", "suortuvat": 0.0, "letti": 0.05, "varjo": 0.45},
	# Sivuhahmoille: pitkä suora, pitkä laineikas, olkapäille leikattu (latvat sisään) ja leukaan leikattu polkka.
	"suora": {"malli": "long01", "tuuhea": 0.008, "laki": 0.004},
	"laine": {"malli": "long01", "pituus": 0.55, "ripsu": 0.03, "kaari": 1.5, "tuuhea": 0.014, "laki": 0.006, "laine": 0.011,
		"jakso": 0.13, "sivu": 0.008, "alku": 0.12},
	"olkapaa": {"malli": "long01", "pituus": 0.36, "ripsu": 0.012, "kaari": 0.6, "aalto": 0.4, "tuuhea": 0.012, "laki": 0.006, "kaanto": -0.012},
	"polkka": {"malli": "long01", "pituus": 0.255, "ripsu": 0.006, "aalto": 0.25, "tuuhea": 0.014, "laki": 0.006, "kaanto": -0.014},
	# Lyhyt polkka, jossa otsatukka: mallin oma sivulle kammattu etutukka peittäisi toisen silmän, joten se lyhennetään kulmiin.
	"otsis": {"malli": "bob02", "suortuvat": 0.0, "otsa": 0.42},
	# Mummot (look.perm, look.perm_col): lyhyt tiheälaineinen permanentti korvien yli niskaan.
	"mummo": {"malli": "long01", "pituus": 0.19, "ripsu": 0.012, "aalto": 0.35, "ylos": 0.045, "tuuhea": 0.02, "tuuhea_alku": 0.0,
		"laki": 0.018, "laine": 0.0075, "jakso": 0.046, "sivu": 0.007, "alku": 0.0, "kaarella": true, "sekaisin": 2.0, "kaanto": -0.02,
		"kiilto": 0.15, "varjo": 0.4},
}


## Naisten tukan vaihtelu, kun lookissa on vain hiusmalli (look.hair) eikä omaa kampausta: tyyli valitaan lookin
## pysyvistä arvoista (hiusten väri, pituus, iho), joten sama hahmo saa aina saman tukan, myös pyyhkeessä ja toisessa
## paikassa. [värilliset hiukset, harmaat hiukset]; "" = mallin oma muoto. Lookin "kampaus": "" pitää mallin oman muodon.
const VAIHTELU := {
	"Hair_Long": [["suora", "suora", "laine", "laine", "olkapaa", "olkapaa", "ponnari", "letti", "letti", "polkka"],
		["suora", "olkapaa", "ponnari", "nuttura"]],
	"Hair_Buns": [["otsis", "otsis", "otsis", "nuttura", "nuttura", "polkka", "ponnari", "letti"], ["otsis", "otsis", "nuttura", "nuttura"]],
}


## Tyylin hiusmalli (character.gd valitsee näkyvän hiusverkon tämän mukaan), "" = tuntematon tyyli.
static func malli(tyyli: String) -> String:
	return String((TYYLIT.get(tyyli, {}) as Dictionary).get("malli", ""))


## Hahmon kampaus: lookin oma (look.kampaus) tai naisrungolle VAIHTELU-taulusta. "" = ei kampausta (mallin oma muoto).
static func valitse(look: Dictionary, kind: String) -> String:
	if look.has("kampaus"):
		return String(look.kampaus) if TYYLIT.has(String(look.kampaus)) else ""
	var hair := String(look.get("hair", ""))
	if kind.begins_with("f_") and (look.has("perm") or look.has("perm_col")):
		return "mummo"
	if look.get("braid", false) and kind.begins_with("f_"):
		return "letti"
	if not kind.begins_with("f_") or not VAIHTELU.has(hair):
		return ""
	for avain: String in ["mpfb_hair", "curls", "old"]:
		if look.has(avain):
			if avain != "old":
				return ""  # tukka on tehty muuten
			if not bool(look.old):
				continue
			# Mummo: permanentti tai nuttura lookin pysyvistä arvoista; pitkä tukka on nutturalla.
			var m := posmod(("%.2f|%s" % [float(look.get("height", 0.0)), (look.get("shirt", Color.WHITE) as Color).to_html(false)]).hash(), 4)
			return "nuttura" if hair == "Hair_Long" else ["mummo", "nuttura", "mummo", "nuttura"][m]
	var col: Color = look.get("hair_color", Color.BLACK)
	var lista: Array = VAIHTELU[hair][1 if col.s < 0.14 and col.v > 0.45 else 0]
	var siemen := "%s|%s|%.2f|%s" % [hair, col.to_html(false), float(look.get("height", 0.0)), (look.get("skin", Color.WHITE) as Color).to_html(false)]
	return String(lista[posmod(siemen.hash(), lista.size())])


## Muotoilee hahmon näkyvän MPFB-hiusverkon tyylin mukaan ("" = mallin oma muoto). Kutsutaan, kun runko on koottu ja
## ennen hattuja (Character.setup): hattu painaa tukan alleen muotoillusta verkosta (Looks.tuck_hair).
static func pue(c: Node3D, tyyli: String) -> void:
	if c.skeleton == null or c.body_mi == null:
		return
	# Uusi ulkonäkö samalle hahmolle (restyle): aiemmin muotoiltu verkko takaisin mallin omaksi.
	for n in c.skeleton.get_children():
		if n is MeshInstance3D and n.has_meta("kampaus_alku"):
			(n as MeshInstance3D).mesh = n.get_meta("kampaus_alku")
			n.remove_meta("kampaus_alku")
	var ty: Dictionary = TYYLIT.get(tyyli, {})
	var mi: MeshInstance3D = null
	for n in c.skeleton.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).visible:
			var malli := String(n.name).trim_prefix("Human_")
			if ty.is_empty() and malli in ["long01", "ponytail01"]:
				ty = {"malli": malli, "oma": true}  # ei kampausta (miehet): mallin oma muoto, vain heilunnan tiedot verkkoon
			if not ty.is_empty() and malli == String(ty.malli):
				mi = n
	if mi == null or not (mi.mesh is ArrayMesh) or not (mi.material_override is ShaderMaterial):
		return
	var src := mi.mesh as ArrayMesh
	mi.set_meta("kampaus_alku", src)
	var avain := "%d/%s" % [src.get_instance_id(), tyyli]
	if not Lukko.on(_verkot, avain):
		# Pään ja kaulan luut verkon luunumeroina (skin): nuttura sidotaan päähän ja häntä (rintakehän luut) tunnistetaan.
		var paa := {}
		var sk: Skeleton3D = c.skeleton
		for i in (mi.skin.get_bind_count() if mi.skin != null else sk.get_bone_count()):
			var nimi := String(mi.skin.get_bind_name(i)) if mi.skin != null else sk.get_bone_name(i)
			if nimi == "" and mi.skin != null and mi.skin.get_bind_bone(i) >= 0:
				nimi = sk.get_bone_name(mi.skin.get_bind_bone(i))
			if nimi.to_lower().begins_with("head") or nimi.to_lower().begins_with("neck"):
				paa[i] = nimi.to_lower().begins_with("head")
		var t0 := Time.get_ticks_usec()
		var out0 := _muotoile(src, (c.body_mi as MeshInstance3D).transform.affine_inverse() * mi.transform, ty, paa)
		if out0.has_meta("heilu"):  # sidontojen numerot luiden nimiksi (heilunta.gd)
			for solmu: Array in out0.get_meta("heilu").solmut:
				for l: Array in solmu:
					l[0] = String(mi.skin.get_bind_name(l[0])) if mi.skin != null and mi.skin.get_bind_name(l[0]) != &"" else sk.get_bone_name(mi.skin.get_bind_bone(l[0]) if mi.skin != null else int(l[0]))
		Lukko.aseta(_verkot, avain, out0)
		if OS.get_environment("KAMPAUS_LOKI") != "":
			print("KAMPAUS %s %s: %.0f ms" % [c._mpfb_kind, tyyli, (Time.get_ticks_usec() - t0) / 1000.0])
	var out: ArrayMesh = Lukko.hae(_verkot, avain)
	mi.mesh = out
	if ty.has("oma"):
		return
	var hm := mi.material_override as ShaderMaterial
	if ty.has("pituus"):
		hm.set_shader_parameter("katko_y", float(out.get_meta("laki_y")) - float(ty.pituus))
		hm.set_shader_parameter("katko_ripsu", float(ty.get("ripsu", 0.0)))
		hm.set_shader_parameter("katko_kaari", float(ty.get("kaari", 0.0)))
		hm.set_shader_parameter("katko_ylos", Vector2(float(ty.get("ylos", 0.0)), float(out.get_meta("kallo_z"))))
	hm.set_shader_parameter("suortuvat", float(ty.get("suortuvat", 1.0)))
	hm.set_shader_parameter("sisus", 1.0 if String(ty.malli) == "long01" else 0.0)
	hm.set_shader_parameter("kirkkain", 1.15)
	hm.set_shader_parameter("katko_aalto", float(ty.get("aalto", 1.0)))
	hm.set_shader_parameter("laine_varjo", float(ty.get("varjo", 0.22)) if ty.has("laine") or ty.has("varjo") else 0.0)
	for nimi: String in ["kiilto", "karheus", "hohde", "hehku"]:
		if ty.has(nimi):
			hm.set_shader_parameter(nimi, ty[nimi])


## Verkon kopio: pisteet siirretty kentän mukaan, normaalit kentän derivaatasta ja lepopaikka (ennen muotoilua, rungon
## avaruus) CUSTOM0:ssa leikkausta varten (a = laineen vaihe). Luupainot ja muut kanavat säilyvät.
static func _muotoile(src: ArrayMesh, to_body: Transform3D, ty: Dictionary, paa: Dictionary) -> ArrayMesh:
	# Mitat mallista: päälaki ja kallon keskikohta syvyyssuunnassa (hiusten etu- ja takareuna 6–12 cm laen alla).
	var top := -INF
	for s in src.get_surface_count():
		for v: Vector3 in src.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			top = maxf(top, (to_body * v).y)
	var z0 := INF
	var z1 := -INF
	for s in src.get_surface_count():
		for v: Vector3 in src.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			var p := to_body * v
			if top - p.y > 0.06 and top - p.y < 0.12:
				z0 = minf(z0, p.z)
				z1 = maxf(z1, p.z)
	var g := {"top": top, "zc": (z0 + z1) * 0.5 if z1 > z0 else 0.03}
	var takaisin := to_body.affine_inverse()
	var out := ArrayMesh.new()
	var e := 0.004
	var hanta_malli := String(ty.malli) == "ponytail01" and not ty.has("nuttura")  # poninhäntä tai letti
	var heiluva := []  # pinnoittain: [lepopaikat (CUSTOM0), heiluuko (CUSTOM1), sidonnat, painot, luita pistettä kohti]
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var fmt: int = src.surface_get_format(s)
		var luita := 8 if (fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) != 0 else 4
		var irti := PackedByteArray()  # 1 = häntä (heiluu), 0 = päänmyötäinen tukka; tyhjä = irtotukka
		if hanta_malli:
			irti = _hanta(arr, to_body, g, paa).get("hanta", PackedByteArray())
		if ty.has("nuttura"):
			arr = _nuttura(arr, luita, to_body, g, float(ty.nuttura), paa)
		elif ty.has("letti"):
			arr = _letti(arr, luita, to_body, g, float(ty.letti), paa)
		var urat := PackedColorArray()  # nutturan ja letin urien varjo (r: 0 = ura, 0,5 = ei muutosta)
		if arr[Mesh.ARRAY_COLOR] != null:
			urat = arr[Mesh.ARRAY_COLOR]
			arr[Mesh.ARRAY_COLOR] = null
		if float(ty.get("jakso", 0.12)) < 0.06:  # tiheä laine: pisteväli 2 cm -> 5 mm, leikattu osa pois ensin
			arr[Mesh.ARRAY_INDEX] = _lyhenna(arr, to_body, top - float(ty.pituus) - 0.03)
			arr = _tihenna(_tihenna(arr, luita), luita)
		elif float(ty.get("laine", 0.0)) > 0.0 and float(ty.get("jakso", 0.12)) < 0.12:
			arr = _tihenna(arr, luita)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var lepo := PackedFloat32Array()
		lepo.resize(vs.size() * 4)
		var heilu := PackedByteArray()  # CUSTOM1.r: 1 = heiluu (heilunta.gd)
		heilu.resize(vs.size() * 4)
		for k in vs.size():
			var p := to_body * vs[k]
			# Hännän omat pisteet tai letin lisätyt pisteet (verkon lopussa); irtotukassa kaikki, tyvi rajautuu korkeudesta.
			if not hanta_malli or (not irti.is_empty() and (k >= irti.size() or irti[k] == 1)):
				heilu[k * 4] = 255
			lepo[k * 4] = p.x
			lepo[k * 4 + 1] = p.y
			lepo[k * 4 + 2] = p.z
			# Laineen vaihe varjostukseen: harja +1, pohja -1 (letissä ja nutturassa ura -1).
			lepo[k * 4 + 3] = _laine(p, g, ty).x if urat.is_empty() else urat[k].r * 2.0 - 1.0
			if ty.has("oma"):
				continue
			var q := _kentta(p, g, ty)
			vs[k] = takaisin * q
			if ns.size() == vs.size():
				# Pinnan kaksi tangenttia kulkevat kentän läpi: uusi normaali on niiden ristitulo (t1 x t2 = n). Pitkän mallin
				# lähtönormaali on sileä suunta ulospäin kallosta (_ulos), ei hiuskortin oma: muuten jokainen kortti
				# kiiltää eri tavalla ja päässä näkyy pystysaumoja. Varjostin (sisus) päättelee siitä myös sisäpinnan.
				var n := (to_body.basis * ns[k]).normalized() if ty.malli != "long01" else _ulos(p, g)
				var t1 := n.cross(Vector3.UP)
				if t1.length() < 0.1:
					t1 = n.cross(Vector3.RIGHT)
				t1 = t1.normalized()
				var t2 := n.cross(t1)
				var nn := (_kentta(p + t1 * e, g, ty) - q).cross(_kentta(p + t2 * e, g, ty) - q)
				if nn.length() > 1e-9:
					ns[k] = (takaisin.basis * nn).normalized()
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_CUSTOM0] = lepo
		heiluva.append([lepo, heilu, arr[Mesh.ARRAY_BONES], arr[Mesh.ARRAY_WEIGHTS], luita])
		arr[Mesh.ARRAY_CUSTOM1] = heilu  # tavuina (oletusmuoto): kulkee hattujen verkkokopioiden läpi (Looks._tuck_hair)
		var liput := (fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, liput)
		out.surface_set_material(s, src.surface_get_material(s))
	out.set_meta("laki_y", top)
	out.set_meta("kallo_z", float(g.zc))
	out.set_meta("hevari_lepo", true)  # lepopaikka on jo CUSTOM0:ssa (Asu._lepo_kopio ei kopioi uudestaan)
	var hd := _heilu(heiluva, g, ty, hanta_malli)
	if not hd.is_empty():
		out.set_meta("heilu", hd)
	return out


## Heilunnan tiedot (heilunta.gd): mistä korkeudesta tukka heiluu, heiluvan osan pituus ja kahden solmun (puoliväli, latva)
## paikat luittain: [[sidonta, paino, lepopaikka]]. Tyhjä, jos heiluva osa on alle 10 cm (lyhyt tukka, nuttura).
static func _heilu(pinnat: Array, g: Dictionary, ty: Dictionary, hanta_malli: bool) -> Dictionary:
	if String(ty.malli) not in ["long01", "ponytail01"] or ty.has("nuttura"):
		return {}
	var top: float = g.top
	var yla := -INF
	var ala := INF
	for pi: Array in pinnat:
		var lepo: PackedFloat32Array = pi[0]
		var irti: PackedByteArray = pi[1]
		for k in range(0, lepo.size(), 4):
			if irti[k] > 0:
				yla = maxf(yla, lepo[k + 1])
				ala = minf(ala, lepo[k + 1])
	if yla == -INF:
		return {}
	var alku := yla if hanta_malli else top - Heilunta.TYVI
	var loppu := maxf(ala, top - float(ty.get("pituus", INF)))
	var pituus := alku - loppu
	if pituus < 0.1:
		return {}
	var solmut := []
	for osa: float in [0.5, 0.92]:
		var y := alku - pituus * osa
		var keski := Vector3.ZERO
		var luut := {}
		var n := 0
		for pi: Array in pinnat:
			var lepo: PackedFloat32Array = pi[0]
			var irti: PackedByteArray = pi[1]
			var bs: PackedInt32Array = pi[2]
			var ws: PackedFloat32Array = pi[3]
			var luita: int = pi[4]
			for k in lepo.size() / 4:
				if irti[k * 4] == 0 or absf(lepo[k * 4 + 1] - y) > 0.03:
					continue
				keski += Vector3(lepo[k * 4], lepo[k * 4 + 1], lepo[k * 4 + 2])
				n += 1
				for j in luita:
					if ws[k * luita + j] > 0.0:
						luut[bs[k * luita + j]] = float(luut.get(bs[k * luita + j], 0.0)) + ws[k * luita + j]
		if n == 0:
			return {}
		keski /= n
		keski.x = 0.0  # solmu keskilinjalla: mallin epäsymmetria ei saa heiluttaa sivulle
		var summa := 0.0
		for b: int in luut:
			summa += luut[b]
		var lista := []
		for b: int in luut:
			if float(luut[b]) / summa > 0.03:
				lista.append([b, float(luut[b]) / summa, keski])
		var s2 := 0.0
		for l: Array in lista:
			s2 += l[1]
		for l: Array in lista:
			l[1] /= s2
		solmut.append(lista)
	return {"alku": alku, "pituus": pituus, "akseli": float(g.zc), "hanta": hanta_malli, "jaykkyys": float(ty.get("jaykka", 1.0)),
		"solmut": solmut}


## Kolmiot, joista jokin piste on korkeuden y yläpuolella (rungon avaruus): leikattua osaa ei turhaan tihennetä.
static func _lyhenna(arr: Array, to_body: Transform3D, y: float) -> PackedInt32Array:
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		ix = arr[Mesh.ARRAY_INDEX]
	else:
		for i in vs.size():
			ix.append(i)
	var uusi := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if (to_body * vs[ix[t]]).y > y or (to_body * vs[ix[t + 1]]).y > y or (to_body * vs[ix[t + 2]]).y > y:
			uusi.append_array(PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]]))
	return uusi


## Jakaa jokaisen kolmion neljään (reunojen keskipisteet): mallin pisteväli on n. 2 cm, ja laine piirtyisi sillä
## kulmikkaana sahana. Keskipisteen luupainot ovat päiden painojen keskiarvo (suurimmat luita kpl).
static func _tihenna(arr: Array, luita: int) -> Array:
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var bs: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var ts := PackedFloat32Array()
	if arr[Mesh.ARRAY_TANGENT] != null:
		ts = arr[Mesh.ARRAY_TANGENT]
	var ix := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		ix = arr[Mesh.ARRAY_INDEX]
	else:
		for i in vs.size():
			ix.append(i)
	var keski := {}
	var uusi := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		var k := [ix[t], ix[t + 1], ix[t + 2], 0, 0, 0]
		for e in 3:
			var a: int = k[e]
			var b: int = k[(e + 1) % 3]
			var avain := mini(a, b) * 1000000 + maxi(a, b)
			if not keski.has(avain):
				keski[avain] = vs.size()
				vs.append((vs[a] + vs[b]) * 0.5)
				ns.append((ns[a] + ns[b]).normalized())
				uv.append((uv[a] + uv[b]) * 0.5)
				if not ts.is_empty():
					var tg := (Vector3(ts[a * 4], ts[a * 4 + 1], ts[a * 4 + 2]) + Vector3(ts[b * 4], ts[b * 4 + 1], ts[b * 4 + 2])).normalized()
					ts.append_array(PackedFloat32Array([tg.x, tg.y, tg.z, ts[a * 4 + 3]]))
				var paino := {}
				for v: int in [a, b]:
					for j in luita:
						if ws[v * luita + j] > 0.0:
							paino[bs[v * luita + j]] = float(paino.get(bs[v * luita + j], 0.0)) + ws[v * luita + j] * 0.5
				var luut := paino.keys()
				luut.sort_custom(func(x: int, y: int) -> bool: return paino[x] > paino[y])
				var summa := 0.0
				for j in mini(luita, luut.size()):
					summa += paino[luut[j]]
				for j in luita:
					bs.append(luut[j] if j < luut.size() else 0)
					ws.append(paino[luut[j]] / summa if j < luut.size() and summa > 0.0 else 0.0)
			k[3 + e] = keski[avain]
		uusi.append_array(PackedInt32Array([k[0], k[3], k[5], k[3], k[1], k[4], k[5], k[4], k[2], k[3], k[4], k[5]]))
	var out := arr.duplicate()
	for i in range(Mesh.ARRAY_COLOR, Mesh.ARRAY_MAX):
		out[i] = null  # muut kanavat (väri, UV2, omat) eivät ole hiusmalleissa käytössä
	out[Mesh.ARRAY_VERTEX] = vs
	out[Mesh.ARRAY_NORMAL] = ns
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_TANGENT] = ts if not ts.is_empty() else null
	out[Mesh.ARRAY_BONES] = bs
	out[Mesh.ARRAY_WEIGHTS] = ws
	out[Mesh.ARRAY_INDEX] = uusi
	return out


## Osan juuri (yhtenäisten osien haku, polku lyhennetään).
static func _juuri(isa: PackedInt32Array, k: int) -> int:
	while isa[k] != k:
		k = isa[k]
	return k


## Poninhännän osat: häntä (1 = hiuskortti, joka on kokonaan kallon keskikohdan takana; muut osat eli päänmyötäinen tukka
## suortuvineen ulottuvat otsalle asti), solmu (hännän ylimpien 2 cm:n keskipiste, rungon avaruus), jäljelle jäävät
## kolmiot (ix) ja pään luu. Osat yhdistetään pisteiden paikan ja kolmioiden mukaan. Tyhjä, jos häntää ei ole.
static func _hanta(arr: Array, to_body: Transform3D, g: Dictionary, paa: Dictionary) -> Dictionary:
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		ix = arr[Mesh.ARRAY_INDEX]
	else:
		for i in vs.size():
			ix.append(i)
	var paaluu := -1
	for i: int in paa:
		if paa[i]:
			paaluu = i
	var isa := PackedInt32Array()
	isa.resize(vs.size())
	var paikat := {}
	for k in vs.size():
		var pa := Vector3i((vs[k] * 20000.0).round())
		isa[k] = int(paikat.get(pa, k))
		if isa[k] == k:
			paikat[pa] = k
	for t in range(0, ix.size(), 3):
		var a := _juuri(isa, ix[t])
		isa[_juuri(isa, ix[t + 1])] = a
		isa[_juuri(isa, ix[t + 2])] = a
	var etu := {}  # osan juuri -> etummainen z
	for k in vs.size():
		var j := _juuri(isa, k)
		etu[j] = maxf(float(etu.get(j, -INF)), (to_body * vs[k]).z)
	var hanta := PackedByteArray()
	hanta.resize(vs.size())
	var yla := -INF
	for k in vs.size():
		hanta[k] = 1 if float(etu[_juuri(isa, k)]) < float(g.zc) - 0.03 else 0
		if hanta[k] == 1:
			yla = maxf(yla, (to_body * vs[k]).y)
	if paaluu < 0 or yla == -INF:
		return {}
	var solmu := Vector3.ZERO
	var n := 0
	for k in vs.size():
		if hanta[k] == 1 and (to_body * vs[k]).y > yla - 0.02:
			solmu += to_body * vs[k]
			n += 1
	var uusi := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if hanta[ix[t]] == 0 and hanta[ix[t + 1]] == 0 and hanta[ix[t + 2]] == 0:
			uusi.append_array(PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]]))
	return {"hanta": hanta, "yla": yla, "solmu": solmu / n, "ix": uusi, "paaluu": paaluu}


## Kolmio niin päin, että etupuoli on normaalin puolella (Godotissa etupuoli on myötäpäivään: ristitulo normaalia vastaan).
static func _kolmio(ix: PackedInt32Array, vs: PackedVector3Array, ns: PackedVector3Array, a: int, b: int, c: int) -> void:
	if (vs[b] - vs[a]).cross(vs[c] - vs[a]).dot(ns[a] + ns[b] + ns[c]) > 0.0:
		ix.append_array(PackedInt32Array([a, c, b]))
	else:
		ix.append_array(PackedInt32Array([a, b, c]))


## Uudet osat (nuttura, letti) hiusverkon perään: urat = pisteiden urien varjo, vanhoille pisteille 0,5.
static func _kokoa(arr: Array, vs: PackedVector3Array, ns: PackedVector3Array, uv: PackedVector2Array, ts: PackedFloat32Array,
		bs: PackedInt32Array, ws: PackedFloat32Array, urat: PackedColorArray, ix: PackedInt32Array) -> Array:
	var out := arr.duplicate()
	for i in range(Mesh.ARRAY_COLOR, Mesh.ARRAY_MAX):
		out[i] = null
	out[Mesh.ARRAY_VERTEX] = vs
	out[Mesh.ARRAY_NORMAL] = ns
	out[Mesh.ARRAY_COLOR] = urat
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_TANGENT] = ts if not ts.is_empty() else null
	out[Mesh.ARRAY_BONES] = bs
	out[Mesh.ARRAY_WEIGHTS] = ws
	out[Mesh.ARRAY_INDEX] = ix
	return out


## Nuttura poninhännästä: häntä pois, solmuun nouseva suppilo litteäksi päätä vasten ja sen päälle kiepille kierretty
## nuttura (litistetty pallo, jossa on kierteinen ura). Tekstuuri on mallin päänmyötäisestä osasta (hiukset kulkevat
## siinä vaakaan): hiukset kiertävät nutturan ympäri. Nuttura on kiinni pään luussa.
static func _nuttura(arr: Array, luita: int, to_body: Transform3D, g: Dictionary, r: float, paa: Dictionary) -> Array:
	var osat := _hanta(arr, to_body, g, paa)
	if osat.is_empty():
		return arr
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var bs: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var ts := PackedFloat32Array()
	if arr[Mesh.ARRAY_TANGENT] != null:
		ts = arr[Mesh.ARRAY_TANGENT]
	var hanta: PackedByteArray = osat.hanta
	var uusi: PackedInt32Array = osat.ix
	# Päänmyötäinen tukka nousee solmuun suppilona, joka jäisi ilman häntää putkeksi, jonka päässä on reikä: suppilo
	# painetaan tukan pinnan tasoon (h0 = pinnan korkeus solmun ympärillä), ja nuttura peittää sen suun.
	var kallo := Vector3(0.0, float(g.top) - 0.1, float(g.zc))
	var aks := ((osat.solmu as Vector3) - kallo).normalized()
	var ymp := PackedFloat32Array()
	for k in vs.size():
		var o := to_body * vs[k] - kallo
		var h := o.dot(aks)
		var rho := (o - aks * h).length()
		if hanta[k] == 0 and h > 0.0 and rho > 0.018 and rho < 0.034:
			ymp.append(h)
	if ymp.is_empty():
		return arr
	ymp.sort()
	var h0 := ymp[ymp.size() / 2]
	var takaisin := to_body.affine_inverse()
	for k in vs.size():
		var o := to_body * vs[k] - kallo
		var h := o.dot(aks)
		var sivulle := o - aks * h
		if hanta[k] == 1 or h < h0 - 0.004 or sivulle.length() > 0.03:
			continue
		vs[k] = takaisin * (kallo + aks * minf(h, h0) + sivulle)
		ns[k] = (takaisin.basis * (aks + sivulle * 6.0)).normalized()
	var urat := PackedColorArray()
	urat.resize(vs.size())
	urat.fill(Color(0.5, 0.5, 0.5))
	# Nuttura: akseli ulospäin kallosta solmun läpi, litistetty akselin suuntaan ja kolmanneksen upoksissa tukkaan.
	var u := aks.cross(Vector3.RIGHT).normalized()
	var v := aks.cross(u)
	var keski := kallo + aks * (h0 + r * 0.25)
	var ura := func(fi: float, th: float) -> float:  # kierteinen ura (0..1): hiuskiepin kierrokset erottuvat
		var x := wrapf(th + 2.2 * TAU * fi / PI, -PI, PI) / 0.55
		return exp(-x * x) * smoothstep(0.0, 0.5, sin(fi))
	var pinta := func(fi: float, th: float) -> Vector3:
		return keski + (aks * (cos(fi) * 0.66) + (u * cos(th) + v * sin(th)) * sin(fi)) * (r * (1.0 - 0.13 * float(ura.call(fi, th))))
	var renkaat := 20
	var lohkot := 28
	var alku := vs.size()
	for i in renkaat + 1:
		var fi := PI * i / renkaat  # 0 = ulkonapa
		for j in lohkot + 1:
			var th := TAU * j / lohkot
			vs.append(takaisin * (pinta.call(fi, th) as Vector3))
			var no: Vector3 = aks * signf(cos(fi))
			if i > 0 and i < renkaat:
				no = ((pinta.call(fi + 0.04, th) as Vector3) - (pinta.call(fi - 0.04, th) as Vector3)).cross(
						(pinta.call(fi, th + 0.04) as Vector3) - (pinta.call(fi, th - 0.04) as Vector3)).normalized()
				if no.dot((pinta.call(fi, th) as Vector3) - keski) < 0.0:
					no = -no
			ns.append((takaisin.basis * no).normalized())
			urat.append(Color(0.5 - 0.5 * float(ura.call(fi, th)), 0.5, 0.5))
			# Tekstuurin vasemman siiven umpinainen kohta: pituuspiiri edestakaisin (ei saumaa), leveyspiiri poikki hiusten.
			uv.append(Vector2(0.14 + 0.2 * absf(2.0 * j / lohkot - 1.0), 0.17 + 0.2 * i / renkaat))
			if not ts.is_empty():
				var tg := takaisin.basis * (v * cos(th) - u * sin(th))
				ts.append_array(PackedFloat32Array([tg.x, tg.y, tg.z, 1.0]))
			for b in luita:
				bs.append(int(osat.paaluu) if b == 0 else 0)
				ws.append(1.0 if b == 0 else 0.0)
	for i in renkaat:
		for j in lohkot:
			var a := alku + i * (lohkot + 1) + j
			var b := a + lohkot + 1
			_kolmio(uusi, vs, ns, a, a + 1, b)
			_kolmio(uusi, vs, ns, a + 1, b + 1, b)
	return _kokoa(arr, vs, ns, uv, ts, bs, ws, urat, uusi)


## Letti poninhännästä: hännän tilalle kolmen suortuvan palmikko, joka lähtee solmusta takaraivolta ja kulkee hännän
## keskilinjaa selkään. Suortuvan paikka poikkileikkauksessa on x = A sin(t), syvyys = B sin(2t), kolmanneksen
## vaihe-erolla: suortuvat kulkevat vuorotellen toistensa yli. Luupainot ovat hännän omat (keskiarvo 2,5 cm välein), joten
## letti seuraa päätä tyvestä ja selkää latvasta kuten poninhäntä. leveys = letin leveys tyvessä (m).
static func _letti(arr: Array, luita: int, to_body: Transform3D, g: Dictionary, leveys: float, paa: Dictionary) -> Array:
	var osat := _hanta(arr, to_body, g, paa)
	if osat.is_empty():
		return arr
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var bs: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var ts := PackedFloat32Array()
	if arr[Mesh.ARRAY_TANGENT] != null:
		ts = arr[Mesh.ARRAY_TANGENT]
	var hanta: PackedByteArray = osat.hanta
	var uusi: PackedInt32Array = osat.ix
	var solmu: Vector3 = osat.solmu
	var takaisin := to_body.affine_inverse()
	# Hännän keskilinja ja luupainot 2,5 cm korkeusväleissä solmusta alas.
	var vali := 0.025
	var summa := []
	var maara := PackedInt32Array()
	var painot := []
	for k in vs.size():
		if hanta[k] == 0:
			continue
		var p := to_body * vs[k]
		var i := maxi(int((float(osat.yla) - p.y) / vali), 0)
		while summa.size() <= i:
			summa.append(Vector3.ZERO)
			maara.append(0)
			painot.append({})
		summa[i] += p
		maara[i] += 1
		for b in luita:
			var w := ws[k * luita + b]
			if w > 0.0:
				painot[i][bs[k * luita + b]] = float(painot[i].get(bs[k * luita + b], 0.0)) + w
	var linja := PackedVector3Array()
	var lp := []  # luupainot linjan pisteissä (summa 1)
	for i in summa.size():
		if maara[i] < 4:
			continue
		var kp: Vector3 = solmu if linja.is_empty() else summa[i] / maara[i]
		kp.x *= 0.3  # letti roikkuu keskellä
		linja.append(kp)
		var d := {}
		for b: int in painot[i]:
			d[b] = float(painot[i][b]) / maara[i]
		lp.append(d)
	if linja.size() < 4:
		return arr
	var kaari := Curve3D.new()
	for i in linja.size():
		var tv := Vector3.ZERO
		if i > 0 and i < linja.size() - 1:
			tv = (linja[i + 1] - linja[i - 1]) / 6.0
		kaari.add_point(linja[i], -tv, tv)
	var pituus := kaari.get_baked_length()
	var urat := PackedColorArray()
	urat.resize(vs.size())
	urat.fill(Color(0.5, 0.5, 0.5))
	var sidos := 0.86  # tähän asti palmikoitu, sen alla tupsu
	var kierto := 0.082  # yhden suortuvan täysi kierros (m)
	# Suortuvan keskilinja matkalla f (0..1): poikkileikkaus on hännän linjan kehyksessä (sivu = X, syvyys = selästä poispäin).
	var koko := func(f: float) -> float:  # letin leveys matkalla f: kapenee, sidoksessa kuristus, tupsussa levenee
		if f < sidos:
			return leveys * lerpf(1.0, 0.62, f / sidos) * lerpf(0.72, 1.0, smoothstep(0.0, 0.1, f)) * lerpf(1.0, 0.5, smoothstep(sidos - 0.05, sidos, f))
		return leveys * lerpf(0.31, 0.46, smoothstep(sidos, sidos + 0.05, f)) * (1.0 - 0.75 * smoothstep(0.93, 1.0, f))
	var keskus := func(f: float, m: int) -> Vector3:
		var l := clampf(f, 0.0, 1.0) * pituus
		var p := kaari.sample_baked(l, true)
		var suunta := (kaari.sample_baked(minf(l + 0.004, pituus), true) - kaari.sample_baked(maxf(l - 0.004, 0.0), true)).normalized()
		var sivu := (Vector3.RIGHT - suunta * suunta.x).normalized()
		var syvyys := sivu.cross(suunta)
		var w: float = koko.call(f)
		var t := TAU * (l / kierto + m / 3.0)
		var auki := lerpf(1.0, 0.35, smoothstep(sidos - 0.03, sidos + 0.01, f))
		return p + (sivu * (sin(t) * 0.27) + syvyys * (sin(2.0 * t) * 0.17)) * (w * auki)
	var renkaat := 72
	var lohkot := 8
	for m in 3:
		var alku := vs.size()
		for i in renkaat + 1:
			var f := float(i) / renkaat
			var ke: Vector3 = keskus.call(f, m)
			var suunta: Vector3 = ((keskus.call(f + 0.006, m) as Vector3) - (keskus.call(f - 0.006, m) as Vector3)).normalized()
			var sivu := (Vector3.RIGHT - suunta * suunta.x).normalized()
			var syvyys := sivu.cross(suunta)
			var w: float = koko.call(f)
			# Luupainot: linjan kahden lähimmän pisteen välistä (kaaren matka vastaa korkeusväliä riittävän tarkasti).
			var x := f * (lp.size() - 1)
			var i0 := mini(int(x), lp.size() - 2)
			var paino := {}
			for e in 2:
				for b: int in lp[i0 + e]:
					paino[b] = float(paino.get(b, 0.0)) + float(lp[i0 + e][b]) * (x - i0 if e == 1 else 1.0 - (x - i0))
			var luut := paino.keys()
			luut.sort_custom(func(b0: int, b1: int) -> bool: return paino[b0] > paino[b1])
			var ps := 0.0
			for b in mini(luita, luut.size()):
				ps += paino[luut[b]]
			for j in lohkot + 1:
				var th := TAU * j / lohkot
				var pinta := sivu * (cos(th) * 0.27 * w) + syvyys * (sin(th) * 0.21 * w)
				vs.append(takaisin * (ke + pinta))
				ns.append((takaisin.basis * (sivu * (cos(th) / 0.27) + syvyys * (sin(th) / 0.21))).normalized())
				# Suortuvan reunat uppoavat naapurin alle: ne tummuvat, harja jää vaaleaksi.
				urat.append(Color(lerpf(0.0, 0.6, smoothstep(0.1, 0.8, absf(sin(th)))), 0.5, 0.5))
				# Hiukset kulkevat tekstuurissa vaakaan (u): pituussuunta edestakaisin umpinaisessa kohdassa, poikki v.
				uv.append(Vector2(0.14 + 0.2 * pingpong(f * 2.0 + m * 0.3, 1.0), 0.17 + 0.2 * absf(2.0 * j / lohkot - 1.0)))
				if not ts.is_empty():
					var tg := takaisin.basis * suunta
					ts.append_array(PackedFloat32Array([tg.x, tg.y, tg.z, 1.0]))
				for b in luita:
					bs.append(luut[b] if b < luut.size() else 0)
					ws.append(paino[luut[b]] / ps if b < luut.size() and ps > 0.0 else 0.0)
		for i in renkaat:
			for j in lohkot:
				var a := alku + i * (lohkot + 1) + j
				var b := a + lohkot + 1
				_kolmio(uusi, vs, ns, a, a + 1, b)
				_kolmio(uusi, vs, ns, a + 1, b + 1, b)
	return _kokoa(arr, vs, ns, uv, ts, bs, ws, urat, uusi)


## Otsan hiusraja: päälaen etuosa ja ohimot pysyvät päänahassa (0), korvan alapuolella kaikki muotoillaan (1).
static func _etu(p: Vector3, g: Dictionary) -> float:
	var d: float = float(g.top) - p.y
	return 1.0 - (1.0 - smoothstep(0.11, 0.17, d)) * smoothstep(float(g.zc) + 0.015, float(g.zc) + 0.075, p.z)


## Laine paikassa p: x = korkeus (-1..1, painotettu: 0 päälaella), y = sama neljännesjakson päässä (sivuttaisaalto).
## Vaihe vaihtelee pään ympäri, ettei laine ole vaakaraita: suortuvaryhmät aaltoilevat eri tahtiin.
static func _laine(p: Vector3, g: Dictionary, ty: Dictionary) -> Vector2:
	if float(ty.get("laine", 0.0)) <= 0.0:
		return Vector2.ZERO
	var d: float = float(g.top) - p.y
	var alku: float = ty.get("alku", 0.1)
	if ty.get("kaarella", false):  # matka päälaelta kallon pintaa pitkin (säde 10 cm), sen alla pystysuoraan
		d = 0.1 * acos(clampf(_ulos(p, g).y, -1.0, 1.0)) + maxf(d - 0.1, 0.0)
	var wl := smoothstep(alku, alku + 0.08, d) * _etu(p, g)
	var th := atan2(p.x, -(p.z - float(g.zc)))
	var sekaisin: float = ty.get("sekaisin", 1.0)  # 1 = säännöllinen laine, isompi = kiharat eri tahtiin (permanentti)
	var vaihe := TAU * d / float(ty.get("jakso", 0.12)) + sekaisin * (1.8 * sin(2.0 * th + 0.6) + 0.8 * sin(5.0 * th + 2.0))
	if sekaisin > 1.0:
		vaihe += (sekaisin - 1.0) * 1.4 * sin(9.0 * th + 1.3 + 14.0 * d)
	return Vector2(sin(vaihe), cos(vaihe)) * wl


## Suunta ulospäin tukan sisältä: kallon yläosassa säteittäin kallon keskeltä, sen alla vaakasuoraan pystyakselista.
static func _ulos(p: Vector3, g: Dictionary) -> Vector3:
	var o := p - Vector3(0.0, minf(p.y, float(g.top) - 0.1), float(g.zc))
	return o.normalized() if o.length() > 0.001 else Vector3.BACK


## Muotoilun siirtymäkenttä lepoasennossa: paikka p -> muotoiltu paikka. Vain paikan funktio (ks. tiedoston alku).
static func _kentta(p: Vector3, g: Dictionary, ty: Dictionary) -> Vector3:
	var top: float = g.top
	var zc: float = g.zc
	var d := top - p.y  # alaspäin päälaelta
	var o := _ulos(p, g)
	var oh := Vector3(o.x, 0.0, o.z)
	oh = oh.normalized() if oh.length() > 0.001 else Vector3.BACK
	var etu := _etu(p, g)
	var ta: float = ty.get("tuuhea_alku", 0.06)
	var ulos: float = float(ty.get("tuuhea", 0.0)) * smoothstep(ta, ta + 0.1, d) * etu
	ulos += float(ty.get("laki", 0.0)) * (1.0 - smoothstep(0.05, 0.17, d)) * etu
	var la := _laine(p, g, ty)
	ulos += float(ty.get("laine", 0.0)) * la.x
	ulos += float(ty.get("takaa", 0.0)) * (1.0 - smoothstep(zc - 0.06, zc - 0.02, p.z)) * (1.0 - smoothstep(0.13, 0.19, d))
	var lyhenna: float = ty.get("otsa", 1.0)
	if lyhenna < 1.0 and d > 0.06:
		# Otsatukka: kasvojen edessä oleva osa nousee kulmien tasolle ja hieman irti otsasta.
		var ow := (1.0 - smoothstep(0.045, 0.075, absf(p.x))) * smoothstep(zc + 0.035, zc + 0.07, p.z)
		p += Vector3(0.0, (d - 0.06) * (1.0 - lyhenna), 0.004) * ow
	var q := p + o * ulos + Vector3.UP.cross(oh) * (float(ty.get("sivu", 0.0)) * la.y)
	if ty.has("pituus") and ty.has("kaanto"):
		var k := smoothstep(float(ty.pituus) - 0.1, float(ty.pituus), d)
		q += oh * (float(ty.kaanto) * k * k)
	return q
