# Jatko-ohje (kesken jääneet työt, 13.12.)

Edellinen istunto loppui kesken. Tämä tiedosto kertoo, mitä on tehty ja mitä on jäljellä. Poista tiedosto, kun
työt on viety mainiin.

## Tehty
- **Luku 6 Oma kämppä** on mainissa (PR #229, squash 6c6d798, sulkee #169). Katselmoinnin korjausten jälkeiset
  uusintatestit jäivät ajamatta. Aja: `tarina_helena`, `tarina_kamppa`, `kamppa_sisa`, `muutto`, `lataus`,
  `tarina_paapeli` (`GODOT_AIKARAJA=900 tools/testit/aja.sh scene <nimi>`). Korjaa mahdolliset viat suoraan mainiin.

## Kesken (haarat pushattu, `KESKEN`-commitit ovat keskeneräistä työtä)
1. **Tallennuskorjaus** `tallennus-jatko` (V-258): "jatkuu kuin tauolta". Kesken on tilanne, jossa keskustelu,
   välianimaatio, minipeli, sisätila tai mopomatka ei palaa. Commit 364c160 on toteutus, 0ba619d korjauskierroksen
   keskeneräinen työ. Tee: rebase mainin päälle (konflikti todennäköinen docs/avoimet-viat.md:ssä V-258:n kohdalla,
   ehkä main.gd), testi `tallennus_jatko` ja `ennakkovalikko` sekä regressiot, sitten PR ja merge.
2. **Luku 7 Kajaani** (#170). Pohjahaara `luku7-kajaani` (runko: quests.gd luku_kajaani, osat paperitehdas, koju ja
   kuriiri, koukut main.gd:ssä, lukutesti `tools/testit/tarina_kajaani.gd`). Sen päällä neljä tiehaaraa:
   `k7-tehdas`, `k7-koju`, `k7-kuriiri` (agentti ehti commitoida), `k7-helena`. Kunkin tien tarkka määrittely
   (repliikit, liput, tiedostorajat, testi) on tiedostossa `docs/luku7-tiet-maarittely.js` (`TIET`-taulukon `spec`).
   Tee:
   - Rebase `luku7-kajaani` mainin päälle: `git rebase --onto main luku6-kamppa luku7-kajaani`, ja sen jälkeen
     tiehaarat sen päälle.
   - Viimeistele jokainen tie määrittelyn mukaan. Aja tien testi (`kajaani_tehdas`, `kajaani_koju`,
     `kajaani_kuriiri`, `kajaani_helena`) ja katso kuvat.
   - Yhdistä tiet `luku7-kajaani`-haaraan ja aja `tarina_kajaani`, `tie` (jokainen `money +=` on `ansio()` tai
     merkitty `# ei ansio:`) ja `rikos_koe_osa`.
   - Kirjoita docs (pelin-sisalto.md, kehitys.md, tarinarunko.md luku 7 "Pelissä") ja V-rivit, sitten PR ja merge.
     Poista samalla V-254 (3) (kirjaston tunnistus, tehdas-tie) ja V-263 (1) (Kajaanin pidätys, kuriiri-tie), kun ne
     on todennettu.
3. **Luku 8 Muutto ja loput** (#170): ei aloitettu. Suunnitelma on docs/tarinarunko.md:ssä ("Luku 8", "Loput").
   Ratkaistavat aukot: V-263 (2) (loppujen ehtojen aukko, loppu 7 tarkistetaan ennen 6:ta) ja (5) (muuttoaamun
   kuumuusraja 90).
