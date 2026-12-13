extends "res://scripts/rikos/osa.gd"
## Luku 7 Kajaani (#170), harmaa tie: Korpi-Kallen serkku (Video-Kainuun Kimmo) pitää kojua Kauppatorilla. Kallen vinkki,
## kojupäivät ("löytynyttä" tavaraa, ei kysymyksiä), oma pöytä ja osat pilluralli-pojille. Liput: serkku_vinkki,
## serkku_tavattu, koju_paikka, pilluralli_osat. Vaihe quests.gd luku_kajaani k7_koju, edistyminen "koju_paivat".
## Puhujat ovat muiden osien (kalle, videokimmo, pilluralli): tämä osa lisää vain tervehdyksiä ja valintoja.
## (Runko: toteutus tulossa.)


func _init() -> void:
	talkers = []
