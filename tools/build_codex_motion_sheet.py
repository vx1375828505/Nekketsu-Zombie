#!/usr/bin/env python3
"""Build the production Codex motion sheet (2x) from assets_hd frames.

Source frames : assets_hd/{hero,zombie}/<action>/<action>_NN.png, 448x384
                (4x the 112x96 logical cell, anchor 192,320, facing right,
                hard alpha 0/255).
Output sheet  : assets/characters/codex_motion/codex_motion_sheet.png
                cell 224x192 (2x logical), anchor 96,160, one row per
                action, frames left-to-right, trailing cells transparent.
Output meta   : assets/characters/codex_motion/codex_motion_sheet.json
                rows carry row/character/action/frames/fps/loop; the
                runtime (scripts/codex_motion_anim.gd) reads cell/anchor
                and rows from this file, so no code change is needed for
                the 2x cell.

Downscale is a straight 2:1 nearest-neighbour resize (PIL Image.NEAREST)
of each 448x384 source frame to 224x192 -- no cropping, no re-anchoring,
no alpha blending -- so the anchor scales exactly 192,320 -> 96,160 and
pixel edges stay hard. Display at 0.5x (or via set_display_height) with
TEXTURE_FILTER_NEAREST for the 112x96 logical size.

fps/loop below mirror assets_hd/index.json; zombie idle/turn/jump are not
in index.json yet and take their values from
assets_hd/zombie_fix_report.json (idle 12fps loop, turn 24fps once,
jump 24fps once). The build fails if the action directories on disk do
not exactly match this table, so a new action can never be silently
dropped from the sheet.

Usage: python3 tools/build_codex_motion_sheet.py [--check]
  --check  verify the existing sheet/meta against the sources, write nothing.
"""

import argparse
import json
import sys
from pathlib import Path

from PIL import Image

REPO = Path(__file__).resolve().parent.parent
SRC_ROOT = REPO / "assets_hd"
OUT_DIR = REPO / "assets" / "characters" / "codex_motion"
OUT_PNG = OUT_DIR / "codex_motion_sheet.png"
OUT_JSON = OUT_DIR / "codex_motion_sheet.json"

SRC_CELL = (448, 384)
CELL = (224, 192)          # 2x the 112x96 logical cell
ANCHOR = (96, 160)         # 2x the 48,80 logical anchor (= 192,320 / 2)
LOGICAL_CELL = (112, 96)
LOGICAL_ANCHOR = (48, 80)

# (character, action, fps, loop) in sheet row order. Every action
# directory under assets_hd/hero and assets_hd/zombie must appear here.
ACTIONS = [
    ("hero", "idle", 12, True),
    ("hero", "walk", 18, True),
    ("hero", "run", 24, True),
    ("hero", "turn", 24, False),
    ("hero", "shoot", 30, False),
    ("hero", "crouchshoot", 24, True),
    ("hero", "walkshoot", 24, True),
    ("hero", "reload", 24, False),
    ("hero", "jump", 24, False),
    ("hero", "jumpshoot", 24, False),
    ("hero", "punch", 30, False),
    ("hero", "kick", 30, False),
    ("hero", "hurt", 30, False),
    ("hero", "knockdown", 24, False),
    ("hero", "getup", 24, False),
    ("zombie", "idle", 12, True),
    ("zombie", "walk", 20, True),
    ("zombie", "run", 24, True),
    ("zombie", "turn", 24, False),
    ("zombie", "jump", 24, False),
    ("zombie", "lunge", 24, False),
    ("zombie", "bite", 24, False),
    ("zombie", "dodge", 24, False),
    ("zombie", "hurt", 30, False),
    ("zombie", "knockdown", 24, False),
    ("zombie", "getup", 24, False),
    ("zombie", "death", 18, False),
]


def fail(msg):
    print(f"ERROR: {msg}", file=sys.stderr)
    sys.exit(1)


def collect_frames():
    """Validate the action table against disk; return [(char, action, fps, loop, [paths])]."""
    on_disk = set()
    for char in ("hero", "zombie"):
        base = SRC_ROOT / char
        if not base.is_dir():
            fail(f"missing source dir {base}")
        for d in sorted(base.iterdir()):
            if d.is_dir():
                on_disk.add((char, d.name))
    in_table = {(c, a) for c, a, _, _ in ACTIONS}
    if on_disk != in_table:
        fail(f"action mismatch: on disk only {sorted(on_disk - in_table)}, "
             f"in table only {sorted(in_table - on_disk)}")

    rows = []
    for char, action, fps, loop in ACTIONS:
        files = sorted((SRC_ROOT / char / action).glob("*.png"))
        if not files:
            fail(f"{char}/{action}: no frames")
        for i, f in enumerate(files):
            if f.name != f"{action}_{i:02d}.png":
                fail(f"{char}/{action}: expected {action}_{i:02d}.png, found {f.name} "
                     "(frames must be contiguous from _00)")
        rows.append((char, action, fps, loop, files))
    return rows


def load_downscaled(path):
    with Image.open(path) as im:
        if im.size != SRC_CELL:
            fail(f"{path}: size {im.size}, expected {SRC_CELL}")
        frame = im.convert("RGBA")
    alpha = set(frame.getchannel("A").getdata())
    if not alpha <= {0, 255}:
        fail(f"{path}: alpha not hard 0/255: {sorted(alpha)[:8]}...")
    if 255 not in alpha:
        fail(f"{path}: fully transparent frame")
    return frame.resize(CELL, Image.NEAREST)


def build(rows):
    cols = max(len(files) for *_, files in rows)
    sheet = Image.new("RGBA", (cols * CELL[0], len(rows) * CELL[1]), (0, 0, 0, 0))
    meta_rows = []
    for r, (char, action, fps, loop, files) in enumerate(rows):
        for c, f in enumerate(files):
            sheet.paste(load_downscaled(f), (c * CELL[0], r * CELL[1]))
        meta_rows.append({
            "row": r,
            "character": char,
            "action": action,
            "frames": len(files),
            "fps": fps,
            "loop": loop,
        })
    meta = {
        "cell": list(CELL),
        "anchor": list(ANCHOR),
        "scale": 2,
        "logical_cell": list(LOGICAL_CELL),
        "logical_anchor": list(LOGICAL_ANCHOR),
        "source_cell": list(SRC_CELL),
        "columns": cols,
        "sheet_size": list(sheet.size),
        "facing": "right",
        "filter": "nearest",
        # Pre-2x sheets merged knockdown+getup into one "knockdown_getup"
        # row; they are separate rows now. Kept for integrators migrating
        # call sites (play knockdown, then getup on action_finished).
        "aliases": {
            "hero/knockdown_getup": "hero/knockdown",
            "zombie/knockdown_getup": "zombie/knockdown",
        },
        "rows": meta_rows,
    }
    return sheet, meta


def verify(rows, sheet, meta):
    """Pixel-exact check of a sheet/meta pair against the source frames."""
    cols = max(len(files) for *_, files in rows)
    if sheet.size != (cols * CELL[0], len(rows) * CELL[1]):
        fail(f"sheet size {sheet.size}, expected {(cols * CELL[0], len(rows) * CELL[1])}")
    if meta.get("cell") != list(CELL) or meta.get("anchor") != list(ANCHOR):
        fail(f"meta cell/anchor {meta.get('cell')}/{meta.get('anchor')}, "
             f"expected {list(CELL)}/{list(ANCHOR)}")
    if len(meta.get("rows", [])) != len(rows):
        fail(f"meta rows {len(meta.get('rows', []))}, expected {len(rows)}")
    total = 0
    for r, (char, action, fps, loop, files) in enumerate(rows):
        m = meta["rows"][r]
        want = {"row": r, "character": char, "action": action,
                "frames": len(files), "fps": fps, "loop": loop}
        if m != want:
            fail(f"meta row {r} {m}, expected {want}")
        for c in range(cols):
            cell = sheet.crop((c * CELL[0], r * CELL[1],
                               (c + 1) * CELL[0], (r + 1) * CELL[1]))
            if c < len(files):
                if cell.tobytes() != load_downscaled(files[c]).tobytes():
                    fail(f"{char}/{action} frame {c}: sheet cell != nearest downscale of {files[c].name}")
                total += 1
            elif cell.getchannel("A").getextrema() != (0, 0):
                fail(f"row {r} trailing cell {c} is not transparent")
    return total


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--check", action="store_true",
                    help="verify existing outputs against sources, write nothing")
    args = ap.parse_args()

    rows = collect_frames()
    if args.check:
        if not OUT_PNG.exists() or not OUT_JSON.exists():
            fail("outputs missing; run without --check first")
        with Image.open(OUT_PNG) as im:
            sheet = im.convert("RGBA")
        meta = json.loads(OUT_JSON.read_text())
    else:
        sheet, meta = build(rows)
        OUT_DIR.mkdir(parents=True, exist_ok=True)
        sheet.save(OUT_PNG, optimize=True)
        OUT_JSON.write_text(json.dumps(meta, indent=2) + "\n")
        # Re-read from disk so verification covers what was actually written.
        with Image.open(OUT_PNG) as im:
            sheet = im.convert("RGBA")
        meta = json.loads(OUT_JSON.read_text())

    total = verify(rows, sheet, meta)
    for m in meta["rows"]:
        print(f"row {m['row']:2d}  {m['character']:6s} {m['action']:12s} "
              f"{m['frames']:2d} frames  {m['fps']:2d} fps  loop={str(m['loop']).lower()}")
    hero = sum(m["frames"] for m in meta["rows"] if m["character"] == "hero")
    zombie = sum(m["frames"] for m in meta["rows"] if m["character"] == "zombie")
    print(f"sheet {sheet.size[0]}x{sheet.size[1]}  cell {CELL[0]}x{CELL[1]}  "
          f"anchor {ANCHOR[0]},{ANCHOR[1]}  columns {meta['columns']}")
    print(f"rows {len(meta['rows'])} (hero {sum(1 for m in meta['rows'] if m['character'] == 'hero')}, "
          f"zombie {sum(1 for m in meta['rows'] if m['character'] == 'zombie')})  "
          f"frames {total} (hero {hero}, zombie {zombie})")
    print(f"{'CHECK OK' if args.check else 'WROTE'} {OUT_PNG.relative_to(REPO)} "
          f"({OUT_PNG.stat().st_size} bytes) + {OUT_JSON.relative_to(REPO)}")


if __name__ == "__main__":
    main()
