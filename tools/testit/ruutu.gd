extends RefCounted
## Testikuva ruudusta tiedostoon. Kun peli on ajettu valinnalla --nopea (main.gd: piirto ja 3D pois), piirto on päällä vain
## kuvan ajan, joten pitkä kohtaus kestää minuutteja eikä puolta tuntia. Ilman --nopea-valintaa sama kuin ennen.
## Kun toinen ikkuna peittää testi-ikkunan (tai näyttö on lukossa), Godot ei piirrä eikä frame_post_draw tule: kuva piirretään
## silloin pakolla, muuten testi odottaa, kunnes ikkuna on taas näkyvissä.
## Käyttö: await load("res://tools/testit/ruutu.gd").kuva(self, polku), tai otos(self) -> Image.


static func kuva(n: Node, polku: String) -> void:
	if DisplayServer.get_name() == "headless":
		return  # ei piirtoa: ei kuvaa
	(await otos(n)).save_png(polku)


## Odottaa, että ruutu on piirretty (await RenderingServer.frame_post_draw), tai piirtää sen itse, kun ikkuna on peitossa tai
## piirto on pois (--nopea): pelkkä frame_post_draw-odotus jäisi silloin jumiin.
static func piirra(n: Node) -> void:
	var piirretty := [false]
	RenderingServer.frame_post_draw.connect(func() -> void: piirretty[0] = true, CONNECT_ONE_SHOT)
	await n.get_tree().process_frame
	while not piirretty[0]:
		if DisplayServer.window_can_draw() and RenderingServer.render_loop_enabled:
			await n.get_tree().process_frame
		else:
			RenderingServer.force_draw(false)  # antaa myös frame_post_draw-merkin
			return


static func otos(n: Node) -> Image:
	var vp := n.get_viewport()
	var piirto := RenderingServer.render_loop_enabled
	RenderingServer.render_loop_enabled = true
	vp.disable_3d = false
	if not piirto:
		for i in 2:
			await n.get_tree().process_frame
	await piirra(n)
	var im := vp.get_texture().get_image()
	RenderingServer.render_loop_enabled = piirto
	vp.disable_3d = not piirto
	return im
