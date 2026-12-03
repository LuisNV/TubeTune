#!/usr/bin/env python3
"""Sinh icon ứng dụng TubeTune cho macOS, Windows, Linux từ thiết kế logo.

Cần Pillow:  python3 -m pip install Pillow
Chạy:        python3 scripts/generate_icons.py

Hình học giống assets/logo/tubetune.svg (hệ toạ độ 100x100).
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ACCENT = (225, 29, 72, 255)  # #E11D48
WHITE = (255, 255, 255, 255)

# (x, y, w, h) trong hệ 100x100: chữ T ghép từ các thanh sóng âm.
BARS = [(17, 27, 9, 12), (30, 22, 9, 22), (43, 17, 14, 66), (61, 22, 9, 22), (74, 27, 9, 12)]


def render(size: int, margin: float = 0.0) -> Image.Image:
    """Vẽ logo cỡ [size]; [margin] là tỉ lệ lề trong suốt mỗi bên (macOS ~0.1)."""
    scale = 4  # vẽ lớn rồi thu nhỏ để khử răng cưa
    big = size * scale
    img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    inset = big * margin
    unit = (big - 2 * inset) / 100

    def box(x, y, w, h):
        return [inset + x * unit, inset + y * unit, inset + (x + w) * unit, inset + (y + h) * unit]

    d.rounded_rectangle(box(0, 0, 100, 100), radius=22 * unit, fill=ACCENT)
    for x, y, w, h in BARS:
        d.rounded_rectangle(box(x, y, w, h), radius=w / 2 * unit, fill=WHITE)
    return img.resize((size, size), Image.LANCZOS)


def main() -> None:
    # Ảnh gốc dùng trong app (header, cửa sổ Linux).
    logo_dir = ROOT / "assets" / "logo"
    logo_dir.mkdir(parents=True, exist_ok=True)
    render(1024).save(logo_dir / "tubetune_1024.png")
    render(256).save(logo_dir / "app_icon_256.png")

    # macOS: icon có lề ~10% theo khung icon của macOS.
    mac = ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    if mac.exists():
        for px in (16, 32, 64, 128, 256, 512, 1024):
            render(px, margin=0.1).save(mac / f"app_icon_{px}.png")

    # Windows: file .ico nhiều kích thước.
    win = ROOT / "windows" / "runner" / "resources"
    if win.exists():
        render(256).save(
            win / "app_icon.ico",
            sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
        )

    print("Đã sinh icon.")


if __name__ == "__main__":
    main()
