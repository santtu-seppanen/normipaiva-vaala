extends RefCounted
## Tanssin yhteiset liikkeet (kaarmetanssi.gd). Hahmon avaruus: eteen -Z, oikea käsi sr:n suuntaan.

const HIP_T := 3.2  # s lantion kahdeksikko


## Lantio kiertää kahdeksikkoa ja yläkroppa kiertyy vastaan. t = aika (s), k = voimakkuus 0..1, sr = oikea sivu.
static func lantio(ch: Node3D, t: float, k: float, sr: Vector3) -> void:
	var F := Vector3(0, 0, -1)
	var w := TAU / HIP_T
	var hx := sin(t * w)
	var hz := sin(t * w * 2.0)
	ch.set_override("pelvis", (F * 0.12 * hx + sr * 0.06 * hz).normalized() if k > 0.0 else F, (0.14 * absf(hx) + 0.03) * k)
	ch.set_override("spine_02", Vector3.UP, 0.18 * sin(t * w * 0.5) * k)
	ch.set_override("spine_01", F, -0.08 * hx * k)
