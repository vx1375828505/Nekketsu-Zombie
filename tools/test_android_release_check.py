#!/usr/bin/env python3
"""Unit tests for tools/android_release_check.py."""

from __future__ import annotations

import hashlib
import shutil
import struct
import subprocess
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import android_release_check as arc  # noqa: E402


def _build_minimal_axml(
    *,
    package: str = "com.hotblood.zombie",
    version_code: int = 41,
    version_name: str = "4.6.0",
    min_sdk: int = 21,
    target_sdk: int = 34,
    debuggable: bool = False,
    screen_orientation: int = 11,
    allow_backup: bool = False,
) -> bytes:
    """Build a minimal valid Android binary XML (AXML) manifest for unit testing."""
    str_list: list[str] = []

    def sid(s: str) -> int:
        if s not in str_list:
            str_list.append(s)
        return str_list.index(s)

    def make_start(tag: str, attrs: list[tuple[str, str, object]]) -> bytes:
        tag_id = sid(tag)
        attr_bytes = b""
        for k, kind, val in attrs:
            name_id = sid(k)
            if kind == "str":
                s_id = sid(str(val))
                raw_id = s_id
                atype = 0x03
                adata = s_id
            elif kind == "bool":
                raw_id = -1
                atype = 0x12
                adata = 1 if val else 0
            elif kind == "int":
                raw_id = -1
                atype = 0x10
                adata = int(val)
            else:
                raise ValueError(kind)
            attr_bytes += struct.pack("<iiiHBBI", -1, name_id, raw_id, 8, 0, atype, adata)
        body = (
            struct.pack("<II", 0, 0)  # line, comment
            + struct.pack("<ii", -1, tag_id)
            + struct.pack("<HHHHHH", 20, 20, len(attrs), 0, 0, 0)
            + attr_bytes
        )
        return struct.pack("<HHI", 0x0102, 16, 8 + len(body)) + body

    elements = (
        make_start(
            "manifest",
            [
                ("package", "str", package),
                ("versionCode", "int", version_code),
                ("versionName", "str", version_name),
                ("compileSdkVersion", "int", 34),
            ],
        )
        + make_start(
            "uses-sdk",
            [("minSdkVersion", "int", min_sdk), ("targetSdkVersion", "int", target_sdk)],
        )
        + make_start(
            "uses-feature",
            [("glEsVersion", "int", 0x00030000), ("required", "bool", True)],
        )
        + make_start(
            "application",
            [("debuggable", "bool", debuggable), ("allowBackup", "bool", allow_backup)],
        )
        + make_start(
            "activity",
            [
                ("name", "str", "com.godot.game.GodotApp"),
                ("screenOrientation", "int", screen_orientation),
                ("exported", "bool", True),
                ("resizeableActivity", "bool", True),
            ],
        )
    )

    # Encode UTF-16LE string pool
    offsets = []
    pool_data = bytearray()
    for s in str_list:
        offsets.append(len(pool_data))
        enc = s.encode("utf-16le")
        pool_data.extend(struct.pack("<H", len(s)))
        pool_data.extend(enc)
        pool_data.extend(b"\x00\x00")
    while len(pool_data) % 4 != 0:
        pool_data.append(0)

    hdr_size = 28
    strings_start = hdr_size + 4 * len(str_list)
    pool_size = strings_start + len(pool_data)
    str_pool = (
        struct.pack("<HHI", 0x0001, hdr_size, pool_size)
        + struct.pack("<IIIII", len(str_list), 0, 0, strings_start, 0)
        + b"".join(struct.pack("<I", o) for o in offsets)
        + bytes(pool_data)
    )

    total = 8 + len(str_pool) + len(elements)
    return struct.pack("<HHI", 0x0003, 8, total) + str_pool + elements


def _append_apk_sig_block(apk_path: Path, scheme_ids: list[int]) -> None:
    """Append a synthetic APK Sig Block 42 before EOCD-like trailer (unit-test only)."""
    pairs = bytearray()
    for sid in scheme_ids:
        payload = struct.pack("<I", sid) + b"\x01\x02\x03\x04"
        pairs.extend(struct.pack("<Q", len(payload)))
        pairs.extend(payload)
    # blk_size counts pairs + trailing size(8) + magic(16)
    blk_size = len(pairs) + 24
    block = (
        struct.pack("<Q", blk_size)
        + bytes(pairs)
        + struct.pack("<Q", blk_size)
        + b"APK Sig Block 42"
    )
    raw = apk_path.read_bytes()
    eocd = raw.rfind(b"PK\x05\x06")
    cd_offset = struct.unpack_from("<I", raw, eocd + 16)[0]
    new_eocd = raw[eocd : eocd + 16] + struct.pack("<I", cd_offset + len(block)) + raw[eocd + 20 :]
    apk_path.write_bytes(raw[:cd_offset] + block + raw[cd_offset:eocd] + new_eocd)


def _build_synthetic_pck(entries: list[tuple[str, bytes]], fmt_version: int = 2) -> bytes:
    """Build a minimal valid Godot 4 .pck v2 binary for parser testing."""
    header = bytearray()
    header.extend(b"GDPC")
    header.extend(struct.pack("<IIII", fmt_version, 4, 3, 0))
    header.extend(struct.pack("<IQ", 0, 1024))  # flags, file_base
    header.extend(b"\x00" * 64)  # reserved
    header.extend(struct.pack("<I", len(entries)))
    offset = 0
    for path, content in entries:
        enc = path.encode("utf-8") + b"\x00"
        while len(enc) % 4 != 0:
            enc += b"\x00"
        header.extend(struct.pack("<I", len(enc)))
        header.extend(enc)
        header.extend(struct.pack("<QQ", offset, len(content)))
        header.extend(hashlib.md5(content).digest())
        header.extend(struct.pack("<I", 0))  # flags
        offset += len(content)
    return bytes(header)


def _create_clean_repo(root: Path) -> None:
    (root / "scenes").mkdir(parents=True)
    (root / "scripts").mkdir(parents=True)
    (root / ".github" / "workflows").mkdir(parents=True)

    (root / "project.godot").write_text(
        """config_version=5
[display]
window/size/viewport_width=1280
window/size/viewport_height=720
window/handheld/orientation=4
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
[rendering]
renderer/rendering_method.mobile="gl_compatibility"
textures/canvas_textures/default_texture_filter=0
textures/vram_compression/import_etc2_astc=false
""",
        encoding="utf-8",
    )
    (root / "export_presets.cfg").write_text(
        """[preset.0]
include_filter="assets/characters/*/frames.json"
exclude_filter="assets/characters/_original_backup/*,assets/characters/_extract_log.txt,assets/characters/kunio/*,assets/characters/riki/*,assets/characters/sugata/*,assets/characters/gouda/*,assets/characters/onizuka/*,assets/enemies/*,assets/ui/*,docs/*,tests/*"
script_export_mode=2
[preset.0.options]
package/unique_name="com.hotblood.zombie"
package/name="热血僵尸"
version/code=41
version/name="4.6.0"
architectures/arm64-v8a=true
architectures/armeabi-v7a=false
screen/orientation=4
graphics/vram_texture_compression/astc=false
graphics/vram_texture_compression/etc2=false
""",
        encoding="utf-8",
    )
    (root / ".github" / "workflows" / "godot-ci.yml").write_text(
        """name: CI
on:
  push:
    branches: [main]
    tags: ['v*']
jobs:
  export-android:
    runs-on: ubuntu-latest
    steps:
      - run: |
          IS_RELEASE_TAG=0
          if [ "${GITHUB_EVENT_NAME:-}" = "push" ] && [[ "${GITHUB_REF:-}" =~ ^refs/tags/v ]]; then
            IS_RELEASE_TAG=1
          fi
          if [ -n "${KEYSTORE:-}" ]; then
            echo release
          elif [ "$IS_RELEASE_TAG" -eq 1 ]; then
            exit 1
          else
            echo --export-debug
          fi
  release:
    if: github.event_name == 'push' && startsWith(github.ref, 'refs/tags/v')
    runs-on: ubuntu-latest
    steps:
      - run: python3 tools/android_release_check.py --strict-release --apk build/android/hot-blood-zombie.apk
""",
        encoding="utf-8",
    )
    ids = ", ".join(f'"{cid}"' for cid in arc.EXPECTED_CHARACTER_IDS)
    sps = ", ".join(f'"{sp}"' for sp in arc.EXPECTED_LEGACY_SPECIALS)
    (root / "scripts" / "character_data.gd").write_text(
        f"const IDS := [{ids}]\nconst SP := [{sps}]\n", encoding="utf-8"
    )
    (root / "scripts" / "game_profile.gd").write_text(
        'const SAVE_PATH := "user://profile.json"\n# uses rename\n', encoding="utf-8"
    )
    (root / "scripts" / "achievements.gd").write_text(
        'const SAVE_PATH := "user://achievements.json"\n# uses rename\n', encoding="utf-8"
    )
    (root / "scripts" / "economy.gd").write_text(
        'const SPECIALS_SAVE_PATH := "user://specials.json"\n# uses rename\n', encoding="utf-8"
    )
    for ui in ("hud.gd", "touch_controls.gd", "menu_pad.gd", "dialog_box.gd"):
        (root / "scripts" / ui).write_text("DisplayServer.get_display_safe_area()\n", encoding="utf-8")
    (root / "CREDITS.md").write_text("assets/portraits documented\n", encoding="utf-8")


def _sign_apk_with_release_test_cert(apk_path: Path, tmp_dir: Path) -> None:
    """Sign a synthetic APK with an ephemeral non-debug test certificate (unit tests only)."""
    keytool = shutil.which("keytool")
    jarsigner = shutil.which("jarsigner")
    if not keytool or not jarsigner:
        raise unittest.SkipTest("keytool/jarsigner unavailable for signed APK test")
    ks = tmp_dir / "ephemeral_release_test.keystore"
    subprocess.run(
        [
            keytool,
            "-genkeypair",
            "-keystore",
            str(ks),
            "-alias",
            "testrelease",
            "-keyalg",
            "RSA",
            "-keysize",
            "2048",
            "-validity",
            "30",
            "-storepass",
            "testpass123",
            "-keypass",
            "testpass123",
            "-dname",
            "CN=Nekketsu Test Release,O=HotBlood,C=JP",
        ],
        check=True,
        capture_output=True,
    )
    subprocess.run(
        [
            jarsigner,
            "-keystore",
            str(ks),
            "-storepass",
            "testpass123",
            "-keypass",
            "testpass123",
            str(apk_path),
            "testrelease",
        ],
        check=True,
        capture_output=True,
    )


class AndroidReleaseCheckTests(unittest.TestCase):
    def test_clean_release_apk_passes_strict(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            tmp_dir = Path(td)
            root = tmp_dir / "repo"
            root.mkdir()
            _create_clean_repo(root)
            apk = tmp_dir / "clean.apk"
            with zipfile.ZipFile(apk, "w") as z:
                z.writestr("AndroidManifest.xml", _build_minimal_axml(debuggable=False))
                z.writestr("lib/arm64-v8a/libgodot_android.so", b"\x7fELF" + b"\x00" * 16)
                z.writestr(
                    "assets/assets/characters/orig_pompadour/sheet.png.import",
                    '[remap]\npath="res://.godot/imported/orig_pompadour.ctex"\n',
                )
                z.writestr("assets/.godot/imported/orig_pompadour.ctex", b"CTEX")
                z.writestr("assets/assets/characters/thunder_courier/frames.json", "{}")
            _sign_apk_with_release_test_cert(apk, tmp_dir)
            _append_apk_sig_block(apk, [arc.APK_SIG_SCHEME_V2_ID, arc.APK_SIG_SCHEME_V3_ID])

            report = arc.run_audit(root, apk)
            self.assertTrue(report["summary"]["release_ready"], report["findings"])
            self.assertEqual(arc.main(["--repo", str(root), "--apk", str(apk), "--strict-release"]), 0)
            mf = report["sections"]["artifact"]["manifest"]
            self.assertEqual(mf["package"], "com.hotblood.zombie")
            self.assertEqual(mf["minSdkVersion"], 21)
            self.assertEqual(mf["targetSdkVersion"], 34)
            self.assertFalse(mf["debuggable"])
            self.assertTrue(report["sections"]["artifact"]["signing_block"]["has_v2"])
            self.assertTrue(report["sections"]["artifact"]["signing_block"]["has_v3"])
            self.assertTrue(report["sections"]["artifact"]["jar_cert"]["checked"])
            self.assertFalse(report["sections"]["artifact"]["jar_cert"]["is_debug_cert"])

    def test_dirty_debug_apk_fails_strict(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td) / "repo"
            root.mkdir()
            _create_clean_repo(root)
            apk = Path(td) / "dirty.apk"
            with zipfile.ZipFile(apk, "w") as z:
                z.writestr("AndroidManifest.xml", _build_minimal_axml(debuggable=True))
                z.writestr("lib/arm64-v8a/libgodot_android.so", b"\x7fELF")
                z.writestr(
                    "assets/assets/characters/kunio/aim_00.png.import",
                    '[remap]\npath="res://.godot/imported/aim_00.ctex"\n',
                )
                z.writestr("assets/.godot/imported/aim_00.ctex", b"X" * 100)
                z.writestr(
                    "assets/docs/images/screenshot-concept.jpg.import",
                    '[remap]\npath="res://.godot/imported/concept.ctex"\n',
                )
                z.writestr("assets/.godot/imported/concept.ctex", b"Y" * 500)
                z.writestr("assets/tests/smoke.gdc", b"GDC")
                z.writestr("assets/assets/enemies/bad.png.import", "")

            report = arc.run_audit(root, apk)
            codes = {f["code"] for f in report["findings"]}
            self.assertFalse(report["summary"]["release_ready"])
            self.assertIn("APK_GROUP_A_PRESENT", codes)
            self.assertIn("APK_BCDE_LEAKED", codes)
            self.assertIn("APK_DEBUGGABLE_TRUE", codes)
            self.assertIn("APK_MISSING_V2_SIGNATURE", codes)
            self.assertIn("APK_CERT_UNVERIFIED", codes)
            self.assertIn("APK_NON_RUNTIME_BLOAT", codes)
            res = report["sections"]["artifact"]["resources"]
            self.assertEqual(res["group_a_import_entries"], 1)
            self.assertEqual(res["group_a_aim_entries"], 1)
            self.assertEqual(res["group_a_linked_ctex"], 1)
            self.assertEqual(res["bloat_total_bytes"], 503 + len('[remap]\npath="res://.godot/imported/concept.ctex"\n'))
            self.assertEqual(arc.main(["--repo", str(root), "--apk", str(apk), "--strict-release"]), 1)

    def test_godot_pck_v2_parser(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            pck_path = Path(td) / "game.pck"
            pck_path.write_bytes(
                _build_synthetic_pck(
                    [
                        ("res://assets/characters/kunio/000.png.import", b"abc"),
                        ("res://assets/characters/thunder_courier/frames.json", b"{}"),
                        ("res://tests/smoke.gdc", b"1234"),
                    ]
                )
            )
            meta, findings = arc.audit_apk_or_pck(pck_path)
            self.assertEqual(meta["kind"], "pck")
            self.assertEqual(meta["pck"]["engine_version"], "4.3.0")
            self.assertEqual(meta["pck"]["file_count"], 3)
            codes = {f.code for f in findings}
            self.assertIn("APK_GROUP_A_PRESENT", codes)
            self.assertIn("APK_NON_RUNTIME_BLOAT", codes)

    def test_ci_workflow_push_release_bug_detection(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            (root / ".github" / "workflows").mkdir(parents=True)
            wf = root / ".github" / "workflows" / "godot-ci.yml"

            # (a) Unguarded push trigger + auto-* tag generation
            wf.write_text(
                "on:\n  push:\n    branches: [main, master]\njobs:\n  release:\n"
                "    if: github.event_name == 'push'\n    runs-on: ubuntu-latest\n"
                "    steps:\n      - run: echo tag=auto-$(date +%Y%m%d)\n",
                encoding="utf-8",
            )
            _meta, findings = arc.audit_ci_workflow(root)
            codes = {f.code for f in findings}
            self.assertIn("CI_PUSH_AUTO_RELEASE_BUG", codes)
            self.assertIn("CI_AUTO_TAG_RELEASE_PRESENT", codes)

            # (b) Tag-guarded release but export-android still allows debug fallback on tags
            wf.write_text(
                "on:\n  push:\n    branches: [main, master]\n    tags: ['v*']\njobs:\n"
                "  export-android:\n    steps:\n      - run: godot --export-debug\n"
                "  release:\n    if: github.event_name == 'push' && startsWith(github.ref, 'refs/tags/v')\n"
                "    runs-on: ubuntu-latest\n",
                encoding="utf-8",
            )
            _meta2, findings2 = arc.audit_ci_workflow(root)
            codes2 = {f.code for f in findings2}
            self.assertIn("CI_RELEASE_TAG_GUARDED", codes2)
            self.assertIn("CI_RELEASE_ALLOWS_DEBUG_FALLBACK", codes2)

            # (c) Fully guarded workflow
            wf.write_text(
                "on:\n  push:\n    branches: [main, master]\n    tags: ['v*']\njobs:\n"
                "  export-android:\n    steps:\n      - run: |\n          IS_RELEASE_TAG=1\n"
                "          elif [ \"$IS_RELEASE_TAG\" -eq 1 ]; then\n            exit 1\n"
                "          godot --export-debug\n"
                "  release:\n    if: github.event_name == 'push' && startsWith(github.ref, 'refs/tags/v')\n"
                "    runs-on: ubuntu-latest\n    steps:\n"
                "      - run: python3 tools/android_release_check.py --apk out.apk --strict-release\n",
                encoding="utf-8",
            )
            _meta3, findings3 = arc.audit_ci_workflow(root)
            codes3 = {f.code for f in findings3}
            self.assertIn("CI_RELEASE_TAG_GUARDED", codes3)
            self.assertIn("CI_RELEASE_DEBUG_FORBIDDEN", codes3)
            self.assertIn("CI_APK_RELEASE_GATE_WIRED", codes3)

    def test_save_compatibility_simulation(self) -> None:
        legacy_v34 = {
            "version": 1,
            "char_xp": {"pompadour": 420, "bosozoku": 180},
            "weapon_lv": {"pistol": 2},
            "settings": {"music": 0.4},
        }
        merged = arc.simulate_game_profile_merge(legacy_v34)
        self.assertEqual(merged["char_xp"]["pompadour"], 420)
        self.assertEqual(merged["char_xp"]["bosozoku"], 180)
        self.assertEqual(merged["weapon_lv"]["pistol"], 2)
        self.assertEqual(merged["settings"]["music"], 0.4)
        self.assertTrue(merged["settings"]["hd2d_lighting"])

        malformed = {"settings": None}
        merged_bad = arc.simulate_game_profile_merge(malformed)
        self.assertIsNone(merged_bad["settings"])

    def test_safe_area_helper_and_save_hardening_detection(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            (root / "scripts").mkdir(parents=True)
            (root / "scenes").mkdir(parents=True)

            # (a) Without SafeAreaHelper and with JoyArea offset_left < 64 -> WARN
            for name in ("touch_controls.gd", "menu_pad.gd", "dialog_box.gd"):
                (root / "scripts" / name).write_text("extends CanvasLayer\n", encoding="utf-8")
            (root / "scenes" / "touch_controls.tscn").write_text(
                '[node name="JoyArea" type="Control"]\noffset_left = 20.0\n',
                encoding="utf-8",
            )
            sa_meta, sa_findings = arc.audit_safe_area(root)
            sa_codes = {f.code for f in sa_findings}
            self.assertFalse(sa_meta["safe_area_helper_present"])
            self.assertIn("SAFE_AREA_MISSING_UI_SCRIPTS", sa_codes)
            self.assertIn("TOUCH_EDGE_CUTOUT_RISK", sa_codes)

            # (b) With SafeAreaHelper calling get_display_safe_area -> PASS, no cutout WARN
            (root / "scripts" / "safe_area_helper.gd").write_text(
                "extends RefCounted\nfunc f(): return DisplayServer.get_display_safe_area()\n",
                encoding="utf-8",
            )
            for name in ("touch_controls.gd", "menu_pad.gd", "dialog_box.gd"):
                (root / "scripts" / name).write_text(
                    "extends CanvasLayer\nvar m = SafeAreaHelper.margins(null)\n",
                    encoding="utf-8",
                )
            sa_meta2, sa_findings2 = arc.audit_safe_area(root)
            sa_codes2 = {f.code for f in sa_findings2}
            self.assertTrue(sa_meta2["safe_area_helper_present"])
            self.assertIn("SAFE_AREA_UI_OK", sa_codes2)
            self.assertNotIn("SAFE_AREA_MISSING_UI_SCRIPTS", sa_codes2)
            self.assertNotIn("TOUCH_EDGE_CUTOUT_RISK", sa_codes2)

            # (c) With hardened SaveStore and no raw FileAccess.WRITE / dict overwrite -> PASS
            (root / "scripts" / "save_store.gd").write_text(
                'static func write_json_atomic(p, d):\n\tvar t = p + ".tmp"\n\tvar b = p + ".bak"\n',
                encoding="utf-8",
            )
            for name in ("game_profile.gd", "economy.gd", "achievements.gd"):
                (root / "scripts" / name).write_text(
                    'const SAVE_PATH := "user://test.json"\nfunc save():\n\tSaveStore.write_json_atomic(SAVE_PATH, {})\n',
                    encoding="utf-8",
                )
            sv_meta, sv_findings = arc.audit_save_compatibility(root)
            sv_codes = {f.code for f in sv_findings}
            self.assertTrue(sv_meta["save_store_present"])
            self.assertIn("SAVE_HARDENING_OK", sv_codes)
            self.assertNotIn("SAVE_NON_ATOMIC_WRITE", sv_codes)
            self.assertNotIn("SAVE_NON_DICT_OVERWRITE_RISK", sv_codes)

    def test_live_repository_audit(self) -> None:
        repo_root = TOOLS_DIR.parent
        report = arc.run_audit(repo_root, None)
        codes = {f["code"] for f in report["findings"]}
        self.assertIn("LANDSCAPE_BASE_OK", codes)
        self.assertIn("EXPORT_BCDE_EXCLUDED", codes)
        self.assertIn("SAVE_IDS_PRESERVED", codes)
        self.assertIn("SAVE_HARDENING_OK", codes)
        self.assertIn("SAFE_AREA_UI_OK", codes)
        self.assertIn("LEGACY_SOURCE_REFS_PRESENT", codes)
        self.assertIn("EXPORT_GROUP_A_NOT_EXCLUDED", codes)
        self.assertIn("CI_RELEASE_TAG_GUARDED", codes)
        self.assertIn("CI_RELEASE_DEBUG_FORBIDDEN", codes)
        self.assertIn("CI_APK_RELEASE_GATE_WIRED", codes)
        self.assertNotIn("SAFE_AREA_MISSING_UI_SCRIPTS", codes)
        self.assertNotIn("HUD_LAZY_ITEM_LABEL_NO_SAFE_AREA", codes)
        self.assertNotIn("TOUCH_EDGE_CUTOUT_RISK", codes)
        self.assertNotIn("SAVE_NON_ATOMIC_WRITE", codes)
        self.assertNotIn("SAVE_NON_DICT_OVERWRITE_RISK", codes)
        self.assertNotIn("EXPAND_HARDCODED_OVERLAY", codes)
        self.assertEqual(report["sections"]["export"]["version_code"], 40)


if __name__ == "__main__":
    unittest.main()
