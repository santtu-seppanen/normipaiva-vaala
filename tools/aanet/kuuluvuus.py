# Kuuluvatko välianimaation repliikit pelissä: etsii jokaisen repliikin äänen pelin videon äänestä ja kertoo ajan, puheen ja
# muun äänen voimakkuuden sekä puheentunnistuksen virheen pelissä ja puhtaana. Tekotapa: docs/aaninayttely.md.
#
#   tools/testit/aja.sh --video scene cutscenet --cut=sato
#   ffmpeg -i <tuloskansio>/cutscenet.avi -ac 1 -ar 16000 peli.wav
#   ~/voxcpm/bin/python tools/aanet/kuuluvuus.py peli.wav tools/aanet/repliikit/paapeli.json [repliikin alku ...]
#
# KEVYT=1: ilman puheentunnistusta (nopea, ja puhemalli voi olla samaan aikaan käynnissä). "EI SOI" = repliikki ei ole
# tässä videossa. Samuus on 1, kun ääni on täsmälleen sama; alle 0,6 on yleensä päällekkäinen tai väärä osuma.
import json, os, sys

import librosa
import numpy as np
from scipy.signal import fftconvolve, istft, stft

sys.dont_write_bytecode = True
import nayttele as N

SR = 16000
KEVYT = bool(os.environ.get("KEVYT"))


def db(x) -> float:
	return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)


def tunnistin():
	import torch
	from transformers import Wav2Vec2ForCTC, Wav2Vec2Processor
	proc, asr = Wav2Vec2Processor.from_pretrained(N.ASR), Wav2Vec2ForCTC.from_pretrained(N.ASR).eval()

	def kuule(a) -> str:
		with torch.no_grad():
			x = proc(np.asarray(a, dtype=np.float32), sampling_rate=SR, return_tensors="pt").input_values
			return proc.batch_decode(asr(x).logits.argmax(-1))[0]
	return kuule


def main() -> None:
	y, _ = librosa.load(sys.argv[1], sr=SR)
	vain = sys.argv[3:]
	kuule = None if KEVYT else tunnistin()
	for r in json.load(open(sys.argv[2], encoding="utf-8")):
		t = r["teksti"]
		nimi = "%s: %s" % (r["kuka"], t)
		p = os.path.join(N.VOICES, r["kuka"], N.voice_key(t) + ".mp3")
		if vain and not any(t.startswith(x) for x in vain):
			continue
		if not os.path.exists(p):
			print("  EI ÄÄNTÄ | " + nimi)
			continue
		v, _ = librosa.load(p, sr=SR)
		if len(v) > len(y):
			print("  EI SOI | " + nimi)
			continue
		teho = np.maximum(0.0, fftconvolve(y ** 2, np.ones(len(v)), "valid"))
		c = np.abs(fftconvolve(y, v[::-1], "valid")) / np.sqrt(np.maximum(1e-9, teho) * (v ** 2).sum())
		c[teho / len(v) < 1e-6] = 0.0  # hiljaisuus ei ole osuma
		k = int(c.argmax())
		if c[k] < 0.25:
			print("  EI SOI | " + nimi)
			continue
		o = y[k:k + len(v)]
		# Puhe kulkee pelissä väylien suodattimien läpi: sovitetaan jokaiselle taajuudelle oma kerroin, loppu on muuta ääntä.
		_, _, V = stft(v, SR, nperseg=1024)
		_, _, O = stft(o, SR, nperseg=1024)
		H = ((O * V.conj()).sum(1) / ((np.abs(V) ** 2).sum(1) + 1e-9))[:, None]
		puhe, muu = istft(H * V, SR)[1], istft(O - H * V, SR)[1]
		virhe = ""
		if kuule:
			oikea = N.siisti(r.get("puhe", t))
			virhe = ", virhe pelissä %.2f (puhtaana %.2f)" % (N.cer(oikea, N.siisti(kuule(o))), N.cer(oikea, N.siisti(kuule(v))))
		print("%6.1f-%.1f s  puhe %.0f dB, muu %.0f dB, samuus %.2f%s | %s" % (k / SR, (k + len(v)) / SR, db(puhe), db(muu), c[k], virhe, nimi))


if __name__ == "__main__":
	main()
