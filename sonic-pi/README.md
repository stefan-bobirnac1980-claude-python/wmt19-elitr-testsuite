# Sonic Pi sketches

Live-coded music. Each file is a self-contained piece meant to be pasted into a
Sonic Pi buffer (v3.2+) and run with `Cmd/Alt + R`.

## Files

| File | What it is |
|---|---|
| `01_first_jam.rb` | A minor slow-house sketch: kick, swung hats, euclidean perc, prophet pad, tb303 bass, optional pentatonic lead. |
| `02_play_era.rb` | Downtempo in the Moby *Play* idiom, ~98bpm: filtered breakbeat, hymnal piano over 9th voicings, sub, vinyl crackle. Arranged — a `:conductor` walks a bar chart and voices enter and drop out. |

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
- **Arrangement by cue payload.** In `02_play_era.rb` the `:conductor` loop
  ticks a bar chart and `cue`s each bar with its section name and chord.
  Voices `sync :bar` and `next unless` they're in the cast. The payload rides
  on the cue rather than going through `set`/`get`, so no voice can race the
  conductor's writes. To rearrange the track, edit `SECTIONS`.
- **Only immutable values go through a `cue`.** Sonic Pi rejects a mutable
  value (a plain Ruby `Array`, say) in cue opts, which kills the cueing loop
  on its first iteration — and then every voice waits forever on a cue that
  never arrives and the track is silent with no obvious error. Send symbols,
  numbers, strings, or rings; keep arrays in a constant the loops read
  directly, as `CAST` does.
- **One `.tick` per bar, per loop.** Tick counters are thread-local, so one
  `live_loop` cannot read another's pointer — voices that share a progression
  each tick it once per bar and stay in step via `sync:`.
- **Every branch sleeps.** A `live_loop` path that can run without a `sleep`
  crashes the loop, so muted voices still `sleep` their full bar.
