# Sonic Pi sketches

Live-coded music. Each file is a self-contained piece meant to be pasted into a
Sonic Pi buffer (v3.2+) and run with `Cmd/Alt + R`.

## Files

| File | What it is |
|---|---|
| `01_first_jam.rb` | A minor slow-house sketch: kick, swung hats, euclidean perc, prophet pad, tb303 bass, optional pentatonic lead. |

## How to play with it

1. Open Sonic Pi, paste a file into a buffer, hit **Run**.
2. Edit while it plays and hit **Run** again — every voice is a `live_loop`, so
   changes land at the next cycle boundary instead of restarting the track.
3. The knobs are in the `:setup` loop at the top. `set :lead, true` then Run to
   bring the melody in; `set :bass, false` to drop out.

## Conventions used here

- **`set`/`get` for knobs, not local variables.** A plain `foo = 3` is re-bound
  on every Run and can't be read from another loop. The time-state store can.
- **`sync:` to align loops.** Everything syncs to `:kick` so re-running one loop
  never drifts against the others.
- **One `.tick` per bar, per loop.** Tick counters are thread-local, so one
  `live_loop` cannot read another's pointer — voices that share a progression
  each tick it once per bar and stay in step via `sync:`.
- **Every branch sleeps.** A `live_loop` path that can run without a `sleep`
  crashes the loop, so muted voices still `sleep` their full bar.
