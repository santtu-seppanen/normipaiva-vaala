# Poliisin virkapuku (`scripts/virkapuku.gd`)

Poliisien kesäpuku on 1990-luvun vaaleansininen lyhythihainen paitapusero tummansinisissä housuissa. Asu tulee hahmon
ulkonäöstä: `"virkapuku": {"nimi": "ROIVAINEN", "arvo": "vanhempi"}` yhdessä avainten `kaulus`, `tuck` ja paidan ja housujen
värien kanssa (`ratsia.gd COP` ja `COP2`, `nimismies.gd LOOK`). `Looks.make` pukee osat.

| Osa | Miten |
|---|---|
| Rintataskut, kannet ja nappilista | paidan kangasta samalla varjostimella (`mpfb_cloth.gdshader`, `lehti`), tikkaus reunan suuntaisena |
| Laatat | "POLIISI / POLIS" oikean taskun ja sukunimi vasemman taskun yläpuolella |
| Olkalaatat | tummansiniset, hopeanappi kaulan puolella; vanhemmalla konstaapelilla yksi kapea raita, nuoremmalla ei raitaa, nimismiehellä leveä ja kaksi kapeaa kaluunaa ja leijona |
| Hihamerkit | miekkaleijona kummassakin hihassa, 66 x 106 mm |
| Vyö | musta nahka, metallisolki, käsirautakotelo vasemmalla edessä ja radiopuhelin oikealla takana |

- **Rakenne:** osat ovat kaksi verkkoa paidan pinnalla (kangas ja merkit) ja vyö housujen pinnalla. Jokainen piste saa luupainot
  siitä kolmiosta, johon se osuu, joten osat liikkuvat kankaan mukana. Merkit tulevat yhdestä kuvasta (`_piirra`), joka
  piirretään koodissa pelin fontilla.
- **Oikaisu:** paidan verkko on lepoasennossa kädet sivuilla vaakatasossa. Kun kädet laskeutuvat, rinnan ulkoreuna nousee noin
  10°. Taskut ja laatat tehdään saman verran vinoon (`oikaisu`), joten ne ovat pelissä suorassa.
- **Talvi:** `Ratsia.talviasu()` (`"talvi": true`) on tummansininen talvitakki, jossa on sileä täyte ja resorit helmassa ja hihansuissa
  (`toppatakki.gd`, `docs/vaatteet.md`), ja mustat sormikkaat: kaulus, samat taskut ja merkit, etulista
  vetoketjun päällä ilman nappeja, helma housujen päällä ja ei vyötä (penkkarit helmikuussa).
- **Perusvaatteet** (`docs/vaatteet.md`): paidan malli on `virka` eli pelkkä kangas ja kaulus, ja perusvaatteiden oma vyö jää
  pois. Muuten poliisilla olisi kaksi nappilistaa ja kaksi vyötä.
- **Kustannus:** ensimmäinen poliisi noin 90 ms (verkot ja kuva), seuraavat alle 1 ms.
- **Testi:** `tools/testit/aja.sh tscn tools/testit/virkapuku_kuvat.tscn [--vain=roivainen|toinen|nimismies|talvi]` kuvaa puvun joka suunnasta ja
  seitsemässä asennossa ja mittaa, tuleeko paita tai housut osien läpi (raja 3 mm).

Esikuva: sisäasiainministeriön päätös 1057/1993 poliisin virkapuvusta ja Poliisimuseon kuvat vuodelta 1995
(ks. `docs/tekijanoikeudet.md`). Kesällä virkapaitaa sai käyttää ylänappi auki ilman solmiota.
