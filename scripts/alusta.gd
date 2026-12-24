extends RefCounted
## Askelten ääni alustan mukaan (on_foot.gd ja player_walker.gd) ja alustan päättely mökillä ja Vaalassa.
## Alustat ovat samat nimet kuin on_foot.gd surface ja kajaani.gd surface_at, lisänä rakenteet ja sisälattiat.

const Vaala := preload("res://scripts/vaala.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Terrain := preload("res://scripts/terrain.gd")

## alusta -> [[ääni, dB kävellessä], ...] (kaikki soivat yhtä aikaa). Asfaltille ei ole uutta äänitettä: vanha step_hard.
const AANET := {
	"asphalt": [["step_hard", -8.0]],
	"gravel": [["askel_sora", -10.0]],
	"grass": [["askel_nurmi", -9.0]],
	"meadow": [["askel_nurmi", -8.0]],
	"field": [["askel_nurmi", -9.0]],
	"sand": [["askel_nurmi", -14.0]],
	"forest": [["askel_metsa", -9.0]],
	"bog": [["askel_metsa", -11.0], ["askel_vesi", -14.0]],
	"water": [["askel_vesi", -8.0]],
	"dock": [["askel_laituri", -8.0]],
	"wood": [["askel_puu", -9.0]],
	"tile": [["askel_laatta", -10.0]],
	"linoleum": [["step_hard", -14.0]],
	"carpet": [["step_grass", -15.0]],
}
const JUOKSU_DB := 4.0
const OKSA_P := 0.03  # metsässä joka kolmaskymmenes askel katkaisee oksan


static func askel(alusta: String, juoksu := false, db := 0.0) -> void:
	for a: Array in AANET.get(alusta, AANET.asphalt):
		Sfx.play(a[0], float(a[1]) + db + (JUOKSU_DB if juoksu else 0.0), randf_range(0.95, 1.05))
	if alusta == "forest" and randf() < OKSA_P:
		Sfx.play("oksa", -12.0 + db, randf_range(0.9, 1.15))


## Alusta mökin tai Vaalan kartalla (main.gd kävelijä). kartta = mopo_trip.world, rakenteella = seisooko kävelijä muun kuin
## maaston päällä (rakenteella()).
static func ulkona(gp: Vector3, kartta: Node3D, mokki: Node3D, rakenteella: bool) -> String:
	if mokki != null and mokki.is_inside_tree():
		var l := mokki.to_local(gp)
		if Mokki.in_area(l.x, l.z, -20.0):
			if mokki._on_dock(Vector2(l.x, l.z)):
				return "dock"
			if rakenteella:  # kuisti, saunan terassi, portaat: puuta; veden yllä naapurien laiturit
				return "dock" if Mokki.in_water(l.x, l.z) else "wood"
	if kartta == null or not kartta.is_inside_tree():  # kartta rakentuu vielä taustalla (latausruutu, V-639)
		return "grass"
	var p := kartta.to_local(gp)
	match kartta.drive_code(p):
		Vaala.FOREST:
			return "forest"
		Vaala.FIELD, Vaala.YARD:
			return "grass"
		Vaala.BOG:
			return "bog"
		Vaala.WATER:
			return "asphalt" if rakenteella else "water"  # silta tai betonilaituri
		Vaala.SHOULDER, Vaala.RAIL:
			return "gravel"
		Vaala.ROAD:
			var ni: Array = kartta.nearest(p)
			if ni[0] >= 0 and float(ni[1]) < float(kartta.road[ni[0]][4]) + 1.0 and int(kartta.road[ni[0]][5]) == 1:
				return "gravel"
	return "asphalt"


## Seisooko kävelijä muun kuin maaston päällä: viimeisen move_and_slide:n lattiatörmäys, joka ei ole maastokerroksella.
static func rakenteella(k: CharacterBody3D) -> bool:
	if not k.is_on_floor():
		return false
	for i in k.get_slide_collision_count():
		var c := k.get_slide_collision(i)
		if c.get_normal().y > 0.6:
			var o := c.get_collider() as CollisionObject3D
			return o != null and o.collision_layer & Terrain.COLLISION_LAYER == 0
	return false
