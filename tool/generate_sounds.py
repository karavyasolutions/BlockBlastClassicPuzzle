#!/usr/bin/env python3
"""Generates the game's original sound effects and music loop.

Pure standard library (no numpy/ffmpeg). Every sound is synthesised here,
so the audio is original and can be regenerated or tuned at any time:

    python3 tool/generate_sounds.py

Output: assets/audio/*.wav (mono, 16-bit).
"""

import math
import os
import random
import struct
import wave

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
SFX_RATE = 22050
MUSIC_RATE = 16000
TAU = 2 * math.pi


def note(name):
    """Frequency of a note like 'C5' or 'F#4' (A4 = 440 Hz)."""
    names = {'C': -9, 'C#': -8, 'D': -7, 'D#': -6, 'E': -5, 'F': -4,
             'F#': -3, 'G': -2, 'G#': -1, 'A': 0, 'A#': 1, 'B': 2}
    pitch, octave = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((names[pitch] + (octave - 4) * 12) / 12)


def silence(seconds, rate=SFX_RATE):
    return [0.0] * int(seconds * rate)


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, v in enumerate(t):
            out[i] += v
    return out


def offset(track, seconds, rate=SFX_RATE):
    return silence(seconds, rate) + track


def tone(freq, seconds, *, rate=SFX_RATE, volume=0.5, attack=0.005,
         decay=8.0, harmonics=((1, 1.0),), glide_to=None):
    """Sine-based tone with exponential decay and optional pitch glide."""
    n = int(seconds * rate)
    out = []
    phase = [0.0] * len(harmonics)
    for i in range(n):
        t = i / rate
        f = freq if glide_to is None else freq + (glide_to - freq) * (i / n)
        env = min(1.0, t / attack) * math.exp(-decay * t)
        v = 0.0
        for k, (mult, amp) in enumerate(harmonics):
            phase[k] += TAU * f * mult / rate
            v += amp * math.sin(phase[k])
        out.append(volume * env * v)
    return out


def bell(freq, seconds=0.5, volume=0.35, decay=6.0):
    """Soft, friendly bell/chime."""
    return tone(freq, seconds, volume=volume, decay=decay,
                harmonics=((1, 1.0), (2, 0.35), (3, 0.12), (4.2, 0.05)))


def noise_burst(seconds, volume=0.3, decay=60.0, seed=1):
    rnd = random.Random(seed)
    n = int(seconds * SFX_RATE)
    out, prev = [], 0.0
    for i in range(n):
        t = i / SFX_RATE
        # Gently low-passed noise: a soft "tock", not a harsh hiss.
        prev = 0.6 * prev + 0.4 * (rnd.random() * 2 - 1)
        out.append(volume * math.exp(-decay * t) * prev)
    return out


def fade_edges(track, rate=SFX_RATE, ms=4):
    n = int(rate * ms / 1000)
    for i in range(min(n, len(track))):
        g = i / n
        track[i] *= g
        track[-1 - i] *= g
    return track


def write(name, track, rate=SFX_RATE, peak=0.85):
    track = fade_edges(list(track), rate)
    biggest = max(1e-9, max(abs(v) for v in track))
    scale = min(1.0, peak / biggest)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(b''.join(
            struct.pack('<h', int(max(-1, min(1, v * scale)) * 32767))
            for v in track))
    print(f'{name:22s} {len(track) / rate:5.2f}s')


def sfx():
    # Pick up: soft rising pop.
    write('pop.wav', tone(520, 0.09, glide_to=880, volume=0.5, decay=30,
                          harmonics=((1, 1.0), (2, 0.2))), peak=0.6)

    # Place: wooden "clack"; smaller pieces sound slightly higher.
    for label, base in (('small', 420), ('medium', 340), ('large', 270)):
        body = tone(base, 0.14, volume=0.55, decay=38,
                    harmonics=((1, 1.0), (2.01, 0.4), (3.1, 0.15)))
        write(f'place_{label}.wav', mix(body, noise_burst(0.05, 0.25)),
              peak=0.7)

    # Invalid drop: gentle descending bloop (never a buzzer).
    write('invalid.wav', tone(480, 0.18, glide_to=260, volume=0.45,
                              decay=14, harmonics=((1, 1.0), (2, 0.1))),
          peak=0.5)

    # Line clear: one chime per combo step, rising a major pentatonic.
    scale = ['C5', 'D5', 'E5', 'G5', 'A5', 'C6', 'D6', 'E6']
    for i, name in enumerate(scale, start=1):
        f = note(name)
        sparkle = offset(bell(f * 2, 0.25, 0.12, 12), 0.06)
        write(f'chime_{i}.wav', mix(bell(f, 0.6), sparkle))

    # Big clear (3+ lines): soft boom + cheerful major arpeggio.
    boom = tone(95, 0.6, volume=0.7, decay=7, glide_to=60)
    arp = mix(*[offset(bell(note(n), 0.5, 0.25), 0.07 * k)
                for k, n in enumerate(['C5', 'E5', 'G5', 'C6'])])
    write('big_clear.wav', mix(boom, offset(arp, 0.05)))

    # Perfect clear: short bright fanfare.
    fan = mix(*[offset(bell(note(n), 0.35, 0.3, 7), 0.11 * k)
                for k, n in enumerate(['G4', 'C5', 'E5', 'G5'])])
    chord = offset(mix(bell(note('C5'), 0.9, 0.22, 3.5),
                       bell(note('E5'), 0.9, 0.2, 3.5),
                       bell(note('G5'), 0.9, 0.2, 3.5),
                       bell(note('C6'), 0.9, 0.18, 3.5)), 0.44)
    write('perfect.wav', mix(fan, chord))

    # Game over: gentle descending notes, warm and calm.
    notes = [('G5', 0.0), ('E5', 0.22), ('C5', 0.44), ('G4', 0.7)]
    write('game_over.wav', mix(*[offset(bell(note(n), 0.8, 0.28, 4), t)
                                 for n, t in notes]))

    # UI tap: tiny soft tick.
    write('tap.wav', tone(1100, 0.04, volume=0.35, decay=90), peak=0.4)


def music():
    """Calm 90 BPM loop: soft pads + gentle plucked arpeggio.

    C – Am – F – G, one bar each (4 beats). Every voice ends inside the
    loop, so it repeats seamlessly.
    """
    bpm = 90
    beat = 60 / bpm
    bar = 4 * beat
    total = int(4 * bar * MUSIC_RATE)
    out = [0.0] * total
    chords = [
        ['C4', 'E4', 'G4'],
        ['A3', 'C4', 'E4'],
        ['F3', 'A3', 'C4'],
        ['G3', 'B3', 'D4'],
    ]

    def add(track, start_s):
        s = int(start_s * MUSIC_RATE)
        for i, v in enumerate(track):
            j = s + i
            if j < total:
                out[j] += v

    def pad(freq, seconds):
        n = int(seconds * MUSIC_RATE)
        tr = []
        p1 = p2 = 0.0
        for i in range(n):
            t = i / MUSIC_RATE
            env = min(1.0, t / 0.6) * min(1.0, (seconds - t) / 0.6)
            p1 += TAU * freq / MUSIC_RATE
            p2 += TAU * freq * 1.004 / MUSIC_RATE  # slight chorus
            tr.append(0.07 * env * (math.sin(p1) + math.sin(p2)))
        return tr

    def pluck(freq):
        return tone(freq, beat * 1.4, rate=MUSIC_RATE, volume=0.12,
                    decay=4.5, harmonics=((1, 1.0), (2, 0.25), (3, 0.08)))

    for c, chord in enumerate(chords):
        start = c * bar
        for n in chord:
            add(pad(note(n), bar), start)
        add(tone(note(chord[0]) / 2, bar, rate=MUSIC_RATE, volume=0.09,
                 attack=0.05, decay=1.2), start)  # soft bass
        # Arpeggio on eighth notes: up the chord, an octave higher.
        arp = [note(n) * 2 for n in chord] + [note(chord[1]) * 2]
        for k in range(8):
            if k == 7 and c == len(chords) - 1:
                continue  # leave room so the loop tail stays clean
            add(pluck(arp[k % len(arp)]), start + k * beat / 2)

    write('music_loop.wav', out, rate=MUSIC_RATE, peak=0.6)


if __name__ == '__main__':
    sfx()
    music()
