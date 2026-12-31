"""Build review-only sheets from Muse's transparent poses. No production writes."""
import hashlib
import json
import sys
from pathlib import Path
from PIL import Image

root, dest = map(Path, sys.argv[1:])
aliases = dict(crouchshoot="crouch_shoot", walkshoot="walk_shoot",
               jumpshoot="jump_shoot", awakening="special")
required = set("idle walk punch kick jump shoot hurt knockdown victory crouch".split())
poses = sorted(p for p in root.rglob("*") if "transparent" in p.parts
               and p.suffix.lower() in {".png", ".webp"})
for hero in ("thunder_courier", "thunder_crow"):
    rows, seen, audit = {}, {}, []
    for path in poses:
        if not path.stem.startswith(hero + "_"):
            continue
        name = path.stem[len(hero)+1:]
        if name == "portrait":
            continue
        action, _, phase = name.partition("_")
        action = aliases.get(action, action)
        with Image.open(path) as src:
            im = src.convert("RGBA")
        alpha = im.getchannel("A")
        box = alpha.getbbox()
        if not box or alpha.getextrema()[0] != 0:
            raise ValueError(f"Empty or opaque: {path}")
        cut = im.crop(box)
        digest = hashlib.sha256(str(cut.size).encode() + cut.tobytes()).hexdigest()
        edge = 0 in box[:2] or box[2] == im.width or box[3] == im.height
        audit.append(dict(source=str(path.relative_to(root)), action=action, phase=phase,
                          box=box, touches_edge=edge, duplicate_of=seen.get(digest)))
        if digest in seen:
            continue
        seen[digest] = name
        cut.thumbnail((216, 180), Image.Resampling.LANCZOS)
        rows.setdefault(action, []).append((phase, cut))
    if required - rows.keys():
        raise ValueError(f"{hero} missing {required - rows.keys()}")
    out = dest / hero
    out.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGBA", (224 * max(map(len, rows.values())), 192 * len(rows)))
    anims = {}
    for row, (action, cells) in enumerate(sorted(rows.items())):
        # Phase order is for inspection only. Bounds include effects, not anatomical feet.
        for col, (_, cut) in enumerate(sorted(cells, key=lambda x: x[0])):
            sheet.paste(cut, (224*col + 112 - cut.width//2, row*192 + 186 - cut.height))
        anims[action] = dict(row=row, frames=len(cells), fps=6, loop=False)
    sheet.save(out / "sheet.png")
    info = dict(sheet="sheet.png", cell=[224,192], feet=[112,186], body_height=180,
                anims=anims, review_only=True)
    for key, data in (("frames", info), ("audit", audit)):
        (out / (key + ".json")).write_text(json.dumps(data, indent=2), encoding="utf8")
    print(hero, "sources", len(audit), "unique", len(seen), "edge",
          sum(a["touches_edge"] for a in audit), "actions", len(rows))
