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
heroes = "pompadour fighter sprinter tank bosozoku kid thunder_courier thunder_crow thunder_guard thunder_dash thunder_fist".split()
for hero in heroes:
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
        sides = [side for side, hit in zip(("left","top","right","bottom"),
                 (box[0]==0, box[1]==0, box[2]==im.width, box[3]==im.height)) if hit]
        flags = []
        if hero in ("thunder_crow", "thunder_courier") and action == "walk":
            flags.append("same lead leg in all three poses; missing opposite step")
        if hero == "thunder_crow" and name == "kick_mid2":
            flags.append("right edge intersects kick; hold for redraw")
        if name == "shoot" and sum(p.stem == path.stem for p in poses) > 1:
            flags.append("alternate source, not a motion phase")
        audit.append(dict(source=str(path.relative_to(root)), action=action, phase=phase,
                          box=box, sides=sides, flags=flags, touches_edge=edge, duplicate_of=seen.get(digest)))
        if digest in seen:
            continue
        seen[digest] = str(path.relative_to(root))
        cut.thumbnail((216, 180), Image.Resampling.LANCZOS)
        rows.setdefault(action, []).append((phase, cut))
    if hero != "pompadour" and required - rows.keys():
        raise ValueError(f"{hero} missing {required - rows.keys()}")
    out = dest / hero
    out.mkdir(parents=True, exist_ok=True)
    if not rows:
        raise ValueError(f"No poses: {hero}")
    sheet = Image.new("RGBA", (224 * max(map(len, rows.values())), 192 * len(rows)))
    anims = {}
    for row, (action, cells) in enumerate(sorted(rows.items())):
        # Phase order is for inspection only. Bounds include effects, not anatomical feet.
        for col, (phase, cut) in enumerate(sorted(cells, key=lambda x: x[0])):
            entry = next(e for e in audit if e["action"] == action and e["phase"] == phase
                         and not e["duplicate_of"] and "row" not in e)
            entry.update(row=row, col=col)
            sheet.paste(cut, (224*col + 112 - cut.width//2, row*192 + 186 - cut.height))
        anims[action] = dict(row=row, frames=len(cells), fps=6, loop=False)
    sheet.save(out / "sheet.png")
    info = dict(sheet="sheet.png", cell=[224,192], feet=[112,186], body_height=180,
                anims=anims, review_only=True)
    if required - rows.keys():
        print(hero, "incomplete - inventory only", sorted(required - rows.keys()))
        # Never hand an incomplete atlas to the engine.
        info["missing"] = sorted(required - rows.keys())
    for key, data in (("inventory" if "missing" in info else "frames", info), ("audit", audit)):
        (out / (key + ".json")).write_text(json.dumps(data, indent=2), encoding="utf8")
    print(hero, "edges", " ".join(f"{e['action']}/{e['phase'] or 'base'}:{','.join(e['sides'])}"
          for e in audit if e["touches_edge"]))
    print(hero, "sources", len(audit), "unique", len(seen), "edge",
          sum(a["touches_edge"] for a in audit), "actions", len(rows))
