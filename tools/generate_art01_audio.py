import math
import os
import random
import struct
import subprocess
import wave

SR = 22050
ROOT = "assets/audio"
TMP = ".local/art01_audio_wav"
os.makedirs(TMP, exist_ok=True)
for sub in ["ambience", "sfx", "ui"]:
    os.makedirs(os.path.join(ROOT, sub), exist_ok=True)


def write_ogg(rel_path: str, samples: list[float]) -> None:
    wav_path = os.path.join(TMP, os.path.basename(rel_path).replace(".ogg", ".wav"))
    ogg_path = os.path.join(ROOT, rel_path)
    with wave.open(wav_path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        raw = bytearray()
        for s in samples:
            v = max(-32767, min(32767, int(s * 32767.0)))
            raw.extend(struct.pack("<h", v))
        wf.writeframes(bytes(raw))
    subprocess.run(
        ["ffmpeg", "-y", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "3", ogg_path],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=True,
    )


def lpf(samples: list[float], alpha: float) -> list[float]:
    out = []
    acc = 0.0
    for s in samples:
        acc += alpha * (s - acc)
        out.append(acc)
    return out


def loop_crossfade(samples: list[float], fade_n: int = 2000) -> list[float]:
    n = len(samples)
    out = samples[:]
    for i in range(fade_n):
        t = i / float(fade_n)
        out[i] = samples[i] * t + samples[n - fade_n + i] * (1.0 - t)
    return out[: n - fade_n]


def noise_loop(dur: float, alpha: float, mod_hz: float, amp: float, seed: int) -> list[float]:
    rng = random.Random(seed)
    n = int(SR * dur) + 2000
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    filt = lpf(raw, alpha)
    out = [filt[i] * amp * (0.75 + 0.25 * math.sin(2.0 * math.pi * mod_hz * i / SR)) for i in range(n)]
    return loop_crossfade(out, 2000)


def env_perc(dur: float, freq_start: float, freq_end: float, decay: float, noise_mix: float, amp: float, seed: int) -> list[float]:
    rng = random.Random(seed)
    n = int(SR * dur)
    out = []
    phase = 0.0
    nz_acc = 0.0
    for i in range(n):
        t = i / float(SR)
        f = freq_start + (freq_end - freq_start) * min(1.0, t / max(0.01, dur * 0.5))
        phase += 2.0 * math.pi * f / SR
        nz_acc += 0.25 * (rng.uniform(-1.0, 1.0) - nz_acc)
        env = math.exp(-t * decay) * min(1.0, t / 0.006)
        s = ((1.0 - noise_mix) * math.sin(phase) + noise_mix * nz_acc) * env * amp
        out.append(s)
    return out


# Ambience loops (3.5s seamless)
write_ogg("ambience/river_loop.ogg", noise_loop(3.5, 0.14, 0.35, 0.24, 101))
write_ogg("ambience/wind_loop.ogg", noise_loop(4.0, 0.04, 0.22, 0.20, 102))
write_ogg("ambience/rain_loop.ogg", noise_loop(3.5, 0.28, 0.15, 0.22, 103))

# Birds & insects
birds = noise_loop(3.5, 0.02, 0.2, 0.03, 104)
for offset in [0.4, 1.5, 2.6]:
    chirp = env_perc(0.14, 1900.0, 2600.0, 18.0, 0.05, 0.16, int(offset * 100))
    idx = int(offset * SR)
    for j, v in enumerate(chirp):
        if idx + j < len(birds):
            birds[idx + j] += v
write_ogg("ambience/birds_loop.ogg", birds)

insects = [0.04 * math.sin(2.0 * math.pi * 3600.0 * i / SR) * (0.5 + 0.5 * math.sin(2.0 * math.pi * 6.0 * i / SR)) for i in range(int(SR * 3.0))]
write_ogg("ambience/insects_loop.ogg", loop_crossfade(insects, 1000))

# Villager & livestock SFX
write_ogg("sfx/footstep_dirt.ogg", env_perc(0.12, 140.0, 75.0, 28.0, 0.70, 0.28, 201))
write_ogg("sfx/footstep_grass.ogg", env_perc(0.14, 180.0, 90.0, 24.0, 0.85, 0.22, 202))
write_ogg("sfx/timber_chop.ogg", env_perc(0.22, 240.0, 110.0, 18.0, 0.45, 0.42, 203))
write_ogg("sfx/wood_handle.ogg", env_perc(0.18, 190.0, 120.0, 22.0, 0.35, 0.32, 204))
write_ogg("sfx/build_impact.ogg", env_perc(0.24, 160.0, 85.0, 16.0, 0.35, 0.44, 205))
write_ogg("sfx/harvest_rustle.ogg", env_perc(0.25, 320.0, 160.0, 14.0, 0.85, 0.26, 206))
write_ogg("sfx/water_collect.ogg", env_perc(0.28, 380.0, 220.0, 12.0, 0.65, 0.28, 207))
write_ogg("sfx/cattle_call.ogg", env_perc(0.65, 135.0, 112.0, 3.2, 0.10, 0.30, 208))
write_ogg("sfx/cattle_step.ogg", env_perc(0.15, 110.0, 65.0, 22.0, 0.60, 0.24, 209))

# Restrained UI audio
write_ogg("ui/ui_click.ogg", env_perc(0.06, 520.0, 440.0, 45.0, 0.05, 0.22, 301))
write_ogg("ui/ui_place.ogg", env_perc(0.16, 280.0, 190.0, 20.0, 0.20, 0.32, 302))
write_ogg("ui/ui_invalid.ogg", env_perc(0.18, 210.0, 155.0, 16.0, 0.05, 0.26, 303))
write_ogg("ui/ui_complete.ogg", env_perc(0.32, 440.0, 660.0, 8.0, 0.0, 0.26, 304))
write_ogg("ui/ui_notify.ogg", env_perc(0.20, 480.0, 540.0, 14.0, 0.0, 0.22, 305))
print("AUDIO_GEN_OK")
