from __future__ import annotations

import json
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets" / "forest_sheet_512.png"
OUTPUT_DIR = ROOT / "assets" / "forest_sheet_512"
MANIFEST = OUTPUT_DIR / "manifest.json"

CELL_SIZE = 128
SHEET_COLUMNS = 4
SHEET_ROWS = 4

SPRITE_NAMES = [
    "tree_oak",
    "tree_pine",
    "tree_blossom",
    "tree_dead",
    "bush_round",
    "mushrooms_red",
    "fern",
    "flowers_wild",
    "rock_cluster",
    "stump_moss",
    "pinecones",
    "nest_eggs",
    "fence_wood",
    "bridge_small",
    "campfire",
    "barrel_wood",
]


def main() -> None:
    image = Image.open(SOURCE).convert("RGBA")
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    sprites = []
    for index, name in enumerate(SPRITE_NAMES):
        row = index // SHEET_COLUMNS
        col = index % SHEET_COLUMNS
        cell_x = col * CELL_SIZE
        cell_y = row * CELL_SIZE
        cell = image.crop((cell_x, cell_y, cell_x + CELL_SIZE, cell_y + CELL_SIZE))
        bbox = cell.getchannel("A").getbbox()
        if bbox is None:
            continue

        trimmed = cell.crop(bbox)
        output_path = OUTPUT_DIR / f"{index + 1:02d}_{name}.png"
        trimmed.save(output_path)

        sprites.append(
            {
                "id": index + 1,
                "name": name,
                "file": output_path.name,
                "cell_rect": {
                    "x": cell_x,
                    "y": cell_y,
                    "w": CELL_SIZE,
                    "h": CELL_SIZE,
                },
                "trim_rect_in_cell": {
                    "x": bbox[0],
                    "y": bbox[1],
                    "w": bbox[2] - bbox[0],
                    "h": bbox[3] - bbox[1],
                },
                "anchor_hint": {
                    "x": (bbox[2] - bbox[0]) // 2,
                    "y": bbox[3] - bbox[1],
                    "description": "bottom_center",
                },
            }
        )

    manifest = {
        "source": SOURCE.name,
        "sheet_size": {"w": image.width, "h": image.height},
        "grid": {"columns": SHEET_COLUMNS, "rows": SHEET_ROWS, "cell_size": CELL_SIZE},
        "sprites": sprites,
    }
    MANIFEST.write_text(json.dumps(manifest, indent=2, ensure_ascii=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
