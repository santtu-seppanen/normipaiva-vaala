extends RefCounted
## Minipelin lopetus testeissä kuten pelaaja (lopetus.gd): lopetusnäppäin pohjaan, kunnes pitoaika on täynnä, ja irti.
## Käyttö: await load("res://tools/testit/pida.gd").f(get_tree())

static func f(tree: SceneTree, aika := Lopetus.PITO + 0.15) -> void:
	await tree.process_frame  # painallus ruudun alkuun
	Input.action_press("mount")
	var t := 0.0
	var n := 0
	while t < aika or n < 8:  # hitaassa piirrossa pito etenee enintään 0,1 s ruudussa
		await tree.process_frame
		t += tree.root.get_process_delta_time() / maxf(Engine.time_scale, 0.01)
		n += 1
	Input.action_release("mount")
	await tree.process_frame
