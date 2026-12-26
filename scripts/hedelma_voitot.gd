extends RefCounted
## Hedelmäpelin säännöt ilman grafiikkaa: rullanauhat, voittotaulu ja linjojen tarkistus (hedelmapeli_game.gd, potti_kone.gd ja
## paneelin painatus tools/potti_taide.gd).

const M := preload("res://scripts/potti_mitat.gd")

## Linjan voitto (mk) yhden pelimarkan panoksella. Palautus on laskettu nauhoista: ilman lukitusta n. 53 %, lukituksilla n. 85 % (yksi linja) tai
## 61 % (viisi linjaa); hedelma_kuvat --osa=tilasto.
const TAULU := {"seiska": 150, "bar": 75, "kello": 40, "meloni": 25, "rypale": 20, "luumu": 15, "appelsiini": 12, "kirsikka": 10, "sitruuna": 10,
	"kirsikka2": 3, "kirsikka1": 1}
const TUPLA_MAX := 100
const PITUUS := 25  # symbolia rullalla
## Symbolien määrä rullalla M.SYMBOLIT-järjestyksessä.
const PAINOT := [5, 4, 4, 3, 3, 2, 2, 1, 1]
## Rullien nauhat: samat symbolit, eri järjestys. Sama symboli ei ole kahdesti kolmen peräkkäisen joukossa, joten ikkunassa ei näy tuplia.
const NAUHAT := [
	[2, 5, 4, 0, 1, 2, 0, 3, 2, 6, 1, 0, 3, 8, 6, 5, 4, 1, 7, 3, 4, 0, 2, 1, 0],
	[1, 6, 0, 5, 4, 1, 2, 0, 1, 2, 4, 3, 2, 7, 0, 3, 4, 6, 8, 1, 3, 0, 2, 5, 0],
	[2, 3, 1, 6, 2, 0, 1, 8, 0, 5, 3, 0, 7, 5, 0, 3, 4, 6, 0, 2, 4, 1, 2, 4, 1],
]


## Linjan voitto: [mk, taulun rivi]; ei voittoa = [0, ""].
static func linja(a: int, b: int, c: int) -> Array:
	if a == b and b == c:
		return [TAULU[M.SYMBOLIT[a]], M.SYMBOLIT[a]]
	if a == 0:
		return [TAULU.kirsikka2, "kirsikka2"] if b == 0 else [TAULU.kirsikka1, "kirsikka1"]
	return [0, ""]
