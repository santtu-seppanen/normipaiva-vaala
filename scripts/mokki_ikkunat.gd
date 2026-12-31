extends Node
## Mökin ikkunoista näkyy oikea sisätila (mokki_interior.gd, oma tasku MOKKI_INT_POS:ssa) portaaleina: jokaisella
## ikkunaseinällä (etu = keittiön ikkunat ja pesu = pesuhuoneen ovi ja ikkunat kuistin seinällä, taka = makuuhuoneen
## ikkuna, lovi = lasiovi) on oma SubViewport ja kamera,
## joka on sisätilassa samassa kohdassa suhteessa seinän viitepisteeseen kuin pelin kamera rungon viitepisteeseen
## (mokki.gd ja mokki_interior.gd PORTAL_REFS). Lasi näyttää kuvan ruutukoordinaateilla (SCREEN_UV), joten
## perspektiivi ja parallaksi ovat oikeat. Seinä, jonka ikkunasta katsotaan, on omalla näkyvyyskerroksellaan, jonka
## kamera jättää pois. Sisätila on 1,5-kertainen mökin runkoon nähden, joten viitepisteestä kauempana näkyvä huone
## ei ole tarkalleen rungon kohdalla (huonekalut oikean kokoisia).
## Kuva piirretään vain, kun pelaaja on ulkona, kamera on lähellä (DIST) ja seinän edessä, ja jokin lasi on ruudulla;
## muuten lasi on tumma kuten ennen.

const DIST := 40.0
const RES := 0.5  # portaalin tarkkuus suhteessa ruutuun

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D portal : source_color, filter_linear, repeat_disable;
uniform float live = 0.0;
uniform vec3 dark : source_color = vec3(0.1, 0.14, 0.2);
void fragment() {
	vec3 inside = texture(portal, SCREEN_UV).rgb * 0.55;  // sisällä hämärämpää kuin ulkona
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	vec3 col = mix(dark, inside, live);
	ALBEDO = mix(col, vec3(0.78, 0.84, 0.9), 0.06 + 0.45 * fres);  // lasin heijastus, viistosti vahvempi
}
"""

var mokki: Node3D
var interior: Node3D
var _portals := {}  # seinä -> {vp, cam, mat, glass: Array[MeshInstance3D], layer}
var _built := false


func _process(_delta: float) -> void:
	if mokki == null or interior == null:
		return
	if not _built:
		if mokki.window_glass.is_empty() or mokki.cottage_body == null:
			return
		_build()
	var cam := get_viewport().get_camera_3d()
	var outside: bool = not interior.active and cam != null and is_instance_valid(mokki) and mokki.is_visible_in_tree()
	for f in _portals:
		var p: Dictionary = _portals[f]
		var want := outside and _wanted(p, cam)
		var vp: SubViewport = p.vp
		if want:
			var size := Vector2i((Vector2(get_viewport().get_visible_rect().size) * RES).max(Vector2(8, 8)))
			if vp.size != size:
				vp.size = size
			var pc: Camera3D = p.cam
			pc.fov = cam.fov
			pc.near = cam.near
			pc.far = 60.0
			pc.keep_aspect = cam.keep_aspect
			pc.global_transform = _to_interior(f) * cam.global_transform
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		else:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if bool(p.live) != want:
			p.live = want
			(p.mat as ShaderMaterial).set_shader_parameter("live", 1.0 if want else 0.0)


## Rungon kehyksestä sisätilan kehykseen siten, että seinän viitepisteet osuvat päällekkäin (akselit samat).
func _to_interior(f: String) -> Transform3D:
	var body: Node3D = mokki.cottage_body
	var d: Vector3 = interior.PORTAL_REFS[f] - mokki.PORTAL_REFS[f]
	return interior.global_transform * Transform3D(Basis(), d) * body.global_transform.affine_inverse()


func _wanted(p: Dictionary, cam: Camera3D) -> bool:
	var eye := cam.global_position
	for g in p.glass:
		var m := g as MeshInstance3D
		var c := m.global_position
		if eye.distance_to(c) > DIST:
			continue
		if (eye - c).dot(mokki.cottage_body.global_transform.basis * (p.normal as Vector3)) < 0.0:
			continue  # seinän takana
		# Osittain ruudulla oleva lasi: keskipiste tai jokin kulma näkymässä.
		var bb := m.get_aabb()
		if cam.is_position_in_frustum(c):
			return true
		for k in 8:
			if cam.is_position_in_frustum(m.global_transform * bb.get_endpoint(k)):
				return true
	return false


func _build() -> void:
	_built = true
	var shader := Shader.new()
	shader.code = SHADER
	for e in mokki.window_glass:
		var m: MeshInstance3D = e[0]
		var f: String = e[1]
		if not _portals.has(f):
			var vp := SubViewport.new()
			vp.name = "Ikkuna_" + f
			vp.size = Vector2i(320, 180)
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			vp.msaa_3d = Viewport.MSAA_DISABLED
			add_child(vp)
			var pc := Camera3D.new()
			pc.cull_mask = 0xFFFFF & ~(int(interior.PORTAL_LAYERS[f]) | int(interior.ALUSTA_KERROS))
			vp.add_child(pc)
			pc.current = true
			var mat := ShaderMaterial.new()
			mat.shader = shader
			mat.set_shader_parameter("portal", vp.get_texture())
			# Seinän ulkonormaali rungon kehyksessä: etu -Z, taka +Z, lovi (lasiovi loven sisäseinässä) -Z.
			var n_local := Vector3(0, 0, 1) if f == "taka" else Vector3(0, 0, -1)
			_portals[f] = {"vp": vp, "cam": pc, "mat": mat, "glass": [], "live": false, "normal": n_local}
		_portals[f].glass.append(m)
		m.material_override = _portals[f].mat
