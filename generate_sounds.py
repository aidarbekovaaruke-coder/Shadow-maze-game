import wave
import struct
import math
import random
import os

SAMPLE_RATE = 44100

def write_wav(filename, samples, target_peak=0.95):
    os.makedirs(os.path.dirname(filename), exist_ok=True)
    with wave.open(filename, 'w') as wav:
        wav.setnchannels(1)  # mono
        wav.setsampwidth(2)  # 16-bit
        wav.setframerate(SAMPLE_RATE)
        max_val = max(max(abs(s) for s in samples), 1e-6)
        scale = 32767.0 * target_peak / max_val
        raw_bytes = bytearray()
        for s in samples:
            val = int(s * scale)
            val = max(-32768, min(32767, val))
            raw_bytes.extend(struct.pack('<h', val))
        wav.writeframes(raw_bytes)

def generate_click():
    # Warm, soft, organic wooden marimba / water droplet.
    # Gentle raised cosine attack (4ms) prevents any digital spike or pop.
    duration = 0.08
    num_samples = int(SAMPLE_RATE * duration)
    samples = []
    freq = 420.0  # Warm, grounded pitch (Ab4)
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        # Smooth raised-cosine attack
        attack = 0.5 * (1.0 - math.cos(math.pi * min(1.0, t / 0.004)))
        decay = math.exp(-t / 0.024)
        env = attack * decay
        # Pure soft fundamental + subtle warm overtone + gentle sub
        tone1 = math.sin(2.0 * math.pi * freq * t)
        tone2 = 0.12 * math.sin(2.0 * math.pi * (freq * 2.0) * t)
        body = 0.20 * math.sin(2.0 * math.pi * 110.0 * t) * math.exp(-t / 0.018)
        s = (tone1 + tone2) * env + body * env
        samples.append(s)
    return samples

def generate_char_select():
    # Calming celestial chime chord (D5 - F#5 - A5 - D6)
    duration = 0.36
    num_samples = int(SAMPLE_RATE * duration)
    samples = [0.0] * num_samples
    notes = [
        (0.00, 587.33),   # D5
        (0.05, 739.99),   # F#5
        (0.10, 880.00),   # A5
        (0.16, 1174.66),  # D6
    ]
    for note_start, freq in notes:
        start_idx = int(note_start * SAMPLE_RATE)
        for i in range(start_idx, num_samples):
            t = (i - start_idx) / SAMPLE_RATE
            attack = min(1.0, t / 0.004)
            decay = math.exp(-t / 0.08)
            env = attack * decay
            wave1 = math.sin(2.0 * math.pi * freq * t)
            wave2 = 0.25 * math.sin(2.0 * math.pi * freq * 2.0 * t)
            samples[i] += (wave1 + wave2) * env * 0.28
    return samples

def generate_toggle():
    # Soft dual-tone crystal chime (D5 -> A5), calming and tactile
    duration = 0.15
    num_samples = int(SAMPLE_RATE * duration)
    samples = [0.0] * num_samples
    notes = [(0.00, 587.33), (0.045, 880.00)]
    for note_start, freq in notes:
        start_idx = int(note_start * SAMPLE_RATE)
        for i in range(start_idx, num_samples):
            t = (i - start_idx) / SAMPLE_RATE
            attack = min(1.0, t / 0.003)
            decay = math.exp(-t / 0.038)
            env = attack * decay
            tone = math.sin(2.0 * math.pi * freq * t) + 0.18 * math.sin(2.0 * math.pi * freq * 2.0 * t)
            samples[i] += tone * env * 0.38
    return samples

def generate_back():
    # Calming, low warm wood tap (warm D3-G3 descent), gentle on the ears
    duration = 0.11
    num_samples = int(SAMPLE_RATE * duration)
    samples = []
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        attack = min(1.0, t / 0.004)
        decay = math.exp(-t / 0.034)
        env = attack * decay
        cur_freq = 220.0 - 45.0 * min(1.0, t / 0.06)
        tone = math.sin(2.0 * math.pi * cur_freq * t)
        body = 0.3 * math.sin(2.0 * math.pi * 95.0 * t) * math.exp(-t / 0.02)
        samples.append((tone * 0.7 + body * 0.3) * env)
    return samples

# === NEW TACTILE SOUNDS FOR BLOCKS 1 & 2 ===

def generate_moss_step(variant=1):
    duration = 0.14
    num_samples = int(SAMPLE_RATE * duration)
    samples = []
    random.seed(101 + variant * 17)
    base_freq = 140.0 if variant == 1 else 165.0
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        # Soft muffled rustle of moss/loam
        noise = (random.random() * 2.0 - 1.0) * math.exp(-t / 0.028)
        # Wet ground thud
        tone = math.sin(2.0 * math.pi * base_freq * math.exp(-t * 12.0) * t) * math.exp(-t / 0.045)
        # Subtle gravel crunch
        crunch = (random.random() * 2.0 - 1.0) * math.exp(-t / 0.012) * 0.4
        samples.append(noise * 0.55 + tone * 0.45 + crunch * 0.25)
    return samples

def generate_sword_swing():
    duration = 0.24
    num_samples = int(SAMPLE_RATE * duration)
    samples = []
    random.seed(777)
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        # Rising and swooping whoosh
        env = math.sin(math.pi * (t / duration)) ** 1.8
        freq = 620.0 * (1.0 - t / duration * 0.65)
        wind = math.sin(2.0 * math.pi * freq * t)
        noise = (random.random() * 2.0 - 1.0) * 0.45
        # Crystalline sharp blade whistle
        whistle = math.sin(2.0 * math.pi * 2100.0 * t) * 0.25 * math.exp(-abs(t - 0.08) / 0.04)
        sample = (wind * 0.65 + noise + whistle) * env
        samples.append(sample)
    return samples

def generate_dash():
    duration = 0.22
    num_samples = int(SAMPLE_RATE * duration)
    samples = []
    random.seed(888)
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        # Rapid vacuum intake -> air pop
        env = math.exp(-t / 0.07) * 0.95
        freq_sweep = 180.0 + 950.0 * math.exp(-t * 14.0)
        swoosh = math.sin(2.0 * math.pi * freq_sweep * t)
        noise = (random.random() * 2.0 - 1.0) * math.exp(-t / 0.045) * 0.7
        pop = math.sin(2.0 * math.pi * 320.0 * t) * math.exp(-t / 0.02) * 0.5
        samples.append((swoosh * 0.6 + noise + pop) * env)
    return samples

def generate_food_crunch():
    duration = 0.32
    num_samples = int(SAMPLE_RATE * duration)
    samples = [0.0] * num_samples
    random.seed(5432)
    # Three rapid bite crunches
    bites = [0.0, 0.025, 0.065]
    for b_start in bites:
        s_idx = int(b_start * SAMPLE_RATE)
        for i in range(s_idx, num_samples):
            t = (i - s_idx) / SAMPLE_RATE
            noise = (random.random() * 2.0 - 1.0) * math.exp(-t / 0.015)
            thud = math.sin(2.0 * math.pi * 280.0 * t) * math.exp(-t / 0.025)
            samples[i] += (noise * 0.6 + thud * 0.4) * 0.55
    # Warm soothing recovery chime tail
    chime_start = int(0.09 * SAMPLE_RATE)
    for i in range(chime_start, num_samples):
        t = (i - chime_start) / SAMPLE_RATE
        env = math.exp(-t / 0.12)
        tone1 = math.sin(2.0 * math.pi * 659.25 * t) # E5
        tone2 = math.sin(2.0 * math.pi * 987.77 * t) # B5
        samples[i] += (tone1 * 0.3 + tone2 * 0.15) * env
    return samples

def generate_coin_pentatonic(step):
    duration = 0.32
    num_samples = int(SAMPLE_RATE * duration)
    samples = [0.0] * num_samples
    # Pentatonic scale: C5, D5, E5, G5, A5, C6
    scale = [523.25, 587.33, 659.25, 783.99, 880.00, 1046.50]
    freq = scale[step % len(scale)]
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        env = math.exp(-t / 0.09)
        # Crystal bell timbre
        f1 = math.sin(2.0 * math.pi * freq * t)
        f2 = math.sin(2.0 * math.pi * freq * 2.0 * t) * 0.35
        f3 = math.sin(2.0 * math.pi * freq * 3.01 * t) * 0.18
        sparkle = math.sin(2.0 * math.pi * freq * 4.2 * t) * 0.12 * math.exp(-t / 0.03)
        samples[i] = (f1 + f2 + f3 + sparkle) * env
    return samples

def generate_energy_orb():
    duration = 0.42
    num_samples = int(SAMPLE_RATE * duration)
    samples = []
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        env = math.sin(math.pi * (t / duration)) ** 1.5
        # Deep resonant harmonic swell (180 Hz sweeping up to 280 Hz)
        freq = 180.0 + 100.0 * (t / duration)
        sub = math.sin(2.0 * math.pi * (freq * 0.5) * t) * 0.5
        body = math.sin(2.0 * math.pi * freq * t) * 0.7
        shimmer = math.sin(2.0 * math.pi * (freq * 3.0) * t) * 0.25 * (1.0 + 0.5 * math.sin(2.0 * math.pi * 18.0 * t))
        samples.append((sub + body + shimmer) * env)
    return samples

def generate_rank_up():
    duration = 1.15
    num_samples = int(SAMPLE_RATE * duration)
    samples = [0.0] * num_samples
    # Grand D-major shimmer chord: D4, A4, F#5, D6
    arpeggio = [
        (0.00, 293.66), # D4
        (0.08, 440.00), # A4
        (0.16, 739.99), # F#5
        (0.24, 1174.66), # D6
        (0.32, 1760.00)  # A6 shimmer
    ]
    for start_t, freq in arpeggio:
        s_idx = int(start_t * SAMPLE_RATE)
        for i in range(s_idx, num_samples):
            t = (i - s_idx) / SAMPLE_RATE
            env = math.exp(-t / 0.28)
            tone = math.sin(2.0 * math.pi * freq * t)
            harm = math.sin(2.0 * math.pi * freq * 2.0 * t) * 0.25
            samples[i] += (tone + harm) * env * 0.32
    return samples

def generate_giant_step():
    duration = 0.45
    num_samples = int(SAMPLE_RATE * duration)
    samples = []
    random.seed(666)
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        # Deep seismic thud (55 Hz decaying)
        sub_bass = math.sin(2.0 * math.pi * 55.0 * math.exp(-t * 6.0) * t) * math.exp(-t / 0.12)
        # Stone friction rumble
        rumble = (random.random() * 2.0 - 1.0) * math.exp(-t / 0.06) * 0.4
        # Heavy floor impact
        impact = math.sin(2.0 * math.pi * 110.0 * t) * math.exp(-t / 0.04) * 0.6
        samples.append(sub_bass * 0.8 + rumble * 0.35 + impact * 0.5)
    return samples

def generate_secret_whisper():
    duration = 1.2
    num_samples = int(SAMPLE_RATE * duration)
    samples = []
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        # Ethereal glass chime flutter with gentle amplitude modulation
        mod = 0.5 + 0.5 * math.sin(2.0 * math.pi * 3.5 * t)
        chime1 = math.sin(2.0 * math.pi * 1320.0 * t) * 0.35
        chime2 = math.sin(2.0 * math.pi * 1760.0 * t) * 0.25
        chime3 = math.sin(2.0 * math.pi * 2640.0 * t) * 0.15
        air = (random.random() * 2.0 - 1.0) * 0.08 * math.exp(-((t - 0.6) ** 2) / 0.2)
        env = math.sin(math.pi * (t / duration)) ** 1.2
        samples.append((chime1 + chime2 + chime3 + air) * mod * env)
    return samples

def generate_hit_impact():
    duration = 0.14
    num_samples = int(SAMPLE_RATE * duration)
    samples = []
    random.seed(333)
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        # Sharp transient slice + body impact punch
        snap = (random.random() * 2.0 - 1.0) * math.exp(-t / 0.008) * 0.7
        body = math.sin(2.0 * math.pi * 160.0 * math.exp(-t * 15.0) * t) * math.exp(-t / 0.035) * 0.7
        metal = math.sin(2.0 * math.pi * 980.0 * t) * math.exp(-t / 0.02) * 0.35
        samples.append(snap + body + metal)
    return samples

def generate_shield_deflect():
    duration = 0.30
    num_samples = int(SAMPLE_RATE * duration)
    samples = []
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        # Ringing heavy steel plate deflection
        ring1 = math.sin(2.0 * math.pi * 740.0 * t) * math.exp(-t / 0.09) * 0.6
        ring2 = math.sin(2.0 * math.pi * 1480.0 * t) * math.exp(-t / 0.06) * 0.4
        clang = (random.random() * 2.0 - 1.0) * math.exp(-t / 0.006) * 0.5
        samples.append(ring1 + ring2 + clang)
    return samples

def generate_ambient_lofi():
    duration = 10.0
    num_samples = int(SAMPLE_RATE * duration)
    samples = [0.0] * num_samples
    random.seed(420)
    
    # 1. Warm organic wind & leaves bed
    wind_samples = [0.0] * num_samples
    last_val = 0.0
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        r = random.random() * 2.0 - 1.0
        # Low-pass filter for soft warm rumble
        last_val = last_val * 0.96 + r * 0.04
        wind_mod = 0.18 + 0.08 * math.sin(2.0 * math.pi * 0.2 * t)
        wind_samples[i] = last_val * wind_mod * 0.35

    # 2. Gentle D-minor Lo-Fi Felt Piano chords
    # Chord 1: Dm9 (D3, F3, A3, C4, E4) at 0.0s
    # Chord 2: Bbmaj7 (Bb2, D3, F3, A3) at 2.5s
    # Chord 3: Fmaj7 (F2, C3, E3, A3) at 5.0s
    # Chord 4: Gm9 (G2, Bb2, D3, F3, A3) at 7.5s
    chords = [
        (0.2, [146.83, 174.61, 220.00, 261.63, 329.63]),
        (2.7, [116.54, 146.83, 174.61, 220.00]),
        (5.2, [87.31, 130.81, 164.81, 220.00]),
        (7.7, [98.00, 116.54, 146.83, 174.61, 220.00])
    ]
    for chord_time, freqs in chords:
        s_idx = int(chord_time * SAMPLE_RATE)
        for freq in freqs:
            for i in range(s_idx, min(num_samples, s_idx + int(2.4 * SAMPLE_RATE))):
                t = (i - s_idx) / SAMPLE_RATE
                env = math.exp(-t / 0.85)
                # Gentle warm sine with subtle 2nd harmonic (felt piano)
                wave_p = math.sin(2.0 * math.pi * freq * t) + 0.22 * math.sin(2.0 * math.pi * freq * 2.0 * t)
                samples[i] += wave_p * env * 0.048

    # 3. Occasional delicate crystal wind chimes
    chimes = [
        (1.2, 1174.66), (3.8, 1479.98), (6.4, 1760.00), (8.9, 1318.51)
    ]
    for c_time, c_freq in chimes:
        s_idx = int(c_time * SAMPLE_RATE)
        for i in range(s_idx, min(num_samples, s_idx + int(1.2 * SAMPLE_RATE))):
            t = (i - s_idx) / SAMPLE_RATE
            env = math.exp(-t / 0.35)
            chime_w = math.sin(2.0 * math.pi * c_freq * t) + 0.3 * math.sin(2.0 * math.pi * c_freq * 2.0 * t)
            samples[i] += chime_w * env * 0.032

    # Mix wind bed into final output
    for i in range(num_samples):
        # Apply smooth loop crossfade at head and tail (0.4s)
        fade_len = int(0.4 * SAMPLE_RATE)
        fade = 1.0
        if i < fade_len:
            fade = i / fade_len
        elif i > num_samples - fade_len:
            fade = (num_samples - i) / fade_len
        samples[i] = (samples[i] + wind_samples[i]) * fade

    return samples

if __name__ == "__main__":
    write_wav("assets/sounds/ui_click.wav", generate_click(), target_peak=0.45)
    write_wav("assets/sounds/ui_char_select.wav", generate_char_select(), target_peak=0.55)
    write_wav("assets/sounds/ui_toggle.wav", generate_toggle(), target_peak=0.50)
    write_wav("assets/sounds/ui_back.wav", generate_back(), target_peak=0.45)

    # Step sounds
    write_wav("assets/sounds/sfx_step_moss_1.wav", generate_moss_step(1))
    write_wav("assets/sounds/sfx_step_moss_2.wav", generate_moss_step(2))

    # Combat & Action SFX
    write_wav("assets/sounds/sfx_sword_swing.wav", generate_sword_swing())
    write_wav("assets/sounds/sfx_dash.wav", generate_dash())
    write_wav("assets/sounds/sfx_food_crunch.wav", generate_food_crunch())
    write_wav("assets/sounds/sfx_energy_orb.wav", generate_energy_orb())
    write_wav("assets/sounds/sfx_rank_up.wav", generate_rank_up())
    write_wav("assets/sounds/sfx_hit_impact.wav", generate_hit_impact())
    write_wav("assets/sounds/sfx_shield_deflect.wav", generate_shield_deflect())

    # Pentatonic coins
    for i in range(5):
        write_wav(f"assets/sounds/sfx_coin_{i+1}.wav", generate_coin_pentatonic(i))

    # Spatial Audio Clues
    write_wav("assets/sounds/sfx_giant_step.wav", generate_giant_step())
    write_wav("assets/sounds/sfx_secret_whisper.wav", generate_secret_whisper())

    # Ambient Track
    write_wav("assets/sounds/ambient_lofi_loop.wav", generate_ambient_lofi())

    print("All audio assets successfully synthesized!")
