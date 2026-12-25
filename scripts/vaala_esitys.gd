extends CanvasLayer
## Valentin Vaala -elokuvapäivien esitys Vaalan Veturitallilla (#250 P14): mykkäelokuvan tyylinen sepiakuva (rakeet, naarmut,
## välkyntä) ja vanhan 78-levyn iskelmä taustalla. Väliteksti on oma koko ruudun kuvansa kohtausten välissä kuten
## mykkäelokuvissa, ei laatikko kuvan päällä (V-751). Kohtaukset: kylätie, lauantaitanssit ja soutu kesäillassa.
## Ohjelma on yleinen: ei väitettyjä elokuvien nimiä. Esc / F lopettaa. finished(watched) kertoo, katsottiinko loppuun.

signal finished(watched: bool)

const Iskelmat := preload("res://scripts/iskelmat.gd")

const LENGTH := 37.0
const KORTTI_S := 3.4  # välitekstin kesto
## [alkuhetki, väliteksti, kohtaus sen jälkeen]
const CARDS := [
	[0.0, "VALENTIN VAALA 1909-1976\nARKISTOELOKUVIA", "kyla"],
	[11.0, "Kylällä oli vilskettä.\nTanssit pidettiin aina lauantaina.", "tanssit"],
	[22.0, "Ja sitten tuli kesä,\nkuten aina ennenkin.", "soutu"],
	[33.0, "LOPPU", ""],
]

var music_path := ""
var _root: Control
var _t := 0.0
var _done := false
var _player: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	layer = 60
	_rng.seed = 78
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_paint)
	add_child(_root)
	var ohje: Control = preload("res://scripts/hint_bar.gd").new()
	ohje.compact = true
	ohje.centered = true
	add_child(ohje)
	ohje.set_text("%s poistu salista" % Settings.cap("mount", "Esc"))
	if music_path != "":
		_player = AudioStreamPlayer.new()
		_player.stream = Iskelmat.stream(music_path)
		_player.volume_db = -6.0
		add_child(_player)
		_player.play()


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_root.queue_redraw()
	if _t >= LENGTH:
		_end(true)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and (e.keycode == KEY_ESCAPE or e.keycode == KEY_F):
		get_viewport().set_input_as_handled()
		_end(false)


func _end(watched: bool) -> void:
	if _done:
		return
	_done = true
	if _player != null:
		_player.stop()
	finished.emit(watched)
	queue_free()


const SEP := Color(0.82, 0.7, 0.5)
const TUMMA := Color(0.12, 0.08, 0.05)


func _paint() -> void:
	var sz := _root.size
	var flick := 0.92 + 0.08 * sin(_t * 47.0) * _rng.randf()
	# Pimeä sali ja valkokangas (4:3, kehys).
	_root.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.02, 0.02))
	var fh := minf(sz.y * 0.82, sz.x * 0.72 * 0.75)
	var fr := Rect2((sz.x - fh * 1.333) / 2.0, (sz.y - fh) / 2.0 - 14.0, fh * 1.333, fh)
	_root.draw_rect(fr.grow(10), Color(0.25, 0.2, 0.15))
	var kortti: Array = CARDS[0]
	for c: Array in CARDS:
		if _t >= float(c[0]):
			kortti = c
	var ika := _t - float(kortti[0])
	if ika < KORTTI_S or String(kortti[2]) == "":
		_valiteksti(fr, String(kortti[1]), flick)
	else:
		match String(kortti[2]):
			"kyla":
				_kyla(fr, ika - KORTTI_S, flick)
			"tanssit":
				_tanssit(fr, ika - KORTTI_S, flick)
			"soutu":
				_soutu(fr, ika - KORTTI_S, flick)
	# Kuvasta toiseen häivytys mustan kautta.
	var musta := maxf(1.0 - ika / 0.35, 1.0 - absf(ika - KORTTI_S) / 0.3 if String(kortti[2]) != "" else 0.0)
	if musta > 0.0:
		_root.draw_rect(fr, Color(0.04, 0.03, 0.02, clampf(musta, 0.0, 1.0)))
	# Kankaan ulkopuolelle ulottuva osa (kulkija, vene) peittyy salin pimeään.
	_root.draw_rect(Rect2(0, 0, fr.position.x - 10.0, sz.y), Color(0.03, 0.02, 0.02))
	_root.draw_rect(Rect2(fr.end.x + 10.0, 0, sz.x - fr.end.x - 10.0, sz.y), Color(0.03, 0.02, 0.02))
	_root.draw_rect(Rect2(fr.position.x - 10.0, fr.position.y - 10.0, 10.0, fr.size.y + 20.0), Color(0.25, 0.2, 0.15))
	_root.draw_rect(Rect2(fr.end.x, fr.position.y - 10.0, 10.0, fr.size.y + 20.0), Color(0.25, 0.2, 0.15))
	# Rakeet, naarmut ja reunan tummennus.
	for i in 60:
		var q := fr.position + Vector2(_rng.randf() * fr.size.x, _rng.randf() * fr.size.y)
		_root.draw_circle(q, _rng.randf_range(0.8, 2.2), Color(1, 1, 1, 0.25) if i % 2 == 0 else Color(0, 0, 0, 0.3))
	if _rng.randf() < 0.5:
		var sx := fr.position.x + _rng.randf() * fr.size.x
		_root.draw_line(Vector2(sx, fr.position.y), Vector2(clampf(sx + _rng.randf_range(-3, 3), fr.position.x, fr.end.x), fr.end.y), Color(1, 1, 1, 0.25), 1.0)
	for k in 14:  # reunojen tummennus pehmeästi: kapeat kehät, sisäänpäin himmeämmät
		_root.draw_rect(fr.grow(-k * 3.0 - 1.5), Color(0, 0, 0, 0.26 * pow(1.0 - k / 14.0, 2.0)), false, 3.0)


## Väliteksti koko kankaalla: musta pohja, kaksoiskehys ja kulmakoristeet.
func _valiteksti(fr: Rect2, teksti: String, flick: float) -> void:
	var kulta := Color(0.9, 0.84, 0.68) * flick
	kulta.a = 1.0
	_root.draw_rect(fr, Color(0.06, 0.045, 0.035))
	_root.draw_rect(fr.grow(-22.0), kulta.darkened(0.25), false, 3.0)
	_root.draw_rect(fr.grow(-30.0), kulta.darkened(0.45), false, 1.0)
	for sx: float in [0.0, 1.0]:
		for sy: float in [0.0, 1.0]:
			var k := fr.position + Vector2(lerpf(22.0, fr.size.x - 22.0, sx), lerpf(22.0, fr.size.y - 22.0, sy))
			var d := Vector2(1.0 - 2.0 * sx, 1.0 - 2.0 * sy)
			for r: float in [20.0, 32.0]:
				_root.draw_arc(k + d * 34.0, r * 0.5, 0.0, TAU, 20, kulta.darkened(0.3), 1.5, true)
	var f: Font = ThemeDB.fallback_font
	var rivit := teksti.split("\n")
	var y := fr.get_center().y - (rivit.size() - 1) * 24.0 + 12.0
	for i in rivit.size():
		_root.draw_string(f, Vector2(fr.position.x, y + i * 48.0), rivit[i], HORIZONTAL_ALIGNMENT_CENTER, fr.size.x, 34, kulta)
	var a := Vector2(fr.get_center().x, y + rivit.size() * 48.0 - 6.0)
	_root.draw_line(a - Vector2(90, 0), a + Vector2(90, 0), kulta.darkened(0.35), 1.5)
	_root.draw_colored_polygon(PackedVector2Array([a + Vector2(-7, 0), a + Vector2(0, -7), a + Vector2(7, 0), a + Vector2(0, 7)]), kulta.darkened(0.2))


func _taivas(fr: Rect2, flick: float) -> void:
	for k in 12:
		_root.draw_rect(Rect2(fr.position.x, fr.position.y + fr.size.y * k / 12.0, fr.size.x, fr.size.y / 12.0 + 1.0),
			SEP.lerp(Color.WHITE, 0.1 + 0.035 * k) * flick)


func _makia(fr: Rect2, ala: float, flick: float) -> void:
	for k in 3:
		var pts := PackedVector2Array([fr.position + Vector2(0, fr.size.y * ala)])
		for i in 25:
			var x := fr.size.x * i / 24.0
			pts.append(fr.position + Vector2(x, fr.size.y * (ala - 0.2 + 0.05 * k) - 13.0 * sin(i * 0.45 + k * 2.0) * (3 - k) * 0.6 - 4.0 * absf(sin(i * 2.7 + k))))
		pts.append(fr.position + Vector2(fr.size.x, fr.size.y * ala))
		_root.draw_colored_polygon(pts, TUMMA.lerp(SEP, 0.68 - 0.16 * k) * flick)


## Kylätie: aitat, riukuaita, koivu ja kulkija hattu päässä; koira perässä.
func _kyla(fr: Rect2, t: float, flick: float) -> void:
	_taivas(fr, flick)
	_root.draw_circle(fr.position + fr.size * Vector2(0.78, 0.2), fr.size.y * 0.07, Color(1, 0.97, 0.88))
	_makia(fr, 0.8, flick)
	var maa := fr.position.y + fr.size.y * 0.78
	_root.draw_rect(Rect2(fr.position.x, maa, fr.size.x, fr.size.y * 0.22), TUMMA.lerp(SEP, 0.42) * flick)
	_root.draw_colored_polygon(PackedVector2Array([Vector2(fr.position.x, maa + 34.0), Vector2(fr.end.x, maa + 16.0), Vector2(fr.end.x, maa + 58.0), Vector2(fr.position.x, maa + 92.0)]),
		TUMMA.lerp(SEP, 0.66) * flick)  # tie
	var u := fr.size.y / 10.0
	for a: Array in [[0.12, 2.4, 1.7], [0.36, 1.8, 1.3], [0.86, 2.8, 1.9]]:
		_talo(Vector2(fr.position.x + fr.size.x * float(a[0]), maa + 6.0), u * float(a[1]), u * float(a[2]), flick)
	for i in 15:  # riukuaita
		var x := fr.position.x + fr.size.x * i / 14.0
		_root.draw_line(Vector2(x, maa + 10.0), Vector2(x + 5.0, maa - u * 0.55), TUMMA.lerp(SEP, 0.2) * flick, 4.0)
	for r in 2:
		_root.draw_line(Vector2(fr.position.x, maa - u * (0.12 + 0.24 * r)), Vector2(fr.end.x, maa - u * (0.16 + 0.24 * r)), TUMMA.lerp(SEP, 0.24) * flick, 3.0)
	_koivu(Vector2(fr.position.x + fr.size.x * 0.62, maa + 8.0), u, t, flick)
	var x := fr.position.x + fr.size.x * lerpf(-0.06, 0.95, clampf(t / 7.6, 0.0, 1.0))
	_ihminen(Vector2(x, maa + 52.0 - 10.0 * (x - fr.position.x) / fr.size.x), u * 1.15, t * 6.0, false, true)
	_koira(Vector2(x - u * 1.5, maa + 60.0 - 10.0 * (x - fr.position.x) / fr.size.x), u * 0.55, t * 9.0)


## Lauantaitanssit: lava lyhtyineen, haitarinsoittaja ja kolme pyörivää paria.
func _tanssit(fr: Rect2, t: float, flick: float) -> void:
	_root.draw_rect(fr, TUMMA.lerp(SEP, 0.5) * flick)
	var lattia := fr.position.y + fr.size.y * 0.7
	for i in 17:  # lautaseinä
		var x := fr.position.x + fr.size.x * i / 16.0
		_root.draw_line(Vector2(x, fr.position.y), Vector2(x, lattia), TUMMA.lerp(SEP, 0.36) * flick, 2.0)
	_root.draw_rect(Rect2(fr.position.x, lattia, fr.size.x, fr.end.y - lattia), TUMMA.lerp(SEP, 0.62) * flick)
	for i in 6:
		var y := lerpf(lattia, fr.end.y, pow(i / 5.0, 1.6))
		_root.draw_line(Vector2(fr.position.x, y), Vector2(fr.end.x, y), TUMMA.lerp(SEP, 0.45) * flick, 2.0)
	var u := fr.size.y / 10.0
	var naru := PackedVector2Array()
	for i in 33:
		var x := i / 32.0
		naru.append(fr.position + Vector2(fr.size.x * x, fr.size.y * (0.08 + 0.05 * absf(sin(x * PI * 4.0)))))
	_root.draw_polyline(naru, TUMMA, 2.0, true)
	for i in range(2, 33, 4):  # paperilyhdyt
		var p := naru[i] + Vector2(sin(t * 1.4 + i) * 3.0, 15.0)
		_root.draw_circle(p, 20.0, Color(1.0, 0.95, 0.8, 0.18))
		_root.draw_circle(p, 12.0, Color(1.0, 0.95, 0.82) * flick)
		for k in 3:
			_root.draw_line(p + Vector2(-11 + k * 2, -5 + k * 5), p + Vector2(11 - k * 2, -5 + k * 5), TUMMA.lerp(SEP, 0.6), 1.0)
	# Soittaja korokkeella: palje aukeaa ja sulkeutuu.
	var s := Vector2(fr.position.x + fr.size.x * 0.13, lattia + 4.0)
	_root.draw_rect(Rect2(s.x - u * 0.9, s.y, u * 1.8, u * 0.5), TUMMA.lerp(SEP, 0.2) * flick)
	_ihminen(s, u * 1.15, 0.0, false, true, 0.0)
	var auki := u * (0.55 + 0.22 * sin(t * 3.2))
	_root.draw_rect(Rect2(s + Vector2(-auki * 0.5, -u * 1.65), Vector2(auki, u * 0.55)), SEP.lerp(Color.WHITE, 0.25) * flick)
	for k in 6:
		_root.draw_line(s + Vector2(-auki * 0.5 + auki * k / 5.0, -u * 1.65), s + Vector2(-auki * 0.5 + auki * k / 5.0, -u * 1.1), TUMMA, 1.5)
	for sx: float in [-1.0, 1.0]:
		_root.draw_rect(Rect2(s + Vector2(sx * auki * 0.5 - u * 0.09, -u * 1.7), Vector2(u * 0.18, u * 0.65)), TUMMA)
	for k in 3:
		var a := t * 1.1 + k * TAU / 3.0
		var p := Vector2(fr.position.x + fr.size.x * (0.6 + 0.24 * cos(a)), lattia + u * (0.95 + 0.6 * sin(a)))
		_pari(p, u * (1.2 + 0.15 * sin(a)), t * 3.2 + k * 1.7)


## Soutu kesäillassa: matala aurinko, sen silta vedessä ja soutuvene, jossa kaksi.
func _soutu(fr: Rect2, t: float, flick: float) -> void:
	_taivas(fr, flick)
	var vesi := fr.position.y + fr.size.y * 0.6
	_root.draw_circle(fr.position + fr.size * Vector2(0.3, 0.42), fr.size.y * 0.09, Color(1, 0.97, 0.88))
	_makia(fr, 0.6, flick)
	_root.draw_rect(Rect2(fr.position.x, vesi, fr.size.x, fr.end.y - vesi), TUMMA.lerp(SEP, 0.55) * flick)
	for i in 26:  # auringon silta ja aallot
		var y := lerpf(vesi + 4.0, fr.end.y - 6.0, i / 25.0)
		var lev := lerpf(26.0, 90.0, i / 25.0) * (0.7 + 0.3 * sin(t * 2.0 + i * 1.9))
		var cx := fr.position.x + fr.size.x * 0.3 + 10.0 * sin(t * 1.3 + i * 0.8)
		_root.draw_line(Vector2(cx - lev, y), Vector2(cx + lev, y), Color(1, 0.97, 0.88, 0.5), 2.0)
		var ax := fr.position.x + fposmod(i * 173.0 + t * 6.0, fr.size.x - 60.0)
		_root.draw_line(Vector2(ax, y), Vector2(ax + 46.0, y), TUMMA.lerp(SEP, 0.4), 1.5)
	var u := fr.size.y / 10.0
	var veto := t * 2.6
	var x := fr.position.x + fr.size.x * lerpf(0.95, 0.22, clampf(t / 8.0, 0.0, 1.0)) + 6.0 * sin(veto)
	var v := Vector2(x, vesi + fr.size.y * 0.19 + 2.0 * sin(t * 1.7))
	# Soutaja ja kyytiläinen (yläruumiit laidan yllä), sitten vene heidän eteensä.
	var noja := 0.28 * sin(veto)
	_ylaruumis(v + Vector2(u * 0.25, -u * 0.1), u * 1.05, noja, false)
	_ylaruumis(v + Vector2(-u * 1.05, -u * 0.1), u * 0.98, 0.05, true)
	_root.draw_colored_polygon(PackedVector2Array([v + Vector2(-u * 2.2, -u * 0.42), v + Vector2(-u * 1.5, -u * 0.12), v + Vector2(u * 1.5, -u * 0.12), v + Vector2(u * 2.05, -u * 0.36),
		v + Vector2(u * 1.7, u * 0.32), v + Vector2(-u * 1.6, u * 0.32)]), TUMMA)
	_root.draw_line(v + Vector2(-u * 2.1, -u * 0.34), v + Vector2(u * 1.95, -u * 0.26), SEP.lerp(TUMMA, 0.35), 2.0)
	var hank := v + Vector2(u * 0.1, -u * 0.16)
	var lapa := hank + Vector2(cos(veto) * u * 1.1, u * (0.52 + 0.22 * sin(veto)))
	_root.draw_line(hank + (hank - lapa) * 0.35, lapa, TUMMA.lightened(0.12), 5.0)
	_root.draw_circle(lapa, 5.0, TUMMA.lightened(0.12))
	if sin(veto) > 0.2:
		_root.draw_arc(lapa + Vector2(0, 4), 12.0, 0.0, TAU, 16, Color(1, 0.97, 0.88, 0.5), 1.5, true)
	_root.draw_rect(Rect2(v.x - u * 1.6, v.y + u * 0.32, u * 3.3, u * 0.12), Color(TUMMA, 0.4))  # heijastus


func _talo(p: Vector2, w: float, h: float, flick: float) -> void:
	var c := TUMMA.lerp(SEP, 0.3) * flick
	_root.draw_rect(Rect2(p.x - w * 0.5, p.y - h, w, h), c)
	for i in 6:
		_root.draw_line(Vector2(p.x - w * 0.5, p.y - h * i / 6.0), Vector2(p.x + w * 0.5, p.y - h * i / 6.0), TUMMA.lerp(SEP, 0.2) * flick, 1.5)
	_root.draw_colored_polygon(PackedVector2Array([Vector2(p.x - w * 0.6, p.y - h), Vector2(p.x, p.y - h * 1.62), Vector2(p.x + w * 0.6, p.y - h)]), TUMMA.lerp(SEP, 0.12) * flick)
	for sx: float in [-0.26, 0.26]:
		var r := Rect2(p.x + w * sx - w * 0.09, p.y - h * 0.72, w * 0.18, h * 0.3)
		_root.draw_rect(r, SEP.lerp(Color.WHITE, 0.45) * flick)
		_root.draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), c, 2.0)
	_root.draw_rect(Rect2(p.x - w * 0.07, p.y - h * 0.6, w * 0.14, h * 0.6), TUMMA.lerp(SEP, 0.1) * flick)


func _koivu(p: Vector2, u: float, t: float, flick: float) -> void:
	_root.draw_line(p, p + Vector2(u * 0.1, -u * 3.2), SEP.lerp(Color.WHITE, 0.55) * flick, 9.0)
	for i in 7:
		_root.draw_line(p + Vector2(-3 + i % 3 * 2, -u * (0.3 + i * 0.4)), p + Vector2(4, -u * (0.3 + i * 0.4) - 2.0), TUMMA, 2.0)
	_root.draw_circle(p + Vector2(0, -u * 3.3), u * 0.8, TUMMA.lerp(SEP, 0.27) * flick)
	for i in 14:
		var a := i * 2.4
		var q := p + Vector2(cos(a) * u * (0.35 + 0.05 * i) + sin(t * 1.2 + i) * 2.0, -u * 3.3 + sin(a) * u * 0.95)
		_root.draw_circle(q, u * 0.42, TUMMA.lerp(SEP, 0.26 + 0.02 * (i % 5)) * flick)


func _koira(p: Vector2, u: float, t: float) -> void:
	for k in 4:
		var x := (-0.55 + 0.36 * k) * u * 1.6
		_root.draw_line(p + Vector2(x, -u * 0.7), p + Vector2(x + sin(t + k * PI * 0.8) * u * 0.35, 0.0), TUMMA, 4.0)
	_root.draw_colored_polygon(PackedVector2Array([p + Vector2(-u, -u * 1.1), p + Vector2(u, -u * 1.2), p + Vector2(u, -u * 0.6), p + Vector2(-u, -u * 0.6)]), TUMMA)
	_root.draw_circle(p + Vector2(u * 1.25, -u * 1.4), u * 0.38, TUMMA)
	_root.draw_line(p + Vector2(u * 1.3, -u * 1.32), p + Vector2(u * 1.85, -u * 1.25), TUMMA, 6.0)
	_root.draw_line(p + Vector2(-u, -u * 1.05), p + Vector2(-u * 1.5, -u * (1.6 + 0.15 * sin(t))), TUMMA, 4.0)


## Seisova tai kävelevä ihminen siluettina (p = jalkojen kohta, u = noin kolmannes pituudesta).
func _ihminen(p: Vector2, u: float, t: float, nainen: bool, hattu: bool, askel := 1.0) -> void:
	var lonkka := p + Vector2(0, -u * 0.98 - absf(sin(t)) * u * 0.04 * askel)
	for k in 2:
		var ph := t + k * PI
		var polvi := lonkka + Vector2(sin(ph) * u * 0.24 * askel + (k - 0.5) * u * 0.14 * (1.0 - askel), u * 0.5)
		var nilkka := polvi + Vector2(sin(ph) * u * 0.18 * askel - maxf(cos(ph), 0.0) * u * 0.24 * askel, u * (0.46 - 0.1 * maxf(cos(ph), 0.0) * askel))
		_root.draw_line(lonkka, polvi, TUMMA, u * 0.2)
		_root.draw_circle(polvi, u * 0.1, TUMMA)
		_root.draw_line(polvi, nilkka, TUMMA, u * 0.15)
		_root.draw_line(nilkka + Vector2(-u * 0.05, 0), nilkka + Vector2(u * 0.2, u * 0.03), TUMMA, u * 0.1)
	if nainen:
		_root.draw_colored_polygon(PackedVector2Array([lonkka + Vector2(-u * 0.18, -u * 0.12), lonkka + Vector2(u * 0.18, -u * 0.12), lonkka + Vector2(u * 0.42, u * 0.62), lonkka + Vector2(-u * 0.42, u * 0.62)]), TUMMA)
	_vartalo(lonkka, u, 0.0, nainen, hattu)
	var olka := lonkka + Vector2(0, -u * 0.72)
	for k in 2:
		var kyyn := olka + Vector2(-sin(t + k * PI) * u * 0.22 * askel + (k - 0.5) * u * 0.5 * (1.0 - askel), u * 0.38)
		_root.draw_line(olka, kyyn, TUMMA, u * 0.14)
		_root.draw_line(kyyn, kyyn + Vector2(u * 0.12 * askel - (k - 0.5) * u * 0.4 * (1.0 - askel), u * 0.3 - u * 0.24 * (1.0 - askel)), TUMMA, u * 0.11)


func _vartalo(lonkka: Vector2, u: float, noja: float, nainen: bool, hattu: bool) -> void:
	var y := Vector2(sin(noja), -cos(noja))
	var x := Vector2(cos(noja), sin(noja))
	var lev := 0.2 if nainen else 0.27
	_root.draw_colored_polygon(PackedVector2Array([lonkka - x * u * 0.2, lonkka + x * u * 0.2, lonkka + y * u * 0.45 + x * u * (lev - 0.04), lonkka + y * u * 0.8 + x * u * lev,
		lonkka + y * u * 0.9 + x * u * 0.08, lonkka + y * u * 0.9 - x * u * 0.08, lonkka + y * u * 0.8 - x * u * lev, lonkka + y * u * 0.45 - x * u * (lev - 0.04)]), TUMMA)
	var paa := lonkka + y * u * 1.1
	_root.draw_line(lonkka + y * u * 0.85, paa, TUMMA, u * 0.13)
	_root.draw_circle(paa, u * 0.185, TUMMA)
	if nainen:
		_root.draw_circle(paa - x * u * 0.14 + y * u * 0.02, u * 0.13, TUMMA)  # nuttura
	if hattu:
		_root.draw_line(paa + y * u * 0.12 - x * u * 0.32, paa + y * u * 0.12 + x * u * 0.34, TUMMA, u * 0.07)
		_root.draw_colored_polygon(PackedVector2Array([paa + y * u * 0.12 - x * u * 0.19, paa + y * u * 0.12 + x * u * 0.19, paa + y * u * 0.36 + x * u * 0.15, paa + y * u * 0.32, paa + y * u * 0.36 - x * u * 0.15]), TUMMA)


func _ylaruumis(p: Vector2, u: float, noja: float, nainen: bool) -> void:
	_vartalo(p, u, noja, nainen, not nainen)
	var olka := p + Vector2(sin(noja), -cos(noja)) * u * 0.72
	var kasi := p + Vector2(-u * (0.35 if nainen else 0.5) + sin(noja) * u * 0.6, -u * 0.28)
	_root.draw_line(olka, (olka + kasi) * 0.5 + Vector2(0, u * 0.12), TUMMA, u * 0.13)
	_root.draw_line((olka + kasi) * 0.5 + Vector2(0, u * 0.12), kasi, TUMMA, u * 0.11)


## Tanssipari: kasvokkain, kädet yhdessä sivulla, pyörii (leveys elää) ja keinuu.
func _pari(p: Vector2, u: float, t: float) -> void:
	var varjo := PackedVector2Array()
	for i in 24:
		varjo.append(p + Vector2(cos(TAU * i / 24.0) * u * 0.55, 4.0 + sin(TAU * i / 24.0) * u * 0.12))
	_root.draw_colored_polygon(varjo, Color(TUMMA, 0.22))
	var s := cos(t)
	var kein := sin(t * 2.0) * 0.06
	var vali := u * 0.26 * (0.45 + 0.55 * absf(s)) * (1.0 if s >= 0.0 else -1.0)
	_ihminen(p + Vector2(-vali, 0), u, t * 1.6, false, false, 0.45)
	_ihminen(p + Vector2(vali, 0), u * 0.93, t * 1.6 + PI, true, false, 0.4)
	var kk := p + Vector2(vali * 0.4 + u * 0.62 * s, -u * (1.72 + kein))
	_root.draw_line(p + Vector2(-vali, -u * 1.66), kk, TUMMA, u * 0.11)
	_root.draw_line(p + Vector2(vali, -u * 1.56), kk, TUMMA, u * 0.1)
