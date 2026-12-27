#!/usr/bin/env python3
"""Pictures and videos for the App Store, from takes that tools/store.gd films. Needs Pillow and ffmpeg.

tools/store.py film [iphone|ipad] [take...]   films the takes of tools/store.json, three at a time
tools/store.py pictures                       screenshots, with captions and without
tools/store.py preview                        app previews
tools/store.py check                          measures all of it against Apple's rules

It works in build/app-store and drives the imported project in build/src. GODOT names another Godot.
"""
import json
import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from functools import lru_cache
from pathlib import Path
from queue import Queue

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "build/app-store"
PLAN = json.loads((ROOT / "tools/store.json").read_text())
GODOT = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
FILMED = {"iphone": (2868, 1320), "ipad": (2752, 2064)}
STILLS = {"iphone-6.9": ("iphone", (2868, 1320)), "iphone-6.3": ("iphone", (2622, 1206)), "ipad-13": ("ipad", (2752, 2064))}
VIDEOS = {"iphone": (1920, 886), "ipad": (1600, 1200)}
FPS = 30
YELLOW, BLACK = (246, 190, 19), (22, 20, 18)
# A game somebody has played for a while, with the picture at its best and without tips.
SAVED = "[game]\nquality=2\nmusic=false\nghost=true\n[lessons]\n" + "".join(f"{t}=9\n" for t in ("go", "crest", "lean", "land", "runs"))
MEDALS = {"Hayloft Run": 3, "Milk Round": 3, "Late Milking": 2, "Sawmill Cut": 3, "Corduroy Road": 2, "Owl Hollow": 1, "Barn Beams": 3, "Skid Road": 2, "The Long Drag": 1, "Scree Pass": 2, "Broken Span": 1}


def film(shape, names):
	"""Every take runs in a home of its own, so real saves are never touched."""
	shutil.copy(ROOT / "tools/store.gd", ROOT / "build/src/tools/store.gd")
	homes = Queue()
	for i in range(3):
		homes.put(OUT / f"home{i}")

	def one(name):
		home, to = homes.get(), OUT / "takes" / shape / name
		shutil.rmtree(to, ignore_errors=True)
		to.mkdir(parents=True)
		saves = home / "Library/Application Support/Godot/app_userdata/Runaway Rind"
		shutil.rmtree(saves / "rind_runs", ignore_errors=True)
		saves.mkdir(parents=True, exist_ok=True)
		(saves / "rind.cfg").write_text(SAVED + "".join(f"[{n}]\nmedal={m}\n" for n, m in MEDALS.items()))
		(to / "take.json").write_text(json.dumps(PLAN["takes"][name]))
		with open(to / "log.txt", "w") as log:
			subprocess.run([GODOT, "--path", ROOT / "build/src", "--rendering-method", "mobile", "--fixed-fps", str(FPS), "--resolution", "64x64", "--write-movie", to / "sound.avi", "-s", "tools/store.gd", "--", "--touch", to, "%dx%d" % FILMED[shape], to / "take.json"], env={**os.environ, "HOME": str(home)}, stdout=log, stderr=subprocess.STDOUT)
		homes.put(home)
		print(shape, name, len(frames(shape, name)), "frames", flush=True)
		return "SCRIPT ERROR" not in (to / "log.txt").read_text() and frames(shape, name) != []

	with ThreadPoolExecutor(3) as pool:
		if not all(pool.map(one, names)):
			sys.exit("A take failed, see its log.txt")


@lru_cache(None)
def frames(shape, name):
	"""What the truck did in each frame: number, place and state of the game."""
	log = (OUT / "takes" / shape / name / "log.txt").read_text()
	return [(int(n), float(x), int(s)) for n, x, s in re.findall(r"^(\d{5}) x (\S+) .* state (\d)$", log, re.M)]


def find(shape, shot):
	"""The frame a shot of the plan means, by its number or by where the truck is."""
	all_ = frames(shape, shot["take"])
	if "frame" in shot:
		return all_[shot["frame"]][0]
	return next(n for n, x, s in all_ if x >= shot["x"] and s == shot.get("state", s))


def picture(shape, name, number):
	folder = OUT / "takes" / shape / name
	return Image.open(folder / f"{number:05d}.jpg").convert("RGB")


@lru_cache(None)
def sign(says, size, wide, ipad):
	"""A yellow hiking sign with the words, as they stand in the game, on a transparent picture as wide as the screen."""
	k = 2
	high = int(size[1] * (0.093 if ipad else 0.115)) * k
	most = int(size[0] * wide) * k
	letters = int(high * (0.6 if ipad else 0.66))
	while True:
		font = ImageFont.truetype(str(ROOT / "view/fonts/BarlowCondensed-Bold.ttf"), letters)
		long = font.getlength(says)
		if long + high * 1.25 <= most:
			break
		letters -= 2
	w, tip = int(long + high * 1.25), int(high * 0.40)
	pad = high // 3
	shape = [(0, 0), (w - tip, 0), (w, high / 2), (w - tip, high), (0, high)]
	at = [(x + pad, y + pad) for x, y in shape]
	o = Image.new("RGBA", (w + 2 * pad, high + 2 * pad))
	under = Image.new("L", o.size)
	ImageDraw.Draw(under).polygon([(x, y + high * 0.07) for x, y in at], fill=165)
	o.paste((0, 0, 0, 255), (0, 0), under.filter(ImageFilter.GaussianBlur(high * 0.08)))
	face, mask = Image.new("RGB", o.size), Image.new("L", o.size)
	for y in range(o.height):
		t = min(max((y - pad) / high, 0), 1)
		light = 1.07 - 0.13 * t
		ImageDraw.Draw(face).line([(0, y), (o.width, y)], fill=tuple(min(255, int(c * light)) for c in YELLOW))
	ImageDraw.Draw(mask).polygon(at, fill=255)
	o.paste(face, (0, 0), mask)
	d = ImageDraw.Draw(o)
	d.line(at[2:4] + at[4:], fill=(160, 122, 12), width=max(2, high // 45))
	d.text((pad + high * 0.38, pad + high * 0.5), says, font=font, fill=BLACK, anchor="lm")
	return o.resize((o.width // k, o.height // k), Image.LANCZOS)


def hang(on, shot, ipad, down=1.0):
	"""Hangs the sign at the top, `down` tells how far it has come in."""
	s = sign(shot["says"], on.size, shot.get("wide", 0.56), ipad)
	x = int(on.width * shot.get("centre", 0.5) - s.width / 2)
	y = int(on.height * (0.021 if ipad else 0.0) - s.height * (0.2 if ipad else 0.16))
	on.paste(s, (x, y - int((1.0 - down) * s.height)), s)
	return on


def pictures():
	for folder, (shape, size) in STILLS.items():
		for bare in ("", "-bare"):
			shutil.rmtree(OUT / "screenshots" / (folder + bare), ignore_errors=True)
			(OUT / "screenshots" / (folder + bare)).mkdir(parents=True)
	with ProcessPoolExecutor(6) as pool:
		list(pool.map(still, [(f, i) for f in STILLS for i in range(len(PLAN["pictures"]))]))


def still(job):
	folder, i = job
	(shape, size), shot = STILLS[folder], PLAN["pictures"][i]
	p = picture(shape, shot["take"], find(shape, shot))
	# The sizes differ a little in shape, so a few rows go rather than squeezing all of it.
	k = max(size[0] / p.width, size[1] / p.height)
	p = p.resize((round(p.width * k), round(p.height * k)), Image.LANCZOS) if k != 1 else p
	x, y = (p.width - size[0]) // 2, (p.height - size[1]) // 2
	p = p.crop((x, y, x + size[0], y + size[1]))
	name = "%02d-%s.png" % (i + 1, re.sub(r"\W+", "-", shot["says"].lower()))
	p.save(OUT / "screenshots" / (folder + "-bare") / name)
	hang(p, shot, shape == "ipad").save(OUT / "screenshots" / folder / name)


def cut(job):
	shape, shot, number, i = job
	size = VIDEOS[shape]
	p = picture(shape, shot["take"], number)
	high = round(p.height * size[0] / p.width)
	p = p.resize((size[0], high), Image.LANCZOS).crop((0, (high - size[1]) // 2, size[0], (high - size[1]) // 2 + size[1]))
	t = min(i / 8, 1.0)
	return hang(p, shot, shape == "ipad", 1 + 2.2 * (t - 1) ** 3 + 1.2 * (t - 1) ** 2).tobytes()


def preview():
	for shape, (w, h) in VIDEOS.items():
		to = OUT / "previews" / f"{shape}-{w}x{h}.mp4"
		to.parent.mkdir(parents=True, exist_ok=True)
		jobs, sounds, filters = [], [], []
		for n, shot in enumerate(PLAN["preview"]):
			first, long = find(shape, shot), round(shot["long"] * FPS)
			last = frames(shape, shot["take"])[-1][0]
			if first + long - 1 > last:
				sys.exit(f"{shape} {shot['take']}: {first + long - 1 - last} frames too few")
			jobs += [(shape, shot, first + i, i) for i in range(long)]
			folder = OUT / "takes" / shape / shot["take"]
			start = (int((folder / "take.txt").read_text()) + first) / FPS
			sounds += ["-ss", f"{start:.4f}", "-t", f"{long / FPS:.4f}", "-i", folder / "sound.avi"]
			filters.append(f"[{n + 1}:a]aresample=48000,aformat=channel_layouts=stereo,afade=t=in:d=0.02,afade=t=out:st={long / FPS - 0.03:.3f}:d=0.03,asetpts=N/SR/TB[s{n}]")
		n, total = len(PLAN["preview"]), len(jobs) / FPS
		filters.append("".join(f"[s{i}]" for i in range(n)) + f"concat=n={n}:v=0:a=1,volume=1.0[game]")
		filters.append(f"[{n + 1}:a][{n + 2}:a]amix=2:normalize=0,aresample=48000,atrim=0:{total:.4f},volume=0.55,afade=t=out:st={total - 1.2:.3f}:d=1.2[band]")
		filters.append("[game][band]amix=2:normalize=0,loudnorm=I=-16:TP=-1.5:LRA=11,aresample=48000[a]")
		run = subprocess.Popen(
			["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{h}", "-r", str(FPS), "-i", "-", *sounds,
				"-i", ROOT / "sound/ride_day_low.ogg", "-i", ROOT / "sound/ride_day_high.ogg", "-filter_complex", ";".join(filters), "-map", "0:v", "-map", "[a]", "-t", f"{total:.4f}",
				"-vf", "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
				"-c:v", "libx264", "-preset", "slow", "-profile:v", "high", "-level", "4.0", "-b:v", "11M", "-minrate", "11M", "-maxrate", "11M", "-bufsize", "11M", "-x264-params", "nal-hrd=cbr", "-g", "30",
				"-c:a", "aac", "-b:a", "256k", "-ar", "48000", "-ac", "2", "-movflags", "+faststart", to],
			stdin=subprocess.PIPE)
		with ProcessPoolExecutor(6) as pool:
			for raw in pool.map(cut, jobs, chunksize=6):
				run.stdin.write(raw)
		run.stdin.close()
		if run.wait():
			sys.exit("ffmpeg failed")
		print(to, f"{total:.1f} s")


def check():
	bad = []
	for folder, (_, size) in STILLS.items():
		files = sorted((OUT / "screenshots" / folder).glob("*.png"))
		if not 1 <= len(files) <= 10:
			bad.append(f"{folder}: {len(files)} pictures")
		for f in files:
			p = Image.open(f)
			if p.size != size or p.mode != "RGB":
				bad.append(f"{f.name}: {p.size} {p.mode}")
	for shape, size in VIDEOS.items():
		f = OUT / "previews" / f"{shape}-{size[0]}x{size[1]}.mp4"
		info = json.loads(subprocess.run(["ffprobe", "-v", "error", "-show_streams", "-show_format", "-of", "json", f], capture_output=True, check=True).stdout)
		v, a = [next(s for s in info["streams"] if s["codec_type"] == t) for t in ("video", "audio")]
		facts = {
			"size": (v["width"], v["height"]) == size, "codec": v["codec_name"] == "h264" and v["profile"] == "High" and v["level"] <= 40,
			"rate": v["r_frame_rate"] == "30/1", "progressive": v.get("field_order", "progressive") == "progressive", "colours": v["pix_fmt"] == "yuv420p",
			"length": 15 <= float(info["format"]["duration"]) <= 30, "bits": 10e6 <= int(v["bit_rate"]) <= 12e6, "weight": int(info["format"]["size"]) < 500e6,
			"sound": a["codec_name"] == "aac" and a["channels"] == 2 and a["sample_rate"] == "48000" and int(a["bit_rate"]) > 200e3,
		}
		print(f.name, info["format"]["duration"], "s", v["bit_rate"], "bit/s", a["bit_rate"], "bit/s sound")
		bad += [f"{f.name}: {k}" for k, ok in facts.items() if not ok]
	text = (ROOT / "docs/app-store.md").read_text()
	for what, most in {"Name": 30, "Subtitle": 30, "Promotional text": 170, "Description": 4000, "Keywords": 100}.items():
		found = re.search(rf"^## {what}\b[^\n]*\n+(.*?)(?=\n## |\Z)", text, re.M | re.S)
		long = len(found[1].strip()) if found else 0
		print(what, long, "of", most)
		if not 0 < long <= most:
			bad.append(f"{what}: {long} letters")
	print("\n".join(bad) or "All of it fits Apple's rules.")
	sys.exit(bool(bad))


if __name__ == "__main__":
	what, *rest = sys.argv[1:] or ["help"]
	if what == "film":
		shapes = [r for r in rest if r in FILMED] or list(FILMED)
		for shape_ in shapes:
			film(shape_, [r for r in rest if r not in FILMED] or list(PLAN["takes"]))
	elif what in ("pictures", "preview", "check"):
		globals()[what]()
	else:
		sys.exit(__doc__)
