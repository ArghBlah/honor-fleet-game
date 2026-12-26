#!/usr/bin/env python3
"""Master Honor of the Fleet MP3 soundtrack tracks into gapless OGG Vorbis files.

Steps per track in assets/music/*.mp3:
  1. Trim dead leading/trailing silence (below -55 dB) preserving tiny natural tails.
  2. Apply 2-pass EBU R128 loudness normalization to -16.0 LUFS / -1.5 dBTP headroom.
  3. Apply gentle 25ms fade-in and 0.40s tail fade-out for zero-click loop/crossfade edges.
  4. Encode to 44.1 kHz stereo OGG Vorbis (-q:a 5) and set 0644 permissions.
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MUSIC_DIR = ROOT / "assets" / "music"

TARGET_I = -16.0
TARGET_TP = -1.5
TARGET_LRA = 11.0
FADE_IN_S = 0.025
FADE_OUT_S = 0.40
OGG_QUALITY = "5"
MP3_VBR_QUALITY = "3"
SAMPLE_RATE = "44100"


def has_ffmpeg_encoder(name: str) -> bool:
    res = run(["ffmpeg", "-hide_banner", "-encoders"])
    return f" {name} " in res.stdout


def run(cmd: list[str]) -> subprocess.CompletedProcess[str]:
    return subprocess.run(cmd, capture_output=True, text=True, check=False)


def probe_duration(path: Path) -> float:
    res = run([
        "ffprobe", "-v", "quiet", "-print_format", "json",
        "-show_format", str(path),
    ])
    if res.returncode != 0:
        raise RuntimeError(f"ffprobe failed for {path}: {res.stderr}")
    data = json.loads(res.stdout)
    return float(data["format"]["duration"])


def measure_audio(path: Path) -> tuple[float, str, str]:
    dur = probe_duration(path)
    res = run([
        "ffmpeg", "-hide_banner", "-i", str(path),
        "-af", "ebur128=peak=true", "-f", "null", "-",
    ])
    lufs = re.findall(r"I:\s+([-\d.]+)\s+LUFS", res.stderr)
    peak = re.findall(r"Peak:\s+([-\d.]+)\s+dBFS", res.stderr)
    return dur, (lufs[-1] if lufs else "?"), (peak[-1] if peak else "?")


def master_track(src: Path, dst: Path, tmp_dir: Path, use_ogg: bool) -> None:
    trim_wav = tmp_dir / "trimmed.wav"
    # 1. Trim dead leading/trailing silence into lossless 44.1 kHz WAV
    trim_filter = (
        "silenceremove=start_periods=1:start_duration=0:start_threshold=-55dB:start_silence=0.04,"
        "areverse,"
        "silenceremove=start_periods=1:start_duration=0:start_threshold=-55dB:start_silence=0.08,"
        "areverse"
    )
    r1 = run([
        "ffmpeg", "-y", "-hide_banner", "-v", "error",
        "-i", str(src), "-af", trim_filter,
        "-ar", SAMPLE_RATE, "-ac", "2", "-c:a", "pcm_s16le",
        str(trim_wav),
    ])
    if r1.returncode != 0:
        raise RuntimeError(f"Trim failed for {src.name}: {r1.stderr}")

    dur = probe_duration(trim_wav)
    if dur < 1.0:
        raise RuntimeError(f"Trimmed track suspiciously short ({dur:.2f}s): {src.name}")

    # 2. First pass EBU R128 loudness analysis
    ln_pass1 = f"loudnorm=I={TARGET_I}:TP={TARGET_TP}:LRA={TARGET_LRA}:print_format=json"
    r2 = run([
        "ffmpeg", "-hide_banner", "-i", str(trim_wav),
        "-af", ln_pass1, "-f", "null", "-",
    ])
    if r2.returncode != 0:
        raise RuntimeError(f"Loudnorm pass 1 failed for {src.name}: {r2.stderr}")

    json_matches = re.findall(r"\{[^{}]*\"input_i\"[^{}]*\}", r2.stderr, flags=re.DOTALL)
    if not json_matches:
        raise RuntimeError(f"Could not parse loudnorm JSON for {src.name}")
    stats = json.loads(json_matches[-1])

    fade_out_st = max(0.0, dur - FADE_OUT_S)
    ln_pass2 = (
        f"loudnorm=I={TARGET_I}:TP={TARGET_TP}:LRA={TARGET_LRA}:"
        f"measured_I={stats['input_i']}:measured_LRA={stats['input_lra']}:"
        f"measured_TP={stats['input_tp']}:measured_thresh={stats['input_thresh']}:"
        f"offset={stats['target_offset']}:linear=true:print_format=summary,"
        f"afade=t=in:st=0:d={FADE_IN_S:.3f},"
        f"afade=t=out:st={fade_out_st:.3f}:d={FADE_OUT_S:.3f}"
    )

    # 3. Second pass normalize + gentle fades + encode (libvorbis OGG when available, else libmp3lame VBR MP3)
    tmp_out = tmp_dir / ("mastered.ogg" if use_ogg else "mastered.mp3")
    codec_args = (
        ["-c:a", "libvorbis", "-q:a", OGG_QUALITY]
        if use_ogg
        else ["-c:a", "libmp3lame", "-q:a", MP3_VBR_QUALITY, "-write_xing", "1", "-id3v2_version", "3"]
    )
    r3 = run([
        "ffmpeg", "-y", "-hide_banner", "-v", "error",
        "-i", str(trim_wav),
        "-af", ln_pass2,
        "-ar", SAMPLE_RATE, "-ac", "2",
        *codec_args,
        str(tmp_out),
    ])
    if r3.returncode != 0:
        raise RuntimeError(f"Encode failed for {src.name}: {r3.stderr}")
    os.chmod(tmp_out, 0o644)
    if dst.exists():
        dst.unlink()
    tmp_out.replace(dst)
    trim_wav.unlink(missing_ok=True)


def main() -> int:
    if not MUSIC_DIR.is_dir():
        print(f"ERROR: {MUSIC_DIR} not found", file=sys.stderr)
        return 1
    mp3s = sorted(MUSIC_DIR.glob("*.mp3"))
    if not mp3s:
        print("No .mp3 files found in assets/music/")
        return 0

    use_ogg = has_ffmpeg_encoder("libvorbis")
    target_label = "OGG Vorbis (libvorbis -q:a 5)" if use_ogg else "VBR MP3 (libmp3lame -q:a 3, fallback: no libvorbis)"
    print(f"Mastering {len(mp3s)} track(s) -> {target_label} (-16 LUFS / -1.5 dBTP)...")
    total_src_bytes = 0
    total_dst_bytes = 0
    with tempfile.TemporaryDirectory(prefix="hf_music_") as tmp:
        tmp_dir = Path(tmp)
        for src in mp3s:
            dst = src.with_suffix(".ogg") if use_ogg else src
            sb = src.stat().st_size
            s_dur, s_i, s_pk = measure_audio(src)
            master_track(src, dst, tmp_dir, use_ogg)
            d_dur, d_i, d_pk = measure_audio(dst)
            db = dst.stat().st_size
            total_src_bytes += sb
            total_dst_bytes += db
            print(
                f"  {dst.name:34s} | {s_dur:6.2f}s -> {d_dur:6.2f}s | "
                f"I: {s_i:>5s} -> {d_i:>5s} LUFS | Pk: {s_pk:>5s} -> {d_pk:>5s} dB | "
                f"{sb/1e6:4.2f}MB -> {db/1e6:4.2f}MB"
            )
    print(f"Done. Total size: {total_src_bytes/1e6:.2f} MB -> {total_dst_bytes/1e6:.2f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
