# Walkmanin omat kasettibiisit

Neljätoista 90-luvun tyylistä biisiä pelin paikoista ja hahmoista. Ne soivat vain Walkmanissa (kasettikotelo repussa,
`scripts/kasettibiisit.gd`, `headphones.gd kasetit`). Sanat on kirjoitettu tätä peliä varten, ja esittäjät ovat keksittyjä.
Kenenkään oikean artistin ääntä tai tyyliä ei ole jäljitelty. Huumeet on jätetty pois, ja rivo on vain Klonkkukunkku.

| Biisi | Esittäjä | Laji | Aihe |
|---|---|---|---|
| Tunturi kulkee | Kaasukahva | suomirock | mopolla mökiltä Vaalaan, kun Santtu jää kannolle |
| Zabukin valot | Neonmaija | eurodance | perjantai-ilta Zabukin pihassa |
| Savusaunahumppa | Räppänän Pojat | humppa | Santun savusauna, järvi ja makkarat |
| Kauppa-auto tulee | Katiska Soundi | reggae | kauppa-auton odotus pihatien päässä |
| Vaalasta Jaalankaan | Paalisade | hevi | Vaala–Jaalanka-ralli, paalit, Civic ja Santun nuotit |
| Leima paperiin | MC Leimasin | räppi | työkkärin jono, atk-kurssi ja Kaisuan heinätyöt |
| Laiturin päässä | Eeva Usva | balladi | yö mökin laiturilla |
| Viimeinen juna Kajaaniin | Ratapölkky | grunge | Vaalan asema ja iltajuna |
| Korpi-Kalle | Kuusenkerkkä | folkrock | Korpi-Kallen tarina, Roivainen ja "kahvikannu" |
| Radiosta kulta | Antenni ja Säröt | kesähitti | jääkiekon MM-kulta Santun transistoriradiosta |
| Ihan normipäivää | Paapelin Isännät | poprock | koko pääjuoni potkuista kotoa omaan kämppään Helenan kanssa |
| Vielä yksi juttu | Huutomerkit | kantrirock | sivutehtävät, temput ja retket, joiden takia pääjuoni odottaa |
| Joni puhuu, Esa ei | Laavun Porukka | kantriblues | laavun pojat: golf, yövahti, oikotie suon yli ja Esan karaoke Siitarissa |
| Klonkkukunkku | Katja ja Kellopojat | saunapolkka | klonkku Katjan saunassa: Teron basso, Timon diskantti ja väärä isku; rivo kuten iltakiva itse |

## Koko pelin biisit

"Ihan normipäivää" kulkee tarinarungon näytösten mukaan: 1. säkeistö on Paapeli, 2. Vaala ja 3. Kajaani. Alussa vaimo näkee itsensä
sankarin pelissä, ja väliosassa Helena näkee itsensä uudessa pelissä ja nauraa. Mukana on pelin repliikkejä ("Mopo on mun.
Ansaitse se.", "Täällä tehdään töitä", "Liian hyvä sulle. Älä sössi."). Huumetie on jätetty pois. "Vielä yksi juttu" luettelee sivutehtäviä
Neittävältä, Vaalasta ja retkiltä. Raatteen Portti on jätetty pois, koska pelissäkin se on ilman vitsejä.

"Vielä yksi juttu" on sävelletty nuotteina (`tools/musiikki/saveltaja.py`: tavu = sävel, tahti = 32/32), ja malli laulaa ja soittaa
sen; mitattuna noin 85 % laulusta osuu kirjoitettuun säveleen. Nuottilehti: `tools/musiikki/viela_yksi_juttu_lehti.abc` (aukeaa esim.
abcjs:llä). Muissa biiseissä melodia ja soinnut ovat mallin.

Sanat ja tyylikuvaukset kokonaan: `tools/musiikki/biisit.json`.
