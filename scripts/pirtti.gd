extends RefCounted
## Kaisuan pirtti talkooruoan kohtaukseen (cutscene.gd talkooruoka, V-636): lautalattia, paneeliseinä ja tapetti, ikkunat pihalle,
## kaakeliuuni, pitkä pöytä vahakankaineen ja tuolit. Lähdettä Kaisuan omasta pirtistä ei ole: tavallinen pohjoispohjalainen tupakeittiö.
## Kehys: pöytä origossa pitkä sivu x:n suuntaan, takaseinä -Z, kamera +Z-puolella huoneen sisällä.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")

const HALF := Vector2(3.4, 3.7)
const H := 2.55
const POYTA := Vector2(2.1, 0.9)


## Palauttaa {"root", "pinta_y" (pöydän pinta), "vasen", "oikea" (päätytuolien istuinpisteet)}.
static func rakenna(parent: Node3D, pos: Vector3, kello: float) -> Dictionary:
	var g := Node3D.new()
	g.name = "Pirtti"
	parent.add_child(g)
	g.position = pos
	# Pöytä on huoneen takaosassa: huoneen keskikohta siirtyy kameraan päin.
	var huone := Node3D.new()
	huone.position = Vector3(0, 0, 1.45)
	g.add_child(huone)
	var ik := [[1.35, 2.55, 0.85, 2.05], [3.95, 5.15, 0.85, 2.05]]
	S.huone(huone, HALF, H, K.lattia(1, Color(0.58, 0.4, 0.22), Color(0.72, 0.53, 0.32), 0.24),
		K.tapetti(Color(0.9, 0.86, 0.74), Color(0.72, 0.6, 0.42), Color(0.5, 0.56, 0.4), 1, 0.24, 0.1, 0.9, Color(0.62, 0.68, 0.58)),
		{"taka": ik}, Color(0.42, 0.3, 0.18), H)
	S.laatikko(huone, Vector3(HALF.x * 2.0 + 0.3, 0.1, HALF.y * 2.0 + 0.3), Vector3(0, H + 0.05, 0), K.emali(Color(0.9, 0.88, 0.82)))
	var ikkunat := []
	for u: Array in ik:
		var w: Array = S.seinalla(HALF, "taka", (u[0] + u[1]) / 2.0, u[2])
		ikkunat.append(S.aseta(huone, S.ikkuna(1.2, 1.2, 2, 1), w[0], w[1]))
		S.aseta(huone, S.verhot(1.2, 1.2, K.kangas(Color(0.94, 0.92, 0.86), 1, Color(0.75, 0.25, 0.2), Color(0.9, 0.86, 0.78), 0.05)), w[0], w[1])
	S.paivita_taivas(ikkunat, kello)
	var kw: Array = S.seinalla(HALF, "taka", 3.25, 1.85)
	S.aseta(huone, S.kello(0.15, kello), kw[0], kw[1])
	S.aseta(huone, S.kaakeliuuni(1, 2.3, Color(0.93, 0.92, 0.88)), Vector3(HALF.x - 0.6, 0, -HALF.y + 0.6), Vector3(0, 0, 1))
	var pv := Color(0.55, 0.38, 0.22)
	S.aseta(huone, S.laatikosto(0.95, 0.9, 0.45, 2, 3, Color(0.6, 0.44, 0.27), true, false), Vector3(-HALF.x + 0.55, 0, -HALF.y), Vector3(0, 0, 1))
	var matto := K.rasymatto(Vector2(3.4, 0.8))
	matto.position = Vector3(0, 0.002, 1.35)
	g.add_child(matto)
	var poyta := K.poyta(POYTA, 1, pv, false)
	g.add_child(poyta)
	var x := POYTA.x / 2.0 + 0.2
	S.aseta(g, K.tuoli(pv, false), Vector3(-x, 0, 0), Vector3(1, 0, 0))
	S.aseta(g, K.tuoli(pv, false), Vector3(x, 0, 0), Vector3(-1, 0, 0))
	for tx: float in [-0.5, 0.45]:  # tyhjät tuolit kameran puolella pöydän alle työnnettyinä jäisivät eteen: seinän vieressä
		S.aseta(g, K.tuoli(pv, false), Vector3(tx - 0.05, 0, -HALF.y + 1.45 + 0.3), Vector3(0, 0, 1))
	# Riippuva lamppu pöydän yllä: valo on alempana kuin varjostin, ettei katto varjosta pöytää.
	B.tube(g, Vector3(0, 1.98, 0), Vector3(0, H, 0), 0.006, Color(0.1, 0.1, 0.1))
	B.mesh(g, B.cyl(0.05, 0.2, 0.16, 24), Vector3(0, 1.93, 0), Color(0.85, 0.45, 0.16))
	B.mesh(g, B.sphere(0.05, 12), Vector3(0, 1.84, 0), Color.WHITE).material_override = K.hehku(Color(1.0, 0.86, 0.6), 2.0)
	S.valo(g, Vector3(0, 1.78, 0.05), Color(1.0, 0.84, 0.6), 1.6, 5.5, true)
	S.valo(g, Vector3(0.6, 2.2, 2.4), Color(1.0, 0.9, 0.74), 0.8, 6.0)
	return {"root": g, "pinta_y": poyta.get_meta("pinta_y"), "vasen": Vector3(-x, K.TU_ISTUIN, 0.0), "oikea": Vector3(x, K.TU_ISTUIN, 0.0)}
