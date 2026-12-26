#!/usr/bin/env python3
"""Analyze difficulty curve across all 8 levels (5 main + 3 Chapter 2 DLC)."""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

BASE_HP = {"walkers": 3, "runners": 2, "fat": 14}
MUTANT_HP = {
    "spitter": 4, "leaper": 3, "armored": 10, "bomber": 6,
    "giant": 40, "screamer": 3, "vampire": 5,
}
BOSS_HP = {
    "zombie_butcher": 90, "bosozoku_leader": 60,
    "street_boss": 400, "final_boss": 800,
}


def _extract_dict_block(text: str, const_name: str) -> str:
    m = re.search(rf"const\s+{const_name}\s*:=\s*\{{", text)
    if not m:
        return ""
    depth = 0
    for i in range(m.end() - 1, len(text)):
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                return text[m.end() - 1 : i + 1]
    return ""


def _parse_entry_hps(block: str) -> dict[str, int]:
    out: dict[str, int] = {}
    for m in re.finditer(r'"([a-z0-9_]+)":\s*\{', block):
        key = m.group(1)
        depth = 0
        end = -1
        for i in range(m.end() - 1, len(block)):
            if block[i] == "{":
                depth += 1
            elif block[i] == "}":
                depth -= 1
                if depth == 0:
                    end = i
                    break
        if end < 0:
            continue
        sub = block[m.end() - 1 : end + 1]
        hm = re.search(r'"hp":\s*(\d+)', sub)
        if hm:
            out[key] = int(hm.group(1))
    return out


def load_enemy_hp() -> tuple[dict[str, int], dict[str, int], dict[str, int]]:
    path = os.path.join(ROOT, "scripts/enemy_defs.gd")
    if not os.path.exists(path):
        return BASE_HP, MUTANT_HP, BOSS_HP
    text = open(path, encoding="utf-8").read()
    normals = _parse_entry_hps(_extract_dict_block(text, "NORMAL_ZOMBIES"))
    base_hp = {
        "walkers": normals.get("walker", BASE_HP["walkers"]),
        "runners": normals.get("runner", BASE_HP["runners"]),
        "fat": normals.get("fat", BASE_HP["fat"]),
    }
    mutants = _parse_entry_hps(_extract_dict_block(text, "MUTANTS")) or dict(MUTANT_HP)
    elites = _parse_entry_hps(_extract_dict_block(text, "ELITES"))
    bosses = _parse_entry_hps(_extract_dict_block(text, "BOSSES"))
    boss_hp = dict(BOSS_HP)
    boss_hp.update(elites)
    boss_hp.update(bosses)
    return base_hp, mutants, boss_hp


BASE_HP, MUTANT_HP, BOSS_HP = load_enemy_hp()


def parse_levels(rel_path: str, label_prefix: str):
    text = open(os.path.join(ROOT, rel_path), encoding="utf-8").read()
    results = []
    level_matches = list(re.finditer(r'(\d+):\s*\{[^{]*?"name":\s*"([^"]+)"', text))
    for i, m in enumerate(level_matches):
        lvl_idx = int(m.group(1))
        name = m.group(2)
        start = m.start()
        end = level_matches[i + 1].start() if i + 1 < len(level_matches) else len(text)
        block = text[start:end]
        wc_m = re.search(r'"wave_config":\s*\[(.*?)\],\s*\n\s*"bg_color"', block, re.S)
        if not wc_m:
            continue
        wc_block = wc_m.group(1)
        waves = [l.strip() for l in wc_block.splitlines() if l.strip().startswith("{")]
        total_enemies = 0
        total_mutants = 0
        total_ehp = 0
        peak_ehp = 0
        intervals = []
        bosses = []
        for w in waves:
            w_ehp = 0
            for k, hp in BASE_HP.items():
                km = re.search(rf'"{k}":\s*(\d+)', w)
                if km:
                    c = int(km.group(1))
                    total_enemies += c
                    w_ehp += c * hp
            mm = re.search(r'"mutants":\s*\{([^}]+)\}', w)
            if mm:
                for mk, mc in re.findall(r'"(\w+)":\s*(\d+)', mm.group(1)):
                    c = int(mc)
                    total_enemies += c
                    total_mutants += c
                    w_ehp += c * MUTANT_HP.get(mk, 6)
            for bk in ("elite_id", "boss_id"):
                bm = re.search(rf'"{bk}":\s*"([^"]+)"', w)
                if bm:
                    bid = bm.group(1)
                    bosses.append(bid)
                    total_enemies += 1
                    w_ehp += BOSS_HP.get(bid, 50)
            im = re.search(r'"interval":\s*([0-9.]+)', w)
            if im:
                intervals.append(float(im.group(1)))
            total_ehp += w_ehp
            peak_ehp = max(peak_ehp, w_ehp)
        avg_iv = sum(intervals) / len(intervals) if intervals else 1.0
        diff_idx = round((total_ehp / 10.0) * (1.2 / max(avg_iv, 0.5)), 1)
        results.append({
            "tag": f"{label_prefix}{lvl_idx}",
            "name": name,
            "waves": len(waves),
            "enemies": total_enemies,
            "mutants": total_mutants,
            "ehp": total_ehp,
            "peak_ehp": peak_ehp,
            "avg_iv": round(avg_iv, 2),
            "bosses": ",".join(bosses) if bosses else "-",
            "diff": diff_idx,
        })
    return results


def main():
    rows = parse_levels("scripts/level_config.gd", "主线-") + parse_levels("dlc/chapter2/pack.gd", "续章-")
    print(f"{'关卡':<8} {'名称':<10} {'波数':>4} {'总敌数':>6} {'变异':>4} {'总EHP':>6} {'峰值EHP':>7} {'均间隔':>6} {'难度指数':>8}  Boss/精英")
    print("-" * 88)
    for r in rows:
        print(f"{r['tag']:<8} {r['name']:<10} {r['waves']:>4} {r['enemies']:>6} {r['mutants']:>4} {r['ehp']:>6} {r['peak_ehp']:>7} {r['avg_iv']:>6.2f} {r['diff']:>8.1f}  {r['bosses']}")


if __name__ == "__main__":
    main()
