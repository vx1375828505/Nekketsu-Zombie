#!/usr/bin/env python3
"""Generate crisp pixel-art SVG assets for Stage 5:
1. NPC portraits (assets/portraits/*.svg)
2. Layered 480x270 backgrounds for Chapter 2 DLC (subway, hospital, harbor)
Pure UTF-8 SVG files with shape-rendering='crispEdges' for Godot 4.3 native import.
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def write_svg(rel_path: str, w: int, h: int, body: str) -> None:
    full = os.path.join(ROOT, rel_path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    svg = (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
        f'viewBox="0 0 {w} {h}" shape-rendering="crispEdges">\n'
        f'{body}\n'
        f'</svg>\n'
    )
    with open(full, "w", encoding="utf-8") as f:
        f.write(svg)


def rect(x, y, w, h, fill, op=None):
    o = f' fill-opacity="{op}"' if op is not None else ""
    return f'  <rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}"{o}/>'


def make_portrait(filename: str, bg: str, hair: str, skin: str, outfit: str,
                  accent: str, eye: str = "#1a1a22", glasses: bool = False,
                  headband: str = "", hat: str = "", scar: bool = False,
                  mask: bool = False, mystery: bool = False) -> None:
    parts = [
        rect(0, 0, 32, 32, bg),
        # comic halftone corner stripes
        rect(0, 0, 32, 3, "#000000", "0.22"),
        rect(0, 29, 32, 3, "#000000", "0.28"),
    ]
    if mystery:
        # Silhouette + glowing eyes + ?
        parts += [
            rect(8, 5, 16, 15, "#151520"),
            rect(5, 20, 22, 12, "#151520"),
            rect(11, 11, 3, 2, "#ff3b5c"),
            rect(18, 11, 3, 2, "#ff3b5c"),
            rect(13, 22, 6, 8, accent),
        ]
        write_svg(f"assets/portraits/{filename}.svg", 32, 32, "\n".join(parts))
        return

    # Shoulders / outfit with black pixel outline
    parts += [
        rect(4, 21, 24, 11, "#111118"),
        rect(5, 22, 22, 10, outfit),
        rect(12, 22, 8, 10, accent),
        # Neck
        rect(13, 19, 6, 4, "#111118"),
        rect(14, 19, 4, 3, skin),
        # Head outline & skin
        rect(8, 6, 16, 14, "#111118"),
        rect(9, 7, 14, 12, skin),
        # Hair top & sides
        rect(7, 4, 18, 6, "#111118"),
        rect(8, 5, 16, 5, hair),
        rect(8, 8, 2, 7, hair),
        rect(22, 8, 2, 7, hair),
        # Eyes & brows
        rect(11, 10, 3, 1, "#111118"),
        rect(18, 10, 3, 1, "#111118"),
        rect(11, 12, 2, 2, eye),
        rect(19, 12, 2, 2, eye),
        rect(12, 12, 1, 1, "#ffffff"),
        rect(20, 12, 1, 1, "#ffffff"),
        # Mouth
        rect(14, 16, 4, 1, "#5c2c2c"),
    ]
    if glasses:
        parts += [
            rect(10, 11, 5, 4, "#a8e6ff", "0.55"),
            rect(17, 11, 5, 4, "#a8e6ff", "0.55"),
            rect(15, 12, 2, 1, "#111118"),
        ]
    if headband:
        parts += [
            rect(8, 8, 16, 2, headband),
            rect(23, 8, 3, 4, headband),
        ]
    if hat:
        parts += [
            rect(6, 2, 20, 5, "#111118"),
            rect(7, 3, 18, 4, hat),
            rect(14, 4, 4, 2, "#e53935"),
        ]
    if scar:
        parts += [
            rect(19, 9, 1, 5, "#c62828"),
            rect(20, 11, 1, 2, "#c62828"),
        ]
    if mask:
        parts += [
            rect(10, 14, 12, 5, "#e0f7fa"),
            rect(10, 14, 12, 1, "#00838f"),
        ]
    write_svg(f"assets/portraits/{filename}.svg", 32, 32, "\n".join(parts))


def generate_portraits() -> None:
    make_portrait("xiaoxue", bg="#4a2545", hair="#3b2314", skin="#ffd7ba",
                  outfit="#263859", accent="#ff6b9d", headband="#ff4d79")
    make_portrait("civilian", bg="#32404a", hair="#4e4e56", skin="#e8c3a5",
                  outfit="#5c6b73", accent="#9db4c0")
    make_portrait("bosozoku_sub", bg="#45194d", hair="#1f1f2b", skin="#f4c7a1",
                  outfit="#6a1b9a", accent="#ffca28", headband="#ffeb3b", scar=True)
    make_portrait("shiradake", bg="#1e2738", hair="#cfd8dc", skin="#f1d4c2",
                  outfit="#eceff1", accent="#26c6da", glasses=True)
    make_portrait("butcher", bg="#4d2e1e", hair="#3e2723", skin="#d7a98c",
                  outfit="#fafafa", accent="#b71c1c", headband="#ffffff")
    make_portrait("cyborg", bg="#1b3b2b", hair="#263238", skin="#81c784",
                  outfit="#37474f", accent="#76ff03", eye="#ff1744", mask=True)
    make_portrait("mystery", bg="#1a1826", hair="#111", skin="#111",
                  outfit="#111", accent="#7c4dff", mystery=True)
    make_portrait("nurse", bg="#163b42", hair="#5d4037", skin="#ffd9c0",
                  outfit="#e0f2f1", accent="#ef5350", hat="#ffffff", mask=True)
    make_portrait("dock_boss", bg="#1a2c42", hair="#263238", skin="#e0ac84",
                  outfit="#ff6f00", accent="#37474f", scar=True, headband="#ffab00")


def generate_subway_bg() -> None:
    # 00_back: tiled tunnel wall + ceiling
    L0 = [
        rect(0, 0, 480, 270, "#141824"),
        rect(0, 0, 480, 44, "#0c0f18"),
        rect(0, 44, 480, 140, "#232a3a"),
    ]
    # Subway ceramic tiles & stripe
    for x in range(0, 480, 24):
        L0.append(rect(x, 44, 1, 140, "#1b202e"))
    for y in range(44, 184, 18):
        L0.append(rect(0, y, 480, 1, "#1b202e"))
    L0.append(rect(0, 112, 480, 12, "#d84315"))
    L0.append(rect(0, 124, 480, 4, "#ffca28"))
    # Fluorescent lights
    for x in range(30, 480, 120):
        L0.append(rect(x, 36, 54, 6, "#b2ebf2"))
        L0.append(rect(x - 10, 42, 74, 24, "#80deea", "0.14"))
    write_svg("assets/backgrounds/subway/00_tunnel.svg", 480, 270, "\n".join(L0))

    # 01_mid: parked train car + signs
    L1 = [
        rect(18, 72, 200, 112, "#2e3748"),
        rect(18, 72, 200, 10, "#455a64"),
        rect(18, 128, 200, 8, "#00acc1"),
    ]
    for wx in [32, 78, 124, 170]:
        L1.append(rect(wx, 88, 32, 28, "#0d1b2a"))
        L1.append(rect(wx + 2, 90, 28, 24, "#37474f"))
        L1.append(rect(wx + 4, 92, 8, 6, "#80deea", "0.45"))
    # Station board
    L1 += [
        rect(270, 56, 150, 36, "#111827"),
        rect(274, 60, 142, 28, "#1e3a5f"),
        rect(282, 68, 96, 5, "#ffeb3b"),
        rect(282, 77, 64, 4, "#e0f7fa"),
    ]
    write_svg("assets/backgrounds/subway/01_train.svg", 480, 270, "\n".join(L1))

    # 02_pillars: iron columns + ticket machine
    L2 = []
    for px in [0, 160, 320]:
        L2 += [
            rect(px + 20, 0, 22, 212, "#1c2331"),
            rect(px + 24, 0, 14, 212, "#37474f"),
            rect(px + 26, 0, 4, 212, "#546e7a"),
            rect(px + 18, 196, 26, 16, "#263238"),
        ]
    write_svg("assets/backgrounds/subway/02_pillars.svg", 480, 270, "\n".join(L2))

    # 03_platform: platform floor + yellow tactile safety line
    L3 = [
        rect(0, 184, 480, 86, "#2b303a"),
        rect(0, 184, 480, 6, "#454d5c"),
        rect(0, 192, 480, 6, "#f9a825"),
        rect(0, 214, 480, 56, "#1f242d"),
    ]
    for x in range(0, 480, 16):
        L3.append(rect(x, 192, 6, 6, "#fbc02d"))
    write_svg("assets/backgrounds/subway/03_platform.svg", 480, 270, "\n".join(L3))


def generate_hospital_bg() -> None:
    # 00_wall: eerie sterile corridor
    L0 = [
        rect(0, 0, 480, 270, "#102027"),
        rect(0, 0, 480, 38, "#0a161b"),
        rect(0, 38, 480, 152, "#cfd8dc"),
        rect(0, 130, 480, 60, "#78909c"),
        rect(0, 126, 480, 6, "#26a69a"),
    ]
    # Red cross signs & ceiling lamps
    for x in [60, 220, 380]:
        L0 += [
            rect(x, 28, 44, 6, "#e0f7fa"),
            rect(x - 10, 34, 64, 34, "#80cbc4", "0.18"),
        ]
    write_svg("assets/backgrounds/hospital/00_wall.svg", 480, 270, "\n".join(L0))

    # 01_wards: doors, cracked glass windows, red cross
    L1 = []
    for dx in [24, 184, 344]:
        L1 += [
            rect(dx, 64, 64, 126, "#455a64"),
            rect(dx + 4, 68, 56, 122, "#90a4ae"),
            rect(dx + 12, 78, 40, 38, "#102a36"),
            rect(dx + 16, 82, 12, 14, "#80deea", "0.35"),
            rect(dx + 50, 132, 6, 12, "#263238"),
        ]
    # Red cross emblem
    for cx in [122, 282]:
        L1 += [
            rect(cx, 72, 26, 26, "#eceff1"),
            rect(cx + 10, 76, 6, 18, "#d32f2f"),
            rect(cx + 4, 82, 18, 6, "#d32f2f"),
        ]
    write_svg("assets/backgrounds/hospital/01_wards.svg", 480, 270, "\n".join(L1))

    # 02_props: gurney silhouette & IV stands
    L2 = [
        rect(108, 148, 58, 12, "#eceff1"),
        rect(112, 160, 4, 30, "#455a64"),
        rect(158, 160, 4, 30, "#455a64"),
        rect(108, 184, 58, 4, "#607d8b"),
        rect(296, 108, 3, 82, "#b0bec5"),
        rect(288, 108, 18, 3, "#b0bec5"),
        rect(290, 111, 8, 14, "#4dd0e1", "0.75"),
    ]
    write_svg("assets/backgrounds/hospital/02_props.svg", 480, 270, "\n".join(L2))

    # 03_floor: checkered tile floor
    L3 = [
        rect(0, 190, 480, 80, "#b0bec5"),
        rect(0, 190, 480, 4, "#37474f"),
    ]
    for x in range(0, 480, 24):
        L3.append(rect(x, 194, 12, 24, "#90a4ae"))
        L3.append(rect(x + 12, 218, 12, 26, "#90a4ae"))
    L3.append(rect(0, 232, 480, 38, "#37474f"))
    write_svg("assets/backgrounds/hospital/03_floor.svg", 480, 270, "\n".join(L3))


def generate_harbor_bg() -> None:
    # 00_sky: stormy dusk sea horizon
    L0 = [
        rect(0, 0, 480, 118, "#1a233a"),
        rect(0, 62, 480, 56, "#2c385c"),
        rect(0, 96, 480, 26, "#5c3d5e"),
        rect(0, 118, 480, 66, "#162a45"),
        # Moonlight reflection on sea
        rect(340, 26, 26, 26, "#fff59d"),
        rect(334, 126, 38, 4, "#fff59d", "0.45"),
        rect(326, 138, 54, 4, "#fff59d", "0.3"),
        rect(338, 152, 30, 3, "#fff59d", "0.25"),
    ]
    write_svg("assets/backgrounds/harbor/00_sky.svg", 480, 270, "\n".join(L0))

    # 01_cranes: port gantry cranes
    L1 = []
    for cx in [40, 250]:
        L1 += [
            rect(cx, 28, 10, 156, "#263238"),
            rect(cx + 58, 42, 10, 142, "#263238"),
            rect(cx - 24, 34, 130, 10, "#37474f"),
            rect(cx - 18, 36, 118, 4, "#ff8f00"),
            rect(cx + 84, 44, 3, 56, "#90a4ae"),
        ]
    write_svg("assets/backgrounds/harbor/01_cranes.svg", 480, 270, "\n".join(L1))

    # 02_containers: stacked cargo containers
    L2 = [
        rect(16, 126, 110, 62, "#b71c1c"),
        rect(16, 126, 110, 6, "#e53935"),
        rect(134, 126, 110, 62, "#1565c0"),
        rect(134, 126, 110, 6, "#1e88e5"),
        rect(72, 70, 110, 56, "#2e7d32"),
        rect(72, 70, 110, 6, "#43a047"),
        rect(310, 120, 128, 68, "#ef6c00"),
        rect(310, 120, 128, 6, "#fb8c00"),
    ]
    for base_x, base_y, w, h in [(16, 126, 110, 62), (134, 126, 110, 62), (72, 70, 110, 56), (310, 120, 128, 68)]:
        for rx in range(base_x + 8, base_x + w - 6, 12):
            L2.append(rect(rx, base_y + 8, 3, h - 12, "#000000", "0.22"))
    write_svg("assets/backgrounds/harbor/02_containers.svg", 480, 270, "\n".join(L2))

    # 03_pier: concrete dock + yellow/black hazard curb + bollards
    L3 = [
        rect(0, 188, 480, 82, "#37474f"),
        rect(0, 188, 480, 7, "#ffca28"),
        rect(0, 214, 480, 56, "#263238"),
    ]
    for x in range(0, 480, 20):
        L3.append(rect(x, 188, 10, 7, "#111118"))
    for bx in [60, 210, 390]:
        L3.append(rect(bx, 178, 12, 12, "#212121"))
        L3.append(rect(bx - 2, 176, 16, 4, "#424242"))
    write_svg("assets/backgrounds/harbor/03_pier.svg", 480, 270, "\n".join(L3))


if __name__ == "__main__":
    generate_portraits()
    generate_subway_bg()
    generate_hospital_bg()
    generate_harbor_bg()
    print("Stage 5 SVG assets generated successfully.")
