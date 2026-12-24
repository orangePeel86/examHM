"""生成应用图标与启动图（可复跑的占位素材）。

用法：python tools/gen_icons.py
产出：
  AppScope/resources/base/media/app_icon.png   512x512  应用图标（满幅、无圆角、无透明）
  entry/src/main/resources/base/media/startIcon.png  216x216 启动图标
如需正式上架，用设计稿替换同名文件即可，尺寸保持不变。
"""

import os
from PIL import Image, ImageDraw

BLUE = (31, 111, 235)
BLUE_DARK = (23, 88, 190)
WHITE = (255, 255, 255)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def draw_icon(size: int) -> Image.Image:
    scale = 4  # 超采样，边缘更干净
    s = size * scale
    img = Image.new("RGB", (s, s), BLUE)
    d = ImageDraw.Draw(img)

    # 背景：右下角一块深色斜切，避免纯平
    d.polygon([(0, s), (s, s), (s, int(s * 0.35))], fill=BLUE_DARK)

    # 雷达：同心圆 + 扫描扇形 + 圆心
    cx, cy = int(s * 0.42), int(s * 0.56)
    for r in (0.20, 0.31, 0.42):
        rr = int(s * r)
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], outline=WHITE, width=max(2, int(s * 0.012)))

    # 扫描扇形（45°）：单独一层带透明度，再合成，避免直接在 RGB 上画半透明报错
    fan_r = int(s * 0.42)
    fan = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ImageDraw.Draw(fan).pieslice(
        [cx - fan_r, cy - fan_r, cx + fan_r, cy + fan_r], start=-90, end=-45, fill=(255, 255, 255, 60)
    )
    img = Image.alpha_composite(img.convert("RGBA"), fan).convert("RGB")
    d = ImageDraw.Draw(img)

    # 三个"座位"方块，表示可用座位
    seat = int(s * 0.085)
    gap = int(s * 0.035)
    start_x = cx + int(s * 0.02)
    start_y = cy - seat - gap // 2
    for i in range(3):
        x = start_x + i * (seat + gap)
        d.rectangle([x, start_y, x + seat, start_y + seat], fill=WHITE)
    for i in range(2):
        x = start_x + i * (seat + gap) + (seat + gap) // 2
        y = start_y + seat + gap
        d.rectangle([x, y, x + seat, y + seat], fill=WHITE)

    # 圆心
    cr = int(s * 0.035)
    d.ellipse([cx - cr, cy - cr, cx + cr, cy + cr], fill=WHITE)

    return img.resize((size, size), Image.LANCZOS)


def main() -> None:
    targets = [
        (os.path.join(ROOT, "AppScope", "resources", "base", "media", "app_icon.png"), 512),
        (os.path.join(ROOT, "entry", "src", "main", "resources", "base", "media", "startIcon.png"), 216),
    ]
    for path, size in targets:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        draw_icon(size).save(path, "PNG")
        print(f"written: {path} ({size}x{size})")


if __name__ == "__main__":
    main()
