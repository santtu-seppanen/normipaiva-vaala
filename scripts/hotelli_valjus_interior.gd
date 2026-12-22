extends Node3D
## Hotelli Valjus (Kauppakatu 20, Kajaani) sisältä: aula ja vuokrattu huone yhdessä näkymässä. Aula (-X): viininpunainen
## kokolattiamatto, tummanruskea puupaneeli, vastaanottotiski takaseinällä (vastaanottovirkailija, avainteline,
## soittokello, HOTELLI VALJUS -kyltti), nahkasohva ja ruukkukasvi, esiteteline ja sanomalehdet; ulko-ovi edessä.
## Huone (+X, väliseinän oviaukon takana): vihreä matto, parisänky tyynyineen, yöpöydät lamppuineen, kaappi,
## kirjoituspöytä puhelimineen, 90-luvun putkitelevisio ja ikkuna verhoineen. Sänkyyn pääsee vasta, kun huone on
## maksettu vastaanotolla (has_key).
## Kävely player_walker.gd:llä ylhäältä kuvattuna (kamera +Z:n puolelta). Paikallinen +Z = ulko-oven puoli (matala
## etuseinä), -Z = takaseinä (vastaanotto, sänky), -X = aula, +X = huone.
## main.gd: tila "in_valjus", vastaanotto -> keskustelu "valjus", sänky -> yö (päivä vaihtuu Kajaanissa), ovi -> ulos.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")

const HALF := Vector2(9.0, 5.5)
const WALL_H := 3.4
const SPLIT_X := 2.5  # väliseinä aulan ja huoneen välissä
const GAP := Vector2(0.9, 2.5)  # oviaukko väliseinässä (z-väli)
const CARPET := Color(0.43, 0.12, 0.17)
const CARPET_B := Color(0.36, 0.1, 0.15)
const ROOM_CARPET := Color(0.3, 0.42, 0.38)
const WALL := Color(0.9, 0.86, 0.76)
const WOOD := Color(0.32, 0.19, 0.1)
const BRASS := Color(0.85, 0.7, 0.3)
const VALJUS_BLUE := Color(0.12, 0.25, 0.62)  # hotelli VALJUS -kyltin sininen (Commons 1989)

var spot := ""
var has_key := false  # huone maksettu: sänkyyn saa mennä
var spots := {
	"ovi": [Vector3(-6.0, 0, 4.9), "[E] Ulos Kauppakadulle"],
	"vastaanotto": [Vector3(-4.0, 0, -3.3), "[E] Vastaanotto: huone yöksi"],
	"sanky": [Vector3(6.0, 0, -1.2), "[E] Sänky (huone pitää maksaa ensin vastaanotolla)"],
}
const AMBIENT := ["Aamiainen tarjoillaan kuudesta yhdeksään.", "Sauna lämpiää vain pyynnöstä.",
	"Avain tiskille, kun lähdette.", "Kuka tähän aikaan vielä soittaa?", "Huone kaksi-yksi-neljä, toinen kerros... eiku tuossa."]

signal exited(where: String)
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var built := false
var clerk: Node3D
var _enter_frame := -1
var _bubbles := {}
var _chat_t := 7.0


func ensure_built() -> void:
	if built:
		return
	built = true
	_build_room()
	_build_lobby()
	_build_desk()
	_build_guest_room()
	_build_people()
	walker = Walker.new()
	walker.alusta = "carpet"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0)]
	add_child(walker)


func enter() -> void:
	ensure_built()
	for who in _bubbles:
		_bubbles[who].text = ""
	active = true
	busy = false
	_enter_frame = Engine.get_process_frames()
	walker.position = (spots.ovi[0] as Vector3) + Vector3(0, 0, -1.0)
	walker.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	walker.activate()


## Aamu hotellissa: pelaaja herää huoneesta, sängyn vierestä (nukkumisen jälkeen avain palautuu).
func enter_room() -> void:
	enter()
	walker.position = (spots.sanky[0] as Vector3) + Vector3(-1.2, 0, 0.4)
	walker.rotation.y = B.yaw_to(Vector3(-1, 0, 0.3))


func leave() -> void:
	active = false
	if walker != null:
		walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(who: Node3D, text: String, t := 3.6) -> void:
	if not _bubbles.has(who):
		return
	var b: Label3D = _bubbles[who]
	b.text = text
	b.set_meta("t", t)


func _process(delta: float) -> void:
	if not built:
		return
	spots.sanky[1] = "[E] Sänky: nuku (päivä päättyy)" if has_key else "[E] Sänky (huone pitää maksaa ensin vastaanotolla)"
	for who in _bubbles:
		var b: Label3D = _bubbles[who]
		if b.text == "":
			continue
		var left: float = b.get_meta("t") - delta
		b.set_meta("t", left)
		if left <= 0.0:
			b.text = ""
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	_chat_t -= delta
	if _chat_t <= 0.0:
		_chat_t = randf_range(12.0, 20.0)
		say(clerk, AMBIENT.pick_random())
	var p := walker.position
	var best := ""
	var bd := 1.6
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	spot = best
	hint = "" if best == "" else spots[best][1]
	if best == "" or not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit("ovi")
	else:
		acted.emit(best)


# --- Rakennus ---------------------------------------------------------------------

func _build_room() -> void:
	B.mesh(self, B.boxm(Vector3(80, 0.2, 80)), Vector3(0, -0.2, 0), Color(0.06, 0.06, 0.07))
	# Aulan matto: viininpunainen, tummat kuviorivit; huoneen matto vihreänharmaa.
	B.mesh(self, B.boxm(Vector3(SPLIT_X + HALF.x, 0.1, HALF.y * 2.0)), Vector3((SPLIT_X - HALF.x) / 2.0, -0.05, 0), CARPET)
	for ix in int((SPLIT_X + HALF.x) / 1.0):
		B.mesh(self, B.boxm(Vector3(0.5, 0.008, HALF.y * 2.0)), Vector3(-HALF.x + 0.5 + ix * 1.0, 0.004, 0), CARPET_B)
	B.mesh(self, B.boxm(Vector3(HALF.x - SPLIT_X, 0.1, HALF.y * 2.0)), Vector3((HALF.x + SPLIT_X) / 2.0, -0.05, 0), ROOM_CARPET)
	# Seinät: takaseinä ja päädyt täysikorkeina (kermanvalkoinen tapetti), alaosassa puupaneeli.
	for w in [[Vector2(-HALF.x, -HALF.y), Vector2(HALF.x, -HALF.y)], [Vector2(-HALF.x, -HALF.y), Vector2(-HALF.x, HALF.y)],
			[Vector2(HALF.x, -HALF.y), Vector2(HALF.x, HALF.y)]]:
		B.wall(self, w[0], w[1], WALL_H, WALL, WALL_H)
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 1.1, 0.04)), Vector3(0, 0.55, -HALF.y + 0.12), WOOD)
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.06, 0.07)), Vector3(0, 1.12, -HALF.y + 0.13), WOOD.lightened(0.2))
	for sx: float in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(0.04, 1.1, HALF.y * 2.0)), Vector3(sx * (HALF.x - 0.12), 0.55, 0), WOOD)
	# Väliseinä oviaukolla (aula | huone).
	for seg: Vector2 in [Vector2(-HALF.y, GAP.x), Vector2(GAP.y, HALF.y)]:
		B.wall(self, Vector2(SPLIT_X, seg.x), Vector2(SPLIT_X, seg.y), WALL_H, WALL.darkened(0.04), WALL_H)
	B.mesh(self, B.boxm(Vector3(0.3, 0.3, GAP.y - GAP.x + 0.2)), Vector3(SPLIT_X, WALL_H - 0.15, (GAP.x + GAP.y) / 2.0), WALL.darkened(0.04))
	var door_sign := B.sign_plate(self, "HUONE 214  →", VALJUS_BLUE, Color.WHITE, 0.18, 28)
	door_sign.position = Vector3(SPLIT_X - 0.05, 2.45, (GAP.x + GAP.y) / 2.0)
	door_sign.rotation.y = -PI / 2.0
	# Etuseinä matalana (kamera): ulko-oven aukko ja kynnys.
	var dx: float = spots.ovi[0].x
	B.wall(self, Vector2(-HALF.x, HALF.y), Vector2(dx - 1.0, HALF.y), 0.55, WOOD, 0.55)
	B.wall(self, Vector2(dx + 1.0, HALF.y), Vector2(HALF.x, HALF.y), 0.55, WOOD, 0.55)
	B.mesh(self, B.boxm(Vector3(2.0, 0.04, 0.3)), Vector3(dx, 0.02, HALF.y), BRASS.darkened(0.3))
	for e: float in [-0.5, 0.5]:  # lasiovet auki sisäänpäin
		var leaf := B.mesh(self, B.boxm(Vector3(0.9, 0.55, 0.05)), Vector3(dx + e * 1.9, 0.28, HALF.y - 0.45), WOOD.darkened(0.2))
		leaf.rotation.y = e * 1.2
	var out_sign := B.sign_plate(self, "ULOS  →", VALJUS_BLUE, Color.WHITE, 0.22, 34)
	out_sign.position = Vector3(dx, 0.8, HALF.y - 0.05)
	out_sign.rotation.x = -0.6
	# Valaistus: aulassa lämmin, huoneessa himmeämpi.
	for lx: float in [-7.0, -3.5, 0.0, 6.0]:
		var light := OmniLight3D.new()
		light.position = Vector3(lx, WALL_H - 0.5, 0.0)
		light.omni_range = 8.0
		light.light_energy = 0.65 if lx < SPLIT_X else 0.5
		light.light_color = Color(1.0, 0.9, 0.72)
		add_child(light)


## Vastaanottotiski takaseinällä: tummapuinen tiski, marmorikansi, avainteline numeroituine koukkuineen, soittokello,
## kassakone, lomaketeline ja HOTELLI VALJUS -kyltti (sininen levy, kuten julkisivun kyltti kuvassa 1989).
func _build_desk() -> void:
	var cz := -HALF.y + 1.2
	B.solid(self, Vector3(4.2, 1.05, 0.8), Vector3(-4.0, 0.52, cz + 0.4), WOOD)
	B.mesh(self, B.boxm(Vector3(4.35, 0.06, 0.95)), Vector3(-4.0, 1.08, cz + 0.4), Color(0.86, 0.84, 0.8))  # marmorikansi
	for k in 6:  # tiskin etupaneelin kehykset
		B.mesh(self, B.boxm(Vector3(0.55, 0.7, 0.03)), Vector3(-5.8 + k * 0.72, 0.52, cz + 0.82), WOOD.lightened(0.12))
	B.mesh(self, B.cyl(0.07, 0.08, 0.04, 14), Vector3(-2.9, 1.14, cz + 0.55), BRASS)  # soittokello
	B.mesh(self, B.sphere(0.025), Vector3(-2.9, 1.18, cz + 0.55), BRASS.lightened(0.2))
	B.mesh(self, B.boxm(Vector3(0.38, 0.22, 0.32)), Vector3(-4.6, 1.22, cz + 0.15), Color(0.82, 0.8, 0.74))  # kassa
	B.mesh(self, B.boxm(Vector3(0.28, 0.1, 0.12)), Vector3(-4.6, 1.38, cz + 0.05), Color(0.08, 0.12, 0.08))
	B.mesh(self, B.boxm(Vector3(0.3, 0.05, 0.22)), Vector3(-3.4, 1.14, cz + 0.45), Color(0.95, 0.95, 0.9))  # vieraskirja
	# Avainteline takaseinällä: levy ja 20 koukkua, joissa messinkiset numerolätkät.
	B.mesh(self, B.boxm(Vector3(2.6, 1.3, 0.08)), Vector3(-4.0, 1.9, -HALF.y + 0.2), WOOD.darkened(0.2))
	for r in 3:
		for c in 8:
			var kx := -5.05 + c * 0.3
			B.mesh(self, B.boxm(Vector3(0.1, 0.16, 0.025)), Vector3(kx, 1.45 + r * 0.38, -HALF.y + 0.27),
				BRASS if not (r == 1 and c == 4) else Color(0.55, 0.12, 0.1))  # huone 214 puuttuu: punainen pelilätkä
			B.mesh(self, B.cyl(0.012, 0.012, 0.05, 6), Vector3(kx, 1.56 + r * 0.38, -HALF.y + 0.26), BRASS.darkened(0.3), Vector3(90, 0, 0))
	var kyltti := B.sign_plate(self, "HOTELLI VALJUS", VALJUS_BLUE, Color.WHITE, 0.45, 70)
	kyltti.position = Vector3(-4.0, 2.95, -HALF.y + 0.16)
	var vast := B.sign_plate(self, "VASTAANOTTO · RECEPTION", Color(0.97, 0.97, 0.94), VALJUS_BLUE, 0.17, 26)
	vast.position = Vector3(-4.0, 2.6, -HALF.y + 0.16)
	var kello := B.mesh(self, B.cyl(0.26, 0.26, 0.05, 24), Vector3(-1.2, 2.5, -HALF.y + 0.16), Color(0.97, 0.97, 0.93), Vector3(90, 0, 0))
	kello.material_override = B.unshaded(Color(0.97, 0.97, 0.93))
	B.mesh(self, B.boxm(Vector3(0.025, 0.2, 0.02)), Vector3(-1.2, 2.58, -HALF.y + 0.2), Color(0.05, 0.05, 0.05))
	B.mesh(self, B.boxm(Vector3(0.14, 0.025, 0.02)), Vector3(-1.14, 2.5, -HALF.y + 0.2), Color(0.05, 0.05, 0.05))


## Aulan kalusteet: nahkasohva ja nojatuoli sohvapöydän ympärillä, ruukkukasvi, esiteteline, sanomalehtiteline.
func _build_lobby() -> void:
	var leather := Color(0.32, 0.18, 0.1)
	B.solid(self, Vector3(2.4, 0.45, 0.95), Vector3(-6.2, 0.22, 0.6), leather)  # sohvan istuin
	B.mesh(self, B.boxm(Vector3(2.4, 0.5, 0.22)), Vector3(-6.2, 0.7, 1.0), leather.darkened(0.1))  # selkänoja (ovea kohti)
	for e: float in [-1.15, 1.15]:
		B.mesh(self, B.boxm(Vector3(0.2, 0.62, 0.95)), Vector3(-6.2 + e, 0.4, 0.6), leather.darkened(0.15))
	B.solid(self, Vector3(1.1, 0.4, 0.6), Vector3(-6.2, 0.2, -0.7), Color(0.28, 0.17, 0.1))  # sohvapöytä
	B.mesh(self, B.boxm(Vector3(1.14, 0.04, 0.64)), Vector3(-6.2, 0.42, -0.7), Color(0.14, 0.1, 0.07))
	B.mesh(self, B.boxm(Vector3(0.36, 0.015, 0.26)), Vector3(-6.4, 0.45, -0.7), Color(0.9, 0.2, 0.15))  # lehti pöydällä
	B.solid(self, Vector3(0.9, 0.45, 0.9), Vector3(-3.5, 0.22, 0.2), leather)  # nojatuoli
	B.mesh(self, B.boxm(Vector3(0.9, 0.55, 0.2)), Vector3(-3.5, 0.7, 0.58), leather.darkened(0.1))
	# Ruukkukasvi (kumipuu) ja ulko-oven maton edessä rouhematto.
	B.mesh(self, B.cyl(0.26, 0.2, 0.5, 14), Vector3(-0.2, 0.25, 4.2), Color(0.7, 0.45, 0.3))
	for k in 6:
		var lf := B.mesh(self, B.sphere(0.28), Vector3(-0.2 + 0.18 * cos(k * 1.05), 0.9 + 0.22 * (k % 3), 4.2 + 0.18 * sin(k * 1.05)), Color(0.12, 0.38, 0.14))
		lf.scale = Vector3(1.0, 0.6, 1.0)
	B.mesh(self, B.cyl(0.04, 0.04, 0.9, 8), Vector3(-0.2, 0.7, 4.2), Color(0.3, 0.2, 0.1))
	B.mesh(self, B.boxm(Vector3(2.6, 0.015, 1.1)), Vector3(-6.0, 0.012, 4.6), Color(0.15, 0.15, 0.16))  # ovimatto
	# Esiteteline ja lehtiteline takaseinän vieressä.
	B.solid(self, Vector3(0.7, 1.5, 0.3), Vector3(-8.2, 0.75, -3.0), Color(0.55, 0.55, 0.57))
	for k in 4:
		for j in 3:
			B.mesh(self, B.boxm(Vector3(0.18, 0.28, 0.02)), Vector3(-8.4 + j * 0.2, 0.55 + k * 0.32, -2.84),
				[Color(0.95, 0.85, 0.2), Color(0.3, 0.55, 0.85), Color(0.9, 0.3, 0.25), Color(0.95, 0.95, 0.9)][(j + k) % 4])
	# Seinätaulu aulan päädyssä (Oulujärvi-maisema).
	B.mesh(self, B.boxm(Vector3(1.6, 1.0, 0.05)), Vector3(-7.4, 2.1, -HALF.y + 0.15), WOOD.darkened(0.3))
	B.mesh(self, B.boxm(Vector3(1.45, 0.85, 0.05)), Vector3(-7.4, 2.1, -HALF.y + 0.17), Color(0.45, 0.62, 0.78))
	B.mesh(self, B.boxm(Vector3(1.45, 0.3, 0.05)), Vector3(-7.4, 1.88, -HALF.y + 0.19), Color(0.2, 0.4, 0.22))


## Huone 214: parisänky (sängynpääty, patja, peitto, kaksi tyynyä), yöpöydät lamppuineen, vaatekaappi, kirjoituspöytä
## puhelimineen, putkitelevisio ja ikkuna verhoineen.
func _build_guest_room() -> void:
	var bx := 6.0
	var bz := -3.5
	B.solid(self, Vector3(1.7, 0.3, 2.1), Vector3(bx, 0.15, bz), WOOD.darkened(0.1))  # sänkyrunko
	B.mesh(self, B.boxm(Vector3(1.6, 0.25, 2.0)), Vector3(bx, 0.42, bz), Color(0.93, 0.93, 0.9))  # patja
	B.mesh(self, B.boxm(Vector3(1.66, 0.12, 1.3)), Vector3(bx, 0.6, bz + 0.35), Color(0.55, 0.2, 0.2))  # peitto
	B.mesh(self, B.boxm(Vector3(1.66, 0.04, 0.3)), Vector3(bx, 0.67, bz - 0.28), Color(0.93, 0.9, 0.82))  # käänne
	for e: float in [-0.4, 0.4]:
		B.mesh(self, B.boxm(Vector3(0.62, 0.14, 0.38)), Vector3(bx + e, 0.62, bz - 0.8), Color(0.97, 0.97, 0.95))  # tyynyt
	B.mesh(self, B.boxm(Vector3(1.8, 1.0, 0.1)), Vector3(bx, 0.7, bz - 1.1), WOOD)  # sängynpääty
	for e: float in [-1.0, 1.0]:  # yöpöydät
		B.solid(self, Vector3(0.5, 0.5, 0.45), Vector3(bx + e * 1.3, 0.25, bz - 0.8), WOOD.lightened(0.1))
		B.mesh(self, B.cyl(0.07, 0.1, 0.22, 10), Vector3(bx + e * 1.3, 0.62, bz - 0.8), Color(0.9, 0.9, 0.85))
		var sh := B.mesh(self, B.cyl(0.14, 0.18, 0.2, 12), Vector3(bx + e * 1.3, 0.84, bz - 0.8), Color(0.98, 0.9, 0.62))
		sh.material_override = B.unshaded(Color(1.0, 0.92, 0.65))
	var bl := OmniLight3D.new()
	bl.position = Vector3(bx, 1.6, bz)
	bl.omni_range = 4.0
	bl.light_energy = 0.4
	bl.light_color = Color(1.0, 0.85, 0.6)
	add_child(bl)
	# Vaatekaappi huoneen perällä vasemmalla, kirjoituspöytä ja televisio.
	B.solid(self, Vector3(1.0, 2.0, 0.6), Vector3(3.5, 1.0, -HALF.y + 0.5), WOOD.lightened(0.05))
	B.mesh(self, B.boxm(Vector3(0.02, 1.7, 0.02)), Vector3(3.5, 1.0, -HALF.y + 0.82), BRASS.darkened(0.2))
	B.solid(self, Vector3(1.4, 0.75, 0.6), Vector3(8.0, 0.37, -1.0), WOOD.lightened(0.1))  # kirjoituspöytä oikealla seinällä
	B.mesh(self, B.boxm(Vector3(0.28, 0.1, 0.22)), Vector3(8.0, 0.8, -1.3), Color(0.82, 0.8, 0.72))  # puhelin
	B.mesh(self, B.boxm(Vector3(0.1, 0.06, 0.1)), Vector3(8.0, 0.86, -1.3), Color(0.15, 0.15, 0.15))
	B.solid(self, Vector3(0.8, 0.55, 0.5), Vector3(3.6, 0.27, 2.5), WOOD)  # tv-taso
	B.mesh(self, B.boxm(Vector3(0.62, 0.5, 0.5)), Vector3(3.6, 0.8, 2.5), Color(0.18, 0.18, 0.2))  # putkitelevisio
	B.mesh(self, B.boxm(Vector3(0.5, 0.38, 0.02)), Vector3(3.95, 0.82, 2.5), Color(0.1, 0.16, 0.18), Vector3(0, 90, 0))
	# Ikkuna oikeassa seinässä: kirkas taivas, verhot ja ikkunalauta.
	var wy := 1.9
	var win := B.mesh(self, B.boxm(Vector3(0.05, 1.2, 1.6)), Vector3(HALF.x - 0.14, wy, -3.5), Color(0.68, 0.82, 0.95))
	win.material_override = B.unshaded(Color(0.68, 0.82, 0.95))
	for e: float in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(0.06, 1.5, 0.45)), Vector3(HALF.x - 0.17, wy, -3.5 + e * 0.95), Color(0.75, 0.45, 0.2))
	B.mesh(self, B.boxm(Vector3(0.05, 0.05, 1.6)), Vector3(HALF.x - 0.13, wy, -3.5), Color(0.95, 0.95, 0.92))
	B.mesh(self, B.boxm(Vector3(0.05, 1.2, 0.05)), Vector3(HALF.x - 0.13, wy, -3.5), Color(0.95, 0.95, 0.92))
	var rn := B.sign_plate(self, "214", BRASS, Color(0.1, 0.07, 0.03), 0.2, 30)
	rn.position = Vector3(SPLIT_X + 0.08, 1.7, (GAP.x + GAP.y) / 2.0 + 0.9)
	rn.rotation.y = PI / 2.0


func _build_people() -> void:
	clerk = Looks.make(self, {"shirt": Color(0.96, 0.96, 0.94), "pants": Color(0.12, 0.14, 0.24), "shoes": Color(0.08, 0.08, 0.08),
		"hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.28, 0.2), "height": 1.78})
	clerk.position = Vector3(-4.0, 0, -HALF.y + 0.55)
	clerk.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	clerk.play("Idle", 0.0)
	_bubbles[clerk] = B.bubble(clerk, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
