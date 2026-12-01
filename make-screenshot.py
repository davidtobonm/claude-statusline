#!/usr/bin/env python3
"""Render statusline-preview.sh's colored output as screenshot.svg for the README.

Usage, from this folder (needs bash, jq and uv):
    uv run --with fonttools make-screenshot.py

Draws foreground and background colors cell by cell, and embeds the Nerd Font
icons the bar uses as a subset of Symbols Nerd Font Mono, so they show on
GitHub. The font is downloaded once into ~/.cache/claude-statusline.
"""
import base64
import html
import io
import re
import subprocess
import tarfile
import unicodedata
import urllib.request
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

HERE = Path(__file__).resolve().parent
CACHE = Path.home() / ".cache" / "claude-statusline"
FONT = CACHE / "SymbolsNerdFontMono-Regular.ttf"
FONT_URL = "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.tar.xz"
BG, FG = "#1a1b26", "#c8ccd8"
CHAR_W, LINE_H, PAD = 8.4, 22, 18

out = subprocess.run(["bash", str(HERE / "statusline-preview.sh")],
                     capture_output=True, text=True, check=True).stdout
lines = out.rstrip("\n").split("\n")
sgr = re.compile(r"\x1b\[([0-9;]*)m")


def cells(ch):
    """Terminal cells a character takes: two for wide East Asian characters."""
    return 2 if unicodedata.east_asian_width(ch) in ("W", "F") else 1


def spans(line):
    """Yield (text, fg, bg, bold, dim) runs from one ANSI-colored line."""
    fg, bg, bold, dim, pos = None, None, False, False, 0
    for m in sgr.finditer(line + "\x1b[0m"):
        if m.start() > pos:
            yield line[pos:m.start()], fg, bg, bold, dim
        codes = m.group(1).split(";") if m.group(1) else ["0"]
        i = 0
        while i < len(codes):
            c = codes[i]
            if c in ("0", ""):
                fg, bg, bold, dim = None, None, False, False
            elif c == "1":
                bold = True
            elif c == "2":
                dim = True
            elif c in ("38", "48") and codes[i + 1] == "2":
                color = "#%02x%02x%02x" % tuple(int(x) for x in codes[i + 2:i + 5])
                fg, bg = (color, bg) if c == "38" else (fg, color)
                i += 4
            i += 1
        pos = m.end()


def font_face(text):
    """@font-face with the icons (private use area) that appear in text."""
    icons = sorted({ord(ch) for ch in text if 0xE000 <= ord(ch) <= 0xF8FF or ord(ch) >= 0xF0000})
    if not icons:
        return ""
    if not FONT.exists():
        CACHE.mkdir(parents=True, exist_ok=True)
        with urllib.request.urlopen(FONT_URL) as r, tarfile.open(fileobj=io.BytesIO(r.read()), mode="r:xz") as t:
            FONT.write_bytes(t.extractfile(FONT.name).read())
    font = TTFont(FONT)
    sub = subset.Subsetter()
    sub.populate(unicodes=icons)
    sub.subset(font)
    buf = io.BytesIO()
    font.save(buf)
    data = base64.b64encode(buf.getvalue()).decode()
    return f"@font-face {{ font-family: 'NerdIcons'; src: url(data:font/ttf;base64,{data}) format('truetype'); }}"


rows, width_cells = [], 0
for n, line in enumerate(lines):
    y = PAD + n * LINE_H
    col = 0
    for text, fg, bg, bold, dim in spans(line):
        w = sum(cells(ch) for ch in text)
        x = PAD + col * CHAR_W
        if bg:
            rows.append(f'<rect x="{x:.1f}" y="{y}" width="{w * CHAR_W + 0.6:.1f}" height="{LINE_H}" fill="{bg}"/>')
        # one <text> per character keeps every glyph on its cell, whatever the font's widths
        for ch in text:
            if ch != " ":
                attrs = f'x="{PAD + col * CHAR_W:.1f}" y="{y + LINE_H - 6}" fill="{fg or FG}"'
                if bold:
                    attrs += ' font-weight="bold"'
                if dim:
                    attrs += ' opacity="0.55"'
                rows.append(f"<text {attrs}>{html.escape(ch)}</text>")
            col += cells(ch)
    width_cells = max(width_cells, col)

width = int(width_cells * CHAR_W + 2 * PAD)
height = len(lines) * LINE_H + 2 * PAD
svg = f"""<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">
<style>{font_face(out)}
text {{ font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, 'NerdIcons', 'Hiragino Sans', 'Noto Sans CJK JP', monospace; font-size: 14px; }}</style>
<rect width="100%" height="100%" rx="10" fill="{BG}"/>
{chr(10).join(rows)}
</svg>
"""
(HERE / "screenshot.svg").write_text(svg)
print(f"screenshot.svg: {len(lines)} lines, {width}x{height}, {len(svg) // 1024} KB")
