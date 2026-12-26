#!/usr/bin/env python3
"""Rasvanapin naurut pimeästä (scripts/rasvanappi_game.gd, avaimet nauru_<id>): jokaiselle hahmolle lyhyt tirskahdus ja nauru.

Nauru tehdään samalla puhekoneella ja samoilla malliäänillä kuin repliikit (nayttele.py, docs/aaninayttely.md), jotta hahmon nauru ja
puhe kuuluvat samalta ihmiseltä. Studiokuiva otto viedään pieneen halliin: varhaisia heijastuksia, lyhyt jälkikaiku ja etäisyys.

  P=<venv>/bin/python
  $P tools/aanet/rakenna_nauru.py tee OTOT [id ...]      otot kansioon OTOT/nauru (valmiit ohitetaan)
  $P tools/aanet/rakenna_nauru.py vie OTOT [id ...]      parhaat otot: assets/sounds/nauru_<id>_<0|1>.ogg
Valitun oton voi pakottaa taulukossa VALINTA. Ympäristö kuten nayttele.py:ssä (VOXCPM_MALLI, ASR_MALLI, OTOT).
"""
import json, os, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import nayttele as N

AANET = os.path.join(N.ROOT, "assets", "sounds")
OTOT = int(os.environ.get("OTOT", 8))
MAKASIINI, OLOHUONE = 0.42, 0.26  # jälkikaiun pituus (s, -60 dB)

# id: (malliääni, kaiku, etäisyys m, [(teksti koneelle, ohje, tavoitekesto s) tirskahdus, nauru])
NAURAJAT = {
	"pekka": ("pekka", MAKASIINI, 4.0, [("Hö hö.", "short low grunting chuckle, trying to hold it in", 0.6),
		("Höhöhöhöhö!", "deep hearty belly laugh of a big man, comic, amused", 1.15)]),
	"arto": ("arto", MAKASIINI, 5.5, [("Hmh hmh.", "short quiet amused snort through the nose, mouth closed", 0.6),
		("Heh heh heh heh.", "soft dry polite chuckle, amused", 1.05)]),
	"sinikka": ("sinikka", MAKASIINI, 3.0, [("Hihii!", "quick bright giggle, trying to hold it in", 0.65),
		("Hihihihihii!", "bright hilarious giggling, cannot stop, party mood", 1.2)]),
	"raimo": ("raimo", MAKASIINI, 6.0, [("Heh heh.", "short creaky old man's chuckle", 0.65),
		("Hähähähää!", "creaky cackling laugh of an old man, comic", 1.15)]),
	"helena": ("helena", MAKASIINI, 4.5, [("Pfft! Hah!", "bursts out one short dry laugh, amused at someone's bad luck", 0.65),
		("Hahahahaa!", "loud open merry laugh, laughing at a joke, comic", 1.15)]),
	"katja": ("katja", OLOHUONE, 2.5, [("Heh heh.", "short low dry chuckle", 0.6),
		("Heh heh heh heh!", "low amused throaty chuckle, laughing at a joke", 1.1)]),
	"tero": ("hevari-tero", OLOHUONE, 3.5, [("Hähä.", "short gruff grudging laugh", 0.6),
		("Hähähähä!", "gruff rough mocking laugh, laughing at a friend", 1.1)]),
	"timo": ("sivikki-timo", OLOHUONE, 3.0, [("Hehe.", "short light snicker", 0.6),
		("Hehehehehe!", "light boyish snickering laugh, amused", 1.1)]),
	"sari": ("sari", OLOHUONE, 3.0, [("Tihii!", "tiny quick giggle, hand over the mouth", 0.65),
		("Hihihihihii!", "light bubbly giggling, laughing at a joke, party mood", 1.15)]),
}
KESTOT = [0.8, 1.2]  # enimmäiskesto s: tirskahdus, nauru
VALINTA = {("sinikka", 1): 7}  # (id, versio): otto, joka valittiin käsin koneen valinnan sijaan


def kaiuta(y, sr: int, t60: float, matka: float, siemen: int):
	"""Pieni halli: suora ääni vaimenee ja tummuu matkan mukaan, varhaiset heijastukset ja tummuva jälkikaiku."""
	import numpy as np
	from scipy.signal import butter, fftconvolve, sosfilt
	r = np.random.default_rng(siemen)
	n = int(sr * t60 * 1.1)
	t = np.arange(n) / sr
	hanta = r.standard_normal(n) * np.exp(-6.91 * t / t60) * np.clip(t / 0.012, 0, 1)
	hanta = sosfilt(butter(2, [180, 3800], "bandpass", fs=sr, output="sos"), hanta)
	hanta /= np.sqrt(np.sum(hanta ** 2))
	varhaiset = np.zeros(n)
	for ms, a in ((7, 0.5), (12, -0.42), (17, 0.36), (24, -0.3), (31, 0.24), (43, -0.18)):
		varhaiset[int(sr * ms / 1000 * r.uniform(0.9, 1.1))] += a
	suora = sosfilt(butter(1, max(4200.0, 13000.0 - 1300.0 * matka), "lowpass", fs=sr, output="sos"), y)
	mark = np.concatenate([suora, np.zeros(n)])
	marka = fftconvolve(y, varhaiset * 0.8 + hanta * 0.9)[:len(mark)]
	marka = np.pad(marka, (0, len(mark) - len(marka)))
	return mark + marka * min(1.0, 0.16 * matka)


def purskeet(y, sr: int) -> tuple:
	"""Naurun tavut: voimakkuuden huippujen määrä ja notkojen keskisyvyys (0 = hiljaista tavujen välissä, 1 = tasainen ääni)."""
	import numpy as np
	from scipy.signal import find_peaks
	h = int(0.01 * sr)
	e = np.array([np.sqrt(np.mean(y[i:i + 2 * h] ** 2)) for i in range(0, max(1, len(y) - 2 * h), h)])
	e = np.convolve(e, np.hanning(5) / np.hanning(5).sum(), "same")
	k, _ = find_peaks(e, prominence=e.max() * 0.12, distance=7)
	notkot = [e[i:j].min() / min(e[i], e[j]) for i, j in zip(k, k[1:])]
	return len(k), float(np.mean(notkot)) if notkot else 1.0


def lyhenna(y, sr: int, kesto: float):
	"""Liian pitkä nauru katkaistaan tavujen väliin, lähimpään notkoon ennen enimmäiskestoa."""
	import numpy as np
	if len(y) <= kesto * sr:
		return y
	h = int(0.01 * sr)
	a, b = int(kesto * 0.72 * sr), int(kesto * sr)
	e = [np.sqrt(np.mean(y[i:i + 2 * h] ** 2)) for i in range(a, b, h)]
	y = y[:a + int(np.argmin(e)) * h + h].copy()
	f = int(0.05 * sr)
	y[-f:] *= np.linspace(1, 0, f) ** 1.5
	return y


def arvio(r: dict, teksti: str, tavoite: float, v: int) -> float:
	"""Pienin on paras: lyhennetyssä otossa on selviä tavuja (ha-ha, ei tasaista ääntä), niitä on sopivasti, kuultu teksti on
	naurua (h ja vokaaleja) ja kesto lähellä tavoitetta. Pitkän oton saa katkaista notkoon, lyhyttä ei voi venyttää."""
	import math
	import soundfile as sf
	y, sr = sf.read(r["tiedosto"])
	y = N.rajaa(y, sr, 0.005, 0.04)
	z = lyhenna(y, sr, KESTOT[v])
	n, notko = purskeet(z, sr)
	k = re.sub(r"[^a-zåäö]", "", r["kuultu"].lower())
	vieraat = len(re.sub(r"[haeiouyäöpft]", "", k)) / max(1, len(k)) if k else 0.35
	tavuja = len(re.findall(r"[aeiouyäö]+", teksti.lower())) or 2
	yli = math.log2(max(1.0, len(y) / len(z)))
	return 0.7 * vieraat + 0.1 * abs(n - tavuja) + 0.9 * notko + 0.5 * abs(math.log2(max(0.2, len(z) / sr) / tavoite)) + 0.15 * yli


def tallenna(y, sr: int, nimi: str, t60: float, matka: float, kesto: float) -> None:
	import aanityokalut as T, numpy as np, soundfile as sf
	assert sr == T.SR
	y = lyhenna(N.rajaa(np.asarray(y, dtype=np.float64), sr, 0.005, 0.04), sr, kesto)
	x = kaiuta(y / np.abs(y).max() * 0.5, sr, t60, matka, 1 + sum(map(ord, nimi)))
	raja = np.nonzero(np.abs(x) > np.abs(x).max() * 0.004)[0][-1]  # kaiun häntä pois kuulumattomista (-48 dB)
	x = T.hiipu(x[:raja + 1, None], 0.004, 0.06)
	x, _ = T.sovita(x, -18.0, False)
	p = os.path.join(AANET, nimi + ".ogg")
	sf.write(p, x[:, 0].astype(np.float32), sr, format="OGG", subtype="VORBIS")  # kaikissa ffmpegeissä ei ole libvorbista
	print("  %s %.2f s, naurua %.2f s, M %.1f LUFS, TP %.1f dB" % (nimi, len(x) / sr, len(y) / sr, *T.taso(x)[1:]))


def tee(juuri: str, vain: list) -> None:
	import soundfile as sf
	ulos = os.path.join(juuri, "nauru")
	tulos, k = N.lue_tulos(ulos), N.Kone()
	for id, (malli, _, _, versiot) in NAURAJAT.items():
		if vain and id not in vain:
			continue
		for v, (teksti, ohje, tavoite) in enumerate(versiot):
			for n in range(OTOT):
				if any(r["id"] == id and r["versio"] == v and r["otto"] == n for r in tulos):
					continue
				y = k.puhu(ohje, teksti, 7000 + 100 * list(NAURAJAT).index(id) + 40 * v + n, os.path.join(N.REFS, malli + ".flac"))
				f = os.path.join(ulos, "%s_%d_%d.wav" % (id, v, n))
				sf.write(f, y, k.sr)
				z = N.rajaa(y, k.sr, 0.01, 0.05)
				r = {"id": id, "versio": v, "otto": n, "tiedosto": f, "s": round(len(z) / k.sr, 2), "purskeet": purskeet(z, k.sr)[0], "kuultu": k.kuule(y)}
				r["arvio"] = round(arvio(r, teksti, tavoite, v), 3)
				tulos.append(r)
				json.dump(tulos, open(os.path.join(ulos, "tulos.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
				print("%s %d otto %d arvio %.2f %.2f s tavuja %d | %s | %s" % (id, v, n, r["arvio"], r["s"], r["purskeet"], teksti, r["kuultu"]), flush=True)


def vie(juuri: str, vain: list) -> None:
	import soundfile as sf
	tulos = N.lue_tulos(os.path.join(juuri, "nauru"))
	for id, (_, t60, matka, versiot) in NAURAJAT.items():
		if vain and id not in vain:
			continue
		for v, (teksti, _, tavoite) in enumerate(versiot):
			omat = [r for r in tulos if r["id"] == id and r["versio"] == v]
			p = next(r for r in omat if r["otto"] == VALINTA[(id, v)]) if (id, v) in VALINTA else min(omat, key=lambda r: arvio(r, teksti, tavoite, v))
			print("%s %d otto %d arvio %.2f %.2f s | %s | %s" % (id, v, p["otto"], arvio(p, teksti, tavoite, v), p["s"], teksti, p["kuultu"]))
			tallenna(*sf.read(p["tiedosto"]), "nauru_%s_%d" % (id, v), t60, matka, KESTOT[v])


if __name__ == "__main__":
	{"tee": tee, "vie": vie}[sys.argv[1]](sys.argv[2], sys.argv[3:])
