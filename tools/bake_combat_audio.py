"""Bake Brass & Aether's original, deterministic combat instruments.

Uses only Python's standard library. No recordings, samples, services or
third-party sounds are used. The seed, synthesis recipes and mix measurements
are retained in assets/audio/provenance.json for repeatable edits.
"""
from __future__ import annotations

import hashlib
import json
import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
ROOT = Path(__file__).resolve().parents[1] / "assets" / "audio"
TAU = math.tau


def smooth(x: float) -> float:
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)


def envelope(t: float, duration: float, attack=.004, decay=5.0) -> float:
    return smooth(t / attack) * math.exp(-decay * t / duration) * smooth((duration - t) / .025)


def synth(name: str, duration: float, recipe: str, seed: int) -> dict:
    rng = random.Random(seed)
    noise = [rng.uniform(-1, 1) for _ in range(math.ceil(RATE * duration))]
    low = band = phase = phase2 = 0.0
    values = []
    for i, raw in enumerate(noise):
        t, q = i / RATE, i / len(noise)
        low += .055 * (raw - low)
        band += .26 * (raw - band)
        air = raw - band
        mid = band - low
        end = smooth((duration - t) / .025)
        if recipe == "swish":
            swell = math.sin(math.pi * q) ** 1.9
            value = (.65 * mid + .20 * air) * swell * end
            value += .10 * math.sin(TAU * (320 * t + 160 * t * t)) * envelope(t, duration, .01, 4)
        elif recipe == "blade_heavy":
            value = (.8 * mid + .30 * low) * math.sin(math.pi * q) ** 1.4 * end
            value += .14 * math.sin(TAU * (125 * t - 45 * t * t)) * envelope(t, duration, .005, 5)
        elif recipe == "shot" or recipe.startswith("volley"):
            value = 0.0
            count = int(recipe.removeprefix("volley")) if recipe.startswith("volley") else 1
            for shot in range(count):
                delay, scale = shot * .035, 1 / (1 + shot * .65)
                s = t - delay
                if s >= 0:
                    crack = (air * .35 + mid * .8) * math.exp(-s * 75)
                    chest = math.sin(TAU * (180 * s + 35 * (1 - math.exp(-s * 50)))) * math.exp(-s * 36)
                    brass = math.sin(TAU * 1450 * s) * math.exp(-s * 95) * .09
                    value += scale * (crack + chest * .30 + brass) * smooth(s / .0015)
            value *= end
        elif recipe in ("fire", "explosion"):
            pulse = .72 + .28 * math.sin(TAU * 13 * t + .7 * math.sin(TAU * 7 * t))
            swell = envelope(t, duration, .04 if recipe == "fire" else .006, 2.7 if recipe == "fire" else 4.2)
            value = (.72 * low + .34 * mid + .03 * air) * pulse * swell
            if recipe == "explosion":
                value += .34 * math.sin(TAU * (62 * t + .7 * (1 - math.exp(-t * 40)))) * envelope(t, duration, .002, 6)
            else:
                value += .10 * math.sin(TAU * (125 * t + 220 * t * t)) * swell
        elif recipe in ("metal", "shield"):
            value = .16 * mid * envelope(t, duration, .0015, 13)
            for frequency, scale in [(487, .29), (811, .18), (1301, .11), (2017, .045)]:
                value += scale * math.sin(TAU * frequency * t) * envelope(t, duration, .001, 7 if recipe == "metal" else 3.8)
            if recipe == "shield":
                value += .18 * math.sin(TAU * 164 * t) * envelope(t, duration, .002, 5)
        elif recipe in ("body", "heavy"):
            value = (.50 * mid + .10 * air) * envelope(t, duration, .001, 12)
            pitch = 94 if recipe == "body" else 63
            value += .47 * math.sin(TAU * (pitch * t + .8 * (1 - math.exp(-t * 50)))) * envelope(t, duration, .002, 6)
            if recipe == "heavy":
                value += .16 * low * envelope(t, duration, .02, 4)
                value += .08 * math.sin(TAU * 207 * t) * envelope(t, duration, .001, 12)
        elif recipe in ("ward", "heal", "critical"):
            notes = {"ward": [392, 588, 784], "heal": [523.25, 659.25, 783.99], "critical": [1046.5, 1567.98, 2093.0]}[recipe]
            value = 0.0
            for index, frequency in enumerate(notes):
                delay = index * (.032 if recipe != "critical" else .008)
                s = t - delay
                if s >= 0:
                    value += (.25 / (1 + index * .5)) * math.sin(TAU * frequency * s) * envelope(s, duration - delay, .004, 5)
            if recipe == "ward":
                value += .12 * low * math.sin(math.pi * q) * end
            elif recipe == "critical":
                value += .13 * air * envelope(t, duration, .001, 22)
        elif recipe in ("teleport", "dash", "tether"):
            phase += TAU * (270 + 1150 * math.sin(math.pi * q) ** 2) / RATE
            value = (.18 * math.sin(phase) + .5 * mid) * math.sin(math.pi * q) ** 1.5 * end
            if recipe == "dash":
                value = .7 * mid * math.sin(math.pi * q) ** 1.7 * end
            elif recipe == "tether":
                value += .12 * math.sin(TAU * (700 * t - 550 * t * t)) * envelope(t, duration, .004, 6)
        elif recipe in ("charge_metal", "charge_magic"):
            phase += TAU * (135 + 380 * q ** 1.8) / RATE
            phase2 += TAU * (203 + 570 * q ** 1.8) / RATE
            swell = smooth(q / .75) * end
            value = (.19 * math.sin(phase) + .08 * math.sin(phase2) + .12 * mid) * swell
            if recipe == "charge_metal":
                value += .06 * math.sin(TAU * 900 * t) * (1 - q) * envelope(t, duration, .001, 12)
        elif recipe == "burn":
            value = (.5 * low + .20 * mid) * envelope(t, duration, .007, 6)
        elif recipe in ("seismic", "fracture"):
            value = .32 * mid * envelope(t, duration, .002, 12)
            value += .42 * math.sin(TAU * (54 * t + .9 * (1 - math.exp(-t * 32)))) * envelope(t, duration, .003, 5)
            if recipe == "seismic":
                value += .27 * low * math.sin(math.pi * q) ** .6 * end
                value += .10 * math.sin(TAU * 143 * t) * envelope(t, duration, .008, 4)
            else:
                for frequency, scale in [(601, .13), (997, .09), (1733, .05)]:
                    value += scale * math.sin(TAU * frequency * t) * envelope(t, duration, .001, 8)
                value += .18 * air * envelope(t, duration, .001, 24)
        elif recipe in ("gravity", "orbit"):
            phase += TAU * (155 + 680 * (1 - q) ** 2) / RATE
            value = .24 * math.sin(phase) * math.sin(math.pi * q) * end
            value += .16 * mid * math.sin(math.pi * q) ** 1.3 * end
            value += .14 * math.sin(TAU * 113 * t) * envelope(t, duration, .004, 4)
            if recipe == "orbit":
                value += .17 * math.sin(TAU * (965 * t + 2 * math.sin(TAU * 6 * t))) * envelope(t, duration, .002, 7)
        elif recipe in ("veil_cut", "veil_wisp"):
            phase += TAU * (420 + 1650 * q * (1 - q)) / RATE
            value = (.32 * mid + .1 * air) * math.sin(math.pi * q) ** 1.8 * end
            value += .10 * math.sin(phase) * math.sin(math.pi * q) * end
            if recipe == "veil_cut":
                value += .18 * math.sin(TAU * 1379 * t) * envelope(t, duration, .001, 11)
                value += .11 * air * envelope(t, duration, .001, 18)
            else:
                value += .14 * math.sin(TAU * 698.46 * t) * envelope(t, duration, .015, 4)
        elif recipe in ("brass", "choral"):
            notes = [261.63, 392.0, 523.25] if recipe == "brass" else [349.23, 440.0, 523.25]
            value = 0.0
            for index, frequency in enumerate(notes):
                s = max(0, t - index * .018)
                fundamental = math.sin(TAU * frequency * s)
                overtone = .18 * math.sin(TAU * frequency * 2 * s) if recipe == "brass" else .08 * math.sin(TAU * frequency * 3 * s)
                value += (.2 / (1 + index * .5)) * (fundamental + overtone) * envelope(s, duration - index * .018, .012, 4)
            value += .04 * mid * envelope(t, duration, .005, 8)
        elif recipe in ("tonic", "siphon", "bloom"):
            value = .10 * mid * envelope(t, duration, .002, 13)
            for index, frequency in enumerate([659.25, 880.0, 1318.5]):
                s = t - index * (.025 if recipe == "tonic" else .01)
                if s >= 0:
                    value += (.2 / (1 + index * .5)) * math.sin(TAU * frequency * s) * envelope(s, duration - index * .025, .003, 6)
            if recipe == "siphon":
                phase += TAU * (180 + 700 * q) / RATE
                value += (.22 * math.sin(phase) + .16 * low) * math.sin(math.pi * q) * end
            elif recipe == "bloom":
                value += (.24 * air + .18 * mid) * envelope(t, duration, .001, 14)
                value += .11 * math.sin(TAU * 196 * t) * envelope(t, duration, .003, 6)
        elif recipe in ("rune", "sigil"):
            value = .13 * mid * envelope(t, duration, .001, 15)
            for frequency, scale in [(293.66, .23), (587.33, .16), (1174.66, .09)]:
                value += scale * math.sin(TAU * frequency * t) * envelope(t, duration, .002, 5)
            if recipe == "rune":
                value += .25 * math.sin(TAU * 73.42 * t) * envelope(t, duration, .001, 7)
                value += .13 * air * envelope(t, duration, .001, 20)
            else:
                value += .10 * math.sin(TAU * (1760 * t + 360 * t * t)) * envelope(t, duration, .003, 7)
        else:
            raise ValueError(recipe)
        values.append(math.tanh(value * 1.3))
    # Remove DC and guarantee 25 ms feathered tails: no hard cuts or clicks.
    dc = sum(values) / len(values)
    values = [(v - dc) * smooth(i / (RATE * .0015)) * smooth((len(values) - 1 - i) / (RATE * .015)) for i, v in enumerate(values)]
    peak = max(abs(v) for v in values)
    values = [v / peak * .82 for v in values]
    pcm = b"".join(struct.pack("<h", round(v * 32767)) for v in values)
    path = ROOT / (name + ".wav")
    with wave.open(str(path), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(pcm)
    return {"file": path.name, "recipe": recipe, "seed": seed, "duration_seconds": len(values) / RATE,
            "peak": round(max(abs(v) for v in values), 6), "rms": round(math.sqrt(sum(v*v for v in values)/len(values)), 6),
            "sha256": hashlib.sha256(path.read_bytes()).hexdigest()}


def main() -> None:
    ROOT.mkdir(parents=True, exist_ok=True)
    sounds = [("blade_swish", .22, "swish"), ("blade_heavy", .40, "blade_heavy"),
              ("rifle_shot", .22, "shot"), ("volley_shot", .32, "volley3"),
              ("double_shot", .28, "volley2"), ("volley_four", .36, "volley4"),
              ("volley_five", .40, "volley5"), ("volley_six", .44, "volley6"),
              ("flame_whoosh", .58, "fire"), ("flame_burst", .64, "explosion"),
              ("metal_impact", .21, "metal"), ("body_impact", .18, "body"),
              ("heavy_impact", .48, "heavy"), ("shield_block", .38, "shield"),
              ("ward_gain", .40, "ward"), ("critical", .32, "critical"),
              ("teleport", .38, "teleport"), ("dash", .25, "dash"),
              ("tether", .36, "tether"), ("heal", .48, "heal"),
              ("charge_metal", .60, "charge_metal"), ("charge_magic", .72, "charge_magic"),
              ("burn_tick", .18, "burn"),
              ("seismic_swing", .46, "seismic"), ("fracture_crack", .30, "fracture"),
              ("gravity_weave", .48, "gravity"), ("orbit_chime", .36, "orbit"),
              ("veil_cut", .26, "veil_cut"), ("veil_wisp", .40, "veil_wisp"),
              ("brass_crescendo", .58, "brass"), ("choral_note", .52, "choral"),
              ("tonic_chime", .38, "tonic"), ("siphon_draw", .42, "siphon"),
              ("flask_bloom", .33, "bloom"), ("rune_hammer", .37, "rune"),
              ("sigil_spark", .28, "sigil")]
    records = [synth(name, duration, recipe, 723110 + index * 101) for index, (name, duration, recipe) in enumerate(sounds)]
    provenance = {"authoring": "Original deterministic procedural synthesis; no recordings or external samples.",
                  "generator": "tools/bake_combat_audio.py", "sample_rate": RATE, "channels": 1, "pcm_bits": 16,
                  "runtime_mix": {"max_voices": 10, "max_voice_db": -18.5, "default_volume_percent": 55,
                                  "worst_case_linear_peak_at_100_percent": round(.82 * 10 ** (-18.5 / 20) * 10, 6)},
                  "sounds": records}
    (ROOT / "provenance.json").write_text(json.dumps(provenance, indent=2) + "\n", encoding="utf-8")
    print(f"Baked {len(records)} original combat instruments; bounded ten-voice peak {provenance['runtime_mix']['worst_case_linear_peak_at_100_percent']:.3f}.")


if __name__ == "__main__":
    main()
