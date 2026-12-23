extends RefCounted
## Testikuva ruudusta tiedostoon. Kun peli on ajettu valinnalla --nopea (main.gd: piirto ja 3D pois), piirto on päällä vain
## kuvan ajan, joten pitkä kohtaus kestää minuutteja eikä puolta tuntia. Ilman --nopea-valintaa sama kuin ennen.
## Käyttö: await load("res://tools/testit/ruutu.gd").kuva(self, polku), tai otos(self) -> Image.


static func kuva(n: Node, polku: String) -> void:
	(await otos(n)).save_png(polku)


static func otos(n: Node) -> Image:
	var vp := n.get_viewport()
	var piirto := RenderingServer.render_loop_enabled
	RenderingServer.render_loop_enabled = true
	vp.disable_3d = false
	if not piirto:
		for i in 2:
			await n.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	RenderingServer.render_loop_enabled = piirto
	vp.disable_3d = not piirto
	return im
