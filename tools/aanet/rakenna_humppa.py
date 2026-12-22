"""Normipäivän palauteäänet: 18 tilannetta, kolme ehdokasta kustakin (humppabändi, ysärikoneet, pelin omat biisit).

Aja: python rakenna_humppa.py <kohdekansio> [ehdokas ...]
Ympäristö: PELI (repo), RAIDAT (raidat, jotka erota_raidat.py tekee), FREEPATS_SF2, MUSESCORE_SF2, HYDROGEN_KITS
Kaikki on a-mollissa, koska pelin biisit ovat: palauteääni sopii soivan musiikin päälle.
"""
import numpy as np

import humppabandi as H
from sovitin import (LOPPU, S, SR, TUNNARI, Keikka, biisi, db, disko, ehdokas, hanta, huuda, humppa, johto, loppuisku, main, pala,
                     porraus, pysahtyva, stereo)

# Ysäritunnarin hokema (C-Dm-Bb) siirrettynä a-molliin, kahdeksasosina
HOKEMA = [(77, 0, 1), (77, 1, 1), (77, 2, 1), (77, 3, 1), (76, 4, 1), (76, 5, 1), (74, 6, 1.5), (74, 8, 1), (72, 9, 1), (72, 10, 1), (71, 11, 1),
          (69, 12, 2)]


# ================================================================ TULOKSET
@ehdokas("onnistuminen_humppa", -20)
def _():
    """Kaksi hump-paata ja kertosäkeen loppu: C C B G# | A."""
    for k, sav in enumerate(([72, 72, 71, 68], [76, 75, 76, 71], [69, 72, 71, 68])):
        K = Keikka(154, 10 + k)
        humppa(K, 0, ["Am", "E7"], 1)
        johto(K, 0, [(m, i, 1) for i, m in enumerate(sav)])
        johto(K, 2, [(69, 0, 1.4)])
        loppuisku(K, 2, "Am", .22, pelti=False)
        yield K.valmis(1.35)


@ehdokas("onnistuminen_ysari", -20)
def _():
    """Housepiano 3-3-2, potku ja taputus."""
    for k, so in enumerate((["Am", "G", "Am"], ["F", "G", "Am"], ["Dm", "E", "Am"])):
        K = Keikka(136, 20 + k)
        for i, (n, q) in enumerate(zip(so, (0, .75, 1.5))):
            for m in S[n][0]:
                K.soita("laulu", q, H.talopiano(m + 12, (.5, .5, .55)[i] * K.b, 1.), 0, .1)
                K.soita("pah", q, H.saha(m, (.4, .4, .5)[i] * K.b), 0)
            K.soita("basso", q, H.urkubasso(S[n][1] + 12, .4 * K.b))
        for q in (0, 1):
            K.soita("potku", q, H.potku())
        for q in (.5, 1.25):
            K.soita("konehihat", q, H.konehihat(1., True))
        K.soita("taputus", 1.5, H.konetaputus())
        yield K.valmis(1.2)


@ehdokas("onnistuminen_biisi", -20)
def _():
    """Pihalla tavataan -humpan loppu huutoineen, HEI ja bändin isku, Rasvanapin loppulyönti."""
    yield hanta(biisi("pihalla", 190.665, 191.72, lasku=.1))
    yield hanta(biisi("pihalla", 51.85, 52.98, lasku=.06))
    yield hanta(biisi("rasva", 170.79, 172.35, lasku=.45))


@ehdokas("voitto_humppa", -17)
def _():
    """Tunnarin kertosäe humppana: alku, viimeinen säe ja yhteishuuto loppupamaukseen."""
    saje = [(64, 0, 1), (64, 1, 1), (64, 2, 1), (64, 3, 1), (72, 4, 1), (72, 5, 1), (71, 6, 1), (68, 7, 1)]
    for k, (alku, so, huuto) in enumerate(((pala(TUNNARI, 0, 8), ["Am", "E7"], "HEI"), (pala(TUNNARI, 16, 24), ["G", "E7"], "HEP"))):
        K = Keikka(156, 30 + k)
        humppa(K, 0, so, 4, tupla=True, pah="haitari+urku2")
        johto(K, 0, alku)
        johto(K, 4, saje)
        johto(K, 8, [(69, 0, 2.6)], oktaavi=0)
        loppuisku(K, 8, "Am", .62, huuto=huuto)
        yield K.valmis(4.1)


@ehdokas("voitto_ysari", -17)
def _():
    """Eurodance: ysäritunnarin hokema leveällä sahasyntikalla ja orkesteri-isku."""
    for k, (sav, so) in enumerate(((HOKEMA, ["F", "G"]), (pala(TUNNARI, 8, 24), ["F", "G"]))):
        K = Keikka(138, 40 + k)
        disko(K, 0, so, 4)
        johto(K, 0, [(m, s, p) for m, s, p in sav if s < 15], "saha+piano" if k else "saha", 0 if not k else 1)
        for i in range(4):
            K.soita("taputus", 7 + i / 4, H.konetaputus(.5 + .15 * i, i), inhimillinen=0)
        for m in (57, 69):
            K.soita("isku", 8, H.orkesteri(m))
        K.soita("potku", 8, H.potku(1.2))
        K.soita("pelti", 8, H.rumpu("pelti", 1., 1, 1.))
        yield K.valmis(4.5)


@ehdokas("voitto_biisi", -17)
def _():
    """Biisien omat loput: humpan viimeiset tahdit huutoineen ja tunnarin viimeinen säe."""
    yield hanta(biisi("pihalla", 188.765, 191.75, lasku=.12))
    yield hanta(biisi("vaala", 145.66, 149.1, lasku=.7))


@ehdokas("virhe_humppa", -23)
def _():
    """Haitarista loppuu ilma: riitasointu valuu alas, basso mukana."""
    for k, (so, v) in enumerate((((57, 58, 64), 3.5), ((56, 57, 63), 2.6), ((59, 60, 65), 4.6))):
        K = Keikka(140, 50 + k)
        for m in so:
            K.soita("laulu", 0, H.haitari(m, .5, tyhjenee=v, hyokkays=.008), 0)
            K.soita("laulu", 0, H.kotiurku(m, .1, .8, 0.), 0, -.2)
        K.soita("basso", 0, H.basso(40, .42, valuu=-v * 1.4))
        K.soita("kantti", 0, H.rumpu("kantti"))
        yield K.valmis(.85, sali=.16)


@ehdokas("virhe_ysari", -23)
def _():
    """Visailun väärä vastaus: kaksi matalaa syntikkaa, jälkimmäinen puolisävelaskeleen alempana."""
    for k, (a, b) in enumerate(((52, 51), (53, 50), (50, 49))):
        K = Keikka(140, 60 + k)
        for i, (m, d) in enumerate(((a, .11), (b, .3))):
            q = i * .42
            for o in (0, 6, 12):
                K.soita("laulu", q, H.saha(m + o, d, 1. if o != 6 else .5, 2600, 500, .3), 0, inhimillinen=0)
            K.soita("potku", q, H.potku(.9), inhimillinen=0)
        yield K.valmis(.72, sali=.1)


@ehdokas("virhe_biisi", -23)
def _():
    """Levy pysähtyy kesken: puoli tahtia pelin biisiä, joka hyytyy."""
    for n, a in (("pihalla", 37.78), ("rasva", 30.60), ("ysari", 67.02)):
        yield pysahtyva(biisi(n, a, a + 1.5), .13, .62)


@ehdokas("havio_humppa", -19)
def _():
    """Bändi hyytyy: tunnarin laskeva säe hidastuu, haitari tyhjenee ja rumpusetti kaatuu."""
    for k, (sav, so) in enumerate(((pala(TUNNARI, 16, 24), ["G", "E"]), ([(65, 0, 1), (65, 1, 1.5), (65, 3, 1), (64, 4, 1), (64, 5, 1), (60, 6, 1), (59, 7, 1)], ["Dm", "E"]))):
        K = Keikka(150, 70 + k, hidastuu=.075)
        humppa(K, 0, so, 2, voima=.9)
        johto(K, 0, sav, pituus=1.)
        for m in (57, 60, 64):
            K.soita("laulu", 4, H.haitari(m, 1.05, .8, tyhjenee=5., hyokkays=.03), 0)
        K.soita("basso", 4, H.basso(33, .95, valuu=-6))
        for i, (n, q) in enumerate((("tomi_keski", 4.12), ("tomi_ala", 4.3), ("bassorumpu", 4.42), ("pelti", 4.5), ("lehmankello", 4.86))):
            K.soita("tomi", q, H.rumpu(n, (.8, 1., 1., .5, .5)[i], 0, .9), 0, (-.3, .2, 0, .5, -.6)[i])
        yield H.humala(K.valmis(3.3), .35, 1.1, True)


@ehdokas("havio_ysari", -19)
def _():
    """Kasetti jää kasettisoittimen väliin kesken Eurodancen."""
    for k, sav in enumerate((HOKEMA, pala(TUNNARI, 16, 25))):
        K = Keikka(134, 80 + k)
        disko(K, 0, ["F", "G"] if not k else ["G", "Am"], 4)
        johto(K, 0, sav, "saha", 0 if not k else 1)
        x = H.humala(K.valmis(3.6), 1.3, 2.6, True)
        yield H.suodin(pysahtyva(x, 1.25, 1.75), "low", 9000)


@ehdokas("havio_biisi", -19)
def _():
    """Tunnarin kertosäe (ja humppa) loppuu kesken: levysoittimesta vedetään töpseli."""
    yield pysahtyva(biisi("vaala", 48.72, 52.6), .95, 1.9)
    yield pysahtyva(biisi("pihalla", 43.53, 47.4), 1.09, 1.8)


# ================================================================ TARINA
@ehdokas("idea_humppa", -23)
def _():
    """Kapteeninkulma kurtistuu: urkujen e-d#-e ja yksi hump-pa."""
    for k, sav in enumerate(([76, 75, 76], [72, 71, 72], [76, 75, 80])):
        K = Keikka(150, 90 + k)
        for i, m in enumerate(sav):
            K.soita("laulu", i / 4, H.kotiurku(m, (.09, .09, .2)[i], 1., .05), 0, -.1)
        K.soita("basso", .5, H.basso(33 if k < 2 else 28, .14))
        K.soita("kantti", .5, H.rumpu("kantti"), 0, .2)
        for m in S["Am" if k < 2 else "E7"][0]:
            K.soita("pah", 1, H.haitari(m, .1, hyokkays=.005), 0, .25)
        K.soita("virveli", 1, H.rumpu("virveli_pehmea", .7))
        yield K.valmis(.95, sali=.16)


@ehdokas("idea_ysari", -23)
def _():
    """Housepianon kaksi iskua ja pihahatti."""
    for k, (a, b) in enumerate((("Am", "F"), ("Dm", "Am"), ("G", "Am"))):
        K = Keikka(132, 100 + k)
        for n, q, d in ((a, 0, .12), (b, .75, .26)):
            for m in S[n][0]:
                K.soita("laulu", q, H.talopiano(m + 12, d), 0)
            K.soita("basso", q, H.urkubasso(S[n][1] + 12, d))
        K.soita("konehihat", .5, H.konehihat(1., True))
        K.soita("taputus", .75, H.konetaputus(.8))
        yield K.valmis(.85, sali=.14)


@ehdokas("idea_biisi", -23)
def _():
    """Pätkä Pihalla tavataan -humpan alkusoiton haitaria (vain haitari ja rummut)."""
    r = ("other", "drums")
    yield hanta(biisi("pihalla", 6.03, 7.09, r, lasku=.05))
    yield hanta(biisi("pihalla", 9.23, 10.31, r, lasku=.05))


@ehdokas("tehtava_humppa", -19)
def _():
    """Lähtökäsky: virvelin pärinä ja tunnarin alku, loppuun HEP."""
    for k in range(2):
        K = Keikka(156, 110 + k)
        porraus(K, 0, 1, 6)
        humppa(K, 1, ["Am"] if not k else ["Dm", "E7"], 4 if not k else 2)
        johto(K, 1, pala(TUNNARI, 0, 8) if not k else [(69, 0, 1), (69, 1, 1), (65, 2, 1), (69, 3, 1), (68, 4, 1), (68, 5, 1), (71, 6, 1), (68, 7, 1)])
        loppuisku(K, 5, "Am", .25, pelti=False, huuto="HEP" if not k else None)
        yield K.valmis(2.6)


@ehdokas("tehtava_ysari", -19)
def _():
    """Uusi kenttä alkaa: taputusrulla, hokeman alku ja orkesteri-isku."""
    for k, so in enumerate((["F"], ["Dm"])):
        K = Keikka(138, 120 + k)
        for i in range(4):
            K.soita("taputus", i / 4, H.konetaputus(.45 + .18 * i, i), inhimillinen=0)
        disko(K, 1, so, 3)
        johto(K, 1, pala(HOKEMA, 0, 6) if not k else [(69, 0, 1), (69, 1, 1.5), (72, 3, 1), (72, 4, 1), (71, 5, 1)], "saha", 0 if not k else 1)
        K.soita("isku", 4, H.orkesteri(69))
        K.soita("potku", 4, H.potku(1.2))
        yield K.valmis(2.6)


@ehdokas("tehtava_biisi", -19)
def _():
    """Humpan väliosa HEI-huudon jälkeen ja Rasvanapin lopun rumpufilli."""
    yield hanta(biisi("pihalla", 52.46, 54.70, lasku=.06))
    yield hanta(biisi("rasva", 170.325, 172.5, lasku=.5))


@ehdokas("legenda_humppa", -20)
def _():
    """Hidas letkajenkka: haitari soittaa tunnarin yksin, bändi tulee varovasti mukaan."""
    for k, (sav, so) in enumerate(((pala(TUNNARI, 16, 24), ["G", "E7"]), (pala(TUNNARI, 0, 8), ["Am", "E7"]))):
        K = Keikka(118, 130 + k, svengi=.9)
        humppa(K, 0, so, 2, voima=.75, pah="haitari")
        johto(K, 0, sav, "haitari", pituus=1.02)
        porraus(K, 3.5, .5, 6, .2, .5)
        johto(K, 4, [(69, 0, 3.4), (72, 0, 3.4), (76, 0, 3.4)], "haitari", pituus=1.)
        loppuisku(K, 4, "Am", .9, voima=.6)
        yield K.valmis(4.1, sali=.3)


@ehdokas("legenda_ysari", -20)
def _():
    """Voimaballadi: pianosoinnut, leveä syntikka ja iso virveli."""
    for k, so in enumerate((["F", "G", "Am"], ["Dm", "E", "Am"])):
        K = Keikka(92, 140 + k)
        for i, n in enumerate(so):
            d = (.95, .95, 2.)[i]
            for m in S[n][0]:
                K.soita("laulu", i, H.talopiano(m + 12, d * K.b), 0)
                K.soita("laulu", i + .5, H.talopiano(m + (0 if m > 58 else 12), .4 * K.b, .5), 0) if i < 2 else None
                K.soita("matto", i, H.saha(m, d * K.b, 1., 1800, 1200, .5), 0)
            K.soita("basso", i, H.urkubasso(S[n][1] + 12, d * K.b * .9))
        for m, q in ((77, 0), (76, .5), (74, 1), (72, 1.5), (69, 2)):
            K.soita("laulu2", q, H.saha(m, (.5 if q < 2 else 1.6) * K.b * .9, 1., 4000, 1500, .4), 0)
        K.soita("potku", 0, H.potku())
        K.soita("virveli", 1, H.rumpu("virveli", 1.))
        porraus(K, 1.5, .5, 8)
        K.soita("potku", 2, H.potku(1.2))
        K.soita("pelti", 2, H.rumpu("pelti", 1., 0, 1.6))
        yield K.valmis(3.6, sali=.4)


@ehdokas("legenda_biisi", -20)
def _():
    """Rasvanapin koko loppu: viimeiset tahdit, filli ja loppulyönti."""
    yield hanta(biisi("rasva", 168.04, 173.1, nousu=.02, lasku=.5))


@ehdokas("luku_humppa", -18)
def _():
    """Kapulat laskevat yy-kaa-koo-nee, ja bändi soittaa tunnarin kertosäkeen alun."""
    K = Keikka(156, 150)
    for i in range(4):
        K.soita("kantti", i, H.rumpu("kantti", (.8, .8, .9, 1.)[i]), 3)
    porraus(K, 3.5, .5, 4)
    humppa(K, 4, ["Am", "F", "G"], 4, tupla=True, pah="haitari+urku2")
    johto(K, 4, pala(TUNNARI, 0, 24))
    loppuisku(K, 16, "Am", .6, huuto="HEI")
    johto(K, 16, [(69, 0, 2.4)])
    yield K.valmis(7.2)


@ehdokas("luku_ysari", -18)
def _():
    """Eurodance-intro: suodin aukeaa hokeman alla, taputusrulla ja orkesteri-isku."""
    K = Keikka(138, 160)
    disko(K, 0, ["F", "G", "Am"], 4)
    johto(K, 0, HOKEMA + [(m, s + 16, p) for m, s, p in HOKEMA if s < 7], "saha")
    for i in range(8):
        K.soita("taputus", 11 + i / 8, H.konetaputus(.35 + .1 * i, i), inhimillinen=0)
    x = K.valmis(12 * K.b + .01, sali=.12)
    t = np.arange(len(x)) / len(x)
    fc = 260 * (70 ** np.clip(t / .66, 0, 1))
    x = np.stack([H._pyyhky(x[:, c], fc, 1.1) for c in (0, 1)], 1)
    L = Keikka(138, 161)
    L.soita("isku", 0, H.orkesteri(57))
    L.soita("isku", 0, H.orkesteri(69))
    L.soita("potku", 0, H.potku(1.2))
    L.soita("pelti", 0, H.rumpu("pelti", 1., 1, 1.2))
    y = L.valmis(1.5)
    n = int(12 * K.b * SR)
    out = np.zeros((n + len(y), 2))
    out[:min(len(x), n)] += x[:n]
    out[n:] += y * db(H.lufs(x) + 1.5 - H.lufs(y))
    yield out


@ehdokas("luku_biisi", -18)
def _():
    """Tunnarin viimeisen kertosäkeen loppu lauluineen: säe, pysäytys ja loppusointu."""
    yield hanta(biisi("vaala", 143.78, 149.2, nousu=.01, lasku=.8))


@ehdokas("paiva_humppa", -21)
def _():
    """Haitari haukottelee, sitten bändi herää."""
    K = Keikka(150, 170)
    for m, v in ((52, 1.), (57, .8), (64, .7)):
        x = H.haitari(m, .95, v, palje=.9, liuku=0, hyokkays=.5, tyhjenee=-2.)
        K.soita("solo", 0, x, 0)
    a = 3.
    porraus(K, a - .5, .5, 6)
    humppa(K, a, ["Am"], 4, pah="haitari+urku2")
    johto(K, a, pala(TUNNARI, 0, 8))
    loppuisku(K, a + 4, "Am", .3, pelti=False)
    yield K.valmis(3.4)


@ehdokas("paiva_ysari", -21)
def _():
    """Kelloradio aukeaa kesken Eurodancen: ensin pieni kaiutin, sitten koko soundi."""
    K = Keikka(138, 180)
    disko(K, 0, ["F", "G"], 4)
    johto(K, 0, [x for x in HOKEMA if x[1] < 14], "saha")
    K.soita("isku", 8, H.orkesteri(69))
    K.soita("potku", 8, H.potku(1.2))
    x = K.valmis(4.4)
    r = H.suodin(np.repeat(x.mean(1, keepdims=True), 2, 1), "band", (500, 3400), 3) * 1.6
    s = H.humala(r, .12, 3.)
    n = int(4 * K.b * SR)
    g = np.clip((np.arange(len(x)) - n + 200) / 400, 0, 1)[:, None]
    yield s * (1 - g) * .8 + x * g


@ehdokas("paiva_biisi", -21)
def _():
    """Rasvanapin alkusoitto: bändi virittäytyy ja lähtee."""
    yield hanta(biisi("rasva", 1.285, 4.06, lasku=.05))


# ================================================================ VAROITUKSET
@ehdokas("vaara_humppa", -18)
def _():
    """Kauhuhumppa: urut ja haitari vatkaavat e-f-e-f, basso kipuaa puoliaskelin."""
    for k in range(2):
        K = Keikka(176, 190 + k)
        for i in range(8):
            m = (76, 77)[i % 2] if not k else (69, 68, 69, 75)[i % 4]
            K.soita("laulu", i / 2, H.kotiurku(m, .12, 1., 0.), 0, -.2)
            K.soita("laulu", i / 2, H.haitari(m - 12, .13, 1., hyokkays=.006), 0, .2)
        for i in range(4):
            K.soita("basso", i, H.basso(28 + i, .2))
            K.soita("bassorumpu", i, H.rumpu("bassorumpu", 1., i))
            K.soita("virveli", i + .5, H.rumpu("virveli", .9, i))
        loppuisku(K, 4, "E7", .16, pelti=False)
        yield K.valmis(1.85, sali=.16)


@ehdokas("vaara_ysari", -18)
def _():
    """Rave-hälytys: torvi kahdella sävelellä ja konepotku."""
    for k, (a, b) in enumerate(((69, 65), (64, 70))):
        K = Keikka(144, 200 + k)
        for i in range(4):
            K.soita("laulu", i, H.rave((a, b)[i % 2], .78 * K.b, 1., -4), 0, inhimillinen=0)
            K.soita("potku", i, H.potku(), inhimillinen=0)
            K.soita("konehihat", i + .5, H.konehihat(1., True, i), inhimillinen=0)
        yield K.valmis(1.95, sali=.14)


@ehdokas("vaara_haitari", -18)
def _():
    """Haitarisireeni: poliisiauto, jossa istuu hanuristi."""
    K = Keikka(150, 210)
    t = np.arange(int(1.5 * SR)) / SR
    aalto = lambda t: 3.5 * np.sin(2 * np.pi * 1.45 * t - np.pi / 2)
    for m, v in ((68, 1.), (71, .7), (74, .6)):
        for s, p in ((-.04, -.4), (.09, .4)):
            y = H.naute(H.MS, 0, 21, m, 1.45, lambda t, s=s: aalto(t) + s, .05)
            K.soita("laulu", 0, y * H.vaippa(len(y), .01, .08, 1.36) * 2 * v, 0, p)
    for i in range(4):
        K.soita("virveli", i, H.rumpu("virveli", 1., i))
        K.soita("basso", i, H.basso((33, 34)[i % 2], .2))
    yield K.valmis(1.6, sali=.14)


@ehdokas("aika_humppa", -23)
def _():
    """Kapulat naksuttavat, basso kävelee kohti loppua ja lehmänkello lopettaa."""
    K = Keikka(126, 220, hidastuu=-.045)
    for i in range(10):
        K.soita("kantti", i / 2, H.rumpu("kantti", (1., .6)[i % 2]), 3, (.15, -.15)[i % 2])
        if i % 2 == 0:
            K.soita("basso", i / 2, H.basso((28, 28, 29, 31, 32)[i // 2], .16))
    K.soita("kello", 5, H.rumpu("lehmankello", 1.))
    K.soita("basso", 5, H.basso(33, .2))
    yield K.valmis(2.35, sali=.14)


@ehdokas("aika_ysari", -23)
def _():
    """Rulla tihenee: konehihat, taputukset ja aukeava syntikka, joka katkeaa."""
    K = Keikka(138, 230)
    q, i = 0., 0
    while q < 4:
        d = .5 if q < 2 else (.25 if q < 3 else .125)
        K.soita("konehihat", q, H.konehihat(.6 + .1 * q, False, i), inhimillinen=0)
        K.soita("taputus", q, H.konetaputus(.25 + .15 * q, i), inhimillinen=0)
        q, i = q + d, i + 1
    n = int(4 * K.b * SR)
    t = np.arange(n) / n
    y = sum(stereo(H._saha(H.hz(m) * 2 ** (t * 5 / 12), n, .1 * m), p) for m, p in ((52, -.4), (52.12, .4), (64.05, 0)))
    y = np.stack([H._pyyhky(y[:, c], 300 * 22 ** t, 1.6) for c in (0, 1)], 1) * (t ** 1.2 * np.minimum(1, (1 - t) * 60))[:, None]
    K.soita("laulu2", 0, y, 0)
    yield K.valmis(4 * K.b + .16, sali=.1)


@ehdokas("aika_ranne", -23)
def _():
    """Kasarin digitaalikello ja kiirehtivä hump-pa."""
    K = Keikka(144, 240)
    for i in range(4):
        for j in (0, .22):
            K.soita("laulu", i + j, H.kannykka(95, .05), 0, .1)
        K.soita("basso", i, H.basso((33, 28)[i % 2], .14))
        K.soita("kantti", i + .5, H.rumpu("kantti", .9))
        for m in S["Am"][0]:
            K.soita("pah", i + .5, H.haitari(m, .08, hyokkays=.005), 0)
    yield K.valmis(1.8, sali=.12)


@ehdokas("huono_olo_humppa", -23)
def _():
    """Hanuristi on juonut liikaa: vire, tempo ja sormet harhailevat."""
    for k in range(2):
        K = Keikka(92, 250 + k, svengi=.6)
        for i, (m, l) in enumerate(((69, .9), (69, -.8), (67, 1.2), (65, -1.1), (64, 1.6)) if not k else ((72, -1.), (71, 1.1), (69, .8), (68, -1.4), (69, 1.8))):
            K.soita("laulu", i * .72 + .06 * (i % 2), H.haitari(m, .46, 1., liuku=l, hyokkays=.04, tyhjenee=.5), 0)
        for i in range(2):
            K.soita("basso", i * 1.5, H.basso((33, 28)[i], .4, liuku=-1.5))
            for m in S[("Am", "E")[i]][0]:
                K.soita("pah", i * 1.5 + .8, H.haitari(m, .22, .8, liuku=.7), 0)
        K.soita("tomi", 3.4, H.rumpu("tomi_ala", .6, 0, .5))
        yield H.humala(K.valmis(2.6, sali=.25), .8, .8)


@ehdokas("huono_olo_ysari", -23)
def _():
    """Velttu happobasso: suodin keinuu ja vire valuu."""
    n = int(2.3 * SR)
    t = np.arange(n) / SR
    f = H.hz(45) * 2 ** ((-3 * (t / 2.3) ** 1.5 + .7 * np.sin(2 * np.pi * 1.1 * t)) / 12)
    y = sum(stereo(H._saha(f * d, n, d), p) for d, p in ((1., 0), (1.007, -.7), (.993, .7), (.5, 0)))
    fc = 420 + 2600 * (.5 - .5 * np.cos(2 * np.pi * 1.6 * t)) * np.exp(-t / 1.6) + 120
    y = np.stack([H._pyyhky(y[:, c], fc * (1.06 if c else 1), 4.) for c in (0, 1)], 1)
    yield H.saro(y * .3, 1.5) * H.vaippa(n, .05, .5, 1.75)[:, None]


@ehdokas("huono_olo_biisi", -23)
def _():
    """Tunnari kuuluu tynnyrin läpi ja huojuu."""
    for n, a in (("vaala", 52.50), ("pihalla", 43.53)):
        x = H.humala(biisi(n, a, a + 2.6, nousu=.15, lasku=.6), 1.5, .85)
        t = np.arange(len(x)) / len(x)
        yield np.stack([H._pyyhky(x[:, c], 2600 * .22 ** t, 1.) for c in (0, 1)], 1)


# ================================================================ KÄYTTÖLIITTYMÄ
def ui(x, kesto, loppu=.02, sali=.0):
    """Lyhyt kuiva naksu: rajataan ja häivytetään."""
    x = stereo(x)[:int(kesto * SR)].copy()
    n = min(len(x), int(loppu * SR))
    x[-n:] *= np.linspace(1, 0, n)[:, None]
    return hanta(x, sali)[:len(x) + int(.12 * SR)] if sali else np.concatenate([x, np.zeros((int(.02 * SR), 2))])


@ehdokas("liike_humppa", -34)
def _():
    """Rumpukapula virvelin kanttiin."""
    for i, v in enumerate((0, 1.2, -1.)):
        yield ui(H.rumpu("kantti", 1., 0, .03, v), .06)


@ehdokas("liike_ysari", -34)
def _():
    """Konehihat."""
    for i in range(3):
        yield ui(H.konehihat(1., False, i * 3), .05)


@ehdokas("liike_urku", -34)
def _():
    """Kotiurkujen kosketin: naksu ja häivähdys säveltä."""
    for m in (69, 72, 71):
        yield ui(H.kotiurku(m, .022, 1., 0.), .06)


@ehdokas("valinta_humppa", -26)
def _():
    """Hump-pa: basso ja haitarin sointu."""
    for n, m in (("Am", 0), ("C", 0), ("F", 0)):
        K = Keikka(150, 300)
        K.soita("basso", 0, H.basso(S[n][1], .075), inhimillinen=0)
        K.soita("bassorumpu", 0, H.rumpu("bassorumpu", .8, 0, .12), inhimillinen=0)
        for s in S[n][0]:
            K.soita("laulu", .26, H.haitari(s + 12, .075, hyokkays=.004), 0, inhimillinen=0)
        K.soita("virveli", .26, H.rumpu("virveli_pehmea", .7, 0, .12), inhimillinen=0)
        yield K.valmis(.36, sali=.1)


@ehdokas("valinta_ysari", -26)
def _():
    """Housepianon isku ja potku."""
    for n in ("Am", "C", "F"):
        K = Keikka(150, 310)
        for s in S[n][0]:
            K.soita("laulu", 0, H.talopiano(s + 12, .11), inhimillinen=0)
        K.soita("potku", 0, H.potku(1., .16), inhimillinen=0)
        K.soita("konehihat", 0, H.konehihat(), inhimillinen=0)
        yield K.valmis(.3, sali=.1)


@ehdokas("valinta_rummut", -26)
def _():
    """Kapula ja lehmänkello."""
    for i, v in enumerate((0, 1., -1.)):
        K = Keikka(150, 320)
        K.soita("kantti", 0, H.rumpu("kantti", 1., 0, .05, v), 4, inhimillinen=0)
        K.soita("kello", .15, H.rumpu("lehmankello", 1., 0, .12, v), 0, inhimillinen=0)
        yield K.valmis(.3, sali=.1)


@ehdokas("puhe_humppa", -30)
def _():
    """Haitarin lyhyt tuhahdus, sävel vaihtelee."""
    for m in (57, 60, 59, 64):
        yield ui(H.haitari(m, .05, hyokkays=.006), .1, .03)


@ehdokas("puhe_ysari", -30)
def _():
    """Urkubasson napsu."""
    for m in (57, 60, 59, 64):
        yield ui(H.urkubasso(m, .035), .07, .02)


@ehdokas("puhe_basso", -30)
def _():
    """Vaimennettu bassokitara."""
    for m in (52, 55, 54, 57):
        yield ui(H.basso(m, .05), .1, .03)


@ehdokas("poiminta_humppa", -26)
def _():
    """Pikku hump-pa: kapula ja urkujen sointu."""
    for n in ("Am", "C", "G"):
        K = Keikka(150, 330)
        K.soita("basso", 0, H.basso(S[n][1] + 12, .05), inhimillinen=0)
        K.soita("kantti", 0, H.rumpu("kantti"), 0, inhimillinen=0)
        for s in S[n][0]:
            K.soita("laulu", .2, H.kotiurku(s + 12, .06, 1., 0.), 0, inhimillinen=0)
        yield K.valmis(.28, sali=.08)


@ehdokas("poiminta_ysari", -26)
def _():
    """Syntikan nappaus: kaksi nopeaa iskua ja hihat."""
    for m in (69, 72, 67):
        K = Keikka(150, 340)
        K.soita("laulu", 0, H.saha(m, .03), inhimillinen=0)
        K.soita("laulu", .16, H.saha(m, .06), inhimillinen=0)
        K.soita("konehihat", .16, H.konehihat(), 3, inhimillinen=0)
        K.soita("basso", 0, H.urkubasso(m - 24, .04), inhimillinen=0)
        yield K.valmis(.24, sali=.06)


@ehdokas("poiminta_kello", -26)
def _():
    """Lehmänkello ja virvelin hipaisu."""
    for v in (0, 2, -2):
        K = Keikka(150, 350)
        K.soita("kello", 0, H.rumpu("lehmankello", 1., 0, .1, v), inhimillinen=0)
        K.soita("virveli", 0, H.rumpu("virveli_pehmea", .5, 0, .06), -2, inhimillinen=0)
        yield K.valmis(.24, sali=.08)


@ehdokas("viesti_humppa", -26)
def _():
    """Kaksi kuivaa haitarisointua: pah-pah."""
    for n in ("Am", "F"):
        K = Keikka(150, 360)
        for q, d in ((0, .055), (.3, .085)):
            for s in S[n][0]:
                K.soita("laulu", q, H.haitari(s + 12, d, hyokkays=.004), 0, inhimillinen=0)
            K.soita("kantti", q, H.rumpu("kantti", .8), 0, inhimillinen=0)
        yield K.valmis(.36, sali=.1)


@ehdokas("viesti_ysari", -26)
def _():
    """Vuoden 1996 kännykkä soittaa tunnarin neljä säveltä."""
    for sav in ((84, 84, 83, 81), (81, 81, 84, 83)):
        x = np.zeros(int(.5 * SR))
        for i, m in enumerate(sav):
            y, a = H.kannykka(m, .062), int(i * .083 * SR)
            x[a:a + len(y)] += y
        yield ui(x, .4)


@ehdokas("viesti_basso", -26)
def _():
    """Basson kaksi säveltä ja kapula."""
    for a, b in ((33, 40), (36, 43)):
        K = Keikka(150, 370)
        K.soita("laulu", 0, H.basso(a + 12, .07), inhimillinen=0)
        K.soita("laulu", .28, H.basso(b + 12, .1), inhimillinen=0)
        K.soita("kantti", .28, H.rumpu("kantti"), 2, inhimillinen=0)
        yield K.valmis(.36, sali=.08)


@ehdokas("mittari_humppa", -27)
def _():
    """Basso liukuu ylös, basso liukuu alas."""
    for s in (5, -5):
        K = Keikka(150, 380)
        K.soita("laulu", 0, H.basso(50 if s > 0 else 57, .17, valuu=s), inhimillinen=0)
        K.soita("kantti", 0, H.rumpu("kantti", .7), inhimillinen=0)
        yield K.valmis(.32, sali=.06)


@ehdokas("mittari_ysari", -27)
def _():
    """Syntikka aukeaa tai sulkeutuu."""
    for s in (1, -1):
        n = int(.2 * SR)
        t = np.arange(n) / n
        y = sum(stereo(H._saha(H.hz(57 + o) * 2 ** (s * 4 * t / 12), n, .3 * i), p) for i, (o, p) in enumerate(((0, 0), (.1, -.7), (-.1, .7))))
        fc = 500 * 9 ** (t if s > 0 else 1 - t)
        yield ui(np.stack([H._pyyhky(y[:, c], fc, 1.4) for c in (0, 1)], 1) * .3 * H.vaippa(n, .003, .05, .15)[:, None], .2)


@ehdokas("mittari_haitari", -27)
def _():
    """Haitari vetää ilmaa sisään tai puhaltaa ulos."""
    for a, b in ((64, 69), (64, 59)):
        K = Keikka(150, 390)
        for q, m, d in ((0, a, .05), (.2, b, .1)):
            K.soita("laulu", q, H.haitari(m, d, hyokkays=.006), 0, inhimillinen=0)
        yield K.valmis(.32, sali=.08)


if __name__ == "__main__":
    main()
