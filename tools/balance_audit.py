#!/usr/bin/env python3
"""Analyze difficulty curve across all 8 levels (5 main + 3 Chapter 2 DLC)."""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

BASE_HP = {"walkers": 4, "runners": 3, "fat": 8}
MUTANT_HP = {
    "spitter": 5, "leaper": 4, "armored": 12, "bomber": 4,
    "giant": 24, "screamer": 6, "vampire": 7,
}
BOSS_HP = {
    "zombie_butcher": 48, "bosozoku_leader": 55, "factory_boss": 70,
    "final_boss": 120,
}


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
