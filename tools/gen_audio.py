"""Genera todos los sonidos y la música de Deriva, sin dependencias.

Uso:  python tools/gen_audio.py
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
random.seed(7)


def square(phase, duty=0.5):
    return 1.0 if phase % 1.0 < duty else -1.0


def saw(phase):
    return 2.0 * (phase % 1.0) - 1.0


def sine(phase):
    return math.sin(phase * math.tau)


def noise(_phase):
    return random.uniform(-1, 1)


def tone(length, start, end, shape, volume=0.5, decay=4.0, attack=0.003, lowpass=1.0):
    """Tono que se desliza de `start` a `end` Hz y se apaga."""
    out, phase, last = [], 0.0, 0.0
    total = int(length * RATE)
    for i in range(total):
        k = i / total
        phase += start * (end / start) ** k / RATE
        env = min(1.0, i / (attack * RATE)) * math.exp(-decay * k) * (1 - k)
        last += (shape(phase) - last) * lowpass
        out.append(last * env * volume)
    return out


def mix(*layers):
    """Suma capas; cada una es una lista o (retraso en segundos, lista)."""
    out = []
    for layer in layers:
        delay, data = layer if isinstance(layer, tuple) else (0.0, layer)
        at = int(delay * RATE)
        if len(out) < at + len(data):
            out.extend([0.0] * (at + len(data) - len(out)))
        for i, value in enumerate(data):
            out[at + i] += value
    return out


def save(name, data, peak=0.8):
    top = max(abs(v) for v in data) or 1.0
    frames = b"".join(struct.pack("<h", int(v / top * peak * 32767)) for v in data)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(frames)


def note(semitones):
    """Frecuencia a partir de semitonos sobre La 2 (110 Hz)."""
    return 110.0 * 2 ** (semitones / 12)


def song(bpm, bars, chords, arp, drums, brightness):
    """Bucle de música. Las colas que sobran se suman al principio."""
    beat = 60 / bpm
    total = int(bars * 4 * beat * RATE)
    out = [0.0] * total

    def add(at, data):
        base = int(at * RATE)
        for i, value in enumerate(data):
            out[(base + i) % total] += value

    for bar in range(bars):
        t0 = bar * 4 * beat
        chord = chords[bar % len(chords)]
        # Colchón: ondas largas y ligeramente desafinadas.
        for semitone in chord:
            for detune in (0.997, 1.003):
                length = int(4.4 * beat * RATE)
                freq, phase, last = note(semitone) * detune, 0.0, 0.0
                pad = []
                for i in range(length):
                    k = i / length
                    phase += freq / RATE
                    last += (saw(phase) - last) * brightness
                    pad.append(last * math.sin(math.pi * k) * 0.13)
                add(t0, pad)
        # Bajo.
        for step in range(8):
            if drums or step % 4 == 0:
                add(t0 + step * beat / 2, tone(0.3 if drums else 1.2, note(chord[0] - 12), note(chord[0] - 12), square, 0.24, 3, lowpass=0.12))
        # Arpegio.
        for step in range(16):
            if arp[step % len(arp)] is None:
                continue
            semitone = chord[arp[step % len(arp)] % len(chord)] + 12 * (1 + arp[step % len(arp)] // len(chord))
            pluck = tone(0.4, note(semitone), note(semitone), lambda p: square(p, 0.25), 0.1, 6, lowpass=0.35)
            add(t0 + step * beat / 4, pluck)
            add(t0 + (step + 3) * beat / 4, [v * 0.35 for v in pluck])
        if drums:
            for step in range(4):
                add(t0 + step * beat, tone(0.18, 130, 42, sine, 0.75, 4))
                add(t0 + (step + 0.5) * beat, tone(0.05, 8000, 8000, noise, 0.13, 5))
                if step % 2:
                    add(t0 + step * beat, tone(0.16, 900, 700, noise, 0.3, 5, lowpass=0.6))
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    save("pistol", mix(tone(0.14, 950, 220, lambda p: square(p, 0.3), 0.5, 5), tone(0.05, 3000, 3000, noise, 0.25, 5)), 0.55)
    save("shotgun", mix(tone(0.3, 900, 900, noise, 0.8, 7, lowpass=0.45), tone(0.22, 240, 55, square, 0.5, 5)), 0.8)
    save("laser", tone(0.1, 1700, 620, saw, 0.5, 4, lowpass=0.6), 0.4)
    save("enemy_shoot", tone(0.16, 420, 150, square, 0.5, 5, lowpass=0.4), 0.55)
    save("hit", mix(tone(0.07, 500, 180, square, 0.4, 5), tone(0.05, 3000, 3000, noise, 0.4, 6)), 0.5)
    save("explode", mix(tone(0.5, 900, 900, noise, 0.9, 6, lowpass=0.25), tone(0.4, 160, 38, sine, 0.8, 4)), 0.85)
    save("hurt", mix(tone(0.32, 520, 90, saw, 0.6, 3, lowpass=0.5), tone(0.12, 900, 900, noise, 0.5, 5)), 0.8)
    save("dash", tone(0.22, 900, 900, noise, 0.6, 3, attack=0.03, lowpass=0.3), 0.5)
    save("door", mix(tone(0.25, 90, 60, square, 0.5, 3, lowpass=0.2), (0.12, tone(0.2, 700, 700, noise, 0.4, 5, lowpass=0.3))), 0.6)
    save("pickup", mix(tone(0.12, note(24), note(24), sine, 0.5, 3), (0.07, tone(0.2, note(31), note(31), sine, 0.5, 4))), 0.55)
    save("upgrade", mix(*[(i * 0.07, tone(0.35, note(n), note(n), lambda p: square(p, 0.25), 0.3, 4, lowpass=0.5)) for i, n in enumerate([12, 16, 19, 24, 28])]), 0.55)
    save("charge", tone(0.5, 110, 420, saw, 0.5, 0.5, attack=0.1, lowpass=0.25), 0.6)
    save("roar", mix(tone(1.3, 110, 38, saw, 0.7, 2, attack=0.05, lowpass=0.2), tone(1.1, 163, 50, square, 0.4, 2, lowpass=0.2), tone(0.9, 900, 900, noise, 0.4, 3, lowpass=0.12)), 0.9)
    save("boss_death", mix(*[(i * 0.22, tone(0.7, 900, 900, noise, 0.8, 5, lowpass=0.22)) for i in range(5)], tone(2.0, 220, 28, saw, 0.6, 2, lowpass=0.2)), 0.9)
    save("win", mix(*[(i * 0.13, tone(0.9, note(n), note(n), lambda p: square(p, 0.25), 0.3, 3, lowpass=0.5)) for i, n in enumerate([12, 16, 19, 24, 19, 24, 28])]), 0.6)
    save("lose", mix(*[(i * 0.2, tone(0.7, note(n), note(n - 1), saw, 0.4, 3, lowpass=0.25)) for i, n in enumerate([12, 8, 5, 0])]), 0.7)
    save("ui", tone(0.05, note(36), note(36), sine, 0.4, 4), 0.4)
    minor = [[0, 3, 7, 10], [-4, 0, 3, 7], [-7, -4, 0, 5], [-5, -2, 2, 7]]
    save("music_station", song(84, 8, minor, [0, None, 2, None, 4, None, 3, None, 5, None, 2, None, 1, None, None, None], False, 0.05), 0.6)
    save("music_boss", song(138, 8, [[0, 3, 7], [0, 3, 8], [1, 5, 8], [-2, 2, 5]], [0, 2, 3, 2, 4, 2, 3, 1], True, 0.09), 0.7)
    save("crate", mix(tone(0.16, 700, 700, noise, 0.8, 5, lowpass=0.35), tone(0.1, 260, 120, square, 0.4, 5)), 0.6)
    save("shard", tone(0.09, note(36), note(43), sine, 0.5, 3), 0.45)
    save("block", mix(tone(0.12, 1500, 1100, square, 0.4, 5), tone(0.05, 3000, 3000, noise, 0.4, 6)), 0.5)
    save("sniper", mix(tone(0.3, 1900, 180, saw, 0.6, 4, lowpass=0.6), tone(0.12, 900, 900, noise, 0.6, 5)), 0.7)
    save("overload", mix(tone(1.1, 70, 900, saw, 0.4, 1, attack=0.05, lowpass=0.3), tone(0.9, 900, 900, noise, 0.8, 4, lowpass=0.2), tone(0.9, 170, 32, sine, 0.9, 3)), 0.9)
    save("slam", mix(tone(0.5, 120, 30, sine, 0.9, 3), tone(0.3, 900, 900, noise, 0.7, 6, lowpass=0.2)), 0.9)


if __name__ == "__main__":
    main()
