"""Compose une planche comparative (avant | proche | loin) à partir des captures Godot."""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image, ImageDraw


def composer_planche(
    entrees: list[tuple[str, Path]], sortie: Path, largeur_vignette: int = 520
) -> None:
    """Assemble horizontalement des captures annotées avec un bandeau lisible."""
    if not entrees:
        raise ValueError("Aucune image à assembler.")

    images: list[tuple[str, Image.Image]] = []
    for legende, chemin in entrees:
        im = Image.open(chemin).convert("RGB")
        h = int(round(im.height * (largeur_vignette / im.width)))
        im = im.resize((largeur_vignette, h), Image.Resampling.LANCZOS)
        images.append((legende, im))

    bandeau_h = 34
    sep = 6
    max_h = max(im.height for _, im in images)
    total_w = sum(im.width for _, im in images) + sep * (len(images) - 1)
    total_h = max_h + bandeau_h

    planche = Image.new("RGB", (total_w, total_h), (28, 32, 38))
    draw = ImageDraw.Draw(planche)

    x = 0
    for legende, im in images:
        planche.paste(im, (x, bandeau_h))
        draw.text((x + 10, 10), legende, fill=(242, 244, 248))
        x += im.width + sep

    sortie.parent.mkdir(parents=True, exist_ok=True)
    if sortie.suffix.lower() in (".jpg", ".jpeg"):
        planche.save(sortie, format="JPEG", quality=90, optimize=True)
    else:
        planche.save(sortie, format="PNG", optimize=True)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Compose une planche avant/après.")
    parser.add_argument("--sortie", type=Path, required=True)
    parser.add_argument("--largeur", type=int, default=520)
    parser.add_argument(
        "vignettes",
        nargs="+",
        help="Paires 'Légende=chemin.png'",
    )
    args = parser.parse_args(argv)
    entrees: list[tuple[str, Path]] = []
    for v in args.vignettes:
        leg, path_s = v.split("=", 1)
        entrees.append((leg, Path(path_s)))
    composer_planche(entrees, args.sortie, largeur_vignette=args.largeur)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
