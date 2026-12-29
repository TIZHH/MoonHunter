#!/usr/bin/env python3
"""Regenerate the Linux UI font subsets with FontTools and Noto CJK SC."""
from pathlib import Path
from subprocess import check_output, run

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "art/linux_fonts"


def make_font(family, style, filename, characters):
    path, index, name, weight = check_output(
        ["fc-match", "-f", "%{file}\n%{index}\n%{family[0]}\n%{style[0]}", f"{family}:style={style}"],
        text=True,
    ).splitlines()
    if (name, weight) != (family, style):
        raise SystemExit(f"Missing {family} {style}")
    run([
        "pyftsubset", path, f"--font-number={index}", f"--output-file={OUTPUT / filename}",
        "--text=" + "".join(sorted(characters)), "--no-ignore-missing-unicodes",
        "--no-recalc-timestamp", "--name-IDs+=13,14",
    ], check=True)
    print(filename, len(characters))


if __name__ == "__main__":
    OUTPUT.mkdir(exist_ok=True)
    chars = set(map(chr, range(32, 127)))
    for pattern in ("scripts/**/*.gd", "data/**/*.json"):
        for source in ROOT.glob(pattern):
            chars.update(c for c in source.read_text(encoding="utf-8") if c.isprintable() or c == "　")
    make_font("Noto Sans CJK SC", "Regular", "body.otf", chars - {"✦"})
    make_font("Noto Sans CJK SC", "Bold", "bold.otf", chars - {"✦"})
    make_font("Noto Serif CJK SC", "Bold", "title.otf", set("月影猎手"))
    make_font("Noto Sans Symbols 2", "Regular", "star.ttf", {"✦"})
