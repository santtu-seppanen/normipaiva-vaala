# Pelaajan rannekello ja rannekoru (`scripts/rannekello.gd`)

Pelaajalla on vasemmassa ranteessa musta 90-luvun digikello ja oikeassa hopeinen rannekoru
(`looks.gd _add_player_gear` → `Rannekello.lisaa`). Saunassa niitä ei ole: `cutscene.gd sauna_look` asettaa look-avaimen
`kello: false` (testi `saunaasu.tscn`, rivi `ASU pelaaja: ranneasusteet []`).

## Sovitus ranteeseen

Ranteen poikkileikkaus mitataan hahmon omasta vartaloverkosta lepoasennossa, joten ranneke kiertää ihon päällä
jokaisella vartalotyypillä eikä jää ranteen sisään.

- **Kohta:** 18 mm ranteen nivelestä (kämmenluun alku) kyynärpäähän päin, kyynärvarren päässä ranneluun yläpuolella.
- **Kiinnitys:** kello kiinnitetään kyynärvarren luuhun (`lowerarm_l`). Se kääntyy kyynärvarren mukana, mutta ranne saa
  taipua sen alla.
- **Poikkileikkaus:** vartaloverkon kolmiot leikataan kyynärvartta vastaan kohtisuoralla tasolla. Pisteitä olisi viipaleessa
  liian harvassa, koska verkko on harva. Leikkauksesta saadaan säde 48 suuntaan, ja tyhjät suunnat täytetään naapureista.
- **Hiha:** jos paidan hiha peittää ranteen (MPFB:n `Shirt_*`), se mitataan mukaan, ja kello on hihansuun päällä.
- **Ranneke:** kireä nauha ranteen ja kellon korvakkeiden ympäri (kupera verho), 18 mm leveä ja 2,4 mm paksu.

Mittaus tehdään kerran vartaloverkkoa kohti (n. 30 ms) ja talletetaan välimuistiin.

## Kello

Esikuva on 90-luvun musta hartsinen digikello.

- **Kuori:** 38 × 34 × 8,5 mm, viistetty yläreuna.
- **Taulu:** tummansininen, punainen ja sininen koristeviiva.
- **LCD-ikkuna:** harmaanvihreä, teräskehys, seitsensegmenttinumerot "12:34". Kello 12 on pikkusormen puolella, joten
  numerot ovat oikein päin, kun ranne käännetään eteen katsottavaksi.
- **Napit:** kaksi kämmenen suuntaan ja yksi kyynärpään suuntaan.
- **Kämmenen puolella:** teräksinen solki piikkeineen, nauhan pidike ja reiät.

Rannekoru on hopeinen helmiketju löysästi ranteen ympärillä (3 mm väli).

## Testi

`tools/testit/aja.sh tscn tools/testit/rannekello.tscn`: pelaaja alasti (saunan asu, kello pakotettu `kello: true`) ja verryttelyasussa, seisten ja
istuen. Lähikuvat kellosta neljältä sivulta ja kaukaa sekä rannekorusta. RANNEKELLO-rivit kertovat ranteen säteet
(selkä, kämmen ja sivut).

Avoimet puutteet: `docs/avoimet-viat.md` V-234.
