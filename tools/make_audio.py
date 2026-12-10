# 《热血僵尸》音效 + 背景音乐：全部用代码自己合成（原创，无版权问题）
# 用法：python3 tools/make_audio.py            → 生成 assets/audio/sfx/*.wav 和 assets/audio/bgm/*.ogg
# 需要 numpy 和 ffmpeg（转 ogg）。改了参数重新跑一遍即可，随机种子固定，结果可复现。
import numpy as np, wave, os, subprocess, sys

SR = 32000
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
SFX_DIR = os.path.join(ROOT, "sfx")
BGM_DIR = os.path.join(ROOT, "bgm")
rng = np.random.default_rng(1977)


def t_of(dur):
    return np.arange(int(SR * dur)) / SR


def write_wav(path, x, peak=0.9):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1.0
    x = x / m * peak
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def noise(n):
    return rng.uniform(-1, 1, n)


def lowpass(x, a):
    # 一阶低通，a 越小越闷
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a * (x[i] - acc)
        y[i] = acc
    return y


def lp_fast(x, a):
    # 向量化近似：多次滑动平均
    k = max(1, int(1.0 / max(a, 1e-3)))
    ker = np.ones(k) / k
    return np.convolve(x, ker, mode="same")


def highpass(x, a):
    return x - lp_fast(x, a)


def expdec(n, tau):
    return np.exp(-np.arange(n) / SR / tau)


def sweep(f0, f1, dur, shape="sine"):
    t = t_of(dur)
    f = f0 * (f1 / f0) ** (t / dur)
    ph = np.cumsum(f) / SR
    if shape == "square":
        return np.sign(np.sin(2 * np.pi * ph))
    if shape == "saw":
        return 2 * (ph % 1.0) - 1
    return np.sin(2 * np.pi * ph)


def drive(x, k):
    return np.tanh(x * k) / np.tanh(k)


# ======================= 音效 =======================
def sfx_gun(dur=0.22, body=180, crack=0.6, tail=0.09, lp=0.25):
    n = int(SR * dur)
    nz = noise(n) * expdec(n, tail)
    nz = lp_fast(nz, lp)
    thump = sweep(body, body * 0.35, dur) * expdec(n, 0.05)
    click = noise(n) * expdec(n, 0.006) * crack
    return drive(nz * 1.2 + thump * 0.8 + click, 2.5)


def sfx_boom(dur=1.3, big=1.0):
    n = int(SR * dur)
    nz = lp_fast(noise(n), 0.04) * expdec(n, 0.35 * big)
    rumble = sweep(90, 28, dur) * expdec(n, 0.5 * big)
    crack = noise(n) * expdec(n, 0.02)
    return drive(nz * 2.0 + rumble * 1.2 + crack * 0.5, 2.0)


def sfx_punch():
    n = int(SR * 0.16)
    thump = sweep(140, 55, 0.16) * expdec(n, 0.04)
    slap = lp_fast(noise(n), 0.3) * expdec(n, 0.012)
    return drive(thump * 1.2 + slap * 0.9, 3.0)


def sfx_kick_hit():
    n = int(SR * 0.2)
    thump = sweep(110, 40, 0.2) * expdec(n, 0.06)
    slap = lp_fast(noise(n), 0.2) * expdec(n, 0.02)
    return drive(thump * 1.4 + slap, 3.0)


def sfx_flesh():
    n = int(SR * 0.18)
    sq = lp_fast(noise(n), 0.08) * expdec(n, 0.05)
    tone = sweep(300, 120, 0.18) * expdec(n, 0.03) * 0.4
    return sq + tone


def sfx_groan(base=95.0, dur=0.9, seed=0):
    r = np.random.default_rng(seed)
    t = t_of(dur)
    f = base * (1 + 0.12 * np.sin(2 * np.pi * r.uniform(1.5, 3.0) * t) - 0.15 * t / dur)
    ph = np.cumsum(f) / SR
    src = 2 * (ph % 1.0) - 1 + 0.4 * noise(len(t))
    # 两个共振峰（像「啊——呃」）
    out = np.zeros_like(src)
    for fc, bw in [(520, 0.08), (1100, 0.05)]:
        out += lp_fast(highpass(src, fc / SR * 2), fc / SR * 3)
    env = np.minimum(1, t / 0.12) * np.minimum(1, (dur - t) / 0.25)
    return drive(out * env * 2, 1.8)


def sfx_zdie(seed=0):
    g = sfx_groan(80, 0.7, seed)
    t = t_of(0.7)
    return g * (1 - t / 0.7) ** 0.5


def sfx_coin():
    t = t_of(0.28)
    a = np.sign(np.sin(2 * np.pi * 988 * t)) * (t < 0.07)
    b = np.sign(np.sin(2 * np.pi * 1319 * t)) * (t >= 0.07)
    return (a + b) * expdec(len(t), 0.12) * 0.5


def sfx_pickup():
    t = t_of(0.25)
    f = 520 + 900 * t / 0.25
    ph = np.cumsum(f) / SR
    return np.sign(np.sin(2 * np.pi * ph)) * expdec(len(t), 0.12) * 0.5


def sfx_powerup():
    out = []
    for i, f in enumerate([523, 659, 784, 1047, 1319]):
        t = t_of(0.07)
        out.append(np.sign(np.sin(2 * np.pi * f * t)) * 0.45 * (0.6 + 0.1 * i))
    t = t_of(0.25)
    out.append(np.sign(np.sin(2 * np.pi * 1568 * t)) * expdec(len(t), 0.1) * 0.6)
    return np.concatenate(out)


def sfx_ui(f0, f1, dur=0.06):
    t = t_of(dur)
    f = f0 + (f1 - f0) * t / dur
    ph = np.cumsum(f) / SR
    return np.sign(np.sin(2 * np.pi * ph)) * expdec(len(t), dur * 0.6) * 0.5


def sfx_thunder():
    n = int(SR * 2.6)
    crack = lp_fast(noise(n), 0.5) * expdec(n, 0.05)
    roll = lp_fast(noise(n), 0.015) * expdec(n, 0.9)
    wob = 1 + 0.5 * np.sin(2 * np.pi * 3 * t_of(2.6))
    return drive(crack * 1.2 + roll * 3 * wob, 1.5)


def sfx_laser():
    s = sweep(2400, 300, 0.35, "square") * expdec(int(SR * 0.35), 0.12)
    s2 = sweep(1800, 200, 0.35, "saw") * expdec(int(SR * 0.35), 0.1)
    return s * 0.5 + s2 * 0.4


def sfx_flame():
    n = int(SR * 0.3)
    nz = lp_fast(noise(n), 0.12)
    return nz * (0.6 + 0.4 * np.sin(2 * np.pi * 18 * t_of(0.3))) * np.minimum(1, (0.3 - t_of(0.3)) / 0.1)


def sfx_chainsaw():
    t = t_of(0.5)
    f = 62 + 6 * np.sin(2 * np.pi * 9 * t)
    ph = np.cumsum(f) / SR
    eng = 2 * (ph % 1.0) - 1
    buzz = highpass(noise(len(t)), 0.3) * 0.35
    return drive((eng + buzz) * (0.7 + 0.3 * np.sin(2 * np.pi * 31 * t)), 3)


def sfx_zap():
    t = t_of(0.25)
    base = np.sign(np.sin(2 * np.pi * (90 + 40 * np.sin(2 * np.pi * 50 * t)) * t))
    return (base * 0.6 + highpass(noise(len(t)), 0.3) * 0.5) * expdec(len(t), 0.08)


def sfx_hurt():
    t = t_of(0.25)
    s = sweep(500, 140, 0.25, "square") * expdec(len(t), 0.1)
    p = np.zeros(len(t))
    pu = sfx_punch()
    p[: len(pu)] = pu[: len(t)]
    return s * 0.6 + p * 0.5


def sfx_stamp():
    return drive(sfx_kick_hit() * 1.5, 2)


def sfx_reload():
    out = np.zeros(int(SR * 0.35))
    for st in (0.0, 0.18):
        n = int(SR * 0.06)
        i = int(st * SR)
        out[i:i + n] += highpass(noise(n), 0.4) * expdec(n, 0.01)
    return out


def sfx_throw():
    t = t_of(0.3)
    return lp_fast(noise(len(t)), 0.05) * np.sin(np.pi * t / 0.3) * 1.2


def sfx_jingle(notes, step=0.11, last=0.5):
    out = []
    for i, f in enumerate(notes):
        dur = last if i == len(notes) - 1 else step
        t = t_of(dur)
        sig = np.sign(np.sin(2 * np.pi * f * t)) * 0.4 + np.sin(2 * np.pi * f / 2 * t) * 0.3
        out.append(sig * expdec(len(t), dur * 0.8))
    return np.concatenate(out)


def make_sfx():
    os.makedirs(SFX_DIR, exist_ok=True)
    S = {
        "pistol": sfx_gun(0.2, 200, 0.7, 0.05, 0.35),
        "machine_gun": sfx_gun(0.14, 170, 0.5, 0.035, 0.3),
        "shotgun": sfx_gun(0.45, 120, 0.8, 0.12, 0.12),
        "rocket": np.concatenate([lp_fast(noise(int(SR * 0.3)), 0.1) * np.linspace(0.2, 1, int(SR * 0.3)), sfx_boom(0.3, 0.2) * 0.3]),
        "flamer": sfx_flame(),
        "laser": sfx_laser(),
        "explosion": sfx_boom(1.3, 1.0),
        "explosion_small": sfx_boom(0.6, 0.45),
        "punch": sfx_punch(),
        "kick": sfx_kick_hit(),
        "hit_flesh": sfx_flesh(),
        "zombie_groan1": sfx_groan(95, 0.9, 1),
        "zombie_groan2": sfx_groan(80, 1.1, 2),
        "zombie_groan3": sfx_groan(120, 0.7, 3),
        "zombie_die1": sfx_zdie(4),
        "zombie_die2": sfx_zdie(5),
        "coin": sfx_coin(),
        "pickup": sfx_pickup(),
        "powerup": sfx_powerup(),
        "ui_move": sfx_ui(700, 900, 0.045),
        "ui_ok": sfx_ui(600, 1400, 0.09),
        "ui_back": sfx_ui(800, 300, 0.09),
        "thunder": sfx_thunder(),
        "chainsaw": sfx_chainsaw(),
        "zap": sfx_zap(),
        "hurt": sfx_hurt(),
        "stamp": sfx_stamp(),
        "reload": sfx_reload(),
        "throw": sfx_throw(),
        "level_clear": sfx_jingle([523, 659, 784, 1047, 784, 1047, 1319], 0.1, 0.7),
        "game_over": sfx_jingle([392, 349, 311, 262], 0.22, 0.9),
        "rank_s": sfx_jingle([784, 988, 1175, 1568], 0.07, 0.5),
    }
    for name, x in S.items():
        write_wav(os.path.join(SFX_DIR, name + ".wav"), x, 0.9 if not name.startswith("ui_") else 0.6)
    print("sfx:", len(S))


# ======================= 背景音乐 =======================
NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def nn(s):
    n = NOTE[s[0]]
    i = 1
    if len(s) > 1 and s[1] == "#":
        n += 1
        i = 2
    elif len(s) > 1 and s[1] == "b":
        n -= 1
        i = 2
    return 12 * (int(s[i:]) + 1) + n


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def adsr(n, a=0.004, d=0.06, s=0.6, r=0.03):
    t = np.arange(n) / SR
    L = n / SR
    e = np.full(n, s)
    e[t < a] = t[t < a] / a
    m = (t >= a) & (t < a + d)
    e[m] = 1 - (1 - s) * (t[m] - a) / d
    rel = t > L - r
    e[rel] *= np.clip((L - t[rel]) / r, 0, 1)
    return e


def drum_kick():
    n = int(SR * 0.18)
    return sweep(150, 42, 0.18) * expdec(n, 0.06)


def drum_snare():
    n = int(SR * 0.16)
    return (lp_fast(noise(n), 0.5) * 0.8 + np.sin(2 * np.pi * 190 * t_of(0.16)) * 0.4) * expdec(n, 0.05)


def drum_hat(open_=False):
    n = int(SR * (0.12 if open_ else 0.035))
    return highpass(noise(n), 0.5) * expdec(n, 0.04 if open_ else 0.01) * 0.6


KICK, SNARE, HAT, OHAT = drum_kick(), drum_snare(), drum_hat(), drum_hat(True)

# 鼓型（8 分音符一格）：K 底鼓 S 军鼓 H 踩镲 O 开镲 . 空
BEATS = {
    "rock": ["KH", "H", "SH", "H", "KH", "KH", "SH", "H"],
    "punk": ["KH", "SH", "KH", "SH", "KH", "SH", "KH", "SH"],
    "half": ["KH", "H", "H", "H", "SH", "H", "H", "KH"],
    "march": ["KH", "H", "KSH", "H", "KH", "KH", "KSH", "O"],
    "drive": ["KH", "H", "SH", "KH", "KH", "H", "SH", "O"],
}


def song(name, bpm, chords, style, seed, lead="square", guitar=True, bars=16, mood=0.0):
    r = np.random.default_rng(seed)
    beat = 60 / bpm
    e8 = beat / 2
    bar = beat * 4
    N = int(SR * bar * bars)
    out = np.zeros(N + SR)

    def add(sig, start, g=1.0):
        i = int(start * SR)
        j = min(len(out), i + len(sig))
        if i < len(out):
            out[i:j] += sig[: j - i] * g

    pat = BEATS[style]
    # 旋律动机：2 小节，按和弦音 + 经过音生成，整首重复变奏
    def make_motif():
        m = []
        pos = 0.0
        while pos < 8:
            ln = r.choice([0.5, 0.5, 1.0, 1.0, 1.5, 2.0]) if pos % 1 == 0 else 0.5
            ln = min(ln, 8 - pos)
            deg = int(r.choice([0, 2, 4, 4, 7, 7, 9, 12, 11, 5]))
            rest = r.random() < 0.12
            m.append((pos, ln, None if rest else deg))
            pos += ln
        return m

    motifs = [make_motif(), make_motif()]
    for b in range(bars):
        ch = chords[b % len(chords)]
        acc = ch[1] if len(ch) > 1 and ch[1] in "#b" else ""
        root = nn(ch[0] + acc + "3")
        if root > nn("E3"):
            root -= 12
        minor = ch.endswith("m")
        t0 = b * bar
        # 鼓
        for k, hit in enumerate(pat):
            st = t0 + k * e8
            if "K" in hit:
                add(KICK, st, 0.9)
            if "S" in hit:
                add(SNARE, st, 0.55)
            if "H" in hit:
                add(HAT, st, 0.3)
            if "O" in hit:
                add(OHAT, st, 0.3)
        if b % 4 == 3:  # 每 4 小节末尾加花
            for k in range(4):
                add(SNARE, t0 + bar - beat + k * beat / 4, 0.35 + 0.1 * k)
        # 贝斯：8 分音符，脉冲波
        for k in range(8):
            f = hz(root - 12 + (12 if k in (3, 7) else 0))
            n = int(e8 * SR * 0.85)
            t = np.arange(n) / SR
            ph = (f * t) % 1.0
            sig = np.where(ph < 0.3, 1.0, -1.0) * 0.5 + (2 * ph - 1) * 0.5
            add(lp_fast(sig, 0.25) * adsr(n, d=0.04, s=0.7), t0 + k * e8, 0.32)
        # 「电吉他」强力和弦：锯齿波根音+五度+八度，过载，闷音 8 分
        if guitar:
            for k in range(8):
                n = int(e8 * SR * (0.95 if k % 4 == 0 else 0.6))
                t = np.arange(n) / SR
                sig = np.zeros(n)
                for iv in (0, 7, 12):
                    f = hz(root - 12 + iv) * (1 + r.uniform(-0.002, 0.002))
                    sig += 2 * ((f * t) % 1.0) - 1
                sig = drive(lp_fast(sig, 0.18), 4.0)
                add(sig * adsr(n, d=0.05, s=0.5), t0 + k * e8, 0.13)
        # 主旋律（后 8 小节才进，前面留给伴奏 + 偶尔一句）
        motif = motifs[(b // 2) % 2]
        if b >= bars // 4 or b % 4 in (2, 3):
            for (pos, ln, deg) in motif:
                if deg is None:
                    continue
                if not (b % 2 * 4 <= pos < b % 2 * 4 + 4):
                    continue
                d = deg
                if minor and d in (4, 11):
                    d -= 1
                if minor and d == 9:
                    d = 8 if mood < 0 else 9
                m = root + d + 12
                n = int(ln * beat * SR * 0.92)
                t = np.arange(n) / SR
                vib = 1 + 0.005 * np.sin(2 * np.pi * 5.5 * t) * (t > 0.1)
                ph = np.cumsum(hz(m) * vib) / SR
                if lead == "square":
                    sig = np.where((ph % 1.0) < 0.5, 1.0, -1.0)
                else:
                    sig = drive(2 * (ph % 1.0) - 1, 2.0)
                add(lp_fast(sig, 0.35) * adsr(n, d=0.1, s=0.7, r=0.05), t0 + (pos - b % 2 * 4) * beat, 0.16)
    out = out[:N]
    # 尾巴接回开头，循环无缝
    out = drive(out * 1.2, 1.4)
    return out


SONGS = [
    # 名字, bpm, 和弦进行, 鼓型, 种子, 主音色, 吉他, mood
    ("title", 128, ["Am", "F", "C", "G"], "half", 11, "square", True, 0.0),
    ("street", 150, ["Em", "C", "D", "B"], "rock", 21, "square", True, 0.0),
    ("school", 140, ["Dm", "Bb", "C", "A"], "drive", 31, "square", True, 0.0),
    ("bosozoku", 168, ["Em", "G", "D", "A"], "punk", 41, "saw", True, 0.0),
    ("factory", 118, ["Cm", "Ab", "Fm", "G"], "march", 51, "saw", True, -1.0),
    ("final", 156, ["Am", "Dm", "E", "Am"], "drive", 61, "saw", True, -1.0),
    ("boss", 172, ["Em", "F", "Em", "B"], "punk", 71, "saw", True, -1.0),
    ("endless", 160, ["Gm", "Eb", "F", "D"], "rock", 81, "square", True, 0.0),
]


def make_bgm():
    os.makedirs(BGM_DIR, exist_ok=True)
    tmp = "/tmp/_hbz_bgm.wav"
    for (name, bpm, chords, style, seed, lead, gtr, mood) in SONGS:
        x = song(name, bpm, chords, style, seed, lead, gtr, 16, mood)
        write_wav(tmp, x, 0.85)
        dst = os.path.join(BGM_DIR, name + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "3", dst], check=True)
        print("bgm:", name, round(len(x) / SR, 1), "s")


def make_amb():
    d = os.path.join(ROOT, "amb")
    os.makedirs(d, exist_ok=True)
    dur = 8.0
    n = int(SR * dur)
    t = t_of(dur)
    # 雨：沙沙底噪 + 随机雨点
    rain = highpass(noise(n), 0.2) * 0.35 + lp_fast(noise(n), 0.05) * 0.5
    for _ in range(900):
        i = int(rng.uniform(0, n - 400))
        rain[i:i + 300] += highpass(noise(300), 0.5) * expdec(300, 0.002) * rng.uniform(0.2, 0.8)
    # 风：低通噪声 + 慢慢起伏
    wind = lp_fast(noise(n), 0.01) * (0.6 + 0.4 * np.sin(2 * np.pi * t / dur * 2) ** 2) * 4
    for name, x in (("rain", rain), ("wind", wind)):
        # 首尾交叉淡化，循环不跳
        k = int(SR * 0.5)
        x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k)
        x = x[:-k]
        tmp = "/tmp/_hbz_amb.wav"
        write_wav(tmp, x, 0.7)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "2", os.path.join(d, name + ".ogg")], check=True)
    print("amb: rain, wind")


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("all", "sfx"):
        make_sfx()
    if what in ("all", "bgm"):
        make_bgm()
    if what in ("all", "amb"):
        make_amb()
