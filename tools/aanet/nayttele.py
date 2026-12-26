# Välianimaatioiden repliikit näyteltyinä: puhemalli VoxCPM2 (Apache 2.0, OpenBMB). Hahmon ääni tulee malliäänestä
# (tools/aanet/nayttelijat/<ryhmä>.flac) ja näytteleminen rivin englanninkielisestä ohjeesta. Malliäänet on tehty samalla
# mallilla sanallisesta kuvauksesta (roolit.json): ne eivät jäljittele ketään oikeaa ihmistä. Ohje: docs/aaninayttely.md.
#
# Kohtauksen repliikit: tools/aanet/repliikit/<kohtaus>.json = lista rivejä {"kuka": ääniryhmä, "teksti": pelin repliikki
# täsmälleen, "ohje": puhetapa englanniksi, "puhe": teksti puhemallille, jos se poikkeaa (isot kirjaimet, lyhenteet, numerot),
# "otto": käsin valittu otto}. Jokaisesta rivistä tehdään 3-5 ottoa, ja suomen puheentunnistus valitsee selvimmän.
#
# Asennus (kerran, erillinen ympäristö, ei pelin mukana; torch 2.16 on liian uusi paketille):
#   python3.13 -m venv ~/voxcpm && ~/voxcpm/bin/pip install voxcpm "torch==2.11.*" "torchaudio==2.11.*" soundfile librosa scipy
#   mallit Hugging Facesta: openbmb/VoxCPM2 (5 Gt) ja jonatasgrosman/wav2vec2-large-xlsr-53-finnish (1,3 Gt);
#   muualla olevat: VOXCPM_MALLI=<kansio> ASR_MALLI=<kansio>
# Käyttö (P = ~/voxcpm/bin/python):
#   $P tools/aanet/nayttele.py roolit OTOT [ryhmä ...]     malliäänen ehdokkaat kansioon OTOT/roolit
#   $P tools/aanet/nayttele.py tee OTOT kohtaus [...]      otot kansioon OTOT/<kohtaus>/ ja tulos.json (valmiit ohitetaan)
#     OTOT=10 tekee vaikeille riveille lisää ottoja (lyhyet repliikit onnistuvat harvemmin), RIITTAA=0.12 vain epäselvimmille
#   $P tools/aanet/nayttele.py vie OTOT kohtaus [...]      parhaat otot peliin: assets/aanet/<ryhmä>/ ja hakemisto.json
#   $P tools/aanet/nayttele.py puuttuu [kohtaus ...]       rivit, joilta ääni puuttuu pelistä
# Uudet äänet kuunnellaan ennen vientiä mainiin (docs/aanet.md). Viennin jälkeen `godot --headless --import`.
import hashlib, json, math, os, re, subprocess, sys, tempfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
VOICES = os.path.join(ROOT, "assets", "aanet")
REFS = os.path.join(ROOT, "tools", "aanet", "nayttelijat")
LISTAT = os.path.join(ROOT, "tools", "aanet", "repliikit")
ROOLIT = os.path.join(ROOT, "tools", "aanet", "roolit.json")
VOX = os.environ.get("VOXCPM_MALLI", "openbmb/VoxCPM2")
ASR = os.environ.get("ASR_MALLI", "jonatasgrosman/wav2vec2-large-xlsr-53-finnish")
LUFS = -21.0  # sama taso kuin muilla puheilla (docs/aanet.md)
OTOT, OTOT_MIN, RIITTAA = int(os.environ.get("OTOT", 5)), 3, float(os.environ.get("RIITTAA", 0.05))  # enintään, vähintään ja merkkivirheiden osuus, jolla lisää ottoja ei tarvita


def voice_key(text: str) -> str:
	return hashlib.sha1(text.strip().encode("utf-8")).hexdigest()[:12]


def lista(kohtaus: str) -> list:
	return json.load(open(os.path.join(LISTAT, kohtaus + ".json"), encoding="utf-8"))


def siisti(s: str) -> str:
	return re.sub(r"[^a-zåäö]", "", re.sub(r"\[[a-z ]+\]", "", s.lower()))


def cer(a: str, b: str) -> float:
	d = list(range(len(b) + 1))
	for i, x in enumerate(a, 1):
		p = d[:]
		d[0] = i
		for j, z in enumerate(b, 1):
			d[j] = min(p[j] + 1, d[j - 1] + 1, p[j - 1] + (x != z))
	return d[-1] / max(1, len(a))


def rajaa(y, sr: int, alku=0.04, loppu=0.14):
	"""Hiljaisuus pois alusta ja lopusta (raja 38 dB huipun alla), reunoihin lyhyt häivytys."""
	import numpy as np
	n = int(0.02 * sr)
	r = np.array([np.sqrt(np.mean(y[i:i + n] ** 2)) for i in range(0, max(1, len(y) - n), n)])
	k = np.nonzero(r > r.max() * 0.0126)[0]
	y = y[max(0, k[0] * n - int(alku * sr)):min(len(y), (k[-1] + 1) * n + int(loppu * sr))].copy()
	f = min(int(0.015 * sr), len(y) // 2)
	y[:f] *= np.linspace(0, 1, f)
	y[-f:] *= np.linspace(1, 0, f)
	return y


def vie_mp3(y, sr: int, dst: str) -> None:
	"""Rajaus, taso -21 LUFS ja mp3 (mono 44,1 kHz, 96 kbit/s)."""
	import numpy as np, soundfile as sf
	w = os.path.join(tempfile.mkdtemp(), "a.wav")
	y = rajaa(np.asarray(y, dtype=np.float64), sr)
	sf.write(w, np.concatenate([y, np.zeros(sr // 2)]), sr)  # lyhyt repliikki tarvitsee hännän, jotta mittaus ehtii
	e = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", w, "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
	y = y * 10 ** ((LUFS - float(re.findall(r"I:\s+(-?[\d.]+) LUFS", e)[-1])) / 20)
	yli = np.abs(y) > 0.7
	y[yli] = np.sign(y[yli]) * (0.7 + 0.17 * np.tanh((np.abs(y[yli]) - 0.7) / 0.17))  # pehmeä raja, huippu alle -1,2 dB
	sf.write(w, y, sr)
	os.makedirs(os.path.dirname(dst), exist_ok=True)
	subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w, "-ar", "44100", "-ac", "1", "-c:a", "libmp3lame", "-b:a", "96k", dst], check=True)


class Kone:
	"""Puhemalli ja puheentunnistus: yksi kerrallaan koneessa (malli vie noin 10 Gt muistia)."""
	def __init__(self):
		import torch
		from transformers import Wav2Vec2ForCTC, Wav2Vec2Processor
		from voxcpm import VoxCPM
		self.torch = torch
		self.m = VoxCPM.from_pretrained(VOX, load_denoiser=False, optimize=False)
		self.sr = self.m.tts_model.sample_rate
		self.proc, self.asr = Wav2Vec2Processor.from_pretrained(ASR), Wav2Vec2ForCTC.from_pretrained(ASR).eval()

	def puhu(self, ohje: str, teksti: str, siemen: int, ref=None):
		import numpy as np
		self.torch.manual_seed(siemen)
		np.random.seed(siemen)
		kw = {"reference_wav_path": ref} if ref else {}
		return np.asarray(self.m.generate(text="(%s)%s" % (ohje, teksti), cfg_value=2.0, inference_timesteps=10, **kw), dtype=np.float32).squeeze()

	def kuule(self, y) -> str:
		import librosa
		with self.torch.no_grad():
			ids = self.asr(self.proc(librosa.resample(y, orig_sr=self.sr, target_sr=16000), sampling_rate=16000, return_tensors="pt").input_values).logits.argmax(-1)
		return self.proc.batch_decode(ids)[0]


def pisteet(r: dict) -> float:
	"""Pienin on paras: merkkivirheet ja pieni sakko, jos kesto on kaukana luonnollisesta (13 merkkiä sekunnissa)."""
	return r["cer"] + 0.03 * abs(math.log2(max(0.3, r["s"]) / max(1.0, len(siisti(r["teksti"])) / 12.0)))


def tee_rivi(k: Kone, ulos: str, tulos: list, nimi: str, ohje: str, puhe: str, teksti: str, ref, siemen: int, otot=OTOT) -> None:
	import soundfile as sf
	for n in range(otot):
		omat = [r for r in tulos if r["nimi"] == nimi]
		if any(r["otto"] == n for r in omat):
			continue
		if len(omat) >= OTOT_MIN and min(r["cer"] for r in omat) <= RIITTAA:
			break
		y = k.puhu(ohje, puhe, siemen + n, ref)
		f = os.path.join(ulos, "%s_%d.wav" % (nimi, n))
		sf.write(f, y, k.sr)
		h = k.kuule(y)
		tulos.append({"nimi": nimi, "otto": n, "tiedosto": f, "cer": round(cer(siisti(puhe), siisti(h)), 3), "s": round(len(y) / k.sr, 2), "teksti": teksti, "kuultu": h})
		json.dump(tulos, open(os.path.join(ulos, "tulos.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
		print("%s otto %d virhe %.2f %.1f s | %s | %s" % (nimi, n, tulos[-1]["cer"], tulos[-1]["s"], teksti, h), flush=True)


def lue_tulos(ulos: str) -> list:
	os.makedirs(ulos, exist_ok=True)
	p = os.path.join(ulos, "tulos.json")
	return json.load(open(p, encoding="utf-8")) if os.path.exists(p) else []


def main() -> None:
	komento, loput = sys.argv[1], sys.argv[2:]
	if komento == "puuttuu":
		for ko in loput or sorted(f[:-5] for f in os.listdir(LISTAT) if f.endswith(".json")):
			for r in lista(ko):
				if not os.path.exists(os.path.join(VOICES, r["kuka"], voice_key(r["teksti"]) + ".mp3")):
					print("%s %s: %s" % (ko, r["kuka"], r["teksti"]))
		return
	juuri, loput = loput[0], loput[1:]
	if komento == "roolit":
		k, ulos = Kone(), os.path.join(juuri, "roolit")
		tulos = lue_tulos(ulos)
		for nimi, r in json.load(open(ROOLIT, encoding="utf-8")).items():
			if (loput and nimi in loput) or (not loput and not os.path.exists(os.path.join(REFS, nimi + ".flac"))):
				tee_rivi(k, ulos, tulos, nimi, r["kuvaus"], r["naytelause"], r["naytelause"], None, r.get("siemen", 1000), 4)
	elif komento == "tee":
		k = Kone()
		for ko in loput:
			ulos = os.path.join(juuri, ko)
			tulos = lue_tulos(ulos)
			for r in lista(ko):
				avain = voice_key(r["teksti"])
				tee_rivi(k, ulos, tulos, "%s_%s" % (r["kuka"], avain), r["ohje"], r.get("puhe", r["teksti"]), r["teksti"],
					os.path.join(REFS, r["kuka"] + ".flac"), int(avain[:6], 16) % 100000)
	elif komento == "vie":
		import soundfile as sf
		ip = os.path.join(VOICES, "hakemisto.json")
		idx = json.load(open(ip, encoding="utf-8"))
		for ko in loput:
			tulos = lue_tulos(os.path.join(juuri, ko))
			for r in lista(ko):
				avain = voice_key(r["teksti"])
				omat = [x for x in tulos if x["nimi"] == "%s_%s" % (r["kuka"], avain)]
				if not omat:
					print("EI OTTOJA %s %s: %s" % (ko, r["kuka"], r["teksti"]))
					continue
				p = min(omat, key=pisteet) if "otto" not in r else next(x for x in omat if x["otto"] == r["otto"])
				vie_mp3(*sf.read(p["tiedosto"]), os.path.join(VOICES, r["kuka"], avain + ".mp3"))
				idx["%s/%s" % (r["kuka"], avain)] = r["teksti"]
				print("%s %s otto %d virhe %.2f %.1f s | %s%s" % (ko, r["kuka"], p["otto"], p["cer"], p["s"], r["teksti"], "  <- KUULTU: " + p["kuultu"] if p["cer"] > 0.15 else ""))
		json.dump(idx, open(ip, "w", encoding="utf-8"), ensure_ascii=False, indent="\t", sort_keys=True)


if __name__ == "__main__":
	main()
