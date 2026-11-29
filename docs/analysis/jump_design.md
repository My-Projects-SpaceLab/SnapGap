# Jump design by result (`python3 tools/jump_design.py`)

## 1. The jumps

| Jump | Air time | Height | Up / down | Distance at 7.5 / 9 / 11 / 13 m/s |
|---|---|---|---|---|
| TAP (quick n) | 400 ms | 0.90 m | 217 / 183 ms | 3.0 m / 3.6 m / 4.4 m / 5.2 m |
| HOLD (same n, +0.2 s) | 600 ms | 1.60 m | 333 / 267 ms | 4.5 m / 5.4 m / 6.6 m / 7.8 m |
| DOUBLE (tap again at the top) | 642 ms | 1.65 m | 400 / 242 ms | 4.8 m / 5.8 m / 7.1 m / 8.3 m |

## 2. Mario for comparison (NES data, 16 px = 1 m)

| Jump | Air time | Height | Up | Distance at 7.5 / 9 / 11 / 13 m/s |
|---|---|---|---|---|
| Mario tap (walk) | 350 ms | 1.45 m | 167 ms | 2.6 m / 3.1 m / 3.8 m / 4.5 m |
| Mario hold (walk) | 900 ms | 4.12 m | 533 ms | 6.8 m / 8.1 m / 9.9 m / 11.7 m |
| Mario tap (run) | 350 ms | 1.77 m | 167 ms | 2.6 m / 3.1 m / 3.8 m / 4.5 m |
| Mario hold (run) | 950 ms | 5.16 m | 533 ms | 7.1 m / 8.5 m / 10.4 m / 12.3 m |

## 3. Pieces 20 / 22 / 25 m apart: time between pieces, and time left after landing

| Speed | Spacing | Time between pieces | Left after a TAP | Left after a HOLD |
|---|---|---|---|---|
| 7.5 m/s | 20 m | 2.67 s | 2.27 s | 2.07 s |
| 7.5 m/s | 22 m | 2.93 s | 2.53 s | 2.33 s |
| 7.5 m/s | 25 m | 3.33 s | 2.93 s | 2.73 s |
| 9.0 m/s | 20 m | 2.22 s | 1.82 s | 1.62 s |
| 9.0 m/s | 22 m | 2.44 s | 2.04 s | 1.84 s |
| 9.0 m/s | 25 m | 2.78 s | 2.38 s | 2.18 s |
| 11.0 m/s | 20 m | 1.82 s | 1.42 s | 1.22 s |
| 11.0 m/s | 22 m | 2.00 s | 1.60 s | 1.40 s |
| 11.0 m/s | 25 m | 2.27 s | 1.87 s | 1.67 s |
| 13.0 m/s | 20 m | 1.54 s | 1.14 s | 0.94 s |
| 13.0 m/s | 22 m | 1.69 s | 1.29 s | 1.09 s |
| 13.0 m/s | 25 m | 1.92 s | 1.52 s | 1.32 s |

## 4. What each jump can do

| Jump | Hurdle 0.5 m: time above it | Widest gap (whole jump minus 1 m) at 7.5 / 13 m/s | Air hole (rule B, Perfect): take-off spots at 7.5 / 13 m/s |
|---|---|---|---|
| TAP (quick n) | 267 ms | 2.0 m / 4.2 m | 1.0–2.8 m (1.8 m) / 1.5–5.0 m (3.8 m) |
| HOLD (same n, +0.2 s) | 500 ms | 3.5 m / 6.8 m | 1.0–4.2 m (2.5 m) / 1.5–7.5 m (6.2 m) |
| DOUBLE (tap again at the top) | 533 ms | 3.8 m / 7.3 m | 1.0–4.5 m (3.0 m) / 1.5–8.0 m (6.5 m) |
