extends Label3D
## Puhekupla (B.bubble): kiinteän kokoinen teksti hahmon yläpuolella. Jos kupla (pitkä repliikki, kamera lähellä tai
## sisätilan yläkamera) menisi ruudun yläreunan yli, sitä lasketaan kameran suunnassa alemmas, joten kupla pysyy
## kokonaan ruudulla ja hahmon pää jää sen alle. Ei käytetä, jos koodi asettaa kuplan paikan itse joka ruudulla
## (guard = false, esim. välianimaatiot).

const LINE_PX := 46.0  # yhden rivin korkeus ruudulla (BUBBLE_FONT * BUBBLE_PIXEL * ruudun skaala)
const MARGIN := 10.0

## Kuplan näkyvyysraja kamerasta (m); 0 = ei rajaa. main.gd asettaa Vaalan matkan ajaksi: kaukaiset kuplat (kiinteä koko,
## ei syvyystestiä) eivät saa leijua tyhjän maiseman päällä. Muualla guard-kuplia rajaa B.bubble:n visibility_range_end
## (B.BUBBLE_RANGE, V-226 d).
static var far_limit := 0.0
## HUD:n alueet viewportin koordinaateissa (vasemman yläkulman kello ja sen alla oleva tilarivi; main.gd _update_hud
## asettaa joka ruudulla, tyhjä = HUD piilossa). Guard-kupla, joka osuisi niiden kohdalle, siirretään sivuun (puhujan
## pään korkeudelle) tai pieni matka alas, jotta repliikki ei jää kellon alle (V-240, Siitarin baarimikko yläkamerassa).
static var hud_rects: Array[Rect2] = []
## Minipelin omat taulut samaan tapaan (golf_game.gd): peli asettaa piirtäessään ja tyhjentää lopettaessaan.
static var lisa_rects: Array[Rect2] = []
## Välianimaation yläpalkin korkeus (osuus ruudusta, cutscene.gd _layout_bars; 0 = ei välianimaatiota). Kohtauksen kupla
## (guard = false) lasketaan palkin alle ja pidetään sivureunojen sisällä, eikä se kasva kaukopolttovälillä (_palkin_alle).
static var ylapalkki := 0.0

var rest := Vector3.ZERO  # kuplan paikka hahmon kehyksessä ilman siirtoa
var guard := true
var voice := ""  # puhujan ääni ("muu"); tyhjä = tekstin "Nimi: " -etuliite tai muu ääni
var _culled := false
var _spoken := ""
var _wrap_chars := 17.0  # merkkiä riville (leveys 520 px, fontti 40)

## Vuorottelu (guard-kuplat): lähekkäisten hahmojen kuplat eivät tule päällekkäin. Puhujan koodi asettaa tekstin kuten
## ennenkin; kupla näyttää sen heti, jos lähellä (VUORO_R) ei ole kuplaa, joka on näkynyt alle vähimmäisaikansa
## (_min_aika: luettava aika tekstin pituudesta). Muuten repliikki odottaa vuoroaan (enintään ODOTUS_MAX s). Kun odottanut
## repliikki tulee näkyviin, naapurin jo luettu kupla poistuu, ja odottanut repliikki näkyy vähimmäisajan ja poistuu
## itsestään (puhujan oma ajastin on jo voinut loppua). Puheääni kuuluu vasta, kun kupla näkyy.
const VUORO_R := 5.0
const ODOTUS_MAX := 8.0
static var _kaikki: Array = []  # guard-kuplat (vuorottelu)

var _mine := ""  # teksti, jonka kupla itse viimeksi asetti näkyviin
var _pending := ""  # puhujan uusi repliikki, joka odottaa vuoroaan
var _pending_t := 0.0
var _showing := ""
var _since := 0.0  # milloin _showing tuli näkyviin (s)
var _owner_cleared := false  # puhuja tyhjensi tekstin
var _delayed := false  # näkyvä repliikki odotti vuoroaan: poistuu itsestään vähimmäisajan jälkeen


func _enter_tree() -> void:
	if guard and not self in _kaikki:
		_kaikki.append(self)


func _exit_tree() -> void:
	_kaikki.erase(self)


static func _min_aika(t: String) -> float:
	return clampf(1.8 + 0.055 * t.length(), 2.0, 6.0)


static func _nyt() -> float:
	return Time.get_ticks_msec() / 1000.0


## Lähellä oleva toinen kupla, joka on näkynyt alle vähimmäisaikansa (sen vuoro on kesken).
func _vuoro_kesken() -> bool:
	for b in _kaikki:
		if b == self or not is_instance_valid(b) or b._showing == "" or not b.is_visible_in_tree():
			continue
		if b.global_position.distance_to(global_position) < VUORO_R and _nyt() - b._since < _min_aika(b._showing):
			return true
	return false


func _nayta(t: String) -> void:
	_showing = t
	_since = _nyt()
	_mine = t
	text = t


func _vuorottelu() -> void:
	var now := _nyt()
	if text != _mine:  # puhujan koodi vaihtoi tekstin
		if text == "":
			_owner_cleared = true
			_pending = ""
		else:
			_pending = text
			_pending_t = now
			_owner_cleared = false
			_delayed = false
		text = _mine  # näkyvä teksti pysyy, kunnes vuoro ratkaistaan alla
	if _showing != "":
		var done := now - _since >= _min_aika(_showing)
		if _pending != "" and not _vuoro_kesken():
			# Puhuja vaihtoi omaa repliikkiään: uusi heti, kun naapurin vuoro ei ole kesken.
			_delayed = false
			_nayta(_pending)
			_pending = ""
			return
		# Puhujan tyhjennys heti (kuten ennen); vuoroaan odottanut repliikki näkyy kuitenkin vähimmäisajan.
		if (_owner_cleared and (not _delayed or done)) or (_delayed and done):
			_nayta("")
			_showing = ""
			_owner_cleared = false
			_delayed = false
		return
	if _pending == "":
		return
	if now - _pending_t > ODOTUS_MAX:
		_pending = ""  # vanhentunut, ei enää ajankohtainen
		return
	if _vuoro_kesken():
		return
	_delayed = now - _pending_t > 0.05  # odotti vuoroaan
	# Naapurien jo luetut kuplat pois, ettei tule päällekkäin.
	for b in _kaikki:
		if b != self and is_instance_valid(b) and b._showing != "" and b.global_position.distance_to(global_position) < VUORO_R:
			b._nayta("")
			b._showing = ""
	_nayta(_pending)
	_pending = ""


func _process(_delta: float) -> void:
	if guard:
		_vuorottelu()
	if text != _spoken:
		_spoken = text
		if text != "":
			# Paikka ilman reunasiirtoa (rest): kuplaa lähin hahmo puhuu, ja päähahmon suu liikkuu (ilmeet.gd etsi).
			var p := get_parent() as Node3D
			Sfx.speak(voice if voice != "" else "muu", text, p.to_global(rest) if guard and p != null else global_position)
	if far_limit > 0.0 or _culled:
		var vc := get_viewport().get_camera_3d()
		_culled = far_limit > 0.0 and vc != null and vc.global_position.distance_to(global_position) > far_limit
		visible = not _culled
	if not guard:
		if ylapalkki > 0.0 and text != "":
			_palkin_alle()
		return
	if text == "":
		return
	position = rest
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(global_position):
		return
	var sy := cam.unproject_position(global_position).y
	var lines := minf(ceilf(float(text.length()) / _wrap_chars) + float(text.count("\n")), 8.0)
	var need := lines * LINE_PX * get_viewport().get_visible_rect().size.y / 1080.0
	if sy - need < MARGIN:
		var vp_h := get_viewport().get_visible_rect().size.y
		var dist := cam.global_position.distance_to(global_position)
		var per_px := 2.0 * dist * tan(deg_to_rad(cam.fov) / 2.0) / vp_h
		global_position -= cam.global_transform.basis.y * ((MARGIN + need - sy) * per_px)
	_sivureunoille(cam, lines)
	_avoid_hud(cam, lines)


## Kupla kokonaan ruudulle myös sivusuunnassa (V-756: repliikin alku tai loppu leikkautui reunaan). Vain, kun puhuja on
## ruudulla tai aivan reunan takana: kaukana sivulla puhuvan kupla ei jää reunaan roikkumaan.
func _sivureunoille(cam: Camera3D, lines: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	var r := _alue(cam, lines)
	var x := r.get_center().x
	if x < -vp.x * SIVUVARA or x > vp.x * (1.0 + SIVUVARA) or r.size.x > vp.x - 2.0 * MARGIN:
		return
	var siirto := maxf(MARGIN - r.position.x, 0.0) - maxf(r.end.x - (vp.x - MARGIN), 0.0)
	if siirto != 0.0:
		global_position += cam.global_transform.basis.x * (siirto * _metria_pikselille(cam))


const SIVUVARA := 0.06  # osuus ruudun leveydestä


## Kuplan alue ruudulla (Label3D: fixed_size, keskitetty vaakaan, alareuna ankkurissa) ja siirto HUD:n alueiden alta.
## Mitat lasketaan kuten Label3D:n fixed_size: perspektiivissä px * pixel_size / (2 tan(fov/2)) ruudun korkeudesta,
## ortografisessa px * pixel_size / 2.
func _alue(cam: Camera3D, lines: float) -> Rect2:
	var vp_h := get_viewport().get_visible_rect().size.y
	var persp := cam.projection == Camera3D.PROJECTION_PERSPECTIVE
	var half := tan(deg_to_rad(cam.fov) / 2.0)
	var ls := pixel_size * vp_h / (2.0 * half if persp else 2.0)  # kuplan pikseli ruudun pikseleinä
	var longest := 0
	for ln in text.split("\n"):
		longest = maxi(longest, ln.length())
	var w := minf(float(longest), _wrap_chars) * width / _wrap_chars * ls
	var hgt := lines * float(font_size) * 1.25 * ls + float(outline_size) * ls
	var p := cam.unproject_position(global_position)
	return Rect2(p.x - w / 2.0, p.y - hgt, w, hgt)


## Maailman metriä ruudun pikseliä kohden kuplan etäisyydellä.
func _metria_pikselille(cam: Camera3D) -> float:
	var depth := -(cam.global_transform.affine_inverse() * global_position).z
	return (2.0 * depth * tan(deg_to_rad(cam.fov) / 2.0) if cam.projection == Camera3D.PROJECTION_PERSPECTIVE else cam.size) \
		/ get_viewport().get_visible_rect().size.y


const PUHUJA := 0.34  # puhujan puolileveys (m): alas siirtyvä kupla menee hahmon viereen, ei vartalon päälle


func _avoid_hud(cam: Camera3D, lines: float) -> void:
	var esteet := hud_rects + lisa_rects
	var r := _alue(cam, lines)
	if not esteet.any(func(h: Rect2) -> bool: return r.intersects(h)):
		return
	var vp := get_viewport().get_visible_rect()
	var per_px := _metria_pikselille(cam)
	var p := get_parent() as Node3D
	var siirto := vaisto(r, esteet, vp, cam.unproject_position(p.to_global(rest)).x if p != null else r.get_center().x, PUHUJA / maxf(per_px, 0.0001))
	global_position += (cam.global_transform.basis.x * siirto.x - cam.global_transform.basis.y * siirto.y) * per_px


## Lyhin siirto (px), jolla kuplan alue r ei osu yhteenkään esteeseen ja pysyy ruudulla (V-751: viestin alta siirretty
## kupla jäi toimintovihjeen alle). Reilusti alas siirretty kupla menisi puhujan pään alle ja näyttäisi alempana
## seisovan hahmon repliikiltä, joten sivulle siirtyminen on silloin parempi. Kun sivulla ei ole tilaa esteen vieressä, kupla laskeutuu
## puhujan viereen pään korkeudelle (V-334; puhuja_x ja puhuja_w: hahmon keskikohta ja puolileveys, px). Nolla, jos vapaata
## paikkaa ei ole.
static func vaisto(r: Rect2, esteet: Array[Rect2], ruutu: Rect2, puhuja_x := INF, puhuja_w := 0.0) -> Vector2:
	var kuva := ruutu.grow(-MARGIN + 1.0).merge(r)
	var xs := [0.0]
	var ys := [0.0]
	if puhuja_w > 0.0:
		xs.append_array([puhuja_x + puhuja_w - r.position.x, puhuja_x - puhuja_w - r.end.x])
	for h in esteet:
		xs.append_array([h.end.x + MARGIN - r.position.x, h.position.x - MARGIN - r.end.x])
		ys.append_array([h.end.y + MARGIN - r.position.y, h.position.y - MARGIN - r.end.y])
	var paras := Vector2.ZERO
	var hinta := INF
	for dx: float in xs:
		for dy: float in ys:
			var q := Rect2(r.position + Vector2(dx, dy), r.size)
			if not kuva.encloses(q) or esteet.any(func(h: Rect2) -> bool: return q.intersects(h)):
				continue
			var vieressa := puhuja_w > 0.0 and (q.position.x >= puhuja_x + puhuja_w - 1.0 or q.end.x <= puhuja_x - puhuja_w + 1.0)
			var c := absf(dx) + absf(dy) + (400.0 if dy > r.size.y * 0.6 and not vieressa else 0.0)
			if c < hinta:
				hinta = c
				paras = Vector2(dx, dy)
	return paras


const FOV_TAYSI := 46.0  # tätä pidemmällä polttovälillä kiinteän kokoinen kupla kasvaisi ruudulla: pikselikoko pienenee
var _pikseli := 0.0  # kuplan oma pixel_size


## Kohtauksen koodi asettaa kuplan paikan joka ruudulla, joten siirto tehdään offsetilla (pikseleitä, ei muuta paikkaa).
func _palkin_alle() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.projection != Camera3D.PROJECTION_PERSPECTIVE or cam.is_position_behind(global_position):
		return
	if _pikseli == 0.0:
		_pikseli = pixel_size
	var half := tan(deg_to_rad(cam.fov) / 2.0)
	pixel_size = _pikseli * minf(1.0, half / tan(deg_to_rad(FOV_TAYSI) / 2.0))
	var vp := get_viewport().get_visible_rect().size
	var ls := pixel_size * vp.y / (2.0 * half)  # kuplan pikseli ruudun pikseleinä
	var f: Font = font if font != null else ThemeDB.fallback_font
	var koko := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size) * ls
	var p := cam.unproject_position(global_position)
	var ala := maxf(0.0, vp.y * ylapalkki + MARGIN - (p.y - koko.y))
	var x := clampf(p.x, koko.x / 2.0 + MARGIN, maxf(koko.x / 2.0 + MARGIN, vp.x - koko.x / 2.0 - MARGIN)) - p.x
	offset = Vector2(x, -ala) / ls
