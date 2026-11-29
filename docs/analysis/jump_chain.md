# Jump chain: time AND distance (tools/jump_table.py)

## TIME model
```
speed  jump | height | rise ms / m   | top ms / m    | fall ms / m   | TOTAL ms / m
 7.5  tap  | 0.70 m |   125 /  0.9 |    58 /  0.4 |   167 /  1.2 |   358 /  2.7
 7.5  HOLD | 2.20 m |   450 /  3.4 |   250 /  1.9 |   325 /  2.4 |  1033 /  7.7
 9.0  tap  | 0.70 m |   125 /  1.1 |    58 /  0.5 |   167 /  1.5 |   358 /  3.2
 9.0  HOLD | 2.20 m |   450 /  4.0 |   250 /  2.2 |   325 /  2.9 |  1033 /  9.3
11.0  tap  | 0.70 m |   125 /  1.4 |    58 /  0.6 |   167 /  1.8 |   358 /  3.9
11.0  HOLD | 2.20 m |   450 /  5.0 |   250 /  2.8 |   325 /  3.6 |  1033 / 11.4
13.0  tap  | 0.70 m |   125 /  1.6 |    58 /  0.8 |   167 /  2.2 |   358 /  4.7
13.0  HOLD | 2.20 m |   450 /  5.9 |   250 /  3.2 |   325 /  4.2 |  1033 / 13.4
```

## DISTANCE model
```
speed  jump | height | rise ms / m   | top ms / m    | fall ms / m   | TOTAL ms / m
 7.5  tap  | 0.70 m |   125 /  0.9 |    58 /  0.4 |   167 /  1.2 |   358 /  2.7
 7.5  HOLD | 2.20 m |   450 /  3.4 |   250 /  1.9 |   325 /  2.4 |  1033 /  7.7
 9.0  tap  | 0.70 m |   100 /  0.9 |    50 /  0.5 |   142 /  1.3 |   300 /  2.7
 9.0  HOLD | 2.19 m |   375 /  3.4 |   208 /  1.9 |   267 /  2.4 |   858 /  7.7
11.0  tap  | 0.68 m |    83 /  0.9 |    33 /  0.4 |   117 /  1.3 |   242 /  2.7
11.0  HOLD | 2.18 m |   308 /  3.4 |   158 /  1.7 |   225 /  2.5 |   700 /  7.7
13.0  tap  | 0.62 m |    58 /  0.8 |    33 /  0.4 |    92 /  1.2 |   192 /  2.5
13.0  HOLD | 2.17 m |   258 /  3.4 |   142 /  1.8 |   183 /  2.4 |   592 /  7.7
```

### Air hole, time model, rule A, room 0.8 m: take-off DISTANCE before the wall (front edge)
```
speed | take-off distance that passes with a PERFECT throw | best spot | share P / G / E
  7.5 |  2.5 -  5.5 m (3.25 m of it works)       |  4.0 m    | 53/123 / 16/108 / 0/27
  9.0 |  2.8 -  7.0 m (4.50 m of it works)       |  4.9 m    | 68/146 / 24/129 / 0/32
 11.0 |  3.2 -  8.5 m (5.50 m of it works)       |  5.9 m    | 86/180 / 32/157 / 2/38
 13.0 |  3.8 - 10.5 m (7.00 m of it works)       |  7.1 m    | 109/216 / 41/192 / 3/48
```

### Air hole, time model, rule B, room 0.8 m: take-off DISTANCE before the wall (front edge)
```
speed | take-off distance that passes with a PERFECT throw | best spot | share P / G / E
  7.5 |  1.0 -  7.5 m (5.50 m of it works)       |  4.2 m    | 80/123 / 31/108 / 1/27
  9.0 |  1.2 -  9.0 m (6.75 m of it works)       |  5.1 m    | 103/146 / 42/129 / 3/32
 11.0 |  1.2 - 11.0 m (9.25 m of it works)       |  6.1 m    | 134/180 / 56/157 / 4/38
 13.0 |  1.5 - 13.2 m (12.00 m of it works)      |  7.4 m    | 170/216 / 69/192 / 6/48
```

### Air hole, distance model, rule A, room 0.8 m: take-off DISTANCE before the wall (front edge)
```
speed | take-off distance that passes with a PERFECT throw | best spot | share P / G / E
  7.5 |  2.5 -  5.5 m (3.25 m of it works)       |  4.0 m    | 53/123 / 16/108 / 0/27
  9.0 |  2.5 -  5.5 m (3.25 m of it works)       |  4.0 m    | 47/116 / 10/93 / 0/20
 11.0 |  2.8 -  5.5 m (3.00 m of it works)       |  4.1 m    | 38/110 / 2/73 / 0/10
 13.0 |  3.0 -  5.8 m (3.00 m of it works)       |  4.4 m    | 33/101 / 3/54 / 2/2
```

### Air hole, distance model, rule B, room 0.8 m: take-off DISTANCE before the wall (front edge)
```
speed | take-off distance that passes with a PERFECT throw | best spot | share P / G / E
  7.5 |  1.0 -  7.5 m (5.50 m of it works)       |  4.2 m    | 80/123 / 31/108 / 1/27
  9.0 |  1.2 -  7.5 m (5.25 m of it works)       |  4.4 m    | 76/116 / 23/93 / 0/20
 11.0 |  1.2 -  7.5 m (5.00 m of it works)       |  4.4 m    | 67/110 / 13/73 / 0/10
 13.0 |  1.5 -  7.5 m (5.25 m of it works)       |  4.5 m    | 65/101 / 9/54 / 0/2
```
