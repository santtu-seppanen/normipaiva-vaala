extends RefCounted
## Humala jalan (humala yli LIMIT, myös kun se ei ole päivän tila; main.gd _stat_effects): ohjaus vaeltaa hitaasti
## sivulta toiselle ja välillä nykäisee. Rajalla lievä (FULL_AT:ssa täysi), lievempi kuin mopon känniohjaus
## (mopo.gd _drunk_steer). Kovemman humalan horjahdukset, kaatuilu ja vaihtuvat puolet ovat on_foot.gd:ssä.

const LIMIT := 0.5
const FULL_AT := 0.9

var _t := 0.0
var _yank := 0.0
var _yank_t := 0.0


## Ohjauksen lisä (-1..1 -asteikolla) humalan ja liikkeen (0..1) mukaan.
func steer(drunk: float, moving: float, delta: float) -> float:
	if drunk <= LIMIT:
		_yank = 0.0
		return 0.0
	var d := lerpf(0.2, 1.0, clampf((drunk - LIMIT) / (FULL_AT - LIMIT), 0.0, 1.0))
	_t += delta
	_yank_t -= delta
	if _yank_t <= 0.0:
		_yank_t = randf_range(2.5, 6.0)
		_yank = randf_range(0.5, 0.9) * (1.0 if randf() < 0.5 else -1.0) * d
	_yank = move_toward(_yank, 0.0, 1.8 * delta)
	var drift := (sin(_t * 0.7) * 0.6 + sin(_t * 1.9 + 1.3) * 0.4) * 0.45 * d
	return (drift + _yank) * moving
