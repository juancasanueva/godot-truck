"""Folds an HDR panorama into a square-root encoded WebP of its upper half, and reports the sun."""
import subprocess
import sys

import numpy as np

name, out = sys.argv[1:3]
W, H = 8192, 4096
raw = subprocess.run(['magick', f'source/{name}/{name}_8k.hdr', '-depth', '32', '-define', 'quantum:format=floating-point', '-endian', 'LSB', 'rgb:-'], capture_output=True, check=True).stdout
a = np.frombuffer(raw, np.float32).reshape(H, W, 3)
light = a @ np.float32([.2126, .7152, .0722])
y, x = np.unravel_index(light[:H // 2].argmax(), (H // 2, W))
sky = a[:int(H * .42)]
mean = float(np.median(light[int(H * .1):int(H * .4)]))
k = .55 / mean
print(name, 'sun azimuth %.1f elevation %.1f' % ((x + .5) / W * 360, 90 - (y + .5) / H * 180), 'median %.3f' % mean, 'mean colour', (sky.mean((0, 1)) * k).round(3))
half = a[:H // 2 + 128] * k
code = (np.sqrt(np.clip(half / 4., 0, 1)) * 255 + .5).astype(np.uint8)
subprocess.run(['magick', '-size', f'{W}x{H // 2 + 128}', '-depth', '8', 'rgb:-', '-resize', '8192x2048!', '-define', 'webp:method=4', '-quality', '90', f'../scenery/sky/{out}.webp'], input=code.tobytes(), check=True)
