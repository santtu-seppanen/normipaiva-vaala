/* Qwen3.5:n toistuva tilapäivitys (gated delta rule) yhdelle päälle: S = a*S + k (v - a k'S) b, ulos = q'S. */
#include <stdint.h>
#include <string.h>
void delta_paa(int64_t T, int64_t D, int64_t V, int64_t hk, const float *restrict q, const float *restrict k, const float *restrict v,
               const float *restrict a, const float *restrict b, float *restrict S, float *restrict out)
{   /* q,k: [T][D] askelväli hk*D, v,out: [T][V] askelväli hk*V, a,b: [T] askelväli hk */
    float kv[512], qs[512], de[512];
    for (int64_t t = 0; t < T; t++) {
        const float *restrict Q = q + t * hk * D, *restrict K = k + t * hk * D, *restrict X = v + t * hk * V;
        float *restrict O = out + t * hk * V, at = a[t * hk], bt = b[t * hk], qk = 0;
        memset(kv, 0, V * 4); memset(qs, 0, V * 4);
        for (int64_t d = 0; d < D; d += 4) {
            const float *restrict s0 = S + d * V, *restrict s1 = s0 + V, *restrict s2 = s1 + V, *restrict s3 = s2 + V;
            float k0 = K[d], k1 = K[d+1], k2 = K[d+2], k3 = K[d+3], q0 = Q[d], q1 = Q[d+1], q2 = Q[d+2], q3 = Q[d+3];
            for (int64_t j = 0; j < V; j++) {
                kv[j] += k0 * s0[j] + k1 * s1[j] + k2 * s2[j] + k3 * s3[j];
                qs[j] += q0 * s0[j] + q1 * s1[j] + q2 * s2[j] + q3 * s3[j];
            }
            qk += q0 * k0 + q1 * k1 + q2 * k2 + q3 * k3;
        }
        for (int64_t j = 0; j < V; j++) { de[j] = (X[j] - at * kv[j]) * bt; O[j] = at * qs[j] + qk * de[j]; }
        for (int64_t d = 0; d < D; d++) {
            float *restrict s = S + d * V, kd = K[d];
            for (int64_t j = 0; j < V; j++) s[j] = at * s[j] + kd * de[j];
        }
    }
}
