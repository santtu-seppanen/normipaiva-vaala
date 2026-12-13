extends "res://scripts/rikos/osa.gd"
## Luku 7 Kajaani (#170), rehellinen tie: paperitehtaan sijaisuus. Kaksi suositusta kolmesta (Santtu luottamus >= 70,
## Kaisuan isäntä luvun 2 jälkeen, työkkärin kortti + kertausharjoitus läpi), Pitkän Tanelin Tero puhuu työnjohtajalle,
## portti Tehdaskadun päässä ja päivävuoro. Liput: suositus_santtu, suositus_isanta, tehdas_suositukset, tehdas_tero,
## tehdas_palkattu, tehdas_vuoro. Vaihe quests.gd luku_kajaani k7_tehdas, edistyminen "tehdas_suositukset".
## (Runko: toteutus tulossa.)


func _init() -> void:
	talkers = ["tero", "tyonjohtaja"]
