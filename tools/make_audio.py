"""Renders every sound in assets/audio for Lost & Found.

All audio is synthesised from scratch by tools/audiokit.py (no samples, no
third-party recordings), so it is original and reproducible:

    python3 tools/make_audio.py          # needs numpy, scipy, soundfile

Sound effects are 16-bit mono WAV; the music loop is stereo Ogg Vorbis.
The four layers the blueprint asks for: tap (interface, turning the object
over), success (a detail found, a clue that fits, the reunion), failure (a
clue that doesn't fit, a wrong guess - both gentle) and ambience (the tune).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np

import audiokit as ak

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
KEY = 65  # F4 - the tune is in F major
fx = ak.SFX(key=KEY, voice="kalimba", scale="major")
low = ak.SFX(key=KEY - 12, voice="pluck", scale="major")
bell = ak.SFX(key=KEY + 12, voice="bell", scale="major")


def mono(parts):
    return ak._mono(parts)


SOUNDS = {
    # --- interface (tap layer)
    "tap": (low.tap(), dict(loud_db=-20)),
    "back": (low.back(), dict(loud_db=-20)),
    "toggle_on": (low.toggle(True), dict(loud_db=-20, max_len=0.25)),
    "toggle_off": (low.toggle(False), dict(loud_db=-20, max_len=0.25)),
    "flip": (fx.paper(), dict(loud_db=-21, max_len=0.35)),
    "pick": (fx.page(), dict(loud_db=-22, max_len=0.3)),
    # --- discovery (success layer)
    "found": (mono([(fx.pop(2), 0.0, 0.0), (bell.chime(4), 0.05, -5.0)]), dict(loud_db=-17, max_len=0.7, verb=0.2)),
    "fits": (mono([(fx.pickup(0), 0.0, 0.0), (fx.pickup(4), 0.08, -1.0)]), dict(loud_db=-17, max_len=0.6, verb=0.15)),
    "hint": (bell.chime(2), dict(loud_db=-20, max_len=0.8, verb=0.3)),
    "reunion": (bell.win(), dict(loud_db=-14, verb=0.35)),
    # --- not quite (failure layer: gentle, never a buzzer)
    "nope_soft": (low.tick(), dict(loud_db=-22, max_len=0.25)),
    "nope": (low.error(), dict(loud_db=-22, max_len=0.3)),
    "wrong": (mono([(low.thud(), 0.0, 0.0), (fx.pickup(-3), 0.06, -6.0)]), dict(loud_db=-19, max_len=0.5)),
}

# Ambience: a warm, unhurried tune for the counter.
THEME = dict(
    bpm=88, root=53, mode="major", bars=16, seed=1515, prog=[0, 5, 3, 4, 0, 5, 1, 4],
    reverb=dict(decay=1.4, bright=0.5, wet_db=-11), peak_db=-5.0,
    tracks=[
        dict(type="pad", gain=-28, send=0.4, kw=dict(cutoff=1300.0)),
        dict(type="bass", pattern="rootfifth", gain=-16),
        dict(type="arp", inst="pluck", pattern="broken8", gain=-21, oct=1, send=0.25),
        dict(type="melody", inst="kalimba", style="sing", gain=-18, oct=1, send=0.3),
        dict(type="drums", pattern="swing", gain=-24),
    ],
)


def main():
    os.makedirs(OUT, exist_ok=True)
    print(f"{'sound':16s} {'sec':>5s} {'peak':>7s} {'rms':>7s} {'centroid':>9s}")
    for name, (raw, opts) in SOUNDS.items():
        x = ak.finish_sfx(raw, **opts)
        assert np.isfinite(x).all() and len(x) > 200, name
        ak.save_wav(os.path.join(OUT, name + ".wav"), x)
        st = ak.stats(x)
        print(f"{name:16s} {st['sec']:5.2f} {st['peak_db']:7.1f} {st['rms_db']:7.1f} {st['centroid_hz']:9d}")
    song = ak.Song(THEME).render()
    assert np.isfinite(song).all()
    ak.save_ogg(os.path.join(OUT, "theme.ogg"), song)
    st = ak.stats(song)
    print(f"{'theme (music)':16s} {st['sec']:5.2f} {st['peak_db']:7.1f} {st['rms_db']:7.1f} {st['centroid_hz']:9d}")


if __name__ == "__main__":
    main()
