"""Builds assets/sounds/hallway_chatter.ogg: the corridor at the break, heard from a little way off.
A soft, muffled murmur of many voices (none of them clear enough to make out), the odd footsteps
(the game's own recordings) and now and then a locker door. Seamless loop. Seeded: same file
every run. Run: python3 tools/make_hall_murmur.py  (needs numpy, scipy and ffmpeg)."""
import os, subprocess, tempfile
import numpy as np
from scipy import signal

RATE = 22050
SECONDS = 36.0
FADE = 2.0  # The loop's tail is crossfaded into its head.
rng = np.random.default_rng(20261220)
HERE = os.path.dirname(os.path.abspath(__file__))
SOUNDS = os.path.join(HERE, "..", "assets", "sounds")

# Vowel formants (F1, F2) in Hz: a, e, i, o, u and a schwa.
VOWELS = [(750, 1200), (550, 1800), (320, 2300), (500, 900), (350, 800), (500, 1500)]


def resonate(x, freq, bandwidth):
    b, a = signal.iirpeak(freq / (RATE / 2), freq / bandwidth)
    return signal.lfilter(b, a, x)


def voice(length):
    """One person talking on and off: syllables of buzz through vowel formants."""
    out = np.zeros(length)
    f0_base = rng.uniform(105, 250)
    t = int(rng.uniform(0, 2.5) * RATE)
    while t < length:
        talk = int(rng.uniform(1.2, 4.0) * RATE)
        end = min(t + talk, length)
        while t < end:
            syllable = int(rng.uniform(0.11, 0.26) * RATE)
            n = min(syllable, length - t)
            if n <= 16:
                break
            phase_t = np.arange(n) / RATE
            f0 = f0_base * (1.0 + 0.12 * np.sin(2 * np.pi * rng.uniform(0.5, 1.5) * phase_t + rng.uniform(0, 6)))
            phase = np.cumsum(f0 / RATE)
            buzz = 2.0 * (phase % 1.0) - 1.0  # A sawtooth: the voice's buzz.
            buzz += 0.25 * rng.standard_normal(n)  # And some breath.
            f1, f2 = VOWELS[rng.integers(len(VOWELS))]
            sound = resonate(buzz, f1, 90) + 0.6 * resonate(buzz, f2, 140)
            envelope = np.sin(np.pi * np.arange(n) / n) ** 1.5
            out[t:t + n] += sound * envelope * rng.uniform(0.6, 1.0)
            t += n + int(rng.uniform(0.0, 0.06) * RATE)
        t = end + int(rng.uniform(0.4, 2.5) * RATE)
    return out


def locker(length):
    """A locker door shutting: a dull thump and a short metal ring."""
    n = int(0.7 * RATE)
    tt = np.arange(n) / RATE
    thump = np.sin(2 * np.pi * 85 * tt) * np.exp(-tt * 18)
    ring = sum(np.sin(2 * np.pi * f * tt) * np.exp(-tt * d) * g
               for f, d, g in [(410, 9, 0.5), (1130, 14, 0.3), (1870, 20, 0.2)])
    hit = rng.standard_normal(n) * np.exp(-tt * 60) * 0.5
    return thump + ring * 0.6 + hit


def footsteps():
    steps = []
    for i in range(5):
        path = os.path.join(SOUNDS, "footstep_%d.ogg" % i)
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"],
                             capture_output=True, check=True).stdout
        steps.append(np.frombuffer(raw, dtype=np.float32).astype(np.float64))
    return steps


def main():
    total = int((SECONDS + FADE) * RATE)
    mix = np.zeros(total)
    for _ in range(14):
        mix += voice(total) * rng.uniform(0.25, 1.0)  # (Some nearer, some further off.)
    mix /= np.max(np.abs(mix)) + 1e-9
    # Others walking past now and then.
    steps = footsteps()
    t = rng.uniform(1.0, 4.0)
    while t < SECONDS:
        for k in range(rng.integers(4, 9)):
            at = int((t + k * rng.uniform(0.48, 0.56)) * RATE)
            step = steps[rng.integers(len(steps))] * rng.uniform(0.25, 0.4)
            end = min(at + step.size, total)
            if at < total:
                mix[at:end] += step[:end - at]
        t += rng.uniform(5.0, 9.0)
    for at_seconds in rng.uniform(3.0, SECONDS - 3.0, 3):  # A few lockers.
        bang = locker(total) * 0.35
        at = int(at_seconds * RATE)
        end = min(at + bang.size, total)
        mix[at:end] += bang[:end - at]
    # Heard from down the corridor: muffled, with the hall's echo.
    b, a = signal.butter(4, 1000 / (RATE / 2), "low")
    mix = signal.lfilter(b, a, mix)
    b, a = signal.butter(2, 160 / (RATE / 2), "high")  # (No rumble: voices, not a hum.)
    mix = signal.lfilter(b, a, mix)
    tail = np.arange(int(0.8 * RATE)) / RATE
    echo = rng.standard_normal(tail.size) * np.exp(-tail * 6.0)
    wet = signal.fftconvolve(mix, echo)[:total]
    mix = 0.6 * mix + 0.4 * wet / (np.max(np.abs(wet)) + 1e-9) * np.max(np.abs(mix))
    # Seamless: the tail fades into the head.
    body = int(SECONDS * RATE)
    fade = total - body
    ramp = np.linspace(0.0, 1.0, fade)
    mix[:fade] = mix[:fade] * ramp + mix[body:] * (1.0 - ramp)
    mix = mix[:body]
    # Quiet and even: about -20 dB RMS, peaks well clear of clipping.
    mix *= 0.1 / (np.sqrt(np.mean(mix ** 2)) + 1e-9)
    mix = np.clip(mix, -0.9, 0.9)
    with tempfile.NamedTemporaryFile(suffix=".f32", delete=False) as raw:
        raw.write(mix.astype(np.float32).tobytes())
    out = os.path.join(SOUNDS, "hallway_chatter.ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", raw.name,
                    "-c:a", "libvorbis", "-q:a", "3", out], check=True)
    os.unlink(raw.name)
    print("wrote", out)


if __name__ == "__main__":
    main()
