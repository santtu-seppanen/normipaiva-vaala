extends RefCounted
## Vilkutus: käsi nousee pään viereen, kyynärvarsi heiluu kyynärpään varassa ja ranne tulee hieman jäljessä. Kämmen katsoo
## eteenpäin ja sormet ovat suorina. Heilautukset tulevat ryppäinä, joiden välissä käsi pysähtyy hetkeksi ylhäällä.
## Kutsu joka ruutu: Vilkutus.aseta(hahmo, "_r", aika, paino). Paino 0..1 nostaa ja laskee käden; pois() irrottaa.

const Pose := preload("res://scripts/pose.gd")

const TAAJUUS := 1.75  # heilautusta sekunnissa
const RYPAS := 3.4  # s: heilautusten ja tauon jakso
const LAAJUUS := 0.40  # rad: kyynärvarren heilahdus sivulle


static func aseta(ch: Node3D, lr: String, t: float, paino: float) -> void:
	var ketju := "arm" + lr
	if paino <= 0.0:
		pois(ch, lr)
		return
	var sh: Vector3 = ch.bone_position("upperarm" + lr)
	var l1 := sh.distance_to(ch.bone_position("lowerarm" + lr))
	var l2: float = ch.bone_position("lowerarm" + lr).distance_to(ch.bone_position("hand" + lr))
	var sivu := Vector3(signf(sh.x), 0, 0)
	var jakso := fposmod(t, RYPAS)
	var voima := lerpf(0.12, 1.0, smoothstep(0.0, 0.25, jakso) * (1.0 - smoothstep(RYPAS - 1.0, RYPAS - 0.6, jakso)))
	var vaihe := t * TAU * TAAJUUS
	var kulma := 0.10 + LAAJUUS * voima * sin(vaihe)
	var ranne := kulma + 0.22 * voima * sin(vaihe - 1.1)
	# Kyynärpää melkein olkapään korkeudella sivulla ja edessä: olkavarsi pysyy olkanivelen rajoissa.
	var kyynarpaa := sh + (sivu * 0.68 + Vector3(0, -0.28, -0.62)).normalized() * l1
	var kasi := kyynarpaa + (sivu * sin(kulma) + Vector3(0, cos(kulma), -0.16)).normalized() * l2
	ch.set_ik(ketju, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, kasi, kyynarpaa)
	ch.set_ik_orient(ketju, Pose.palm_basis(ch, lr, sivu * sin(ranne) + Vector3(0, cos(ranne), -0.05), Vector3(0, -0.08, -1.0)), 1.0)
	ch.set_ik_weight(ketju, smoothstep(0.0, 1.0, paino))
	ch.set_open_hand(lr, paino, true)
	ch.set_override("spine_02", Vector3.BACK, 0.025 * paino * voima * sin(vaihe - 0.4))


static func pois(ch: Node3D, lr: String) -> void:
	ch.clear_ik_chain("arm" + lr)
	ch.set_open_hand(lr, 0.0)
	ch.set_override("spine_02", Vector3.BACK, 0.0)
