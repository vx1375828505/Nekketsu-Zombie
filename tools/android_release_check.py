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
    helper_gd = repo_root / "scripts" / "safe_area_helper.gd"
    has_helper = helper_gd.is_file() and (
        "get_display_safe_area" in helper_gd.read_text(encoding="utf-8", errors="replace")
    )
    ui_scripts = [
        "scripts/hud.gd",
        "scripts/touch_controls.gd",
        "scripts/menu_pad.gd",
        "scripts/dialog_box.gd",
        "scripts/achievement_panel.gd",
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
            coverage[rel] = ("get_display_safe_area" in txt) or (
                has_helper and "SafeAreaHelper" in txt
            )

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
                "关键交互 UI 均已接入 get_display_safe_area() / SafeAreaHelper",
                {"coverage": coverage, "safe_area_helper_present": has_helper},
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
                if joy_left_offset < 64.0 and not coverage.get("scripts/touch_controls.gd", False):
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
        "safe_area_helper_present": has_helper,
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
                    "export",
                    "EXPORT_VRAM_COMPRESSION_MISMATCH",
                    "WARN",
                    "project.godot 开启了 import_etc2_astc=true，但 export_presets.cfg 中 astc/etc2 均为 false（当前 2D .ctex 不受影响，后续若引入 VRAM 压缩纹理需同步开启）",
                )
            )

    if ver_name == "4.0.0":
        findings.append(
            Finding(
                "export",
                "EXPORT_VERSION_STALE",
                "WARN",
                f"导出版本号仍为 version/code={ver_code}, version/name={ver_name}，正式发布前请与当前里程碑对齐递增",
            )
        )

    return meta, findings


# ---------------------------------------------------------------------------
# 4. Source Asset Reference Audit
# ---------------------------------------------------------------------------
_LEGACY_REF_PATTERNS = (
    ("legacy_char_path", re.compile(r"assets/characters/(?:kunio|riki|sugata|gouda|onizuka)/")),
    ("legacy_backup_path", re.compile(r"assets/characters/_original_backup")),
    ("legacy_enemies_path", re.compile(r"assets/enemies/")),
    ("legacy_ui_path", re.compile(r"assets/ui/(?!v46)")),
    (
        "legacy_skinkit_call",
        re.compile(r'SkinKit\.apply\([^)]*"(?:kunio|riki|sugata|gouda|onizuka)"'),
    ),
    (
        "legacy_codex_look",
        re.compile(r'"(?:bosozoku_leader|street_boss)"\s*:\s*\[\s*"onizuka"'),
    ),
    (
        "legacy_aim_frames_key",
        re.compile(r'^\s*"(?:kunio|riki|sugata|gouda|onizuka)"\s*:\s*\{900:'),
    ),
)


def audit_source_asset_refs(repo_root: Path) -> tuple[dict[str, Any], list[Finding]]:
    findings: list[Finding] = []
    hits: list[dict[str, Any]] = []
    portrait_refs: set[str] = set()

    scan_targets: list[Path] = []
    for sub in ("scenes", "scripts", "dlc"):
        d = repo_root / sub
        if d.is_dir():
            for p in sorted(d.rglob("*")):
                if p.is_file() and p.suffix in (".gd", ".tscn", ".tres", ".cfg"):
                    scan_targets.append(p)
    pg = repo_root / "project.godot"
    if pg.is_file():
        scan_targets.append(pg)

    for p in scan_targets:
        rel = p.relative_to(repo_root).as_posix()
        for lineno, raw in enumerate(
            p.read_text(encoding="utf-8", errors="replace").splitlines(), 1
        ):
            stripped = raw.strip()
            if stripped.startswith("#") or stripped.startswith(";"):
                continue
            code_part = raw.split("#", 1)[0] if p.suffix == ".gd" else raw
            for kind, pat in _LEGACY_REF_PATTERNS:
                if pat.search(code_part):
                    hits.append(
                        {"file": rel, "line": lineno, "kind": kind, "snippet": stripped[:140]}
                    )
            for pm in re.finditer(r"assets/portraits/[A-Za-z0-9_.-]+\.(?:svg|png)", code_part):
                portrait_refs.add(pm.group(0))

    meta = {
        "legacy_ref_count": len(hits),
        "legacy_ref_files": sorted({h["file"] for h in hits}),
        "legacy_refs": hits,
        "npc_portrait_refs": sorted(portrait_refs),
    }

    if hits:
        findings.append(
            Finding(
                "assets_source",
                "LEGACY_SOURCE_REFS_PRESENT",
                "RELEASE_BLOCKER",
                f"源码中仍有 {len(hits)} 处旧原作素材引用（分布在 {len(meta['legacy_ref_files'])} 个文件），阻断 A 组从 APK 排除",
                {"files": meta["legacy_ref_files"], "count": len(hits)},
            )
        )
    else:
        findings.append(
            Finding(
                "assets_source",
                "LEGACY_SOURCE_REFS_CLEAN",
                "PASS",
                "scenes/scripts/dlc/project.godot 中未检出旧原作素材运行时引用",
            )
        )

    credits = repo_root / "CREDITS.md"
    if portrait_refs and credits.is_file():
        ctext = credits.read_text(encoding="utf-8", errors="replace")
        if "assets/portraits" not in ctext:
            findings.append(
                Finding(
                    "assets_source",
                    "CREDITS_PORTRAITS_MISSING",
                    "WARN",
                    f"CREDITS.md 未登记正在打包引用的 {len(portrait_refs)} 张 NPC 头像（assets/portraits/*.svg），建议补明来源/许可或替换为原创像素头像",
                    {"portraits": sorted(portrait_refs)},
                )
            )

    return meta, findings


# ---------------------------------------------------------------------------
# 5. CI Workflow & Signing Policy Audit
# ---------------------------------------------------------------------------
def audit_ci_workflow(repo_root: Path) -> tuple[dict[str, Any], list[Finding]]:
    findings: list[Finding] = []
    wf_path = repo_root / ".github" / "workflows" / "godot-ci.yml"
    if not wf_path.is_file():
        findings.append(
            Finding("ci", "CI_WORKFLOW_MISSING", "WARN", "未找到 .github/workflows/godot-ci.yml")
        )
        return {}, findings

    text = wf_path.read_text(encoding="utf-8", errors="replace")
    has_push_branches = bool(re.search(r"^\s*branches:\s*\[.*(?:main|master)", text, re.M))
    export_block_m = re.search(
        r"^  export-android:\s*\n(.*?)(?=^  [A-Za-z0-9_-]+:|\Z)", text, re.M | re.S
    )
    release_block_m = re.search(r"^  release:\s*\n(.*?)(?=^  [A-Za-z0-9_-]+:|\Z)", text, re.M | re.S)
    eb = export_block_m.group(1) if export_block_m else ""
    rb = release_block_m.group(1) if release_block_m else ""

    release_if = ""
    if_m = re.search(r"^\s*if:\s*(.+)$", rb, re.M)
    if if_m:
        release_if = if_m.group(1).strip()

    has_auto_tag = "auto-$(date" in rb
    has_debug_fallback = "回退为 debug" in text or "--export-debug" in text
    release_forbids_debug_fallback = bool(
        "IS_RELEASE_TAG" in eb and re.search(r"elif\s+\[\s*\"\$IS_RELEASE_TAG\"", eb)
    )
    has_strict_apk_gate = "android_release_check.py" in rb and "--strict-release" in rb

    meta = {
        "has_push_branches": has_push_branches,
        "release_if": release_if,
        "has_auto_tag": has_auto_tag,
        "has_debug_fallback": has_debug_fallback,
        "release_forbids_debug_fallback": release_forbids_debug_fallback,
        "has_strict_apk_gate": has_strict_apk_gate,
    }

    tag_guarded = (
        "github.event_name == 'push'" in release_if
        and "startsWith(github.ref, 'refs/tags/v')" in release_if
    )
    if tag_guarded:
        findings.append(
            Finding(
                "ci",
                "CI_RELEASE_TAG_GUARDED",
                "PASS",
                f"release job 已限制为仅版本 tag 触发：{release_if}",
            )
        )
    elif release_block_m:
        findings.append(
            Finding(
                "ci",
                "CI_PUSH_AUTO_RELEASE_BUG",
                "RELEASE_BLOCKER",
                f"godot-ci.yml 的 release job 条件不严格（当前：{release_if or '(未设置)'}），应改为 `github.event_name == 'push' && startsWith(github.ref, 'refs/tags/v')`",
                meta,
            )
        )

    if has_auto_tag:
        findings.append(
            Finding(
                "ci",
                "CI_AUTO_TAG_RELEASE_PRESENT",
                "RELEASE_BLOCKER",
                "release job 仍包含 auto-$(date...) 自动打标发版逻辑，应移除并仅接受语义化版本 tag",
                meta,
            )
        )

    if has_debug_fallback:
        if release_forbids_debug_fallback:
            findings.append(
                Finding(
                    "ci",
                    "CI_RELEASE_DEBUG_FORBIDDEN",
                    "PASS",
                    "export-android 已限制仅非 tag 分支/PR 可回退 debug 产物，正式版本 tag 缺密钥直接失败",
                )
            )
        else:
            findings.append(
                Finding(
                    "ci",
                    "CI_RELEASE_ALLOWS_DEBUG_FALLBACK",
                    "RELEASE_BLOCKER",
                    "export-android 未在正式版本 tag 下禁止 debug 签名回退，存在调试包误发布风险",
                    meta,
                )
            )

    if has_strict_apk_gate:
        findings.append(
            Finding(
                "ci",
                "CI_APK_RELEASE_GATE_WIRED",
                "PASS",
                "release job 已接入 tools/android_release_check.py --strict-release 正式门禁",
            )
        )
    else:
        findings.append(
            Finding(
                "ci",
                "CI_NO_APK_RELEASE_GATE",
                "WARN",
                "CI release job 尚未接入 tools/android_release_check.py --apk ... --strict-release 自动校验步骤",
            )
        )

    return meta, findings


# ---------------------------------------------------------------------------
# 6. Old Save Compatibility Simulation & Audit
# ---------------------------------------------------------------------------
def simulate_game_profile_merge(parsed: dict[str, Any]) -> dict[str, Any]:
    """Mirror GameProfile.load_save() dict merge semantics from scripts/game_profile.gd."""
    data: dict[str, Any] = {
        "version": 1,
        "difficulty": "normal",
        "char_xp": {},
        "weapon_lv": {},
        "best_wave": 0,
        "challenges": {},
        "pack_clears": {},
        "tutorial_done": False,
        "ng_plus": 0,
        "codex": {"zombies": {}, "mutants": {}, "bosses": {}, "weapons": {}, "items": {}},
        "stats": {"kills": 0, "best_combo": 0, "clears": 0, "play_time": 0.0, "deaths": 0},
        "level_rank": {},
        "settings": {
            "music": 0.75,
            "sfx": 1.0,
            "btn_scale": 1.0,
            "quality": "high",
            "hd2d_lighting": True,
        },
    }
    for k, v in parsed.items():
        if k in data and isinstance(data[k], dict) and isinstance(v, dict):
            merged = dict(data[k])
            merged.update(v)
            data[k] = merged
        else:
            data[k] = v
    return data


def audit_save_compatibility(repo_root: Path) -> tuple[dict[str, Any], list[Finding]]:
    findings: list[Finding] = []
    char_gd = repo_root / "scripts" / "character_data.gd"
    gp_gd = repo_root / "scripts" / "game_profile.gd"
    ach_gd = repo_root / "scripts" / "achievements.gd"
    eco_gd = repo_root / "scripts" / "economy.gd"
    save_store_gd = repo_root / "scripts" / "save_store.gd"

    save_store_present = False
    if save_store_gd.is_file():
        sst = save_store_gd.read_text(encoding="utf-8", errors="replace")
        save_store_present = all(tok in sst for tok in ("write_json_atomic", ".tmp", ".bak"))

    save_paths: list[str] = []
    non_atomic_writers: list[str] = []
    for p in (gp_gd, ach_gd, eco_gd):
        if p.is_file():
            txt = p.read_text(encoding="utf-8", errors="replace")
            for m in re.finditer(r"user://[A-Za-z0-9_.-]+", txt):
                if m.group(0) not in save_paths:
                    save_paths.append(m.group(0))
            if "FileAccess.WRITE" in txt and "rename" not in txt:
                non_atomic_writers.append(p.relative_to(repo_root).as_posix())

    missing_char_ids: list[str] = []
    missing_specials: list[str] = []
    if char_gd.is_file():
        ctext = char_gd.read_text(encoding="utf-8", errors="replace")
        for cid in EXPECTED_CHARACTER_IDS:
            if f'"{cid}"' not in ctext:
                missing_char_ids.append(cid)
        for sp in EXPECTED_LEGACY_SPECIALS:
            if f'"{sp}"' not in ctext:
                missing_specials.append(sp)

    has_dict_type_bug = False
    if gp_gd.is_file():
        gpt = gp_gd.read_text(encoding="utf-8", errors="replace")
        if "else:\n\t\t\t\t_data[k] = parsed[k]" in gpt:
            has_dict_type_bug = True

    meta = {
        "save_paths": sorted(save_paths),
        "save_store_present": save_store_present,
        "missing_character_ids": missing_char_ids,
        "missing_legacy_specials": missing_specials,
        "game_profile_non_dict_overwrite_risk": has_dict_type_bug,
        "non_atomic_writers": non_atomic_writers,
    }

    if missing_char_ids or missing_specials:
        findings.append(
            Finding(
                "save_compat",
                "SAVE_ID_REGRESSION",
                "FAIL",
                f"角色或必杀内部 ID 缺失：chars={missing_char_ids}, specials={missing_specials}",
                meta,
            )
        )
    else:
        findings.append(
            Finding(
                "save_compat",
                "SAVE_IDS_PRESERVED",
                "PASS",
                f"全部 11 个角色 ID 与 5 个旧必杀 ID 完整保留，存档文件：{', '.join(sorted(save_paths))}",
            )
        )

    if save_store_present and not non_atomic_writers and not has_dict_type_bug:
        findings.append(
            Finding(
                "save_compat",
                "SAVE_HARDENING_OK",
                "PASS",
                "存档写入已通过 scripts/save_store.gd 实现原子落盘与备份恢复，且已消除非字典覆盖风险",
            )
        )

    if has_dict_type_bug:
        findings.append(
            Finding(
                "save_compat",
                "SAVE_NON_DICT_OVERWRITE_RISK",
                "WARN",
                "scripts/game_profile.gd load_save() 遇到旧档/损坏 JSON 中将字典键存成 null 或 [] 时会覆盖默认 Dictionary，建议增加类型校验（若 _data[k] is Dictionary 且 parsed[k] 非 Dictionary 则跳过）",
            )
        )

    if non_atomic_writers:
        findings.append(
            Finding(
                "save_compat",
                "SAVE_NON_ATOMIC_WRITE",
                "WARN",
                f"以下存档脚本直接 FileAccess.WRITE 覆盖原文件（建议先写 .tmp 再 rename）：{', '.join(non_atomic_writers)}",
                {"files": non_atomic_writers},
            )
        )

    return meta, findings


# ---------------------------------------------------------------------------
# 7. Binary AndroidManifest.xml (AXML), APK Signature Block & Godot PCK Parser
# ---------------------------------------------------------------------------
def parse_axml_manifest(data: bytes) -> dict[str, Any]:
    """Parse Android binary XML (AXML) manifest attributes without aapt."""
    result: dict[str, Any] = {
        "package": None,
        "versionCode": None,
        "versionName": None,
        "compileSdkVersion": None,
        "minSdkVersion": None,
        "targetSdkVersion": None,
        "glEsVersion": None,
        "debuggable": None,
        "allowBackup": None,
        "extractNativeLibs": None,
        "activities": [],
        "permissions": [],
    }
    if len(data) < 8:
        return result
    pos = 8
    strings: list[str] = []
    while pos + 8 <= len(data):
        ctype, chdr, csize = struct.unpack_from("<HHI", data, pos)
        if csize < 8 or pos + csize > len(data):
            break
        if ctype == RES_STRING_POOL_TYPE and csize >= 28:
            scount, _stcount, flags, sstart, _ststart = struct.unpack_from("<IIIII", data, pos + 8)
            is_utf8 = bool(flags & (1 << 8))
            pool_base = pos + sstart
            strings = []
            for i in range(scount):
                off_pos = pos + chdr + 4 * i
                if off_pos + 4 > pos + csize:
                    break
                off = struct.unpack_from("<I", data, off_pos)[0]
                p = pool_base + off
                if p >= len(data):
                    strings.append("")
                    continue
                if is_utf8:
                    u16len = data[p]
                    p += 1
                    if u16len & 0x80:
                        p += 1
                    if p >= len(data):
                        strings.append("")
                        continue
                    u8len = data[p]
                    p += 1
                    if u8len & 0x80 and p < len(data):
                        u8len = ((u8len & 0x7F) << 8) | data[p]
                        p += 1
                    strings.append(data[p : p + u8len].decode("utf-8", errors="replace"))
                else:
                    if p + 2 > len(data):
                        strings.append("")
                        continue
                    u16len = struct.unpack_from("<H", data, p)[0]
                    p += 2
                    if u16len & 0x8000 and p + 2 <= len(data):
                        u16len = ((u16len & 0x7FFF) << 16) | struct.unpack_from("<H", data, p)[0]
                        p += 2
                    strings.append(data[p : p + u16len * 2].decode("utf-16le", errors="replace"))
        elif ctype == RES_XML_START_ELEMENT_TYPE and pos + 36 <= len(data):
            _ns_idx, name_idx = struct.unpack_from("<ii", data, pos + 16)
            attr_start, attr_size, attr_count = struct.unpack_from("<HHH", data, pos + 24)
            tag = strings[name_idx] if 0 <= name_idx < len(strings) else ""
            attrs: dict[str, Any] = {}
            ap = pos + 16 + attr_start
            for _ in range(attr_count):
                if ap + 20 > pos + csize:
                    break
                _ans, aname, _araw, _atsize, _ares0, atype, adata = struct.unpack_from(
                    "<iiiHBBI", data, ap
                )
                k = strings[aname] if 0 <= aname < len(strings) else str(aname)
                if atype == 0x03 and 0 <= adata < len(strings):
                    v: Any = strings[adata]
                elif atype == 0x12:
                    v = bool(adata)
                elif atype in (0x10, 0x11):
                    v = adata
                else:
                    v = f"type={atype}:0x{adata:x}"
                attrs[k] = v
                ap += max(attr_size, 20)

            if tag == "manifest":
                for key in ("package", "versionCode", "versionName", "compileSdkVersion"):
                    if key in attrs:
                        result[key] = attrs[key]
            elif tag == "uses-sdk":
                if "minSdkVersion" in attrs:
                    result["minSdkVersion"] = attrs["minSdkVersion"]
                if "targetSdkVersion" in attrs:
                    result["targetSdkVersion"] = attrs["targetSdkVersion"]
            elif tag == "uses-feature" and "glEsVersion" in attrs:
                result["glEsVersion"] = f"0x{int(attrs['glEsVersion']):08x}"
            elif tag == "uses-permission" and "name" in attrs:
                result["permissions"].append(attrs["name"])
            elif tag == "application":
                for key in ("debuggable", "allowBackup", "extractNativeLibs"):
                    if key in attrs:
                        result[key] = attrs[key]
            elif tag == "activity":
                result["activities"].append(
                    {
                        "name": attrs.get("name"),
                        "screenOrientation": attrs.get("screenOrientation"),
                        "resizeableActivity": attrs.get("resizeableActivity"),
                        "exported": attrs.get("exported"),
                    }
                )
        pos += csize
    return result


def parse_apk_signing_block(apk_path: Path) -> dict[str, Any]:
    """Scan APK Signing Block 42 for v2/v3 signature scheme IDs."""
    info: dict[str, Any] = {"present": False, "scheme_ids": [], "has_v2": False, "has_v3": False}
    raw = apk_path.read_bytes()
    idx = raw.rfind(APK_SIG_BLOCK_MAGIC)
    if idx == -1 or idx < 8:
        return info
    blk_size = struct.unpack_from("<Q", raw, idx - 8)[0]
    # APK Sig Block layout: uint64(size) + pairs + uint64(size) + 16-byte magic.
    # blk_size covers pairs + trailing uint64(size) + magic, so leading uint64 sits at idx + 16 - blk_size - 8.
    start = idx + 16 - blk_size - 8
    if start < 0 or start + 8 > idx - 8:
        return info
    head_size = struct.unpack_from("<Q", raw, start)[0]
    if head_size != blk_size:
        return info
    info["present"] = True
    pos = start + 8
    end = idx - 8
    ids: list[str] = []
    while pos + 12 <= end:
        pair_len = struct.unpack_from("<Q", raw, pos)[0]
        if pair_len < 4 or pos + 8 + pair_len > end:
            break
        scheme_id = struct.unpack_from("<I", raw, pos + 8)[0]
        ids.append(f"0x{scheme_id:08x}")
        if scheme_id == APK_SIG_SCHEME_V2_ID:
            info["has_v2"] = True
        if scheme_id == APK_SIG_SCHEME_V3_ID:
            info["has_v3"] = True
        pos += 8 + pair_len
    info["scheme_ids"] = ids
    return info


def inspect_jar_cert(apk_path: Path) -> dict[str, Any]:
    keytool = shutil.which("keytool")
    if not keytool:
        return {"checked": False, "reason": "keytool not found on PATH"}
    proc = subprocess.run(
        [keytool, "-printcert", "-jarfile", str(apk_path)],
        capture_output=True,
        text=True,
        timeout=20,
        check=False,
    )
    out = proc.stdout + "\n" + proc.stderr
    owner_m = re.search(r"Owner:\s*(.+)", out)
    sha256_m = re.search(r"SHA256:\s*([0-9A-F:]+)", out)
    owner = owner_m.group(1).strip() if owner_m else ""
    if proc.returncode != 0 or not owner:
        return {"checked": False, "reason": out.strip()[:200] or "no signer certificate found"}
    is_debug_cert = "CN=Android Debug" in owner
    return {
        "checked": True,
        "owner": owner,
        "sha256": sha256_m.group(1).strip() if sha256_m else "",
        "is_debug_cert": is_debug_cert,
    }


def parse_godot_pck(data: bytes) -> dict[str, Any]:
    """Parse a Godot 3/4 standalone .pck archive header and file table (v1/v2)."""
    if len(data) < 4 or data[:4] != GODOT_PCK_MAGIC:
        raise ValueError("Invalid Godot PCK magic (expected GDPC)")
    pos = 4
    fmt_version, ver_major, ver_minor, ver_patch = struct.unpack_from("<IIII", data, pos)
    pos += 16
    if fmt_version >= 2:
        _pack_flags, file_base = struct.unpack_from("<IQ", data, pos)
        pos += 12
    else:
        file_base = 0
    # 16 reserved uint32s
    pos += 64
    file_count = struct.unpack_from("<I", data, pos)[0]
    pos += 4
    entries: list[dict[str, Any]] = []
    for _ in range(file_count):
        if pos + 4 > len(data):
            break
        path_len = struct.unpack_from("<I", data, pos)[0]
        pos += 4
        raw_path = data[pos : pos + path_len].rstrip(b"\x00").decode("utf-8", errors="replace")
        pos += path_len
        offset, size = struct.unpack_from("<QQ", data, pos)
        pos += 16
        pos += 16  # md5
        if fmt_version >= 2:
            pos += 4  # flags
        clean = raw_path.replace("res://", "")
        entries.append({"path": clean, "offset": file_base + offset, "size": size})
    return {
        "format_version": fmt_version,
        "engine_version": f"{ver_major}.{ver_minor}.{ver_patch}",
        "file_count": len(entries),
        "entries": entries,
    }


def _evaluate_res_entries(
    entries: list[tuple[str, int, int]],
    import_links: dict[str, list[str]],
    imported_files: dict[str, int],
) -> tuple[dict[str, Any], list[Finding]]:
    findings: list[Finding] = []
    banned_counts: collections.Counter[str] = collections.Counter()
    banned_bytes: collections.Counter[str] = collections.Counter()
    aim_imports = 0
    bloat_counts: collections.Counter[str] = collections.Counter()
    bloat_bytes: collections.Counter[str] = collections.Counter()
    linked_imported_all: set[str] = set()
    banned_imported_seen: dict[str, set[str]] = collections.defaultdict(set)
    bloat_imported_seen: dict[str, set[str]] = collections.defaultdict(set)

    for rel, size, _csize in entries:
        linked = import_links.get(rel, [])
        for imp in linked:
            linked_imported_all.add(imp)

        bcat = _classify_banned_path(rel)
        if bcat:
            banned_counts[bcat] += 1
            banned_bytes[bcat] += size
            if bcat.startswith("group_a:") and "/aim_" in rel:
                aim_imports += 1
            for imp in linked:
                if imp in imported_files and imp not in banned_imported_seen[bcat]:
                    banned_imported_seen[bcat].add(imp)
                    banned_bytes[bcat] += imported_files[imp]

        bloat_cat = _classify_bloat_path(rel)
        if bloat_cat:
            bloat_counts[bloat_cat] += 1
            bloat_bytes[bloat_cat] += size
            for imp in linked:
                if imp in imported_files and imp not in bloat_imported_seen[bloat_cat]:
                    bloat_imported_seen[bloat_cat].add(imp)
                    bloat_bytes[bloat_cat] += imported_files[imp]

    orphans = sorted(set(imported_files.keys()) - linked_imported_all)
    group_a_entries = sum(v for k, v in banned_counts.items() if k.startswith("group_a:"))
    group_a_linked_ctex = sum(len(v) for k, v in banned_imported_seen.items() if k.startswith("group_a:"))
    group_a_total_bytes = sum(v for k, v in banned_bytes.items() if k.startswith("group_a:"))
    bcde_entries = sum(v for k, v in banned_counts.items() if not k.startswith("group_a:"))
    bloat_total_bytes = sum(bloat_bytes.values())

    ext_counts: collections.Counter[str] = collections.Counter()
    ext_bytes: collections.Counter[str] = collections.Counter()
    for imp_path, sz in imported_files.items():
        ext = imp_path.rsplit(".", 1)[-1] if "." in imp_path else "(none)"
        ext_counts[ext] += 1
        ext_bytes[ext] += sz

    stats = {
        "imported_total": len(imported_files),
        "imported_orphans": len(orphans),
        "imported_by_ext": {k: {"count": ext_counts[k], "bytes": ext_bytes[k]} for k in sorted(ext_counts)},
        "group_a_import_entries": group_a_entries,
        "group_a_aim_entries": aim_imports,
        "group_a_linked_ctex": group_a_linked_ctex,
        "group_a_total_bytes": group_a_total_bytes,
        "group_a_breakdown": {
            k: {"entries": banned_counts[k], "ctex": len(banned_imported_seen[k]), "bytes": banned_bytes[k]}
            for k in sorted(banned_counts)
            if k.startswith("group_a:")
        },
        "bcde_entries": bcde_entries,
        "bloat_breakdown": {
            k: {"entries": bloat_counts[k], "linked_imported": len(bloat_imported_seen[k]), "bytes": bloat_bytes[k]}
            for k in sorted(bloat_counts)
        },
        "bloat_total_bytes": bloat_total_bytes,
    }

    if bcde_entries > 0:
        findings.append(
            Finding(
                "artifact",
                "APK_BCDE_LEAKED",
                "FAIL",
                f"包内发现 {bcde_entries} 个应隔离的 B/C/D/E 旧素材条目",
                {"bcde_entries": bcde_entries},
            )
        )
    else:
        findings.append(
            Finding("artifact", "APK_BCDE_CLEAN", "PASS", "包内 B/C/D/E 旧素材残留为 0")
        )

    if group_a_entries > 0:
        findings.append(
            Finding(
                "artifact",
                "APK_GROUP_A_PRESENT",
                "RELEASE_BLOCKER",
                f"包内仍打包 A 组旧 5 位角色素材：{group_a_entries} 个 .import（含 {aim_imports} 个 aim_）+ {group_a_linked_ctex} 个 .ctex，合计 {group_a_total_bytes} 字节（不可公开分发）",
                stats["group_a_breakdown"],
            )
        )
    else:
        findings.append(
            Finding("artifact", "APK_GROUP_A_CLEAN", "PASS", "包内 A 组旧 5 位角色素材残留为 0")
        )

    if bloat_total_bytes > 0:
        findings.append(
            Finding(
                "artifact",
                "APK_NON_RUNTIME_BLOAT",
                "WARN",
                f"包内含非运行时目录 docs/ 与 tests/，合计 {bloat_total_bytes} 字节（{bloat_total_bytes / (1024 * 1024):.2f} MiB）",
                stats["bloat_breakdown"],
            )
        )

    if orphans:
        findings.append(
            Finding(
                "artifact",
                "APK_ORPHAN_IMPORTED",
                "WARN",
                f"发现 {len(orphans)} 个未被 .import 引用的孤立 .godot/imported 文件",
                {"sample": orphans[:10]},
            )
        )

    return stats, findings


def audit_apk_or_pck(artifact_path: Path) -> tuple[dict[str, Any], list[Finding]]:
    findings: list[Finding] = []
    if not artifact_path.is_file():
        findings.append(
            Finding("artifact", "ARTIFACT_MISSING", "FAIL", f"未找到产物文件：{artifact_path}")
        )
        return {}, findings

    file_size = artifact_path.stat().st_size
    sha256 = _sha256_file(artifact_path)

    # Check if standalone Godot .pck
    with artifact_path.open("rb") as f:
        magic = f.read(4)
    if magic == GODOT_PCK_MAGIC:
        pck = parse_godot_pck(artifact_path.read_bytes())
        entries: list[tuple[str, int, int]] = []
        imported_files: dict[str, int] = {}
        for item in pck["entries"]:
            rel = item["path"]
            sz = int(item["size"])
            if rel.startswith(".godot/imported/"):
                imported_files[rel] = sz
            else:
                entries.append((rel, sz, sz))
        stats, eval_findings = _evaluate_res_entries(entries, {}, imported_files)
        findings.extend(eval_findings)
        meta = {
            "kind": "pck",
            "path": str(artifact_path),
            "size_bytes": file_size,
            "sha256": sha256,
            "pck": {
                "format_version": pck["format_version"],
                "engine_version": pck["engine_version"],
                "file_count": pck["file_count"],
            },
            "resources": stats,
        }
        return meta, findings

    # Otherwise inspect as APK ZIP
    if not zipfile.is_zipfile(artifact_path):
        findings.append(
            Finding("artifact", "ARTIFACT_INVALID_FORMAT", "FAIL", f"产物既非 APK/ZIP 也非 Godot PCK：{artifact_path}")
        )
        return {}, findings

    with zipfile.ZipFile(artifact_path, "r") as z:
        infos = z.infolist()
        entries = []
        import_links: dict[str, list[str]] = {}
        imported_files = {}
        abis: dict[str, dict[str, int]] = {}
        has_embedded_pck = False
        frames_json_files: list[str] = []
        assets_count = 0
        assets_uncompressed = 0
        assets_compressed = 0

        for i in infos:
            n = i.filename
            if n.startswith("lib/") and n.endswith(".so"):
                parts = n.split("/")
                if len(parts) >= 3:
                    abis.setdefault(parts[1], {})[parts[2]] = i.file_size
            if n.startswith("assets/"):
                assets_count += 1
                assets_uncompressed += i.file_size
                assets_compressed += i.compress_size
                rel = n[len("assets/") :]
                if rel.endswith(".pck"):
                    has_embedded_pck = True
                if rel.startswith(".godot/imported/"):
                    imported_files[rel] = i.file_size
                else:
                    entries.append((rel, i.file_size, i.compress_size))
                    if rel.endswith("/frames.json"):
                        frames_json_files.append(rel)
                    if rel.endswith(".import"):
                        txt = z.read(n).decode("utf-8", errors="replace")
                        links = []
                        for line in txt.splitlines():
                            if line.startswith("path="):
                                raw_p = _strip_quotes(line.split("=", 1)[1])
                                links.append(raw_p.replace("res://", ""))
                        if links:
                            import_links[rel] = links

        manifest = parse_axml_manifest(z.read("AndroidManifest.xml")) if "AndroidManifest.xml" in z.namelist() else {}

    res_stats, eval_findings = _evaluate_res_entries(entries, import_links, imported_files)
    findings.extend(eval_findings)

    sig_block = parse_apk_signing_block(artifact_path)
    cert = inspect_jar_cert(artifact_path)

    # Manifest checks
    if manifest.get("debuggable") is True:
        findings.append(
            Finding(
                "artifact",
                "APK_DEBUGGABLE_TRUE",
                "RELEASE_BLOCKER",
                "AndroidManifest.xml 中 android:debuggable=true（由 --export-debug 调试模板导出，禁止正式发布）",
            )
        )
    elif manifest.get("debuggable") is False:
        findings.append(
            Finding("artifact", "APK_DEBUGGABLE_FALSE", "PASS", "android:debuggable=false（Release 导出模板）")
        )

    if not sig_block.get("has_v2"):
        findings.append(
            Finding(
                "artifact",
                "APK_MISSING_V2_SIGNATURE",
                "RELEASE_BLOCKER",
                f"APK 缺少 Signature Scheme v2（targetSdk={manifest.get('targetSdkVersion')} 要求 v2+）",
                sig_block,
            )
        )
    else:
        findings.append(
            Finding(
                "artifact",
                "APK_V2_V3_SIGNATURE_OK",
                "PASS",
                f"APK Signature Block 包含方案：{', '.join(sig_block['scheme_ids'])}",
            )
        )

    if cert.get("checked") and cert.get("is_debug_cert"):
        findings.append(
            Finding(
                "artifact",
                "APK_DEBUG_CERT",
                "RELEASE_BLOCKER",
                f"APK 使用调试证书签名（{cert.get('owner')}），无法用于正式发布且跨 CI 构建覆盖安装会失败",
                cert,
            )
        )
    elif cert.get("checked"):
        findings.append(
            Finding("artifact", "APK_RELEASE_CERT_OK", "PASS", f"APK 正式签名证书：{cert.get('owner')}", cert)
        )
    else:
        findings.append(
            Finding(
                "artifact",
                "APK_CERT_UNVERIFIED",
                "RELEASE_BLOCKER",
                f"无法校验 APK 签名证书（未签名或缺少 keytool），正式发布必须通过证书核验：{cert.get('reason', '')}",
                cert,
            )
        )

    target_sdk = manifest.get("targetSdkVersion")
    if isinstance(target_sdk, int) and target_sdk < 34:
        findings.append(
            Finding(
                "artifact",
                "APK_TARGET_SDK_LOW",
                "WARN",
                f"targetSdkVersion={target_sdk} 低于 34（Android 14），发布商店前建议升级导出模板",
            )
        )

    if manifest.get("allowBackup") is False:
        findings.append(
            Finding(
                "artifact",
                "APK_ALLOW_BACKUP_FALSE",
                "INFO",
                "allowBackup=false：卸载或重签名重装时本地 user:// 存档不会经系统备份恢复，必须确保正式签名密钥永久一致",
            )
        )

    meta = {
        "kind": "apk",
        "path": str(artifact_path),
        "size_bytes": file_size,
        "sha256": sha256,
        "zip_entries": len(infos),
        "assets_entries": assets_count,
        "assets_uncompressed_bytes": assets_uncompressed,
        "assets_compressed_bytes": assets_compressed,
        "has_embedded_pck": has_embedded_pck,
        "frames_json_files": sorted(frames_json_files),
        "abis": abis,
        "manifest": manifest,
        "signing_block": sig_block,
        "jar_cert": cert,
        "resources": res_stats,
    }
    return meta, findings


# ---------------------------------------------------------------------------
# Aggregator & Formatters
# ---------------------------------------------------------------------------
def run_audit(repo_root: Path, apk_path: Path | None = None) -> dict[str, Any]:
    report: dict[str, Any] = {
        "repo": str(repo_root),
        "sections": {},
        "findings": [],
    }
    checks: list[tuple[str, Callable[[Path], tuple[dict[str, Any], list[Finding]]]]] = [
        ("display", audit_display_and_layout),
        ("safe_area", audit_safe_area),
        ("export", audit_export_presets),
        ("assets_source", audit_source_asset_refs),
        ("ci", audit_ci_workflow),
        ("save_compat", audit_save_compatibility),
    ]
    all_findings: list[Finding] = []
    for key, fn in checks:
        sec_meta, sec_findings = fn(repo_root)
        report["sections"][key] = sec_meta
        all_findings.extend(sec_findings)

    if apk_path is not None:
        art_meta, art_findings = audit_apk_or_pck(apk_path)
        report["sections"]["artifact"] = art_meta
        all_findings.extend(art_findings)

    counts = collections.Counter(f.severity for f in all_findings)
    report["summary"] = {
        "PASS": counts["PASS"],
        "INFO": counts["INFO"],
        "WARN": counts["WARN"],
        "RELEASE_BLOCKER": counts["RELEASE_BLOCKER"],
        "FAIL": counts["FAIL"],
        "release_ready": counts["RELEASE_BLOCKER"] == 0 and counts["FAIL"] == 0,
    }
    report["findings"] = [asdict(f) for f in all_findings]
    return report


def format_report(report: dict[str, Any], fmt: str) -> str:
    if fmt == "json":
        return json.dumps(report, ensure_ascii=False, indent=2)

    lines: list[str] = []
    s = report["summary"]
    status = "RELEASE_READY" if s["release_ready"] else "NOT_RELEASE_READY"
    if fmt == "markdown":
        lines.append(f"# Android 发布资产与交付验收报告（{status}）")
        lines.append("")
        lines.append(
            f"- PASS: {s['PASS']} | INFO: {s['INFO']} | WARN: {s['WARN']} | RELEASE_BLOCKER: {s['RELEASE_BLOCKER']} | FAIL: {s['FAIL']}"
        )
        art = report["sections"].get("artifact")
        if art:
            lines.append(
                f"- 产物: `{art.get('path')}` ({art.get('size_bytes')} B, SHA-256 `{art.get('sha256')}`)"
            )
        lines.append("")
        lines.append("| 级别 | 模块 | 编号 | 说明 |")
        lines.append("|---|---|---|---|")
        for f in report["findings"]:
            msg = f["message"].replace("|", "\\|")
            lines.append(f"| {f['severity']} | {f['check']} | `{f['code']}` | {msg} |")
        return "\n".join(lines)

    lines.append(f"=== Nekketsu-Zombie Android Release Check [{status}] ===")
    lines.append(f"Repo: {report['repo']}")
    art = report["sections"].get("artifact")
    if art:
        lines.append(f"Artifact: {art.get('path')} ({art.get('size_bytes')} B, sha256={art.get('sha256')})")
        mf = art.get("manifest")
        if mf:
            lines.append(
                f"Manifest: pkg={mf.get('package')} vCode={mf.get('versionCode')} vName={mf.get('versionName')} "
                f"minSdk={mf.get('minSdkVersion')} targetSdk={mf.get('targetSdkVersion')} debuggable={mf.get('debuggable')}"
            )
    lines.append(
        f"Summary: PASS={s['PASS']} INFO={s['INFO']} WARN={s['WARN']} "
        f"RELEASE_BLOCKER={s['RELEASE_BLOCKER']} FAIL={s['FAIL']}"
    )
    lines.append("")
    for f in report["findings"]:
        lines.append(f"[{f['severity']:15s}] {f['check']}.{f['code']}: {f['message']}")
    return "\n".join(lines)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Nekketsu-Zombie Android release audit & CI gate")
    parser.add_argument(
        "--repo",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
        help="Path to Nekketsu-Zombie repository root",
    )
    parser.add_argument(
        "--apk",
        type=Path,
        default=None,
        help="Optional path to exported Android .apk or standalone Godot .pck",
    )
    parser.add_argument(
        "--strict-release",
        action="store_true",
        help="Exit 1 if any RELEASE_BLOCKER or FAIL finding exists",
    )
    parser.add_argument(
        "--format",
        choices=("text", "markdown", "json"),
        default="text",
        help="Report output format",
    )
    parser.add_argument(
        "--json-out",
        type=Path,
        default=None,
        help="Optional path to also write raw JSON report",
    )
    args = parser.parse_args(argv)

    report = run_audit(args.repo.resolve(), args.apk.resolve() if args.apk else None)
    if args.json_out:
        args.json_out.parent.mkdir(parents=True, exist_ok=True)
        args.json_out.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")

    print(format_report(report, args.format))

    if args.strict_release:
        return 0 if report["summary"]["release_ready"] else 1
    return 0 if report["summary"]["FAIL"] == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
