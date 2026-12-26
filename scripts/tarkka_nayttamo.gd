extends Node
## Tarkka näyttämö: lähikuvan paikka lähellä maailman origoa, taustana oikea paikka kaukana.
##
## Kajaani on pelimaailmassa noin 5 km päässä origosta (main.gd KAJAANI_POS; ennen siirtoa #432 37 km). Siellä 32-bittinen paikka on
## tarkka 0,5 mm:iin (ennen 2 mm:iin), mikä ei riitä lähikuvaan (perhon kuidut, lanka, kameran liike). Tämä solmu siirtää kohteen (esim. sidontapöydän tavarat) pelin
## ajaksi näyttämölle PAIKKA samaan ilmansuuntaan ja piirtää kuvan kahdessa osassa:
##   tausta = oikea paikka omalla kamerallaan (lineaarinen HDR-kuva),
##   taulu  = näyttämö pelin kameralla, tausta kaukorajalla: sama aurinko, taivas, varjot, syväterävyys ja sävytys.
## Pääikkunan 3D-piirto on pelin ajan pois, mutta sen kamera kulkee mukana oikeassa paikassa: äänet, väen ja puiden
## etäisyysrajat toimivat ennallaan.
##
## Käyttö: var n := Nayttamo.new(); add_child(n); n.avaa(poyta); n.lava.add_child(peli); ... n.sulje().
## siirto vie maailman pisteen näyttämön pisteeksi (esim. taustalla istuvan puhujan paikka kuplalle).

const PAIKKA := Vector3(0, 500, 0)  # tyhjää ilmaa: mitään ei ole kameran kaukorajan (KAUKORAJA) sisällä
const KAUKORAJA := 30.0
## Taustakuvan syvyys on sama 0,0018 (0 = kaukoraja) kummassakin piirrossa: Vulkanissa leikkausavaruuden z on 0–1, OpenGL:ssä
## (selain) -1–1. Kiinteä z 0,0018 olisi OpenGL:ssä 10 cm kameran edessä ja peittäisi koko näyttämön (V-889).
const TAUSTA_SHADER := "shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
uniform sampler2D kuva : filter_linear, repeat_disable;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, mix(CLIP_SPACE_FAR, 1.0, 0.0018), 1.0); } // juuri kaukorajan edessä: taivas ei piirry päälle
void fragment() { ALBEDO = texture(kuva, SCREEN_UV).rgb; }"

var siirto := Transform3D()
var lava: Node3D  # näyttämön juuri: kohde ja peli tämän lapsiksi
var taulu: SubViewport
var _tausta: SubViewport
var _tausta_kam: Camera3D
var _paikan_kam: Camera3D  # pääikkunan kamera oikeassa paikassa
var _kohde: Node3D
var _vanhempi: Node
var _koti := Transform3D()  # kohteen paikka vanhempansa lapsena
var _auki := false


func avaa(kohde: Node3D) -> void:
	var ikkuna := get_tree().root
	_kohde = kohde
	_vanhempi = kohde.get_parent()
	_koti = kohde.transform
	var ympa := kohde.get_world_3d().environment
	var t0 := Transform3D(kohde.global_basis.orthonormalized(), kohde.global_position)
	var t1 := Transform3D(t0.basis, PAIKKA)
	siirto = t1 * t0.affine_inverse()

	taulu = _ruutu()
	add_child(taulu)
	_tausta = _ruutu()
	_tausta.use_hdr_2d = true
	taulu.add_child(_tausta)  # lapsi piirtyy ennen vanhempaa: tausta on samalta ruudulta
	_tausta_kam = Camera3D.new()
	_tausta_kam.far = Settings.view_far()
	if ympa != null:
		var y: Environment = ympa.duplicate()  # sävytys, hehku ja säätö tehdään vain kerran taulussa
		y.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		y.tonemap_exposure = 1.0
		y.glow_enabled = false
		y.adjustment_enabled = false
		_tausta_kam.environment = y
	_tausta.add_child(_tausta_kam)
	_tausta_kam.current = true
	_paikan_kam = Camera3D.new()
	_paikan_kam.far = _tausta_kam.far
	add_child(_paikan_kam)

	lava = Node3D.new()
	lava.name = "Lava"
	taulu.add_child(lava)
	lava.global_transform = t1
	var kangas := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	kangas.mesh = q
	var sh := Shader.new()
	sh.code = TAUSTA_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("kuva", _tausta.get_texture())
	kangas.material_override = m
	kangas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kangas.custom_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	lava.add_child(kangas)

	_vanhempi.remove_child(kohde)
	lava.add_child(kohde)
	kohde.transform = Transform3D(t0.basis.inverse() * _vanhempi_kanta(), Vector3.ZERO)

	var kerros := CanvasLayer.new()
	kerros.layer = -20  # kaikkien valikoiden ja tekstien alla
	add_child(kerros)
	var kuva := TextureRect.new()
	kuva.texture = taulu.get_texture()
	kuva.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	kuva.set_anchors_preset(Control.PRESET_FULL_RECT)
	kuva.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kerros.add_child(kuva)
	ikkuna.disable_3d = true
	_auki = true
	process_priority = 1000  # pelin kameran jälkeen
	_seuraa()


## Kohteen kanta vanhempansa kautta maailmassa (mittakaava mukana).
func _vanhempi_kanta() -> Basis:
	return ((_vanhempi as Node3D).global_basis if _vanhempi is Node3D else Basis()) * _koti.basis


func _ruutu() -> SubViewport:
	var r := get_tree().root
	var v := SubViewport.new()
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.msaa_3d = r.msaa_3d
	v.screen_space_aa = r.screen_space_aa
	v.use_debanding = r.use_debanding
	v.scaling_3d_mode = r.scaling_3d_mode
	v.scaling_3d_scale = r.scaling_3d_scale
	v.positional_shadow_atlas_size = r.positional_shadow_atlas_size
	v.mesh_lod_threshold = r.mesh_lod_threshold
	v.size_2d_override_stretch = true
	return v


func _process(_delta: float) -> void:
	if _auki:
		_seuraa()


func _seuraa() -> void:
	var r := get_tree().root
	for v: SubViewport in [taulu, _tausta]:
		if v.size != r.size:
			v.size = r.size
		v.size_2d_override = Vector2i(r.get_visible_rect().size)
	if not _paikan_kam.current:
		_paikan_kam.current = true
	var kam := taulu.get_camera_3d()
	if kam == null:
		return
	kam.far = KAUKORAJA
	# Lähikuvassa syväterävyys sumentaa taustan joka tapauksessa: puolikas tarkkuus säästää näytönohjainta.
	var sv := kam.attributes as CameraAttributesPractical
	var sumea := sv != null and sv.dof_blur_far_enabled and sv.dof_blur_far_distance < 1.0
	var skaala := r.scaling_3d_scale * (0.5 if sumea else 1.0)
	if not is_equal_approx(_tausta.scaling_3d_scale, skaala):
		_tausta.scaling_3d_scale = skaala
	var x := siirto.affine_inverse() * kam.global_transform
	for k: Camera3D in [_tausta_kam, _paikan_kam]:
		k.global_transform = x
		k.fov = kam.fov
		k.near = kam.near


## Hiiri ja näppäimet peliin: SubViewport ei saa niitä itsestään.
func _unhandled_input(ev: InputEvent) -> void:
	if _auki:
		taulu.push_input(ev, true)


## Kohde takaisin paikalleen ja pääikkunan 3D päälle. Peli ja muu lavan sisältö poistuvat näyttämön mukana.
func sulje() -> void:
	if not _auki:
		return
	_auki = false
	get_tree().root.disable_3d = false
	if is_instance_valid(_kohde) and is_instance_valid(_vanhempi):
		lava.remove_child(_kohde)
		_vanhempi.add_child(_kohde)
		_kohde.transform = _koti
	queue_free()


func _exit_tree() -> void:
	if _auki:
		get_tree().root.disable_3d = false
