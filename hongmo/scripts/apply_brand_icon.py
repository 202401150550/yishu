#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
把一张人物插画生成三端统一的「宥枢」品牌图标。

零第三方依赖：
  - ffmpeg 只负责 JPEG 解码 + 高质量缩放（本机是 2013 老版本，scale/crop 可用）
  - Python 标准库负责 alpha 合成（圆形裁切 / 透明安全边距 / 纯色底）与 PNG 编码

用法：
  python scripts/apply_brand_icon.py
  python scripts/apply_brand_icon.py --source "C:/path/to/new.jpg"

第一次运行会把用户给的插画存成 assets/brand/source.jpg，之后换图只要重跑。
目标文件若已存在则沿用它的原始尺寸，避免破坏鸿蒙资源约定。

注意：ffmpeg 的 stderr 必须丢 DEVNULL，否则 -stats 持续写管道会写满 64KB 导致死锁。
"""

import argparse
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APP = os.path.join(
    ROOT, "openharmony-App-YunmoAi-master", "openharmony-App-YunmoAi-master"
)
MEDIA = os.path.join(APP, "entry", "src", "main", "resources", "base", "media")
APP_MEDIA = os.path.join(APP, "AppScope", "resources", "base", "media")
XQS = os.path.join(ROOT, "xuqiongshu-main", "xuqiongshu-main")
ECHO_ASSETS = os.path.join(
    ROOT, "echo-master", "echo-master", "src", "renderer", "assets"
)
BRAND_DIR = os.path.join(ROOT, "assets", "brand")
DEFAULT_SOURCE = os.path.join(BRAND_DIR, "source.jpg")
FIRST_SOURCE = r"C:\Users\admin\Desktop\11684297ef889327d617c2564249628f.jpg"

# (目标路径, 生成方式, 文件不存在时的默认尺寸)
# 生成方式：
#   full    = 整图铺满，不透明
#   round   = 整图 + 圆形透明蒙版（小头像用）
#   layered = 插画缩到 76% 居中，四周透明（分层图标前景，系统会裁安全区）
#   solid   = 品牌主色纯色（分层图标背景，只在边缘露出一圈）
JOBS = [
    (os.path.join(APP_MEDIA, "ic_launcher.png"), "full", (144, 144)),
    (os.path.join(MEDIA, "ic_launcher.png"), "full", (288, 288)),
    (os.path.join(MEDIA, "startIcon.png"), "full", (144, 144)),
    (os.path.join(MEDIA, "icon.png"), "full", (288, 288)),
    (os.path.join(MEDIA, "yoshu_log.png"), "round", (192, 192)),
    (os.path.join(MEDIA, "foreground.png"), "layered", (288, 288)),
    (os.path.join(MEDIA, "background.png"), "solid", (288, 288)),
    (os.path.join(XQS, "public", "favicon.png"), "round", (64, 64)),
    (os.path.join(XQS, "public", "logo.png"), "full", (256, 256)),
    (os.path.join(XQS, "frontend-src", "favicon.png"), "round", (64, 64)),
    (os.path.join(ECHO_ASSETS, "brand.png"), "round", (256, 256)),
]


def png_size(path):
    try:
        with open(path, "rb") as f:
            head = f.read(24)
        if head[:8] == b"\x89PNG\r\n\x1a\n":
            return struct.unpack(">II", head[16:24])
    except OSError:
        pass
    return None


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
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(data)


class PixelSource:
    """ffmpeg 解码 + 缩放，按尺寸缓存像素，避免重复调用。"""

    def __init__(self, source):
        self.source = source
        self.cache = {}
        if shutil.which("ffmpeg") is None:
            raise RuntimeError("找不到 ffmpeg，请确认它在 PATH 里")

    def rgb(self, w, h):
        key = (w, h)
        if key in self.cache:
            return self.cache[key], (w, h)
        tmp = tempfile.NamedTemporaryFile(suffix=".rgb", delete=False)
        tmp.close()
        try:
            cmd = [
                "ffmpeg", "-y", "-nostats", "-loglevel", "error",
                "-i", self.source,
                "-vf", "scale=%d:%d" % (w, h),
                "-f", "rawvideo", "-pix_fmt", "rgb24", tmp.name,
            ]
            subprocess.run(cmd, check=True,
                           stdout=subprocess.DEVNULL,
                           stderr=subprocess.DEVNULL)
            with open(tmp.name, "rb") as f:
                data = f.read()
            expect = w * h * 3
            if len(data) != expect:
                raise RuntimeError(
                    "ffmpeg 输出像素数不符：%d != %d（%dx%d）"
                    % (len(data), expect, w, h)
                )
            self.cache[key] = data
            return data, (w, h)
        finally:
            try:
                os.unlink(tmp.name)
            except OSError:
                pass


def rgba_full(rgb, w, h):
    out = bytearray(w * h * 4)
    for p in range(w * h):
        s, o = p * 3, p * 4
        out[o] = rgb[s]
        out[o + 1] = rgb[s + 1]
        out[o + 2] = rgb[s + 2]
        out[o + 3] = 255
    return bytes(out)


def rgba_round(rgb, w, h):
    """圆形透明蒙版，边缘 1px 羽化，缩小后不出现硬锯齿。"""
    cx, cy = (w - 1) / 2.0, (h - 1) / 2.0
    radius = min(w, h) / 2.0 - 0.5
    out = bytearray(w * h * 4)
    for j in range(h):
        for i in range(w):
            s, o = (j * w + i) * 3, (j * w + i) * 4
            d = ((i - cx) ** 2 + (j - cy) ** 2) ** 0.5
            if d <= radius - 1.0:
                a = 255
            elif d >= radius:
                a = 0
            else:
                a = int(255 * (radius - d))
            out[o] = rgb[s]
            out[o + 1] = rgb[s + 1]
            out[o + 2] = rgb[s + 2]
            out[o + 3] = a
    return bytes(out)


def rgba_solid(w, h, color):
    out = bytearray(w * h * 4)
    for p in range(w * h):
        o = p * 4
        out[o] = color[0]
        out[o + 1] = color[1]
        out[o + 2] = color[2]
        out[o + 3] = 255
    return bytes(out)


def rgba_layered(pixels, w, h, ratio=0.76):
    """插画缩到 ratio 居中，四周留透明边 —— 分层图标前景的安全区做法。"""
    iw, ih = max(1, int(w * ratio)), max(1, int(h * ratio))
    inner, _ = pixels.rgb(iw, ih)
    canvas = bytearray(w * h * 4)  # 全 0 = 全透明
    ox, oy = (w - iw) // 2, (h - ih) // 2
    for j in range(ih):
        row_src = j * iw * 3
        row_dst = (j + oy) * w * 4 + ox * 4
        for i in range(iw):
            s, o = row_src + i * 3, row_dst + i * 4
            canvas[o] = inner[s]
            canvas[o + 1] = inner[s + 1]
            canvas[o + 2] = inner[s + 2]
            canvas[o + 3] = 255
    return bytes(canvas)


def dominant_dark(pixels, factor=0.62):
    """取画面上部（蓝发等主色区域）平均色再压暗。

    不取全图平均：那会被肤色、黄色眼镜和高光拉成灰扑扑的颜色，
    失去品牌感。上部 32% 基本是头发与主色调，压暗后得到深蓝紫衬底，
    与 App 的深色主题（#14122B）协调。
    """
    rgb, (w, h) = pixels.rgb(128, 128)
    band = max(1, int(h * 0.32))
    r = g = b = n = 0
    for j in range(band):
        row = j * w * 3
        for i in range(w):
            s = row + i * 3
            r += rgb[s]
            g += rgb[s + 1]
            b += rgb[s + 2]
            n += 1
    return (int(r / n * factor), int(g / n * factor), int(b / n * factor))


def resolve_source(arg):
    os.makedirs(BRAND_DIR, exist_ok=True)
    if arg:
        if not os.path.isfile(arg):
            raise RuntimeError("找不到指定的图片：" + arg)
        shutil.copyfile(arg, DEFAULT_SOURCE)
        return DEFAULT_SOURCE
    if os.path.isfile(DEFAULT_SOURCE):
        return DEFAULT_SOURCE
    if os.path.isfile(FIRST_SOURCE):
        shutil.copyfile(FIRST_SOURCE, DEFAULT_SOURCE)
        print("首次导入原图 -> " + os.path.relpath(DEFAULT_SOURCE, ROOT))
        return DEFAULT_SOURCE
    raise RuntimeError(
        "没有找到品牌原图。请用 --source 指定一张图片，\n"
        "或把图片放到 " + DEFAULT_SOURCE
    )


BRAND_IMG_TAG = '<img class="logo brandLogo" src="/logo.png" alt="宥枢">'
WEB_HTML_FILES = [
    os.path.join(XQS, "public", "index.html"),
    os.path.join(XQS, "frontend-src", "index.html"),
]
WEB_CSS_FILES = [
    os.path.join(XQS, "public", "style.css"),
    os.path.join(XQS, "frontend-src", "style.css"),
]
CSS_RULES = (
    "\n/* 三端统一品牌图标：由 scripts/apply_brand_icon.py 维护，勿手改 */\n"
    ".badge .logo.brandLogo { width: 30px; height: 30px; border-radius: 50%; "
    "object-fit: cover; }\n"
    "#curtain .logo.brandLogo { width: 132px; height: 132px; "
    "border-radius: 24px; object-fit: cover; }\n"
)


def sync_web_html():
    """把虚穹枢网页顶栏与开场动画里的内联 SVG 字标换成品牌图。

    幂等：已经是 <img> 时不会重复替换；CSS 规则只追加一次。
    不改任何 JS 逻辑，开场动画仍作用在 .logo 类上。
    """
    import re
    replaced = 0
    for path in WEB_HTML_FILES:
        if not os.path.isfile(path):
            continue
        with open(path, "r", encoding="utf-8", newline="") as f:
            text = f.read()
        new, n = re.subn(
            r'<svg class="logo"[^>]*>.*?</svg>',
            BRAND_IMG_TAG, text, flags=re.S
        )
        if n:
            with open(path, "w", encoding="utf-8", newline="") as f:
                f.write(new)
            replaced += n
    for path in WEB_CSS_FILES:
        if not os.path.isfile(path):
            continue
        with open(path, "r", encoding="utf-8", newline="") as f:
            css = f.read()
        if ".brandLogo" not in css:
            with open(path, "a", encoding="utf-8", newline="") as f:
                f.write(CSS_RULES)
    return replaced


def main():
    ap = argparse.ArgumentParser(description="生成三端统一的「宥枢」品牌图标")
    ap.add_argument("--source", help="换一张新图重新生成（会更新 assets/brand/source.jpg）")
    args = ap.parse_args()

    source = resolve_source(args.source)
    pixels = PixelSource(source)
    bg = dominant_dark(pixels)
    print("品牌原图：%s" % os.path.relpath(source, ROOT))
    print("分层背景衬色：#%02X%02X%02X" % bg)
    print("-" * 62)

    for path, kind, default in JOBS:
        w, h = png_size(path) or default
        if kind == "solid":
            data = rgba_solid(w, h, bg)
        elif kind == "layered":
            data = rgba_layered(pixels, w, h)
        else:
            rgb, _ = pixels.rgb(w, h)
            data = rgba_round(rgb, w, h) if kind == "round" else rgba_full(rgb, w, h)
        write_png(path, w, h, data)
        print("  %-52s %4dx%-4d %s" %
              (os.path.relpath(path, ROOT), w, h, kind))

    print("-" * 62)
    n = sync_web_html()
    print("虚穹枢网页内联字标 -> 品牌图：替换 %d 处（幂等）" % n)
    print("-" * 62)
    print("完成：11 个图标文件 + 网页字标已统一为同一张品牌图。")


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        print("失败：" + str(exc), file=sys.stderr)
        sys.exit(1)
