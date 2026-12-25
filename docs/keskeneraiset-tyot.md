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

- Talojen iät rakennusrekisteristä: liian uudet pois, turhaan pudotetut ja puretut takaisin (`tools/kartta/LUEMINUT.md`
  "Rakennusrekisteri"). Rekisterissä on jokaisen talon valmistumisvuosi, joten kampanjoita 2016 ja 2020 ei tarvita. Matkakeskus on vuodelta 1994,
  joten vanhempaa linja-autoasemaa ei tehdä.

**Ei vielä tehty:** lava (V-104), 90-luvun baarit ja grillit (lähteitä ei löytynyt, V-99) ja julkisivut valokuvien mukaan (V-105, V-712).

## 2. Vaalan laiska rakennus (V-08, valmis)

Ks. `kehitys.md` "Kaksi karttaa". Uusi koodi, joka koskee Vaalaan Neittävän puolelta, tarvitsee `_vaala_valmis()`-ehdon.

## 3. Muut avoimet

Kaikki avoimet viat ovat `avoimet-viat.md`:ssä.
