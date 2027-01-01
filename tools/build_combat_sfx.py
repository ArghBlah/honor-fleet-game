#!/usr/bin/env python3
"""Build 365 / Build 417 (Packet 18): Generate 99 studio-mastered 44.1 kHz 16-bit mono combat SFX WAVs
(3 variants x all 32 TacticalAudio SOUND_KINDS + ship_explode_capital tonnage sub-tail variants).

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


def synth_ship_explode_capital(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 2.05 + 0.12 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	wn = rng.standard_normal(n)
	pn = pink_noise(rng, n)
	bn = brown_noise(rng, n)

	# 1. Blinding fusion-bottle breach flash
	flash = (wn * 1.25 + pn * 0.95) * np.exp(-t * 28.0)
	# 2. Colossal capital-ship sub-tail pressure wave (46 -> 15 Hz)
	sub_f = (46.0 + 2.5 * variant) - 31.0 * (u ** 0.42)
	pressure = np.sin(np.cumsum(2.0 * np.pi * sub_f / SR)) * np.minimum(1.0, t / 0.022) * (np.maximum(0.0, 1.0 - u) ** 1.05) * 1.45
	# 3. Massive rolling shockwave thunder + infrasonic sub bed
	fc_roll = 1650.0 * ((1.0 - u * 0.92) ** 1.7) + 95.0
	thunder = swept_bandpass_noise(rng, t, np.clip(fc_roll, 95.0, 1800.0), q=0.95, use_pink=True)
	thunder_env = np.minimum(1.0, t / 0.014) * (np.maximum(0.0, 1.0 - u) ** 1.18) * (0.80 + 0.20 * np.sin(2.0 * np.pi * (5.5 + 1.1 * variant) * t))
	deep_bed = fft_lowpass(bn, 155.0) * thunder_env * 1.70
	# 4. 4 staggered capital magazine / reactor cook-offs
	sec = np.zeros(n)
	for s_t, s_amp in [(0.18 + 0.04 * variant, 0.85), (0.48 + 0.05 * variant, 0.72), (0.88 + 0.06 * variant, 0.54), (1.28 + 0.05 * variant, 0.36)]:
		dt = t - s_t
		m = dt >= 0.0
		dtm = dt[m]
		sec[m] += (np.sin(2.0 * np.pi * (72.0 - 40.0 * np.minimum(1.0, dtm * 3.5)) * dtm) * np.exp(-dtm * 7.5) + rng.standard_normal(len(dtm)) * np.exp(-dtm * 24.0) * 0.68) * s_amp
	metal_tear = modal_steel_ring(t, rng, 112.0 + 14.0 * variant, 10, 4.8) * 0.45

	sig = np.tanh((flash * 1.25 + pressure + thunder * thunder_env * 1.38 + deep_bed + sec + metal_tear) * 1.36)
	return convolve_hull_reverb(sig, rng, decay_s=0.62, wet=0.38, bright_hz=1550.0)


def synth_cm_launch(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.23 + 0.015 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	env = np.minimum(1.0, t / 0.010) * (np.maximum(0.0, 1.0 - u) ** 1.6)
	fc = np.where(u < 0.28, 840.0 + (1780.0 + 140.0 * variant) * (u / 0.28), (2620.0 + 140.0 * variant) - 2020.0 * ((u - 0.28) / 0.72))
	whoosh = swept_bandpass_noise(rng, t, np.clip(fc, 480.0, 3100.0), q=1.5, use_pink=False)
	pop_f = (142.0 + 12.0 * variant) - 78.0 * u
	pop = np.sin(np.cumsum(2.0 * np.pi * pop_f / SR)) * np.exp(-t * 28.0) * 0.68
	latch = modal_steel_ring(t, rng, 460.0 + 35.0 * variant, 4, 34.0) * 0.22
	sig = np.tanh((whoosh * env * 1.42 + pop + latch) * 1.32)
	return convolve_hull_reverb(sig, rng, decay_s=0.10, wet=0.15, bright_hz=3200.0)


def synth_cm_intercept(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.30 + 0.02 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	wn = rng.standard_normal(n)
	crack = fft_highpass(wn, 1200.0) * np.exp(-t * 54.0) * 1.35
	thud_f = (148.0 + 10.0 * variant) - 104.0 * (u ** 0.48)
	thud = np.sin(np.cumsum(2.0 * np.pi * thud_f / SR)) * np.exp(-t * 19.0) * 0.92
	shrapnel = swept_bandpass_noise(rng, t, np.clip(2500.0 - 1550.0 * u, 750.0, 2900.0), q=1.4, use_pink=False) * np.exp(-t * 11.0) * 0.92
	ping = modal_steel_ring(t, rng, 680.0 + 60.0 * variant, 5, 24.0) * 0.25
	sig = np.tanh((crack + thud + shrapnel + ping) * 1.40)
	return convolve_hull_reverb(sig, rng, decay_s=0.14, wet=0.18, bright_hz=3400.0)


def synth_ecm_hum(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.44 + 0.02 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	env = np.sin(np.pi * u) * (np.maximum(0.0, 1.0 - u) ** 0.42)
	lfo = 12.5 + 2.0 * variant
	fc = 960.0 + 510.0 * np.sin(2.0 * np.pi * lfo * t)
	wash = swept_bandpass_noise(rng, t, np.clip(fc, 380.0, 1750.0), q=1.7, use_pink=True)
	base_f = 90.0 + 4.0 * variant
	buzz = np.tanh((np.sin(2.0 * np.pi * base_f * t) * 0.70 + np.sin(2.0 * np.pi * base_f * 3.0 * t) * 0.28) * 1.9)
	sig = (wash * 1.20 + buzz * 0.52) * env
	return convolve_hull_reverb(sig, rng, decay_s=0.14, wet=0.16, bright_hz=2400.0)


def synth_ew_burst(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.60 + 0.03 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	env = np.minimum(1.0, t / 0.009) * (np.maximum(0.0, 1.0 - u) ** 1.38)
	emp_f = (114.0 + 8.0 * variant) - 86.0 * (u ** 0.44)
	thump = np.sin(np.cumsum(2.0 * np.pi * emp_f / SR)) * np.exp(-t * 8.8) * 1.05
	jam = swept_bandpass_noise(rng, t, np.clip(2450.0 - 2100.0 * (u ** 0.60), 320.0, 2600.0), q=1.5, use_pink=True)
	ring = 0.55 + 0.45 * np.sin(2.0 * np.pi * (34.0 + 4.0 * variant) * t)
	arc_n = fft_bandpass(rng.standard_normal(n), 1500.0, 4400.0)
	arc_gate = np.where(np.abs(np.sin(2.0 * np.pi * (45.0 + 6.0 * variant) * t + np.sin(2.0 * np.pi * 13.0 * t))) > 0.66, 1.0, 0.12)
	arc_zap = arc_n * arc_gate * np.exp(-t * 6.5) * 0.85
	sig = np.tanh((thump + jam * ring * env * 1.35 + arc_zap) * 1.42)
	return convolve_hull_reverb(sig, rng, decay_s=0.22, wet=0.24, bright_hz=3200.0)


def synth_ship_breakup(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.94 + 0.05 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	env = np.minimum(1.0, t / 0.028) * (np.maximum(0.0, 1.0 - u) ** 1.15)
	groan_f = (58.0 + 4.0 * variant) - 30.0 * u + 5.5 * np.sin(2.0 * np.pi * (6.2 + 0.8 * variant) * t)
	ph1 = np.cumsum(2.0 * np.pi * groan_f / SR)
	saw_g = 2.0 * ((ph1 / (2.0 * np.pi)) % 1.0) - 1.0
	groan = np.tanh((saw_g * 0.68 + np.sin(ph1 * 2.41) * 0.44 + np.sin(ph1 * 3.83) * 0.24) * 2.1) * env
	wn = rng.standard_normal(n)
	snap1 = np.exp(-np.abs(u - (0.20 + 0.03 * variant)) * 52.0) * (wn * 1.10 + np.sin(2.0 * np.pi * 165.0 * t) * 0.65)
	snap2 = np.exp(-np.abs(u - (0.54 + 0.04 * variant)) * 46.0) * (wn * 1.00 + np.sin(2.0 * np.pi * 128.0 * t) * 0.60)
	air_rush = swept_bandpass_noise(rng, t, np.clip(1750.0 - 1150.0 * u, 480.0, 1900.0), q=1.3, use_pink=False)
	air_rush *= np.minimum(1.0, np.maximum(0.0, u - 0.18) * 5.0) * (1.0 - u) * 0.90
	plates = modal_steel_ring(t, rng, 175.0 + 20.0 * variant, 8, 7.5) * 0.45
	sig = np.tanh((groan * 0.92 + snap1 * 1.15 + snap2 * 1.05 + air_rush + plates + pink_noise(rng, n) * 0.55 * env) * 1.32)
	return convolve_hull_reverb(sig, rng, decay_s=0.34, wet=0.28, bright_hz=2400.0)


def synth_sensor_ping(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.58 + 0.02 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	f0 = 775.0 + 14.0 * variant
	env = np.minimum(1.0, t / 0.005) * np.exp(-t * 6.2)
	body = np.sin(2.0 * np.pi * f0 * t) * 0.74 + np.sin(2.0 * np.pi * f0 * 2.0 * t) * 0.18 + np.sin(2.0 * np.pi * f0 * 3.0 * t) * 0.06
	click = fft_bandpass(rng.standard_normal(n), 1800.0, 4800.0) * np.exp(-t * 145.0) * 0.24
	ring = modal_steel_ring(t, rng, f0 * 1.5, 4, 14.0) * 0.12
	sig = body * env + click + ring
	return convolve_hull_reverb(sig, rng, decay_s=0.26, wet=0.22, bright_hz=3600.0)


def synth_ui_commit(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.125
	n = int(dur * SR)
	t = np.arange(n) / SR
	wn = rng.standard_normal(n)
	bp = fft_bandpass(wn, 1400.0, 3200.0)
	click_env = np.minimum(1.0, t / 0.0014) * np.exp(-t * 155.0)
	f_thud = (168.0 + 10.0 * variant) - 92.0 * np.minimum(1.0, t / 0.055)
	thud = np.sin(np.cumsum(2.0 * np.pi * f_thud / SR)) * np.exp(-t * 48.0) * 0.72
	latch2 = np.exp(-np.abs(t - (0.034 + 0.003 * variant)) * 210.0) * bp * 0.55
	return np.tanh((bp * 1.40 * click_env + thud + latch2) * 1.32)


def synth_ui_click(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.048
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	bp = fft_bandpass(rng.standard_normal(n), 2100.0 + 180.0 * variant, 4600.0)
	snap = bp * np.exp(-t * 168.0) * 1.40
	thud = np.sin(2.0 * np.pi * ((245.0 + 15.0 * variant) - 95.0 * u) * t) * np.exp(-t * 95.0) * 0.58
	return np.tanh((snap + thud) * 1.28)


def synth_pod_roll(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.28 + 0.02 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	env = np.minimum(1.0, t / 0.007) * (np.maximum(0.0, 1.0 - u) ** 1.75)
	th_f = (98.0 + 6.0 * variant) - 50.0 * (u ** 0.52)
	thunk = np.sin(np.cumsum(2.0 * np.pi * th_f / SR)) * np.exp(-t * 13.5) * 1.00
	rail = modal_steel_ring(t, rng, 215.0 + 22.0 * variant, 6, 22.0) * 0.45
	hiss = swept_bandpass_noise(rng, t, np.clip(1950.0 - 1100.0 * u, 650.0, 2200.0), q=1.5, use_pink=False)
	hiss *= np.minimum(1.0, np.maximum(0.0, t - 0.022) / 0.018) * np.exp(-np.maximum(0.0, t - 0.022) * 9.0) * 0.80
	sig = np.tanh((thunk + rail + hiss) * (0.45 + 0.55 * env) * 1.35)
	return convolve_hull_reverb(sig, rng, decay_s=0.14, wet=0.18, bright_hz=2600.0)


def synth_pod_ignite(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.84 + 0.04 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	roar_env = np.minimum(1.0, t / 0.050) * (np.maximum(0.0, 1.0 - u) ** 1.22)
	sub_f = (68.0 + 4.0 * variant) - 40.0 * (u ** 0.54)
	ph1 = np.cumsum(2.0 * np.pi * sub_f / SR)
	swell = np.zeros(n)
	for st_t in [0.00, 0.085 + 0.01 * variant, 0.18 + 0.015 * variant, 0.29 + 0.01 * variant]:
		dt = t - st_t
		m = dt >= 0.0
		swell[m] += np.minimum(1.0, dt[m] / 0.022) * np.exp(-dt[m] * 6.2)
	fc = np.clip(420.0 + swell * 480.0 - u * 220.0, 220.0, 1950.0)
	whoosh = swept_bandpass_noise(rng, t, fc, q=1.3, use_pink=True)
	deep = fft_lowpass(brown_noise(rng, n), 240.0) * roar_env * 1.45
	sig = np.tanh(((np.sin(ph1) * 0.95 + np.sin(ph1 * 1.98) * 0.34) * roar_env + whoosh * (0.55 + swell * 0.68) + deep) * 1.32)
	return convolve_hull_reverb(sig, rng, decay_s=0.22, wet=0.22, bright_hz=2400.0)


def synth_qship_unmask(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.54 + 0.03 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	env = np.minimum(1.0, t / 0.005) * (np.maximum(0.0, 1.0 - u) ** 0.85)
	wn = rng.standard_normal(n)
	bolt_pop = fft_highpass(wn, 850.0) * np.exp(-t * 56.0) * 1.05
	plate_f = (100.0 + 6.0 * variant) - 58.0 * np.minimum(1.0, t / 0.18)
	plate_sub = np.sin(np.cumsum(2.0 * np.pi * plate_f / SR)) * np.exp(-t * 12.5) * 0.95
	clang = modal_steel_ring(t, rng, 195.0 + 18.0 * variant, 8, 13.5) * 0.95
	clank_t = np.maximum(0.0, t - (0.15 + 0.015 * variant))
	clank_m = (t >= (0.15 + 0.015 * variant)).astype(np.float64)
	clank = (modal_steel_ring(clank_t, rng, 268.0 + 22.0 * variant, 5, 24.0) * 0.72 + wn * 0.45 * np.exp(-clank_t * 58.0)) * clank_m
	cap_u = np.clip((t - 0.10) / (dur - 0.10), 0.0, 1.0)
	cap_env = (t >= 0.10).astype(np.float64) * np.sin(np.pi * cap_u) * 0.85
	cap_ph = np.cumsum(2.0 * np.pi * (62.0 + 92.0 * cap_u) / SR)
	cap_saw = 2.0 * ((cap_ph / (2.0 * np.pi)) % 1.0) - 1.0
	cap_rumble = (np.sin(cap_ph) * 0.62 + fft_lowpass(cap_saw * 0.70 + pink_noise(rng, n) * 0.55, 950.0) * 0.78) * cap_env
	sig = np.tanh((bolt_pop + plate_sub + clang + clank + cap_rumble) * (0.45 + 0.55 * env) * 1.38)
	return convolve_hull_reverb(sig, rng, decay_s=0.22, wet=0.24, bright_hz=3000.0)


def synth_comms_chirp(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.10
	n = int(dur * SR)
	t = np.arange(n) / SR
	sq = fft_bandpass(rng.standard_normal(n), 1600.0, 3200.0) * np.exp(-t * 48.0) * 0.58
	p1_env = np.minimum(1.0, t / 0.002) * np.exp(-t * 58.0)
	p2_t = np.maximum(0.0, t - 0.032)
	p2_env = (t >= 0.032).astype(np.float64) * np.minimum(1.0, p2_t / 0.002) * np.exp(-p2_t * 64.0)
	f1 = 1360.0 + 35.0 * variant
	f2 = 1820.0 + 40.0 * variant
	pip = np.sin(2.0 * np.pi * f1 * t) * p1_env * 0.36 + np.sin(2.0 * np.pi * f2 * p2_t) * p2_env * 0.30
	return np.tanh((sq + pip) * 1.18)


def synth_comms_order(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.115
	n = int(dur * SR)
	t = np.arange(n) / SR
	wn = rng.standard_normal(n)
	sq = fft_bandpass(wn, 1450.0, 3000.0) * np.exp(-t * 42.0) * 0.46
	ptt = wn * np.exp(-t * 145.0) * 0.50
	p1_env = np.minimum(1.0, t / 0.002) * np.exp(-t * 52.0)
	p2_t = np.maximum(0.0, t - 0.038)
	p2_env = (t >= 0.038).astype(np.float64) * np.minimum(1.0, p2_t / 0.002) * np.exp(-p2_t * 58.0)
	pip = np.sin(2.0 * np.pi * (1070.0 + 25.0 * variant) * t) * p1_env * 0.40 + np.sin(2.0 * np.pi * (1330.0 + 30.0 * variant) * p2_t) * p2_env * 0.36
	return np.tanh((ptt + sq + pip) * 1.22)


def synth_comms_combat(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.145
	n = int(dur * SR)
	t = np.arange(n) / SR
	wn = rng.standard_normal(n)
	sq = fft_bandpass(wn, 1750.0, 3400.0) * np.exp(-t * 32.0) * 0.54
	key = wn * np.exp(-t * 130.0) * 0.56
	rel_t = np.maximum(0.0, t - 0.118)
	rel = wn * (t >= 0.118).astype(np.float64) * np.exp(-rel_t * 160.0) * 0.44
	b1_env = np.minimum(1.0, t / 0.002) * np.exp(-t * 46.0)
	b2_t = np.maximum(0.0, t - 0.044)
	b2_env = (t >= 0.044).astype(np.float64) * np.minimum(1.0, b2_t / 0.002) * np.exp(-b2_t * 44.0)
	beep = np.sin(2.0 * np.pi * (1450.0 + 30.0 * variant) * t) * b1_env * 0.44 + np.sin(2.0 * np.pi * (1860.0 + 35.0 * variant) * b2_t) * b2_env * 0.42
	return np.tanh((key + rel + sq + beep) * 1.28)


def synth_comms_warning(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.25
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	wn = rng.standard_normal(n)
	sq = fft_bandpass(wn * 0.85 + pink_noise(rng, n) * 0.35, 1300.0, 3000.0) * np.minimum(1.0, t / 0.004) * (np.maximum(0.0, 1.0 - u) ** 1.35) * 0.48
	e1 = np.where((t >= 0.004) & (t < 0.088), np.minimum(1.0, (t - 0.004) / 0.004) * np.minimum(1.0, (0.088 - t) / 0.014), 0.0)
	e2 = np.where((t >= 0.110) & (t < 0.205), np.minimum(1.0, (t - 0.110) / 0.004) * np.minimum(1.0, (0.205 - t) / 0.016), 0.0)
	f_lo = 975.0 + 18.0 * variant
	f_hi = 1305.0 + 22.0 * variant
	tone = np.tanh((np.sin(2.0 * np.pi * f_lo * t) * 0.65 + np.sin(2.0 * np.pi * f_hi * t) * 0.55) * 1.8) * (e1 + e2) * 0.70
	ptt = wn * np.exp(-t * 110.0) * 0.46
	return np.tanh((sq + tone + ptt) * 1.30)


def synth_comms_critical(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.42
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	wn = rng.standard_normal(n)
	carrier = fft_bandpass(wn * 0.80 + pink_noise(rng, n) * 0.45, 1100.0, 2900.0) * np.minimum(1.0, t / 0.006) * (np.maximum(0.0, 1.0 - u) ** 0.90) * 0.44
	h_env = np.zeros(n)
	hu = np.zeros(n)
	m1 = (t >= 0.005) & (t < 0.165)
	m2 = (t >= 0.190) & (t < 0.375)
	hu[m1] = (t[m1] - 0.005) / 0.160
	h_env[m1] = np.minimum(1.0, (t[m1] - 0.005) / 0.008) * np.minimum(1.0, (0.165 - t[m1]) / 0.018)
	hu[m2] = (t[m2] - 0.190) / 0.185
	h_env[m2] = np.minimum(1.0, (t[m2] - 0.190) / 0.008) * np.minimum(1.0, (0.375 - t[m2]) / 0.022)
	kf = (740.0 + 15.0 * variant) - 220.0 * hu
	ph = np.cumsum(2.0 * np.pi * kf / SR)
	horn = np.tanh((np.sin(ph) * 0.72 + np.sin(ph * 2.0) * 0.38 + np.sin(ph * 3.0) * 0.18) * 2.4) * h_env * 0.85
	tail_t = np.maximum(0.0, t - 0.378)
	ptt_tail = wn * (t >= 0.378).astype(np.float64) * np.exp(-tail_t * 140.0) * 0.50
	sig = np.tanh((carrier + horn + ptt_tail) * 1.32)
	return convolve_hull_reverb(sig, rng, decay_s=0.16, wet=0.18, bright_hz=2600.0)


def synth_wedge_roll(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.44 + 0.02 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	wf = (70.0 + 4.0 * variant) + 48.0 * np.sin(u * np.pi)
	ph1 = np.cumsum(2.0 * np.pi * wf / SR)
	whoosh = swept_bandpass_noise(rng, t, 220.0 + 420.0 * np.sin(u * np.pi), q=1.5, use_pink=True)
	w_env = np.sin(u * np.pi)
	sig = np.tanh((np.sin(ph1) * 0.68 + np.sin(ph1 * 1.503) * 0.36 + whoosh * 0.82) * w_env * 1.34)
	return convolve_hull_reverb(sig, rng, decay_s=0.18, wet=0.20, bright_hz=2000.0)


def synth_lac_launch(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.34 + 0.02 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	tf = (275.0 + 20.0 * variant) + 700.0 * (u ** 0.72)
	ph1 = np.cumsum(2.0 * np.pi * tf / SR)
	snap = fft_bandpass(rng.standard_normal(n), 900.0, 4200.0) * np.exp(-t * 48.0) * 0.95
	rail = modal_steel_ring(t, rng, 340.0 + 30.0 * variant, 5, 24.0) * 0.32
	whine_e = np.minimum(1.0, t / 0.018) * (np.maximum(0.0, 1.0 - u) ** 1.15)
	sig = np.tanh((snap + rail + (np.sin(ph1) * 0.58 + np.sin(ph1 * 2.02) * 0.26) * whine_e) * 1.28)
	return convolve_hull_reverb(sig, rng, decay_s=0.14, wet=0.18, bright_hz=3400.0)


def synth_cookoff(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.52 + 0.03 * variant
	n = int(dur * SR)
	t = np.arange(n) / SR
	u = t / dur
	sub_f = (98.0 + 6.0 * variant) - 64.0 * (u ** 0.62)
	thump = np.sin(np.cumsum(2.0 * np.pi * sub_f / SR)) * np.exp(-t * 8.2) * 1.05
	crack = swept_bandpass_noise(rng, t, np.clip(2450.0 - 1550.0 * u, 700.0, 2700.0), q=1.4, use_pink=False)
	crack *= np.exp(-t * 5.6) * (0.55 + 0.45 * np.sin((90.0 + 12.0 * variant) * t)) * 1.00
	plates = modal_steel_ring(t, rng, 285.0 + 25.0 * variant, 6, 15.0) * 0.38
	sig = np.tanh((thump + crack + plates) * 1.28)
	return convolve_hull_reverb(sig, rng, decay_s=0.22, wet=0.24, bright_hz=2800.0)


def synth_flag_signal(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.38
	n = int(dur * SR)
	t = np.arange(n) / SR
	f1 = 658.0 + 8.0 * variant
	f2 = 988.0 + 12.0 * variant
	m1 = t < 0.16
	m2 = t >= 0.14
	sig = np.zeros(n)
	e1 = np.minimum(1.0, t[m1] / 0.007) * np.exp(-t[m1] * 13.5)
	sig[m1] += (np.sin(2.0 * np.pi * f1 * t[m1]) * 0.74 + np.sin(2.0 * np.pi * f1 * 2.0 * t[m1]) * 0.22) * e1
	t2 = t[m2] - 0.14
	e2 = np.minimum(1.0, t2 / 0.007) * np.exp(-t2 * 10.2)
	sig[m2] += (np.sin(2.0 * np.pi * f2 * t2) * 0.74 + np.sin(2.0 * np.pi * f2 * 2.0 * t2) * 0.18) * e2
	return convolve_hull_reverb(np.tanh(sig * 1.16), rng, decay_s=0.18, wet=0.18, bright_hz=3800.0)


def synth_contact_alert(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.40
	n = int(dur * SR)
	t = np.arange(n) / SR
	f1 = 1175.0 + 14.0 * variant
	f2 = 1475.0 + 18.0 * variant
	sig = np.zeros(n)
	m1 = t < 0.17
	e1 = np.minimum(1.0, t[m1] / 0.004) * np.exp(-t[m1] * 17.5)
	sig[m1] += (np.sin(2.0 * np.pi * f1 * t[m1]) * 0.82 + np.sin(2.0 * np.pi * f1 * 2.0 * t[m1]) * 0.14) * e1
	m2 = t >= 0.15
	t2 = t[m2] - 0.15
	e2 = np.minimum(1.0, t2 / 0.004) * np.exp(-t2 * 13.5)
	sig[m2] += (np.sin(2.0 * np.pi * f2 * t2) * 0.82 + np.sin(2.0 * np.pi * f2 * 2.0 * t2) * 0.14) * e2
	return convolve_hull_reverb(np.tanh(sig * 1.15), rng, decay_s=0.20, wet=0.20, bright_hz=4200.0)


def synth_incoming_alarm(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.60
	n = int(dur * SR)
	t = np.arange(n) / SR
	f1 = 638.0 + 10.0 * variant
	f2 = 508.0 + 8.0 * variant
	sig = np.zeros(n)
	m1 = t < 0.27
	e1 = np.minimum(1.0, t[m1] / 0.011) * np.exp(-t[m1] * 8.2)
	tri1 = np.arcsin(np.sin(2.0 * np.pi * f1 * t[m1])) * (2.0 / np.pi)
	sig[m1] += (np.sin(2.0 * np.pi * f1 * t[m1]) * 0.68 + tri1 * 0.22 + np.sin(2.0 * np.pi * f1 * 2.0 * t[m1]) * 0.12) * e1
	m2 = t >= 0.25
	t2 = t[m2] - 0.25
	e2 = np.minimum(1.0, t2 / 0.011) * np.exp(-t2 * 7.0)
	tri2 = np.arcsin(np.sin(2.0 * np.pi * f2 * t2)) * (2.0 / np.pi)
	sig[m2] += (np.sin(2.0 * np.pi * f2 * t2) * 0.70 + tri2 * 0.22 + np.sin(2.0 * np.pi * f2 * 2.0 * t2) * 0.10) * e2
	return convolve_hull_reverb(np.tanh(sig * 1.12), rng, decay_s=0.22, wet=0.20, bright_hz=3000.0)


def synth_surrender_chime(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.66
	n = int(dur * SR)
	t = np.arange(n) / SR
	notes = [(0.0, 0.22, 880.0), (0.19, 0.43, 660.0), (0.39, 0.66, 523.25)]
	sig = np.zeros(n)
	for t0, t1, freq in notes:
		f = freq * (1.0 + 0.004 * variant)
		m = (t >= t0) & (t < t1)
		dt = t[m] - t0
		e = np.minimum(1.0, dt / 0.010) * np.exp(-dt * 8.4)
		sig[m] += (np.sin(2.0 * np.pi * f * dt) * 0.78 + np.sin(2.0 * np.pi * f * 2.0 * dt) * 0.16) * e
	return convolve_hull_reverb(np.tanh(sig * 1.08), rng, decay_s=0.28, wet=0.24, bright_hz=3400.0)


def synth_missile_disarm(rng: np.random.Generator, variant: int) -> np.ndarray:
	dur = 0.27
	n = int(dur * SR)
	t = np.arange(n) / SR
	md_f = (1150.0 + 25.0 * variant) - 730.0 * np.clip(t / 0.22, 0.0, 1.0)
	ph = np.cumsum(2.0 * np.pi * md_f / SR)
	env = np.minimum(1.0, t / 0.005) * np.exp(-t * 11.2)
	clk = fft_bandpass(rng.standard_normal(n), 1500.0, 4200.0) * np.exp(-t * 210.0) * 0.28
	return np.tanh((np.sin(ph) * 0.84 * env + clk) * 1.12)


GENERATORS = {
	"beam_graser": synth_beam_graser,
	"beam_laser": synth_beam_laser,
	"missile_ripple": synth_missile_ripple,
	"missile_launch": synth_missile_launch,
	"pd_chatter": synth_pd_chatter,
	"sidewall_hit": synth_sidewall_hit,
	"hull_impact": synth_hull_impact,
	"ship_explode": synth_ship_explode,
	"ship_explode_capital": synth_ship_explode_capital,
	"cm_launch": synth_cm_launch,
	"cm_intercept": synth_cm_intercept,
	"ecm_hum": synth_ecm_hum,
	"ew_burst": synth_ew_burst,
	"ship_breakup": synth_ship_breakup,
	"sensor_ping": synth_sensor_ping,
	"ui_commit": synth_ui_commit,
	"ui_click": synth_ui_click,
	"pod_roll": synth_pod_roll,
	"pod_ignite": synth_pod_ignite,
	"qship_unmask": synth_qship_unmask,
	"comms_chirp": synth_comms_chirp,
	"comms_order": synth_comms_order,
	"comms_combat": synth_comms_combat,
	"comms_warning": synth_comms_warning,
	"comms_critical": synth_comms_critical,
	"wedge_roll": synth_wedge_roll,
	"lac_launch": synth_lac_launch,
	"cookoff": synth_cookoff,
	"flag_signal": synth_flag_signal,
	"contact_alert": synth_contact_alert,
	"incoming_alarm": synth_incoming_alarm,
	"surrender_chime": synth_surrender_chime,
	"missile_disarm": synth_missile_disarm,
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
