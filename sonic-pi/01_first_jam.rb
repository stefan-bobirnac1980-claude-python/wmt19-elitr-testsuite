# 01_first_jam.rb
# A minor, slow-house-ish. Everything is a live_loop, so you can edit and
# hit Run while it plays -- loops swap in at their next cycle boundary.
#
# The knobs live in the :setup loop. Change a value, Run, and it takes
# effect on the fly (get/set survives a re-run; plain variables would not).

use_bpm 112
use_random_seed 4242

live_loop :setup do
  set :key,      :a2      # root of everything below
  set :hats,     true
  set :bass,     true
  set :pad,      true
  set :lead,     false    # flip to true when the pad gets boring
  set :swing,    0.02     # seconds of push on the offbeat hats
  sleep 4
end

# --- rhythm -----------------------------------------------------------

live_loop :kick do
  sync :setup
  sample :bd_haus, amp: 2.2, cutoff: 105
  sleep 1
end

live_loop :hats, sync: :kick do
  if get(:hats)
    8.times do |i|
      sleep get(:swing) if i.odd?
      sample :drum_cymbal_closed, amp: (i.odd? ? 0.5 : 0.9), rate: 1.1
      sleep 0.5 - (i.odd? ? get(:swing) : 0)
    end
  else
    sleep 4
  end
end

live_loop :snare, sync: :kick do
  sleep 1
  sample :drum_snare_soft, amp: 1.4
  sleep 1
end

live_loop :perc, sync: :kick do
  # euclidean sprinkle -- 5 hits spread over 8 sixteenths
  spread(5, 8).each do |hit|
    sample :elec_blip2, amp: 0.35, rate: rrand(0.9, 1.6) if hit
    sleep 0.5
  end
end

# --- harmony ----------------------------------------------------------

# i - VI - III - VII in A minor
PROGRESSION = ring(
  [:a3, :minor7],
  [:f3, :major7],
  [:c4, :major7],
  [:g3, :dom7]
)

live_loop :pad, sync: :kick do
  root, quality = PROGRESSION.tick
  if get(:pad)
    use_synth :prophet
    with_fx :reverb, room: 0.85, mix: 0.6 do
      play_chord chord(root, quality),
                 amp: 0.35, attack: 1.5, release: 3, cutoff: rrand(70, 95)
    end
  end
  sleep 4
end

live_loop :bass, sync: :kick do
  # ticks its own counter: tick state is per-thread, so this loop cannot
  # read :pad's pointer. Both advance once per bar, so they stay in step.
  root, _q = PROGRESSION.tick
  if get(:bass)
    use_synth :tb303
    with_fx :lpf, cutoff: 95 do
      4.times do
        play note(root) - 12,
             amp: 0.7, release: 0.35, cutoff: rrand(70, 110), res: 0.8
        sleep 0.75
        play note(root) - 12, amp: 0.4, release: 0.15, cutoff: 80
        sleep 0.25
      end
    end
  else
    sleep 4
  end
end

# --- melody -----------------------------------------------------------

live_loop :lead, sync: :kick do
  if get(:lead)
    use_synth :blade
    notes = scale(get(:key), :minor_pentatonic, num_octaves: 2).shuffle
    with_fx :echo, phase: 0.375, decay: 4, mix: 0.4 do
      8.times do
        play notes.tick, amp: 0.4, release: 0.4, cutoff: 100
        sleep [0.5, 0.5, 0.25, 0.75].choose
      end
    end
  else
    sleep 4
  end
end
