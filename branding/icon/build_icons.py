"""Build every icon file from emblem_nj.py.

Usage: python3 branding/icon/build_icons.py
Needs Google Chrome and the macOS tool sips. Plate and emblem sizes follow the
NOTORYX BLACKOUT kit: 800 px emblem on a 1024 tile, 250 px on a 432 px
adaptive layer. New Jersey lights the crest, NJ and tail, like NOTORYX Core.
"""
import os
import subprocess
import tempfile

from emblem_nj import CHAR, MATTE, emblem

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
RES = os.path.join(ROOT, "android/app/src/main/res")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
LIT = "CJT"


def svg(size, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {size} {size}" '
            f'width="{size}" height="{size}"><title>NOTORYX New Jersey</title>{body}</svg>\n')


TILE = svg(1024, f'<rect width="1024" height="1024" rx="150" fill="{MATTE}"/>'
                 f'<rect x="16" y="16" width="992" height="992" rx="136" fill="none" '
                 f'stroke="{CHAR}" stroke-width="8"/>' + emblem(1024, 800, LIT))
FOREGROUND = svg(432, emblem(432, 250, LIT))
MONOCHROME = svg(432, emblem(432, 250, LIT, simple=True, mono="#FFFFFF"))


def render(name, source, size, out):
    path = os.path.join(HERE, name + ".svg")
    with open(path, "w") as fh:
        fh.write(source)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        page = os.path.join(tmp, "page.html")
        with open(page, "w") as fh:
            fh.write(f'<body style="margin:0">{source}')
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                        f"--user-data-dir={tmp}/profile", "--default-background-color=00000000",
                        f"--window-size={size},{size}", f"--screenshot={out}", "file://" + page],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True, timeout=60)


tile = os.path.join(ROOT, "assets/icons/app_icon.png")
render("tile", TILE, 1024, tile)
render("adaptive-foreground", FOREGROUND, 432, f"{RES}/drawable-xxxhdpi/ic_launcher_foreground.png")
render("adaptive-monochrome", MONOCHROME, 432, f"{RES}/drawable-xxxhdpi/ic_launcher_monochrome.png")
for density, size in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
    subprocess.run(["sips", "-Z", str(size), tile, "--out", f"{RES}/mipmap-{density}/ic_launcher.png"],
                   stdout=subprocess.DEVNULL, check=True)
