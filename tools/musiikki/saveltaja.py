"""Kaksi koko pelin biisiä: sanat tavuina ja sävelmä, tarkistus (tahti = 32/32, tavu = sävel), ABC mallille (savella.py) ja
nuottilehdelle (abcjs). Käyttö tässä kansiossa: python saveltaja.py [sanat]"""
import json, re

# --- Ihan normipäivää: pääjuoni ---
A8, A7 = "4 4 4 4 8 8|8 16 z8", "4 4 4 4 8 8|16 z16"
def sae(t, s1, m1, s2, m2, r=None):
    n = len(t.replace("-", " ").split()); r = r or (A8 if n == 8 else A7); return t, s1, m1, s2, m2, r
V = lambda t: [sae(t[0], "G", "G A B A G B", "D", "A F"), sae(t[1], "Em", "G A B A G E", "C", "G"),
               sae(t[2], "G", "G A B d d B", "D", "A A"), sae(t[3], "C", "E G G A B A", "G", "G"),
               sae(t[4], "Em", "B B B A G B", "C", "c G"), sae(t[5], "G", "B B B A G B", "D", "A"),
               sae(t[6], "Em", "B B B d d B", "C", "c e"), sae(t[7], "C", "e d c B A B", "D", "A")]
KOUKKU = "4 4 8 8 8|16 z16"
def C(t): return [sae(t[0], "G", "G B d d e", "G", "d", KOUKKU), sae(t[1], "Em", "e e d B B A", "C", "G"),
                  sae(t[2], "Am", "c c e d c A", "D", "B A"), sae(t[3], "C", "c c c d e c", "D", "d"),
                  sae(t[4], "G", "G B d d e", "G", "d", KOUKKU), sae(t[5], "Em", "e e d B B A", "C", "G"),
                  sae(t[6], "C", "c c e d c c", "D", "d A"), sae(t[7], "D", "A B c A B A", "G", "G")]
kerto = ["i-han nor-mi-päi-vää", "täs-sä ei sen kum-mem-paa", "kah-vi kan-nol-la kun höy-ryy", "e-lä-mä taas kul-ke-maan",
         "i-han nor-mi-päi-vää", "sau-na, jär-vi, mak-ka-raa", "jos sä ky-syt, mi-tä kuu-luu", "i-han nor-mi-päi-vää vaan"]
loppu = kerto[:2] + ["Sant-tu kan-nol-ta jo huu-taa", "hal-ko-pi-no o-dot-taa"] + ["i-han nor-mi-päi-vää", "e-lä-mä taas kul-ke-maan"] + kerto[6:]
OSAT = [
 ("intro", "[Intro]", None, [("G", "G4B4d8d8e8"), ("G", "d16-d8B4A4"), ("Em", "e4e4d4B4B8A8"), ("C", "G24z8")]),
 ("verse", "[Verse 1]", V(["ke-sä y-si-kuus, tein pe-lin", "vai-mo nä-ki it-sen-sä", "kas-si len-si pi-ha-maal-le", "o-vi luk-koon pe-räs-sä",
    "pu-he-lin-ko-pis-ta soi-tin", "Sant-tu sa-noi: tän-ne vaan", "mut-ta tääl-lä teh-dään töi-tä", "kir-ves kä-teen, a-loi-taan"]), None),
 ("chorus", "[Chorus]", C(kerto), None),
 ("verse", "[Verse 2]", V(["mo-po on mun, an-sait-se se", "hei-nät la-toon niit-te-lin", "a-vai-met kun sain, niin Vaa-laan", "Tun-tu-ril-la hu-ris-tin",
    "He-le-na kun vals-siin läh-ti", "Sii-ta-ri ja la-va soi", "Sant-tu sa-noi: lii-an hy-vä", "ä-lä sös-si, jos vain voit"]), None),
 ("chorus", "[Chorus]", C(kerto), None),
 ("interlude", "[Harmonica Solo]", None, [("Em", "e4e4d4B4B8d8"), ("C", "c8e16d8"), ("G", "B4d4d4B4A8G8"), ("D", "A24z8")]),
 ("verse", "[Verse 3]", V(["He-le-na jo ju-naan nou-si", "tuu, kun sul-la jo-tain on", "o-ma kämp-pä, työ ja vuok-ra", "kun-non mies ja huo-le-ton",
    "Tal-bot ve-ti niin kuin ju-na", "sa-vu-ka-la mu-ka-na", "kak-si kup-pii keit-ti-ös-sä", "no-ja-tuo-li nur-kas-sa"]), None),
 ("bridge", "[Bridge]", [sae("nyt mä teen taas uu-den pe-lin", "Em", "E G B B B A", "C", "G E"), sae("sii-nä kai-ken tä-män näin", "G", "G G B B d B", "D", "A"),
    sae("He-le-na sen kat-soi, nau-roi", "Em", "B B B e e d", "C", "c e"), sae("näy-tän i-han it-sel-täin", "Am", "c c e d c B", "D", "d")], None),
 ("chorus", "[Chorus]", C(loppu), None),
 ("outro", "[Outro]", [sae("i-han nor-mi-päi-vää", "G", "G B d d e", "G", "d", KOUKKU), sae("i-han nor-mi-päi-vää", "C", "G B d d B", "G", "G", "4 4 8 8 8|24 z8")], None)]

# --- Vielä yksi juttu: sivutehtävät ---
E8, E7 = "4 4 4 4 4 4 4 4", "4 4 4 4 4 4 8"
def V2(t): return [(t[0], "D", "A A B A F A B A", E8), (t[1], "A", "c c B A E F A", E7), (t[2], "Bm", "B B d B A B d B", E8), (t[3], "G", "B B A G G A B", E7),
                   (t[4], "D", "A A B A F A B A", E8), (t[5], "A", "c c B A E F A", E7), (t[6], "G", "B B d d e d B B", E8), (t[7], "A", "c c B A B c e", E7)]
C2 = [sae("vie-lä yk-si jut-tu vaan", "D", "d d d e f e", "D", "d"), sae("sit-ten läh-den nuk-ku-maan", "A", "c c c d e c", "A", "A"),
      sae("lap-pu pöy-däl-lä jo huu-taa", "Bm", "B B B c d B", "G", "d B"), sae("Sant-tu saa-pi o-dot-taa", "G", "B B c d e d", "A", "e"),
      sae("vie-lä yk-si jut-tu vaan", "D", "d d d e f e", "D", "d"), sae("koh-ta juon-ta jat-ke-taan", "A", "c c c d e c", "A", "A"),
      sae("päi-vä-kir-ja täyn-nä töi-tä", "G", "B B d d e d", "A", "e c"), sae("kol-me li-sää kir-joi-tan", "A", "c c B A B c", "D", "d")]
RIFFI = [("D", "D4F4A4B4d4B4A4F4"), ("A", "E4A4c4d4e4d4c4A4"), ("G", "G4B4d4e4d4B4A4G4"), ("A", "A4c4e4c4A16")]
OSAT2 = [("intro", "[Intro]", None, RIFFI),
 ("verse", "[Verse 1]", V2(["pon-tik-kaa ja pii-lo-pul-loo", "tik-ka-ki-sa, pin-gis-tä", "kop-te-ri lens koi-vun lat-vaan", "Kal-le huu-taa met-säs-tä",
    "su-si ul-voo, E-sa vah-tii", "Jo-ni lyö taas har-haan sen", "pal-lo len-tää hei-nä-pel-toon", "i-sän-tä on vi-hai-nen"]), None),
 ("chorus", "[Chorus]", C2, None),
 ("verse", "[Verse 2]", V2(["kal-ja-ko-ri-kei-nun kyy-dis", "Reis-ka kai-ken ku-va-si", "pat-sas sai mun sank-ko-ha-tun", "Roi-vai-nen vain huo-ka-si",
    "ko-li-kot on pa-jat-sos-sa", "lot-to-ri-vi pie-les-sä", "ruos-tei-sel-la Tal-bo-til-la", "mum-mo is-tui kyy-dis-sä"]), None),
 ("chorus", "[Chorus]", C2, None),
 ("interlude", "[Banjo Solo]", None, [("Bm", "B4d4f4d4B4d4f4d4"), ("G", "G4B4d4B4e4d4B4G4"), ("D", "A4d4f4e4d4B4A4F4"), ("A", "E4A4c4e4A16")]),
 ("verse", "[Verse 3]", V2(["ran-ta-fu-tis, kar-hun ku-va", "Hii-den-por-tin kui-lut näin", "lin-nan al-la Mes-se-ni-us", "va-lit-te-li vie-rel-läin",
    "Coo-pe-ris-sa keuh-kot lop-pui", "sot-kun munk-ki pe-las-ti", "Me-ga Man-tan söin ja it-kin", "kau-pun-ki sen to-dis-ti"]), None),
 ("bridge", "[Bridge]", [sae("He-le-na on lai-tu-ril-la", "Bm", "B B B A F A", "G", "B G"), sae("pää-juo-ni on hu-kas-sa", "D", "A A B A F D", "A", "E"),
    sae("mut-ta tuos-sa jo-ku sei-soo", "Bm", "B B B c d B", "G", "d e"), sae("huu-to-merk-ki ot-sas-sa", "A", "c c d c B c", "A", "e")], None),
 ("chorus", "[Chorus]", C2, None),
 ("outro", "[Outro]", [sae("vie-lä yk-si jut-tu vaan", "D", "d d d e f e", "D", "d"), sae("vie-lä yk-si jut-tu vaan", "G", "B B d d B A", "D", "d", "4 4 4 4 8 8|24 z8")], None)]

def tahti(m, r):
    m, r = m.split(), r.split(); o, i, n = "", 0, 0
    for x in r:
        if x[0] == "z": o += x; n += int(x[1:])
        else: o += m[i] + x; i += 1; n += int(x)
    assert i == len(m) and n == 32, (m, r, n); return o
def iso(t): return t[0].upper() + t[1:]
LYR = {}
def kirjoita(ID, NIMI, ESITTAJA, BPM, K, OSAT):
    rivit = ["X:1", "T:", "M:4/4", "L:1/32", f"Q:1/4={BPM}", 'V: Vocal clef=treble name="Vocal Melody" snm="Vocal"', 'V: Ins clef=treble name="Ins Melody" snm="Inst."', f"K:{K}"]
    lehti = ["X:1", f"T:{NIMI}", f"C:{ESITTAJA}", "M:4/4", "L:1/32", f"Q:1/4={BPM}", f"K:{K}"]; sanat, savelet = [], []
    for nimi, otsikko, sakeet, ins in OSAT:
        rivit.append("% " + nimi); sanat.append(otsikko); lehti.append('P:' + otsikko.strip("[]").replace("Verse", "Säkeistö").replace("Chorus", "Kertosäe").replace("Bridge", "Väliosa").replace("Harmonica Solo", "Huuliharppu").replace("Banjo Solo", "Banjo").replace("Intro", "Alkusoitto").replace("Outro", "Loppu"))
        tahdit = []; w = []
        if sakeet:
            for t, *sm, r in sakeet:
                tav = t.replace("-", " ").split(); so, me, ry = sm[::2], sm[1::2], r.split("|"); assert len(so) == len(me) == len(ry), t
                assert len(tav) == sum(len(m.split()) for m in me), (t, len(tav)); tahdit += [(s, tahti(m, x)) for s, m, x in zip(so, me, ry)]
                w += [t] + [None] * (len(so) - 1); sanat.append(iso(t.replace("-", "")))
        else: tahdit = ins
        for i in range(0, len(tahdit), 4):
            q = tahdit[i:i + 4]; mel = "".join(f'"{s}"{n}|' for s, n in q)
            for _, n in q: assert sum(int(x) for x in re.findall(r"[A-Ga-gz](\d+)", n)) == 32, n
            tyhja = "".join(f'"{s}"z32|' for s, _ in q)
            rivit += ["V: Vocal", mel if sakeet else tyhja, "V: Ins", f"Z{len(q)}|" if sakeet else "".join(n + "|" for _, n in q)]
            savelet += q
        e = 2 if sakeet and any(x is None for x in w) is False else 4
        for i in range(0, len(tahdit), e):
            lehti.append("".join(f'"{s}"{n}|' for s, n in tahdit[i:i + e]))
            if sakeet: lehti.append("w:" + " ".join(iso(x) if x[0].isupper() else x for x in w[i:i + e] if x))
        sanat.append("")
    abc = "\n".join(rivit) + "\n"; open(ID + ".abc", "w").write(abc); open(ID + "_lehti.abc", "w").write("\n".join(lehti)); lyr = "\n".join(sanat).strip(); LYR[ID] = lyr
    print(lyr if len(__import__("sys").argv) > 1 else "", ID, len(savelet), "tahtia,", round(len(savelet) * 240 / BPM), "s")

kirjoita("ihan_normipaivaa", "Ihan normipäivää", "Paapelin Isännät", 126, "G", OSAT)
kirjoita("viela_yksi_juttu", "Vielä yksi juttu", "Huutomerkit", 130, "D", OSAT2)
