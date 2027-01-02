# Balanssiehdotus: Kaisua sekä pakollinen tarina ja sivutehtävät (27.12.2026)

Tämä oli ehdotus. Myöhemmin samana päivänä niitoksi muutettiin neljäsosa pellosta ja kohta 3 (toinen ketju
vapaaehtoiseksi, lisäpelloista lisäpalkka ja maine) toteutettiin; alla olevat luvut ovat ajalta ennen muutosta.

## Miten mitattiin

`tools/testit/kaisua_ajo.gd` ajoi luvun 2 pakolliset peltotyöt kiinteällä 60 fps:n aika-askeleella (pelin aika, ei
koneen nopeus). Niitto, karhous ja puinti ajettiin pelaajan ajotoiminnoilla (kaasu, jarru, ohjaus) ja tarkistettiin
pelin omaa apumiesajoa vastaan (niitto 999 / 1011 s, karhous 580 / 587 s).

Mitä mittaus **ei** kata: ihminen ei ole pelannut. Koneiden kytkentä, siirtymät, keskustelut ja välianimaatiot
oikaistiin, paalien vienti on laskettu matkasta (4 m/s + 10 s/paali), eikä sateita ollut (pelissä noin joka kolmas
päivä sataa, eikä silloin voi paalata eikä puida). Oikea pelaaja on hitaampi, joten ajat ovat alarajoja.

## Mitä läpipeluu näytti

| Pakollinen työ | Peltoala | Aika | Palkka |
|---|---|---|---|
| Niitto | 0,71 ha | 17 min | 21 mk |
| Karhous | 0,71 ha | 10 min | 13 mk |
| Paalaus | 0,71 ha | vähintään 15 min, ei valmistunut (V-909) | 2,5 mk/paali |
| Paalit latoon (6–7) | | noin 9 min (arvio) | 2 mk/paali |
| Raijan tilaus (4 paalia) | | noin 5 min (arvio) | 24 mk |
| Puinti ja kuivuri | 0,55 ha | 13 min | 53 mk |
| **Yhteensä vilja-reitillä** | | **noin 70 min** | noin 140 mk |

Vaihtoehtoinen toinen ketju, kevättyöt (Isopelto 2,14 ha), pelin omalla apumiesajolla mitattuna: kyntö 58 min, äestys
36 min, kylvö 44 min eli **2 h 18 min**, ja päälle 49 kiveä (yksitellen kantaen 14,7 km, arviolta lähes tunti).

- **Vilja vai kevät ei ole valinta.** 13 min ja 4 mk/min vastaan yli 3 h ja noin 1 mk/min. Peli ei kerro eroa etukäteen.
- **Pelikello:** 70 min ajoa on noin 28 pelituntia, eli pakollinen Kaisua vie vähintään kaksi työpäivää.
- **Santun hommat kilpailevat samasta päivästä.** Hermot eivät kiristy Kaisualla (vain 85 m:n säteellä mökistä), mutta
  kesken jääneet hommat näkyvät illan arviossa ja luottamuksessa. Kaisuan työt antavat luottamusta vain +3 per ketju,
  ja mopon avaimiin tarvitaan 50.
- **Apumies ei auta tarinassa:** Santun ajama työ ei kuittaa vaihetta, joten pakollisen voi vain ajaa itse.

## Pakollinen ja vapaaehtoinen nyt

| Luku | Näytös | Pakollisia vaiheita | Vapaaehtoisia |
|---|---|---|---|
| 1. Arki | I | 9 | 1 |
| 2. Kaisua | I | 7 | 8 |
| 3. Tynnyrisauna | I | 7 | 0 |
| 4. Vaala | II | 7 | 1 |
| 5. Helena | II | 5 | 0 |
| 6. Oma kämppä | II | 3 | 1 |
| 7. Kajaani | III | 2 | 4 |
| 8. Muutto | III | 3 | 0 |

Sivutehtäviä on 49. Oman luokitteluni mukaan näytöksessä I, ennen mopoa, niistä on tehtävissä noin kymmenen (pontikka,
drooni, korkit, kylän tekemisiä osin, tervahauta, viisi tähteä, viinakätköt, eräjorma, tikka, pingis). Loput aukeavat
mopon myötä kerralla. Näytös I on siis pitkä putki, ja näytös II tulva.
(Luku 4 on sittemmin jaettu kahteen osaan: [tarinan-ohjaus.md](tarinan-ohjaus.md).)

## Ehdotus

Tavoite: pakollinen Kaisua 20–25 minuuttiin, ja loput tilan työt houkutteleviksi sivutehtäviksi.

1. **Pakollinen on yhdet heinätalkoot, ei koko pelto.** Tarinan vaihe kuittautuu, kun pelaaja on tehnyt noin kolmanneksen
   Kotipellosta (niitto n. 6 min, karhous n. 3 min, paalaus n. 5 min). Isäntä tai Santtu ajaa loput: "Loput mää ajan,
   hae sinä paalit." Koko pellon tekemällä saa yhä koko palkan.
2. **Latoon ja Raijalle yhdeksi vaiheeksi:** neljä paalia, joista kaksi latoon ja kaksi suoraan Raijalle (n. 5 min).
   Talkoopöytä ja emännän kysymys tulevat heti perään, koska ne ovat luvun paras sisältö.
3. **Toinen ketju (`m_ketju`) vapaaehtoiseksi.** Vilja ja kevättyöt näkyvät Sivutehtävät-sivulla palkkoineen ja
   kohtauksineen (sato, kylvöt). Luku 2 ja vanteet eivät odota niitä.
4. **Kevättyöt lyhyemmiksi:** Isopellosta yksi lohko (n. 0,7 ha, noin 45 min koko ketju) tai palkka, joka vastaa
   viljaa (n. 4 mk/min). Ensin kannattaa tehdä lyhennys, koska raha ei korjaa sitä, että sama ajo kestää yli 2 h.
5. **Työpäivä Kaisualla korvaa yhden Santun homman** sinä päivänä, jolloin talkoot eivät laske arviota.
6. **Näytös II samalla mallilla kuin Kajaani:** luvussa 4 pakollisiksi Siitari ja lava, ja lisäksi mitkä tahansa kaksi
   viidestä (kiihdytys, työkkäri, asemalaituri, Talbot, turnajaiset). Ennen toteutusta tarkistettava: Helena-luku
   olettaa laiturikohtaamisen, ja muutto Talbotin ja Masan.
7. **Näytös I:n sivutehtävät esiin Kaisuan yhteydessä:** isäntä ja emäntä vinkkaavat vuorollaan tervahaudan,
   viinakätköt ja erän (sadepäivänä, kun paalata ei voi).

Kohdat 1–3 lyhentävät pakollisen Kaisuan noin 70 minuutista noin 20–25 minuuttiin (arvio yllä mitatuista
nopeuksista). Ne kannattaa tehdä ensin ja pelata käsin ennen muita.
