"""Kasettibiisien sävellys ACE-Music V1 Flashin kielimallilla suorittimella (LUEMINUT.md): suunnitelma, nuotit ja musiikkitokenit.

Monta biisiä lasketaan samassa erässä: muistikaista on pullonkaula, joten kymmenen biisiä vie saman ajan kuin yksi. Mallin oma
suoritinversio (lm_transformers.py) antaa välimuistin väärällä nimellä (cache, ei past_key_values) ja unohtaa joka askeleella
edelliset tokenit, joten laskenta on tässä omana versiona (--tarkista vertaa välimuistia koko jonon laskentaan)."""
import textwrap, argparse, json, sys, time
from pathlib import Path
import torch
from transformers import DynamicCache
from transformers.cache_utils import DynamicLayer
import nopea  # noqa: F401  nopea tilapäivitys
from acemusic.lm import contract
from acemusic.lm.stages import LMStages, Paused
from acemusic.options import validate_options
from acemusic.backend.pytorch import lm_transformers as L


def boundary_forward(self, hidden_states, position_embeddings, attention_mask=None, position_ids=None, **kw):
    """Alkuperäinen kuten lm_transformers.Boundary, mutta välimuisti kulkee nimellä past_key_values ja paikat riveittäin."""
    loop = self.loop
    if self.first:
        loop.write = (hidden_states @ loop.projection.T) * loop.scale
        state = loop.initial_state[position_ids].to(hidden_states.dtype)
    else:
        state = hidden_states
    return self.layer(L.inject(state, loop.decay, loop.write, loop.ortho_eps), position_embeddings=position_embeddings,
                      attention_mask=attention_mask, position_ids=position_ids, **kw)


L.Boundary.forward = boundary_forward


class Varattu(DynamicLayer):
    """Avaimet ja arvot valmiiksi varatussa taulukossa: ei kopiota joka askeleella."""
    def __init__(self, keys, values, tila):
        super().__init__()
        b, h, n, d = keys.shape
        self.k = torch.zeros(b, h, n + tila, d, dtype=keys.dtype); self.v = torch.zeros_like(self.k)
        self.k[:, :, :n] = keys; self.v[:, :, :n] = values
        self.n, self.is_initialized, self.dtype, self.device = n, True, keys.dtype, keys.device
        self.keys, self.values = self.k[:, :, :n], self.v[:, :, :n]
    def update(self, key_states, value_states, *a, **kw):
        m = key_states.shape[-2]
        self.k[:, :, self.n:self.n + m] = key_states; self.v[:, :, self.n:self.n + m] = value_states
        self.n += m
        self.keys, self.values = self.k[:, :, :self.n], self.v[:, :, :self.n]
        return self.keys, self.values
    def valitse(self, rivit):
        self.k, self.v = self.k[rivit], self.v[rivit]
        self.keys, self.values = self.k[:, :, :self.n], self.v[:, :, :self.n]


class EraLM(L.AceMusicFlashTransformersLM):
    max_batch = 64

    def sample(self, state, *, seed, limit, cancel, emit):
        return self.rows.group.decode(dict(stage=state["stage"], sampling=self.sampling[state["stage"]], state=state,
                                           seed=seed, limit=limit, emit=emit))

    def eteen(self, ids, cache, pos, mask=None):
        h = self.model.model(input_ids=ids, past_key_values=cache, use_cache=True, position_ids=pos,
                             attention_mask={"full_attention": mask, "linear_attention": None}).last_hidden_state
        return h[:, -1]

    def paa(self, stage):
        """Vain vaiheen sallitut sanaston rivit (musiikki: 32768 koodia ja loppumerkit)."""
        self.paat = getattr(self, "paat", {})
        if stage not in self.paat:
            ok = ~self.mask(stage) if stage != "plan" else torch.ones(self.config.vocab_size, dtype=torch.bool)
            idx = ok.nonzero()[:, 0]
            w = self.model.lm_head.weight
            self.paat[stage] = (idx, w if len(idx) == len(w) else w[idx].contiguous())
        return self.paat[stage]

    @torch.inference_mode()
    def decode_rows(self, reqs):
        stage, r = reqs[0]["stage"], reqs[0]["sampling"]
        idx, w = self.paa(stage)
        kaanto = torch.full((self.config.vocab_size,), -1, dtype=torch.long); kaanto[idx] = torch.arange(len(idx))
        n = len(reqs); tulos = [None] * n
        prefix = [q["state"]["prefix"] + q["state"]["ids"] for q in reqs]
        gens = [torch.Generator().manual_seed(int(q["seed"])) for q in reqs]
        hist = [list(q["state"]["ids"]) for q in reqs]
        raja = [min(q["limit"] - len(q["state"]["ids"]), self.context - len(p)) for q, p in zip(reqs, prefix)]
        t0 = time.perf_counter(); cs, hs = [], []
        for p in prefix:
            c = DynamicCache(config=self.config)
            t = torch.tensor([p]); hs.append(self.eteen(t, c, torch.arange(len(p))[None], None))
            cs.append(c)
        lens = torch.tensor([len(p) for p in prefix]); L0 = int(lens.max()); tila = max(raja) + 1
        cache = cs[0]
        for i, lay in enumerate(cache.layers):
            if hasattr(lay, "recurrent_states"):
                lay.conv_states[0] = torch.cat([c.layers[i].conv_states[0] for c in cs])
                lay.recurrent_states[0] = torch.cat([c.layers[i].recurrent_states[0] for c in cs])
            else:
                pad = lambda x: torch.nn.functional.pad(x, (0, 0, L0 - x.shape[2], 0))
                cache.layers[i] = Varattu(torch.cat([pad(c.layers[i].keys) for c in cs]),
                                          torch.cat([pad(c.layers[i].values) for c in cs]), tila)
        del cs
        nakyy = torch.ones(n, L0 + tila, dtype=torch.bool)
        for b in range(n): nakyy[b, :L0 - len(prefix[b])] = False
        h = torch.cat(hs); elossa = list(range(n)); pos = lens.clone(); L_nyt = L0
        print(f"[{stage}] {n} riviä, alku {L0} tokenia {time.perf_counter() - t0:.1f} s", flush=True)
        t0 = time.perf_counter(); k = 0; viime = t0
        while elossa:
            logits = (h.to(w.dtype) @ w.T).float()
            if r["penalty"] != 1 and r["window"]:
                for j, b in enumerate(elossa):
                    lk = {}
                    for t in hist[b][-r["window"]:]: lk[t] = lk.get(t, 0) + 1
                    if lk:
                        rr = kaanto[torch.tensor(list(lk))]; f = torch.tensor([float(r["penalty"]) ** c for c in lk.values()])
                        v = logits[j, rr]; logits[j, rr] = torch.where(v < 0, v * f, v / f)
            val, ind = torch.topk(logits / r["temperature"], min(int(r["top_k"]) or logits.shape[1], logits.shape[1]), dim=-1)
            pr = torch.softmax(val, -1); ennen = torch.cumsum(pr, -1) - pr
            pr = pr * ((ennen < r["top_p"]) | (torch.arange(pr.shape[1]) == 0))
            uudet, jatkaa = [], []
            for j, b in enumerate(elossa):
                tok = int(idx[ind[j, torch.multinomial(pr[j], 1, generator=gens[b])[0]]])
                st = reqs[b]["state"]; hist[b].append(tok); st["ids"].append(tok); raja[b] -= 1; loppu = None
                if stage == "music":
                    codes = contract.raw_music_tokens_from_ids([tok], music_token_id_offset=self.first, music_token_id_max=self.last)
                    st["music_tokens"].extend(codes)
                    if tok in self.stops: loppu = ("stop", tok)
                elif stage == "abc" and k % 4 == 3 or tok in self.cot_stops:
                    if stage == "abc" and "</abc>" in self.decode(st["ids"][-12:]): loppu = ("stop", "</abc>")
                    elif tok in self.cot_stops: loppu = ("stop", tok)
                if loppu is None and raja[b] <= 0: loppu = ("length", None)
                if loppu: tulos[b] = loppu
                else: uudet.append(tok); jatkaa.append(j)
            k += 1
            if time.perf_counter() - viime > 20:
                viime = time.perf_counter()
                print(f"[{stage}] askel {k}, rivejä {len(jatkaa)}, {k / (viime - t0):.2f} askelta/s", flush=True)
            if not jatkaa: break
            if len(jatkaa) < len(elossa):
                rv = torch.tensor(jatkaa); elossa = [elossa[j] for j in jatkaa]; pos = pos[rv]; nakyy = nakyy[rv]
                for lay in cache.layers:
                    if isinstance(lay, Varattu): lay.valitse(rv)
                    else:
                        lay.conv_states[0] = lay.conv_states[0][rv]; lay.recurrent_states[0] = lay.recurrent_states[0][rv]
            L_nyt += 1
            h = self.eteen(torch.tensor(uudet)[:, None], cache, pos[:, None], nakyy[:, None, None, :L_nyt])
            pos = pos + 1
        dt = time.perf_counter() - t0
        print(f"[{stage}] valmis: {k} askelta {dt:.0f} s, {sum(len(x) for x in hist) / dt:.1f} tokenia/s", flush=True)
        return tulos


def main():
    p = argparse.ArgumentParser(description="Kasettibiisien sävellys. ACE Music: https://acemusic.ai")
    p.add_argument("lista", type=Path, help="biisit.json"); p.add_argument("ulos", type=Path, help="tuloskansio"); p.add_argument("--mallit", default="mallit/flash")
    p.add_argument("--otto", type=int, default=1, help="siemen = biisin siemen + 1000 * (otto - 1)"); p.add_argument("--vain", nargs="*")
    p.add_argument("--tarkista", action="store_true")
    a = p.parse_args(); a.ulos.mkdir(parents=True, exist_ok=True); torch.set_num_threads(4)
    lm = EraLM(Path(a.mallit) / "lm", device="cpu")
    if a.tarkista:
        with torch.inference_mode():
            t = lm.encode(contract.build_chat_prompt(contract.prepare_user_prompt("Finnish rock", "[Verse]\nMopo kulkee")))
            u = lm.encode("[Verse] x"); c = DynamicCache(config=lm.config)
            koko = lm.eteen(torch.tensor([t]), c, torch.arange(len(t))[None])
            c = DynamicCache(config=lm.config); m = len(t) - 6
            lm.eteen(torch.tensor([t[:m]]), c, torch.arange(m)[None])
            for i in range(m, len(t)): x = lm.eteen(torch.tensor([[t[i]]]), c, torch.tensor([[i]]))
            w = lm.model.lm_head.weight.float(); A, B = (koko.float() @ w.T)[0], (x.float() @ w.T)[0]
            print("välimuisti vs. koko jono: ero", float((A - B).abs().max()), "suurin", float(A.max()),
                  "viisi parasta", A.topk(5).indices.tolist(), B.topk(5).indices.tolist())
            try:
                c = DynamicCache(config=lm.config)
                lm.model(input_ids=torch.tensor([t[:m]]), cache=c, use_cache=True); print("alkuperäinen kutsu: muistissa", c.get_seq_length())
            except Exception as e: print("alkuperäinen kutsu:", type(e).__name__, str(e)[:200])
        return
    jobs = []
    for q in json.loads(a.lista.read_text()):
        if a.vain and q["nimi"] not in a.vain: continue
        if q.get("nuotti"): q["score"] = (a.lista.parent / q["nuotti"]).read_text()
        o = validate_options({"max_duration": 210, **q, "seed": q["seed"] + 1000 * (a.otto - 1), "streaming": False}); jobs.append(dict(id="%s_o%d" % (q["nimi"], a.otto), options=o, cancel=str(a.ulos / (q["nimi"] + ".peru"))))
    # "kuvaus" kirjoitetaan suunnitelmaan valmiiksi: muuten malli kirjoittaa tyylin uusiksi (humpan laulajasta tuli rämäkkä kuoro).
    # Haku tempon mukaan: yhdessä erässä ei saa olla kahta kuvauksellista biisiä samalla tempolla.
    kuv = [q for q in json.loads(a.lista.read_text()) if q.get("kuvaus") and (not a.vain or q["nimi"] in a.vain)]
    kuvaus = {f"<think>\nbpm: {q['bpm']}\n": q["kuvaus"] for q in kuv}; koodaa = lm.encode
    assert len(kuvaus) == len(kuv), "kaksi kuvauksellista biisiä samalla tempolla: aja ne erikseen (--vain)"
    lm.encode = lambda t, *k, **v: koodaa(t + "caption: " + "\n  ".join(textwrap.wrap(kuvaus[t], 78)) + "\n" if t in kuvaus else t, *k, **v)
    tilat = {}
    def emit(event, job=None, **v):
        if event == "checkpoint": tilat[job] = v["state"]
        if event == "metadata": print(jobs[job]["id"], "suunnitelma:", json.dumps(v["metadata"], ensure_ascii=False)[:400], flush=True)
        if event in ("error", "warning", "retry"): print(jobs[job]["id"], event, v, flush=True)
        if event == "result":
            s = tilat[job]; (a.ulos / (jobs[job]["id"] + ".json")).write_text(json.dumps(
                dict(seed=jobs[job]["options"]["seed"], condition=s["condition"], plan=s["plan"], abc=s.get("abc"), music_tokens=s["music_tokens"]), ensure_ascii=False))
            print(jobs[job]["id"], "TULOS", v, flush=True)
    lm.run_group(jobs, emit)


main()
