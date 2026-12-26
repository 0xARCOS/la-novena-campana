#!/usr/bin/env python3
"""Genera assets/img/noise.png: rejilla de valores al azar, repetible, que lee vn() en common.gdshaderinc."""
import os, random
from PIL import Image
N = 64
r = random.Random(909)
im = Image.new("L", (N, N)); im.putdata([r.randrange(256) for _ in range(N * N)])
im.save(os.path.join(os.path.dirname(__file__), "..", "assets", "img", "noise.png"))
