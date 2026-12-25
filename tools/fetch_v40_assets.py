#!/usr/bin/env python3
"""Fetch & unpack all v4.0/v4.1 binary art and audio assets for CI & local builds.

1. Unpacks 22 PNGs (4 street props + 3 Chapter 2 backgrounds + 15 CC0 DCSS 32x32 icons)
   from tools/v40_asset_pack/ai_art_*.b64.
2. Downloads 18 CC0 Kenney/Freesound SFX (Barty-Bart/motion-graphics) and converts to
   22050Hz mono 16-bit PCM WAV into assets/audio/sfx/*.wav.
3. Clones patch-gg/pixelfx (MIT) and renders 15 pixel-art VFX sprite sheets into
   assets/vfx/*.png matching VFX_SHEETS in scripts/fx.gd.
"""
import base64
import glob
import gzip
import io
import json
import os
import subprocess
import sys
import tarfile
import tempfile
import urllib.request
from concurrent.futures import ThreadPoolExecutor

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UA = "Mozilla/5.0 (compatible; Google-Agent; +https://developers.google.com/crawling/docs/crawlers-fetchers/google-agent)"

# 15 MIT PixelFX effects matching VFX_SHEETS in scripts/fx.gd
PIXELFX_MAP = {
    "big_explosion": "explosions/big-explosion",
    "small_explosion": "explosions/small-explosion",
    "flame_pillar": "fire/flame-pillar",
    "frost_nova": "ice/frost-nova",
    "crit_hit": "impacts/crit-hit",
    "ground_slam": "impacts/ground-slam",
    "hit_spark": "impacts/hit-spark",
    "parry": "impacts/parry",
    "lightning_strike": "lightning/lightning-strike",
    "heavy_cleave": "melee/heavy-cleave",
    "sword_slash": "melee/sword-slash",
    "uppercut": "melee/uppercut",
    "quake": "nature/quake",
    "spore_burst": "nature/spore-burst",
    "tornado": "nature/tornado",
}

# 18 CC0 Kenney / Freesound SFX
MG_BASE = "https://raw.githubusercontent.com/Barty-Bart/motion-graphics/main/skills/sound-effects/sfx"
SFX_MAP = {
    "punch.wav": "impact/kenney-impact-impactpunch-heavy-000.ogg",
    "kick.wav": "impact/fs-222517-dramatic-hit.ogg",
    "hit_flesh.wav": "impact/kenney-impact-impactpunch-heavy-000.ogg",
    "crit_hit.wav": "impact/fs-177242-cinematic-impact.ogg",
    "awakening_boom.wav": "impact/fs-347561-micheal-bay-hit.ogg",
    "shockwave.wav": "impact/fs-177242-cinematic-impact.ogg",
    "awakening_slash.wav": "whoosh/fs-127197-fast-simple-chop-5-aif.ogg",
    "slash_light.wav": "whoosh/fs-683101-quick-woosh.ogg",
    "awakening_cutin.wav": "riser/fs-685256-riser-sound-effect-short-wav.ogg",
    "explosion.wav": "impact/fs-347561-micheal-bay-hit.ogg",
    "powerup.wav": "ding/kenney-interface-confirmation-001.ogg",
    "coin.wav": "ding/fs-349504-triangle-open-04.ogg",
    "pickup.wav": "pop/fs-447910-plop.ogg",
    "ui_ok.wav": "click/kenney-interface-select-001.ogg",
    "ui_move.wav": "ui-blip/kenney-ui-rollover1.ogg",
    "ui_back.wav": "click/kenney-interface-click-001.ogg",
    "reload.wav": "click/kenney-interface-select-002.ogg",
    "hurt.wav": "glitch/kenney-interface-glitch-002.ogg",
}


def download_bytes(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=20) as resp:
        return resp.read()


def unpack_bundled_pngs(root: str) -> int:
    pack_dir = os.path.join(root, "tools", "v40_asset_pack")
    parts = sorted(glob.glob(os.path.join(pack_dir, "ai_art_*.b64")))
    if not parts:
        raise RuntimeError(f"No ai_art_*.b64 found in {pack_dir}")
    b64_buf = "".join(open(p, "r", encoding="ascii").read().strip() for p in parts)
    raw = base64.b64decode(b64_buf)
    count = 0
    with tarfile.open(fileobj=io.BytesIO(raw), mode="r:gz") as tf:
        for m in tf.getmembers():
            if not m.isfile():
                continue
            rel = os.path.normpath(m.name)
            if rel.startswith("..") or os.path.isabs(rel):
                raise ValueError(f"Unsafe tar entry: {m.name}")
            data = tf.extractfile(m).read()
            if rel.endswith(".webp"):
                dest = os.path.join(root, rel[:-5] + ".png")
                os.makedirs(os.path.dirname(dest), exist_ok=True)
                Image.open(io.BytesIO(data)).convert("RGB").save(dest, format="PNG", optimize=True)
            else:
                dest = os.path.join(root, rel)
                os.makedirs(os.path.dirname(dest), exist_ok=True)
                with open(dest, "wb") as f:
                    f.write(data)
            count += 1
    print(f"[1/3] Unpacked {count} pixel-art PNGs (props + Chapter 2 backgrounds + DCSS icons)")
    return count


def fetch_sfx(root: str) -> int:
    sfx_dir = os.path.join(root, "assets", "audio", "sfx")
    os.makedirs(sfx_dir, exist_ok=True)
    cache = {}
    unique_srcs = sorted(set(SFX_MAP.values()))

    def _dl(src_rel):
        return src_rel, download_bytes(f"{MG_BASE}/{src_rel}")

    with ThreadPoolExecutor(max_workers=6) as ex:
        for src_rel, data in ex.map(_dl, unique_srcs):
            cache[src_rel] = data

    with tempfile.TemporaryDirectory() as td:
        for out_name, src_rel in SFX_MAP.items():
            ogg_p = os.path.join(td, out_name + ".ogg")
            with open(ogg_p, "wb") as f:
                f.write(cache[src_rel])
            wav_p = os.path.join(sfx_dir, out_name)
            subprocess.run(
                ["ffmpeg", "-y", "-v", "error", "-i", ogg_p, "-t", "1.8", "-ac", "1", "-ar", "22050", "-sample_fmt", "s16", wav_p],
                check=True,
            )
    print(f"[2/3] Fetched & converted {len(SFX_MAP)} CC0 SFX WAVs")
    return len(SFX_MAP)


def build_pixelfx_sheets(root: str) -> int:
    vfx_dir = os.path.join(root, "assets", "vfx")
    os.makedirs(vfx_dir, exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        repo_dir = os.path.join(td, "pixelfx")
        subprocess.run(
            ["git", "clone", "--depth", "1", "https://github.com/patch-gg/pixelfx.git", repo_dir],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        out_dir = os.path.join(td, "out")
        os.makedirs(out_dir, exist_ok=True)
        fx_ids = list(PIXELFX_MAP.values())
        subprocess.run(
            ["node", "tools/render.mjs", *fx_ids, "--sheet", "--no-actor", "--out", out_dir],
            cwd=repo_dir,
            check=True,
            stdout=subprocess.DEVNULL,
        )
        count = 0
        target_frames = {
            "hit_spark": 10, "sword_slash": 15, "uppercut": 16,
            "crit_hit": 17, "parry": 19,
        }
        for key, fx_id in PIXELFX_MAP.items():
            cat, name = fx_id.split("/")
            sheet_png = os.path.join(out_dir, cat, name, f"{name}.png")
            sheet_json = os.path.join(out_dir, cat, name, f"{name}.json")
            meta = json.load(open(sheet_json, "r", encoding="utf-8"))
            frames_meta = meta["frames"]
            im = Image.open(sheet_png).convert("RGBA")
            total_frames = len(frames_meta)
            fw = int(frames_meta[0]["frame"]["w"])
            fh = int(frames_meta[0]["frame"]["h"])
            max_frames = min(target_frames.get(key, 20), total_frames)
            indices = [int(round(i * (total_frames - 1) / max(1, max_frames - 1))) for i in range(max_frames)] if max_frames > 1 else [0]
            new_fw = max(2, fw // 2)
            new_fh = max(2, fh // 2)
            cols = 5
            rows = (max_frames + cols - 1) // cols
            out_im = Image.new("RGBA", (cols * new_fw, rows * new_fh), (0, 0, 0, 0))
            for idx, fi in enumerate(indices):
                fr = frames_meta[fi]["frame"]
                frame = im.crop((fr["x"], fr["y"], fr["x"] + fr["w"], fr["y"] + fr["h"])).resize((new_fw, new_fh), Image.Resampling.NEAREST)
                dx = (idx % cols) * new_fw
                dy = (idx // cols) * new_fh
                out_im.paste(frame, (dx, dy))
            out_im.save(os.path.join(vfx_dir, f"{key}.png"), format="PNG", optimize=True)
            count += 1
    print(f"[3/3] Built {count} MIT PixelFX sprite sheets into assets/vfx/")
    return count


def unpack_bgm_pack(root: str) -> int:
    pack_dir = os.path.join(root, "tools", "v42_bgm_pack")
    parts = sorted(glob.glob(os.path.join(pack_dir, "bgm_*.b64")))
    if not parts:
        print("[4/4] No v42_bgm_pack found, skipping custom BGM unpack")
        return 0
    b64_buf = "".join(open(p, "r", encoding="ascii").read().strip() for p in parts)
    raw = base64.b64decode(b64_buf)
    count = 0
    with tarfile.open(fileobj=io.BytesIO(raw), mode="r:") as tf:
        for m in tf.getmembers():
            if not m.isfile():
                continue
            rel = os.path.normpath(m.name)
            if rel.startswith("..") or os.path.isabs(rel):
                raise ValueError(f"Unsafe tar entry: {m.name}")
            dest = os.path.join(root, rel)
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            with open(dest, "wb") as f:
                f.write(tf.extractfile(m).read())
            count += 1
    print(f"[4/4] Unpacked {count} high-quality 44.1kHz OGG BGM tracks into assets/audio/bgm/")
    return count


def unpack_hd2d_backgrounds(root: str) -> int:
    pack_dir = os.path.join(root, "tools", "v43_hd2d_pack")
    parts = sorted(glob.glob(os.path.join(pack_dir, "hd2d_*.b64")))
    if not parts:
        print("[5/5] No v43_hd2d_pack found, skipping HD-2D backgrounds unpack")
        return 0
    b64_buf = "".join(open(p, "r", encoding="ascii").read().strip() for p in parts)
    raw = base64.b64decode(b64_buf)
    count = 0
    with tarfile.open(fileobj=io.BytesIO(raw), mode="r:gz") as tf:
        for m in tf.getmembers():
            if not m.isfile():
                continue
            rel = os.path.normpath(m.name)
            if rel.startswith("..") or os.path.isabs(rel):
                raise ValueError(f"Unsafe tar entry: {m.name}")
            data = tf.extractfile(m).read()
            if rel.endswith(".webp"):
                dest = os.path.join(root, rel[:-5] + ".png")
                os.makedirs(os.path.dirname(dest), exist_ok=True)
                Image.open(io.BytesIO(data)).convert("RGB").save(dest, format="PNG", optimize=True)
            else:
                dest = os.path.join(root, rel)
                os.makedirs(os.path.dirname(dest), exist_ok=True)
                with open(dest, "wb") as f:
                    f.write(data)
            count += 1
    print(f"[5/5] Unpacked {count} 1280x720 HD-2D main campaign backgrounds into assets/backgrounds/*/bg_hd.png")
    return count


def _unpack_char_pack(pack_dir: str, prefix: str, out_dir: str) -> bool:
    parts = sorted(glob.glob(os.path.join(pack_dir, f"{prefix}_*.b64")))
    if not parts:
        return False
    raw = base64.b64decode("".join(open(p, "r", encoding="ascii").read().strip() for p in parts))
    os.makedirs(out_dir, exist_ok=True)
    with tarfile.open(fileobj=io.BytesIO(raw), mode="r:gz") as tf:
        files = {m.name: tf.extractfile(m).read() for m in tf.getmembers() if m.isfile()}
    if "atlas.webp" in files and "grid_map.json" in files:
        atlas_im = Image.open(io.BytesIO(files["atlas.webp"])).convert("RGBA")
        gm = json.loads(files["grid_map.json"].decode("utf-8"))
        if "rows" in gm and "atlas_cols" in gm:
            rows, cols, acols = int(gm["rows"]), int(gm["cols"]), int(gm["atlas_cols"])
            out_sheet = Image.new("RGBA", (cols * 64, rows * 64), (0, 0, 0, 0))
            for r, row_ids in enumerate(gm["grid"]):
                for c, tid in enumerate(row_ids):
                    if tid < 0:
                        continue
                    tx = (tid % acols) * 64
                    ty = (tid // acols) * 64
                    out_sheet.paste(atlas_im.crop((tx, ty, tx + 64, ty + 64)), (c * 64, r * 64))
        else:
            gcols = int(gm["cols"])
            out_sheet = Image.new("RGBA", (512, 1280), (0, 0, 0, 0))
            for r, c, tid in gm["grid"]:
                tx = (tid % gcols) * 64
                ty = (tid // gcols) * 64
                out_sheet.paste(atlas_im.crop((tx, ty, tx + 64, ty + 64)), (c * 64, r * 64))
        out_sheet.save(os.path.join(out_dir, "sheet.png"), format="PNG", optimize=True)
    for key, out_name in [("portrait.webp", "portrait.png"), ("cutin.webp", "cutin.png")]:
        if key in files:
            Image.open(io.BytesIO(files[key])).convert("RGBA").save(
                os.path.join(out_dir, out_name), format="PNG", optimize=True
            )
    return True


def unpack_kid_sprites(root: str) -> int:
    ok = _unpack_char_pack(
        os.path.join(root, "tools", "v44_kid_pack"),
        "kid",
        os.path.join(root, "assets", "characters", "kid"),
    )
    if not ok:
        print("[6/8] No v44_kid_pack found, skipping kid character sprite unpack")
        return 0
    print("[6/8] Unpacked original pixel-art kid sprites (sheet.png + portrait.png + cutin.png)")
    return 3


def unpack_kana_font(root: str) -> int:
    b64_path = os.path.join(root, "tools", "v45_font_pack", "kana_font.b64")
    if not os.path.isfile(b64_path):
        print("[7/8] No v45_font_pack found, skipping kana pixel font unpack")
        return 0
    raw = gzip.decompress(base64.b64decode(open(b64_path, "r", encoding="ascii").read().strip()))
    dest = os.path.join(root, "assets", "fonts", "fusion-pixel-12px-proportional-ja-kana.ttf")
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    with open(dest, "wb") as f:
        f.write(raw)
    print(f"[7/8] Unpacked Japanese kana pixel fallback font ({len(raw)} bytes)")
    return 1


def unpack_thunder_roster(root: str) -> int:
    roster = [
        "thunder_courier",
        "thunder_fist",
        "thunder_dash",
        "thunder_guard",
        "thunder_crow",
        "thunder_boss",
    ]
    total = 0
    for cid in roster:
        ok = _unpack_char_pack(
            os.path.join(root, "tools", "v45_roster_pack", cid),
            cid,
            os.path.join(root, "assets", "characters", cid),
        )
        if ok:
            total += 1
    print(f"[8/8] Unpacked {total} original Thunder Squad + Boss sprite packs")
    return total


def unpack_ui_v46(root: str) -> int:
    pack_dir = os.path.join(root, "tools", "v46_ui_pack")
    if not os.path.isdir(pack_dir):
        print("[9/9] No v46_ui_pack found, skipping original pixel UI unpack")
        return 0
    out_dir = os.path.join(root, "assets", "ui_v46")
    os.makedirs(out_dir, exist_ok=True)
    count = 0
    for fname in sorted(os.listdir(pack_dir)):
        if not fname.endswith(".b64"):
            continue
        png_name = fname[:-4]
        raw = base64.b64decode(open(os.path.join(pack_dir, fname), "r", encoding="ascii").read())
        with open(os.path.join(out_dir, png_name), "wb") as f:
            f.write(raw)
        count += 1
    print(f"[9/9] Unpacked {count} original v4.6 pixel-art UI textures to assets/ui_v46/")
    return count


def main() -> int:
    target = sys.argv[1] if len(sys.argv) > 1 else ROOT
    unpack_bundled_pngs(target)
    fetch_sfx(target)
    build_pixelfx_sheets(target)
    unpack_bgm_pack(target)
    unpack_hd2d_backgrounds(target)
    unpack_kid_sprites(target)
    unpack_kana_font(target)
    unpack_thunder_roster(target)
    unpack_ui_v46(target)
    print("All v4.0~v4.6 binary art, UI, font & audio assets ready!")
    return 0


if __name__ == "__main__":
    sys.exit(main())
