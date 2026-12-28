extends Node3D
## Pihapingiksen kenttä mökin pihalla: keskirajan köysi puutappien välissä ja päätyrajojen oranssit tapit samalla mitoituksella kuin
## ottelun näyttämöllä (pingis_game.gd X_ULOS ja köyden pituus). Köysi ja tapit seuraavat näkyvää maata (mokki.gd pinta_h).
## Origo köyden keskellä, kenttä x:n suunnassa. Mailojen kanto on sivurajan ulkopuolella (mokki.gd PINGIS_LOCAL).

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")

const PUOLIPITUUS := 6.2  # köydestä päätyrajaan = pingis_game.gd X_ULOS
const PUOLILEVEYS := 1.5  # köyden puolikas


## Pihan rakennuksen lopussa (mokki.gd _rakennus_loppuun).
func maahan(mokki: Node3D) -> void:
	position.y = mokki.pinta_h(position.x, position.z)
	var maa := func(x: float, z: float) -> float: return mokki.pinta_h(position.x + x, position.z + z) - position.y
	var m := Muoto.new()
	var koysi := B.shader_mat("res://shaders/leikkuri.gdshader", {"vari": Color(0.86, 0.84, 0.76), "karheus": 0.9, "lika": 0.35})
	var puu := B.shader_mat("res://shaders/lauta.gdshader", {"vari": Color(0.50, 0.38, 0.24), "akseli": Vector3.UP, "karheus": 0.85, "siemen": 4.0})
	var oranssi := B.shader_mat("res://shaders/leikkuri.gdshader", {"vari": Color(0.86, 0.36, 0.05), "karheus": 0.55, "lika": 0.4})
	var pts := []
	for k in 13:
		var z := lerpf(-PUOLILEVEYS, PUOLILEVEYS, k / 12.0)
		pts.append(Vector3(0.012 * sin(k * 1.9), maa.call(0.0, z) + 0.008, z))
	m.putki(pts, 0.009, koysi, 8, 3)
	for s: float in [-1.0, 1.0]:
		# Köyden pää on solmittu lyhyeen tappiin.
		var y: float = maa.call(0.0, s * PUOLILEVEYS)
		var t := Vector3(0, y, s * (PUOLILEVEYS + 0.012))
		m.sorvi(t - Vector3(0, 0.10, 0), Vector3(0.03, 1, s * 0.12), [Vector2(0, 0), Vector2(0.017, 0), Vector2(0.018, 0.225), Vector2(0.014, 0.235), Vector2(0, 0.236)], puu, 10)
		for k in 3:
			var o := []
			for i in 13:
				var a := TAU * i / 12.0
				o.append(t + Vector3(cos(a) * 0.024, 0.020 + 0.013 * k + 0.004 * sin(a), sin(a) * 0.024 + s * 0.004))
			m.putki(o, 0.0075, koysi, 6, 1)
		for e: float in [-1.0, 1.0]:
			var p := Vector3(e * PUOLIPITUUS, 0, s * PUOLILEVEYS)
			p.y = maa.call(p.x, p.z)
			m.sorvi(p - Vector3(0, 0.08, 0), Vector3(e * 0.03, 1, 0), [Vector2(0, 0), Vector2(0.021, 0), Vector2(0.022, 0.30), Vector2(0.018, 0.312), Vector2(0, 0.314)], oranssi, 12)
	m.solmu(self, "Rajat")
