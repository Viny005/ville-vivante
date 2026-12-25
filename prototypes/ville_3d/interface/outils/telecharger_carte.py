"""Télécharge les extraits Overture Maps de Douala utilisés par generer_carte.py.

Usage : python3 telecharger_carte.py <dossier>   (puis generer_carte.py <dossier>)
Dépendance : pyarrow. Bucket public, sans compte. Environ 45 Mo.
Données : © contributeurs OpenStreetMap (ODbL), Overture Maps Foundation.
"""
import os, sys
from pathlib import Path
import pyarrow.compute as pc, pyarrow.dataset as ds, pyarrow.fs as fs, pyarrow.parquet as pq

VERSION = "2026-12-16.0"
AGGLOMERATION = (9.60, 3.95, 9.86, 4.14)
CENTRE = (9.66, 4.00, 9.76, 4.09)
EXTRAITS = [("divisions", "division", AGGLOMERATION), ("transportation", "segment", AGGLOMERATION),
            ("base", "water", AGGLOMERATION), ("base", "land_use", AGGLOMERATION), ("buildings", "building", CENTRE)]


def main():
    sortie = Path(sys.argv[1]); sortie.mkdir(parents=True, exist_ok=True)
    options = {"anonymous": True, "region": "us-west-2"}
    mandataire = os.environ.get("HTTPS_PROXY") or os.environ.get("https_proxy")
    if mandataire:
        options["proxy_options"] = mandataire
    if os.environ.get("SSL_CERT_FILE"):
        options["tls_ca_file_path"] = os.environ["SSL_CERT_FILE"]
    s3 = fs.S3FileSystem(**options)
    for theme, nom, (x0, y0, x1, y1) in EXTRAITS:
        source = ds.dataset(f"overturemaps-us-west-2/release/{VERSION}/theme={theme}/type={nom}/", filesystem=s3, format="parquet")
        zone = ((pc.field("bbox", "xmin") < x1) & (pc.field("bbox", "xmax") > x0)
                & (pc.field("bbox", "ymin") < y1) & (pc.field("bbox", "ymax") > y0))
        table = source.to_table(filter=zone)
        pq.write_table(table, sortie / f"{nom}.parquet")
        print(nom, table.num_rows)


if __name__ == "__main__":
    main()
