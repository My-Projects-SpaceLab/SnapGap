# Super Mario Bros. jump in SnapGap units (16 px = 1 m runner, 60 fps)

```
tier                x speed     jump  | height        | rise         | fall         | total        | within 10% of top | fall g / rise g
standing/slow walk   1.9 m/s  HOLD |  66.0 px 4.12 m |  533 ms  1.0 m |  367 ms  0.7 m |  900 ms  1.7 m |  267 ms          | 3.50
standing/slow walk   1.9 m/s  tap  |  23.1 px 1.45 m |  167 ms  0.3 m |  183 ms  0.3 m |  350 ms  0.7 m |  100 ms          | 3.50
walk                 3.5 m/s  HOLD |  66.0 px 4.12 m |  533 ms  1.9 m |  367 ms  1.3 m |  900 ms  3.2 m |  267 ms          | 3.50
walk                 3.5 m/s  tap  |  23.1 px 1.45 m |  167 ms  0.6 m |  183 ms  0.6 m |  350 ms  1.2 m |  100 ms          | 3.50
fast walk            5.6 m/s  HOLD |  70.3 px 4.39 m |  583 ms  3.3 m |  400 ms  2.2 m |  983 ms  5.5 m |  300 ms          | 3.20
fast walk            5.6 m/s  tap  |  26.1 px 1.63 m |  200 ms  1.1 m |  200 ms  1.1 m |  400 ms  2.2 m |  117 ms          | 3.20
run (just)           6.3 m/s  HOLD |  82.5 px 5.16 m |  533 ms  3.4 m |  417 ms  2.6 m |  950 ms  6.0 m |  250 ms          | 3.60
run (just)           6.3 m/s  tap  |  28.3 px 1.77 m |  167 ms  1.1 m |  183 ms  1.2 m |  350 ms  2.2 m |  117 ms          | 3.60
full run             9.4 m/s  HOLD |  82.5 px 5.16 m |  533 ms  5.0 m |  417 ms  3.9 m |  950 ms  8.9 m |  250 ms          | 3.60
full run             9.4 m/s  tap  |  28.3 px 1.77 m |  167 ms  1.6 m |  183 ms  1.7 m |  350 ms  3.3 m |  117 ms          | 3.60
```

In SI units (1 m = 16 px): start speed 4 px/f = 15.0 m/s, 5 px/f = 18.8 m/s;
  standing/slow walk : rise gravity  28.1 m/s^2, fall gravity  98.4 m/s^2
  fast walk          : rise gravity  26.4 m/s^2, fall gravity  84.4 m/s^2
  full run           : rise gravity  35.2 m/s^2, fall gravity 126.6 m/s^2

## Side by side with SnapGap (held jump at 7.5 m/s)

| | Mario (full run, scaled: 16 px = 1 m) | SnapGap now | "Mario-shape" SnapGap (2.2 m tall) |
|---|---|---|---|
| Height (hold) | 5.16 m (≈5 body heights) | 2.20 m | 2.17 m |
| Rise | 533 ms | 617 ms | 525 ms |
| Fall | 417 ms | 417 ms | 350 ms |
| Total | 950 ms | 1,033 ms | 875 ms |
| Within 10% of the top ("float") | 250 ms | **408 ms** | 258 ms |
| Fall gravity ÷ rise gravity | **3.6×** | 2.06× + extra float (gravity ×0.35 at the top) | 3.5× |
| Let go of jump | switches to the strong fall gravity (rounded stop) | upward speed cut to 2 m/s (hard stop) | switches to fall gravity |
| Tap height ÷ hold height | 0.34 | 0.32 | 0.27 |
| Take-off speed changes the jump | yes: 3 gravity tiers by run speed | no | optional |

**What Mario does that we don't:** fast launch, long slow rounding while you hold, then a heavy fall (3.5× gravity). There is no extra float at the top. Our "apex float" makes the top 60% longer than Mario's, so the jump feels floaty and stuck in the air, while the fall is weaker than Mario's.

**Air hole with the Mario shape (rule B, Perfect throw, room 0.8 m):** take-off 1.0–6.2 m before the wall at 7.5 m/s (best 3.6 m); Perfect passes 53/98 combinations vs 80/123 now. Shorter top = perfection matters more.
