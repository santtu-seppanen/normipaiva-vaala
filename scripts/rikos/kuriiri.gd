extends "res://scripts/rikos/osa.gd"
## Luku 7 Kajaani (#170), huumetie: mopopoikien pomo antaa kuriirikeikan Vaalan apteekin takaovelta Kajaanin
## linja-autoaseman säilytyslokeroon (kohta "linja_lokero"). Toisella keikalla poliisin moporatsia, kolmannella valeostaja
## lokeroilla; kolmannen jälkeen tarjous kämpästä. Liput: kuriiri_kuultu, kuriiri_1, kuriiri_kamppa. Vaihe quests.gd
## luku_kajaani k7_kuriiri, edistyminen "kuriiri". (Runko: toteutus tulossa.)


func _init() -> void:
	talkers = ["pomo", "lokeromies"]
