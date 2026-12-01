#!/usr/bin/env python3
# 生成「宥枢」应用图标，零第三方依赖（只用标准库 zlib/struct/math）。
#
# 设计语义：中心亮核 = 记忆中枢，外围节点 = 神经元，连线 = 突触/隧道，
#           外圈虚线环 = 内在时钟（她会醒、会睡、有时间感）。
# 输出：
#   带背景完整图标（launcher / startIcon / icon）
#   透明前景层（layered-image 的 foreground）
#   透明小 logo（导航栏）
#
# 目标文件若已存在，则沿用它的原始尺寸，避免破坏资源约定。

import os
import sys
import math
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APP = os.path.join(
    ROOT, "openharmony-App-YunmoAi-master", "openharmony-App-YunmoAi-master"
)
MEDIA = os.path.join(APP, "entry", "src", "main", "resources", "base", "media")
APP_MEDIA = os.path.join(APP, "AppScope", "resources", "base", "media")

# ---- 配色（深靛紫底 + 紫/青节点）----
BG_INNER = (0x2A, 0x20, 0x58)
BG_OUTER = (0x14, 0x12, 0x2B)
RING = (0x7F, 0x77, 0xDD)
LINE = (0x8F, 0x86, 0xE8)
NODE_A = (0xAF, 0xA9, 0xEC)
NODE_B = (0x5D, 0xCA, 0xA5)
CORE = (0xE9, 0xE6, 0xFB)
CORE_HOT = (0xFF, 0xFF, 0xFF)

# 外围神经元（归一化坐标），半径交替让图形不那么死板
NODES = []
for k in range(6):
    ang = math.pi * 2 * k / 6 + math.pi / 6
    rad = 0.295 if k % 2 == 0 else 0.335
    NODES.append((0.5 + math.cos(ang) * rad, 0.5 + math.sin(ang) * rad,
                  0.038 if k % 2 == 0 else 0.030,
                  NODE_A if k % 3 != 0 else NODE_B))
# 三个更外层的小点
for k in range(3):
    ang = math.pi * 2 * k / 3 + math.pi / 3
    NODES.append((0.5 + math.cos(ang) * 0.405, 0.5 + math.sin(ang) * 0.405,
                  0.017, NODE_B))

LINKS = [(0.5, 0.5, x, y) for (x, y, _r, _c) in NODES[:6]]
LINKS += [
    (NODES[0][0], NODES[0][1], NODES[1][0], NODES[1][1]),
    (NODES[2][0], NODES[2][1], NODES[3][0], NODES[3][1]),
    (NODES[4][0], NODES[4][1], NODES[5][0], NODES[5][1]),
]


def lerp(a, b, t):
    return int(a + (b - a) * t)


def blend(dst, color, alpha, opaque):
    """把半透明 color 叠到 dst 上。opaque=True 时底色不透明，输出 alpha 恒 255。"""
    if opaque:
        return (
            lerp(dst[0], color[0], alpha),
            lerp(dst[1], color[1], alpha),
            lerp(dst[2], color[2], alpha),
            255,
        )
    # 透明底：用预乘近似，简单叠加
    out_a = dst[3] / 255.0 + alpha * (1 - dst[3] / 255.0)
    if out_a <= 0:
        return (0, 0, 0, 0)
    na = alpha / out_a
    oa = (dst[3] / 255.0) * (1 - alpha) / out_a
    return (
        lerp(0, color[0], na) if dst[3] == 0 else int(dst[0] * oa + color[0] * na),
        lerp(0, color[1], na) if dst[3] == 0 else int(dst[1] * oa + color[1] * na),
        lerp(0, color[2], na) if dst[3] == 0 else int(dst[2] * oa + color[2] * na),
        int(out_a * 255),
    )


def dist_seg(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    if dx == 0 and dy == 0:
        return math.hypot(px - ax, py - ay)
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - (ax + t * dx), py - (ay + t * dy))


def render(w, h, opaque_bg=True, ss=3):
    W, H = w * ss, h * ss
    buf = bytearray(W * H * 4)
    cx = cy = 0.5
    for j in range(H):
        y = j / H
        for i in range(W):
            x = i / W
            d = math.hypot(x - cx, y - cy)
            if opaque_bg:
                t = min(1.0, d / 0.72)
                pix = (
                    lerp(BG_INNER[0], BG_OUTER[0], t),
                    lerp(BG_INNER[1], BG_OUTER[1], t),
                    lerp(BG_INNER[2], BG_OUTER[2], t),
                    255,
                )
            else:
                pix = (0, 0, 0, 0)

            # 外圈虚线环（内在时钟）
            rd = abs(d - 0.435)
            if rd < 0.006:
                ang = math.atan2(y - cy, x - cx)
                if (int((ang + math.pi) / (math.pi / 9)) % 2) == 0:
                    pix = blend(pix, RING, 0.55, opaque_bg)

            # 突触连线
            for (ax, ay, bx, by) in LINKS:
                if dist_seg(x, y, ax, ay, bx, by) < 0.0055:
                    pix = blend(pix, LINE, 0.65, opaque_bg)
                    break

            # 神经元节点
            for (nx, ny, nr, nc) in NODES:
                nd = math.hypot(x - nx, y - ny)
                if nd < nr:
                    edge = 1.0 if nd < nr - 0.004 else 0.75
                    pix = (lerp(pix[0], nc[0], edge),
                           lerp(pix[1], nc[1], edge),
                           lerp(pix[2], nc[2], edge), 255)
                    break

            # 中心记忆核（不透明覆盖）
            cd = d
            if cd < 0.115:
                edge = 1.0 if cd < 0.105 else 0.8
                base = CORE_HOT if cd < 0.045 else CORE
                pix = (lerp(pix[0], base[0], edge),
                       lerp(pix[1], base[1], edge),
                       lerp(pix[2], base[2], edge), 255)
            elif cd < 0.132:
                pix = blend(pix, NODE_A, 0.45, opaque_bg)

            idx = (j * W + i) * 4
            buf[idx] = pix[0]
            buf[idx + 1] = pix[1]
            buf[idx + 2] = pix[2]
            buf[idx + 3] = pix[3]

    # 3x 超采样降采样（盒式平均）
    out = bytearray(w * h * 4)
    s2 = ss * ss
    for j in range(h):
        for i in range(w):
            r = g = b = a = 0
            for dy in range(ss):
                row = ((j * ss + dy) * W + i * ss) * 4
                for dx in range(ss):
                    p = row + dx * 4
                    r += buf[p]
                    g += buf[p + 1]
                    b += buf[p + 2]
                    a += buf[p + 3]
            o = (j * w + i) * 4
            out[o] = r // s2
            out[o + 1] = g // s2
            out[o + 2] = b // s2
            out[o + 3] = a // s2
    return out


def png_chunk(typ, data):
    return (struct.pack(">I", len(data)) + typ + data +
            struct.pack(">I", zlib.crc32(typ + data) & 0xFFFFFFFF))


def write_png(path, w, h, rgba):
    raw = bytearray()
    for j in range(h):
        raw.append(0)  # filter type 0
        raw.extend(rgba[j * w * 4:(j + 1) * w * 4])
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    data = (b"\x89PNG\r\n\x1a\n" + png_chunk(b"IHDR", ihdr) +
            png_chunk(b"IDAT", zlib.compress(bytes(raw), 9)) +
            png_chunk(b"IEND", b""))
    with open(path, "wb") as f:
        f.write(data)


def png_size(path):
    try:
        with open(path, "rb") as f:
            head = f.read(24)
        if head[:8] == b"\x89PNG\r\n\x1a\n":
            return struct.unpack(">II", head[16:24])
    except OSError:
        pass
    return None


def make(path, opaque_bg, default=(216, 216)):
    size = png_size(path) or default
    w, h = size
    print(f"  {os.path.relpath(path, ROOT)}  {w}x{h}  bg={opaque_bg}")
    write_png(path, w, h, render(w, h, opaque_bg, ss=3 if w <= 256 else 2))


def main():
    print("生成「宥枢」图标：")
    # 完整图标（带背景）
    for p in [
        os.path.join(APP_MEDIA, "ic_launcher.png"),
        os.path.join(MEDIA, "ic_launcher.png"),
        os.path.join(MEDIA, "startIcon.png"),
        os.path.join(MEDIA, "icon.png"),
    ]:
        make(p, True)
    # 分层前景（透明）
    make(os.path.join(MEDIA, "foreground.png"), False)
    # 导航栏小 logo（透明，新建）
    make(os.path.join(MEDIA, "yoshu_log.png"), False, (192, 192))


if __name__ == "__main__":
    main()
