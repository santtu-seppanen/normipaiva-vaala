# Tarinan ohjaus: tietääkö pelaaja, mitä seuraavaksi?

Analyysi 2.1.2027 koodista ja testiajoista, ei pelaajatesteistä. Tarina itse: [tarinarunko.md](tarinarunko.md). Taulukko ja
heikkoudet kuvaavat tilannetta ennen muutoksia. Ne on sen jälkeen korjattu: Tavoitteen merkki, Tavoite kellon mukaan, Luku 4
kahdessa osassa, Santtu muistuttaa ja Tilanne päiväkirjan etusivulla.

## Tarinan rakenne

| Luku | Pakollisia vaiheita | Auki yhtä aikaa | Kohteen merkki kartalla |
|---|---|---|---|
| 1 Arki | 9 | 1–4 | "!" ensimmäisenä iltana, "H" hommille |
| 2 Kaisua | 6 | 1–2 | ei |
| 3 Tynnyrisauna | 7 | 1–3 | ei (tervahauta omana merkkinään) |
| 4 Vaala | 7 | **6** Siitarin jälkeen | ei |
| 5 Helena | 5 | 1–3 | ei |
| 6 Oma kämppä | 3 | 1 | ei |
| 7 Kajaani | 2 (neljä tietä) | 2 + 4 vapaaehtoista | ei (portti ja kämppä paperikartalla) |
| 8 Muutto | 3 | 1 | ei |

**Vahvaa:** selvä lähtökohta (potkut kotoa) ja teema, jokainen luku opettaa uuden asian, avaimet ovat näkyvä palkinto,
harmaat valinnat tehdään teoilla eikä valikosta, ja seitsemän loppua seuraa niistä.

**Heikkoa:**
1. **Näytös I on putki ja näytös II tulva.** 22 vaihetta 42:sta tulee ennen mopoa lähes yksi kerrallaan. Siitarin jälkeen
   aukeaa kuusi kerralla (sama havainto: [balanssi-kaisua.md](balanssi-kaisua.md)).
2. **Kellonaika jää huomaamatta.** Tavoite on luettelon ensimmäinen avoin vaihe. Aamulla se käskee lavalle, joka aukeaa klo 20,
   vaikka työkkäri olisi auki.
3. **Päämäärä katoaa välillä.** Ruutu kertoo askeleen ("Karhota heinä"), ei syytä (mopon avaimet, oma kämppä).
4. **Loppuun vaikuttavat mittarit näkyvät heikosti.** Paras loppu vaatii puhtaan tien, Helenan ja Santun, mutta tietä ei näytetä
   missään ja Helena näkyy vain puheissa. Huono loppu voi tuntua mielivaltaiselta.

## Onko aina selvää, mihin seuraavaksi?

**Mitä: kyllä.** Jokaisella pakollisella vaiheella on tavoite ja vinkki (testit `tarina_ruutu`, `vinkki`).
**Missä ja milloin: ei ollut, nyt on.** Ensimmäinen ilta ja hommapäivät olivat selviä, mutta luvusta 2 alkaen kartta ei näyttänyt
kohdetta (merkki oli 7 vaiheella 42:sta), ja tavoite saattoi olla kiinni.

### Tavoitteen merkki

Oranssi "!" näyttää saman paikan kompassissa (suunta ja matka), tutkassa ja paperikartalla (`tavoite_paikka.gd`). Paikka on 40
vaiheella 42:sta; rahan keruulla ja lopun aamulla sitä ei ole.

- Merkki on aina **seuraava askel**: mökin pihalla ensin mopo, mopolla kunnan raja, Vaalassa ovi, ja Kajaaniin Vaalan asema.
- Kaisualla se kulkee työn mukana: traktori, työn kone, pelto, paali ja lato (`kaisua.gd tavoite_paikka`).
- Helenan kanssa: laituri, K-Market kylmien ajan, Uitto; Siitarista lavalle tai Paapeliin, kun Helena on kyydissä.
- Kun tiet ovat pelaajan valinta (Kajaanin toimeentulo), jokaisella tunnetulla tiellä on oma merkkinsä ja kompassi näyttää lähimmän.
- Merkin aikana kompassista jää pois mopomatkan vinoneliö ja mopon tilariviltä matka Siitariin, jos tavoite on muualla.
- Kajaanissa kompassi on nyt näkyvissä, kun tavoitteella on paikka (ennen vain oman kohteen kanssa).

### Tavoite kellon mukaan

Kun monta vaihetta on auki, tavoite ja vinkki kertovat sen, jonka voi tehdä nyt (`quests.gd AUKI`, `_valitse`): ensin lyhimmän
aikaa auki oleva, sitten ne, jotka voi tehdä milloin vain. Tavoite vaihtuu tuntia ennen aukeamista, jotta matkalle jää aika. Jos
paikka on vielä kiinni, perässä on kellonaika: "Käy Vaalan aseman laiturilla (klo 18)". Luvussa 4:

| Kello | Osa 1 | Kello | Osa 2 |
|---|---|---|---|
| 0.30–15.30 | työkkärin jono (auki 8–16) | 11–21.30 | turnajaiset (auki 12–22) |
| 15.30–20.30 | aseman laituri (auki 18–21) | muulloin | kiihdytys, sitten Talbot |
| 20.30–0.30 | lava (auki 20–01) | | |

### Luku 4 kahdessa osassa

Siitarin jälkeen aukesi ennen kuusi pakollista vaihetta ja elokuvapäivät kerralla. Nyt niitä on auki kolme (`quests.gd`, luvun
`osat` ja vaiheen `osa`):

1. **Kylä tutuksi:** lava, työkkäri ja asema. Kaikki kolme tarvitaan, koska niistä alkavat Helenan tarina ja tie Kajaaniin.
2. **Nimi poikien silmissä:** kiihdytys, Talbot ja turnajaiset, joista **riittää kaksi**. Jos yksi minipeli ei suju, tarina ei pysähdy
   siihen. Elokuvapäivät tulevat näkyviin samalla, mutta ne ovat yhä vapaaehtoiset.

- Päiväkirjassa luvun otsikon alla lukee, miksi ja montako: "Kylä on tuttu. Vielä pitäis saada nimeä poikien silmissä…(1 / 2)". Vinkki
  sanoo saman. Ruudulle ei tullut uutta tekstiä.
- Mitään ei lukita: kaikkea voi tehdä etuajassa, ja se lasketaan. Väliin jäänyttä vaihetta voi jatkaa myöhemmin.
- Ilman Talbotia muuttokuorma tulee taksilla, sänky haetaan mopolla osissa eikä auto ole lopussa. Haarat olivat jo valmiina
  (`main.gd _kamppa_muutto`, `kamppa.gd`, `muutto_kajaani.gd`).
- Vanhassa tallennuksessa jo kuullut vaiheet pysyvät päiväkirjassa, ja tehty luku pysyy tehtynä.

### Santtu muistuttaa

Kun päätarina on seissyt pelivuorokauden (enintään tunti oikeaa aikaa, nukkumalla vähemmän), Santtu kertoo seuraavan askeleen ja **syyn siihen**: "Lupasin
sen tynnyrisaunan kylälle kesäks. Ku se on korjattu, puhutaan mopon avaimista." (`santtu_muistutus.gd`, `main.gd _santtu_muistuttaa`).

- **Mökin pihalla** Santtu huikkaa puhekuplassa, kun pelaaja on alle 25 metrin päässä.
- **Muualla kännykkä soi** (näytöksestä II alkaen): puhelin nousee ruudun kulmaan, näytöllä lukee SANTTU, ja repliikki tulee, kun
  puhelimeen vastataan. Mitään ei tarvitse painaa. Kosketusohjauksessa puhelin on vasemmalla, pois nappien alta. Jos Santun vihje
  on vielä kuulematta, hän kertoo sen puhelimessa.
- **Harvoin:** enintään kaksi kertaa samasta vaiheesta. Sen jälkeen pelaaja saa olla rauhassa. Jokainen edistysaskel, myös luvut
  kuten "lautoja 5 / 12", aloittaa laskun alusta.
- **Vain sopivalla hetkellä:** klo 8–21, pelaaja ulkona paikallaan tai jalan, eikä ruudulla ole viestiä, lappua tai karttaa.
  Kun Santtu on itse Vaalassa, hän ei huikkaa pihalla.
- Ensimmäisenä iltana ja päivän hommista Santtu ei muistuta: ne kertovat ruudun tavoite ja lappu.

### Tilanne päiväkirjan etusivulla

Päiväkirja (O) aukeaa sivulle, josta näkee yhdellä silmäyksellä, missä mennään (`tilanne.gd`, piirto `tilanne_sivu.gd`).

- **Vasen sivu:** piirretty tie Paapelista Vaalan kautta Kajaaniin ja rasti siinä, missä mennään, **mihin oon menossa** (luvun
  päämäärä ja syy) ja **mitä seuraavaksi** (sama tavoite ja "!" kuin ruudulla ja kartalla). Paikka, johon ei ole päästy, on "?".
- **Oikea sivu, "Mitä musta aatellaan":** Santtu, Helena, Roivainen ja rahat. Jokaisella on suhtautuminen parilla sanalla, rivi siitä,
  mikä auttaisi, ja viimeisin syy nuolella ("▲ hommat tuli tehtyä hyvin"). Lukuja ei näytetä. Helena tulee sivulle, kun hänet
  on tavattu, Roivainen näytöksessä II tai kun poliisi on kiinnostunut, ja rahat ensimmäisestä ansiosta.
- **Loppu ei yllätä:** sanojen rajat ovat samat kuin loppujen ehdot (`muutto_kajaani.gd valitse`, testi käy yhdistelmät läpi).
  Näytöksessä III vasemmalla lukee myös "Jos muuttaisin nyt…" ja enne, esimerkiksi "pomo ois uuden kämpän rapussa ennen mua".
  Lopun nimeä ei kerrota.
- **Muutoksen huomaa ilman ruututekstiä:** kun jonkun suhtautuminen vaihtuu, vihkon merkki syttyy kellon viereen ja seuraava O avaa
  etusivun. Muuten O avaa viimeksi katsotun sivun. Kosketusnäytöllä sen avaa nappi Vihko.
- Uusi luku tarvitsee rivin `Tilanne.PAAMAARA`:han, ja mittaria muuttava koodi antaa syyn `tarina.muuta(mittari, määrä, syy)`.

## Ruudun tekstit

Periaate: ruudulla on vain se, mikä on juuri muuttunut. Muun saa kysymällä (vinkkinäppäin, päiväkirja, kartta).

- **Tavoiterivi** (`main.gd _tavoite_nyt`): 12 s, kun tavoite vaihtuu, 6 s ulos tultaessa ja kartan sulkeuduttua ja uudelleen, jos
  sama tavoite on ollut auki viisi minuuttia. Ensimmäisenä iltana koko ajan.
- **Viinakätkön rivi** poistettu: suunta ja matka ovat kompassissa pullon kuvana, nyt myös mopolla Neittävällä tavoitteen
  rinnalla (`compass.gd viina`).
- **"Päiväkirjaan (O) tuli uutta"** on vihkon kuva kellon vieressä (`vihko_hud.gd`). Se häviää, kun päiväkirjan avaa.
  Sivutehtävän ideasta jää ruudulle vain ajatus, otsikko on päiväkirjassa.
- **Näppäinrivi** (`_help_text`, `Settings.opi`): näppäimen neuvo häipyy, kun sitä on käyttänyt kolme kertaa. Kellon kiihdytyksen
  viesti samoin; kellon nuolet kertovat tilan.
- **Kunto-palkki** näkyy vain, kun kunto ei ole täynnä.
- **Ruutuviestit:** fontti 44 → 36 ja 20 pisintä tapahtumaviestiä noin puoleen. Luettavat kyltit ja taulut ennallaan.

Mitattu testillä `ruudun_teksti` (1280 × 720, HUD:n näkyvät Labelit; piirretyt merkit eli kompassi, kello, tilapalkit ja kartta eivät ole mukana):

| Tilanne | Merkkejä ennen | nyt | Ruudusta ennen | nyt |
|---|---|---|---|---|
| Ensimmäinen ilta | 121 | 86 | 3,4 % | 2,2 % |
| Mökin piha | 113 | 56 | 3,3 % | 1,1 % |
| Mökin piha, näppäimet opittu | 113 | 0 | 3,3 % | 0 % |
| Mopolla Vaalassa | 148 | 121 | 5,1 % | 4,1 % |
| Idea sivutehtävästä | 236 | 180 | 23,7 % | 9,6 % |

## Ehdotukset (ei tehty)

Tärkein ensin.

1. **Santun lappu kartan reunaan:** sama tavoite käsin kirjoitettuna, kun paperikartan avaa.
2. **Maailma näyttää tien:** savu laavulta, lavan valot ja musiikki illalla, Talbotin pauke, Helena laukun kanssa.
3. **Kellon herätys:** rannekello piippaa, kun aukioloon sidottu tavoite aukeaa.
