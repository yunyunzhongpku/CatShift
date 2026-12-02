"""Prepare the bundled WAVs offline. See Resources/SoundCredits.txt for source files."""
import argparse
from hashlib import sha256
from math import gcd
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, resample_poly, sosfilt

RATE = 32000
RESOURCES = Path(__file__).resolve().parents[1] / "Resources"

# Pin the exact recordings used for the edits, including the source timecodes below.
RECORDINGS = {
    "yowl": ("815301_685620-hq.wav", "cc982d31631d42dbe593c6ba492ccf49a3900f6bb4d8a24ad7edb9b086c49d45"),
    "meow": ("Meow_of_a_Siamese_cat_-_freemaster2.wav", "c5ae80383913b599b697bdb03481807dce908b44497f68583183530c6490f9d4"),
    "purr": ("Jupey_purring.wav", "9d356fc48207a902a790fef901e1e5b14aaf3dc0cb22a1e38ea73b055ade4dac"),
    "trill": ("200336_3159560-hq.wav", "cac02658c5403de1c30a6dd2afac6da32b49b7157780c640122bf26796756ae8"),
}


def recording(folder, key):
    name, digest = RECORDINGS[key]
    path = folder / name
    rate, pcm = wavfile.read(path)
    # afconvert may write varying WAV metadata. Pin the decoded samples and rate.
    if key in ("yowl", "trill"):
        expected_rate = 44100 if key == "yowl" else RATE
        if rate != expected_rate or pcm.dtype != np.int16 or pcm.ndim != 1:
            raise ValueError(f"Expected mono {expected_rate} Hz 16-bit PCM: {name}")
        recorded = pcm.tobytes()
    else:
        recorded = path.read_bytes()
    if sha256(recorded).hexdigest() != digest:
        raise ValueError(f"Source recording differs from the credited version: {name}")
    samples = pcm.astype(float) / (float(np.iinfo(pcm.dtype).max) + 1)
    divisor = gcd(rate, RATE)
    return resample_poly(samples, RATE // divisor, rate // divisor)


def envelope(samples, attack, release):
    shaped = samples.copy()
    for edge, duration in ((shaped, attack), (shaped[::-1], release)):
        length = min(len(edge), round(duration * RATE))
        edge[:length] *= np.sin(np.linspace(0, np.pi / 2, length)) ** 2
    return shaped


def phrase(source, start, end, speed, highpass, lowpass, peak, attack, release):
    segment = source[round(start * RATE):round(end * RATE)]
    # Filter before speeding up a phrase to keep the shifted spectrum below Nyquist.
    band = butter(3, [highpass, min(lowpass, 0.47 * RATE / speed)], btype="bandpass",
                  fs=RATE, output="sos")
    clean = sosfilt(band, segment)
    positions = np.arange(0, len(clean) - 1, speed)
    pitched = np.interp(positions, np.arange(len(clean)), clean)
    shaped = envelope(pitched, attack, release)
    return peak * shaped / np.max(np.abs(shaped))


def mix(*parts):
    """Mix (seconds, mono samples, pan) with restrained stereo for laptop speakers."""
    length = max(round(offset * RATE) + len(samples) for offset, samples, _ in parts)
    stereo = np.zeros((length, 2))
    for offset, samples, pan in parts:
        start = round(offset * RATE)
        angle = (1 + pan) * np.pi / 4
        stereo[start:start + len(samples)] += samples[:, None] * [np.cos(angle), np.sin(angle)]
    return stereo


def save(name, samples):
    if not np.all(np.isfinite(samples)) or np.max(np.abs(samples)) >= 0.9:
        raise ValueError(f"Invalid mix or insufficient headroom: {name}")
    wavfile.write(RESOURCES / name, RATE, np.round(samples * 32767).astype("<i2"))


def render_cats(folder):
    yowl, meow, purr, trill = (recording(folder, key) for key in ("yowl", "meow", "purr", "trill"))

    # Two complete calls overlap briefly; a startled yelp rides the jump-back,
    # then the departing cat gets the last word.
    call = phrase(yowl, 75.76, 78.15, 1.07, 85, 6400, 0.43, 0.035, 0.10)
    reply = phrase(yowl, 106.45, 109.79, 1.22, 72, 6100, 0.46, 0.035, 0.12)
    startle = phrase(meow, 0.28, 0.64, 1.30, 180, 5200, 0.28, 0.006, 0.03)
    squeak = phrase(meow, 0.84, 1.05, 1.18, 180, 4400, 0.21, 0.008, 0.025)
    save("duel.wav", mix((0, call, -0.28), (1.70, reply, 0.28), (3.78, startle, -0.32),
                         (4.39, squeak, -0.40)))

    # The greeting meets the cheek touch; the purr fades as the cats part,
    # answered by one soft low trill. Leave Jupiter's breathing at its recorded speed.
    hello = phrase(meow, 0.78, 1.045, 1.18, 115, 4300, 0.21, 0.015, 0.045)
    rumble = phrase(purr, 1.65, 4.35, 1.0, 27, 3900, 0.51, 0.14, 0.32)
    parting = phrase(trill, 9.90, 10.22, 0.88, 180, 5200, 0.12, 0.012, 0.05)
    save("nuzzle.wav", mix((0, hello, 0.22), (0.18, rumble, -0.09), (2.80, parting, -0.12)))

    # A head pat earns a quiet purr; the paw greeting gets one soft trill under the bell.
    stroke = phrase(purr, 7.2, 8.1, 1.0, 27, 3900, 0.30, 0.08, 0.28)
    save("pet.wav", mix((0, stroke, 0.05)))
    return phrase(trill, 9.90, 10.22, 1.0, 200, 6000, 0.18, 0.006, 0.025)


def time_axis(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def render_props(trill):
    # A soft paw slap, two slightly detuned brass notes, and a greeting trill.
    t = time_axis(0.09)
    slap = 0.29 * np.exp(-53 * t) * np.sin(2 * np.pi * (235 * t - 620 * t**2))
    t = time_axis(0.46)
    bell = (np.sin(2 * np.pi * 1040 * t) + 0.35 * np.sin(2 * np.pi * 2093 * t))
    bell = envelope(0.21 * bell * np.exp(-9 * t), 0.006, 0.04)
    save("chime.wav", mix((0, slap, -0.1), (0.035, bell, 0.14), (0.14, bell * 0.42, 0.1),
                          (0.10, trill, -0.1)))

    # Two brittle bites, a pause, and a little low gulp.
    rng = np.random.default_rng(15)
    t = time_axis(0.075)
    crack = sosfilt(butter(2, [850, 6500], btype="bandpass", fs=RATE, output="sos"),
                    rng.uniform(-1, 1, len(t)))
    bite = envelope(0.64 * crack * np.exp(-56 * t), 0.002, 0.014)
    t = time_axis(0.14)
    gulp = 0.20 * np.sin(2 * np.pi * (318 * t - 635 * t**2)) * np.sin(np.pi * t / 0.14)**3
    save("crunch.wav", mix((0, bite, 0), (0.093, bite * 0.77, 0.08), (0.28, gulp, 0)))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("recordings", type=Path, help="directory containing the three credited WAVs")
    args = parser.parse_args()
    render_props(render_cats(args.recordings))
