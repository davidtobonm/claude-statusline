#!/usr/bin/env python3
"""Render statusline-preview.sh's colored output as screenshot.svg for the README.

Usage: python3 make-screenshot.py  (from this folder; needs bash and jq)
"""
import html
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
BG, FG = "#1e1f1c", "#d4d4d4"
CHAR_W, LINE_H, PAD = 8.4, 20, 16

out = subprocess.run(["bash", str(HERE / "statusline-preview.sh")],
                     capture_output=True, text=True, check=True).stdout
lines = out.rstrip("\n").split("\n")

sgr = re.compile(r"\x1b\[([0-9;]*)m")


def spans(line):
    """Yield (text, color, bold, dim) runs from one ANSI-colored line."""
    color, bold, dim, pos = None, False, False, 0
    for m in sgr.finditer(line):
        if m.start() > pos:
            yield line[pos:m.start()], color, bold, dim
        codes = m.group(1).split(";") if m.group(1) else ["0"]
        i = 0
        while i < len(codes):
            c = codes[i]
            if c in ("0", ""):
                color, bold, dim = None, False, False
            elif c == "1":
                bold = True
            elif c == "2":
                dim = True
            elif c == "38" and codes[i + 1] == "2":
                color = "#%02x%02x%02x" % tuple(int(x) for x in codes[i + 2:i + 5])
                i += 4
            elif c == "38" and codes[i + 1] == "5":
                n = int(codes[i + 2])
                color = {109: "#87afaf"}.get(n, FG)
                i += 2
            i += 1
        pos = m.end()
    if pos < len(line):
        yield line[pos:], color, bold, dim


width = int(max(len(sgr.sub("", l)) for l in lines) * CHAR_W + 2 * PAD)
height = len(lines) * LINE_H + 2 * PAD
rows = []
for n, line in enumerate(lines):
    y = PAD + (n + 1) * LINE_H - 5
    parts = []
    for text, color, bold, dim in spans(line):
        attrs = f'fill="{color or FG}"'
        if bold:
            attrs += ' font-weight="bold"'
        if dim:
            attrs += ' opacity="0.55"'
        parts.append(f"<tspan {attrs}>{html.escape(text)}</tspan>")
    rows.append(f'<text x="{PAD}" y="{y}" xml:space="preserve">{"".join(parts)}</text>')

svg = f"""<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">
<rect width="100%" height="100%" rx="10" fill="{BG}"/>
<g font-family="ui-monospace, SFMono-Regular, Menlo, Consolas, monospace" font-size="14">
{chr(10).join(rows)}
</g>
</svg>
"""
(HERE / "screenshot.svg").write_text(svg)
print(f"screenshot.svg: {len(lines)} lines, {width}x{height}")
