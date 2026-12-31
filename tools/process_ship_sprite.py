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


def _rgb_to_hsv_deg(r: int, g: int, b: int):
	rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
	cmax = max(rf, gf, bf)
	cmin = min(rf, gf, bf)
	delta = cmax - cmin
	if delta < 1e-6:
		return 0.0, 0.0, cmax
	if cmax == rf:
		h = 60.0 * (((gf - bf) / delta) % 6.0)
	elif cmax == gf:
		h = 60.0 * (((bf - rf) / delta) + 2.0)
	else:
		h = 60.0 * (((rf - gf) / delta) + 4.0)
	s = delta / cmax if cmax > 1e-6 else 0.0
	return h, s, cmax


def remove_chroma_magenta(w: int, h: int, rgba: bytearray) -> None:
	"""HSV chroma-key removal for pure magenta (#FF00FF) backdrops with spill suppression."""
	for p in range(w * h):
		i = p * 4
		r, g, b = rgba[i], rgba[i + 1], rgba[i + 2]
		hue, sat, val = _rgb_to_hsv_deg(r, g, b)
		if 275.0 <= hue <= 325.0 and val > 0.20:
			if sat >= 0.62:
				rgba[i + 3] = 0
			elif sat >= 0.34:
				t = 1.0 - (sat - 0.34) / (0.62 - 0.34)
				rgba[i + 3] = min(rgba[i + 3], int(round(t * t * 255.0)))
				# Suppress magenta spill by pulling R and B down toward G
				spill_max = int(g * 1.15)
				if r > spill_max:
					rgba[i] = int(r * 0.5 + spill_max * 0.5)
				if b > spill_max:
					rgba[i + 2] = int(b * 0.5 + spill_max * 0.5)


def remove_interior_white_pockets(w: int, h: int, rgba: bytearray, white_min: int = 236, sat_max: float = 0.09, max_pocket_px: int = 6500, also_white_outlines: bool = True) -> None:
	"""Removes trapped interior near-white background pockets (e.g. nozzle struts/trusses)
	and optional 1-2px bright white anti-alias outlines without punching holes in bright metallic hull plates."""
	visited = bytearray(w * h)

	def is_near_white(p: int) -> bool:
		i = p * 4
		if rgba[i + 3] < 40:
			return False
		r, g, b = rgba[i], rgba[i + 1], rgba[i + 2]
		if min(r, g, b) < white_min:
			return False
		_h, s, _v = _rgb_to_hsv_deg(r, g, b)
		return s <= sat_max

	removed = 0
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			p0 = y * w + x
			if visited[p0] or not is_near_white(p0):
				continue
			# Connected-component flood fill of interior near-white island
			comp = []
			q = deque([p0])
			visited[p0] = 1
			touches_dark_neighbor = False
			while q:
				p = q.popleft()
				comp.append(p)
				px, py = p % w, p // w
				for nx, ny in ((px - 1, py), (px + 1, py), (px, py - 1), (px, py + 1)):
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					np_i = ny * w + nx
					ni = np_i * 4
					if rgba[ni + 3] < 30:
						touches_dark_neighbor = True
						continue
					if not visited[np_i]:
						if is_near_white(np_i):
							visited[np_i] = 1
							q.append(np_i)
						else:
							lum = (rgba[ni] + rgba[ni + 1] + rgba[ni + 2]) / 3.0
							if lum < 115.0:
								touches_dark_neighbor = True
			# Clear bounded flat white trapped pockets (or crisp white halo rings touching alpha/dark steel)
			if len(comp) <= max_pocket_px and (also_white_outlines or touches_dark_neighbor):
				for p in comp:
					rgba[p * 4 + 3] = 0
					removed += 1
	# Second pass: thin 1px anti-aliased bright white halo touching newly transparent pixels
	if also_white_outlines:
		to_clear = []
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				p = y * w + x
				i = p * 4
				a = rgba[i + 3]
				if a < 10:
					continue
				r, g, b = rgba[i], rgba[i + 1], rgba[i + 2]
				lum = (r + g + b) / 3.0
				if lum < 214.0:
					continue
				_h, s, _v = _rgb_to_hsv_deg(r, g, b)
				if s > 0.12:
					continue
				adj_trans = (
					rgba[((y - 1) * w + x) * 4 + 3] < 40
					or rgba[((y + 1) * w + x) * 4 + 3] < 40
					or rgba[(y * w + (x - 1)) * 4 + 3] < 40
					or rgba[(y * w + (x + 1)) * 4 + 3] < 40
				)
				if adj_trans:
					to_clear.append(p)
		for p in to_clear:
			rgba[p * 4 + 3] = 0
			removed += 1
	print(f"  [interior-key] cleared {removed} trapped white/halo px")


def decontaminate_edges(w: int, h: int, rgba: bytearray, passes: int = 2) -> None:
	"""Bleeds interior solid hull RGB outward onto edge/semi-transparent pixels to erase white/bg fringes."""
	for _pass in range(passes):
		updates = []
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				p = y * w + x
				i = p * 4
				a = rgba[i + 3]
				if a == 0:
					continue
				# Check if this pixel is on the border of transparency (or semi-transparent)
				adj_alpha = False
				sr = sg = sb = cnt = 0
				for dy in (-1, 0, 1):
					for dx in (-1, 0, 1):
						if dx == 0 and dy == 0:
							continue
						ni = ((y + dy) * w + (x + dx)) * 4
						na = rgba[ni + 3]
						if na < 48:
							adj_alpha = True
						elif na >= 230:
							lum = (rgba[ni] + rgba[ni + 1] + rgba[ni + 2]) / 3.0
							if lum < 215.0:
								sr += rgba[ni]
								sg += rgba[ni + 1]
								sb += rgba[ni + 2]
								cnt += 1
				if (a < 230 or adj_alpha) and cnt > 0:
					ar, ag, ab = sr // cnt, sg // cnt, sb // cnt
					lum_cur = (rgba[i] + rgba[i + 1] + rgba[i + 2]) / 3.0
					lum_nei = (ar + ag + ab) / 3.0
					if a < 210 or lum_cur > lum_nei + 28.0:
						updates.append((i, ar, ag, ab))
		for i, ar, ag, ab in updates:
			rgba[i] = ar
			rgba[i + 1] = ag
			rgba[i + 2] = ab


def process_sprite(
	src: pathlib.Path,
	dst: pathlib.Path,
	max_dim: int = 1024,
	flip_x: bool = False,
	no_rotate: bool = False,
	hard_thresh: float = 28.0,
	soft_thresh: float = 60.0,
	chroma_magenta: bool = False,
	key_interior: bool = False,
	white_min: int = 236,
	decontam_edges: bool = True,
	skip_bg_bfs: bool = False,
) -> None:
	dst.parent.mkdir(parents=True, exist_ok=True)
	with tempfile.TemporaryDirectory() as td:
		td_p = pathlib.Path(td)
		tmp_in = td_p / "in.png"
		tmp_out = td_p / "out.png"
		if src.suffix.lower() == ".webp":
			subprocess.run(["/opt/homebrew/bin/dwebp", str(src), "-o", str(tmp_in)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
		else:
			subprocess.run(["/usr/bin/sips", "-s", "format", "png", str(src), "--out", str(tmp_in)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
		w, h, rgba = decode_png_rgba(tmp_in)
		if chroma_magenta:
			remove_chroma_magenta(w, h, rgba)
		elif not skip_bg_bfs:
			remove_background_bfs(w, h, rgba, hard_thresh=hard_thresh, soft_thresh=soft_thresh)
		if key_interior:
			remove_interior_white_pockets(w, h, rgba, white_min=white_min)
		if decontam_edges:
			decontaminate_edges(w, h, rgba, passes=2)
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
	ap = argparse.ArgumentParser(description="Process raw ship/ordnance render into transparent RGBA WebP sprite.")
	ap.add_argument("src", type=pathlib.Path)
	ap.add_argument("dst", type=pathlib.Path)
	ap.add_argument("--max-dim", type=int, default=1024)
	ap.add_argument("--flip-x", action="store_true")
	ap.add_argument("--no-rotate", action="store_true")
	ap.add_argument("--hard-thresh", type=float, default=28.0)
	ap.add_argument("--soft-thresh", type=float, default=60.0)
	ap.add_argument("--chroma-magenta", action="store_true", help="HSV chroma-key #FF00FF magenta backgrounds.")
	ap.add_argument("--key-interior", action="store_true", help="Key trapped interior white pockets & bright halos.")
	ap.add_argument("--white-min", type=int, default=236, help="Min RGB channel for interior near-white pocket keying.")
	ap.add_argument("--no-decontaminate-edges", action="store_true", help="Disable 2px inward edge RGB decontamination.")
	ap.add_argument("--skip-bg-bfs", action="store_true", help="Keep existing transparency without exterior BFS keying.")
	args = ap.parse_args()
	process_sprite(
		args.src,
		args.dst,
		max_dim=args.max_dim,
		flip_x=args.flip_x,
		no_rotate=args.no_rotate,
		hard_thresh=args.hard_thresh,
		soft_thresh=args.soft_thresh,
		chroma_magenta=args.chroma_magenta,
		key_interior=args.key_interior,
		white_min=args.white_min,
		decontam_edges=not args.no_decontaminate_edges,
		skip_bg_bfs=args.skip_bg_bfs,
	)


if __name__ == "__main__":
	main()
