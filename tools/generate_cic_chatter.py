#!/usr/bin/env python3
"""Generate authentic muffled military VHF/intercom CIC radio chatter WAV clips.

Stages:
  --stage say : Invoke macOS /usr/bin/say + /usr/bin/afconvert to synthesize raw 16 kHz mono WAVs in /tmp/cic_raw/
  --stage dsp : Apply pure-Python VHF cockpit bandpass, AGC/soft mic saturation, static bed, and PTT squelch
                into assets/audio/cic_chatter/{calm,active,enemy_hit,friendly_hit}/chatter_01..07.wav
  --stage all : Run both stages sequentially (default).
"""

import argparse
import math
import pathlib
import random
import shutil
import struct
import subprocess
import wave

SAMPLE_RATE = 16000
RAW_DIR = pathlib.Path("/tmp/cic_raw")
OUT_ROOT = pathlib.Path("assets/audio/cic_chatter")

# (voice, rate_wpm, phrase)
CLIPS = {
	"calm": [
		("Daniel", 180, "Passive array clear. No gravitic transients on the plot."),
		("Samantha", 186, "Impeller nodes nominal, wedge stability at one hundred percent."),
		("Karen", 178, "Helm confirms course steady, holding formation station."),
		("Moira", 184, "Watch section relieved. CIC standing by on tactical net."),
		("Tessa", 176, "Reactor output balanced. Capacitors fully charged."),
		("Rishi", 190, "Long-range telemetry nominal. Signal to noise ratio green."),
		("Daniel", 182, "All stations report green board. Awaiting flag orders."),
		("Samantha", 182, "Gravitic sensors sweeping clear. No hostile emissions."),
		("Karen", 184, "Wall formation aligned. Station keeping within tolerance."),
		("Moira", 178, "Tactical plot refreshed. Standing by for flag signal."),
		("Tessa", 180, "Sidewall emitters balanced port and starboard. Green board."),
		("Rishi", 186, "Communications net nominal. Laser links locked across division."),
	],
	"active": [
		("Daniel", 214, "Vampires inbound! Counter-missile tubes cycling to rapid."),
		("Samantha", 220, "Birds away, telemetry link locked on forward salvo."),
		("Karen", 210, "Point defense active, assigning cluster tracking solutions."),
		("Moira", 224, "E-W suite hot, spinning up active deception jammers."),
		("Tessa", 208, "Pods rolling clear, standby for drive ignition."),
		("Rishi", 218, "Time to intercept thirty seconds, firing solutions converging."),
		("Daniel", 216, "Missile tracking steady. Refreshing fire control plots."),
		("Samantha", 216, "Broadside batteries tracking! Stand by for beam range!"),
		("Karen", 220, "Rolling ship to bring starboard broadside to bear!"),
		("Moira", 214, "Telemetry link steady, guiding pods onto intercept vector."),
		("Tessa", 222, "Enemy salvos maneuvering! Re-tasking counter-missile arrays!"),
		("Rishi", 218, "Point defense lasers hot! Engaging incoming wave!"),
	],
	"enemy_hit": [
		("Daniel", 224, "Direct hits confirmed! Hostile sidewall collapsing."),
		("Samantha", 232, "Good kills! Warheads punching clean through their P-D."),
		("Karen", 218, "Secondary explosions spotted amidships on the target."),
		("Moira", 228, "Target decelerating hard. Impeller wedge destabilized."),
		("Tessa", 236, "Multiple penetrations! Enemy hull integrity dropping fast."),
		("Rishi", 222, "Salvo impact verified. Shifting fire to next contact."),
		("Daniel", 230, "Heavy damage confirmed! Keep rolling pods, press the advantage."),
		("Samantha", 228, "Grasers on target! Ripping through their forward armor!"),
		("Karen", 224, "Hostile drive wedge breaking up! Target dead in space!"),
		("Moira", 232, "Broadside volley landed! Secondary hull fires spotted!"),
		("Tessa", 226, "Good hit on the lead cruiser! Their fire control is offline!"),
		("Rishi", 230, "Warheads home! Hostile formation scattering under fire!"),
	],
	"friendly_hit": [
		("Daniel", 242, "Port sidewall down! Brace for impact!"),
		("Samantha", 250, "Hull breach deck four! Damage control teams respond!"),
		("Karen", 238, "Counter-missiles overwhelmed! Leakers coming straight in!"),
		("Moira", 248, "Taking heavy fire! Roll the ship, present the starboard wedge!"),
		("Tessa", 244, "Broadside battery offline! Emergency bulkheads sealing!"),
		("Rishi", 252, "Direct hit aft! Losing impeller node pressure!"),
		("Daniel", 246, "Incoming impacts! Seal compartments, all hands brace!"),
		("Samantha", 246, "Starboard sidewall collapsing! Diverting emergency power!"),
		("Karen", 242, "Secondary fires deck six! Seal the bulkhead doors!"),
		("Moira", 250, "Laser cluster three destroyed! Damage control to midships!"),
		("Tessa", 244, "Hull integrity dropping! Roll wedge toward the threat!"),
		("Rishi", 248, "Direct graser strike! Rerouting bridge telemetry now!"),
	],
}


def biquad_coeffs(kind: str, fc: float, q: float, gain_db: float = 0.0) -> tuple:
	w0 = 2.0 * math.pi * fc / SAMPLE_RATE
	cos_w0 = math.cos(w0)
	sin_w0 = math.sin(w0)
	alpha = sin_w0 / (2.0 * q)
	if kind == "hp":
		b0 = (1.0 + cos_w0) * 0.5
		b1 = -(1.0 + cos_w0)
		b2 = (1.0 + cos_w0) * 0.5
		a0 = 1.0 + alpha
		a1 = -2.0 * cos_w0
		a2 = 1.0 - alpha
	elif kind == "lp":
		b0 = (1.0 - cos_w0) * 0.5
		b1 = 1.0 - cos_w0
		b2 = (1.0 - cos_w0) * 0.5
		a0 = 1.0 + alpha
		a1 = -2.0 * cos_w0
		a2 = 1.0 - alpha
	elif kind == "peak":
		a_amp = 10.0 ** (gain_db / 40.0)
		b0 = 1.0 + alpha * a_amp
		b1 = -2.0 * cos_w0
		b2 = 1.0 - alpha * a_amp
		a0 = 1.0 + alpha / a_amp
		a1 = -2.0 * cos_w0
		a2 = 1.0 - alpha / a_amp
	elif kind == "bp":
		b0 = alpha
		b1 = 0.0
		b2 = -alpha
		a0 = 1.0 + alpha
		a1 = -2.0 * cos_w0
		a2 = 1.0 - alpha
	else:
		raise ValueError(f"Unknown filter kind: {kind}")
	return (b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0)


def apply_biquad(samples: list, coeffs: tuple) -> list:
	b0, b1, b2, a1, a2 = coeffs
	x1 = 0.0
	x2 = 0.0
	y1 = 0.0
	y2 = 0.0
	out = [0.0] * len(samples)
	for i, x0 in enumerate(samples):
		y0 = b0 * x0 + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x0
		y2 = y1
		y1 = y0
		out[i] = y0
	return out


def read_wav_mono(path: pathlib.Path) -> list:
	with wave.open(str(path), "rb") as w:
		n = w.getnframes()
		raw = w.readframes(n)
		vals = struct.unpack(f"<{n}h", raw)
		return [v / 32768.0 for v in vals]


def write_wav_mono(path: pathlib.Path, samples: list) -> None:
	path.parent.mkdir(parents=True, exist_ok=True)
	pcm = bytearray()
	for s in samples:
		iv = int(round(max(-1.0, min(1.0, s)) * 32767.0))
		pcm.extend(struct.pack("<h", iv))
	with wave.open(str(path), "wb") as w:
		w.setnchannels(1)
		w.setsampwidth(2)
		w.setframerate(SAMPLE_RATE)
		w.writeframes(bytes(pcm))


def trim_silence(samples: list, thresh: float = 0.015) -> list:
	first = 0
	last = len(samples) - 1
	while first < len(samples) and abs(samples[first]) < thresh:
		first += 1
	while last > first and abs(samples[last]) < thresh:
		last -= 1
	lead = int(0.015 * SAMPLE_RATE)
	tail = int(0.025 * SAMPLE_RATE)
	start = max(0, first - lead)
	end = min(len(samples), last + tail)
	return samples[start:end] if end > start else samples


def process_radio_dsp(samples: list, tier: str, seed_idx: int) -> list:
	rng = random.Random(hash((tier, seed_idx)) & 0xFFFFFFFF)
	sig = trim_silence(samples)
	if not sig:
		return []

	# 1. Multi-station VHF / headset EQ profile (odd = close bridge headset, even = distant engineering/DC handset)
	is_distant = (seed_idx % 2 == 0)
	if is_distant:
		hp1 = biquad_coeffs("hp", 460.0, 0.78)
		hp2 = biquad_coeffs("hp", 460.0, 0.78)
		lp1 = biquad_coeffs("lp", 2100.0, 0.78)
		lp2 = biquad_coeffs("lp", 2100.0, 0.78)
		pk = biquad_coeffs("peak", 1250.0, 1.35, 3.8)
	else:
		hp1 = biquad_coeffs("hp", 380.0, 0.75)
		hp2 = biquad_coeffs("hp", 380.0, 0.75)
		lp1 = biquad_coeffs("lp", 2450.0, 0.75)
		lp2 = biquad_coeffs("lp", 2450.0, 0.75)
		pk = biquad_coeffs("peak", 1450.0, 1.3, 4.5)
	sig = apply_biquad(sig, hp1)
	sig = apply_biquad(sig, hp2)
	sig = apply_biquad(sig, lp1)
	sig = apply_biquad(sig, lp2)
	sig = apply_biquad(sig, pk)

	# 2. Smooth RMS AGC / mic compression + warm soft clipping
	rms_env = 0.08
	att = 0.020
	rel = 0.0025
	comp = [0.0] * len(sig)
	sat_drive = 2.45 if is_distant else 2.15
	for i, x in enumerate(sig):
		ax = abs(x)
		if ax > rms_env:
			rms_env += att * (ax - rms_env)
		else:
			rms_env += rel * (ax - rms_env)
		gain = min(3.2, 0.16 / max(0.035, rms_env))
		comp[i] = math.tanh(x * gain * sat_drive)

	# 3. Subtle keyed carrier static bed + occasional tiny radio crackles
	noise_level = 0.030
	if tier == "friendly_hit":
		noise_level = 0.044
	elif tier == "enemy_hit":
		noise_level = 0.036
	elif tier == "calm":
		noise_level = 0.026
	if is_distant:
		noise_level += 0.008
	raw_noise = [rng.uniform(-1.0, 1.0) for _ in range(len(comp))]
	bp_noise = biquad_coeffs("bp", 1350.0, 0.9)
	filt_noise = apply_biquad(raw_noise, bp_noise)

	for i in range(len(comp)):
		pop = 0.0
		if rng.random() < 0.00055:
			pop = rng.uniform(-0.22, 0.22)
		comp[i] = comp[i] * 0.92 + filt_noise[i] * (noise_level * 2.8) + pop

	# 4. Crisp PTT key-on click (22 ms) + squelch tail (55 ms)
	n_on = int(0.022 * SAMPLE_RATE)
	on_raw = [rng.uniform(-1.0, 1.0) for _ in range(n_on)]
	on_bp = apply_biquad(on_raw, biquad_coeffs("bp", 2100.0, 1.6))
	ptt_on = []
	for i in range(n_on):
		u = i / float(max(1, n_on - 1))
		click = math.sin(2.0 * math.pi * 1650.0 * (i / SAMPLE_RATE)) * math.exp(-u * 18.0) * 0.45
		burst = on_bp[i] * math.sin(u * math.pi) * 0.55
		ptt_on.append(click + burst)

	n_off = int(0.055 * SAMPLE_RATE)
	off_raw = [rng.uniform(-1.0, 1.0) for _ in range(n_off)]
	off_bp = apply_biquad(off_raw, biquad_coeffs("bp", 2300.0, 1.2))
	ptt_off = []
	for i in range(n_off):
		u = i / float(max(1, n_off - 1))
		env = math.exp(-u * 4.5) * (1.0 - u)
		ptt_off.append(off_bp[i] * env * 0.85)

	combined = ptt_on + comp + ptt_off

	# 5. Final subtle lowpass smoothing & peak normalization to 0.68
	combined = apply_biquad(combined, biquad_coeffs("lp", 2900.0, 0.70))
	peak = max((abs(x) for x in combined), default=0.0)
	if peak > 0.001:
		norm = 0.68 / peak
		combined = [x * norm for x in combined]
	return combined


def stage_say(only_missing: bool = False) -> None:
	RAW_DIR.mkdir(parents=True, exist_ok=True)
	for tier, items in CLIPS.items():
		for idx, (voice, rate, phrase) in enumerate(items, start=1):
			out_wav = OUT_ROOT / tier / f"chatter_{idx:02d}.wav"
			if only_missing and out_wav.exists():
				continue
			aiff = RAW_DIR / f"{tier}_{idx:02d}.aiff"
			wav = RAW_DIR / f"{tier}_{idx:02d}.wav"
			subprocess.run(
				["/usr/bin/say", "-v", voice, "-r", str(rate), "-o", str(aiff), phrase],
				check=True,
			)
			subprocess.run(
				["/usr/bin/afconvert", "-f", "WAVE", "-d", f"LEI16@{SAMPLE_RATE}", "-c", "1", str(aiff), str(wav)],
				check=True,
			)
			if aiff.exists():
				aiff.unlink()
			print(f"[say] {wav.name} ({voice} @{rate}wpm)")


def stage_dsp(only_missing: bool = False) -> None:
	for tier, items in CLIPS.items():
		for idx in range(1, len(items) + 1):
			out_wav = OUT_ROOT / tier / f"chatter_{idx:02d}.wav"
			if only_missing and out_wav.exists():
				continue
			raw_wav = RAW_DIR / f"{tier}_{idx:02d}.wav"
			if not raw_wav.exists():
				raise FileNotFoundError(f"Missing raw WAV: {raw_wav}")
			samples = read_wav_mono(raw_wav)
			proc = process_radio_dsp(samples, tier, idx)
			write_wav_mono(out_wav, proc)
			dur = len(proc) / float(SAMPLE_RATE)
			max_amp = int(max((abs(x) for x in proc), default=0.0) * 32767.0)
			print(f"[dsp] {out_wav}  frames={len(proc)}  dur={dur:.2f}s  max_amp={max_amp}")


def main() -> None:
	parser = argparse.ArgumentParser(description="Generate CIC radio intercom chatter WAV clips.")
	parser.add_argument("--stage", choices=["say", "dsp", "all"], default="all")
	parser.add_argument("--only-missing", action="store_true", help="Skip clips that already exist under assets/audio/cic_chatter/.")
	args = parser.parse_args()
	if args.stage in ("say", "all"):
		stage_say(args.only_missing)
	if args.stage in ("dsp", "all"):
		stage_dsp(args.only_missing)
	if args.stage == "all" and RAW_DIR.exists():
		shutil.rmtree(RAW_DIR, ignore_errors=True)


if __name__ == "__main__":
	main()
