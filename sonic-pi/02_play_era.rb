# 02_play_era.rb
# Downtempo in the Moby "Play" idiom: ~98bpm, filtered break, hymnal piano
# over 9th voicings, round sub, vinyl crackle under everything.
#
# The point of this one is the ARRANGEMENT. A :conductor loop walks a bar
# chart and cues each bar with its section name; every other
# loop syncs to that cue and sits out the sections it is not cast in. So the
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

# one section name per bar, so the conductor just ticks through it
CHART = SECTIONS.flat_map { |bars, name, _voices| [name] * bars }.ring

# section name -> the voices live in it. Read directly by each loop, NOT
# passed through the cue: cue only accepts immutable values, and a plain
# Ruby Array is mutable. Sending one kills the conductor on bar 0 and the
# whole track goes silent, because every voice then waits on a cue that
# never comes.
CAST = SECTIONS.map { |_bars, name, voices| [name, voices] }.to_h

define :playing? do |voice, section|
  CAST[section].include?(voice)
end

# i - VI - III - VII in D minor, voiced with 9ths so it stays warm
PROG = ring(
  [:d3,  :m9],
  [:Bb2, :maj9],
  [:f3,  :add9],
  [:c3,  :sus2]
)

live_loop :conductor do
  section = CHART.tick
  root, quality = PROG.look          # same counter as CHART, wraps every 4 bars
  # everything on this cue is a symbol or an integer -- all immutable
  cue :bar, section: section, root: root, quality: quality, n: look
  puts "bar #{look}  #{section}"
  sleep 4
end

# every voice below: sync, bail out if it is not in this bar's cast.
# the sync is what advances time, so a bailed-out iteration is still safe.

# --- texture ----------------------------------------------------------

live_loop :hiss do
  b = sync :bar
  next unless playing?(:hiss, b[:section])
  # stretch one bar's worth of crackle across the bar
  sample :vinyl_hiss, amp: 0.14,
         rate: sample_duration(:vinyl_hiss) / 4.0
end

# --- drums ------------------------------------------------------------

live_loop :break do
  b = sync :bar
  next unless playing?(:break, b[:section])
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
  next unless playing?(:break, b[:section])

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
  next unless playing?(:sub, b[:section])
  root = b[:root]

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
  next unless playing?(:piano, b[:section])
  root, quality = b[:root], b[:quality]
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
  next unless playing?(:pad, b[:section])
  root, quality = b[:root], b[:quality]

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
  next unless playing?(:choir, b[:section])
  root = b[:root]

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
  next unless playing?(:bell, b[:section])
  root = b[:root]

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
