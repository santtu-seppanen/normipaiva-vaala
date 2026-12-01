# Keskeneräiset työt ja speksit

Päivitetty 2026-12-01. Avoimet viat ovat erikseen tiedostossa `avoimet-viat.md`; tämä kuvaa keskeneräisen työn tilan ja sen, mitä
puuttuu valmiiksi.

## 1. Vaalan ja Neittävän talojen katot laserista ja ortokuvasta (V-99)

**Tavoite.** Vaalan ja Neittävän talot samalle tasolle kuin Kajaanissa: räystäs- ja harjakorkeus, kattotyyppi ja harjasuunta
laserista, katon väri ortokuvasta, täytetaloille kerrosluku ja kattomuoto laserista, 90-luvun tila (myöhemmät talot pois,
puretut takaisin).

**Valmista (committoitu):**
- `tools/vaala_katot.py`: laser 2011 (Vaalan vanhin saatavilla oleva; 2008–2010 ei kata Vaalaa) antaa 704/829 talolle räystään,
  harjan, kattotyypin (tasainen 336, harja 341, aumakatto 12, epäselvä 15) ja harjasuunnan. Harja täsmää vanhaan korkeuteen
  (eron mediaani 0,2 m). Kirjoittaa kentät `ez`, `rz`, `lroof`, `lrd` tiedostoon `assets/vaala/yksi/tie.json`.
- `tools/vaala_katot_varit.py`: katon väri (`rc`) 2010 ortokuvasta (lehdet R4334E, R4333F), kaikille 829 talolle.
- Lähteet `tools/kartta/LUEMINUT.md`:ssä ja lisenssit `docs/tekijanoikeudet.md`:ssä.
- `kesken/vaala-katot-vaala-gd.patch`: `scripts/vaala.gd`-muutos (seinäkorkeus, kattotyyppi, nousu ja harjasuunta laserista,
  aumakatto `_hip_roof`:lla, täytetalojen kerrosluku ja tasa-/harjakatto). Kirkko, asema, hotelli ja Gasthaus pitävät
  kuvista tehdyt arvonsa. **Ei sovellettu:** katot piirtyvät mustina (ks. alla).

**Ennen kuin voi viedä mainiin (kaksi vikaa):**
1. `scripts/vaala.gd` (patchin rivit, alkuperäisessä n. 4137 ja 4412) lukee värin `Color8(int(bd.rc[i]))`, mutta data on
   0–1-desimaaleja → pyöristyy nollaan. Korjaus: `Color(float(bd.rc[0]), float(bd.rc[1]), float(bd.rc[2]))` kuten `kajaani.gd`:ssä
   (sama sinertävän harmaan korjaus).
2. `assets/vaala/yksi/tie.json`: katonvärit liian tummat (luminanssin mediaani 0,04, Kajaanissa 0,39), koska viimeisessä ajossa
   käytettiin gammaa 2,2. Aja uudelleen oletusgammalla:
   `venv/bin/python tools/vaala_katot_varit.py --orto <orto2010> --cache <cache> --kuva <tarkistuskuva.png>`.
   2010 ortokuvassa on vahvat puiden varjot; hyvin tummat katot voi joutua vaalentamaan harmaaseen.
   Molemmat datavaiheet ajettava uudelleen jokaisen Vaalan uudelleenpaistamisen jälkeen (paistaminen kirjoittaa talot uusiksi).

**Jatkon järjestys:** (a) sovella patch (`git apply docs/kesken/vaala-katot-vaala-gd.patch`), (b) korjaa `Color8` →
`Color`, (c) aja värit uudelleen, (d) `aja.sh kaantyy`, `aja.sh scene mokkivaala`, katso kuvat, (e) poista rivi V-99 vasta kun
osat on todennettu.

**Ei vielä tehty:**
- Neittävän kartan katot (ajettu vain `--kartta yksi`).
- 90-luvun tila: osittain tehty laservertailussa (`tools/kartta/vaala_laservertailu/`, 1996 maastokartta): 22 myöhempää taloa
  pois (`vaala.gd MYOHEMMAT_IDS`, V-103). Puretut talot takaisin vielä tekemättä (V-105, V-83), lava V-104. Huom. patchia
  sovellettaessa: `vaala.gd _build_buildings` laskee nyt lattian rinteessä ylimmän maan mukaan (`wall0`, `base`).
- Laserkampanjat 2016 ja 2020 vertailuun.
- Vanha linja-autoasema, legendaariset baarit ja grillit lähteineen (lista vs. `vaala.gd`).
- Commonsin Vaala-kuvat kokonaan (luokassa 22 tiedostoa ja 5 alaluokkaa, koodissa noin 10 viittausta).

## 2. `kaksikarttaa`-jumi (V-01)

Ei datasta: uudella matkakeskus-/Gasthaus-datalla kaksi ajoa OK (~70 s). Arvaus: kuvanotto (`frame_post_draw`) ei etene, kun
ikkuna on peitossa tai kone kuormitettu. Seuraava askel: aikaraja ja diagnostiikkaloki kuvanottoon, ei datamuutoksia.

## 3. Muiden agenttien keskeneräiset (ei tämän session)

`scripts/main.gd` ja `tools/testit/peitto_koe.*` ovat jonkun muun keskeneräistä työtä työhakemistossa; älä committaa
tietämättä sisältöä.

## 4. Muut avoimet

V-02, V-45, V-46, V-53..V-65 ja V-100 ovat `avoimet-viat.md`:ssä.
