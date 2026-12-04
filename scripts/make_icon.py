# 生成 App 图标 appicon.png(1024x1024 PNG)
# 只用 Python 标准库(zlib/struct),不依赖 PIL:
#   python scripts/make_icon.py
# 画面:深蓝渐变底 + 中心光晕 + 一架朝上的简笔战机 + 尾部蓝色尾焰
import math
import struct
import zlib
from pathlib import Path

SIZE = 1024                # 输出边长
SS = 2                     # 超采样倍数(掩膜抗锯齿)
CX, CY = 512.0, 560.0      # 战机中心(画布像素)
SC = 0.78                  # 战机缩放
OUT = (Path(__file__).resolve().parent.parent / "ThunderFighter"
       / "Assets.xcassets" / "AppIcon.appiconset" / "appicon.png")


def rasterize(polys, w, h):
    """扫描线填充多边形,返回 0/1 掩膜"""
    m = bytearray(w * h)
    edges = []
    for poly in polys:
        for i in range(len(poly)):
            x0, y0 = poly[i]
            x1, y1 = poly[(i + 1) % len(poly)]
            if y0 != y1:
                edges.append((x0, y0, x1, y1))
    for py in range(h):
        y = py + 0.5
        xs = []
        for (x0, y0, x1, y1) in edges:
            if (y0 <= y < y1) or (y1 <= y < y0):
                xs.append(x0 + (y - y0) / (y1 - y0) * (x1 - x0))
        if len(xs) < 2:
            continue
        xs.sort()
        base = py * w
        for i in range(0, len(xs) - 1, 2):
            xa = max(0, int(xs[i] + 0.5))
            xb = min(w - 1, int(xs[i + 1] - 0.5))
            if xb >= xa:
                m[base + xa:base + xb + 1] = b"\x01" * (xb - xa + 1)
    return m


def downsample(m, w, h, ss):
    """降采样成 0..255 覆盖率,顺便算出非零像素的包围盒"""
    out = bytearray(w * h)
    ww = w * ss
    inv = 255.0 / (ss * ss)
    x0, y0, x1, y1 = w, h, -1, -1
    for y in range(h):
        r0 = y * ss * ww
        r1 = r0 + ww
        base = y * w
        for x in range(w):
            c = x * ss
            a = int((m[r0 + c] + m[r0 + c + 1] + m[r1 + c] + m[r1 + c + 1]) * inv)
            out[base + x] = a
            if a:
                if x < x0:
                    x0 = x
                if x > x1:
                    x1 = x
                if y < y0:
                    y0 = y
                if y > y1:
                    y1 = y
    return out, (x0, y0, x1 + 1, y1 + 1)


def local(pts, sc=SC, cx=CX, cy=CY):
    """战机局部坐标 -> 画布像素坐标"""
    return [(cx + x * sc, cy + y * sc) for (x, y) in pts]


def ellipse(c, rx, ry, n=48):
    """局部坐标椭圆"""
    return [(c[0] + rx * math.cos(2 * math.pi * i / n),
             c[1] + ry * math.sin(2 * math.pi * i / n)) for i in range(n)]


def blend(buf, cov, color, w, box):
    """按覆盖率把颜色混合进 RGB 缓冲"""
    x0, y0, x1, y1 = box
    for y in range(y0, y1):
        row = y * w
        base = row * 3
        for x in range(x0, x1):
            a = cov[row + x]
            if a:
                i = base + x * 3
                k = a / 255.0
                inv = 1.0 - k
                buf[i] = int(buf[i] * inv + color[0] * k)
                buf[i + 1] = int(buf[i + 1] * inv + color[1] * k)
                buf[i + 2] = int(buf[i + 2] * inv + color[2] * k)


def background(buf, w):
    """深蓝竖向渐变 + 中心光晕 + 四周压暗"""
    for y in range(w):
        t = y / (w - 1.0)
        br, bg, bb = 7 + t * 10, 12 + t * 22, 34 + t * 46
        row = y * w
        for x in range(w):
            dx = (x - CX) / 520.0
            dy = (y - CY + 30) / 560.0
            g = max(0.0, 1.0 - math.sqrt(dx * dx + dy * dy)) ** 2 * 1.5
            vx = (x - w / 2.0) / (w / 2.0)
            vy = (y - w / 2.0) / (w / 2.0)
            vig = max(0.0, 1.0 - 0.18 * (vx * vx + vy * vy))
            i = (row + x) * 3
            buf[i] = min(255, int((br + 24 * g) * vig))
            buf[i + 1] = min(255, int((bg + 72 * g) * vig))
            buf[i + 2] = min(255, int((bb + 128 * g) * vig))


def png_bytes(buf, w, h):
    """RGB 缓冲 -> PNG 字节"""
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw += buf[y * w * 3:(y + 1) * w * 3]

    def chunk(tag, data):
        body = tag + data
        return (struct.pack(">I", len(data)) + body
                + struct.pack(">I", zlib.crc32(body) & 0xffffffff))

    return (b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
            + chunk(b"IEND", b""))


def main():
    w = h = SIZE
    big = SIZE * SS
    body = [
        (0, -270), (16, -200), (24, -80), (70, -40), (205, 120), (200, 155),
        (55, 95), (50, 175), (0, 215),
        (-50, 175), (-55, 95), (-200, 155), (-205, 120), (-70, -40),
        (-24, -80), (-16, -200),
    ]
    flame = [(-16, 215), (16, 215), (10, 300), (0, 348), (-10, 300)]
    core = [(-8, 215), (8, 215), (5, 272), (0, 306), (-5, 272)]
    spine = [(-7, -228), (7, -228), (11, 150), (-11, 150)]
    canopy = ellipse((0, -125), 17, 62)

    def mask(pts, sc=None):
        p = local(pts) if sc is None else local(pts, sc)
        p = [(x * SS, y * SS) for (x, y) in p]
        return downsample(rasterize([p], big, big), w, h, SS)

    body_cov, body_box = mask(body)
    edge_cov, edge_box = mask(body, SC * 1.045)
    spine_cov, spine_box = mask(spine)
    canopy_cov, canopy_box = mask(canopy)
    flame_cov, flame_box = mask(flame)
    core_cov, core_box = mask(core)

    buf = bytearray(w * h * 3)
    background(buf, w)

    # 尾焰光晕(加色)
    fy = CY + 215 * SC
    for y in range(max(0, int(fy - 150)), min(h, int(fy + 110))):
        for x in range(max(0, int(CX - 150)), min(w, int(CX + 150))):
            d = math.hypot(x - CX, y - fy) / 150.0
            g = max(0.0, 1.0 - d) ** 2
            i = (y * w + x) * 3
            buf[i] = min(255, buf[i] + int(40 * g))
            buf[i + 1] = min(255, buf[i + 1] + int(130 * g))
            buf[i + 2] = min(255, buf[i + 2] + int(180 * g))

    # 战机:深色描边 -> 机身 -> 高光 -> 座舱 -> 尾焰
    blend(buf, edge_cov, (13, 27, 62), w, edge_box)
    blend(buf, body_cov, (196, 214, 244), w, body_box)
    blend(buf, spine_cov, (236, 244, 255), w, spine_box)
    blend(buf, canopy_cov, (86, 216, 255), w, canopy_box)
    blend(buf, flame_cov, (120, 236, 255), w, flame_box)
    blend(buf, core_cov, (255, 255, 255), w, core_box)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(png_bytes(buf, w, h))

    pw, ph = struct.unpack(">II", OUT.read_bytes()[16:24])
    print("已生成", OUT, f"{pw}x{ph}", OUT.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
