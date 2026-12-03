#!/usr/bin/env python3
"""Prepares the external CC0 assets (M11b) from their downloaded originals.

The originals are NOT stored in the repo. Download them (URLs in
docs/ASSET_LICENSES.md) into one folder with this layout and run:
    python3 tools/prepare_cc0_assets.py /path/to/originals

    originals/
      ambientcg/<AssetId>_1K-JPG.zip        textures (ambientCG, 1K-JPG)
      ffsl/Prepared SFX Library/...         The Free Firearm Sound Library
      Fantozzi-footsteps.7z (extracted)     -> Fantozzi-footsteps/ogg/*.ogg
      birds-isaiah658_0.ogg, crickets_1.mp3, park_ambience_wind.wav, rain/1.ogg

Textures are copied as-is (colour, OpenGL normal, roughness) to
assets/textures/cc0/ (non-square tiles repeated to square). Sounds are decoded with ffmpeg, cut, converted to mono
WAV and levelled to the peak/RMS of the generated sound they replace, so the
mix keeps its balance. Names listed in CC0_SOUNDS are skipped by
tools/generate_sfx.py. Requires numpy, Pillow and ffmpeg.
"""
import subprocess
import sys
import wave
import zipfile
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
TEX_OUT = ROOT / "assets" / "textures" / "cc0"
SFX_OUT = ROOT / "assets" / "audio" / "sfx"

# key used by tools/map_builder.gd -> ambientCG asset id
TEXTURES = {
    "ground": "Ground037",
    "plaster": "Plaster007",
    "stone": "Rock030",
    "concrete": "Concrete034",
    "wood": "Planks023A",
    "bark": "Bark014",
}
MAPS = {"Color": "albedo", "NormalGL": "normal", "Roughness": "roughness"}

FFSL = "ffsl/Prepared SFX Library"
FANTOZZI = "Fantozzi-footsteps/ogg"
# name -> (source, cut start s (None = first onset), length s, rate, level mode, low-pass Hz)
SOUNDS = {
    "shot_rifle": (f"{FFSL}/AR-15/D_32P.wav", None, 1.4, 44100, "peak", None),
    "shot_carbine": (f"{FFSL}/SKS/U_14P.wav", None, 1.2, 44100, "peak", None),
    "shot_dmr": (f"{FFSL}/Tikka/W_29P.wav", None, 1.8, 44100, "peak", None),
    "shot_distant": (f"{FFSL}/AK-47/C_31P.wav", None, 2.5, 44100, "peak", 1800),
    "footstep_0": (f"{FANTOZZI}/Fantozzi-SandL1.ogg", None, None, 44100, "peak", None),
    "footstep_1": (f"{FANTOZZI}/Fantozzi-SandR1.ogg", None, None, 44100, "peak", None),
    "footstep_2": (f"{FANTOZZI}/Fantozzi-SandL2.ogg", None, None, 44100, "peak", None),
    "footstep_3": (f"{FANTOZZI}/Fantozzi-SandR2.ogg", None, None, 44100, "peak", None),
    "amb_wind": ("park_ambience_wind.wav", 60.0, 20.0, 22050, "rms", None),
    "amb_birds": ("birds-isaiah658_0.ogg", 0.0, 30.0, 22050, "rms", None),
    "amb_crickets": ("crickets_1.mp3", 0.0, None, 22050, "rms", None),
    "amb_rain": ("rain/1.ogg", 0.0, None, 22050, "rms", None),
}
CC0_SOUNDS = set(SOUNDS)
LOOP_FADE = {"amb_wind": 1.5, "amb_birds": 0.5}  # sources not loopable as cut


def decode(path, rate):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(rate), "-f", "f32le", "-"],
        check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64)


def read_wav(path):
    with wave.open(str(path)) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16) / 32768.0
    return x


def write_wav(path, x, rate):
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(pcm.tobytes())


def lowpass(x, cutoff, rate):
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / rate)
    spec *= 1 / (1 + (f / cutoff) ** 4)
    return np.fft.irfft(spec, len(x))


def first_onset(x, rate):
    env = np.abs(x)
    i = int(np.argmax(env > env.max() * 0.25))
    return max(0, i - int(0.003 * rate))


def loop(x, fade_s, rate):
    n = int(fade_s * rate)
    head, body, tail = x[:n], x[n:-n], x[-n:]
    ramp = np.linspace(0, 1, n)
    return np.concatenate([tail * (1 - ramp) + head * ramp, body])


def prepare_sounds(src):
    for name, (rel, start, length, rate, mode, lp) in SOUNDS.items():
        x = decode(src / rel, rate)
        i = first_onset(x, rate) if start is None else int(start * rate)
        x = x[i:] if length is None else x[i:i + int(length * rate)]
        if lp:
            x = lowpass(x, lp, rate)
        if start is None:  # one-shots: short fade-in, fade-out over the last 30 %
            x[:32] *= np.linspace(0, 1, 32)
            k = int(len(x) * 0.3)
            x[-k:] *= np.linspace(1, 0, k) ** 2
        if name in LOOP_FADE:
            x = loop(x, LOOP_FADE[name], rate)
        old = read_wav(SFX_OUT / f"{name}.wav")
        if mode == "peak":
            x *= np.abs(old).max() / np.abs(x).max()
        else:
            x *= np.sqrt((old ** 2).mean()) / np.sqrt((x ** 2).mean())
        write_wav(SFX_OUT / f"{name}.wav", x, rate)
        print(f"{name}: {len(x) / rate:.2f} s from {rel}")


def square(path):
    """Repeats a 2:1 tile (e.g. Concrete034, 1024x512) so it is square: the
    triplanar projection scales U and V alike, and a 2:1 image would stretch."""
    img = Image.open(path)
    w, h = img.size
    if w == h:
        return
    out = Image.new(img.mode, (max(w, h), max(w, h)))
    for y in range(0, max(w, h), h):
        for x in range(0, max(w, h), w):
            out.paste(img, (x, y))
    out.save(path, quality=95)


def prepare_textures(src):
    TEX_OUT.mkdir(parents=True, exist_ok=True)
    for key, asset in TEXTURES.items():
        with zipfile.ZipFile(src / "ambientcg" / f"{asset}_1K-JPG.zip") as z:
            for suffix, kind in MAPS.items():
                data = z.read(f"{asset}_1K-JPG_{suffix}.jpg")
                out = TEX_OUT / f"{key}_{kind}.jpg"
                out.write_bytes(data)
                square(out)
        print(f"{key}: {asset}")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    originals = Path(sys.argv[1])
    prepare_textures(originals)
    prepare_sounds(originals)
