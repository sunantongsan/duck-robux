"""Pack full-color original artwork and the baked ground with a gutter per sprite."""
from pathlib import Path
import json
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "art"
atlas = Image.new("RGBA", (1024, 1024))
ground = Image.open(ART / "terrain.webp").convert("RGBA")
atlas.paste(ground, (0, 0))
regions = {"terrain": [0, 0, *ground.size]}
sprites = []
for path in sorted(ART.glob("*.webp")):
    if path.stem == "terrain":
        continue
    image = Image.open(path).convert("RGBA")
    sprites.append((path.stem, image.crop(image.getchannel("A").getbbox())))
x, y, row_height = 2, ground.height + 2, 0
for key, image in sorted(sprites, key=lambda item: -item[1].height):
    if x + image.width + 2 > atlas.width:
        x, y, row_height = 2, y + row_height + 4, 0
    if y + image.height + 2 > atlas.height:
        raise ValueError(f"{key} exceeds the atlas")
    atlas.paste(image, (x, y))
    regions[key] = [x, y, *image.size]
    x += image.width + 4
    row_height = max(row_height, image.height)
atlas.save(ART / "Nova-Duck-Atlas.png", optimize=True)
(ART / "regions.json").write_text(json.dumps(regions, indent=2) + "\n")
