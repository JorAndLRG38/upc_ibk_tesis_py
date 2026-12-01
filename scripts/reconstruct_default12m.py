"""Construye candidatos desde CSV sintéticos conservados, sin escribir en SQL Server."""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import sys
import uuid
from zipfile import BadZipFile, ZipFile

if __package__ in (None, ""):
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import pandas as pd

from training.common import utc_now
from training.labeling import reconstruct_default12m
from training.security import pseudonymize_series, sha256_file, write_manifest


def execute(source: Path, output_root: Path, cutoff: str) -> dict:
    credit_cols = ["id_credito", "id_cliente", "numero_cuotas", "fecha_desembolso",
                   "cobertura_completa", "fecha_fin_observacion"]
    installment_cols = ["id_cuota", "id_credito", "numero_cuota", "fecha_vencimiento",
                        "fecha_pago", "monto_programado", "monto_pagado",
                        "fecha_ejecucion_cargo", "cargo_no_ejecutado_confirmado"]
    columns = {"credito.csv": credit_cols, "cuota.csv": installment_cols}
    data, hashes = {}, {}
    if source.is_file():
        with ZipFile(source) as archive:
            for name, usecols in columns.items():
                with archive.open(name) as stream:
                    data[name] = pd.read_csv(stream, usecols=lambda col: col in usecols)
                digest = hashlib.sha256()
                with archive.open(name) as stream:
                    for chunk in iter(lambda: stream.read(1024 * 1024), b""):
                        digest.update(chunk)
                hashes[name] = digest.hexdigest()
    else:
        for name, usecols in columns.items():
            data[name] = pd.read_csv(source / name, usecols=lambda col: col in usecols)
            hashes[name] = sha256_file(source / name)
    credits, installments = data["credito.csv"], data["cuota.csv"]
    result, report = reconstruct_default12m(credits, installments, cutoff)
    # Los CSV originales conservan los identificadores; el derivado usa seudónimos.
    for col in ["id_cliente", "id_credito"]:
        result[col] = pseudonymize_series(result[col])
    report.update(
        fecha_utc=utc_now(), origen="CSV_SINTETICOS_CONSERVADOS",
        fuentes_sha256=hashes,
        algoritmo_sha256=sha256_file(Path(__file__).resolve().parents[1] / "training/labeling.py"),
        pandas_version=pd.__version__,
        huella_salida_logica=hashlib.sha256(pd.util.hash_pandas_object(result, index=False).values.tobytes()).hexdigest(),
    )
    destination = output_root / (report["fecha_utc"].replace(":", "").replace("-", "") + "_" + uuid.uuid4().hex[:8])
    destination.mkdir(parents=True, exist_ok=False)
    output = destination / "default_12m_candidatos.parquet"
    result.to_parquet(output, index=False)
    write_manifest(output, {"filas": len(result), "objetivo_validado": False, "fecha_utc": report["fecha_utc"]})
    (destination / "reconstruccion.json").write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    return {"estado_ejecucion": "OK_CANDIDATOS", **report, "directorio": str(destination.resolve())}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Reconstruye candidatos default_12m; no habilita entrenamiento")
    sources = parser.add_mutually_exclusive_group(required=True)
    sources.add_argument("--source-dir", dest="source", type=Path)
    sources.add_argument("--source-zip", dest="source", type=Path)
    parser.add_argument("--cutoff", default="2026-08-31")
    parser.add_argument("--output-root", type=Path, default=Path("data/derived/fase2"))
    args = parser.parse_args(argv)
    try:
        report = execute(args.source, args.output_root, args.cutoff)
    except (OSError, ValueError, BadZipFile, KeyError):
        print(json.dumps({"estado_ejecucion": "ERROR", "codigo": "FUENTE_O_VALIDACION_INVALIDA"}), file=sys.stderr)
        return 2
    print(json.dumps(report, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
