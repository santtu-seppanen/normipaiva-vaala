"""Paltaniemen kuvakirkon aidot maalaukset (Emanuel Granberg) valokuvista tekstuureiksi: assets/paltaniemi/maalaukset/*.jpg.

Käyttö: python3 tools/kuvakirkko_kuvat.py <kuvakansio> [työkansio]
Kuvakansiossa on Museoviraston valokuvat (CC BY 4.0, finna.fi, isoin koko) nimellä <NN>.jpg; numerot ja tunnisteet taulukossa LAHTEET.
Tarvitsee cc:n ja ffmpegin, ei Python-kirjastoja. Joka kuva suoristetaan (homografia), valkoinen lauta normalisoidaan ykköseksi ja tausta
rajataan pois (tools/kuvakirkko_kuvat.c): tulos on maalin heijastavuus valkoiseen lautaan nähden, joten peli kertoo sillä seinän lautapinnan
(shaders/seinamaalaus.gdshader). Viimeinen tuomio yhdistää kaksi kuvaa: terävyys vuoden 2001 ja tasainen valo vuoden 1981 kuvasta.
"""
import math, os, subprocess as sp, sys

# numero: (Finnan tunniste, kuvaaja, vuosi)
LAHTEET = {
    '08': ('museovirasto.5BF5C16481D99B838DB1C69A6ECD79E7', 'Erkki Härö', 1981),
    '11': ('museovirasto.141bd362-61fe-4e08-b68e-6a7238b24125', 'Martti Jokinen', 2001),
    '19': ('museovirasto.4AC513BD2927856CC3743E6F21C06E04', 'Marja-Terttu Knapas', 1974),
    '22': ('museovirasto.343DC713EB49D01F2CC88BB066C583D6', 'Marja-Terttu Knapas', 1974),
    '23': ('museovirasto.200C3E3AC8E0484665A0C3C14F6EFCFE', 'Marja-Terttu Knapas', 1974),
    '25': ('museovirasto.B5DCCA4D2B3EC0CACA15C4EB9CE782DE', 'Marja-Terttu Knapas', 1974),
    '28': ('museovirasto.362FD3D0743E834E486D19E6369D71F2', 'Marja-Terttu Knapas', 1974),
    '31': ('museovirasto.9B68DAA3DFEF7EFF56F91A3215A6750C', 'Marja-Terttu Knapas', 1974),
    '36': ('museovirasto.2BC81DF01CA113D64FE0934B609AB1DA', 'Marja-Terttu Knapas', 1974),
    '40': ('museovirasto.D05D4E2ADB947C5DE64CBA8920E6327D', 'Marja-Terttu Knapas', 1974),
    '41': ('museovirasto.DDA2B812DDEAA9CBEB53EFE4D2D4BBB5', 'Marja-Terttu Knapas', 1974),
    '42': ('museovirasto.E2C2EC43AAF4DEEE20B04A574057C9B6', 'Marja-Terttu Knapas', 1974),
    '43': ('museovirasto.9cd8f295-d8f9-4973-8a64-d11272b40401', 'Martti Jokinen', 2001),
    '47': ('museovirasto.C114E1D48D96713771074EBAA6330C46', 'Marja-Terttu Knapas', 1974),
    '48': ('museovirasto.C506AAF74F006F429043D803D6F0FEA9', 'Marja-Terttu Knapas', 1974),
}
# Holvin soikiot: kuva, x0, x1, yläreuna, alareuna vasemmalla ja oikealla (px, kuvan leveys 640 tai 427)
SOIKIOT = {
    'paratiisi': ('28', 0, 423, 75, 452, 444),
    'lankeemus': ('41', 0, 418, 95, 485, 469),
    'karkotus': ('40', 0, 422, 62, 440, 431),
    'jaakob': ('48', 0, 418, 62, 452, 450),
    'pensas': ('36', 0, 418, 62, 454, 447),
    'vedenpaisumus': ('42', 0, 421, 58, 412, 409),
    'kukko': ('23', 0, 411, 100, 485, 479),
}
# Evankelistat: vinoneliö, jonka alakärki kapenee nimikenttään (reunapisteet, px)
EVANKELISTAT = {
    'luukas': ('47', [(264, 4), (426, 205), (426, 222), (345, 330), (300, 400), (277, 460), (268, 508), (158, 508), (155, 440), (120, 370), (70, 290), (5, 216), (5, 205)]),
    'markus': ('31', [(166, 4), (413, 215), (413, 232), (340, 320), (300, 380), (280, 440), (262, 520), (250, 573), (198, 573), (190, 520), (165, 420), (120, 320), (60, 240), (12, 200)]),
    'johannes': ('19', [(180, 12), (417, 228), (417, 245), (355, 340), (318, 420), (296, 500), (288, 560), (280, 600), (222, 600), (215, 530), (190, 430), (140, 330), (70, 250), (2, 193)]),
    'matteus': ('25', [(215, 0), (410, 168), (410, 176), (330, 290), (290, 365), (270, 430), (263, 468), (176, 468), (160, 410), (110, 320), (50, 262), (2, 230)]),
}


def homografia(q):
    A = []
    for i, (u, v) in enumerate([(0, 0), (1, 0), (1, 1), (0, 1)]):
        x, y = q[2 * i], q[2 * i + 1]
        A += [[u, v, 1, 0, 0, 0, -u * x, -v * x, x], [0, 0, 0, u, v, 1, -u * y, -v * y, y]]
    for i in range(8):
        p = max(range(i, 8), key=lambda r: abs(A[r][i]))
        A[i], A[p] = A[p], A[i]
        for r in range(8):
            if r != i:
                k = A[r][i] / A[i][i]
                A[r] = [a - k * b for a, b in zip(A[r], A[i])]
    return [A[i][8] / A[i][i] for i in range(8)]


def alue(q, u0, v0, u1, v1):
    """Nelikulmion q (TL TR BR BL) homografian laajennetun alueen kulmat."""
    h = homografia(q)
    out = []
    for u, v in [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]:
        d = h[6] * u + h[7] * v + 1
        out += [(h[0] * u + h[1] * v + h[2]) / d, (h[3] * u + h[4] * v + h[5]) / d]
    return out


def main():
    lahde, tyo = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2] if len(sys.argv) > 2 else 'kuvakirkko_tyo')
    juuri = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ulos = os.path.join(juuri, 'assets', 'paltaniemi', 'maalaukset')
    os.makedirs(tyo, exist_ok=True)
    os.makedirs(ulos, exist_ok=True)
    ohjelma = os.path.join(tyo, 'kuvat')
    sp.run(['cc', '-O3', '-ffast-math', '-o', ohjelma, os.path.join(juuri, 'tools', 'kuvakirkko_kuvat.c'), '-lm'], check=True)
    for k in LAHTEET:
        sp.run(['ffmpeg', '-v', 'error', '-y', '-i', f'{lahde}/{k}.jpg', '-pix_fmt', 'rgb24', f'{tyo}/{k}.ppm'], check=True)

    def tee(nimi, kuva, w, h, q, *muut, suodin='null'):
        muut = [m.replace('valo=', f'valo={tyo}/') for m in muut]
        sp.run([ohjelma, f'{tyo}/{kuva}.ppm', f'{tyo}/{nimi}.ppm', str(int(w)), str(int(h)), *map(str, q), *muut], check=True, stdout=sp.DEVNULL)
        sp.run(['ffmpeg', '-v', 'error', '-y', '-i', f'{tyo}/{nimi}.ppm', '-vf', suodin, '-q:v', '3', '-pix_fmt', 'yuvj444p', f'{ulos}/{nimi}.jpg'], check=True)
        print(nimi, int(w), int(h))

    maski = lambda p: 'maski=' + ','.join('%.4f,%.4f' % c for c in p)
    for n, (k, x0, x1, y, bl, br) in SOIKIOT.items():
        reuna = [(0.015, 0), (0.985, 0), (0.985, 0.995), (0.015, 0.995)]
        if n == 'paratiisi':  # oikeassa yläkulmassa näkyy viereinen maalaus
            reuna = [(0.015, 0), (0.55, 0), (0.99, 0.62), (0.985, 0.995), (0.015, 0.995)]
        tee(n, k, (x1 - x0) * 2, (bl - y) * 2, [x0, y, x1, y + br - bl, x1, br, x0, bl], maski(reuna), 'reuna=16',
            *(['kirkasta=0.352,0.290,0.075,0.075,0.72'] if n == 'kukko' else []))  # kukko tummassa huoneessa näkyviin
    for n, (k, p) in EVANKELISTAT.items():
        w, h = min(427, max(a for a, b in p) + 1), max(b for a, b in p) + 1
        tee(n, k, w * 2, h * 2, [0, 0, w, 0, w, h, 0, h], maski([(a / w, b / h) for a, b in p]), 'reuna=5')
    # Lakimedaljonki: vinosti kuvattu ympyrä on ellipsi (kohina 1900 px leveässä kuvassa): affiininen kuvaus takaisin ympyräksi
    c, sx, sy, sxy, f, d = (925, 590), 463., 328., 4630., 3000 / 1900, (1.0, -0.60)  # d = lautojen suunta kuvassa
    l11 = sx
    l21 = sxy / sx
    l22 = math.sqrt(sy * sy - l21 * l21)
    a = math.atan2((d[1] - l21 * d[0] / l11) / l22, d[0] / l11)
    R = 1.09
    q = []
    for u, v in [(-R, -R), (R, -R), (R, R), (-R, R)]:
        x, y = u * math.cos(a) - v * math.sin(a), u * math.sin(a) + v * math.cos(a)
        q += [(c[0] + l11 * x) * f, (c[1] + l21 * x + l22 * y) * f]
    r = 0.5 * 1.035 / R
    tee('medaljonki', '43', 1500, 1500, q, maski([(0.5 + r * math.cos(t * math.tau / 48), 0.5 + r * math.sin(t * math.tau / 48)) for t in range(48)]),
        'reuna=10', 'poista=0.452,0.556,0.13,0.87,0.007')  # kruunun naru pois
    # Viimeinen tuomio: kehyksen kulmat kummassakin kuvassa, alue kehyksen yli petoon asti
    al = (-0.03, -0.24, 1.03, 1.40)
    qa = alue([x * 2024 / 1300 for x in (175, 462, 1197, 310, 1183, 1083, 125, 1100)], *al)
    qb = alue([x / 3 for x in (283, 207, 1388, 283, 1437, 970, 248, 952)], *al)
    kehys = [(46, 1445), (73, 293), (250, 205), (430, 142), (590, 120), (1300, 120), (1450, 140), (1897, 288), (1892, 1445)]
    peto = [(822, 1400), (822, 1450), (850, 1540), (925, 1640), (935, 1750), (990, 1765), (1135, 1762), (1190, 1695), (1340, 1690), (1405, 1640), (1440, 1570), (1435, 1400)]
    tee('tuomio', '11', 2000, 1958, qa, 'valo=08.ppm,' + ','.join(map(str, qb)), *[maski([(x / 1945, y / 1904) for x, y in p]) for p in (kehys, peto)],
        'reuna=6', 'tumma=0.74', suodin='nlmeans=s=5:p=7:r=13,unsharp=5:5:0.5')
    # Alttaritaulu kankaalla: vain suoristus ja vaalennus
    tee('ehtoollinen', '22', 1000, 860, [x / 2 for x in (126, 101, 744, 101, 755, 636, 112, 635)], 'valko=0', suodin='eq=gamma=1.25:contrast=1.05,unsharp=5:5:0.4')


main()
