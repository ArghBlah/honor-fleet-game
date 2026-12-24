#!/usr/bin/env python3
"""Offline top-down ship sprite processor (zero external Python deps).

Pipeline:
  1. Normalize input image to 8-bit PNG via macOS /usr/bin/sips.
  2. Decode RGB/RGBA PNG in pure Python (stdlib zlib/struct).
  3. Sample 4 corners to detect solid background color (black, white, or slate).
  4. Edge-seeded BFS flood-fill removes only contiguous exterior background
     (never punches holes in dark interior hull crevices), with soft edge feathering.
  5. Tight crop to non-transparent bbox (+12px transparent margin), optional --flip-x,
     auto-rotate 90° CW if taller than wide (enforces horizontal +X orientation).
  6. Resize via sips -Z <max_dim> (Lanczos, preserves alpha) and encode via cwebp.
"""

import argparse
from collections import deque
import math
import pathlib
import struct
import subprocess
import tempfile
import zlib


def _paeth(a: int, b: int, c: int) -> int:
	p = a + b - c
	pa = abs(p - a)
	pb = abs(p - b)
	pc = abs(p - c)
	if pa <= pb and pa <= pc:
		return a
	if pb <= pc:
		return b
	return c


def decode_png_rgba(path: pathlib.Path):
	data = path.read_bytes()
	if data[:8] != b"\x89PNG\r\n\x1a\n":
		raise ValueError(f"Not a PNG file: {path}")
	pos = 8
	width = height = bit_depth = color_type = interlace = 0
	idat = bytearray()
	while pos < len(data):
		length = struct.unpack(">I", data[pos:pos + 4])[0]
		ctype = data[pos + 4:pos + 8]
		chunk = data[pos + 8:pos + 8 + length]
		pos += 12 + length
		if ctype == b"IHDR":
			width, height, bit_depth, color_type, _comp, _filt, interlace = struct.unpack(">IIBBBBB", chunk)
		elif ctype == b"IDAT":
			idat.extend(chunk)
		elif ctype == b"IEND":
			break
	if bit_depth != 8 or interlace != 0 or color_type not in (2, 6):
		raise ValueError(f"Unsupported PNG format: bit_depth={bit_depth}, color_type={color_type}, interlace={interlace}")
	bpp = 3 if color_type == 2 else 4
	stride = width * bpp
	raw = zlib.decompress(bytes(idat))
	out = bytearray(width * height * 4)
	prev = bytearray(stride)
	src = 0
	for y in range(height):
		ftype = raw[src]
		src += 1
		row = bytearray(raw[src:src + stride])
		src += stride
		if ftype == 1:
			for i in range(bpp, stride):
				row[i] = (row[i] + row[i - bpp]) & 0xFF
		elif ftype == 2:
			for i in range(stride):
				row[i] = (row[i] + prev[i]) & 0xFF
		elif ftype == 3:
			for i in range(stride):
				a = row[i - bpp] if i >= bpp else 0
				b = prev[i]
				row[i] = (row[i] + ((a + b) >> 1)) & 0xFF
		elif ftype == 4:
			for i in range(stride):
				a = row[i - bpp] if i >= bpp else 0
				b = prev[i]
				c = prev[i - bpp] if i >= bpp else 0
				row[i] = (row[i] + _paeth(a, b, c)) & 0xFF
		elif ftype != 0:
			raise ValueError(f"Unknown PNG filter type {ftype}")
		prev = row
		di = y * width * 4
		if bpp == 4:
			out[di:di + width * 4] = row
		else:
			for x in range(width):
				si = x * 3
				oi = di + x * 4
				out[oi] = row[si]
				out[oi + 1] = row[si + 1]
				out[oi + 2] = row[si + 2]
				out[oi + 3] = 255
	return width, height, out


def _png_chunk(ctype: bytes, data: bytes) -> bytes:
	crc = zlib.crc32(ctype + data) & 0xFFFFFFFF
	return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", crc)


def encode_png_rgba(path: pathlib.Path, width: int, height: int, rgba: bytearray) -> None:
	raw = bytearray()
	row_bytes = width * 4
	for y in range(height):
		raw.append(0)
		start = y * row_bytes
		raw.extend(rgba[start:start + row_bytes])
	ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
	idat = zlib.compress(bytes(raw), level=6)
	png = b"\x89PNG\r\n\x1a\n" + _png_chunk(b"IHDR", ihdr) + _png_chunk(b"IDAT", idat) + _png_chunk(b"IEND", b"")
	path.write_bytes(png)


def remove_background_bfs(w: int, h: int, rgba: bytearray, hard_thresh: float = 28.0, soft_thresh: float = 60.0) -> None:
	def px_rgb(x: int, y: int):
		i = (y * w + x) * 4
		return rgba[i], rgba[i + 1], rgba[i + 2]

	corners = [px_rgb(2, 2), px_rgb(w - 3, 2), px_rgb(2, h - 3), px_rgb(w - 3, h - 3)]
	bg_r = sum(c[0] for c in corners) / 4.0
	bg_g = sum(c[1] for c in corners) / 4.0
	bg_b = sum(c[2] for c in corners) / 4.0
	bright_bg = (bg_r + bg_g + bg_b) / 3.0 > 180.0

	def dist(i: int) -> float:
		dr = rgba[i] - bg_r
		dg = rgba[i + 1] - bg_g
		db = rgba[i + 2] - bg_b
		return math.sqrt(dr * dr + dg * dg + db * db)

	visited = bytearray(w * h)
	q = deque()

	def try_seed(x: int, y: int) -> None:
		p = y * w + x
		if visited[p]:
			return
		visited[p] = 1
		if dist(p * 4) <= soft_thresh:
			q.append((x, y))

	for x in range(w):
		try_seed(x, 0)
		try_seed(x, h - 1)
	for y in range(h):
		try_seed(0, y)
		try_seed(w - 1, y)

	while q:
		x, y = q.popleft()
		p = y * w + x
		i = p * 4
		d = dist(i)
		if d <= hard_thresh:
			rgba[i + 3] = 0
			if x > 0 and not visited[p - 1]:
				visited[p - 1] = 1
				if dist((p - 1) * 4) <= soft_thresh:
					q.append((x - 1, y))
			if x + 1 < w and not visited[p + 1]:
				visited[p + 1] = 1
				if dist((p + 1) * 4) <= soft_thresh:
					q.append((x + 1, y))
			if y > 0 and not visited[p - w]:
				visited[p - w] = 1
				if dist((p - w) * 4) <= soft_thresh:
					q.append((x, y - 1))
			if y + 1 < h and not visited[p + w]:
				visited[p + w] = 1
				if dist((p + w) * 4) <= soft_thresh:
					q.append((x, y + 1))
		else:
			t = (d - hard_thresh) / max(1.0, soft_thresh - hard_thresh)
			a_new = int(max(0, min(255, round(t * t * 255.0))))
			if a_new < rgba[i + 3]:
				rgba[i + 3] = a_new
			if bright_bg and a_new < 220:
				shade = max(0.35, t)
				rgba[i] = int(rgba[i] * shade)
				rgba[i + 1] = int(rgba[i + 1] * shade)
				rgba[i + 2] = int(rgba[i + 2] * shade)


def crop_and_orient(w: int, h: int, rgba: bytearray, margin: int = 12, flip_x: bool = False, no_rotate: bool = False):
	# Ignore sparse low-alpha border speckles when computing the tight hull bounding box
	row_counts = [0] * h
	col_counts = [0] * w
	for y in range(h):
		row_base = y * w * 4
		for x in range(w):
			if rgba[row_base + x * 4 + 3] > 96:
				row_counts[y] += 1
				col_counts[x] += 1
	valid_rows = [y for y, c in enumerate(row_counts) if c >= 4]
	valid_cols = [x for x, c in enumerate(col_counts) if c >= 4]
	if not valid_rows or not valid_cols:
		raise ValueError("Image appears completely transparent after background removal!")
	min_y, max_y = valid_rows[0], valid_rows[-1]
	min_x, max_x = valid_cols[0], valid_cols[-1]
	min_x = max(0, min_x - margin)
	min_y = max(0, min_y - margin)
	max_x = min(w - 1, max_x + margin)
	max_y = min(h - 1, max_y + margin)
	cw = max_x - min_x + 1
	ch = max_y - min_y + 1
	cropped = bytearray(cw * ch * 4)
	for cy in range(ch):
		sy = min_y + cy
		for cx in range(cw):
			sx = (max_x - cx) if flip_x else (min_x + cx)
			si = (sy * w + sx) * 4
			di = (cy * cw + cx) * 4
			cropped[di:di + 4] = rgba[si:si + 4]
	if ch > cw and not no_rotate:
		rot = bytearray(cw * ch * 4)
		nw, nh = ch, cw
		for y in range(ch):
			for x in range(cw):
				si = (y * cw + x) * 4
				nx = ch - 1 - y
				ny = x
				di = (ny * nw + nx) * 4
				rot[di:di + 4] = cropped[si:si + 4]
		return nw, nh, rot
	return cw, ch, cropped


def process_sprite(src: pathlib.Path, dst: pathlib.Path, max_dim: int = 1024, flip_x: bool = False, no_rotate: bool = False, hard_thresh: float = 28.0, soft_thresh: float = 60.0) -> None:
	dst.parent.mkdir(parents=True, exist_ok=True)
	with tempfile.TemporaryDirectory() as td:
		td_p = pathlib.Path(td)
		tmp_in = td_p / "in.png"
		tmp_out = td_p / "out.png"
		subprocess.run(["/usr/bin/sips", "-s", "format", "png", str(src), "--out", str(tmp_in)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
		w, h, rgba = decode_png_rgba(tmp_in)
		remove_background_bfs(w, h, rgba, hard_thresh=hard_thresh, soft_thresh=soft_thresh)
		cw, ch, cropped = crop_and_orient(w, h, rgba, margin=12, flip_x=flip_x, no_rotate=no_rotate)
		encode_png_rgba(tmp_out, cw, ch, cropped)
		if max(cw, ch) > max_dim:
			subprocess.run(["/usr/bin/sips", "-Z", str(max_dim), str(tmp_out)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
			fw, fh, _ = decode_png_rgba(tmp_out)
		else:
			fw, fh = cw, ch
		subprocess.run(["/opt/homebrew/bin/cwebp", "-q", "92", "-alpha_q", "100", "-m", "6", str(tmp_out), "-o", str(dst)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
		size_kb = dst.stat().st_size / 1024.0
		print(f"OK {dst} ({fw}x{fh}, {size_kb:.1f} KB)")


def main() -> None:
	ap = argparse.ArgumentParser(description="Process raw ship render into transparent RGBA WebP sprite.")
	ap.add_argument("src", type=pathlib.Path)
	ap.add_argument("dst", type=pathlib.Path)
	ap.add_argument("--max-dim", type=int, default=1024)
	ap.add_argument("--flip-x", action="store_true")
	ap.add_argument("--no-rotate", action="store_true")
	ap.add_argument("--hard-thresh", type=float, default=28.0)
	ap.add_argument("--soft-thresh", type=float, default=60.0)
	args = ap.parse_args()
	process_sprite(args.src, args.dst, max_dim=args.max_dim, flip_x=args.flip_x, no_rotate=args.no_rotate, hard_thresh=args.hard_thresh, soft_thresh=args.soft_thresh)


if __name__ == "__main__":
	main()
