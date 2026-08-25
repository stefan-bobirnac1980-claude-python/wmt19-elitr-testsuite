# 02_play_era.rb
# Downtempo in the Moby "Play" idiom: ~98bpm, filtered break, hymnal piano
# over 9th voicings, round sub, vinyl crackle under everything.
#
# The point of this one is the ARRANGEMENT. A :conductor loop walks a bar
# chart and cues each bar with the list of voices that are live; every other
# loop syncs to that cue and sits out the bars it is not named in. So the
# track builds and strips instead of looping forever.
#
# To rearrange: edit SECTIONS, hit Run. The chart swaps in at the next bar.

use_bpm 98
use_random_seed 1999

# --- the chart --------------------------------------------------------

# [bars, name, voices live during it]
SECTIONS = [
  [ 8, :intro,     [:hiss, :pad]],
  [ 8, :piano_in,  [:hiss, :pad, :piano]],
  [ 8, :beat_in,   [:hiss, :pad, :piano, :break, :sub]],
  [16, :main,      [:hiss, :pad, :piano, :break, :sub, :choir]],
  [ 8, :breakdown, [:hiss, :pad, :choir]],
  [16, :peak,      [:hiss, :pad, :piano, :break, :sub, :choir, :bell]],
  [ 8, :outro,     [:hiss, :pad, :bell]]
]

# one entry per bar, so the conductor just ticks through it
CHART = SECTIONS.flat_map { |bars, name, voices| [[name, voices]] * bars }.ring

# i - VI - III - VII in D minor, voiced with 9ths so it stays warm
PROG = ring(
  [:d3,  :m9],
  [:Bb2, :maj9],
  [:f3,  :add9],
  [:c3,  :sus2]
)

live_loop :conductor do
  name, voices = CHART.tick
  # payload rides on the cue, so voices never race the conductor's writes
  cue :bar, section: name, voices: voices, n: look, chord: PROG.look
  puts "bar #{look}  #{name}"
  sleep 4
end

# every voice below: sync, bail out if it is not in this bar's cast.
# the sync is what advances time, so a bailed-out iteration is still safe.

# --- texture ----------------------------------------------------------

live_loop :hiss do
  b = sync :bar
  next unless b[:voices].include?(:hiss)
  # stretch one bar's worth of crackle across the bar
  sample :vinyl_hiss, amp: 0.14,
         rate: sample_duration(:vinyl_hiss) / 4.0
end

# --- drums ------------------------------------------------------------

live_loop :break do
  b = sync :bar
  next unless b[:voices].include?(:break)
  quiet = (b[:section] == :beat_in)

  # the break itself: time-stretched to the bar and filtered down to a bed
  with_fx :bitcrusher, bits: 12, sample_rate: 14000, mix: 0.4 do
    sample :loop_breakbeat,
           amp: (quiet ? 0.5 : 0.9),
           rate: sample_duration(:loop_breakbeat) / 4.0,
           cutoff: (quiet ? 88 : 105)
  end
end

live_loop :kit do
  b = sync :bar
  next unless b[:voices].include?(:break)

  # reinforce the break with a soft, slow backbeat: [onset, sample, amp]
  hits = [[0.0, :bd_fat, 1.5], [1.0, :drum_snare_soft, 1.1],
          [2.5, :bd_fat, 1.1], [3.0, :drum_snare_soft, 1.1]]

  prev = 0.0
  hits.each do |at, smp, vol|
    sleep at - prev
    prev = at
    sample smp, amp: vol, cutoff: 100
  end
end

# --- low end ----------------------------------------------------------

live_loop :sub do
  b = sync :bar
  next unless b[:voices].include?(:sub)
  root, = b[:chord]

  use_synth :tri
  with_fx :lpf, cutoff: 72 do
    play note(root) - 24, amp: 0.9, attack: 0.05, release: 2.2
    sleep 2.5
    play note(root) - 24, amp: 0.5, attack: 0.05, release: 1.0
  end
end

# --- keys -------------------------------------------------------------

live_loop :piano do
  b = sync :bar
  next unless b[:voices].include?(:piano)
  root, quality = b[:chord]
  notes = chord(root, quality)
  open  = (b[:section] == :peak) ? 120 : 96

  onsets = [0.0, 0.75, 1.5, 2.5, 3.0]
  use_synth :piano
  with_fx :reverb, room: 0.9, mix: 0.5 do
    with_fx :lpf, cutoff: open do
      prev = 0.0
      onsets.each_with_index do |t, i|
        sleep t - prev
        prev = t
        play_chord notes, amp: (i.zero? ? 0.55 : 0.32), release: 1.4
      end
    end
  end
end

live_loop :pad do
  b = sync :bar
  next unless b[:voices].include?(:pad)
  root, quality = b[:chord]

  use_synth :hollow
  with_fx :reverb, room: 0.95, mix: 0.7 do
    play_chord chord(root, quality).take(4),
               amp: 0.28, attack: 2, sustain: 1, release: 2.5, cutoff: 85
  end
end

# --- the "vocal" ------------------------------------------------------
# Moby looped Lomax field recordings here. This is a pitched choir sample
# tracking the harmony instead -- same job, nobody's record lifted.

live_loop :choir do
  b = sync :bar
  next unless b[:voices].include?(:choir)
  root, = b[:chord]

  with_fx :echo, phase: 0.75, decay: 6, mix: 0.25 do
    sample :ambi_choir,
           amp: 0.5,
           pitch: note(root) - note(:d3),
           rate: sample_duration(:ambi_choir) / 4.0,
           attack: 0.4, release: 1.0
  end
end

live_loop :bell do
  b = sync :bar
  next unless b[:voices].include?(:bell)
  root, = b[:chord]

  use_synth :pretty_bell
  high = scale(root, :minor_pentatonic, num_octaves: 2)
  with_fx :echo, phase: 0.75, decay: 8, mix: 0.4 do
    with_fx :reverb, room: 0.9, mix: 0.6 do
      3.times do
        play high.choose + 12, amp: 0.25, release: 2
        sleep [1.0, 1.5].choose
      end
    end
  end
end
