#!/usr/bin/env python3
"""Standalone Android engineering, delivery acceptance, and release-asset checker.

Designed for Nekketsu-Zombie (Godot 4.3 Android export). Uses Python 3.10+
standard library only and never modifies repository files or extracts assets.

Modes:
  - Default (draft audit): prints PASS / WARN / RELEASE_BLOCKER / FAIL findings;
    exits 0 unless Group B/C/D/E isolation regresses or the input cannot be parsed.
  - --strict-release (CI gate): exits 1 if any RELEASE_BLOCKER or FAIL is found
    (legacy Group A ripped assets in APK/PCK or source refs, non-runtime docs/tests
    bloat check, debuggable=true, CN=Android Debug cert, missing APK v2 signature,
    or unguarded godot-ci.yml push-to-main auto-release trigger).
"""

from __future__ import annotations

import argparse
import collections
import hashlib
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import zipfile
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Any, Callable

GROUP_A_DIRS = ("kunio", "riki", "sugata", "gouda", "onizuka")
GROUP_BCDE_PREFIXES = (
    "assets/characters/_original_backup/",
    "assets/characters/_extract_log.txt",
    "assets/enemies/",
    "assets/ui/",
)
EXPECTED_BCDE_FILTERS = (
    "assets/characters/_original_backup/*",
    "assets/characters/_extract_log.txt",
    "assets/enemies/*",
    "assets/ui/*",
)
EXPECTED_GROUP_A_FILTERS = tuple(f"assets/characters/{c}/*" for c in GROUP_A_DIRS)
EXPECTED_BLOAT_FILTERS = ("docs/*", "tests/*")

EXPECTED_CHARACTER_IDS = (
    "pompadour",
    "fighter",
    "sprinter",
    "tank",
    "bosozoku",
    "kid",
    "thunder_courier",
    "thunder_fist",
    "thunder_dash",
    "thunder_guard",
    "thunder_crow",
)
EXPECTED_LEGACY_SPECIALS = (
    "mach_kick",
    "mach_punch",
    "tornado_kick",
    "earthquake",
    "human_torpedo",
)

APK_SIG_BLOCK_MAGIC = b"APK Sig Block 42"
APK_SIG_SCHEME_V2_ID = 0x7109871A
APK_SIG_SCHEME_V3_ID = 0xF05368C0
GODOT_PCK_MAGIC = b"GDPC"

RES_STRING_POOL_TYPE = 0x0001
RES_XML_START_ELEMENT_TYPE = 0x0102


@dataclass
class Finding:
    check: str
    code: str
    severity: str  # PASS | INFO | WARN | RELEASE_BLOCKER | FAIL
    message: str
    evidence: dict[str, Any] = field(default_factory=dict)


def _strip_quotes(raw: str) -> str:
    val = raw.strip()
    if len(val) >= 2 and val[0] == val[-1] and val[0] in ('"', "'"):
        return val[1:-1]
    return val


def _parse_ini_sections(text: str) -> dict[str, dict[str, str]]:
    sections: dict[str, dict[str, str]] = {"": {}}
    current = ""
    for raw_line in text.splitlines():
        line = raw_line.strip()
        if not line or line.startswith(";") or line.startswith("#"):
            continue
        if line.startswith("[") and line.endswith("]"):
            current = line[1:-1].strip()
            sections.setdefault(current, {})
            continue
        if "=" in line:
            k, v = line.split("=", 1)
            sections[current][k.strip()] = v.strip()
    return sections


def _parse_bool(raw: str | None) -> bool | None:
    if raw is None:
        return None
    low = raw.strip().lower()
    if low == "true":
        return True
    if low == "false":
        return False
    return None


def _parse_filter_list(raw: str | None) -> list[str]:
    cleaned = _strip_quotes(raw or "")
    if not cleaned:
        return []
    return [item.strip() for item in cleaned.split(",") if item.strip()]


def _sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def _parse_tscn_nodes(text: str) -> list[dict[str, Any]]:
    nodes: list[dict[str, Any]] = []
    cur: dict[str, Any] | None = None
    for raw in text.splitlines():
        line = raw.strip()
        if line.startswith("[node "):
            name_m = re.search(r'name="([^"]+)"', line)
            type_m = re.search(r'type="([^"]+)"', line)
            parent_m = re.search(r'parent="([^"]+)"', line)
            cur = {
                "name": name_m.group(1) if name_m else "",
                "type": type_m.group(1) if type_m else "",
                "parent": parent_m.group(1) if parent_m else None,
                "props": {},
            }
            nodes.append(cur)
        elif line.startswith("["):
            cur = None
        elif cur is not None and "=" in line:
            k, v = line.split("=", 1)
            cur["props"][k.strip()] = v.strip()
    return nodes


def _normalize_res_path(path: str) -> str:
    return path.replace("\\", "/").lstrip("./")


def _classify_banned_path(rel_path: str) -> str | None:
    p = _normalize_res_path(rel_path)
    for prefix in ("assets/", ""):
        base = p[len(prefix) :] if prefix and p.startswith(prefix) else p
        for c in GROUP_A_DIRS:
            if base.startswith(f"assets/characters/{c}/"):
                return f"group_a:{c}"
            if base.startswith(f"characters/{c}/") and p.startswith("assets/"):
                return f"group_a:{c}"
        if base.startswith("assets/characters/_original_backup/"):
            return "group_b:_original_backup"
        if base == "assets/characters/_extract_log.txt":
            return "group_c:_extract_log"
        if base.startswith("assets/enemies/"):
            return "group_d:enemies"
        if base.startswith("assets/ui/"):
            return "group_e:ui"
    return None


def _classify_bloat_path(rel_path: str) -> str | None:
    p = _normalize_res_path(rel_path)
    if p.startswith("docs/"):
        return "bloat:docs"
    if p.startswith("tests/"):
        return "bloat:tests"
    return None


# ---------------------------------------------------------------------------
# 1. Display / Landscape / Ultra-wide Expand Audit
# ---------------------------------------------------------------------------
def audit_display_and_layout(repo_root: Path) -> tuple[dict[str, Any], list[Finding]]:
    findings: list[Finding] = []
    pg_path = repo_root / "project.godot"
    if not pg_path.is_file():
        findings.append(
            Finding("display", "PROJECT_GODOT_MISSING", "FAIL", "未找到 project.godot")
        )
        return {}, findings

    sections = _parse_ini_sections(pg_path.read_text(encoding="utf-8", errors="replace"))
    disp = sections.get("display", {})
    ren = sections.get("rendering", {})

    vw = int(disp.get("window/size/viewport_width", "0") or 0)
    vh = int(disp.get("window/size/viewport_height", "0") or 0)
    orient = int(disp.get("window/handheld/orientation", "-1") or -1)
    stretch_mode = _strip_quotes(disp.get("window/stretch/mode", ""))
    stretch_aspect = _strip_quotes(disp.get("window/stretch/aspect", ""))
    renderer_mobile = _strip_quotes(ren.get("renderer/rendering_method.mobile", ""))
    tex_filter = int(ren.get("textures/canvas_textures/default_texture_filter", "-1") or -1)
    import_etc2_astc = _parse_bool(ren.get("textures/vram_compression/import_etc2_astc"))

    meta = {
        "viewport": f"{vw}x{vh}",
        "viewport_width": vw,
        "viewport_height": vh,
        "orientation": orient,
        "stretch_mode": stretch_mode,
        "stretch_aspect": stretch_aspect,
        "renderer_mobile": renderer_mobile,
        "default_texture_filter": tex_filter,
        "import_etc2_astc": import_etc2_astc,
        "hardcoded_overlay_scenes": [],
        "hardcoded_title_positions": [],
    }

    if vw == 1280 and vh == 720 and orient in (0, 4):
        findings.append(
            Finding(
                "display",
                "LANDSCAPE_BASE_OK",
                "PASS",
                f"横屏基础配置正常：{vw}x{vh}, orientation={orient}, stretch={stretch_mode}/{stretch_aspect}, mobile={renderer_mobile}",
                meta,
            )
        )
    else:
        findings.append(
            Finding(
                "display",
                "LANDSCAPE_BASE_MISMATCH",
                "FAIL",
                f"横屏或基础分辨率异常：{vw}x{vh}, orientation={orient}",
                meta,
            )
        )

    if stretch_aspect == "expand":
        scenes_dir = repo_root / "scenes"
        if scenes_dir.is_dir():
            for tscn in sorted(scenes_dir.glob("*.tscn")):
                rel = tscn.relative_to(repo_root).as_posix()
                nodes = _parse_tscn_nodes(tscn.read_text(encoding="utf-8", errors="replace"))
                for node in nodes:
                    if node["parent"] == "." and node["type"] == "ColorRect":
                        props = node["props"]
                        anchor_r = float(props.get("anchor_right", "0") or 0)
                        off_r = float(props.get("offset_right", "0") or 0)
                        off_b = float(props.get("offset_bottom", "0") or 0)
                        if anchor_r < 1.0 and abs(off_r - vw) < 1.0 and abs(off_b - vh) < 1.0:
                            entry = {
                                "scene": rel,
                                "node": node["name"],
                                "offset_right": off_r,
                                "offset_bottom": off_b,
                            }
                            meta["hardcoded_overlay_scenes"].append(entry)
                            findings.append(
                                Finding(
                                    "display",
                                    "EXPAND_HARDCODED_OVERLAY",
                                    "WARN",
                                    f"{rel} 的全屏遮罩节点 {node['name']} 硬编码为 {int(off_r)}x{int(off_b)}，在 20:9 等超宽横屏（expand）下右侧会留空",
                                    entry,
                                )
                            )

        title_gd = repo_root / "scripts" / "title.gd"
        if title_gd.is_file():
            for idx, line in enumerate(
                title_gd.read_text(encoding="utf-8", errors="replace").splitlines(), 1
            ):
                if "Vector2(250," in line or "Vector2(1030," in line:
                    meta["hardcoded_title_positions"].append(f"scripts/title.gd:{idx}")
            if meta["hardcoded_title_positions"]:
                findings.append(
                    Finding(
                        "display",
                        "EXPAND_TITLE_STANDEE_X",
                        "WARN",
                        "scripts/title.gd 主角立绘 X 坐标硬编码为 250 / 1030（按 1280 宽度计算），超宽屏建议改为相对锚点/视口比例",
                        {"lines": meta["hardcoded_title_positions"]},
                    )
                )

    return meta, findings


# ---------------------------------------------------------------------------
# 2. Safe Area / Cutout / Gesture Bar Audit
# ---------------------------------------------------------------------------
def audit_safe_area(repo_root: Path) -> tuple[dict[str, Any], list[Finding]]:
    findings: list[Finding] = []
    ui_scripts = [
        "scripts/hud.gd",
        "scripts/touch_controls.gd",
        "scripts/menu_pad.gd",
        "scripts/dialog_box.gd",
        "scripts/select.gd",
        "scripts/title.gd",
        "scripts/pause_menu.gd",
        "scripts/shop.gd",
        "scripts/settings_panel.gd",
    ]
    coverage: dict[str, bool] = {}
    for rel in ui_scripts:
        p = repo_root / rel
        if p.is_file():
            txt = p.read_text(encoding="utf-8", errors="replace")
            coverage[rel] = "get_display_safe_area" in txt

    missing_critical = [
        rel
        for rel in ("scripts/touch_controls.gd", "scripts/menu_pad.gd", "scripts/dialog_box.gd")
        if rel in coverage and not coverage[rel]
    ]
    if missing_critical:
        findings.append(
            Finding(
                "safe_area",
                "SAFE_AREA_MISSING_UI_SCRIPTS",
                "WARN",
                f"以下关键交互 UI 未适配 DisplayServer.get_display_safe_area()：{', '.join(missing_critical)}",
                {"missing": missing_critical, "coverage": coverage},
            )
        )
    else:
        findings.append(
            Finding(
                "safe_area",
                "SAFE_AREA_UI_OK",
                "PASS",
                "关键交互 UI 均已接入 get_display_safe_area()",
                {"coverage": coverage},
            )
        )

    hud_gd = repo_root / "scripts" / "hud.gd"
    lazy_item_label_gap = False
    if hud_gd.is_file():
        hud_txt = hud_gd.read_text(encoding="utf-8", errors="replace")
        if "_item_label.offset_left = 16" in hud_txt and "_item_label" not in hud_txt.split(
            "func _apply_safe_area()"
        )[-1].split("\nfunc ")[0]:
            lazy_item_label_gap = True
            findings.append(
                Finding(
                    "safe_area",
                    "HUD_LAZY_ITEM_LABEL_NO_SAFE_AREA",
                    "WARN",
                    "scripts/hud.gd 的 _item_label 在 _refresh_items() 中懒创建且固定 offset_left = 16，绕过了 _ready() 的 _apply_safe_area()",
                )
            )

    touch_tscn = repo_root / "scenes" / "touch_controls.tscn"
    joy_left_offset = None
    if touch_tscn.is_file():
        nodes = _parse_tscn_nodes(touch_tscn.read_text(encoding="utf-8", errors="replace"))
        for n in nodes:
            if n["name"] == "JoyArea":
                joy_left_offset = float(n["props"].get("offset_left", "0") or 0)
                if joy_left_offset < 64.0:
                    findings.append(
                        Finding(
                            "safe_area",
                            "TOUCH_EDGE_CUTOUT_RISK",
                            "WARN",
                            f"scenes/touch_controls.tscn 的 JoyArea offset_left={joy_left_offset}，叠加 btn_scale=1.3 后易与横屏打孔/手势条冲突",
                            {"joy_area_offset_left": joy_left_offset},
                        )
                    )

    meta = {
        "coverage": coverage,
        "lazy_item_label_gap": lazy_item_label_gap,
        "joy_area_offset_left": joy_left_offset,
    }
    return meta, findings


# ---------------------------------------------------------------------------
# 3. Export Presets Audit
# ---------------------------------------------------------------------------
def audit_export_presets(repo_root: Path) -> tuple[dict[str, Any], list[Finding]]:
    findings: list[Finding] = []
    ep_path = repo_root / "export_presets.cfg"
    if not ep_path.is_file():
        findings.append(
            Finding("export", "EXPORT_PRESETS_MISSING", "FAIL", "未找到 export_presets.cfg")
        )
        return {}, findings

    sections = _parse_ini_sections(ep_path.read_text(encoding="utf-8", errors="replace"))
    preset = sections.get("preset.0", {})
    opts = sections.get("preset.0.options", {})

    include_filters = _parse_filter_list(preset.get("include_filter"))
    exclude_filters = _parse_filter_list(preset.get("exclude_filter"))
    pkg_name = _strip_quotes(opts.get("package/unique_name", ""))
    app_name = _strip_quotes(opts.get("package/name", ""))
    ver_code = int(opts.get("version/code", "0") or 0)
    ver_name = _strip_quotes(opts.get("version/name", ""))
    arm64 = _parse_bool(opts.get("architectures/arm64-v8a"))
    armv7 = _parse_bool(opts.get("architectures/armeabi-v7a"))
    orient = int(opts.get("screen/orientation", "-1") or -1)
    script_mode = int(preset.get("script_export_mode", "-1") or -1)
    gradle_build = _parse_bool(opts.get("gradle_build/use_gradle_build"))
    astc = _parse_bool(opts.get("graphics/vram_texture_compression/astc"))
    etc2 = _parse_bool(opts.get("graphics/vram_texture_compression/etc2"))

    missing_bcde = [f for f in EXPECTED_BCDE_FILTERS if f not in exclude_filters]
    missing_group_a = [f for f in EXPECTED_GROUP_A_FILTERS if f not in exclude_filters]
    missing_bloat = [f for f in EXPECTED_BLOAT_FILTERS if f not in exclude_filters]

    meta = {
        "package_name": pkg_name,
        "app_name": app_name,
        "version_code": ver_code,
        "version_name": ver_name,
        "arm64_v8a": arm64,
        "armeabi_v7a": armv7,
        "orientation": orient,
        "script_export_mode": script_mode,
        "use_gradle_build": gradle_build,
        "astc": astc,
        "etc2": etc2,
        "include_filters": include_filters,
        "exclude_filters": exclude_filters,
        "missing_bcde_filters": missing_bcde,
        "missing_group_a_filters": missing_group_a,
        "missing_bloat_filters": missing_bloat,
    }

    if missing_bcde:
        findings.append(
            Finding(
                "export",
                "EXPORT_BCDE_NOT_EXCLUDED",
                "FAIL",
                f"export_presets.cfg 缺少 B/C/D/E 旧素材隔离项：{', '.join(missing_bcde)}",
                {"missing": missing_bcde},
            )
        )
    else:
        findings.append(
            Finding(
                "export",
                "EXPORT_BCDE_EXCLUDED",
                "PASS",
                "export_presets.cfg 已隔离零引用旧素材 B/C/D/E（4 条规则齐全）",
            )
        )

    if missing_group_a:
        findings.append(
            Finding(
                "export",
                "EXPORT_GROUP_A_NOT_EXCLUDED",
                "RELEASE_BLOCKER",
                f"export_presets.cfg 尚未排除 A 组旧 5 位主角目录：{', '.join(missing_group_a)}",
                {"missing": missing_group_a},
            )
        )
    else:
        findings.append(
            Finding(
                "export",
                "EXPORT_GROUP_A_EXCLUDED",
                "PASS",
                "export_presets.cfg 已排除全部 A 组旧 5 位主角目录",
            )
        )

    if missing_bloat:
        findings.append(
            Finding(
                "export",
                "EXPORT_NON_RUNTIME_BLOAT",
                "WARN",
                f"export_presets.cfg 未排除非运行目录（会被打包进 APK）：{', '.join(missing_bloat)}",
                {"missing": missing_bloat},
            )
        )

    if "assets/characters/*/frames.json" not in include_filters:
        findings.append(
            Finding(
                "export",
                "EXPORT_FRAMES_JSON_MISSING",
                "FAIL",
                "include_filter 缺少 assets/characters/*/frames.json，新角色帧表将无法导出",
            )
        )

    if arm64 is True and armv7 is False:
        findings.append(
            Finding(
                "export",
                "EXPORT_ABI_ARM64_ONLY",
                "INFO",
                "仅启用 arm64-v8a（符合现代 Android 9+/商店 64 位要求，但不兼容老旧纯 32 位 ARMv7 设备）",
            )
        )

    pg_path = repo_root / "project.godot"
    if pg_path.is_file():
        pg = _parse_ini_sections(pg_path.read_text(encoding="utf-8", errors="replace"))
        import_vram = _parse_bool(
            pg.get("rendering", {}).get("textures/vram_compression/import_etc2_astc")
        )
        if import_vram and not astc and not etc2:
            findings.append(
                Finding(
# __ARC_PART_2__
