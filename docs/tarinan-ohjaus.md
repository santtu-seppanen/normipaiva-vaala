# Tarinan ohjaus: tietääkö pelaaja, mitä seuraavaksi?

Analyysi 2.1.2027 koodista ja testiajoista, ei pelaajatesteistä. Tarina itse: [tarinarunko.md](tarinarunko.md).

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
**Missä ja milloin: ei aina.** Ensimmäinen ilta ja hommapäivät ovat selviä. Luvusta 2 alkaen kartta ei näytä kohdetta (merkki on 7
vaiheella 42:sta), ja lukujen 4–7 vinkki ei kertonut aikaa eikä aina paikkaa. Vinkeissä ne nyt ovat (`quests.gd NEUVOT`).

## Ruudun tekstit

Periaate: ruudulla on vain se, mikä on juuri muuttunut. Muun saa kysymällä (vinkkinäppäin, päiväkirja, kartta).

- **Tavoiterivi** (`main.gd _tavoite_nyt`): 12 s, kun tavoite vaihtuu, 6 s ulos tultaessa ja kartan sulkeuduttua ja uudelleen, jos
  sama tavoite on ollut auki viisi minuuttia. Ensimmäisenä iltana koko ajan.
- **Viinakätkön rivi** poistettu: suunta ja matka ovat kompassissa pullon kuvana, nyt myös mopolla Neittävällä Siitarin merkin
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

1. **Tavoitteen merkki kompassiin ja tutkaan kaikille vaiheille.** Ensimmäisen illan "!" jatkuu koko tarinan. Paperikartan `ohjaa`
   osaa jo ohjata rajan yli Vaalaan. Vaatii paikan 35 vaiheelle.
2. **Tavoite kellon mukaan.** Useasta avoimesta vaiheesta valitaan se, jonka voi tehdä nyt: aamulla työkkäri, illalla asema ja lava.
3. **Luku 4 kahteen osaan:** ensin lava, työkkäri ja asema, sitten kiihdytys, Talbot ja turnajaiset, joista riittää kaksi.
4. **Santtu soittaa tai huikkaa,** kun tarina on seissyt pelipäivän. Kertoo samalla syyn ("Kajaanissa ois töitä, jos ois kämppä").
5. **Santun lappu kartan reunaan:** sama tavoite käsin kirjoitettuna, kun paperikartan avaa.
6. **Maailma näyttää tien:** savu laavulta, lavan valot ja musiikki illalla, Talbotin pauke, Helena laukun kanssa.
7. **Kellon herätys:** rannekello piippaa, kun aukioloon sidottu tavoite aukeaa.
8. **Tilanne päiväkirjan etusivulle:** yksi aukeama, jossa on päämäärä, seuraava askel ja Santun, Helenan ja Roivaisen suhtautuminen
   sanoin. Korjaa loppujen yllättävyyden.
