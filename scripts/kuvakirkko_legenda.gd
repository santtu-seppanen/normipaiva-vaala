extends RefCounted
## Paltaniemen kuvakirkko (#250 P9): kuusi yksityiskohtaa kirkon maalauksissa (kuvakirkko_game.gd KOHTEET). Löydöt säilyvät käyntien välillä;
## kun kaikki on löydetty, tulee palkinto kerran (maine). Faktat "sanotaan"-muodossa, tarkistettava.

const MAINE := 2.0
const TOTAL := 6  # kuvakirkko_game.gd KOHTEET
const VANHAT := ["tahti", "kissa", "lintu", "avain", "etana"]  # vanhojen tallennusten piilokuvat, joita kirkossa ei enää ole

var found: Array = []  # löydetyt yksityiskohdat (id:t)
var valmis := false  # kaikki löydetty, palkinto annettu
var suntio := false  # puhuttu suntion kanssa


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("kuvakirkko", "found", found)
	for k in ["valmis", "suntio"]:
		cfg.set_value("kuvakirkko", k, get(k))


func load_from(cfg: ConfigFile) -> void:
	found = Array(cfg.get_value("kuvakirkko", "found", []))
	for k in ["valmis", "suntio"]:
		set(k, cfg.get_value("kuvakirkko", k, false))
	if not valmis and found.any(func(id: String) -> bool: return id in VANHAT):  # vanhan pelin löydöt eivät vastaa nykyisiä
		found = []
