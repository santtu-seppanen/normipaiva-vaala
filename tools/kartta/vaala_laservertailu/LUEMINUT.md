# Vaalan kartan laservertailu (aikakausi 90-luku)

Vertaa pelin Vaalan 1:1-kartan taloja (`assets/vaala/yksi/tie.json`) MML:n laserkeilaukseen 2022
(Terratec Vaala, Harvennettu, lehdet R4334E1, R4334E3, R4333F2, R4333F4; CC BY 4.0) ja 1996 peruskarttaan
(lehti 342310, Paituli/Funet, CC BY 4.0). Välimuistikansio `<v>`: `<v>/laser/*.laz`, `<v>/kartta96/k1996.tif`.

    python3 rasteri.py <v>     # 1 m rasterit: maa, yksikaikuinen pinta, kaikumäärät, kattomaski
    python3 kartta96.py <v>    # 1996 kartan rakennukset (tumma täyttö ja julkisten punainen viivoitus) ruudukkoon
    python3 tarkistus.py <v>   # talokohtainen vertailu -> <v>/lv/tulos.json

    python3 rekisteri.py <rekisteri.json> [--kartta neittava]   # valmistumisvuodet rakennusrekisteristä

Huom:
- **Puuttuminen 1996 kartalta ei todista talon ikää:** kartasta puuttuu mm. vuoden 1970 kerrostalo. Ikä katsotaan aina
  rekisteristä (`rekisteri.py`, `../LUEMINUT.md` "Rakennusrekisteri") ja ortokuvasta 2010.
- Laseraineistossa ei ole rakennusluokkaa (katot luokassa 5): katot erotetaan yksikaikuisista pulsseista.
- 1996 kartta on georeferoinnissaan noin (+5, −8) m sivussa (ristikorrelaatio laserin kattoihin): `tarkistus.py`
  siirtää sitä. Ontot rakennussymbolit (talousrakennukset, ränsistyneet) jäävät tunnistamatta: tarkista kuvasta.
- Peli näyttää talot, jotka ovat enintään 150 m ydinreitistä (`vaala.gd _cull_buildings`).
