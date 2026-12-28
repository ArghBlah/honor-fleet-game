#!/usr/bin/env python3
"""Build 365: Generate 24 studio-mastered 44.1 kHz 16-bit mono combat SFX WAVs (3 variants x Top 8 SFX).

Outputs to assets/audio/sfx/<kind>_01.wav .. _03.wav.
Uses numpy FFT convolution reverb, modal steel resonators, multi-band saturation,
and per-variant physical parameters so TacticalAudio plays rich, non-repetitive combat audio
with full AudioStreamPlayer2D stereo panning and zero startup synthesis overhead.
"""

from __future__ import annotations

import os
import wave
from pathlib import Path
import numpy as np

SR = 44100
OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "audio" / "sfx"


def pink_noise(rng: np.random.Generator, n: int) -> np.ndarray:
	"""1/f-shaped noise via FFT spectral weighting."""
	wn = rng.standard_normal(n)
	spec = np.fft.rfft(wn)
	freqs = np.fft.rfftfreq(n, 1.0 / SR)
	scale = np.ones_like(freqs)
	mask = freqs > 20.0
	scale[mask] = 1.0 / np.sqrt(freqs[mask] / 20.0)
	scale[0] = 0.0
	out = np.fft.irfft(spec * scale, n=n)
	return out / (np.max(np.abs(out)) + 1e-9)


def brown_noise(rng: np.random.Generator, n: int) -> np.ndarray:
	"""1/f^2 deep rumble noise via FFT spectral weighting."""
	wn = rng.standard_normal(n)
	spec = np.fft.rfft(wn)
	freqs = np.fft.rfftfreq(n, 1.0 / SR)
	scale = np.ones_like(freqs)
	mask = freqs > 18.0
	scale[mask] = 1.0 / (freqs[mask] / 18.0)
	scale[0] = 0.0
	out = np.fft.irfft(spec * scale, n=n)
	return out / (np.max(np.abs(out)) + 1e-9)


def fft_bandpass(sig: np.ndarray, lo_hz: float, hi_hz: float, slope: float = 4.0) -> np.ndarray:
	n = len(sig)
	spec = np.fft.rfft(sig)
	freqs = np.fft.rfftfreq(n, 1.0 / SR)
	hp = 1.0 / np.sqrt(1.0 + (lo_hz / np.maximum(freqs, 1.0)) ** (2.0 * slope))
	lp = 1.0 / np.sqrt(1.0 + (freqs / max(hi_hz, lo_hz + 10.0)) ** (2.0 * slope))
	resp = hp * lp
	resp[0] = 0.0
	return np.fft.irfft(spec * resp, n=n)


def fft_lowpass(sig: np.ndarray, hi_hz: float, slope: float = 4.0) -> np.ndarray:
	n = len(sig)
	spec = np.fft.rfft(sig)
	freqs = np.fft.rfftfreq(n, 1.0 / SR)
	lp = 1.0 / np.sqrt(1.0 + (freqs / max(hi_hz, 20.0)) ** (2.0 * slope))
	return np.fft.irfft(spec * lp, n=n)


def fft_highpass(sig: np.ndarray, lo_hz: float, slope: float = 3.0) -> np.ndarray:
	n = len(sig)
	spec = np.fft.rfft(sig)
	freqs = np.fft.rfftfreq(n, 1.0 / SR)
	hp = 1.0 / np.sqrt(1.0 + (lo_hz / np.maximum(freqs, 1.0)) ** (2.0 * slope))
	hp[0] = 0.0
	return np.fft.irfft(spec * hp, n=n)


def swept_bandpass_noise(rng: np.random.Generator, t: np.ndarray, fc_arr: np.ndarray, q: float = 1.8, use_pink: bool = True) -> np.ndarray:
	"""Time-varying resonant bandpass via 3-band crossfade + SVF-like envelope."""
	src = pink_noise(rng, len(t)) if use_pink else rng.standard_normal(len(t))
	# Fast 4-anchor multiband interpolation across frequency sweep
	anchors = np.geomspace(max(80.0, float(np.min(fc_arr))), max(300.0, float(np.max(fc_arr))), 5)
	out = np.zeros_like(t)
	log_fc = np.log(np.maximum(fc_arr, 40.0))
	log_anc = np.log(anchors)
	bw_ratio = max(0.32, 1.0 / max(q, 0.7))
	for i, a_hz in enumerate(anchors):
		lo = max(30.0, a_hz * (1.0 - bw_ratio * 0.55))
		hi = min(SR * 0.45, a_hz * (1.0 + bw_ratio * 0.85))
		band = fft_bandpass(src, lo, hi, slope=3.0)
		if i == 0:
			w = np.clip(1.0 - (log_fc - log_anc[0]) / max(log_anc[1] - log_anc[0], 1e-6), 0.0, 1.0)
		elif i == len(anchors) - 1:
			w = np.clip((log_fc - log_anc[-2]) / max(log_anc[-1] - log_anc[-2], 1e-6), 0.0, 1.0)
		else:
			w_l = np.clip((log_fc - log_anc[i - 1]) / max(log_anc[i] - log_anc[i - 1], 1e-6), 0.0, 1.0)
			w_r = np.clip(1.0 - (log_fc - log_anc[i]) / max(log_anc[i + 1] - log_anc[i], 1e-6), 0.0, 1.0)
			w = np.minimum(w_l, w_r)
		out += band * w
	return out


def convolve_hull_reverb(sig: np.ndarray, rng: np.random.Generator, decay_s: float = 0.22, wet: float = 0.24, bright_hz: float = 2800.0) -> np.ndarray:
	"""FFT convolution with a damped warship bulkhead/plate impulse response."""
	ir_len = max(256, int(decay_s * SR))
	t_ir = np.arange(ir_len) / SR
	ir = rng.standard_normal(ir_len) * np.exp(-t_ir / (decay_s * 0.34))
	# Inject distinct early bulkhead reflections
	for ms, amp in [(9.0, 0.55), (17.5, 0.42), (29.0, 0.30), (46.0, 0.20)]:
		idx = int(ms * 0.001 * SR)
		if idx < ir_len:
			ir[idx] += amp * (1.0 if rng.random() > 0.5 else -1.0)
	ir = fft_lowpass(ir, bright_hz, slope=2.0)
	ir /= np.sqrt(np.sum(ir * ir)) + 1e-9
	n_fft = 1 << int(np.ceil(np.log2(len(sig) + ir_len)))
	conv = np.fft.irfft(np.fft.rfft(sig, n_fft) * np.fft.rfft(ir, n_fft), n=n_fft)[: len(sig)]
	return sig + conv * wet


def modal_steel_ring(t: np.ndarray, rng: np.random.Generator, base_hz: float, n_modes: int = 8, decay_rate: float = 11.0) -> np.ndarray:
	"""Inharmonic metallic hull-plate modal bank."""
	ratios = [1.0, 1.58, 2.13, 2.74, 3.41, 4.19, 5.07, 6.22, 7.45, 8.91][:n_modes]
	out = np.zeros_like(t)
	for i, r in enumerate(ratios):
		f = base_hz * r * rng.uniform(0.96, 1.04)
		amp = (1.0 / (1.0 + 0.55 * i)) * rng.uniform(0.75, 1.2)
		dec = decay_rate * (1.0 + 0.32 * i)
		ph = rng.uniform(0.0, 2.0 * np.pi)
		out += np.sin(2.0 * np.pi * f * t + ph) * np.exp(-t * dec) * amp
	return out


def master_and_write(sig: np.ndarray, path: Path, target_peak: float = 0.89) -> None:
	# DC block + gentle sub-22Hz rumble trim + soft-clip mastering limiter + fade-out safety
	sig = fft_highpass(sig, 22.0, slope=2.0)
	fade_n = min(int(0.012 * SR), len(sig) // 6)
	if fade_n > 8:
		sig[-fade_n:] *= np.linspace(1.0, 0.0, fade_n)
	sig = np.tanh(sig * 1.15)
	peak = float(np.max(np.abs(sig))) + 1e-9
	sig = sig * (target_peak / peak)
	pcm = np.clip(np.round(sig * 32767.0), -32767, 32767).astype("<i2")
	path.parent.mkdir(parents=True, exist_ok=True)
	with wave.open(str(path), "wb") as wf:
		wf.setnchannels(1)
		wf.setsampwidth(2)
		wf.setframerate(SR)
		wf.writeframes(pcm.tobytes())


def synth_beam_graser(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 1.12 + 0.04 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	out = np.zeros(n)
	charge_t = 0.19 + 0.015 * variant
	sustain_end = dur - 0.24

	# 1. Magnetic capacitor spin-up (0 .. charge_t)
	m_c = t < charge_t
	tc = t[m_c]
	cu = tc / charge_t
	cf = 110.0 + (340.0 + 25.0 * variant) * (cu ** 2)
	ph_c = np.cumsum(2.0 * np.pi * cf / SR)
	c_env = (cu ** 1.4) * np.minimum(1.0, tc / 0.025)
	saw_c = 2.0 * ((ph_c / (2.0 * np.pi)) % 1.0) - 1.0
	out[m_c] += np.tanh((saw_c * 0.55 + np.sin(ph_c * 0.5) * 0.65) * c_env * 1.7) * 0.58

	# 2. Violent plasma crack + sustained tearing roar (charge_t .. sustain_end)
	m_b = (t >= charge_t) & (t < sustain_end)
	tb = t[m_b] - charge_t
	bu = tb / (sustain_end - charge_t)
	wn = rng.standard_normal(len(tb))
	pn = pink_noise(rng, len(tb))
	sub_f = 92.0 - 52.0 * np.minimum(1.0, tb * 16.0)
	sub_crack = np.sin(np.cumsum(2.0 * np.pi * sub_f / SR)) * np.exp(-tb * 15.0) * 1.35
	arc_crack = fft_highpass(wn, 1800.0) * np.exp(-tb * 40.0) * 1.15
	flut_hz = 16.5 + 2.2 * variant
	flutter = 0.78 + 0.22 * np.sin(2.0 * np.pi * flut_hz * tb)
	base_f = 60.0 + 3.5 * variant
	ph1 = 2.0 * np.pi * base_f * tb
	ph2 = np.cumsum(2.0 * np.pi * (base_f * 2.02 + 5.0 * np.sin(2.0 * np.pi * flut_hz * tb)) / SR)
	saw2 = 2.0 * ((ph2 / (2.0 * np.pi)) % 1.0) - 1.0
	fc_roar = 2100.0 - 1250.0 * bu + 320.0 * np.sin(2.0 * np.pi * flut_hz * tb)
	plasma_n = swept_bandpass_noise(rng, tb, np.clip(fc_roar, 550.0, 2600.0), q=1.5, use_pink=True)
	sus_env = np.minimum(1.0, tb / 0.012) * (1.0 - 0.18 * bu)
	roar = (np.sin(ph1) * 0.80 + saw2 * 0.52 + plasma_n * 1.25 + pn * 0.35) * flutter
	out[m_b] += np.tanh((roar * sus_env * 1.55 + sub_crack + arc_crack))

	# 3. Metallic resonator discharge tail
	m_t = t >= sustain_end
	tt = t[m_t] - sustain_end
	tu = tt / (dur - sustain_end)
	tf = (205.0 + 12.0 * variant) * (1.0 - 0.70 * tu)
	pht = np.cumsum(2.0 * np.pi * tf / SR)
	t_env = np.maximum(0.0, 1.0 - tu) ** 2.0
	out[m_t] += (np.sin(pht) * 0.55 + modal_steel_ring(tt, rng, 190.0 + 18.0 * variant, 6, 14.0) * 0.40) * t_env

	return convolve_hull_reverb(out, rng, decay_s=0.26, wet=0.25, bright_hz=2600.0)


def synth_beam_laser(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.60 + 0.03 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	# Sharp magnetic shutter snap + ionized high-energy sear
	wn = rng.standard_normal(n)
	snap = fft_bandpass(wn, 2000.0, 5600.0) * np.exp(-t * 58.0) * 1.25
	body_click = np.sin(2.0 * np.pi * (210.0 + 25.0 * variant) * t) * np.exp(-t * 42.0) * 0.65
	sear_env = np.minimum(1.0, np.maximum(0.0, t - 0.015) / 0.012) * (np.maximum(0.0, 1.0 - u) ** 1.65)
	fc = (4100.0 + 250.0 * variant) * (1.0 - 0.55 * u) * (1.0 + 0.12 * np.sin(2.0 * np.pi * (38.0 + 5.0 * variant) * t))
	sear_n = swept_bandpass_noise(rng, t, np.clip(fc, 1400.0, 5200.0), q=2.0, use_pink=False)
	f_buzz = 215.0 + 18.0 * variant
	buzz = np.tanh((np.sin(2.0 * np.pi * f_buzz * t) * 0.7 + np.sin(2.0 * np.pi * f_buzz * 2.01 * t) * 0.5) * 2.5)
	sig = np.tanh((snap + body_click + (sear_n * 1.35 + buzz * 0.45) * sear_env) * 1.35)
	return convolve_hull_reverb(sig, rng, decay_s=0.14, wet=0.18, bright_hz=4200.0)


def synth_missile_ripple(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.82 + 0.04 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	n_tubes = 5 + variant
	offsets = np.linspace(0.0, 0.28 + 0.03 * variant, n_tubes) + rng.uniform(-0.008, 0.008, n_tubes)
	offsets = np.clip(offsets, 0.0, 0.36)
	pops = np.zeros(n)
	env_sum = np.zeros(n)
	for off in offsets:
		dt = t - off
		m = dt >= 0.0
		dtm = dt[m]
		env_sum[m] += np.minimum(1.0, dtm / 0.010) * np.exp(-dtm * 5.0) * 0.40
		f_pop = 155.0 - 102.0 * np.minimum(1.0, dtm * 15.0)
		ph = np.cumsum(2.0 * np.pi * f_pop / SR)
		pops[m] += np.sin(ph) * np.exp(-dtm * 28.0) * 0.62
		pops[m] += rng.standard_normal(len(dtm)) * np.exp(-dtm * 75.0) * 0.28
	fc = (620.0 + 1850.0 * np.minimum(1.0, u * 1.4)) * (1.0 - 0.44 * u)
	whoosh = swept_bandpass_noise(rng, t, np.clip(fc, 280.0, 2700.0), q=1.3, use_pink=True)
	sub_roar = fft_lowpass(brown_noise(rng, n), 180.0) * env_sum * 1.25
	rail = modal_steel_ring(t, rng, 280.0 + 25.0 * variant, 5, 22.0) * 0.18
	sig = np.tanh((whoosh * env_sum * 1.55 + pops + sub_roar + rail) * np.minimum(1.0, (1.0 - u) / 0.14) * 1.25)
	return convolve_hull_reverb(sig, rng, decay_s=0.18, wet=0.20, bright_hz=2600.0)


def synth_missile_launch(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.56 + 0.03 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	env = np.minimum(1.0, t / 0.038) * (np.maximum(0.0, 1.0 - u) ** 1.45)
	sub_f = (78.0 + 6.0 * variant) - 44.0 * (u ** 0.6)
	thump = np.sin(np.cumsum(2.0 * np.pi * sub_f / SR)) * np.minimum(1.0, t / 0.010) * np.exp(-t * 8.2) * 0.95
	fc = np.where(u < 0.30, 320.0 + (1250.0 + 120.0 * variant) * (u / 0.30), (1570.0 + 120.0 * variant) - 1310.0 * ((u - 0.30) / 0.70))
	whoosh = swept_bandpass_noise(rng, t, np.clip(fc, 220.0, 2100.0), q=1.4, use_pink=True)
	rumble = fft_lowpass(pink_noise(rng, n), 340.0) * env * 1.25
	sig = np.tanh((thump + whoosh * env * 1.35 + rumble) * 1.32)
	return convolve_hull_reverb(sig, rng, decay_s=0.15, wet=0.18, bright_hz=2400.0)


def synth_pd_chatter(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.52 + 0.02 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	fire_end = dur - 0.085
	spin_env = np.minimum(1.0, t / 0.032) * np.where(t <= fire_end, 1.0, np.maximum(0.0, (dur - t) / 0.085) ** 1.35)
	fire_env = np.minimum(1.0, t / 0.016) * np.where(t <= fire_end, 1.0, np.exp(-(t - fire_end) * 32.0))
	cadence = 35.0 + 3.2 * variant
	shot_ph = (t * cadence) % 1.0
	shot_env = np.minimum(1.0, shot_ph / 0.05) * (0.28 + 0.72 * np.exp(-shot_ph * 3.6))
	sub_f = 152.0 - 94.0 * (shot_ph ** 0.52)
	recoil = np.sin(np.cumsum(2.0 * np.pi * sub_f / SR)) * shot_env * fire_env * 1.15
	hull_f = np.where(t <= fire_end, 74.0 + 3.0 * variant, 74.0 - 30.0 * np.clip((t - fire_end) / 0.085, 0.0, 1.0))
	rumble = np.sin(np.cumsum(2.0 * np.pi * hull_f / SR)) * spin_env * 0.62
	bark_f = 430.0 - 255.0 * (shot_ph ** 0.65)
	saw_bark = 2.0 * ((np.cumsum(bark_f / SR)) % 1.0) - 1.0
	pn = pink_noise(rng, n)
	bark = np.tanh((saw_bark * 0.65 + fft_bandpass(pn, 180.0, 560.0) * 1.25) * 2.6) * (0.35 + 0.65 * shot_env) * fire_env
	crack_n = fft_bandpass(rng.standard_normal(n), 1100.0, 3800.0)
	crack_env = np.minimum(1.0, shot_ph / 0.03) * np.exp(-shot_ph * 5.8)
	crack = crack_n * (0.25 + 1.15 * crack_env) * fire_env
	sig = np.tanh((recoil * 0.95 + rumble + bark * 0.85 + crack * 0.82) * spin_env * 1.38)
	return convolve_hull_reverb(sig, rng, decay_s=0.14, wet=0.22, bright_hz=3200.0)


def synth_sidewall_hit(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.40 + 0.03 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	env = np.minimum(1.0, t / 0.008) * (np.maximum(0.0, 1.0 - u) ** 1.65)
	fm_hz = 34.0 + 6.0 * variant
	carrier_f = np.clip((148.0 - 72.0 * u) + 38.0 * np.sin(2.0 * np.pi * fm_hz * t), 52.0, 210.0)
	ph = np.cumsum(2.0 * np.pi * carrier_f / SR)
	thrum = (np.sin(ph) * 0.82 + np.sin(ph * 1.51) * 0.42) * env
	wn = rng.standard_normal(n)
	spark_gate = np.where(np.abs(np.sin(2.0 * np.pi * (49.0 + 7.0 * variant) * t + np.sin(2.0 * np.pi * 17.0 * t))) > 0.68, 1.0, 0.14)
	crackle = fft_bandpass(wn, 2200.0, 6200.0) * spark_gate * np.exp(-t * 8.0) * 0.85
	shimmer = modal_steel_ring(t, rng, 520.0 + 55.0 * variant, 6, 15.0) * 0.34
	sig = np.tanh((thrum * 1.25 + crackle + shimmer) * 1.40)
	return convolve_hull_reverb(sig, rng, decay_s=0.16, wet=0.20, bright_hz=3800.0)


def synth_hull_impact(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.54 + 0.04 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	env = np.minimum(1.0, t / 0.004) * (np.maximum(0.0, 1.0 - u) ** 1.65)
	sub_f = (94.0 + 6.0 * variant) - 68.0 * (u ** 0.42)
	sub_slam = np.sin(np.cumsum(2.0 * np.pi * sub_f / SR)) * np.exp(-t * 7.5) * 1.15
	wn = rng.standard_normal(n)
	pn = pink_noise(rng, n)
	breach_snap = fft_highpass(wn, 950.0) * np.exp(-t * 48.0) * 1.10
	crunch = swept_bandpass_noise(rng, t, 760.0 - 520.0 * u, q=1.2, use_pink=True) * env * 1.35
	plates = modal_steel_ring(t, rng, 235.0 + 28.0 * variant, 9, 12.5) * 0.62
	# Secondary interior debris clatter at t ~ 0.08..0.24s
	deb = np.zeros(n)
	for di in range(3):
		dt = t - (0.07 + 0.055 * di + rng.uniform(0.0, 0.02))
		m = dt >= 0.0
		deb[m] += fft_bandpass(rng.standard_normal(int(np.sum(m))), 900.0, 3200.0) * np.exp(-dt[m] * 28.0) * 0.38
	sig = np.tanh((sub_slam + breach_snap + crunch + plates + deb + pn * 0.25 * env) * 1.38)
	return convolve_hull_reverb(sig, rng, decay_s=0.24, wet=0.26, bright_hz=2800.0)


def synth_ship_explode(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 1.55 + 0.10 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	wn = rng.standard_normal(n)
	pn = pink_noise(rng, n)
	bn = brown_noise(rng, n)

	# 1. Blinding flash crack transient
	flash = (wn * 1.15 + pn * 0.85) * np.exp(-t * 36.0)
	# 2. Colossal sub-bass pressure wave (56 -> 16 Hz)
	sub_f = (56.0 + 3.0 * variant) - 40.0 * (u ** 0.45)
	pressure = np.sin(np.cumsum(2.0 * np.pi * sub_f / SR)) * np.minimum(1.0, t / 0.016) * (np.maximum(0.0, 1.0 - u) ** 1.15) * 1.25
	# 3. Rolling multi-band shockwave thunder
	fc_roll = 1850.0 * ((1.0 - u * 0.90) ** 1.8) + 120.0
	thunder = swept_bandpass_noise(rng, t, np.clip(fc_roll, 120.0, 2000.0), q=1.0, use_pink=True)
	thunder_env = np.minimum(1.0, t / 0.010) * (np.maximum(0.0, 1.0 - u) ** 1.30) * (0.82 + 0.18 * np.sin(2.0 * np.pi * (7.5 + 1.5 * variant) * t))
	deep_bed = fft_lowpass(bn, 190.0) * thunder_env * 1.45
	# 4. Staggered secondary magazine cook-offs & tearing hull plates
	sec = np.zeros(n)
	for s_t, s_amp in [(0.16 + 0.04 * variant, 0.72), (0.42 + 0.06 * variant, 0.55), (0.76 + 0.05 * variant, 0.36)]:
		dt = t - s_t
		m = dt >= 0.0
		dtm = dt[m]
		sec[m] += (np.sin(2.0 * np.pi * (82.0 - 44.0 * np.minimum(1.0, dtm * 4.0)) * dtm) * np.exp(-dtm * 10.0) + rng.standard_normal(len(dtm)) * np.exp(-dtm * 30.0) * 0.65) * s_amp
	metal_tear = modal_steel_ring(t, rng, 145.0 + 18.0 * variant, 8, 6.5) * 0.35

	sig = np.tanh((flash * 1.25 + pressure + thunder * thunder_env * 1.35 + deep_bed + sec + metal_tear) * 1.32)
	return convolve_hull_reverb(sig, rng, decay_s=0.45, wet=0.32, bright_hz=1800.0)


GENERATORS = {
	"beam_graser": synth_beam_graser,
	"beam_laser": synth_beam_laser,
	"missile_ripple": synth_missile_ripple,
	"missile_launch": synth_missile_launch,
	"pd_chatter": synth_pd_chatter,
	"sidewall_hit": synth_sidewall_hit,
	"hull_impact": synth_hull_impact,
	"ship_explode": synth_ship_explode,
}


def main() -> None:
	OUT_DIR.mkdir(parents=True, exist_ok=True)
	total_bytes = 0
	for kind, fn in GENERATORS.items():
		for v in range(3):
			seed = (abs(hash(kind)) + (v + 1) * 7919) & 0xFFFFFFFF
			rng = np.random.default_rng(seed)
			sig = fn(rng, v)
			out_path = OUT_DIR / f"{kind}_{v + 1:02d}.wav"
			master_and_write(sig, out_path)
			total_bytes += out_path.stat().st_size
	print(f"Generated {len(GENERATORS) * 3} studio-mastered WAV files in {OUT_DIR} ({total_bytes / 1024.0:.1f} KB total)")


if __name__ == "__main__":
	main()
