"""Joins the frames of gif.mjs: python3 gif.py <folder> <file.gif>. Needs Pillow."""
import json
import sys
from pathlib import Path

from PIL import Image

folder = Path(sys.argv[1])
frames = json.loads((folder / "frames.json").read_text())
images = [Image.open(folder / name).convert("RGB") for name, _ in frames]
# One palette for all frames, so that still areas do not flicker.
sheet = Image.new("RGB", (images[0].width, images[0].height * len(images)))
for i, image in enumerate(images):
    sheet.paste(image, (0, i * image.height))
palette = sheet.quantize(128, dither=Image.Dither.NONE)
images = [i.quantize(palette=palette, dither=Image.Dither.NONE) for i in images]
images[0].save(
    sys.argv[2], save_all=True, append_images=images[1:], duration=[ms for _, ms in frames], loop=0, optimize=True
)
