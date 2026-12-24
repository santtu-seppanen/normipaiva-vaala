extends RefCounted
## Valintaruutujen piirto-osat (valinta_tyyli.gd): lankku, naula, tussinveto ja muikku suoraan piirtopinnalle (RID), jotta
## StyleBox voi käyttää niitä. Oma tiedosto, koska sisäluokat eivät voi kutsua ulomman luokan funktioita.


## Suorakaide, jonka reunat elävät hieman (käsin sahattu lankku, tussinveto).
static func elava(r: Rect2, heitto: float, siemen: int, valit := 5) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var p := PackedVector2Array()
	for i in valit + 1:
		p.append(r.position + Vector2(r.size.x * i / valit, rng.randf_range(-heitto, heitto)))
	for i in valit + 1:
		p.append(r.end - Vector2(r.size.x * i / valit, rng.randf_range(-heitto, heitto)))
	return p


static func taso(ci: RID, p: PackedVector2Array, col: Color) -> void:
	RenderingServer.canvas_item_add_polygon(ci, p, PackedColorArray([col]))


## Vaakalankku: pinta, vaalea yläreuna, tumma alareuna, syyt ja ääriviiva.
static func lankku(ci: RID, r: Rect2, col: Color, siemen: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var c := col.darkened(rng.randf_range(-0.06, 0.1))
	RenderingServer.canvas_item_add_rect(ci, r, c)
	for i in maxi(2, int(r.size.y / 8.0)):
		var y := r.position.y + rng.randf_range(4.0, maxf(r.size.y - 4.0, 5.0))
		var x0 := r.position.x + rng.randf_range(0.0, r.size.x * 0.5)
		var x1 := minf(x0 + rng.randf_range(0.25, 0.6) * r.size.x, r.end.x)
		RenderingServer.canvas_item_add_line(ci, Vector2(x0, y), Vector2(x1, y + rng.randf_range(-1.5, 1.5)), c.darkened(0.2), 1.3, true)
	RenderingServer.canvas_item_add_rect(ci, Rect2(r.position, Vector2(r.size.x, 2.0)), c.lightened(0.25))
	RenderingServer.canvas_item_add_rect(ci, Rect2(r.position + Vector2(0, r.size.y - 2.5), Vector2(r.size.x, 2.5)), c.darkened(0.5))


static func naula(ci: RID, p: Vector2) -> void:
	RenderingServer.canvas_item_add_circle(ci, p + Vector2(0.8, 1.4), 3.6, Color(0, 0, 0, 0.45))
	RenderingServer.canvas_item_add_circle(ci, p, 3.2, Color(0.55, 0.55, 0.57))
	RenderingServer.canvas_item_add_circle(ci, p - Vector2(0.9, 0.9), 1.2, Color(0.85, 0.85, 0.86))


## Muikku pää oikealle, c = keskikohta, l = pituus.
static func muikku(ci: RID, c: Vector2, l: float) -> void:
	var h := l * 0.17
	var yla := PackedVector2Array()
	var ala := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var y := h * pow(sin(PI * pow(t, 0.8)), 0.8) if i > 0 and i < 12 else 0.0
		var x := c.x + l * (0.5 - t * 0.8)
		yla.append(Vector2(x, c.y - y))
		ala.append(Vector2(x, c.y + y))
	var kuori := yla.duplicate()
	for i in range(11, 0, -1):
		kuori.append(ala[i])
	var pyrsto := PackedVector2Array([c + Vector2(-l * 0.25, 0), c + Vector2(-l * 0.5, -h * 1.15), c + Vector2(-l * 0.42, 0), c + Vector2(-l * 0.5, h * 1.15)])
	var tumma := Color(0.2, 0.27, 0.33)
	taso(ci, pyrsto, tumma)
	taso(ci, PackedVector2Array([c + Vector2(l * 0.06, -h * 0.8), c + Vector2(-l * 0.02, -h * 1.7), c + Vector2(-l * 0.08, -h * 0.8)]), tumma)
	taso(ci, kuori, Color(0.8, 0.86, 0.89))
	var selka := yla.duplicate()  # sinertävä selkä
	for i in range(11, 0, -1):
		selka.append(Vector2(yla[i].x, c.y - (c.y - yla[i].y) * 0.25))
	taso(ci, selka, Color(0.32, 0.45, 0.55))
	kuori.append(kuori[0])
	RenderingServer.canvas_item_add_polyline(ci, kuori, PackedColorArray([tumma]), 1.4, true)
	RenderingServer.canvas_item_add_circle(ci, c + Vector2(l * 0.37, -h * 0.2), 1.7, Color(0.05, 0.05, 0.06))
