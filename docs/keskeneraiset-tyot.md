# Keskeneräiset työt ja speksit

Päivitetty 2026-12-01. Avoimet viat ovat erikseen tiedostossa `avoimet-viat.md`; tämä kuvaa keskeneräisen työn tilan ja sen, mitä
puuttuu valmiiksi.

## 1. Vaalan ja Neittävän talojen katot laserista ja ortokuvasta (V-99)

**Valmista (mainissa):**
- `tools/vaala_katot.py`: laser 2011 (Vaalan vanhin saatavilla oleva) antaa räystään (`ez`), harjan (`rz`), kattotyypin (`lroof`) ja
  harjasuunnan (`lrd`) tiedostoon `assets/vaala/<yksi|neittava>/tie.json`: Vaala 704/829 taloa, Neittävä 272/400.
- `tools/vaala_katot_varit.py`: katon väri (`rc`) 2010 ortokuvasta Vaalan kaikille 829 talolle; luminanssi nostettu vähintään
  0,14:ään (varjot). Neittävälle värejä ei ajettu, koska seinien värit arvotaan.
- `vaala.gd _build_buildings` ja `_fill_house` käyttävät laserkattoja ja värejä; kirkko, asema, hotelli ja Gasthaus pitävät
  kuvista tehdyt arvonsa. Molemmat datavaiheet ajettava uudelleen jokaisen uudelleenpaistamisen jälkeen.

**Ei vielä tehty:** puretut talot takaisin (V-105, V-83), lava (V-104), laserkampanjat 2016 ja 2020 vertailuun, vanha
linja-autoasema, legendaariset baarit ja grillit lähteineen, Commonsin Vaala-kuvat (luokassa 22 tiedostoa ja 5 alaluokkaa).

## 2. Vaalan laiska rakennus (V-08, valmis)

Ks. `kehitys.md` "Kaksi karttaa". Uusi koodi, joka koskee Vaalaan Neittävän puolelta, tarvitsee `_vaala_valmis()`-ehdon.

## 3. Stripparin karikatyyrivartalo (suunnitelma)

`docs/suunnitelma-strippari-vartalo.md`: uusi MPFB-tyyppi `f_strippari` Titty Twisterin lavatanssijalle. Blender 5.2.6,
MPFB 2.0.18 ja MakeHuman-assetit on asennettu, ja ehdotusarvot on koeleivottu scratch-kansioon. Tekemättä:
`luo_hahmot.py`:n muutokset (painot yli 1,0, maadoitus, firmness, vyötärö sivuilta, tuubitopin leikkaus rungosta), leivonta repoon, pelin
integraatio ja kuvat.

## 4. Muut avoimet

Kaikki avoimet viat ovat `avoimet-viat.md`:ssä.
