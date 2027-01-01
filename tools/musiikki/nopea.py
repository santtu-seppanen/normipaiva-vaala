"""Qwen3.5 nopeasti suorittimella: sama tulos kuin transformersin toteutuksilla, vähemmän kopiointia. Ladataan ennen mallia.
- toistuvan tilan päivitys (gated delta rule): askel() paikallaan, jono() C-ytimellä (delta.c, käännetään gcc:llä 1. latauksella), 3–6 x
- huomio(): avaimia ei kopioida joka kyselypäälle (5000 tokenin muistilla 90 ms -> 4 ms kerrosta kohden)
Vertailu: python nopea.py"""
import ctypes
import os
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import torch
import torch.nn.functional as F
from transformers.modeling_utils import ALL_ATTENTION_FUNCTIONS
from transformers.models.qwen3_5 import modeling_qwen3_5 as Q

LAHDE = Path(__file__).with_name("delta.c")
KIRJASTO = Path(os.environ.get("TMPDIR", "/tmp")) / "normipaiva_delta.so"
if not KIRJASTO.exists() or KIRJASTO.stat().st_mtime < LAHDE.stat().st_mtime:
    subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-mprefer-vector-width=512", "-shared", "-fPIC", "-o", str(KIRJASTO), str(LAHDE)], check=True)
C = ctypes.CDLL(str(KIRJASTO)).delta_paa
P, I = ctypes.c_void_p, ctypes.c_int64
C.argtypes, C.restype = [I] * 4 + [P] * 7, None
SAIKEET = ThreadPoolExecutor(os.cpu_count())
vanha_askel, vanha_jono = Q.torch_recurrent_gated_delta_rule, Q.torch_chunk_gated_delta_rule


def askel(query, key, value, g, beta, initial_state=None, output_final_state=False, use_qk_l2norm_in_kernel=False, **kw):
    """Yksi token kerrallaan: tila päivitetään paikallaan (vertailutoteutus kopioi sen kolmesti)."""
    if initial_state is None or query.shape[1] != 1:
        return vanha_askel(query, key, value, g=g, beta=beta, initial_state=initial_state, output_final_state=output_final_state,
                     use_qk_l2norm_in_kernel=use_qk_l2norm_in_kernel, **kw)
    b, _, h, d = key.shape; n = value.shape[-1]
    q, k, v = (x.reshape(b * h, 1, -1).float() for x in (query, key, value))
    if use_qk_l2norm_in_kernel:
        q, k = Q.l2norm(q, dim=-1, eps=1e-6), Q.l2norm(k, dim=-1, eps=1e-6)
    s = initial_state.view(b * h, d, n)
    a = g.reshape(b * h, 1, 1).float().exp(); be = beta.reshape(b * h, 1, 1).float()
    delta = (v - torch.bmm(k, s) * a) * be
    s.mul_(a).baddbmm_(k.transpose(1, 2), delta)
    out = torch.bmm(q, s) / d ** 0.5
    return out.view(b, 1, h, n).to(query.dtype), initial_state


def jono(query, key, value, g, beta, chunk_size=64, initial_state=None, output_final_state=False, use_qk_l2norm_in_kernel=False, **kw):
    """Koko jono kerralla C-ytimellä, päät rinnakkain."""
    b, t, h, d = key.shape; n = value.shape[-1]
    q, k, v, a, be = (x.float().contiguous() for x in (query, key, value, g, beta))
    if use_qk_l2norm_in_kernel:
        q, k = Q.l2norm(q, dim=-1, eps=1e-6), Q.l2norm(k, dim=-1, eps=1e-6)
    q = (q * d ** -0.5).contiguous(); k = k.contiguous(); a = a.exp()
    s = torch.zeros(b, h, d, n) if initial_state is None else initial_state.float().clone(memory_format=torch.contiguous_format)
    o = torch.empty(b, t, h, n)
    def yksi(ij):
        i, j = ij
        C(t, d, n, h, q.data_ptr() + 4 * (i * t * h + j) * d, k.data_ptr() + 4 * (i * t * h + j) * d, v.data_ptr() + 4 * (i * t * h + j) * n,
          a.data_ptr() + 4 * (i * t * h + j), be.data_ptr() + 4 * (i * t * h + j), s.data_ptr() + 4 * (i * h + j) * d * n, o.data_ptr() + 4 * (i * t * h + j) * n)
    list(SAIKEET.map(yksi, [(i, j) for i in range(b) for j in range(h)]))
    return o.to(query.dtype), (s if output_final_state else None)


vanha_huomio = ALL_ATTENTION_FUNCTIONS["sdpa"]


def huomio(module, query, key, value, attention_mask, dropout=0.0, scaling=None, **kw):
    """Yhden tokenin askeleella saman ryhmän kyselypäät ovat kyselyrivejä samaan avaintaulukkoon."""
    b, h, t, d = query.shape; r = key.shape[1]
    if t != 1 or h == r:
        return vanha_huomio(module, query, key, value, attention_mask, dropout=dropout, scaling=scaling, **kw)
    return F.scaled_dot_product_attention(query.view(b, r, h // r, d), key, value, attn_mask=attention_mask).reshape(b, 1, h, d), None


Q.torch_recurrent_gated_delta_rule, Q.torch_chunk_gated_delta_rule = askel, jono
ALL_ATTENTION_FUNCTIONS["sdpa"] = huomio

if __name__ == "__main__":
    import time
    B, T, H, D = 2, 500, 16, 128
    x = [torch.randn(B, T, H, D) for _ in range(3)]
    kw = dict(g=-torch.rand(B, T, H) * .1, beta=torch.rand(B, T, H))
    y = dict(output_final_state=True, use_qk_l2norm_in_kernel=True)
    t0 = time.time(); o1, s1 = vanha_jono(*x, **kw, **y); t1 = time.time(); o2, s2 = jono(*x, **kw, **y); t2 = time.time()
    print("jono: ero %.1e %.1e, vanha %.0f ms, uusi %.0f ms" % ((o1 - o2).abs().max(), (s1 - s2).abs().max(), (t1 - t0) * 1e3, (t2 - t1) * 1e3))
    x1 = [z[:, :1] for z in x]; k1 = {k: v[:, :1] for k, v in kw.items()}
    o1, z1 = vanha_askel(*x1, initial_state=s1.clone(), **k1, **y); o2, z2 = askel(*x1, initial_state=s1.clone(), **k1, **y)
    print("askel: ero %.1e %.1e" % ((o1 - o2).abs().max(), (z1 - z2).abs().max()))
    import types
    m = types.SimpleNamespace(num_key_value_groups=4, is_causal=True, training=False)
    q, k, v, a = torch.randn(2, 8, 1, 256), torch.randn(2, 2, 900, 256), torch.randn(2, 2, 900, 256), torch.rand(2, 1, 1, 900) > .1
    print("huomio: ero %.1e" % (vanha_huomio(m, q, k, v, a, scaling=1 / 16)[0] - huomio(m, q, k, v, a)[0]).abs().max())
