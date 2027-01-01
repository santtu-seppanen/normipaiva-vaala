extends CharacterBody3D
## Pelaaja jalan ulkona: W/S eteen/taakse, A/D kääntyy, Shift juoksee. Kamera takaa kuten pyörällä.
## Sama rajapinta kuin pyörällä (speed, controls_enabled, surface, stun, set_carrying, activate_camera),
## jotta vaarat, kartat ja pelilogiikka toimivat kummalla tahansa.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Kanto := preload("res://scripts/kanto.gd")
const DrunkWobble := preload("res://scripts/drunk_wobble.gd")
const Ote := preload("res://scripts/ote.gd")
const Alusta := preload("res://scripts/alusta.gd")
const Askelma := preload("res://scripts/askelma.gd")
const Kahluu := preload("res://scripts/kahluu.gd")

const WALK := 2.3
const RUN := 5.4
## Juoksu kuluttaa kuntoa hitaammin kuin pyörän spurtti: täydellä kunnolla jaksaa juosta noin 20 s.
const RUN_DRAIN := 5.0
const TURN := 2.6
## Kameran suuntaan kuljettaessa (cam_ctl.gd kameran_suuntaan) hahmo kääntyy kulkusuuntaan: 1/s, puolikäännös noin 0,3 s.
const KAANNOS := 10.0
const KAANNOS_KUORMA := 4.0  # ruohonleikkuri tai kivi käsissä
const GRAVITY := 20.0
const JUMP_SPEED := 6.5
const KIILA_VAUHTI := 2.0  # kiilautuneen putoamisvauhti ei kasva tästä (V-687)

var controls_enabled := true
var world: Node3D
var surface := "asphalt"
## Alusta ilman world-kenttää (main.gd: mökki ja Vaala): func(kävelijä) -> alustan nimi. Kysytään askeleella ja joka puoli sekuntia.
var alusta_fn := Callable()
var _alusta_t := 0.0
var kahluu: Kahluu  # vyötäröä syvemmälle ei pääse (main.gd asettaa; null = ei rajaa)
var speed := 0.0
var _strafe := 0.0  # sivuttaisvauhti (hiiriohjauksen A/D)
## Kestävyys: juoksu kuluttaa, kävely ja seisominen palauttavat. Tyhjänä ei voi juosta ennen kuin palautuu.
var stamina := 100.0
var exhausted := false
## Asento paikallaan seistessä (esim. marjojen poiminnan kyykky); tyhjä = tavallinen seisominen.
var pose := ""
## Juoksu estetty (esim. ruohonleikkurin työntäminen).
var no_run := false
## Vieraan koiran purema (main.gd): ontuu, ja kunto palautuu hitaammin. Pyörä lukee saman (raskaampi polkea).
var hurt := false
var hurt_speed := HURT_SPEED  # karhun haava hidastaa enemmän
const HURT_SPEED := 0.6
const HURT_RECOVER := 0.5
## Humala (main.gd asettaa aina, tilasta riippumatta), portaittain:
## - yli DrunkWobble.LIMIT (0,5): kävely heittelee ja ohjaus laahaa (käännös tulee viiveellä),
## - yli DRUNK_LURCH (0,8): juoksu vain hölkkää ja välillä iso horjahdus sivulle (pari askelta väärään suuntaan),
## - yli DRUNK_FALL (0,95): hölkässä ja rinteessä kaatuilee (maahan ja ylös) ja välillä vasen ja oikea vaihtuvat.
const DRUNK_LURCH := 0.8
const DRUNK_FALL := 0.95
const KAATUU_MIN := 5.0  # hölkkäsekunteja kaatumisten välissä (rinteessä kävely kuluttaa 0,6-kertaisesti)
const KAATUU_MAX := 15.0
const DRUNK_JOG := 3.6  # kovassa humalassa juoksun yläraja (m/s)
var drunk := 0.0
var _drunk_wobble := DrunkWobble.new()
var _steer_in := 0.0
var _lurch_t := 5.0
var _kaatuu_t := KAATUU_MAX * 0.6  # hölkkää jäljellä seuraavaan kaatumiseen (s)
var _mirror_t := 0.0  # > 0: vasen ja oikea vaihtuneet
var _mirror_cd := 14.0
## Päivän tilojen palkinnot ja haitat (main.gd _stat_effects). Pyörä lukee näistä nopeuden, kulutuksen ja spurtin.
var speed_mult := 1.0  # nälkä: kävely ja juoksu
var run_mult := 1.0  # kipu: juoksu
var jump_mult := 1.0  # kipu: hyppy
var drain_mult := 1.0  # väsymys: juoksun ja spurtin kulutus
var recover_mult := 1.0  # väsymys: palautuminen
var no_sprint := false  # stamina: juoksu ja spurtti eivät toimi
## Istuu (arki.gd kanto): ei liiku eikä putoa, Sitting_Idle. sit() asettaa ja purkaa.
var seated := false
var sit_cam_yaw := 0.0  # kameran lepokulma istuessa (sit(), V-336)
var _breath_t := 0.0
var _breath_tail := 0  # toipumisen jälkeiset hengityskierrokset

var _body: Node3D
var _cam: Camera3D
var _cam_ready := false
var _stun := 0.0
var _push := Vector3.ZERO
var _bag: Node3D
var _kanister: Node3D  # Kaisuan dieselkanisteri vasemmassa kädessä (kaisua.gd, malli ja ote kanto.gd)
var _step_t := 0.0
var _nousu := 0.0  # reunan yli astuttu korkeus (askelma.gd), jonka hahmo vielä nousee näkyvissä
var _kiilassa := 0.0  # s rinteen ja seinän välissä ilman lattiaa ja putoamatta (V-687)
var _ilmassa := 0.0  # s ilman lattiaa (hypätessä heti 1): hyppyasento vasta 0,35 s jälkeen (V-763)


func _ready() -> void:
	collision_mask |= 16  # maasto (Terrain.COLLISION_LAYER)
	add_child(B.capsule_shape(0.3, 1.8))
	_body = Looks.make(self, Looks.player())
	Looks.add_cap(_body)
	CamCtl.mark_own_body(_body)
	# Kuutonen K-Marketin kassissa oikeassa kädessä (Looks.hang_bag joka ruutu).
	_bag = Looks.beer_bag()
	_bag.top_level = true
	_bag.add_to_group("kehys")  # siirtyy kartan kehyksen mukana (main.gd _on_kehys_siirtyi)
	_body.add_child(_bag)
	_bag.visible = false
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.far = 900.0
	_cam.top_level = true
	_cam.add_to_group("kehys")  # siirtyy kartan kehyksen mukana (main.gd _on_kehys_siirtyi)
	add_child(_cam)


## Kamera päälle ja heti paikalleen. Muuten se siirtyisi vasta seuraavassa fysiikkaruudussa, ja väliin jäisi kuva vanhasta
## paikasta: uuden pelin alussa harmaa ruutu 8,5 km maan alta, kunnes pihan ensimmäinen kuva oli piirretty.
func activate_camera() -> void:
	_cam.current = true
	kamera_paikalleen()


func kamera_paikalleen() -> void:
	if is_inside_tree():
		_update_camera(0.0)
	_cam_ready = false


## Alun paikka maan pintaan (main.gd _ready, peli tauolla): hahmo ei putoa 0,3 m pelin ensimmäisillä ruuduilla.
func laske_maahan() -> void:
	move_and_collide(Vector3.DOWN * 0.6)
	_ilmassa = 0.0
	_body.play("Idle", 0.0)


func _process(delta: float) -> void:
	if _bag.visible:
		Looks.hang_bag(_body, _bag, delta)


func set_carrying(carrying: bool) -> void:
	_bag.visible = carrying


## Kädessä kannettava esine (huussin sanko, halkosyli, kahvikuppi); null = tyhjät kädet. Kallen säkki ja
## tynnyri (#162) {"kanto": laji}: olalle ja selkään (kalle_kuorma.gd).
var _held: Node3D
var _kanto := false  # _held on kanto.gd:n otteessa


## Leikkurin aisa käsiin (aisa maailmassa, basis.x = akseli; joka ruutu) ja irti.
func tyonna(aisa: Transform3D) -> void:
	Kanto.tyonna(_body, _body.global_transform.affine_inverse() * aisa)


func tyonto_irti() -> void:
	Kanto.irti(_body)
	_kanisteri_ote()



## grip: sylinterin muotoinen esine (tölkki, kuppi) otetaan sormilla kiinni (scripts/ote.gd): {"r": säde, "at": esineen
## akselin kohta kämmenen keskelle, "opts": Ote.hold-optiot}. Tyhjä = vanha kiinnitys luuhun (bone, offset) ilman otetta.
## {"kanto": laji} = sanko tai halkosyli molempien käsien IK:lla (scripts/kanto.gd).
func set_held(node: Node3D, grip := {}) -> void:
	if _held != null:
		if _kanto:
			Kanto.irti(_body)
			_kanto = false
		else:
			Ote.release(_body, "_r")
		if is_instance_valid(_held):
			_held.queue_free()
		_held = null
		_kanisteri_ote()
	if node != null:
		if grip.has("kanto"):
			_kanto = true
			_held = node
			Kanto.ota(_body, grip.kanto, node)
		elif grip.is_empty():
			_held = _body.attach("hand_r", node, Vector3(0, -0.05, 0))
		else:
			_held = Ote.hold(_body, "_r", node, float(grip.r), grip.get("at", Vector3.ZERO), grip.get("opts", {"pysty": 1.0}))


## Istu (on) niin, että hahmon juuri on root (maailmassa) ja kasvot yaw-kulmaan (B.yaw_to); on = false nousee
## paikaltaan (kutsuja siirtää pelaajan istuimen eteen).
## cam_yaw = kameran lepokulma istuessa (0 = selän takana; cam_ctl.gd rest_yaw).
func sit(on: bool, root := Vector3.ZERO, yaw := 0.0, cam_yaw := 0.0) -> void:
	seated = on
	# Kamera kääntyy kerran lepokulmaan (hiirikatselussa yaw ei palaa itsestään) ja nousten takaisin selän taakse.
	if on and cam_yaw != 0.0:
		CamCtl.yaw = cam_yaw
	elif not on and sit_cam_yaw != 0.0:
		CamCtl.yaw = 0.0
	sit_cam_yaw = cam_yaw if on else 0.0
	speed = 0.0
	_strafe = 0.0
	velocity = Vector3.ZERO
	if on:
		rotation.y = yaw
		global_position += root - _body.global_position
		_body.play("Sitting_Idle", 0.3)
	else:
		_body.play("Idle", 0.3)


func set_kanister(on: bool) -> void:
	if on == (_kanister != null):
		return
	if on:
		_kanister = Kanto.kanisteri()
		Kanto.ota(_body, "kanisteri", _kanister)
	else:
		_kanister.queue_free()
		_kanister = null
		Kanto.irti(_body, ["_l"])


## Vasen käsi takaisin kanisterin kahvaan, kun toinen esine tai leikkurin aisa on vapauttanut molemmat kädet.
func _kanisteri_ote() -> void:
	if _kanister != null:
		_kanister.get_parent().remove_child(_kanister)
		Kanto.ota(_body, "kanisteri", _kanister)


func is_stunned() -> bool:
	return _stun > 0.0


## Potku tai tönäisy: kaatuu maahan ja nousee hetken päästä.
func stun(direction: Vector3, seconds := 1.6) -> void:
	_stun = seconds
	speed = 0.0
	_push = direction * 5.0
	_body.play("Death01", 0.05, 2.0)
	Sfx.play("body_fall", -2.0)


## Kevyt osuma (kettukarkki): horjahtaa hetken taaksepäin kaatumatta.
func stagger(direction: Vector3) -> void:
	_stun = 0.35
	speed = 0.0
	_push = direction * 2.5


## Kunnon kulutus ja palautuminen. Pyörän spurtti käyttää samaa mittaria (jalat ovat samat).
func tire(exerting: bool, resting: bool, delta: float, drain := 18.0) -> void:
	if exerting:
		stamina = maxf(0.0, stamina - drain * drain_mult * delta)
		if stamina <= 0.0:
			exhausted = true
	else:
		stamina = minf(100.0, stamina + (22.0 if resting else 12.0) * (HURT_RECOVER if hurt else 1.0) * recover_mult * delta)
		if exhausted and stamina >= 35.0:
			exhausted = false
	# Hengästyneenä kuuluu puuskutus (äänitteet, assets/sounds/LICENSE.md): ihan poikki nopeaa puuskutusta, kunnon
	# palatessa raskaita hengityskierroksia ja toivuttua vielä pari hiljaisempaa. Seuraava alkaa, kun edellinen on soinut.
	if exhausted or _breath_tail > 0:
		_breath_t -= delta
		if _breath_t <= 0.0:
			var pitch := randf_range(0.95, 1.05)
			if exhausted and stamina < 15.0:
				_breath_t = Sfx.play_len("pant", -9.0, pitch * 1.05) + randf_range(0.05, 0.15)
			else:
				if not exhausted:
					_breath_tail -= 1
				_breath_t = Sfx.play_len("breath", -11.0 if exhausted else -16.0, pitch) + randf_range(0.1, 0.35)
	if exhausted:
		_breath_tail = 2  # toivuttua vielä kaksi hiljaisempaa hengityskierrosta


func _physics_process(delta: float) -> void:
	if seated:
		velocity = Vector3.ZERO
		_body.play("Sitting_Idle", 0.3)
		_update_camera(delta)
		return
	if world != null:
		surface = world.surface_at(global_position)
	elif alusta_fn.is_valid():
		_alusta_t -= delta
		if _alusta_t <= 0.0:
			_alusta_t = 0.5
			surface = alusta_fn.call(self)
	if _stun > 0.0:
		_stun -= delta
		_push = _push.move_toward(Vector3.ZERO, 10.0 * delta)
		velocity = Vector3(_push.x, velocity.y - GRAVITY * delta if not is_on_floor() else 0.0, _push.z)
		move_and_slide()
		if _stun <= 0.0:
			_body.play("Idle", 0.3)
		_update_camera(delta)
		return

	if kahluu != null and controls_enabled:
		kahluu.paivita(delta)
	var throttle := 0.0
	var steer := 0.0
	var strafe := 0.0
	var running := false
	var jump_pressed := false
	var kameraan := false  # kulku kameran suuntaan, hahmo kääntyy itse
	if controls_enabled:
		throttle = Input.get_axis("back", "forward")
		steer = Input.get_axis("right", "left")
		kameraan = not CamCtl.steering() and CamCtl.kameran_suuntaan()
		var juoksu := CamCtl.juoksee(throttle != 0.0 or steer != 0.0)
		running = juoksu and (throttle > 0.0 or (kameraan and (throttle != 0.0 or steer != 0.0))) \
			and not exhausted and not no_run and not no_sprint
		jump_pressed = Input.is_action_just_pressed("hop") and pose == ""
		if CamCtl.steering():
			# Hiiri kääntää hahmoa, A/D sivuttain.
			rotation.y += CamCtl.yaw
			CamCtl.yaw = 0.0
			strafe = -steer  # steer on vasemmalle positiivinen, side (basis.x) osoittaa oikealle
			steer = 0.0
	if controls_enabled and drunk > DrunkWobble.LIMIT:
		var st := _drunk_controls(steer, strafe, delta)
		steer = st.x
		strafe = st.y
	var kaannos := 0.0  # hahmon käännös kohti kulkusuuntaa (rad), kamera pysyy paikallaan
	var hidas := 1.0
	if kameraan:
		# Kuten GTA V:ssä ja Red Dead 2:ssa: kulkusuunta on kameran suunta + WASD:n suunta. Hahmo kääntyy siihen ja kulkee
		# nenänsä suuntaan, joten täyskäännös on pieni kaari. Kuorma ja ruohonleikkuri kääntyvät hitaammin.
		var ero := wrapf(CamCtl.yaw + atan2(steer, throttle), -PI, PI)
		throttle = minf(Vector2(steer, throttle).length(), 1.0)
		steer = 0.0
		if throttle > 0.05:
			hidas = clampf(cos(ero), 0.15, 1.0)
			kaannos = ero * (1.0 - exp(-(KAANNOS_KUORMA if no_run else KAANNOS) * delta))
			if no_run:
				kaannos = clampf(kaannos, -TURN * delta, TURN * delta)
	tire(running, absf(speed) < 0.2, delta, RUN_DRAIN)
	var ground: float = world.speed_factor(global_position, "runner") if world != null else 1.0
	var want := throttle * (RUN * run_mult if running else WALK) * ground * speed_mult
	if throttle < 0.0:
		want *= 0.6  # peruutuskävely
	want *= hidas
	if hurt:
		want *= hurt_speed  # ontuu
	if kahluu != null:
		want *= kahluu.hidastus()
	if drunk > DRUNK_LURCH:
		want = minf(want, DRUNK_JOG)  # kännissä ei juosta, hölkätään
	speed = move_toward(speed, want, 12.0 * delta)
	if controls_enabled:
		steer += _drunk_wobble.steer(drunk, clampf(absf(speed) / WALK, 0.0, 1.0), delta) * 0.6
	rotation.y += steer * TURN * delta + kaannos
	if kameraan:
		CamCtl.yaw = wrapf(CamCtl.yaw - kaannos, -PI, PI)
	_strafe = move_toward(_strafe, strafe * WALK * 0.8 * ground * speed_mult, 12.0 * delta)

	var fwd := -global_transform.basis.z
	var side := global_transform.basis.x
	velocity.x = fwd.x * speed + side.x * _strafe
	velocity.z = fwd.z * speed + side.z * _strafe
	if is_on_floor() or (_kiilassa > 0.3 and jump_pressed):
		_ilmassa = 1.0 if jump_pressed else 0.0
		velocity.y = JUMP_SPEED * jump_mult if jump_pressed else 0.0
		_kiilassa = 0.0
		if jump_pressed:
			Sfx.play("whoosh", -8.0, 1.4)
	else:
		_ilmassa += delta
		velocity.y -= GRAVITY * delta
	if kahluu != null and controls_enabled and is_on_floor():
		velocity = kahluu.rajaa(velocity)
	var liike := Vector3(velocity.x, 0, velocity.z)
	move_and_slide()
	# Jyrkän rinteen ja seinän väliin kiilautunut ei ole lattialla eikä putoa: ilman tätä putoamisvauhti kasvaa paikallaan,
	# kunnes hahmo menee maan läpi (V-687). Hyppy auttaa irti.
	if not is_on_floor() and velocity.y < -KIILA_VAUHTI and get_real_velocity().y > -0.5:
		velocity.y = -KIILA_VAUHTI
		_kiilassa += delta
	elif get_real_velocity().y < -KIILA_VAUHTI:
		_kiilassa = 0.0
	if is_on_wall() and is_on_floor():
		var nousu := Askelma.astu(self, liike)
		if nousu > 0.0:
			velocity.x = liike.x
			velocity.z = liike.z
			_nousu += nousu
	if _nousu > 0.0:  # hahmo nousee reunalle pehmeästi, vaikka kapseli on jo sen päällä
		_nousu = move_toward(_nousu, 0.0, 1.4 * delta)
		_body.position.y = -_nousu
	speed = Vector2(velocity.x, velocity.z).dot(Vector2(fwd.x, fwd.z))
	if controls_enabled and drunk > DRUNK_LURCH:
		_drunk_stumble(fwd, side, delta)

	var s := maxf(absf(speed), absf(_strafe))
	# Hyppyasento vasta hypätessä tai oikeassa putoamisessa: paikalle siirretty hahmo laskeutuu 0,3 m kädet alhaalla (V-763).
	if not is_on_floor() and _kiilassa < 0.3 and _ilmassa > 0.35:
		_body.play("Jump", 0.1)
	elif s < 0.2:
		_body.play(pose if pose != "" else "Idle", 0.12 if pose != "" else 0.25)
	elif s < 2.8:
		_body.play("Walk", 0.2, signf(speed) * s / 1.6)
	else:
		_body.play("Sprint", 0.2, s / 6.0)
	# Askeleet alustan mukaan (alusta.gd), juostessa kovempaa.
	_step_t += s * delta
	var stride := 0.75 if s < 2.8 else 1.4
	if _step_t > stride:
		_step_t = 0.0
		if world == null and alusta_fn.is_valid():
			surface = alusta_fn.call(self)
			_alusta_t = 0.5
		Alusta.askel(surface, s > 2.8)
	_update_camera(delta)


## Humalan ohjaus: käännös laahaa (viive kasvaa humalan mukaan), ja yli DRUNK_FALL:n puolet vaihtuvat välillä
## pariksi sekunniksi. Palauttaa (steer, strafe).
func _drunk_controls(steer: float, strafe: float, delta: float) -> Vector2:
	var k := clampf((drunk - DrunkWobble.LIMIT) / (1.0 - DrunkWobble.LIMIT), 0.0, 1.0)
	_steer_in = lerpf(_steer_in, steer, 1.0 - exp(-lerpf(14.0, 3.5, k) * delta))
	steer = _steer_in
	if drunk > DRUNK_FALL:
		_mirror_cd -= delta
		if _mirror_cd <= 0.0 and absf(speed) > 0.5:
			_mirror_cd = randf_range(10.0, 20.0)
			_mirror_t = randf_range(1.5, 2.5)
	if _mirror_t > 0.0:
		_mirror_t -= delta
		return Vector2(-steer, -strafe)
	return Vector2(steer, strafe)


## Horjahdukset (yli DRUNK_LURCH) ja kaatuminen (yli DRUNK_FALL hölkässä tai rinteessä).
func _drunk_stumble(fwd: Vector3, side: Vector3, delta: float) -> void:
	if not is_on_floor() or _stun > 0.0:
		return
	var moving := absf(speed) > 0.5 or absf(_strafe) > 0.5
	if not moving:
		return
	if drunk > DRUNK_FALL:
		var slope := get_floor_normal().y < 0.93
		var jog := absf(speed) > 2.8
		if slope or jog:
			_kaatuu_t -= delta * (1.0 if jog else 0.6)
			if _kaatuu_t <= 0.0:
				_kaatuu_t = randf_range(KAATUU_MIN, KAATUU_MAX)
				stun(fwd * 0.6, 2.6)  # kaatuu kasvoilleen ja nousee hetken päästä
				return
	_lurch_t -= delta * drunk
	if _lurch_t <= 0.0:
		_lurch_t = randf_range(3.5, 8.0)
		stagger(side * (1.0 if randf() < 0.5 else -1.0) * randf_range(0.8, 1.2) + fwd * 0.3)
		Alusta.askel(surface, true, 2.0)


func _update_camera(delta: float) -> void:
	var eye: Vector3 = _body.to_global(_body.bone_position("Head")) + Vector3.UP * 0.08
	CamCtl.rest_yaw = sit_cam_yaw if seated else 0.0
	CamCtl.update_camera(_cam, self, eye, 4.2, 2.6, absf(speed) > 0.5, delta, not _cam_ready)
	_cam_ready = true
