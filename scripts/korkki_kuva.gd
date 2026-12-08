extends RefCounted
## Kruunukorkin kansikuva (#290): yksi piirto päiväkirjan korkkikansiolle (journal.gd) ja korkkiläpsyn 3D-korkkien
## tekstuurille (korkki_game.gd). Esikuvat: käyttäjän kuvat 90-luvun suomalaisista kaljakorkeista (Lapin Kulta, Olvi,
## Urho, Karhu, Koff, Karjala, Lahden Erikois; 8.12.2026) ja Wikimedia Commonsin korkit (luokat Beer caps ja Crown
## corks: Lapin Kulta, Tornion Panimo, Aldaris, Jelen, Jooris, limukorkit). Tyypillistä: kultainen tai hopeinen
## rihlattu helma, maalattu kansi ohuella reunarenkaalla, nimi isolla (kaksirivinen tai banderollissa), verotusluokka
## roomalaisin numeroin (I, III, IVA), kaariteksti, tunnus (karhu edestä, kruunu) ja kulunut maali, jonka alta paistaa
## metalli. Merkit ja tunnukset ovat pelin omia parodioita (korkit.gd BRANDS).
## Tasot: juhannuskorkissa keltainen aurinkokehä ja JUHANNUS, virhepainoksessa painatus on siirtynyt, ylösalaisin ja
## väärän värinen (haalea haamu oikealla paikalla).

const Korkit := preload("res://scripts/korkit.gd")

const GOLD := Color(0.82, 0.66, 0.3)
const SILVER := Color(0.78, 0.79, 0.8)

## Merkin ulkoasu: helma (metalli), pohja, reunarengas, teksti, korostus, kaariteksti ylhäällä ja alhaalla, nimi
## (keski; "|" = rivinvaihto), nimen reunaväri, verotusluokka (väri luokka_vari, oletus korostus), tunnus, kirjaintyyli ja kulumisaste 0..1.
const DESIGN := {
	"kontio": {"helma": GOLD, "pohja": Color(0.07, 0.07, 0.07), "reuna": GOLD, "teksti": Color(0.96, 0.9, 0.78),
		"korostus": Color(0.42, 0.26, 0.14), "yla": "", "ala": "TÄYTTÄ KONTIOTA", "keski": "", "keski_reuna": Color.BLACK,
		"luokka": "", "tunnus": "karhu", "tyyli": "bold", "kulunut": 0.35},
	"lapin_kuuma": {"helma": GOLD, "pohja": Color(0.1, 0.16, 0.36), "reuna": GOLD, "teksti": Color(1, 1, 1),
		"korostus": GOLD, "yla": "", "ala": "", "keski": "LAPIN|KUUMA", "keski_reuna": Color(0.05, 0.08, 0.2),
		"luokka": "IVA", "tunnus": "", "tyyli": "bold", "kulunut": 0.5},
	"koffi": {"helma": SILVER, "pohja": Color(0.8, 0.1, 0.1), "reuna": Color(0.96, 0.96, 0.96), "teksti": Color(1, 1, 1),
		"korostus": Color(0.12, 0.22, 0.6), "yla": "", "ala": "", "keski": "KOFFI", "keski_reuna": Color(0.12, 0.22, 0.6),
		"luokka": "III", "luokka_vari": Color(1, 1, 1), "tunnus": "kruunu", "tyyli": "bold", "kulunut": 0.25},
	"jaffis": {"helma": SILVER, "pohja": Color(0.96, 0.52, 0.08), "reuna": Color(1, 0.96, 0.88), "teksti": Color(1, 1, 1),
		"korostus": Color(0.98, 0.78, 0.2), "yla": "APPELSIINI", "ala": "LIMONADI", "keski": "Jaffis",
		"keski_reuna": Color(0.6, 0.25, 0.02), "luokka": "", "tunnus": "appelsiini", "tyyli": "script", "kulunut": 0.2},
	"kolaa": {"helma": SILVER, "pohja": Color(0.72, 0.06, 0.08), "reuna": Color(0.98, 0.97, 0.95), "teksti": Color(1, 1, 1),
		"korostus": Color(1, 1, 1), "yla": "", "ala": "VIRKISTÄVÄ", "keski": "Kolaa", "keski_reuna": Color(0.4, 0.02, 0.03),
		"luokka": "", "tunnus": "aalto", "tyyli": "script", "kulunut": 0.2},
	"pantteri": {"helma": SILVER, "pohja": Color(0.1, 0.1, 0.11), "reuna": Color(0.96, 0.8, 0.12), "teksti": Color(0.98, 0.86, 0.2),
		"korostus": Color(0.3, 0.3, 0.33), "yla": "PANTTERI", "ala": "LIMU · VAHVA", "keski": "", "keski_reuna": Color.BLACK,
		"luokka": "", "tunnus": "pantteri", "tyyli": "bold", "kulunut": 0.3},
	"mmkorkki": {"helma": GOLD, "pohja": Color(0.86, 0.66, 0.18), "reuna": Color(0.98, 0.9, 0.56), "teksti": Color(0.25, 0.16, 0.05),
		"korostus": Color(0.1, 0.22, 0.55), "yla": "MAAILMANMESTARIT", "ala": "TUKHOLMA 1995", "keski": "",
		"keski_reuna": Color.BLACK, "luokka": "", "tunnus": "mm", "tyyli": "bold", "kulunut": 0.1},
}

static var _bold: SystemFont
static var _script: SystemFont


static func _fonts() -> void:
	if _bold != null:
		return
	_bold = SystemFont.new()
	_bold.font_names = PackedStringArray(["Arial Black", "Impact", "Helvetica Neue", "Arial", "DejaVu Sans"])
	_bold.font_weight = 900
	_script = SystemFont.new()
	_script.font_names = PackedStringArray(["Brush Script MT", "Segoe Script", "Snell Roundhand", "Lobster", "DejaVu Serif"])
	_script.font_weight = 700
	_script.font_italic = true


## Helman (rihlattu metallikylki) väri: korkkiläpsyn 3D-korkin kylki.
static func skirt_color(key: String) -> Color:
	return DESIGN.get(key.split(":")[0], DESIGN.mmkorkki).helma


## Korkki päältä: c = keskipiste, r = kannen säde (rihlat ulottuvat r * 1.1:een). skirt: rihlattu helma ja varjo
## (päiväkirja); ilman helmaa vain kansi (3D-korkin kansitekstuuri, jonka kylki on omaa geometriaa).
static func draw_cap(ci: CanvasItem, c: Vector2, r: float, key: String, skirt := true) -> void:
	_fonts()
	var p := key.split(":")
	var d: Dictionary = DESIGN.get(p[0], DESIGN.mmkorkki)
	var taso: String = p[1] if p.size() > 1 else "tavallinen"
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	if skirt:
		_skirt(ci, c, r, d.helma)
	# Kannen metallireuna ja maalattu kansi ohuella reunarenkaalla.
	ci.draw_circle(c, r, (d.helma as Color).darkened(0.1))
	ci.draw_circle(c, r * 0.94, d.pohja)
	ci.draw_arc(c, r * 0.88, 0, TAU, 64, d.reuna, maxf(1.0, r * 0.035), true)
	if taso == "juhla":
		_juhla(ci, c, r)
	if taso == "virhe":
		_print(ci, Transform2D(0.0, c), r, d, taso, Color(1, 1, 1, 0.16))  # haamu oikealla paikalla
		var off := Vector2.from_angle(rng.randf() * TAU) * r * 0.12
		_print(ci, Transform2D(PI + rng.randf_range(-0.2, 0.2), c + off), r, d, taso, Color(0.2, 0.9, 0.45))
	else:
		_print(ci, Transform2D(0.0, c), r, d, taso, Color.WHITE)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_wear(ci, c, r, d, rng)
	# Kiilto (valo vasemmalta ylhäältä) ja varjo oikealla alhaalla.
	ci.draw_arc(c, r * 0.7, PI * 1.08, PI * 1.5, 24, Color(1, 1, 1, 0.16), r * 0.2, true)
	ci.draw_arc(c, r * 0.9, PI * 0.12, PI * 0.75, 24, Color(0, 0, 0, 0.16), r * 0.1, true)


## Kulunut maali: reunoilta ja satunnaisista kohdista lakka on hankautunut, ja alta näkyy helman metalli; lisäksi
## ohuita naarmuja. Määrä merkin kulunut-arvosta, paikat siemenestä (sama korkki näyttää aina samalta).
static func _wear(ci: CanvasItem, c: Vector2, r: float, d: Dictionary, rng: RandomNumberGenerator) -> void:
	var metal: Color = (d.helma as Color).lightened(0.1)
	var w: float = d.kulunut
	for i in int(8 + 40 * w):
		var a := rng.randf() * TAU
		var rr := r * (0.92 - pow(rng.randf(), 2.0) * 0.8)
		var sz := r * rng.randf_range(0.01, 0.035) * (1.0 + w)
		ci.draw_circle(c + Vector2(cos(a), sin(a)) * rr, sz, Color(metal, rng.randf_range(0.35, 0.8) * w + 0.15))
	for i in int(2 + 6 * w):
		var a := rng.randf() * TAU
		ci.draw_arc(c, r * rng.randf_range(0.86, 0.93), a, a + rng.randf_range(0.2, 0.7), 8, Color(metal, 0.6 * w + 0.2),
			maxf(1.0, r * 0.03), true)
	for i in 3 + rng.randi() % 3:
		var a := rng.randf() * TAU
		var q := c + Vector2(cos(a), sin(a)) * r * rng.randf_range(0.2, 0.85)
		var dir := Vector2.from_angle(rng.randf() * TAU) * r * rng.randf_range(0.06, 0.18)
		ci.draw_line(q, q + dir, Color(metal, 0.5), maxf(0.6, r * 0.012), true)


## Rihlattu metallihelma (21 rihlaa kuten oikeassa kruunukorkissa): varjo, rihlojen sävytys valosta (vasen ylä)
## ja taitteiden tummat viivat.
static func _skirt(ci: CanvasItem, c: Vector2, r: float, metal: Color) -> void:
	ci.draw_circle(c + Vector2(r * 0.08, r * 0.12), r * 1.12, Color(0, 0, 0, 0.3))
	var n := 21
	for i in n:
		var a0 := (i - 0.5) * TAU / n
		var a1 := (i + 0.5) * TAU / n
		var am := i * TAU / n
		var lit := 0.5 + 0.5 * cos(am + PI * 0.75)
		for half in 2:  # rihlan kaksi puolta: valoon päin vaalea, poispäin tumma (taite keskellä)
			var b0 := a0 if half == 0 else am
			var b1 := am if half == 0 else a1
			var k := lit * (1.0 if half == 0 else 0.55)
			var col := metal.darkened(0.5).lerp(metal.lightened(0.45), k)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(cos(b0), sin(b0)) * r * 0.97,
				c + Vector2(cos(b0 + (0.04 if half == 0 else 0.0)), sin(b0 + (0.04 if half == 0 else 0.0))) * r * 1.1,
				c + Vector2(cos(b1 - (0.04 if half == 1 else 0.0)), sin(b1 - (0.04 if half == 1 else 0.0))) * r * 1.1,
				c + Vector2(cos(b1), sin(b1)) * r * 0.97]), col)
	ci.draw_arc(c, r * 1.1, 0, TAU, 63, metal.darkened(0.55), maxf(0.8, r * 0.02), true)


## Juhannuskorkki: keltainen aurinkokehä reunarenkaan sisällä.
static func _juhla(ci: CanvasItem, c: Vector2, r: float) -> void:
	var gold := Color(1.0, 0.84, 0.2)
	for i in 24:
		var a := i * TAU / 24.0
		var w := 0.06 if i % 2 == 0 else 0.035
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(cos(a - w), sin(a - w)) * r * 0.64,
			c + Vector2(cos(a), sin(a)) * r * (0.84 if i % 2 == 0 else 0.76), c + Vector2(cos(a + w), sin(a + w)) * r * 0.64]), Color(gold, 0.8))


## Painatus kehyksessä xf (keskipiste ja kierto; virhepainoksessa siirretty): kaaritekstit, tunnus, nimi ja luokka.
## tint: valkoinen = merkin omat värit, muuten kaikki tällä värillä (haamu tai väärä väri).
static func _print(ci: CanvasItem, xf: Transform2D, r: float, d: Dictionary, taso: String, tint: Color) -> void:
	var tc: Color = d.teksti if tint == Color.WHITE else tint
	var size := maxi(5, int(r * 0.19))
	var ala: String = "JUHANNUS" if taso == "juhla" else d.ala
	if String(d.yla) != "":
		arc_text(ci, xf, r * 0.7, d.yla, _bold, size, tc, true)
	if ala != "":
		arc_text(ci, xf, r * 0.7, ala, _bold, maxi(5, int(size * 0.85)), tc, false)
	ci.draw_set_transform_matrix(xf)
	_emblem(ci, r, d, tint)
	var keski: String = d.keski
	if keski != "":
		var f: Font = _script if d.tyyli == "script" else _bold
		var lines := keski.split("|")
		var fs := int(r * (0.46 if d.tyyli == "script" else (0.36 if lines.size() > 1 else 0.4)))
		var lh := fs * 0.92
		var y0 := -lh * (lines.size() - 1) / 2.0 + (r * 0.12 if d.tunnus in ["kruunu", "aalto"] else 0.0) \
			- (r * 0.12 if String(d.luokka) != "" else 0.0)
		var oc: Color = d.keski_reuna if tint == Color.WHITE else Color(0, 0, 0, 0)
		for i in lines.size():
			_text_center(ci, xf, Vector2(0, y0 + i * lh), lines[i], f, fs, r * 1.5, tc, oc)
	var luokka: String = d.luokka
	if luokka != "":
		var lc: Color = d.get("luokka_vari", d.korostus) if tint == Color.WHITE else tint
		_text_center(ci, xf, Vector2(0, r * (0.52 if keski.contains("|") else 0.5)), luokka, _bold, int(r * 0.28), r, lc,
			(d.pohja as Color).darkened(0.5) if tint == Color.WHITE else Color(0, 0, 0, 0))


## Teksti keskitettynä kohtaan pos (kehyksessä xf; pos on kirjainten keskilinja), kapenee leveyteen max_w ja saa
## ääriviivan (outline, läpinäkyvä = ei).
static func _text_center(ci: CanvasItem, xf: Transform2D, pos: Vector2, text: String, f: Font, fs: int, max_w: float,
		col: Color, outline: Color) -> void:
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var k := minf(1.0, max_w / maxf(w, 1.0))
	ci.draw_set_transform_matrix(xf * Transform2D(0.0, Vector2(k, 1.0), 0.0, pos))
	var at := Vector2(-w / 2.0, fs * 0.36)
	if outline.a > 0.0:
		ci.draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, fs / 5), outline)
	ci.draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	ci.draw_set_transform_matrix(xf)


## Teksti kaarelle kehyksessä xf: top = yläkaari (luetaan vasemmalta oikealle), muuten alakaari (luetaan vasemmalta
## oikealle, kirjaimet pystyssä). Kirjainten keskilinja on säteellä radius; liian pitkä teksti pienenee.
static func arc_text(ci: CanvasItem, xf: Transform2D, radius: float, text: String, f: Font, size: int, col: Color, top: bool) -> void:
	var widths: Array[float] = []
	var total := 0.0
	var gap := size * 0.12
	for ch in text:
		var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + gap
		widths.append(w)
		total += w
	var span := total / radius
	if span > PI * 0.9 and size > 4:
		arc_text(ci, xf, radius, text, f, maxi(4, int(size * PI * 0.9 / span)), col, top)
		return
	var acc := 0.0
	var i := 0
	for ch in text:
		var w: float = widths[i]
		var a: float
		var rot: float
		if top:
			a = -PI / 2.0 - span / 2.0 + (acc + w / 2.0) / radius
			rot = a + PI / 2.0
		else:
			a = PI / 2.0 + span / 2.0 - (acc + w / 2.0) / radius
			rot = a - PI / 2.0
		ci.draw_set_transform_matrix(xf * Transform2D(rot, Vector2(cos(a), sin(a)) * radius))
		ci.draw_string(f, Vector2(-(w - gap) / 2.0, size * 0.36), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
		acc += w
		i += 1
	ci.draw_set_transform_matrix(xf)


## Merkin tunnus keskelle (paikallinen kehys: origo = kannen keskipiste, säde r). tint kuten _print.
static func _emblem(ci: CanvasItem, r: float, d: Dictionary, tint: Color) -> void:
	var c := Vector2.ZERO
	var acc: Color = d.korostus
	var txt: Color = d.teksti
	var bg: Color = d.pohja
	var dark := bg.darkened(0.6)
	if tint != Color.WHITE:
		acc = tint
		txt = tint
		dark = Color(tint, tint.a * 0.6)
	var s := r * 0.4
	match String(d.tunnus):
		"karhu":
			# Karhun pää edestä (esikuva Karhu-korkit): pyöreät korvat, ruskea pää tummemmin reunoin, vaalea kuono,
			# musta nenä, pienet silmät ja auki oleva suu.
			var fur := Color(0.45, 0.28, 0.15) if tint == Color.WHITE else tint
			var fur_d := fur.darkened(0.35) if tint == Color.WHITE else tint
			var s2 := r * 0.52
			for ex in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(ex * s2 * 0.62, -s2 * 0.58), s2 * 0.25, fur_d)
				ci.draw_circle(c + Vector2(ex * s2 * 0.62, -s2 * 0.58), s2 * 0.13, Color(0.75, 0.55, 0.4) if tint == Color.WHITE else tint)
			_ellipse(ci, c + Vector2(0, -s2 * 0.02), Vector2(s2 * 0.8, s2 * 0.72), fur_d)
			_ellipse(ci, c + Vector2(0, -s2 * 0.06), Vector2(s2 * 0.7, s2 * 0.64), fur)
			_ellipse(ci, c + Vector2(0, s2 * 0.3), Vector2(s2 * 0.36, s2 * 0.3), Color(0.82, 0.66, 0.48) if tint == Color.WHITE else tint)
			_ellipse(ci, c + Vector2(0, s2 * 0.17), Vector2(s2 * 0.15, s2 * 0.1), Color(0.05, 0.04, 0.04, tint.a))
			_ellipse(ci, c + Vector2(0, s2 * 0.44), Vector2(s2 * 0.15, s2 * 0.09), Color(0.35, 0.08, 0.08, tint.a))
			for ex in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(ex * s2 * 0.3, -s2 * 0.18), s2 * 0.075, Color(0.05, 0.04, 0.04, tint.a))
				ci.draw_circle(c + Vector2(ex * s2 * 0.28, -s2 * 0.2), s2 * 0.025, Color(1, 1, 1, 0.8 * tint.a))
				ci.draw_line(c + Vector2(ex * s2 * 0.42, -s2 * 0.34), c + Vector2(ex * s2 * 0.18, -s2 * 0.3), fur_d.darkened(0.3), maxf(1.0, s2 * 0.05), true)
		"kruunu":
			# Kruunu nimen yläpuolella (esikuva Koff-korkit): kultainen kruunu sinisin jalokivin.
			var kc := c + Vector2(0, -r * 0.42)
			var gold := Color(0.95, 0.8, 0.3) if tint == Color.WHITE else tint
			var k := r * 0.2
			ci.draw_colored_polygon(PackedVector2Array([kc + Vector2(-k, k * 0.5), kc + Vector2(-k * 1.1, -k * 0.5), kc + Vector2(-k * 0.55, -k * 0.05),
				kc + Vector2(0, -k * 0.75), kc + Vector2(k * 0.55, -k * 0.05), kc + Vector2(k * 1.1, -k * 0.5), kc + Vector2(k, k * 0.5)]), gold)
			ci.draw_rect(Rect2(kc + Vector2(-k, k * 0.35), Vector2(k * 2, k * 0.3)), gold.darkened(0.2))
			for jx in [-0.55, 0.0, 0.55]:
				ci.draw_circle(kc + Vector2(jx * k, k * 0.5), k * 0.1, acc)
			for tx in [-1.1, 0.0, 1.1]:
				ci.draw_circle(kc + Vector2(tx * k, -k * (0.5 if tx != 0.0 else 0.75)), k * 0.12, gold)
		"appelsiini":
			var oc := c + Vector2(0, -s * 0.55)
			ci.draw_circle(oc, s * 0.42, Color(acc.darkened(0.1), acc.a))
			ci.draw_circle(oc, s * 0.37, Color(1, 0.95, 0.85, acc.a))
			for i in 8:
				var a0 := i * TAU / 8.0 + 0.06
				var a1 := (i + 1) * TAU / 8.0 - 0.06
				ci.draw_colored_polygon(PackedVector2Array([oc + Vector2(cos(a0), sin(a0)) * s * 0.05, oc + Vector2(cos(a0), sin(a0)) * s * 0.33,
					oc + Vector2(cos((a0 + a1) / 2), sin((a0 + a1) / 2)) * s * 0.35, oc + Vector2(cos(a1), sin(a1)) * s * 0.33]),
					Color(1.0, 0.62, 0.1, acc.a) if tint == Color.WHITE else tint)
			_ellipse(ci, oc + Vector2(s * 0.4, -s * 0.36), Vector2(s * 0.2, s * 0.09), Color(0.2, 0.55, 0.2, acc.a) if tint == Color.WHITE else tint)
		"aalto":
			var pts := PackedVector2Array()
			var n := 24
			for i in n + 1:
				var x := -1.3 + 2.6 * i / n
				pts.append(c + Vector2(x * s, sin(x * 2.2) * s * 0.22 + s * 0.6))
			for i in range(n, -1, -1):
				var x := -1.3 + 2.6 * i / n
				pts.append(c + Vector2(x * s, sin(x * 2.2) * s * 0.22 + s * 0.82))
			ci.draw_colored_polygon(pts, acc)
		"pantteri":
			var head := Color(acc.r, acc.g, acc.b, acc.a)
			for ex in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(ex * s * 0.35, -s * 0.5), c + Vector2(ex * s * 0.75, -s * 0.95),
					c + Vector2(ex * s * 0.8, -s * 0.35)]), head)
			_ellipse(ci, c + Vector2(0, -s * 0.05), Vector2(s * 0.78, s * 0.66), head)
			_ellipse(ci, c + Vector2(0, s * 0.35), Vector2(s * 0.42, s * 0.34), head.lightened(0.15))
			for ex in [-1.0, 1.0]:
				_ellipse(ci, c + Vector2(ex * s * 0.32, -s * 0.15), Vector2(s * 0.17, s * 0.08), txt)
				ci.draw_circle(c + Vector2(ex * s * 0.32, -s * 0.15), s * 0.045, Color(0, 0, 0, txt.a))
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(ex * s * 0.12, s * 0.45), c + Vector2(ex * s * 0.2, s * 0.45),
					c + Vector2(ex * s * 0.16, s * 0.68)]), Color(1, 1, 1, txt.a))
			_ellipse(ci, c + Vector2(0, s * 0.2), Vector2(s * 0.12, s * 0.07), Color(0.9, 0.4, 0.45, txt.a))
		"mm":
			for ex in [-1.0, 1.0]:
				var a := Vector2(ex * s * 0.75, -s * 0.7)
				var b := Vector2(-ex * s * 0.45, s * 0.55)
				ci.draw_line(c + a, c + b, acc, maxf(1.5, s * 0.14), true)
				ci.draw_line(c + b, c + b + Vector2(-ex * s * 0.35, 0), acc, maxf(1.5, s * 0.16), true)
			_ellipse(ci, c + Vector2(0, s * 0.62), Vector2(s * 0.3, s * 0.11), Color(0.05, 0.05, 0.05, txt.a))
			for i in 3:
				_crown(ci, c + Vector2((i - 1) * s * 0.42, -s * 0.15 + (s * 0.12 if i != 1 else 0.0)), s * 0.17, txt)


static func _ellipse(ci: CanvasItem, c: Vector2, rad: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := i * TAU / 28.0
		pts.append(c + Vector2(cos(a) * rad.x, sin(a) * rad.y))
	ci.draw_colored_polygon(pts, col)


static func _crown(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s * 0.6), c + Vector2(-s, -s * 0.4), c + Vector2(-s * 0.5, s * 0.05),
		c + Vector2(0, -s * 0.7), c + Vector2(s * 0.5, s * 0.05), c + Vector2(s, -s * 0.4), c + Vector2(s, s * 0.6)]), col)
