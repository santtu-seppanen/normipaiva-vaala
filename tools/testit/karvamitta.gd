extends SceneTree
## Karvoituksen maamerkit (mpfb_rig.gd hair_landmarks) kaikille tyypeille: sukuelinten tyvi, napa ja nännit (m, lattia 0)
## sekä rungon verkon korkeusväli (alin piste on nilkassa, koska jalkaterät on poistettu rungosta).
## Ajo: godot --headless -s tools/testit/karvamitta.gd  (rivit MERKIT)
const Mpfb := preload("res://scripts/mpfb_rig.gd")


func _init() -> void:
	for kind in Mpfb.KINDS:
		var s: Node = Mpfb.instantiate(kind)
		var body: MeshInstance3D = null
		for mi in s.find_children("*", "MeshInstance3D", true, false):
			if String(mi.name).ends_with("Body"):
				body = mi
		var lo := INF
		var hi := -INF
		for v: Vector3 in body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			lo = minf(lo, v.y)
			hi = maxf(hi, v.y)
		var lm := Mpfb.hair_landmarks(kind, body)
		print("MERKIT %s: tyvi %.3f, haara %.3f (ero %.3f), napa %.3f, nännit %.3f (runko y %.3f..%.3f)" % [kind, lm.root,
			lm.crotch, lm.root - lm.crotch, lm.navel, lm.nipple, lo, hi])
		s.free()
	quit()
