## Radiostudion osat (Radio Kajaus, kajaus_game.gd): huoneen kuori (reikälevy, akustiikkapaneelit, nauhaikkuna ja torinäkymä,
## kattovalaisimet), tarkkaamon laitteet (levysoittimet, mikseri, kasetti- ja CD-soittimet, studiopuhelin, mikrofoni nivelvarressa,
## kuulokkeet, levykortisto) ja kalusteet (levyhylly, laiteteline, kelanauhuri, juontajan tuoli). Staattiset rakentajat kuten
## sisustus.gd:ssä: juuri lattian tai pöydän tasolla, paikallinen +Z on etupuoli, seinäesineiden takapinta on z = 0.
##
## Esikuvat (Wikimedia Commons, haettu 25.12.2026): "Studio Radio Apollo, NL-HlmNHA 5400464896" (paikallisradio n. 1980: valkoinen
## laminaattipöytä, upotetut levysoittimet, musta mikseri VU-mittareineen, kasettidekit, kelanauha, akustiikkalevyseinät),
## "Alltid-Klassisk studio 1997" (norjalainen paikallisradio: sälekaihtimet, mikrofoni nivelvarressa, seinään teipatut paperit,
## päällekkäin pinotut soittimet, kuulokkeiden kierrejohto, pyökkireunainen pöytä), "Kari somerjoki b1984" (Yle 1984: puhelin ja
## mikrofonit varsissa) ja "John Robins in Peelstar Studio" (levyhyllyt seinällä, kangasverhoiltu toimistotuoli). Radio Kajauksen
## omasta studiosta ei löytynyt kuvaa: huone on 90-luvun paikallisradion yleiskuva, ja torin talot ovat kajaani.gd:n
## Raatihuoneentorin esikuvien mukaan (Engelin raatihuone 1831, 70-luvun liiketalot, rapattu kerrostalo).
##
## Kerrokset: studio on pelissä kaukana origosta (KAJAUS_POS), jossa liukuluvun tarkkuus on 2–4 mm. Pystypinnoilla päällekkäiset
## osat ovat siksi vähintään 5 mm irti toisistaan; vaakapinnoilla (y) tarkkuus riittää ohuempiinkin kerroksiin.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")

const MAA := -4.3  # torin pinta studion lattiasta (studio on talon toisessa kerroksessa)
const EI_VARJOA := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Reikälevy (akustiikkalevy katossa ja seinässä): levyt jako-välein, reiät vali-välein, saumat ja reunakaista ilman reikiä.
## Reiät suodatetaan fwidth:llä: kaukaa ne sulavat keskisävyyn eivätkä väreile. ofs = paikka huoneessa (S.pinta asettaa).
const LEVY_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec4 vari : source_color = vec4(0.84, 0.82, 0.74, 1.0);
uniform vec4 reika : source_color = vec4(0.1, 0.09, 0.08, 1.0);
uniform float jako = 0.6;
uniform float vali = 0.03;
uniform float sade = 0.2;
uniform vec3 ofs = vec3(0.0);
varying vec3 lp;
varying vec3 ln;
float h21(vec2 p) {
	vec2 q = fract(p * vec2(123.34, 456.21));
	q += dot(q, q + 45.32);
	return fract(q.x * q.y);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	lp = VERTEX + ofs;
	ln = NORMAL;
}
void fragment() {
	vec2 uv = abs(ln.y) > 0.5 ? lp.xz : (abs(ln.x) > 0.5 ? lp.zy : lp.xy);
	vec2 t = uv / jako;
	vec2 tf = fract(t);
	float reuna = min(min(tf.x, 1.0 - tf.x), min(tf.y, 1.0 - tf.y)) * jako;
	vec3 col = vari.rgb * (0.93 + 0.09 * vn(uv * 5.0)) * (0.96 + 0.06 * h21(floor(t)));
	vec2 g = uv / vali;
	float w = max(fwidth(g.x), fwidth(g.y));
	float r = length(fract(g) - 0.5);
	float hole = 1.0 - smoothstep(sade - w, sade + w, r);
	hole = mix(hole, 3.14159 * sade * sade, clamp(w * 1.5 - 0.25, 0.0, 1.0));
	hole *= smoothstep(vali * 0.6, vali * 0.9, reuna);
	col = mix(col, reika.rgb, hole);
	float sw = max(fwidth(t.x), fwidth(t.y)) * jako;
	col *= mix(0.55, 1.0, smoothstep(0.003, 0.006 + sw, reuna));
	ALBEDO = col;
	ROUGHNESS = 0.92;
}
"""

static var _levy_shader: Shader
static var _muovit := {}
static var _valo: StandardMaterial3D
static var _prismat := {}


## Matta muovi, laminaatti tai maalattu pelti (ei emalin kiiltoa).
static func muovi(c: Color, karheus := 0.55, metalli := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [c.to_html(), karheus, metalli]
	if not _muovit.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = karheus
		m.metallic = metalli
		_muovit[key] = m
	return _muovit[key]


## Valaisematon verteksivärimateriaali: merkkivalot, näytöt ja ikkunan takainen maisema (Era.valmis(..., valo_mat())).
static func valo_mat() -> StandardMaterial3D:
	if _valo == null:
		_valo = StandardMaterial3D.new()
		_valo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_valo.vertex_color_use_as_albedo = true
		_valo.vertex_color_is_srgb = true
	return _valo


static func levy_mat(vari: Color, reika := Color(0.1, 0.09, 0.08), jako := 0.6, vali := 0.03, sade := 0.16) -> ShaderMaterial:
	if _levy_shader == null:
		_levy_shader = Shader.new()
		_levy_shader.code = LEVY_SHADER
	var m := ShaderMaterial.new()
	m.shader = _levy_shader
	m.set_shader_parameter("vari", vari)
	m.set_shader_parameter("reika", reika)
	m.set_shader_parameter("jako", jako)
	m.set_shader_parameter("vali", vali)
	m.set_shader_parameter("sade", sade)
	return m


static func _prisma(koko: Vector3, karki := 0.5) -> PrismMesh:
	var key := "%.3f,%.3f,%.3f,%.2f" % [koko.x, koko.y, koko.z, karki]
	if not _prismat.has(key):
		var m := PrismMesh.new()
		m.size = koko
		m.left_to_right = karki
		_prismat[key] = m
	return _prismat[key]


# --- Huoneen kuori --------------------------------------------------------------------------------------------------

## Upotettava loisteputkivalaisin alakaton levyruutuun (juuri katon pinnassa keskellä, valaisin 4 cm alaspäin): valkoinen kehys,
## heijastinpohja, putket ja häikäisysuojan ristikko. Ei heitä varjoa (valo tulee huoneen yleisvalosta).
static func kattovalaisin(pituus := 1.2, lev := 0.6) -> Node3D:
	var n := Node3D.new()
	n.name = "Kattovalaisin"
	var v := K.emali(Color(0.93, 0.93, 0.9))
	S.laatikko(n, Vector3(pituus - 0.03, 0.004, lev - 0.03), Vector3(0, -0.004, 0), K.hehku(Color(1.0, 0.99, 0.94), 0.9))
	for sz: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(pituus, 0.04, 0.02), Vector3(0, -0.02, sz * (lev / 2.0 - 0.01)), v)
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.02, 0.04, lev - 0.04), Vector3(sx * (pituus / 2.0 - 0.01), -0.02, 0), v)
	var putkia := 2 if lev < 0.45 else 3
	for i in putkia:
		var z := (i - (putkia - 1) / 2.0) * lev / putkia
		S.osa(n, B.cyl(0.013, 0.013, pituus - 0.08, 10), Vector3(0, -0.02, z), K.hehku(Color(1.0, 0.98, 0.92), 2.2), Vector3(0, 0, 90))
	var e := S.Era.new()
	var kpl := maxi(2, int(pituus / 0.075))
	for i in range(1, kpl):
		e.laatikko(Vector3(0.003, 0.022, lev - 0.04), Vector3(-pituus / 2.0 + i * pituus / kpl, -0.039, 0), Color(0.86, 0.86, 0.83))
	for i in range(1, putkia * 2):
		e.laatikko(Vector3(pituus - 0.04, 0.022, 0.003), Vector3(0, -0.039, -lev / 2.0 + i * lev / (putkia * 2.0)), Color(0.86, 0.86, 0.83))
	e.valmis(n, "Ristikko")
	for g in n.get_children():
		(g as GeometryInstance3D).cast_shadow = EI_VARJOA
	return n


## Nauhaikkuna aukkoon w x h (juuri aukon keskellä alareunassa seinän sisäpinnalla, +Z huoneeseen): tumma alumiinikarmi seinän
## ulkoreunassa (talon toisen kerroksen tumma ikkunavyö), ruutuja-määrä laseja, valkoiset smyygilaudat ja ikkunalauta sekä
## sälekaihtimet (kaihtimet[i] = kuinka paljon alhaalla metreinä, 0 = ei kaihdinta). Maisema lasin takana rakennetaan erikseen (tori).
static func nauhaikkuna(w: float, h: float, ruutuja: int, kaihtimet: Array) -> Node3D:
	var n := Node3D.new()
	n.name = "Nauhaikkuna"
	var km := muovi(Color(0.17, 0.15, 0.13), 0.45, 0.4)
	var k := 0.05
	var kz := -S.T + 0.035  # karmin keskilinja, karmin sisäpinta z = -T + 0,07
	S.laatikko(n, Vector3(w, k, 0.07), Vector3(0, h - k / 2.0, kz), km)
	S.laatikko(n, Vector3(w, k, 0.07), Vector3(0, k / 2.0, kz), km)
	var rw := w / ruutuja
	for i in ruutuja + 1:
		var reunassa := i == 0 or i == ruutuja
		var x := clampf(-w / 2.0 + i * rw, -w / 2.0 + k / 2.0, w / 2.0 - k / 2.0)
		S.laatikko(n, Vector3(k if reunassa else 0.06, h - 2.0 * k, 0.07), Vector3(x, h / 2.0, kz), km)
	var lasi := S.laatikko(n, Vector3(w - 2.0 * k, h - 2.0 * k, 0.008), Vector3(0, h / 2.0, kz), K.lasi(Color(0.8, 0.88, 0.95), 0.1))
	lasi.cast_shadow = EI_VARJOA
	# Smyygilaudat peittävät seinän leikkauspinnat; ikkunalauta ulottuu 18 cm huoneeseen, etureunassa pyöristys
	var lm := K.emali(Color(0.9, 0.89, 0.85))
	var sz := (-S.T + 0.07) / 2.0
	S.laatikko(n, Vector3(w - 0.016, 0.008, S.T - 0.07), Vector3(0, h - 0.004, sz), lm)
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.008, h - 0.012, S.T - 0.07), Vector3(sx * (w / 2.0 - 0.004), h / 2.0 + 0.006, sz), lm)
	S.laatikko(n, Vector3(w + 0.12, 0.03, S.T - 0.07 + 0.18), Vector3(0, -0.003, (-S.T + 0.07 + 0.18) / 2.0), lm)
	S.osa(n, B.cyl(0.015, 0.015, w + 0.12, 10), Vector3(0, -0.003, 0.18), lm, Vector3(0, 0, 90))
	for i in ruutuja:
		var alas: float = kaihtimet[i] if i < kaihtimet.size() else 0.0
		if alas > 0.05:
			var kh := S.salekaihdin(rw - 0.1, alas)
			kh.position = Vector3(-w / 2.0 + (i + 0.5) * rw, h - k - 0.002, -S.T + 0.07)
			n.add_child(kh)
	return n


## Akustiikkapaneeli seinään (takapinta z = 0, juuri paneelin keskellä): pyökkikehys, tweed-kangas ja pystyrimat.
static func rimapaneeli(koko: Vector2, kc := Color(0.2, 0.25, 0.33), pv := Color(0.66, 0.5, 0.3)) -> Node3D:
	var n := Node3D.new()
	n.name = "Akustiikkapaneeli"
	S.laatikko(n, Vector3(koko.x - 0.04, koko.y - 0.04, 0.04), Vector3(0, 0, 0.02), K.kangas(kc, 0, kc.lightened(0.25), kc.darkened(0.35), 0.035))
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.03, koko.y, 0.055), Vector3(sx * (koko.x / 2.0 - 0.015), 0, 0.0275), pv)
		S.puu(n, Vector3(koko.x - 0.06, 0.03, 0.055), Vector3(0, sx * (koko.y / 2.0 - 0.015), 0.0275), pv)
	var kpl := maxi(2, int((koko.x - 0.1) / 0.115))
	for i in kpl:
		S.puu(n, Vector3(0.036, koko.y - 0.06, 0.018), Vector3(-koko.x / 2.0 + 0.05 + (i + 0.5) * (koko.x - 0.1) / kpl, 0, 0.049), pv.lightened(0.06))
	return n


## Kiilavaahtomuovi seinään (takapinta z = 0, juuri keskellä): ruudut vuorotellen pysty- ja vaakakiiloin.
static func vaahtopaneeli(koko: Vector2, ruutu := 0.26) -> Node3D:
	var n := Node3D.new()
	n.name = "Vaahtomuovi"
	var nx := maxi(1, roundi(koko.x / ruutu))
	var ny := maxi(1, roundi(koko.y / ruutu))
	var rw := koko.x / nx
	var rh := koko.y / ny
	var e := S.Era.new()
	e.laatikko(Vector3(koko.x, koko.y, 0.02), Vector3(0, 0, 0.01), Color(0.12, 0.12, 0.14))
	# Prisman kolmio on paikallisessa XY-tasossa (kärki +Y) ja pituus Z: kärki käännetään seinästä ulos (+Z).
	var pysty := Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))  # harja pystyssä
	var vaaka := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))  # harja vaakasuorassa
	for i in nx:
		for j in ny:
			var c := Vector3(-koko.x / 2.0 + (i + 0.5) * rw, -koko.y / 2.0 + (j + 0.5) * rh, 0.045)
			var sav := Color(0.17, 0.17, 0.19).lerp(Color(0.23, 0.23, 0.26), float((i * 3 + j * 5) % 4) / 3.0)
			for q in 4:
				var o := (q - 1.5) / 4.0
				if (i + j) % 2 == 0:
					e.b.add(_prisma(Vector3(rw / 4.0, 0.05, rh - 0.006)), Transform3D(pysty, c + Vector3(o * rw, 0, 0)), sav)
				else:
					e.b.add(_prisma(Vector3(rh / 4.0, 0.05, rw - 0.006)), Transform3D(vaaka, c + Vector3(0, o * rh, 0)), sav)
	e.valmis(n, "Kiilat")
	return n


# --- Torinäkymä ikkunan takana --------------------------------------------------------------------------------------

## Raatihuoneentori ikkunan takana oikeassa mittakaavassa (studio on toisessa kerroksessa, maa MAA-tasolla): kivetty tori,
## sen takana katu ja talorivi (keltainen puinen raatihuone kellotorneineen, rapattu kerrostalo, 70-luvun liiketalo nauhaikkunoin),
## puut, valaisinpylväät, torikojut, taivas ja pilvet. x0 = ulkoseinän ulkopinta, näkymä avautuu suuntaan -X. Kaikki on
## valaisematonta (huoneen valot ja varjot eivät vaikuta) yhdessä verkossa, eikä mikään heitä varjoa.
static func tori(p: Node3D, x0: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Tori"
	p.add_child(n)
	var e := S.Era.new()
	e.laatikko(Vector3(170, 0.2, 300), Vector3(x0 - 86.0, MAA - 0.1, -20), Color(0.64, 0.62, 0.58))
	for i in 11:  # leveät graniittiraidat: kapeat viivat välkkyisivät kaukaa
		e.laatikko(Vector3(40.0, 0.06, 1.1), Vector3(x0 - 21.0, MAA, -54.0 + i * 9.0), Color(0.73, 0.71, 0.67))
	for i in 4:
		e.laatikko(Vector3(1.1, 0.06, 100.0), Vector3(x0 - 4.0 - i * 11.0, MAA, -9.0), Color(0.73, 0.71, 0.67))
	e.laatikko(Vector3(9.0, 0.08, 300), Vector3(x0 - 46.0, MAA, -20), Color(0.37, 0.37, 0.39))  # katu talorivin edessä
	e.laatikko(Vector3(2.4, 0.14, 300), Vector3(x0 - 51.6, MAA, -20), Color(0.7, 0.69, 0.66))  # jalkakäytävä
	var fx := x0 - 53.0  # talorivin julkisivulinja
	# Raatihuone: matala keltainen puutalo, valkoiset nurkkalaudat ja ikkunanpuitteet, aumakatto ja kellotorni
	_talo(e, fx, -17.0, 9.0, 5.4, Color(0.9, 0.76, 0.4), {"krs": 1, "jako": 2.6, "ik": Vector2(1.1, 2.3), "katto": 1, "katto_h": 3.4,
		"katto_c": Color(0.27, 0.28, 0.3), "syv": 11.0, "sokkeli": Color(0.55, 0.54, 0.52)})
	for z: float in [-17.0, -9.3, 1.3, 9.0]:  # valkoiset pilasterit
		e.laatikko(Vector3(0.3, 5.0, 0.5), Vector3(fx + 0.15, MAA + 2.9, z), Color(0.96, 0.95, 0.9))
	e.laatikko(Vector3(0.3, 0.45, 26.4), Vector3(fx + 0.15, MAA + 5.3, -4.0), Color(0.96, 0.95, 0.9))  # räystäslista
	e.laatikko(Vector3(0.5, 3.0, 1.5), Vector3(fx + 0.2, MAA + 1.9, -4.0), Color(0.34, 0.24, 0.16))  # pääovi
	e.laatikko(Vector3(1.6, 0.4, 3.4), Vector3(fx + 0.9, MAA + 0.2, -4.0), Color(0.6, 0.59, 0.56))  # portaat
	var ty := MAA + 5.4 + 3.4
	e.laatikko(Vector3(4.2, 5.0, 4.2), Vector3(fx - 5.5, ty + 0.8, -4.0), Color(0.9, 0.76, 0.4))  # torni harjan päällä
	for sz: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.3, 5.0, 0.3), Vector3(fx - 3.35, ty + 0.8, -4.0 + sz * 2.1), Color(0.96, 0.95, 0.9))
	e.laatikko(Vector3(4.7, 0.35, 4.7), Vector3(fx - 5.5, ty + 3.45, -4.0), Color(0.96, 0.95, 0.9))
	e.lierio(0.95, 0.95, 0.3, Vector3(fx - 3.3, ty + 1.7, -4.0), Color(0.97, 0.96, 0.92), Vector3(0, 0, 90), 20)  # kellotaulu
	e.laatikko(Vector3(0.2, 0.75, 0.12), Vector3(fx - 3.05, ty + 2.0, -4.0), Color(0.1, 0.1, 0.1))
	e.laatikko(Vector3(0.2, 0.12, 0.55), Vector3(fx - 3.05, ty + 1.7, -3.75), Color(0.1, 0.1, 0.1))
	e.pallo(2.6, Vector3(fx - 5.5, ty + 3.6, -4.0), Color(0.14, 0.14, 0.16), Vector3(1.0, 0.75, 1.0))  # musta kellokatto
	e.lierio(0.05, 0.14, 3.4, Vector3(fx - 5.5, ty + 6.8, -4.0), Color(0.14, 0.14, 0.16), Vector3.ZERO, 6)
	e.pallo(0.3, Vector3(fx - 5.5, ty + 8.4, -4.0), Color(0.85, 0.7, 0.25))
	# Lippu raatihuoneen edessä
	e.lierio(0.07, 0.09, 10.0, Vector3(fx + 4.0, MAA + 5.0, -14.0), Color(0.95, 0.95, 0.93), Vector3.ZERO, 6)
	e.laatikko(Vector3(0.06, 1.6, 2.6), Vector3(fx + 4.0, MAA + 9.0, -15.4), Color(0.97, 0.97, 0.96))
	e.laatikko(Vector3(0.1, 0.44, 2.6), Vector3(fx + 4.06, MAA + 9.0, -15.4), Color(0.1, 0.25, 0.6))
	e.laatikko(Vector3(0.1, 1.6, 0.44), Vector3(fx + 4.06, MAA + 9.0, -14.95), Color(0.1, 0.25, 0.6))
	# Vasemmalla (+Z) rapattu nelikerroksinen kerrostalo, punainen harjakatto ja kivijalan liikkeet
	_talo(e, fx, 12.0, 37.0, 14.0, Color(0.87, 0.8, 0.66), {"krs": 3, "jako": 3.1, "ala": 3.8, "katto": 1, "katto_h": 2.8,
		"katto_c": Color(0.63, 0.22, 0.15), "markiisi": Color(0.75, 0.2, 0.15)})
	_talo(e, fx - 1.0, 39.0, 70.0, 10.5, Color(0.67, 0.43, 0.31), {"krs": 3, "jako": 2.8, "katto_c": Color(0.2, 0.2, 0.22)})
	# Oikealla (-Z) 70-luvun liiketalo: vaaleat betoninauhat ja tummat ikkunanauhat, tasakatto
	_talo(e, fx, -45.0, -20.0, 11.6, Color(0.82, 0.81, 0.76), {"krs": 3, "ala": 3.5, "nauha": true, "jako": 2.5,
		"katto_c": Color(0.25, 0.25, 0.27), "markiisi": Color(0.2, 0.2, 0.22)})
	_talo(e, fx + 1.0, -78.0, -48.0, 7.6, Color(0.86, 0.79, 0.56), {"krs": 2, "jako": 3.0, "katto_c": Color(0.3, 0.3, 0.32)})
	_talo(e, fx, -125.0, -81.0, 16.5, Color(0.76, 0.75, 0.72), {"krs": 5, "jako": 3.2, "katto_c": Color(0.3, 0.3, 0.32)})
	# Taempana utuiset korttelit ja metsänreuna
	for i in 9:
		var hz := -140.0 + i * 31.0
		e.laatikko(Vector3(14.0, 13.0 + float((i * 7) % 5) * 2.4, 22.0), Vector3(fx - 42.0, MAA + 6.5 + float((i * 7) % 5) * 1.2, hz), Color(0.68, 0.72, 0.76).lerp(Color(0.74, 0.74, 0.72), float(i % 3) / 2.0))
	e.laatikko(Vector3(6.0, 15.0, 420.0), Vector3(fx - 78.0, MAA + 7.5, -20.0), Color(0.44, 0.54, 0.5))
	for i in 26:
		e.pallo(7.0, Vector3(fx - 76.0, MAA + 14.5 + float((i * 5) % 4), -220.0 + i * 16.5), Color(0.4, 0.52, 0.46).lerp(Color(0.47, 0.57, 0.5), float(i % 3) / 2.0), Vector3(0.6, 0.8, 1.5))
	# Puut, valaisimet, kojut ja autot
	# Lähimmät puut ovat 17 m päässä ja ikkunan sivuilla, ja raatihuoneen ovi ja torni jäävät näkyviin puiden väliin.
	var puut := [[-17.0, -15.0, 8.0], [-18.0, 13.0, 8.5], [-25.0, -25.0, 10.0], [-30.0, 19.0, 9.5], [-39.5, -10.5, 8.5], [-39.5, 2.5, 8.5],
		[-39.0, -33.0, 10.0], [-38.0, 25.0, 10.0], [-17.0, -34.0, 9.0], [-22.0, 33.0, 10.5], [-40.0, -58.0, 10.5], [-18.0, -52.0, 9.0],
		[-40.0, 47.0, 10.0]]
	for i in puut.size():
		_puu(e, Vector3(x0 + puut[i][0], MAA, puut[i][1]), puut[i][2], i)
	for q: Array in [[-20.0, -14.0], [-20.0, 13.0], [-41.0, -15.0], [-41.0, 11.0], [-41.0, -42.0], [-20.0, -40.0]]:
		var lp := Vector3(x0 + q[0], MAA, q[1])
		e.lierio(0.06, 0.09, 6.0, lp + Vector3(0, 3.0, 0), Color(0.2, 0.25, 0.22), Vector3.ZERO, 6)
		e.laatikko(Vector3(1.4, 0.1, 0.1), lp + Vector3(0.6, 6.0, 0), Color(0.2, 0.25, 0.22))
		e.laatikko(Vector3(0.6, 0.16, 0.3), lp + Vector3(1.2, 5.9, 0), Color(0.93, 0.93, 0.88))
	var raidat := [[Color(0.92, 0.5, 0.12), Color(0.97, 0.96, 0.92)], [Color(0.2, 0.5, 0.3), Color(0.97, 0.96, 0.92)], [Color(0.75, 0.16, 0.14), Color(0.97, 0.96, 0.92)]]
	var kojut := [[-23.0, -4.0], [-26.5, 2.5], [-22.0, 20.0]]
	for i in kojut.size():
		var kp := Vector3(x0 + kojut[i][0], MAA, kojut[i][1])
		e.laatikko(Vector3(1.4, 0.9, 3.0), kp + Vector3(0, 0.45, 0), Color(0.55, 0.42, 0.28))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				e.laatikko(Vector3(0.08, 2.3, 0.08), kp + Vector3(sx * 0.9, 1.15, sz * 1.6), Color(0.85, 0.85, 0.82))
		for s in 6:
			e.laatikko(Vector3(2.6, 0.1, 0.6), kp + Vector3(0, 2.4, -1.5 + s * 0.6), raidat[i][s % 2], Vector3(0, 0, -10))
	var autot := [[-30.0, Color(0.7, 0.12, 0.1)], [-17.0, Color(0.92, 0.92, 0.9)], [-1.0, Color(0.15, 0.25, 0.5)], [11.0, Color(0.78, 0.7, 0.5)],
		[25.0, Color(0.2, 0.4, 0.28)], [-36.0, Color(0.85, 0.85, 0.85)]]
	for a: Array in autot:
		var ap := Vector3(x0 - 43.0, MAA, a[0])
		e.laatikko(Vector3(1.7, 0.7, 4.2), ap + Vector3(0, 0.65, 0), a[1])
		e.laatikko(Vector3(1.5, 0.55, 2.2), ap + Vector3(0, 1.25, -0.2), Color(0.18, 0.22, 0.27))
		e.laatikko(Vector3(1.56, 0.1, 2.3), ap + Vector3(0, 1.57, -0.2), a[1])
		e.laatikko(Vector3(1.76, 0.5, 3.4), ap + Vector3(0, 0.3, 0), Color(0.08, 0.08, 0.09))
	# Pilvet: litteitä vaaleita möykkyjä taivaan edessä
	var pilvet := [[-150.0, 52.0, -120.0, 26.0], [-160.0, 70.0, -30.0, 30.0], [-150.0, 44.0, 40.0, 22.0], [-140.0, 62.0, 110.0, 28.0],
		[-110.0, 80.0, -200.0, 30.0], [-165.0, 38.0, -75.0, 18.0], [-120.0, 90.0, 170.0, 30.0]]
	for c: Array in pilvet:
		var cp := Vector3(x0 + c[0], MAA + c[1], c[2])
		var r: float = c[3]
		e.pallo(r, cp, Color(0.96, 0.96, 0.95), Vector3(0.5, 0.3, 1.0))
		e.pallo(r * 0.7, cp + Vector3(2.0, r * 0.13, r * 0.55), Color(0.99, 0.99, 0.98), Vector3(0.5, 0.36, 1.0))
		e.pallo(r * 0.62, cp + Vector3(2.0, r * 0.08, -r * 0.6), Color(0.98, 0.98, 0.97), Vector3(0.5, 0.32, 1.0))
		e.pallo(r * 0.8, cp + Vector3(-2.0, -r * 0.1, r * 0.1), Color(0.87, 0.89, 0.92), Vector3(0.5, 0.22, 1.1))
	var talot := e.valmis(n, "Talot", valo_mat())
	talot.cast_shadow = EI_VARJOA
	# Taivas: kaari näkymän takana, vaalea horisontti ja sininen laki (verteksivärit)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var korkeudet := [MAA - 6.0, MAA + 14.0, MAA + 60.0, MAA + 190.0]
	var varit := [Color(0.86, 0.9, 0.93), Color(0.8, 0.88, 0.95), Color(0.55, 0.74, 0.93), Color(0.3, 0.52, 0.85)]
	var kesk := Vector3(x0, 0, -20.0)
	var askelia := 24
	for i in askelia:
		var a0 := deg_to_rad(-112.0 + 224.0 * i / askelia)
		var a1 := deg_to_rad(-112.0 + 224.0 * (i + 1) / askelia)
		for j in 3:
			var q: Array[Vector3] = []
			for w: Array in [[a0, j], [a1, j], [a1, j + 1], [a0, j + 1]]:
				q.append(kesk + Vector3(-cos(w[0]) * 260.0, korkeudet[w[1]], sin(w[0]) * 260.0))
			var cols := [varit[j], varit[j], varit[j + 1], varit[j + 1]]
			for t: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(cols[t])
				st.add_vertex(q[t])
	var taivas := MeshInstance3D.new()
	taivas.name = "Taivas"
	taivas.mesh = st.commit()
	var tm := valo_mat().duplicate() as StandardMaterial3D
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	taivas.material_override = tm
	taivas.cast_shadow = EI_VARJOA
	n.add_child(taivas)
	return n


## Talo torin laidalla: julkisivu tasossa x (katsoo +X eli studion ikkunaan), pääty z0..z1, korkeus h maasta. o: "syv" (runko
## taaksepäin), "krs" (ikkunakerrokset), "jako" (ikkunaväli), "ik" (ikkunan koko), "ala" (kivijalan liiketilan korkeus), "nauha"
## (nauhaikkunat), "katto" (0 tasakatto, 1 harjakatto), "katto_h", "katto_c", "markiisi" (liikkeiden otsalaudan väri), "sokkeli".
static func _talo(e: S.Era, x: float, z0: float, z1: float, h: float, seina: Color, o := {}) -> void:
	var syv: float = o.get("syv", 13.0)
	var zc := (z0 + z1) / 2.0
	var lev := z1 - z0
	var lasi := Color(0.2, 0.26, 0.34)
	var puite := Color(0.95, 0.94, 0.9)
	e.laatikko(Vector3(syv, h, lev), Vector3(x - syv / 2.0, MAA + h / 2.0, zc), seina)
	if o.has("sokkeli"):
		e.laatikko(Vector3(0.2, 0.8, lev + 0.2), Vector3(x + 0.1, MAA + 0.4, zc), o.sokkeli)
	var ala: float = o.get("ala", 0.0)
	if ala > 0.0:  # näyteikkunat ja otsalauta (ei tekstejä)
		e.laatikko(Vector3(0.2, ala - 1.3, lev - 1.6), Vector3(x + 0.1, MAA + 0.5 + (ala - 1.3) / 2.0, zc), lasi.darkened(0.15))
		var osia := maxi(2, int(lev / 5.0))
		for i in osia + 1:
			e.laatikko(Vector3(0.36, ala - 1.3, 0.5), Vector3(x + 0.18, MAA + 0.5 + (ala - 1.3) / 2.0, z0 + 0.8 + i * (lev - 1.6) / osia), seina.darkened(0.12))
		e.laatikko(Vector3(0.5, 0.75, lev - 0.6), Vector3(x + 0.25, MAA + ala - 0.42, zc), o.get("markiisi", Color(0.2, 0.2, 0.22)))
	var krs: int = o.get("krs", 3)
	var kh := (h - ala - 0.5) / krs
	var jako: float = o.get("jako", 2.8)
	var ik: Vector2 = o.get("ik", Vector2(jako * 0.5, kh * 0.52))
	var kpl := maxi(1, int((lev - 1.0) / jako))
	for k in krs:
		var y := MAA + ala + 0.25 + (k + 0.5) * kh
		if o.get("nauha", false):
			e.laatikko(Vector3(0.2, kh * 0.5, lev - 0.8), Vector3(x + 0.1, y, zc), lasi)
			for i in kpl + 1:
				e.laatikko(Vector3(0.34, kh * 0.5, 0.14), Vector3(x + 0.17, y, z0 + 0.4 + i * (lev - 0.8) / kpl), Color(0.14, 0.14, 0.16))
		else:
			for i in kpl:
				var z := z0 + (lev - kpl * jako) / 2.0 + (i + 0.5) * jako
				e.laatikko(Vector3(0.2, ik.y + 0.3, ik.x + 0.3), Vector3(x + 0.1, y, z), puite)
				e.laatikko(Vector3(0.36, ik.y, ik.x), Vector3(x + 0.18, y, z), lasi)
				e.laatikko(Vector3(0.5, ik.y, 0.1), Vector3(x + 0.25, y, z), puite)
	var kc: Color = o.get("katto_c", Color(0.25, 0.25, 0.27))
	if o.get("katto", 0) == 1:
		var rh: float = o.get("katto_h", 3.0)
		e.b.add(_prisma(Vector3(syv + 1.0, rh, lev + 0.8)), Transform3D(Basis.IDENTITY, Vector3(x - syv / 2.0, MAA + h + rh / 2.0, zc)), kc)
	else:
		e.laatikko(Vector3(syv + 0.4, 0.5, lev + 0.4), Vector3(x - syv / 2.0, MAA + h + 0.1, zc), kc)


## Lehtipuu torilla: runko ja latvus muutamasta pallosta (valoisa puoli ylhäällä).
static func _puu(e: S.Era, pos: Vector3, h: float, siemen: int) -> void:
	var koivu := siemen % 3 == 0
	e.lierio(0.14, 0.24, h * 0.5, pos + Vector3(0, h * 0.25, 0), Color(0.9, 0.9, 0.86) if koivu else Color(0.36, 0.28, 0.2), Vector3.ZERO, 6)
	var r := h * 0.27
	var vihreat := [Color(0.22, 0.4, 0.2), Color(0.3, 0.5, 0.24), Color(0.4, 0.59, 0.29)]
	e.pallo(r, pos + Vector3(0, h * 0.6, 0), vihreat[0], Vector3(1.0, 1.05, 1.0))
	e.pallo(r * 0.8, pos + Vector3(0.5, h * 0.68, r * 0.55), vihreat[1])
	e.pallo(r * 0.78, pos + Vector3(0.4, h * 0.7, -r * 0.5), vihreat[1])
	e.pallo(r * 0.7, pos + Vector3(0.9, h * 0.82, r * 0.1 * float(siemen % 3 - 1)), vihreat[2], Vector3(1.0, 0.9, 1.0))


# --- Tarkkaamon laitteet --------------------------------------------------------------------------------------------

## Levysoitin (juuri pöydän pinnalla rungon keskellä, +Z = etureuna, runko 0,45 x 0,10 x 0,36). Lautanen ja levy ovat kohdassa
## x -0,05 ja äänivarren nivel kohdassa (0,16, 0,13, -0,12), kuten pelin animaatio olettaa. Meta "levy" = pyörivä levy (Node3D, sen
## meta "label" = etiketti, jonka värin peli vaihtaa) ja "varsi" = äänivarsi (peli kääntää rotation.y).
## Varsi on peilatun solmun (scale.x = -1) alla: peli kääntää vartta positiiviseen kulmaan (28–42°), mutta oikeakätinen varsi
## kääntyy levylle ylhäältä katsoen myötäpäivään eli negatiiviseen kulmaan. Peilaus kääntää suunnan, joten neula kulkee urassa
## säteeltä 0,13 säteelle 0,076 m eikä käänny levyn ohi. Varsi itse on symmetrinen, joten peilaus ei näy.
static func levysoitin() -> Node3D:
	var n := Node3D.new()
	n.name = "Levysoitin"
	var runko := muovi(Color(0.56, 0.57, 0.6), 0.38, 0.55)
	var musta := muovi(Color(0.07, 0.07, 0.08), 0.6)
	var alu := K.rosteri(Color(0.76, 0.77, 0.79))
	S.laatikko(n, Vector3(0.45, 0.022, 0.36), Vector3(0, 0.023, 0), musta)
	S.laatikko(n, Vector3(0.45, 0.069, 0.36), Vector3(0, 0.0685, 0), runko)  # yläpinta y 0,103
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			S.osa(n, B.cyl(0.028, 0.03, 0.012, 14), Vector3(sx * 0.185, 0.006, sz * 0.14), musta)
	var lx := -0.05
	S.osa(n, B.cyl(0.155, 0.157, 0.014, 48), Vector3(lx, 0.11, 0), alu)  # lautasen kehä
	S.osa(n, B.cyl(0.15, 0.155, 0.006, 48), Vector3(lx, 0.12, 0), alu)
	S.osa(n, B.cyl(0.146, 0.146, 0.002, 40), Vector3(lx, 0.1235, 0), muovi(Color(0.74, 0.74, 0.71), 1.0))  # huopamatto, yläpinta 0,1245
	S.osa(n, B.cyl(0.0035, 0.0035, 0.024, 8), Vector3(lx, 0.134, 0), K.kromi())  # keskitappi
	# Levy: vinyyli renkaina vierekkäin (kiiltävä reuna ja välit, himmeämmät uralohkot), ei päällekkäisiä kiekkoja
	var levy := Node3D.new()
	levy.name = "Levy"
	levy.position = Vector3(lx, 0.127, 0)
	levy.set_meta("liikkuu", true)
	n.add_child(levy)
	var m := Muoto.new()
	var kiilto := muovi(Color(0.025, 0.025, 0.03), 0.2)
	var ura := muovi(Color(0.075, 0.075, 0.085), 0.45)
	var rajat := [0.15, 0.146, 0.117, 0.114, 0.09, 0.0875, 0.066, 0.0635, 0.0455]
	for i in rajat.size() - 1:
		var r0: float = rajat[i + 1]
		var r1: float = rajat[i]
		m.sorvi(Vector3(0, -0.001, 0), Vector3.UP, [Vector2(r0, 0.0), Vector2(r1, 0.0), Vector2(r1, 0.0045), Vector2(r0, 0.0045)],
			kiilto if i % 2 == 0 or i == rajat.size() - 2 else ura, 40)
	m.solmu(levy, "Vinyyli")
	var lab := S.osa(levy, B.cyl(0.046, 0.046, 0.0046, 28), Vector3(0, 0.0013, 0), B.mat(Color(0.85, 0.2, 0.15)))
	lab.name = "Etiketti"
	S.laatikko(levy, Vector3(0.026, 0.003, 0.007), Vector3(0.024, 0.0045, 0), B.mat(Color(0.96, 0.95, 0.9)))  # etiketin teksti: pyöriminen näkyy
	S.laatikko(levy, Vector3(0.012, 0.003, 0.004), Vector3(-0.026, 0.0045, 0.008), B.mat(Color(0.96, 0.95, 0.9)))
	levy.set_meta("label", lab)
	n.set_meta("levy", levy)
	# Äänivarsi: nivel, vastapaino, putki, äänirasia. Paikallinen +Z = lepoasennon suunta (eteen).
	var peili := Node3D.new()
	peili.name = "VarsiPeili"
	peili.position = Vector3(0.16, 0.13, -0.12)
	peili.scale = Vector3(-1, 1, 1)
	peili.set_meta("liikkuu", true)
	n.add_child(peili)
	var varsi := Node3D.new()
	varsi.name = "Varsi"
	peili.add_child(varsi)
	S.osa(varsi, B.cyl(0.013, 0.013, 0.05, 12), Vector3(0, 0.0, 0), musta)  # nivelpylväs
	S.osa(varsi, B.cyl(0.019, 0.019, 0.016, 14), Vector3(0, 0.03, 0), alu)  # nivelrengas
	K.putki(varsi, Vector3(0, 0.03, -0.075), Vector3(0, 0.022, 0.205), 0.0045, K.kromi(), 8)
	S.osa(varsi, B.cyl(0.017, 0.017, 0.036, 14), Vector3(0, 0.0315, -0.055), muovi(Color(0.2, 0.2, 0.22), 0.4, 0.6), Vector3(90, 0, 0))  # vastapaino
	S.laatikko(varsi, Vector3(0.019, 0.005, 0.05), Vector3(0, 0.0175, 0.222), musta)  # äänirasian kelkka
	S.laatikko(varsi, Vector3(0.014, 0.013, 0.024), Vector3(0, 0.0085, 0.226), muovi(Color(0.7, 0.12, 0.1), 0.4))  # äänirasia, neula y 0,002
	K.putki(varsi, Vector3(-0.009, 0.019, 0.24), Vector3(-0.03, 0.024, 0.245), 0.002, K.kromi(), 6)  # sormituki (peilattuna oikealla)
	n.set_meta("varsi", varsi)
	S.osa(n, B.cyl(0.03, 0.032, 0.008, 18), Vector3(0.16, 0.107, -0.12), musta)  # varren jalusta
	S.osa(n, B.cyl(0.005, 0.006, 0.044, 8), Vector3(0.16, 0.125, 0.03), musta)  # varren lepotuki (putki lepää päällä)
	S.laatikko(n, Vector3(0.016, 0.004, 0.012), Vector3(0.16, 0.147, 0.03), musta)
	# Painikkeet etureunassa, nopeussäädin oikealla ja 45 kierroksen keskiö takanurkassa
	var e := S.Era.new()
	e.laatikko(Vector3(0.05, 0.012, 0.036), Vector3(-0.185, 0.106, 0.145), Color(0.82, 0.82, 0.8))  # käynnistys
	e.laatikko(Vector3(0.022, 0.01, 0.016), Vector3(-0.135, 0.105, 0.164), Color(0.2, 0.2, 0.22))  # 33
	e.laatikko(Vector3(0.022, 0.01, 0.016), Vector3(-0.108, 0.105, 0.164), Color(0.2, 0.2, 0.22))  # 45
	e.laatikko(Vector3(0.012, 0.006, 0.11), Vector3(0.2, 0.104, 0.1), Color(0.05, 0.05, 0.06))  # nopeussäätimen ura
	e.laatikko(Vector3(0.024, 0.014, 0.014), Vector3(0.2, 0.108, 0.085), Color(0.75, 0.75, 0.77))
	e.lierio(0.019, 0.019, 0.01, Vector3(-0.19, 0.108, -0.15), Color(0.78, 0.78, 0.8), Vector3.ZERO, 14)
	e.lierio(0.009, 0.011, 0.02, Vector3(-0.2, 0.113, 0.105), Color(0.12, 0.12, 0.13), Vector3.ZERO, 10)  # stroboskooppivalon torni
	e.valmis(n, "Napit")
	var v := S.Era.new()
	v.laatikko(Vector3(0.008, 0.004, 0.006), Vector3(-0.135, 0.111, 0.164), Color(0.3, 1.0, 0.4))  # 33 valittu
	v.laatikko(Vector3(0.006, 0.006, 0.006), Vector3(-0.189, 0.118, 0.105), Color(1.0, 0.25, 0.15))
	v.valmis(n, "Valot", valo_mat())
	return n


## Lähetysmikseri (juuri pöydän pinnalla, +Z = juontaja): kalteva paneeli (8°), kuusi kanavaa nuppeineen ja liukuineen, puiset
## päädyt ja VU-mittarit takana. Liukujen ja neulojen paikat ovat pelin animaation mukaiset. Meta "liuut" = kanavaliukujen nupit
## (MeshInstance3D, peli siirtää position.z välillä 0,07–0,18) ja "neulat" = VU-neulat (Node3D, rotation.z).
static func mikseri() -> Node3D:
	var n := Node3D.new()
	n.name = "Mikseri"
	var runko := muovi(Color(0.11, 0.12, 0.14), 0.5)
	# Runko on kiila: suora alaosa ja sen päällä kolmioprisma, jonka kalteva pinta on paneelin alla (ei uppoa pöytään).
	# Prisman kolmio on XY-tasossa: käännetään 90° Y:n ympäri, jolloin kärki (karki = 1) on takareunassa (-Z).
	var sivuttain := Vector3(0, 90, 0)
	var nousu := 0.5 * tan(deg_to_rad(8.0))
	S.laatikko(n, Vector3(0.8, 0.045, 0.5), Vector3(0, 0.0225, 0), runko)
	S.osa(n, _prisma(Vector3(0.5, nousu, 0.8), 1.0), Vector3(0, 0.045 + nousu / 2.0, 0), runko, sivuttain)
	var pc := Color(0.5, 0.33, 0.18)
	var pn := 0.52 * tan(deg_to_rad(8.0))
	for sx: float in [-1.0, 1.0]:
		S.osa(n, B.boxm(Vector3(0.022, 0.058, 0.52)), Vector3(sx * 0.411, 0.029, 0), K.puu(pc, 2))
		S.osa(n, _prisma(Vector3(0.52, pn, 0.022), 1.0), Vector3(sx * 0.411, 0.058 + pn / 2.0, 0), K.puu(pc, 0), sivuttain)
	var paneeli := Node3D.new()
	paneeli.name = "Paneeli"
	paneeli.position = Vector3(0, 0.085, 0)
	paneeli.rotation.x = deg_to_rad(8.0)
	n.add_child(paneeli)
	S.laatikko(paneeli, Vector3(0.78, 0.01, 0.48), Vector3.ZERO, muovi(Color(0.17, 0.19, 0.24), 0.45, 0.2))  # etulevy, yläpinta y 0,005
	var e := S.Era.new()
	var v := S.Era.new()
	var nuppi := [Color(0.82, 0.14, 0.12), Color(0.2, 0.45, 0.8), Color(0.93, 0.78, 0.2), Color(0.85, 0.85, 0.83)]
	var liuut: Array[MeshInstance3D] = []
	for ch in 6:
		var x := -0.3 + ch * 0.12
		for q in 4:
			e.lierio(0.011, 0.013, 0.016, Vector3(x, 0.013, -0.2 + q * 0.05), Color(0.08, 0.08, 0.09), Vector3.ZERO, 12)
			e.lierio(0.008, 0.008, 0.005, Vector3(x, 0.0235, -0.2 + q * 0.05), nuppi[q], Vector3.ZERO, 12)
			e.laatikko(Vector3(0.002, 0.006, 0.009), Vector3(x, 0.0245, -0.2 + q * 0.05 - 0.005), Color(0.97, 0.97, 0.95))
		e.laatikko(Vector3(0.024, 0.012, 0.016), Vector3(x - 0.02, 0.008, 0.012), Color(0.1, 0.1, 0.11))  # kanavan kytkimet
		e.laatikko(Vector3(0.024, 0.012, 0.016), Vector3(x + 0.02, 0.008, 0.012), Color(0.1, 0.1, 0.11))
		v.laatikko(Vector3(0.016, 0.004, 0.01), Vector3(x - 0.02, 0.0155, 0.012), Color(0.25, 0.95, 0.4) if ch < 3 else Color(0.12, 0.3, 0.16))
		v.laatikko(Vector3(0.016, 0.004, 0.01), Vector3(x + 0.02, 0.0155, 0.012), Color(0.45, 0.1, 0.08))
		e.laatikko(Vector3(0.009, 0.006, 0.155), Vector3(x, 0.006, 0.135), Color(0.02, 0.02, 0.025))  # liukurako
		for q in 6:
			e.laatikko(Vector3(0.012, 0.004, 0.0025), Vector3(x + 0.022, 0.0065, 0.06 + q * 0.027), Color(0.8, 0.8, 0.78))  # asteikko
		var c := Color(0.93, 0.93, 0.91) if ch < 2 else (Color(0.8, 0.12, 0.1) if ch == 2 else Color(0.2, 0.2, 0.22))
		var cap := S.laatikko(paneeli, Vector3(0.028, 0.018, 0.022), Vector3(x, 0.017, 0.18), muovi(c, 0.5))
		S.laatikko(cap, Vector3(0.028, 0.004, 0.004), Vector3(0, 0.0105, 0), muovi(c.darkened(0.55) if ch < 2 else Color(0.95, 0.95, 0.93), 0.5))
		cap.set_meta("liikkuu", true)
		liuut.append(cap)
	# Merkintäteippi liukujen yläpuolella ja siinä tussimerkinnät (kanavien nimet käsin)
	e.laatikko(Vector3(0.7, 0.004, 0.022), Vector3(0, 0.007, 0.04), Color(0.92, 0.89, 0.76))
	for ch in 6:
		var x := -0.3 + ch * 0.12
		for q in 3:
			e.laatikko(Vector3(0.012 + 0.004 * float((ch + q) % 3), 0.003, 0.003), Vector3(x - 0.02 + q * 0.019, 0.0105, 0.037 + 0.005 * float((ch * 2 + q) % 2)), Color(0.12, 0.12, 0.3))
	e.laatikko(Vector3(0.032, 0.012, 0.032), Vector3(0.355, 0.009, 0.19), Color(0.75, 0.75, 0.77))  # kuulokevahvistimen nuppi
	e.lierio(0.014, 0.016, 0.018, Vector3(0.355, 0.022, 0.19), Color(0.08, 0.08, 0.09), Vector3.ZERO, 14)
	e.valmis(paneeli, "Nupit")
	v.valmis(paneeli, "Valot", valo_mat())
	n.set_meta("liuut", liuut)
	# VU-mittarit: kotelo paneelin takareunalla, taulut 15° kallellaan juontajaan päin
	var vu := Node3D.new()
	vu.name = "VU"
	vu.position = Vector3(0, 0.16, -0.24)
	vu.rotation.x = deg_to_rad(-15.0)
	n.add_child(vu)
	S.laatikko(vu, Vector3(0.38, 0.13, 0.05), Vector3.ZERO, runko)
	S.laatikko(vu, Vector3(0.39, 0.012, 0.058), Vector3(0, 0.068, 0.002), muovi(Color(0.2, 0.21, 0.24), 0.4, 0.3))
	var neulat: Array[Node3D] = []
	var ve := S.Era.new()
	for s in 2:
		var fx := -0.085 + s * 0.17
		var taulu := MeshInstance3D.new()
		taulu.mesh = B.boxm(Vector3(0.14, 0.09, 0.012))
		taulu.position = Vector3(fx, 0, 0.026)  # etupinta z 0,032, kotelon etupinta 0,025
		taulu.material_override = B.unshaded(Color(0.98, 0.9, 0.62))
		vu.add_child(taulu)
		for q in 9:  # asteikko kaarella neulan nivelen ympärillä, kolme viimeistä punaisella alueella
			var a := deg_to_rad(-44.0 + q * 11.0)
			ve.laatikko(Vector3(0.0035 if q > 5 else 0.002, 0.009, 0.004), Vector3(fx + sin(a) * 0.068, -0.04 + cos(a) * 0.068, 0.0355),
				Color(0.8, 0.1, 0.08) if q > 5 else Color(0.12, 0.1, 0.08), Vector3(0, 0, -rad_to_deg(a)))
		ve.lierio(0.008, 0.008, 0.008, Vector3(fx, -0.04, 0.037), Color(0.1, 0.1, 0.1), Vector3(90, 0, 0), 10)
		var nd := Node3D.new()
		nd.name = "Neula"
		nd.position = Vector3(fx, -0.04, 0.034)
		nd.set_meta("liikkuu", true)
		vu.add_child(nd)
		S.laatikko(nd, Vector3(0.003, 0.074, 0.003), Vector3(0, 0.037, 0.0075), B.mat(Color(0.05, 0.05, 0.05)))  # 6 mm taulun ja asteikon edessä
		neulat.append(nd)
	ve.valmis(vu, "Asteikot", valo_mat())
	n.set_meta("neulat", neulat)
	return n


## Laitepino pöydällä (juuri pöydän pinnalla, +Z = etulevyt): kaksi kasettidekkiä ja päällimmäisenä CD-soitin, kukin 0,44 x 0,09 x
## 0,34. Etulevyn osat ovat 5–6 mm portain (ks. tiedoston alku). Meta "cd_valo" = CD-soittimen näyttö (peli vilkuttaa).
static func laitepino() -> Node3D:
	var n := Node3D.new()
	n.name = "Laitepino"
	var runko := muovi(Color(0.1, 0.1, 0.11), 0.5)
	var etu := muovi(Color(0.19, 0.19, 0.21), 0.35, 0.35)
	var e := S.Era.new()
	var v := S.Era.new()
	var zf := 0.176  # etulevyn etupinta
	var nappi := Color(0.62, 0.62, 0.64)
	for k in 3:
		var y := 0.045 + k * 0.095
		S.laatikko(n, Vector3(0.43, 0.084, 0.33), Vector3(0, y, 0), runko)
		S.laatikko(n, Vector3(0.44, 0.088, 0.012), Vector3(0, y, 0.17), etu)
		for sx: float in [-1.0, 1.0]:
			S.laatikko(n, Vector3(0.035, 0.008, 0.035), Vector3(sx * 0.17, y - 0.0445, 0.11), muovi(Color(0.05, 0.05, 0.05), 0.7))
			S.laatikko(n, Vector3(0.035, 0.008, 0.035), Vector3(sx * 0.17, y - 0.0445, -0.11), muovi(Color(0.05, 0.05, 0.05), 0.7))
		e.laatikko(Vector3(0.018, 0.018, 0.012), Vector3(-0.2, y + 0.022, zf), nappi)  # virtakytkin
		v.laatikko(Vector3(0.006, 0.006, 0.012), Vector3(-0.2, y + 0.004, zf), Color(1.0, 0.25, 0.15))
		if k < 2:  # kasettidekki: luukku, kasetti kelat näkyvissä, laskuri, tasomittarit ja painikerivi
			e.laatikko(Vector3(0.15, 0.062, 0.012), Vector3(-0.085, y + 0.004, zf), Color(0.04, 0.04, 0.05))
			e.laatikko(Vector3(0.108, 0.04, 0.012), Vector3(-0.085, y + 0.006, zf + 0.006), Color(0.85, 0.83, 0.74) if k == 0 else Color(0.25, 0.25, 0.27))
			e.laatikko(Vector3(0.066, 0.014, 0.012), Vector3(-0.085, y + 0.001, zf + 0.012), Color(0.13, 0.1, 0.08))
			for r in 2:
				e.lierio(0.0055, 0.0055, 0.012, Vector3(-0.085 + (r - 0.5) * 0.042, y + 0.001, zf + 0.018), Color(0.95, 0.95, 0.92), Vector3(90, 0, 0), 8)
			e.laatikko(Vector3(0.044, 0.016, 0.012), Vector3(0.03, y + 0.024, zf), Color(0.03, 0.03, 0.035))  # laskuri
			for d in 3:
				v.laatikko(Vector3(0.008, 0.01, 0.012), Vector3(0.018 + d * 0.012, y + 0.024, zf + 0.006), Color(0.95, 0.93, 0.85))
			e.laatikko(Vector3(0.11, 0.022, 0.012), Vector3(0.135, y + 0.022, zf), Color(0.03, 0.03, 0.035))  # tasomittarin ikkuna
			for rivi in 2:
				for s in 9:
					var palaa := s < (6 if rivi == 0 else 5) and k == 1
					var lc := Color(0.2, 0.95, 0.35) if s < 6 else (Color(1.0, 0.85, 0.2) if s < 8 else Color(1.0, 0.2, 0.15))
					v.laatikko(Vector3(0.008, 0.005, 0.012), Vector3(0.091 + s * 0.011, y + 0.026 - rivi * 0.009, zf + 0.006), lc if palaa else lc.darkened(0.78))
			for b in 6:
				e.laatikko(Vector3(0.022, 0.013, 0.014), Vector3(0.018 + b * 0.027, y - 0.02, zf + 0.001), Color(0.75, 0.2, 0.15) if b == 0 else nappi)
			e.lierio(0.011, 0.011, 0.02, Vector3(0.195, y - 0.018, zf + 0.004), Color(0.14, 0.14, 0.15), Vector3(90, 0, 0), 12)  # äänitystason nuppi
		else:  # CD-soitin: levykelkka, näyttö ja painikkeet
			e.laatikko(Vector3(0.2, 0.016, 0.012), Vector3(-0.07, y + 0.014, zf), Color(0.03, 0.03, 0.035))
			e.laatikko(Vector3(0.19, 0.004, 0.014), Vector3(-0.07, y + 0.004, zf + 0.001), Color(0.4, 0.4, 0.42))
			e.laatikko(Vector3(0.118, 0.036, 0.012), Vector3(0.13, y + 0.012, zf - 0.002), Color(0.02, 0.02, 0.025))  # näytön ikkuna, etupinta zf + 0,004
			for b in 5:
				e.laatikko(Vector3(0.02, 0.011, 0.014), Vector3(0.082 + b * 0.025, y - 0.024, zf + 0.001), nappi)
			e.laatikko(Vector3(0.03, 0.016, 0.014), Vector3(0.03, y - 0.022, zf + 0.001), Color(0.8, 0.8, 0.82))  # soitto
			e.laatikko(Vector3(0.03, 0.012, 0.014), Vector3(-0.15, y - 0.022, zf + 0.001), nappi)  # avaus
			var lamppu := MeshInstance3D.new()
			lamppu.name = "CdNaytto"
			lamppu.mesh = B.boxm(Vector3(0.09, 0.022, 0.012))
			lamppu.position = Vector3(0.13, y + 0.012, zf + 0.004)  # etupinta 6 mm ikkunan edessä
			lamppu.material_override = B.unshaded(Color(0.2, 0.9, 0.6))
			lamppu.set_meta("liikkuu", true)
			n.add_child(lamppu)
			n.set_meta("cd_valo", lamppu)
	e.valmis(n, "Napit")
	v.valmis(n, "Valot", valo_mat())
	return n


## Puhelimen luuri: kahva paikallisella Y-akselilla (pituus 0,2), kuulo- ja puhekuppi -X:n puolella. Mitat on sovitettu pelin
## otteeseen (kajaus_game.gd _phone_pose): kahvan akseli on otteen keskipisteessä ja kuppien pinta 38 mm siitä, mikä on mitattu
## väli akselista juontajan korvan pintaan (36 mm; kuppi painuu korvaa vasten 2 mm).
static func luuri(c: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "Luuri"
	var m := K.emali(c)
	S.osa(n, B.capsule(0.013, 0.2), Vector3.ZERO, m)
	for sy: float in [-1.0, 1.0]:
		var kuppi := S.osa(n, B.cyl(0.026, 0.023, 0.03, 18), Vector3(-0.023, sy * 0.082, 0), m, Vector3(0, 0, 90))
		kuppi.scale = Vector3(1, 1, 0.8)
		S.laatikko(n, Vector3(0.02, 0.034, 0.024), Vector3(-0.006, sy * 0.082, 0), m)
	return n


## Studiopuhelin (juuri pöydän pinnalla, näppäimet +Z, haarukka ja luuri takana): punainen runko, näppäinviisto, linjanapit ja
## soittovalo. Meta "kuuloke" = luuri haarukassa (Node3D kohdassa y 0,09: peli hytkyttää ja piilottaa sen; lepäävä kierrejohto on
## sen lapsi ja piiloutuu mukana) ja "valo" = soittovalo (MeshInstance3D, peli vaihtaa materiaalin).
static func puhelin(c := Color(0.75, 0.1, 0.08)) -> Node3D:
	var n := Node3D.new()
	n.name = "Studiopuhelin"
	var m := K.emali(c)
	S.laatikko(n, Vector3(0.2, 0.046, 0.19), Vector3(0, 0.023, -0.015), m)
	S.laatikko(n, Vector3(0.2, 0.02, 0.04), Vector3(0, 0.01, 0.09), m)
	var viisto := Node3D.new()
	viisto.name = "Viisto"
	viisto.position = Vector3(0, 0.045, 0.035)
	viisto.rotation.x = deg_to_rad(12.0)
	n.add_child(viisto)
	S.laatikko(viisto, Vector3(0.2, 0.03, 0.15), Vector3.ZERO, m)
	var e := S.Era.new()
	for r in 4:
		for q in 3:
			e.laatikko(Vector3(0.024, 0.012, 0.02), Vector3(-0.055 + q * 0.031, 0.017, -0.046 + r * 0.028), Color(0.95, 0.94, 0.9))
	for r in 3:
		e.laatikko(Vector3(0.022, 0.01, 0.016), Vector3(0.068, 0.016, -0.046 + r * 0.028), Color(0.88, 0.88, 0.84))  # linjanapit
	e.laatikko(Vector3(0.05, 0.004, 0.014), Vector3(-0.024, 0.0165, 0.062), Color(0.97, 0.97, 0.94))  # numerolappu
	e.valmis(viisto, "Nappaimet")
	S.laatikko(n, Vector3(0.2, 0.051, 0.085), Vector3(0, 0.0655, -0.0675), m)  # haarukan runko, yläpinta y 0,091
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			S.laatikko(n, Vector3(0.05, 0.014, 0.012), Vector3(sx * 0.075, 0.098, -0.0675 + sz * 0.031), m)
	var valo := MeshInstance3D.new()
	valo.name = "Soittovalo"
	valo.mesh = B.sphere(0.012, 10)
	valo.position = Vector3(0.068, 0.056, 0.094)
	valo.material_override = B.unshaded(Color(0.3, 0.05, 0.05))
	valo.set_meta("liikkuu", true)
	n.add_child(valo)
	n.set_meta("valo", valo)
	var kuuloke := Node3D.new()
	kuuloke.name = "Kuuloke"
	kuuloke.position = Vector3(0, 0.09, -0.0675)
	kuuloke.set_meta("liikkuu", true)
	n.add_child(kuuloke)
	var l := luuri(c)
	# Luuri vaakaan haarukkaan: kahva (paikallinen Y) puhelimen X:n suuntaan ja kupit (-X) alaspäin. Kuppien alapinta on levossa
	# 7 mm haarukan yläpuolella, jotta soiton hytkytys (6 mm) ei paina niitä rungon sisään.
	l.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)), Vector3(0, 0.046, 0))
	kuuloke.add_child(l)
	var polku := PackedVector3Array([Vector3(-0.112, 0.046, 0), Vector3(-0.15, 0.005, 0.03), Vector3(-0.165, -0.065, 0.09),
		Vector3(-0.135, -0.081, 0.165), Vector3(-0.104, -0.068, 0.12)])
	kuuloke.add_child(K.kierrejohto(polku, 0.0065, 0.0018, 140.0, c.darkened(0.2)))
	n.set_meta("kuuloke", kuuloke)
	K.putki(n, Vector3(0.04, 0.012, -0.108), Vector3(0.115, 0.004, -0.47), 0.0028, muovi(Color(0.8, 0.78, 0.72), 0.6), 6)  # linjajohto seinään
	return n


## Mikrofoni nivelvarressa p:n kehyksessä: jalka pöydän pinnalla, pystyputki niveleen, kaksoisputkivarsi jousineen mikrofonin
## ripustukseen ja mikrofoni tuulisuojineen. mikki = mikrofonin rungon keskipiste; runko osoittaa juontajaan (+Z) 20° yläviistoon
## kuten ennen. Palauttaa rungon (nimi "Mikki").
static func mikrofoni(p: Node3D, jalka: Vector3, nivel: Vector3, mikki: Vector3, tuuli := Color(0.84, 0.66, 0.14)) -> MeshInstance3D:
	var tumma := muovi(Color(0.12, 0.12, 0.13), 0.45, 0.3)
	S.osa(p, B.cyl(0.036, 0.042, 0.022, 20), jalka + Vector3(0, 0.011, 0), tumma)
	S.osa(p, B.cyl(0.016, 0.018, 0.05, 12), jalka + Vector3(0, 0.045, 0), tumma)
	K.putki(p, jalka + Vector3(0, 0.03, 0), nivel, 0.009, K.kromi(), 10)
	S.osa(p, B.cyl(0.02, 0.02, 0.034, 14), nivel, tumma, Vector3(0, 0, 90))
	var paa := mikki + Vector3(0, 0.085, 0.045)
	var d := (paa - nivel).normalized()
	var ylos := (Vector3.UP - d * d.y).normalized()
	for s: float in [-1.0, 1.0]:
		K.putki(p, nivel + ylos * 0.011 * s, paa + ylos * 0.011 * s, 0.0048, tumma, 8)
	var m := Muoto.new()
	m.jousi(nivel + d * 0.04 - ylos * 0.026, nivel + d * 0.26 - ylos * 0.026, 0.006, 0.0012, 22.0, K.kromi())
	m.solmu(p, "Varsijousi")
	S.laatikko(p, Vector3(0.02, 0.04, 0.02), paa, tumma)
	var u := Vector3(0, cos(deg_to_rad(70.0)), sin(deg_to_rad(70.0)))  # rungon akseli: eteen juontajaan ja hieman ylös
	K.putki(p, paa, mikki - u * 0.02 + Vector3(0, 0.03, -0.011), 0.004, tumma, 6)
	var rengas := TorusMesh.new()
	rengas.inner_radius = 0.029
	rengas.outer_radius = 0.035
	rengas.rings = 20
	rengas.ring_segments = 6
	S.osa(p, rengas, mikki - u * 0.02, tumma, Vector3(70, 0, 0))  # ripustusrengas
	var runko := S.osa(p, B.cyl(0.026, 0.024, 0.13, 16), mikki, muovi(Color(0.3, 0.3, 0.32), 0.35, 0.6), Vector3(70, 0, 0))
	runko.name = "Mikki"
	S.osa(p, B.cyl(0.027, 0.027, 0.012, 16), mikki + u * 0.03, K.kromi(), Vector3(70, 0, 0))
	S.osa(p, B.sphere(0.034, 14), mikki + Vector3(0, 0.02, 0.06), muovi(tuuli, 1.0))  # vaahtomuovinen tuulisuoja
	K.putkiketju(p, [mikki - u * 0.065, mikki - u * 0.1 + Vector3(0, 0.035, 0), paa + Vector3(0.016, -0.02, 0), nivel + Vector3(0.018, -0.03, 0),
		jalka + Vector3(0.02, 0.06, 0.0), jalka + Vector3(0.05, 0.004, -0.03)], 0.003, muovi(Color(0.05, 0.05, 0.05), 0.7), 6)
	return runko


## Kuulokkeet pöydällä kyljellään (juuri alustan pinnalla): kupit, pehmusteet, sanka kaarena ja kierrejohto. johto = johdon
## polku kuulokkeiden kehyksessä (ensimmäinen piste vasemman kupin vieressä).
static func kuulokkeet(johto := PackedVector3Array()) -> Node3D:
	var n := Node3D.new()
	n.name = "Kuulokkeet"
	var musta := muovi(Color(0.07, 0.07, 0.08), 0.5)
	for sx: float in [-1.0, 1.0]:
		S.osa(n, B.cyl(0.043, 0.046, 0.028, 22), Vector3(sx * 0.085, 0.014, 0), musta)
		S.osa(n, B.cyl(0.046, 0.046, 0.014, 22), Vector3(sx * 0.085, 0.035, 0), muovi(Color(0.15, 0.14, 0.14), 0.95))
		S.osa(n, B.cyl(0.027, 0.027, 0.004, 16), Vector3(sx * 0.085, 0.044, 0), muovi(Color(0.3, 0.3, 0.33), 0.9))
		S.laatikko(n, Vector3(0.012, 0.012, 0.05), Vector3(sx * 0.085, 0.02, -0.06), musta)  # sangan haarukka
	var m := Muoto.new()
	m.putki([Vector3(-0.085, 0.022, -0.08), Vector3(-0.1, 0.024, -0.13), Vector3(0, 0.026, -0.185), Vector3(0.1, 0.024, -0.13), Vector3(0.085, 0.022, -0.08)],
		0.007, musta, 8, 6)
	m.putki([Vector3(-0.06, 0.026, -0.165), Vector3(0, 0.028, -0.19), Vector3(0.06, 0.026, -0.165)], 0.011, muovi(Color(0.15, 0.14, 0.14), 0.95), 8, 5)
	m.solmu(n, "Sanka")
	if johto.size() > 1:
		n.add_child(K.kierrejohto(johto, 0.006, 0.0017, 130.0, Color(0.1, 0.1, 0.11)))
	return n


## Lähetyslista kirjoitusalustalla (juuri pöydän pinnalla, sivun alareuna +Z): kovalevy, pidike, paperi ja rivit, joista osa on
## yliviivattu keltaisella, sekä kynä vieressä.
static func lahetyslista() -> Node3D:
	var n := Node3D.new()
	n.name = "Lahetyslista"
	S.laatikko(n, Vector3(0.235, 0.004, 0.33), Vector3(0, 0.002, 0), muovi(Color(0.45, 0.3, 0.18), 0.8))
	S.laatikko(n, Vector3(0.21, 0.002, 0.297), Vector3(0, 0.005, 0.008), muovi(Color(0.96, 0.96, 0.93), 0.9))
	S.laatikko(n, Vector3(0.1, 0.012, 0.03), Vector3(0, 0.011, -0.148), K.kromi())
	var e := S.Era.new()
	e.laatikko(Vector3(0.12, 0.001, 0.012), Vector3(-0.03, 0.0066, -0.115), Color(0.1, 0.25, 0.55))  # otsikkopalkki
	for i in 11:
		var z := -0.085 + i * 0.021
		if i % 4 == 1:
			e.laatikko(Vector3(0.17, 0.0008, 0.013), Vector3(0, 0.0064, z), Color(0.98, 0.9, 0.35))
		e.laatikko(Vector3(0.03, 0.001, 0.004), Vector3(-0.08, 0.0068, z), Color(0.2, 0.2, 0.25))
		e.laatikko(Vector3(0.085 + 0.02 * float((i * 3) % 3), 0.001, 0.004), Vector3(-0.005 + 0.01 * float((i * 3) % 3), 0.0068, z), Color(0.2, 0.2, 0.25))
		if i < 4:
			e.laatikko(Vector3(0.012, 0.001, 0.008), Vector3(0.09, 0.0068, z), Color(0.8, 0.12, 0.1), Vector3(0, 35, 0))  # soitetut ruksattu
	e.lierio(0.0045, 0.0045, 0.14, Vector3(0.15, 0.0045, 0.03), Color(0.1, 0.2, 0.6), Vector3(90, 14, 0), 8)  # kuulakärkikynä
	e.lierio(0.0047, 0.0047, 0.03, Vector3(0.15 + sin(deg_to_rad(14.0)) * 0.055, 0.0045, 0.03 + cos(deg_to_rad(14.0)) * 0.055), Color(0.95, 0.95, 0.93), Vector3(90, 14, 0), 8)
	e.valmis(n, "Rivit")
	return n


## Levykortisto (juuri pöydän pinnalla, kortit katsovat +Z): puulaatikko, korttiniput ja värilliset välilehdet; yksi kortti koholla.
static func kortisto(pituus := 0.32) -> Node3D:
	var n := Node3D.new()
	n.name = "Kortisto"
	var pv := Color(0.58, 0.42, 0.25)
	var lev := 0.15
	S.puu(n, Vector3(lev, 0.008, pituus), Vector3(0, 0.004, 0), pv)
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.008, 0.085, pituus), Vector3(sx * (lev / 2.0 - 0.004), 0.0425, 0), pv)
		S.puu(n, Vector3(lev - 0.016, 0.07 if sx > 0.0 else 0.085, 0.008), Vector3(0, 0.035 if sx > 0.0 else 0.0425, sx * (pituus / 2.0 - 0.004)), pv)
	var e := S.Era.new()
	var valit := [Color(0.9, 0.3, 0.2), Color(0.95, 0.75, 0.2), Color(0.3, 0.6, 0.35), Color(0.25, 0.45, 0.75)]
	var z := -pituus / 2.0 + 0.016
	var i := 0
	while z < pituus / 2.0 - 0.06:
		var paksuus := 0.022 + 0.008 * float((i * 5) % 3)
		e.laatikko(Vector3(0.126, 0.075, paksuus), Vector3(0, 0.0455, z + paksuus / 2.0), Color(0.93, 0.9, 0.8).darkened(0.04 * float(i % 3)), Vector3(-6, 0, 0))
		e.laatikko(Vector3(0.126, 0.087, 0.004), Vector3(0, 0.0515, z + paksuus + 0.003), Color(0.9, 0.88, 0.8), Vector3(-6, 0, 0))
		e.laatikko(Vector3(0.03, 0.014, 0.004), Vector3(-0.045 + 0.03 * float(i % 4), 0.1, z + paksuus - 0.002), valit[i % 4], Vector3(-6, 0, 0))
		z += paksuus + 0.007
		i += 1
	e.laatikko(Vector3(0.118, 0.075, 0.003), Vector3(0.002, 0.07, 0.03), Color(0.97, 0.95, 0.86), Vector3(-6, 0, 3))  # koholle vedetty kortti
	e.valmis(n, "Kortit")
	return n


## Kasettirivi (juuri alustan pinnalla rivin keskellä, selät +Z): kotelot pystyssä, selkälapussa värillinen otsikkokaista. Välissä
## on aukkoja, ja aukon jälkeinen kotelo nojaa edelliseen.
static func kasettirivi(pituus: float, siemen := 3) -> Node3D:
	var n := Node3D.new()
	n.name = "Kasetit"
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var e := S.Era.new()
	var x := -pituus / 2.0
	var lev := 0.0155
	while x < pituus / 2.0 - 0.05:
		var pohja := Color(0.95, 0.94, 0.88).lerp(Color.from_hsv(rng.randf(), 0.25, 0.9), 0.5 if rng.randf() < 0.4 else 0.0)
		var kaista := Color.from_hsv(rng.randf(), rng.randf_range(0.5, 0.8), rng.randf_range(0.45, 0.85))
		var kal := 0.0
		if rng.randf() < 0.07 and x > -pituus / 2.0 + 0.05:
			kal = deg_to_rad(rng.randf_range(9.0, 15.0))
			x += 0.108 * sin(kal) + 0.002  # yläkulma osuu edellisen kylkeen
		var b := Basis.from_euler(Vector3(0, 0, kal))
		var kanta := Vector3(x + lev / 2.0, lev / 2.0 * sin(kal), 0)
		e.b.add(B.boxm(Vector3(lev, 0.088, 0.07)), Transform3D(b, kanta + b * Vector3(0, 0.044, 0)), pohja)
		e.b.add(B.boxm(Vector3(lev, 0.02, 0.07)), Transform3D(b, kanta + b * Vector3(0, 0.098, 0)), kaista)
		x += lev / maxf(cos(kal), 0.9) + 0.0017
	e.valmis(n, "Kasetit")
	return n


## Pino seitsentuumaisia sinkkuja paperipusseissaan (juuri alustan pinnalla).
static func sinkkupino(kpl := 8, siemen := 5) -> Node3D:
	var n := Node3D.new()
	n.name = "Sinkut"
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var e := S.Era.new()
	for i in kpl:
		var c := Color(0.94, 0.93, 0.88) if rng.randf() < 0.5 else Color.from_hsv(rng.randf(), 0.45, 0.8)
		var k := rng.randf_range(-14.0, 14.0)
		e.laatikko(Vector3(0.182, 0.0035, 0.182), Vector3(rng.randf_range(-0.008, 0.008), 0.002 + i * 0.004, rng.randf_range(-0.008, 0.008)), c, Vector3(0, k, 0))
		if i == kpl - 1:  # päällimmäisen pussin keskiaukosta näkyy etiketti
			e.lierio(0.046, 0.046, 0.002, Vector3(0, 0.0048 + i * 0.004, 0), Color(0.05, 0.05, 0.06), Vector3.ZERO, 20)
			e.lierio(0.036, 0.036, 0.002, Vector3(0, 0.0062 + i * 0.004, 0), Color(0.2, 0.45, 0.75), Vector3.ZERO, 20)
	e.valmis(n, "Sinkut")
	return n


# --- Kalusteet ------------------------------------------------------------------------------------------------------

## Levyhylly seinää vasten (takapinta z = 0, etu +Z, juuri lattialla keskellä): mäntyrunko, kolme LP-tasoa (tasojen yläpinnat
## 0,1625 + k * 0,38) ja kansi 1,3025 m korkeudella, jonka yläpuolelle päädyt nousevat reunaksi. LP-selät yhtenä verkkona:
## paksuus ja sävy vaihtelevat, osassa kaksivärinen selkä, tasojen päissä nojaavia levyjä ja aukko.
static func levyhylly(lev := 1.6, syv := 0.36, siemen := 7) -> Node3D:
	var n := Node3D.new()
	n.name = "Levyhylly"
	var pv := Color(0.6, 0.44, 0.27)
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.022, 1.445, syv), Vector3(sx * (lev / 2.0 - 0.011), 0.7225, syv / 2.0), pv)
	for k in 4:
		S.puu(n, Vector3(lev - 0.044, 0.025, syv - 0.012), Vector3(0, 0.15 + k * 0.38, syv / 2.0 + 0.006), pv)
	S.puu(n, Vector3(lev - 0.044, 0.1, 0.018), Vector3(0, 0.0875, syv - 0.03), pv.darkened(0.12))  # sokkelilauta
	S.puu(n, Vector3(lev - 0.044, 1.2, 0.008), Vector3(0, 0.75, 0.008), pv.darkened(0.3))  # taustalevy
	S.este(n, Vector3(lev, 1.45, syv), Vector3(0, 0.725, syv / 2.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var e := S.Era.new()
	var zc := syv / 2.0 + 0.018
	for k in 3:
		var y0 := 0.1625 + k * 0.38
		var x := -lev / 2.0 + 0.026
		var loppu := lev / 2.0 - 0.026 - rng.randf_range(0.09, 0.2)  # tason päähän jää aukko
		var kal := deg_to_rad(rng.randf_range(5.0, 8.0))  # viimeiset levyt nojaavat pinoon tässä kulmassa
		var nojaa := false
		var i := 0
		while x < loppu:
			var th := rng.randf_range(0.0045, 0.009) if rng.randf() < 0.9 else rng.randf_range(0.012, 0.02)
			var h := 0.313 + rng.randf_range(-0.003, 0.002)
			var arpa := rng.randf()
			var c := Color(0.93, 0.92, 0.86).darkened(rng.randf_range(0.0, 0.12))
			if arpa > 0.45 and arpa < 0.62:
				c = Color(0.1, 0.1, 0.12).lightened(rng.randf_range(0.0, 0.15))
			elif arpa >= 0.62:
				c = Color.from_hsv(rng.randf(), rng.randf_range(0.35, 0.75), rng.randf_range(0.4, 0.85))
			if not nojaa and loppu - x < 0.04:
				nojaa = true
				x += 0.316 * sin(kal) + 0.001  # ensimmäisen nojaavan yläkulma osuu pystypinon kylkeen
			var b := Basis.from_euler(Vector3(0, 0, kal if nojaa else 0.0))
			var kanta := Vector3(x + th / 2.0, y0 + (th / 2.0 * sin(kal) if nojaa else 0.0), zc - rng.randf_range(0.0, 0.012))
			if rng.randf() < 0.25:  # kaksivärinen selkä: alaosa eri sävyä
				var c2 := Color.from_hsv(rng.randf(), 0.5, 0.75)
				e.b.add(B.boxm(Vector3(th, h * 0.72, 0.312)), Transform3D(b, kanta + b * Vector3(0, h * 0.64, 0)), c)
				e.b.add(B.boxm(Vector3(th, h * 0.28, 0.312)), Transform3D(b, kanta + b * Vector3(0, h * 0.14, 0)), c2)
			else:
				e.b.add(B.boxm(Vector3(th, h, 0.312)), Transform3D(b, kanta + b * Vector3(0, h / 2.0, 0)), c)
			x += (th / cos(kal) if nojaa else th) + 0.0008
			i += 1
			if i % 37 == 0 and x < loppu - 0.08:  # aakkosvälilehti: valkoinen muovilevy, joka nousee selkien yli
				e.laatikko(Vector3(0.005, 0.335, 0.318), Vector3(x + 0.0025, y0 + 0.1675, zc), Color(0.96, 0.96, 0.93))
				e.laatikko(Vector3(0.005, 0.03, 0.05), Vector3(x + 0.0025, y0 + 0.3, zc + 0.165), Color(0.95, 0.8, 0.2))
				x += 0.006
	e.valmis(n, "Levyt")
	return n


## LP-levyn kansi esillä (juuri alareunan keskellä, nojaa 10° taaksepäin, kuva +Z): kolme värikenttää, aurinko tai kiekko ja
## otsikko. Nimet ovat keksittyjä yhtyeitä, ei oikeita henkilöitä.
static func levynkansi(otsikko: String, alaotsikko: String, varit: Array, kiekko := Color(0.98, 0.85, 0.3)) -> Node3D:
	var n := Node3D.new()
	n.name = "Levynkansi"
	var k := Node3D.new()
	k.rotation.x = deg_to_rad(-10.0)
	n.add_child(k)
	var e := S.Era.new()
	var korkeudet := [0.11, 0.09, 0.115]
	var y := 0.0
	for i in 3:
		e.laatikko(Vector3(0.315, korkeudet[i], 0.004), Vector3(0, y + korkeudet[i] / 2.0, 0), varit[i])
		y += korkeudet[i]
	e.lierio(0.062, 0.062, 0.006, Vector3(0.06, 0.17, 0.004), kiekko, Vector3(90, 0, 0), 28)  # 6 mm koholla kuten painettu kohokuva
	e.valmis(k, "Kansi")
	S.sovita(S.teksti(k, otsikko, Vector3(0, 0.272, 0.009), 3, Color(0.98, 0.97, 0.92)), 0.29)
	S.sovita(S.teksti(k, alaotsikko, Vector3(0, 0.045, 0.009), 2, Color(0.98, 0.97, 0.92)), 0.29)
	return n


## Laiteteline lattialla (takapinta z = 0, etulevyt +Z, 0,54 x 1,12 x 0,56): 19 tuuman kehikko, jossa vahvistin, prosessorit,
## kytkentäpaneeli, viritin ja kolmipaikkainen jinglekasettisoitin. Merkkivalot valaisemattomina.
static func laiteteline() -> Node3D:
	var n := Node3D.new()
	n.name = "Laiteteline"
	var kuori := muovi(Color(0.56, 0.56, 0.54), 0.5, 0.3)
	var lev := 0.54
	var h := 1.12
	var syv := 0.56
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.02, h - 0.06, syv), Vector3(sx * (lev / 2.0 - 0.01), 0.06 + (h - 0.06) / 2.0, syv / 2.0), kuori)
		S.laatikko(n, Vector3(0.022, h - 0.1, 0.012), Vector3(sx * (lev / 2.0 - 0.031), 0.06 + (h - 0.06) / 2.0, syv - 0.02), muovi(Color(0.2, 0.2, 0.22), 0.4, 0.5))  # kiskot
		for sz: float in [0.08, syv - 0.08]:
			S.osa(n, B.cyl(0.03, 0.03, 0.03, 12), Vector3(sx * (lev / 2.0 - 0.06), 0.03, sz), muovi(Color(0.06, 0.06, 0.06), 0.7), Vector3(0, 0, 90))
	S.laatikko(n, Vector3(lev, 0.02, syv), Vector3(0, h - 0.01, syv / 2.0), kuori)
	S.laatikko(n, Vector3(lev, 0.02, syv), Vector3(0, 0.07, syv / 2.0), kuori)
	S.laatikko(n, Vector3(lev - 0.04, h - 0.1, 0.01), Vector3(0, 0.06 + (h - 0.06) / 2.0, 0.005), muovi(Color(0.2, 0.2, 0.22), 0.6))
	S.este(n, Vector3(lev, h, syv), Vector3(0, h / 2.0, syv / 2.0))
	var e := S.Era.new()
	var v := S.Era.new()
	var zf := syv - 0.02  # etulevyjen etupinta
	var u := 0.0445
	# [korkeus U, väri, laji]: 0 sokea, 1 tuuletusraot, 2 vahvistin, 3 prosessori (mittarit), 4 kytkentäpaneeli, 5 viritin, 6 jinglesoitin
	var laitteet := [[2, Color(0.12, 0.12, 0.13), 1], [3, Color(0.1, 0.1, 0.11), 2], [1, Color(0.3, 0.3, 0.32), 0], [2, Color(0.62, 0.63, 0.65), 3],
		[2, Color(0.16, 0.2, 0.3), 3], [1, Color(0.1, 0.1, 0.11), 4], [2, Color(0.12, 0.12, 0.13), 5], [1, Color(0.3, 0.3, 0.32), 0],
		[4, Color(0.66, 0.65, 0.6), 6], [2, Color(0.12, 0.12, 0.13), 1], [2, Color(0.3, 0.3, 0.32), 0]]
	var y := 0.09
	for l: Array in laitteet:
		var lh: float = l[0] * u
		var c: Color = l[1]
		var yc := y + lh / 2.0
		e.laatikko(Vector3(0.482, lh - 0.003, 0.012), Vector3(0, yc, zf - 0.006), c)
		for sx: float in [-1.0, 1.0]:
			e.lierio(0.004, 0.004, 0.012, Vector3(sx * 0.228, yc + lh / 2.0 - 0.012, zf), Color(0.75, 0.75, 0.75), Vector3(90, 0, 0), 6)
			e.lierio(0.004, 0.004, 0.012, Vector3(sx * 0.228, yc - lh / 2.0 + 0.012, zf), Color(0.75, 0.75, 0.75), Vector3(90, 0, 0), 6)
		match int(l[2]):
			1:
				for r in int(lh / 0.016) - 1:
					e.laatikko(Vector3(0.36, 0.006, 0.012), Vector3(0, y + 0.014 + r * 0.016, zf), Color(0.02, 0.02, 0.02))
			2:
				for sx: float in [-1.0, 1.0]:
					e.lierio(0.022, 0.024, 0.024, Vector3(sx * 0.1, yc - 0.015, zf + 0.004), Color(0.2, 0.2, 0.22), Vector3(90, 0, 0), 16)
					e.laatikko(Vector3(0.016, 0.085, 0.03), Vector3(sx * 0.2, yc, zf + 0.008), Color(0.7, 0.7, 0.72))  # kantokahvat
					for s in 6:
						v.laatikko(Vector3(0.01, 0.006, 0.012), Vector3(sx * 0.1 - 0.03 + s * 0.012, yc + 0.04, zf), Color(0.2, 0.95, 0.35) if s < 4 else Color(0.35, 0.3, 0.05))
				v.laatikko(Vector3(0.012, 0.012, 0.012), Vector3(0, yc + 0.03, zf), Color(1.0, 0.3, 0.2))
			3:
				for q in 5:
					e.lierio(0.011, 0.012, 0.02, Vector3(-0.18 + q * 0.05, yc - 0.012, zf + 0.004), Color(0.1, 0.1, 0.11) if c.r > 0.4 else Color(0.75, 0.75, 0.77), Vector3(90, 0, 0), 12)
				e.laatikko(Vector3(0.13, 0.05, 0.012), Vector3(0.14, yc, zf), Color(0.03, 0.03, 0.035))
				for rivi in 2:
					for s in 10:
						var lc := Color(0.2, 0.95, 0.35) if s < 6 else (Color(1.0, 0.85, 0.2) if s < 8 else Color(1.0, 0.2, 0.15))
						v.laatikko(Vector3(0.008, 0.008, 0.012), Vector3(0.086 + s * 0.012, yc + 0.01 - rivi * 0.02, zf + 0.006), lc if s < 7 - rivi * 2 else lc.darkened(0.78))
			4:
				for r in 2:
					for q in 20:
						e.lierio(0.005, 0.005, 0.012, Vector3(-0.2 + q * 0.021, yc + 0.009 - r * 0.018, zf), Color(0.02, 0.02, 0.02) if (q * 3 + r) % 7 != 0 else Color(0.8, 0.2, 0.15), Vector3(90, 0, 0), 8)
			5:
				e.laatikko(Vector3(0.2, 0.04, 0.012), Vector3(-0.08, yc + 0.006, zf), Color(0.03, 0.03, 0.035))
				for s in 16:
					v.laatikko(Vector3(0.002, 0.012 + 0.008 * float(s % 4 == 0), 0.012), Vector3(-0.168 + s * 0.012, yc + 0.006, zf + 0.006), Color(0.95, 0.75, 0.3))
				v.laatikko(Vector3(0.003, 0.034, 0.012), Vector3(-0.058, yc + 0.006, zf + 0.007), Color(1.0, 0.25, 0.15))  # viritysosoitin
				e.lierio(0.022, 0.024, 0.024, Vector3(0.14, yc, zf + 0.004), Color(0.7, 0.7, 0.72), Vector3(90, 0, 0), 18)
				v.laatikko(Vector3(0.01, 0.006, 0.012), Vector3(0.06, yc + 0.02, zf), Color(1.0, 0.25, 0.15))  # stereo
			6:
				for q in 3:
					var x := -0.15 + q * 0.15
					e.laatikko(Vector3(0.11, 0.03, 0.012), Vector3(x, yc + 0.03, zf), Color(0.03, 0.03, 0.035))  # kasettiaukko
					e.laatikko(Vector3(0.1, 0.02, 0.05), Vector3(x, yc + 0.03, zf - 0.005 + (0.02 if q != 1 else 0.0)), Color(0.85, 0.85, 0.8) if q != 1 else Color(0.3, 0.3, 0.3))  # jinglekasetti puoliksi ulkona
					v.laatikko(Vector3(0.03, 0.022, 0.014), Vector3(x - 0.03, yc - 0.035, zf), Color(0.2, 0.9, 0.35) if q == 0 else Color(0.1, 0.3, 0.14))
					e.laatikko(Vector3(0.03, 0.022, 0.014), Vector3(x + 0.012, yc - 0.035, zf), Color(0.8, 0.15, 0.1))
					e.laatikko(Vector3(0.022, 0.022, 0.014), Vector3(x + 0.044, yc - 0.035, zf), Color(0.9, 0.8, 0.25))
		y += lh
	e.valmis(n, "Laitteet")
	v.valmis(n, "Valot", valo_mat())
	return n


## Kelanauhuri pyörillä kulkevalla laitepöydällä (takapinta z = 0, etu +Z): pöytä 0,6 x 0,5 x 0,44 ja sen päällä 12° taakse
## kallistettu nauhuri: kelat (täysi ja vajaa), nauha äänipäiden kautta, VU-mittarit, nupit ja painikkeet. Alahyllyllä nauhakoteloita.
static func kelanauhuri() -> Node3D:
	var n := Node3D.new()
	n.name = "Kelanauhuri"
	var lev := 0.6
	var syv := 0.44
	var ph := 0.5
	var lam := muovi(Color(0.72, 0.7, 0.65), 0.6)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [0.04, syv - 0.04]:
			K.putki(n, Vector3(sx * (lev / 2.0 - 0.03), 0.06, sz), Vector3(sx * (lev / 2.0 - 0.03), ph - 0.02, sz), 0.011, K.kromi(), 8)
			S.osa(n, B.cyl(0.028, 0.028, 0.022, 12), Vector3(sx * (lev / 2.0 - 0.03), 0.028, sz), muovi(Color(0.06, 0.06, 0.06), 0.7), Vector3(0, 0, 90))
	S.laatikko(n, Vector3(lev, 0.022, syv), Vector3(0, ph - 0.011, syv / 2.0), lam)
	S.laatikko(n, Vector3(lev - 0.02, 0.018, syv - 0.02), Vector3(0, 0.16, syv / 2.0), lam)
	S.este(n, Vector3(lev, 0.95, syv), Vector3(0, 0.475, syv / 2.0))
	var e := S.Era.new()
	for i in 5:  # nauhakotelot alahyllyllä
		e.laatikko(Vector3(0.19, 0.022, 0.19), Vector3(-0.14 + 0.012 * float(i % 2), 0.181 + i * 0.023, syv / 2.0), [Color(0.75, 0.2, 0.15), Color(0.9, 0.88, 0.8), Color(0.2, 0.35, 0.6), Color(0.9, 0.88, 0.8), Color(0.85, 0.7, 0.25)][i], Vector3(0, -6.0 + 5.0 * i, 0))
	e.laatikko(Vector3(0.19, 0.19, 0.022), Vector3(0.13, 0.265, syv / 2.0 - 0.05), Color(0.9, 0.88, 0.8), Vector3(-14, 0, 0))
	e.valmis(n, "Kotelot")
	var r := Node3D.new()
	r.name = "Nauhuri"
	r.position = Vector3(0, ph, syv / 2.0 - 0.02)
	r.rotation.x = deg_to_rad(-12.0)
	n.add_child(r)
	var runko := muovi(Color(0.16, 0.16, 0.18), 0.5)
	for sx: float in [-1.0, 1.0]:  # kallistus nostaa etureunan 2 cm pöydästä: kumijalat alle
		S.osa(n, B.cyl(0.014, 0.016, 0.024, 10), Vector3(sx * 0.17, ph + 0.01, syv / 2.0 + 0.06), muovi(Color(0.05, 0.05, 0.05), 0.8))
	S.laatikko(r, Vector3(0.46, 0.43, 0.18), Vector3(0, 0.215, 0), runko)
	S.laatikko(r, Vector3(0.44, 0.41, 0.012), Vector3(0, 0.215, 0.09), muovi(Color(0.72, 0.73, 0.75), 0.35, 0.6))  # alumiininen etulevy, etupinta z 0,096
	for sx: float in [-1.0, 1.0]:
		S.puu(r, Vector3(0.016, 0.44, 0.19), Vector3(sx * 0.238, 0.215, 0), Color(0.42, 0.27, 0.15))
	var zf := 0.096
	var f := S.Era.new()
	var v := S.Era.new()
	var kela := [Vector3(-0.108, 0.31, 0), Vector3(0.108, 0.31, 0)]
	for i in 2:
		var kp: Vector3 = kela[i]
		var nauha_r := 0.072 if i == 0 else 0.04
		f.lierio(nauha_r, nauha_r, 0.012, kp + Vector3(0, 0, zf + 0.008), Color(0.3, 0.19, 0.12), Vector3(90, 0, 0), 28)  # nauhapakka
		f.lierio(0.024, 0.024, 0.03, kp + Vector3(0, 0, zf + 0.016), Color(0.8, 0.8, 0.82), Vector3(90, 0, 0), 16)  # napa
		var kehä := TorusMesh.new()
		kehä.inner_radius = 0.083
		kehä.outer_radius = 0.09
		kehä.rings = 32
		kehä.ring_segments = 4
		f.b.add(kehä, Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0)), kp + Vector3(0, 0, zf + 0.022)), Color(0.82, 0.82, 0.84))
		for s in 3:
			var a := TAU * s / 3.0 + 0.5 * i
			f.laatikko(Vector3(0.024, 0.064, 0.004), kp + Vector3(sin(a) * 0.054, cos(a) * 0.054, zf + 0.022), Color(0.82, 0.82, 0.84), Vector3(0, 0, -rad_to_deg(a)))
	f.laatikko(Vector3(0.15, 0.05, 0.03), Vector3(0, 0.16, zf + 0.012), Color(0.1, 0.1, 0.11))  # äänipääkotelo
	f.laatikko(Vector3(0.09, 0.03, 0.012), Vector3(0, 0.16, zf + 0.03), Color(0.75, 0.75, 0.77))
	for sx: float in [-1.0, 1.0]:  # nauha keloilta ohjainrullien kautta äänipäille
		f.lierio(0.009, 0.009, 0.03, Vector3(sx * 0.105, 0.185, zf + 0.012), Color(0.8, 0.8, 0.82), Vector3(90, 0, 0), 10)
		f.laatikko(Vector3(0.002, 0.07, 0.007), Vector3(sx * (0.113 + (0.066 if sx < 0.0 else 0.034)) + 0.0, 0.235, zf + 0.012), Color(0.3, 0.19, 0.12), Vector3(0, 0, 0))
		f.laatikko(Vector3(0.036, 0.002, 0.007), Vector3(sx * 0.09, 0.178, zf + 0.012), Color(0.3, 0.19, 0.12))
	for sx: float in [-1.0, 1.0]:
		f.laatikko(Vector3(0.075, 0.05, 0.012), Vector3(sx * 0.065, 0.085, zf), Color(0.05, 0.05, 0.055))
		v.laatikko(Vector3(0.062, 0.038, 0.012), Vector3(sx * 0.065, 0.085, zf + 0.006), Color(0.98, 0.9, 0.62))
		v.laatikko(Vector3(0.002, 0.03, 0.012), Vector3(sx * 0.065 - 0.008, 0.085, zf + 0.012), Color(0.1, 0.08, 0.06), Vector3(0, 0, 24))
		f.lierio(0.014, 0.015, 0.022, Vector3(sx * 0.17, 0.085, zf + 0.005), Color(0.12, 0.12, 0.13), Vector3(90, 0, 0), 14)
	for q in 5:
		f.laatikko(Vector3(0.03, 0.02, 0.016), Vector3(-0.08 + q * 0.04, 0.03, zf + 0.002), Color(0.8, 0.2, 0.15) if q == 0 else Color(0.85, 0.85, 0.83))
	f.laatikko(Vector3(0.036, 0.014, 0.012), Vector3(0.17, 0.03, zf), Color(0.03, 0.03, 0.035))  # laskuri
	v.laatikko(Vector3(0.026, 0.008, 0.012), Vector3(0.17, 0.03, zf + 0.006), Color(0.95, 0.93, 0.85))
	f.valmis(r, "Osat")
	v.valmis(r, "Valot", valo_mat())
	return n


## Juontajan toimistotuoli (juuri lattialla istuimen keskellä, etu -Z eli pöytään päin): viisihaarainen pyöräjalka, kaasujousi,
## kangasverhoiltu istuin (yläpinta istuin_h) ja selkänoja. Mitoitettu istujan mitatun pinnan mukaan (Sitting_Idle, Pose.limb_points
## tuolin kehyksessä): pakaran ja alaselän takapinta z +0,144 (y 0,55–0,65), yläselkä +0,02 (y 1,05), reiden alapinta y 0,477–0,496
## kun z -0,30…+0,10, pohkeen takapinta z -0,31 ja kantapäät z -0,31 (x ±0,19). Selkänojan etupinta on siksi z +0,173…+0,217 eikä
## juontaja nojaa siihen (hän on kumartunut pöytään päin), ja pyörät jäävät 4 cm kantapäiden taakse.
static func tuoli(istuin_h := 0.48, kv := Color(0.15, 0.2, 0.35)) -> Node3D:
	var n := Node3D.new()
	n.name = "Toimistotuoli"
	var musta := muovi(Color(0.08, 0.08, 0.09), 0.5)
	var km := K.kangas(kv, 0, kv.lightened(0.28), kv.darkened(0.35), 0.03, 0.2)
	for k in 5:
		var a := TAU * k / 5.0
		var paa := Vector3(sin(a) * 0.3, 0.05, cos(a) * 0.3)
		K.putki(n, Vector3(sin(a) * 0.02, 0.075, cos(a) * 0.02), paa, 0.016, musta, 8)
		S.osa(n, B.cyl(0.011, 0.011, 0.03, 8), paa + Vector3(0, -0.012, 0), musta)
		var pyora := S.osa(n, B.cyl(0.025, 0.025, 0.036, 14), Vector3(paa.x, 0.025, paa.z), muovi(Color(0.04, 0.04, 0.04), 0.7), Vector3(0, 0, 90))
		pyora.rotation.y = a  # akseli kohtisuoraan haaraa vastaan
	S.osa(n, B.cyl(0.03, 0.036, 0.05, 14), Vector3(0, 0.08, 0), musta)
	S.osa(n, B.cyl(0.025, 0.025, 0.2, 12), Vector3(0, 0.2, 0), musta)  # kaasujousen suojaputki
	S.osa(n, B.cyl(0.014, 0.014, istuin_h - 0.38, 10), Vector3(0, 0.3 + (istuin_h - 0.38) / 2.0, 0), K.kromi())
	S.laatikko(n, Vector3(0.2, 0.03, 0.22), Vector3(0, istuin_h - 0.1, 0), musta)  # istuimen koneisto
	K.putki(n, Vector3(0.09, istuin_h - 0.1, 0.03), Vector3(0.26, istuin_h - 0.105, 0.03), 0.006, musta, 6)  # säätövipu
	S.laatikko(n, Vector3(0.46, 0.018, 0.44), Vector3(0, istuin_h - 0.078, -0.02), musta)  # istuimen kuori
	var ist := S.osa(n, S.pehmuste(Vector3(0.48, 0.07, 0.46), 0.03, 0.006), Vector3(0, istuin_h - 0.035, -0.02), km)
	ist.name = "Istuintyyny"
	ist.set_meta("pehmea", 0.03)  # vaahtomuovityyny painuu istujan alla
	var m := Muoto.new()
	m.putki([Vector3(0, istuin_h - 0.1, 0.08), Vector3(0, istuin_h - 0.095, 0.25), Vector3(0, istuin_h - 0.03, 0.292), Vector3(0, istuin_h + 0.24, 0.277)],
		0.014, musta, 8, 5)
	m.solmu(n, "Selkatuki")
	# Selkänoja kallistuu 6° taakse (yläreuna +Z): etupinta alhaalla z 0,173 ja ylhäällä 0,217
	var selka := Node3D.new()
	selka.name = "Selkanoja"
	selka.position = Vector3(0, istuin_h + 0.36, 0.23)
	selka.rotation.x = deg_to_rad(6.0)
	n.add_child(selka)
	var st := S.osa(selka, S.pehmuste(Vector3(0.42, 0.42, 0.07), 0.035), Vector3.ZERO, km)
	st.name = "Selkatyyny"
	st.set_meta("pehmea", 0.03)
	# Muovikuori: pyöristetty, tyynyä 5 mm leveämpi (reunus näkyy edestä), takana vaakaurat ja tukivarren kiinnityslevy
	var kuori := muovi(Color(0.13, 0.13, 0.15), 0.42)
	S.osa(selka, S.pehmuste(Vector3(0.43, 0.43, 0.036), 0.016), Vector3(0, 0, 0.03), kuori)
	for k in 3:
		S.laatikko(selka, Vector3(0.3, 0.012, 0.006), Vector3(0, 0.07 + k * 0.045, 0.05), muovi(Color(0.07, 0.07, 0.08), 0.6))
	S.laatikko(selka, Vector3(0.1, 0.13, 0.012), Vector3(0, -0.12, 0.054), musta)  # tukivarren kiinnityslevy
	return n


## Luurin kierrejohto puhelun ajaksi: yksikköpituinen verkko paikallisen Y:n suuntaan (-0,5…+0,5), kaari roikkuu paikalliseen +X:ään.
## Peli asettaa kannan: Y = väli luurista puhelimeen (koko pituus), X = roikkuman suunta. pituus = arvioitu väli (kierrosten tiheys).
static func puhelujohto(c: Color, pituus := 1.4, roikkuma := 0.14) -> MeshInstance3D:
	var polku := PackedVector3Array()
	for i in 13:
		var t := i / 12.0
		polku.append(Vector3(roikkuma * 4.0 * t * (1.0 - t), t - 0.5, 0))
	var mi := K.kierrejohto(polku, 0.0065, 0.0018, 75.0 * pituus, c)
	mi.name = "Puhelujohto"
	mi.set_meta("pehmea", true)  # pehmeä johto saa hipoa kättä ja hihaa
	return mi


## Tarkkailukaiutin seinätelineessä (takapinta z = 0, juuri telineen kiinnityskohdassa, etu +Z): kotelo on kallistettu 12° alas
## juontajaan päin; bassoelementti, diskantti, refleksiputki ja merkkivalo.
static func tarkkailukaiutin() -> Node3D:
	var n := Node3D.new()
	n.name = "Kaiutin"
	var tumma := muovi(Color(0.1, 0.1, 0.11), 0.6)
	S.laatikko(n, Vector3(0.08, 0.12, 0.012), Vector3(0, 0, 0.006), tumma)  # seinälevy
	K.putki(n, Vector3(0, 0, 0.01), Vector3(0, -0.02, 0.09), 0.012, tumma, 8)
	var k := Node3D.new()
	k.name = "Kotelo"
	k.position = Vector3(0, -0.02, 0.17)
	k.rotation.x = deg_to_rad(12.0)  # etulevy (+Z) kääntyy alaspäin; takakulma jää 3,5 cm irti seinästä
	n.add_child(k)
	S.laatikko(k, Vector3(0.24, 0.36, 0.2), Vector3.ZERO, muovi(Color(0.15, 0.13, 0.12), 0.75))
	var e := S.Era.new()
	e.laatikko(Vector3(0.22, 0.34, 0.012), Vector3(0, 0, 0.1), Color(0.07, 0.07, 0.08))  # etulevy, etupinta z 0,106
	e.lierio(0.085, 0.085, 0.012, Vector3(0, -0.06, 0.108), Color(0.17, 0.17, 0.18), Vector3(90, 0, 0), 24)  # elementin kehys
	e.lierio(0.064, 0.064, 0.012, Vector3(0, -0.06, 0.114), Color(0.3, 0.3, 0.32), Vector3(90, 0, 0), 24)  # kartio
	e.lierio(0.024, 0.024, 0.012, Vector3(0, -0.06, 0.12), Color(0.1, 0.1, 0.11), Vector3(90, 0, 0), 14)  # pölykuppi
	e.lierio(0.032, 0.032, 0.012, Vector3(0, 0.1, 0.108), Color(0.2, 0.2, 0.22), Vector3(90, 0, 0), 18)  # diskantin levy
	e.lierio(0.014, 0.014, 0.012, Vector3(0, 0.1, 0.114), Color(0.75, 0.75, 0.78), Vector3(90, 0, 0), 12)
	e.lierio(0.014, 0.014, 0.012, Vector3(0.075, 0.13, 0.108), Color(0.02, 0.02, 0.02), Vector3(90, 0, 0), 12)  # refleksiputki
	e.valmis(k, "Elementit")
	var v := S.Era.new()
	v.laatikko(Vector3(0.008, 0.008, 0.012), Vector3(-0.085, 0.145, 0.108), Color(0.3, 1.0, 0.4))
	v.valmis(k, "Valo", valo_mat())
	return n
