extends "res://scripts/rikos/osa.gd"
## Kuumuus (#169 "Kolme tietä", docs/tarinarunko.md): poliisin kiinnostus 0–100 (tarina_tila "kuumuus"). Huumemyynti
## Vaalassa nostaa (+4), pidätys nostaa (+15: Roivainen tuntee naaman), ja hiljainen päivä ilman myyntiä viilentää (−3
## aamulla). Muualta: avainten varastus naulasta (+10, main.gd) ja Pertzan "löytynyt" akku (+5, amikset.gd).
## Rajat: yli 70 aseman yläkerran kämppä ratsataan (rikos/kamppa.gd), 90 muuttoaamuna Pidätetty-loppu (luku 8).
## Riskit-sivulla mittari ja tilanne sanoin (lukua ei näytetä).

const MYYNTI := 4.0
const PIDATYS := 15.0
const HILJAINEN := 3.0

var kuuma_day := -1  # viimeisin päivä, jona kuumuus nousi myynnistä tai pidätyksestä


func _t():
	return game.quests.tarina


## Tapahtumat: "myynti" (+4), "pidatys" (+15) ja yleinen "kuumuus" {d, syy} (luku 7, #170: koju, osat pilluralli-pojille,
## kuriirikeikat ja ratsiat; tehtaan vuoro d < 0). Nousu (d > 0) estää seuraavan aamun hiljaisen päivän laskun.
func on_event(ev: String, data: Dictionary) -> void:
	match ev:
		"myynti":
			_t().muuta("kuumuus", MYYNTI, "möin lääkkeitä")
			kuuma_day = game.day
		"pidatys":
			_t().muuta("kuumuus", PIDATYS, "jouduin putkaan")
			kuuma_day = game.day
		"kuumuus":
			var d := float(data.get("d", 0.0))
			_t().muuta("kuumuus", d, String(data.get("syy", "")))
			if d > 0.0:
				kuuma_day = game.day


## Uusi päivä (_new_day, päivä on jo vaihtunut): eilen ei myyty eikä jääty kiinni = hiljainen päivä, kuumuus laskee.
func aamu(_at_m: bool) -> String:
	if game.day - 1 > kuuma_day and float(_t().arvo("kuumuus")) > 0.0:
		_t().muuta("kuumuus", -HILJAINEN, "hiljanen päivä")
	return ""


func sanoin(k: float) -> String:
	if k < 30.0:
		return "Poliisi ei vielä tunne sua."
	if k < 50.0:
		return "Roivainen on alkanut katsoa perään."
	if k <= 70.0:
		return "Roivainen tietää nimesi ja mopon rekisterinumeron."
	if k < 90.0:
		return "Kuuma. Roivainen odottaa vain virhettä, ja aseman yläkerta ratsataan."
	return "Tulikuuma. Roivainen odottaa vain, että lähdet."


func riskit() -> Dictionary:
	var k: float = float(_t().arvo("kuumuus"))
	if k <= 0.0:
		return {}
	return {"otsikko": "Kuumuus", "mittari": k / 100.0, "rivit": [sanoin(k),
		"Myynti ja pidätykset nostavat, hiljaiset päivät viilentävät."]}


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_kuumuus", "kuuma_day", kuuma_day)


func load_from(cfg: ConfigFile) -> void:
	kuuma_day = int(cfg.get_value("rikos_kuumuus", "kuuma_day", -1))
