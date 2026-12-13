"""Cut the painted class icons out of Tools/art/class-icons.jpg into
Media/Textures/ClassIcons.tga, without the frames drawn around them.

The source is a 3 x 3 grid of framed icons, alphabetical by class. Each icon
is cut from inside its frame (the frame lines and their ornate corners stay
behind), scaled down to 64 x 64 and placed in a 256 x 256 sheet, row by row.
Modules/UnitFrames/Elements/Portrait.lua reads them in that order.

    python Tools/class-icons.py
"""

import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "Tools", "art", "class-icons.jpg")
OUT = os.path.join(ROOT, "Media", "Textures", "ClassIcons.tga")
SPANS = [(9, 331), (351, 673), (691, 1014)]  # the art between the frame lines
INSET = 22  # clears the ornate frame corners
# The game draws UI textures with no mipmaps, so shrinking a big icon on screen
# samples it unevenly and the painted detail turns jagged. Stored near the size
# a portrait is drawn at (about 60 pixels), it is barely scaled at all. 128 was
# tried and looked rougher in game.
ICON = 64
SHEET = 256


def main():
	src = Image.open(SOURCE).convert("RGB")
	sheet = Image.new("RGBA", (SHEET, SHEET), (0, 0, 0, 0))
	for row, (y0, y1) in enumerate(SPANS):
		for col, (x0, x1) in enumerate(SPANS):
			icon = src.crop((x0 + INSET, y0 + INSET, x1 - INSET, y1 - INSET))
			icon = icon.resize((ICON, ICON), Image.Resampling.LANCZOS).convert("RGBA")
			sheet.paste(icon, (col * ICON, row * ICON))
	sheet.save(OUT, compression=None)
	print("wrote", OUT)


if __name__ == "__main__":
	main()
