# Soldier FSM

A soldier simulation written in Ada for COP 4020.

**Team:** Allison Brown, Katharine Ringo

## About

The soldier switches between five modes: homing, patrolling, attacking, defending, and retreating. Each turn it rolls dice to heal, fight, or run away.

## How to run

1. Go to [onlinegdb.com](https://www.onlinegdb.com) and set the language to **Ada**
2. Paste in `main.adb`
3. In the input tab (set to Text), enter the seed and the number of iterations:
   ```
   1104
   75
   ```
4. Press **Run**

## Example output

```
 ITER  MODE        SHP  EHP  EVENT   NEXT
    1  HOMING       11    0  -       HOMING
    ...
    6  PATROLLING   20    8  SPAWN   ATTACKING
```

The program prints one line per iteration and then a summary of time spent in each mode, plus encounters, enemies defeated, escapes, and KIAs.