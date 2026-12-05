"""Prepara un escenario academico derivado del ZIP fijo, sin modificarlo.

Los estados de cuota y dias_mora se interpretan como instrucciones para
SIMULAR fechas de cargo. No son evidencia de cobros reales. Las salidas no
constituyen aceptacion de HU04-HU06 ni validacion bancaria.
"""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
from zipfile import ZipFile

import pandas as pd

from training.labeling import reconstruct_default12m
from training.security import pseudonymize_series, sha256_file, write_manifest

SCENARIO_VERSION = "1.0.1"
EXPECTED_ZIP_SHA256 = "29db76791c76b09ba65a53ad8f9e5c0141256a463ffb1d91f25d9e14edefd014"
SOURCE_COLUMNS = {
    "credito.csv": ["id_credito", "id_cliente", "numero_cuotas", "fecha_desembolso",
                    "monto_desembolsado", "plazo_meses", "tea"],
    "cuota.csv": ["id_cuota", "id_credito", "numero_cuota", "fecha_vencimiento",
                  "fecha_pago", "monto_programado", "monto_pagado", "dias_mora",
                  "id_estado_cuota"],
    "cliente.csv": ["id_cliente", "tipo_documento", "fecha_nacimiento"],
    "historial_mora.csv": ["id_credito", "fecha_proceso", "dias_mora"],
}
FEATURES = ["edad", "monto_solicitado", "plazo_meses", "tasa_interes_anual",
            "n_creditos_previos", "max_dias_atraso_12m"]


def _date(series: pd.Series, name: str) -> pd.Series:
    result = pd.to_datetime(series, errors="coerce")
    if result.isna().any():
        raise ValueError(f"Fecha ausente o invalida en {name}.")
    return result.dt.normalize()


def _require(frame: pd.DataFrame, columns: list[str], name: str) -> None:
    missing = sorted(set(columns) - set(frame.columns))
    if missing or frame.empty:
        raise ValueError(f"{name}: columnas faltantes {missing} o tabla vacia.")


def prepare_frames(credits: pd.DataFrame, installments: pd.DataFrame,
                   clients: pd.DataFrame, history: pd.DataFrame,
                   cutoff: str, minimum_per_class: int = 100
                   ) -> tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame, dict]:
    """Devuelve cohorte, eventos simulados, dataset numerico y reporte agregado.

    Las entradas se copian; ningun campo de la fuente se sobrescribe. El
    escenario usa solo cuotas del primer ano de cada credito maduro.
    """
    for name, frame in [("credito.csv", credits), ("cuota.csv", installments),
                        ("cliente.csv", clients)]:
        _require(frame, SOURCE_COLUMNS[name], name)
    _require(history, SOURCE_COLUMNS["historial_mora.csv"], "historial_mora.csv")
    cut = pd.Timestamp(cutoff)
    if pd.isna(cut) or cut != cut.normalize() or cut.tz is not None:
        raise ValueError("Corte invalido: use YYYY-MM-DD.")

    c = credits[SOURCE_COLUMNS["credito.csv"]].copy()
    q = installments[SOURCE_COLUMNS["cuota.csv"]].copy()
    people = clients[SOURCE_COLUMNS["cliente.csv"]].copy()
    h = history[SOURCE_COLUMNS["historial_mora.csv"]].copy()
    if c.id_credito.isna().any() or c.id_credito.duplicated().any():
        raise ValueError("Creditos sin ID o duplicados.")
    if q.id_cuota.isna().any() or q.id_cuota.duplicated().any():
        raise ValueError("Cuotas sin ID o duplicadas.")
    if people.id_cliente.isna().any() or people.id_cliente.duplicated().any():
        raise ValueError("Clientes sin ID o duplicados.")
    if not q.id_credito.isin(c.id_credito).all() or not h.id_credito.isin(c.id_credito).all():
        raise ValueError("Cuotas o historial con credito desconocido.")
    if not c.id_cliente.isin(people.id_cliente).all():
        raise ValueError("Credito con cliente desconocido.")
    c["fecha_desembolso"] = _date(c.fecha_desembolso, "fecha_desembolso")
    q["fecha_vencimiento"] = _date(q.fecha_vencimiento, "fecha_vencimiento")
    h["fecha_proceso"] = _date(h.fecha_proceso, "fecha_proceso")
    people["fecha_nacimiento"] = _date(people.fecha_nacimiento, "fecha_nacimiento")
    if c.fecha_desembolso.gt(cut).any():
        raise ValueError("El ZIP contiene desembolsos posteriores al corte elegido.")
    days = pd.to_numeric(q.dias_mora, errors="coerce")
    if (days.isna() | days.lt(0)).any():
        raise ValueError("dias_mora ausente o negativo.")

    c["fecha_fin_horizonte"] = c.fecha_desembolso + pd.DateOffset(months=12)
    # Convencion de escenario: se evalua un dia antes del desembolso.
    c["fecha_evaluacion"] = c.fecha_desembolso - pd.Timedelta(days=1)
    c["estado_preparacion"] = "EXCLUIDA_HORIZONTE"
    mature = c.fecha_fin_horizonte.le(cut)
    c.loc[mature, "estado_preparacion"] = "PENDIENTE_CUOTAS"

    qm = q.merge(c.loc[mature, ["id_credito", "fecha_desembolso", "fecha_fin_horizonte"]],
                 on="id_credito", how="inner", validate="many_to_one")
    in_year = qm.fecha_vencimiento.gt(qm.fecha_desembolso) & qm.fecha_vencimiento.le(qm.fecha_fin_horizonte)
    qm = qm.loc[in_year].copy()
    if qm.empty:
        raise ValueError("No hay cuotas en el primer ano de creditos maduros.")
    source_mismatch = int((qm.fecha_pago.notna() &
                           qm.fecha_pago.astype(str).str[:10].ne(qm.fecha_vencimiento.dt.strftime("%Y-%m-%d"))).sum())
    qm["fecha_ejecucion_cargo"] = pd.NaT
    paid = qm.id_estado_cuota.eq(2) & qm.monto_pagado.eq(qm.monto_programado)
    unpaid = qm.id_estado_cuota.eq(3) & qm.monto_pagado.eq(0)
    qm.loc[paid, "fecha_ejecucion_cargo"] = (qm.loc[paid, "fecha_vencimiento"] +
                                              pd.to_timedelta(qm.loc[paid, "dias_mora"], unit="D"))
    qm["cargo_no_ejecutado_confirmado"] = unpaid
    qm["fecha_pago"] = qm.fecha_vencimiento  # vencimiento canonico solo en la copia derivada
    qm["estado_escenario"] = "PAG_SIMULADO"
    qm.loc[unpaid, "estado_escenario"] = "IMPAGO_SIMULADO"
    invalid = ~(paid | unpaid)
    future = paid & qm.fecha_ejecucion_cargo.gt(cut)
    ordered = qm.sort_values(["id_credito", "numero_cuota"])
    schedule = ordered.groupby("id_credito").numero_cuota.agg(["size", "min", "max"])
    gaps = set(schedule.index[(schedule["min"] != 1) | (schedule["max"] != schedule["size"])])
    invalid_ids = set(qm.loc[invalid, "id_credito"])
    future_ids = set(qm.loc[future, "id_credito"])
    c.loc[c.id_credito.isin(invalid_ids) & mature, "estado_preparacion"] = "EXCLUIDA_CUOTA_INCOMPATIBLE"
    c.loc[c.id_credito.isin(future_ids) & mature, "estado_preparacion"] = "EXCLUIDA_CARGO_POSTERIOR_CORTE"
    c.loc[c.id_credito.isin(gaps) & mature, "estado_preparacion"] = "EXCLUIDA_CRONOGRAMA"
    eligible = set(schedule.index) - invalid_ids - future_ids - gaps
    c.loc[c.id_credito.isin(eligible), "estado_preparacion"] = "ETIQUETA_SIMULADA"
    if not eligible:
        raise ValueError("No quedan creditos con cuotas compatibles para el escenario.")
    qe = qm.loc[qm.id_credito.isin(eligible)].copy()
    ce = c.loc[c.id_credito.isin(eligible), ["id_credito", "id_cliente", "fecha_desembolso",
                                                "fecha_fin_horizonte"]].copy()
    ce["numero_cuotas"] = ce.id_credito.map(schedule["size"]).astype(int)
    ce["cobertura_completa"] = True  # cobertura declarada del escenario, no observada
    ce["fecha_fin_observacion"] = ce.fecha_fin_horizonte
    labels, label_report = reconstruct_default12m(ce, qe, cutoff)
    if labels.default_12m_candidato.isna().any():
        raise ValueError("La simulacion produjo etiquetas nulas entre elegibles.")
    c = c.merge(labels[["id_credito", "default_12m_candidato"]], on="id_credito",
                how="left", validate="one_to_one")

    # Factores disponibles antes de la evaluacion en este escenario.
    c = c.merge(people, on="id_cliente", how="left", validate="many_to_one")
    c.loc[c.estado_preparacion.eq("ETIQUETA_SIMULADA") & c.tipo_documento.ne("RUC10"),
          "estado_preparacion"] = "EXCLUIDA_SEGMENTO"
    birthday_passed = (c.fecha_evaluacion.dt.month.gt(c.fecha_nacimiento.dt.month) |
                       (c.fecha_evaluacion.dt.month.eq(c.fecha_nacimiento.dt.month) &
                        c.fecha_evaluacion.dt.day.ge(c.fecha_nacimiento.dt.day)))
    c["edad"] = c.fecha_evaluacion.dt.year - c.fecha_nacimiento.dt.year - (~birthday_passed).astype(int)
    c.loc[c.estado_preparacion.eq("ETIQUETA_SIMULADA") & ~c.edad.between(18, 85),
          "estado_preparacion"] = "EXCLUIDA_EDAD"

    # Un credito previo es otro desembolso anterior al dia de evaluacion.
    prior = c[["id_credito", "id_cliente", "fecha_evaluacion"]].merge(
        c[["id_cliente", "id_credito", "fecha_desembolso"]], on="id_cliente",
        suffixes=("", "_previo"))
    prior = prior.loc[prior.fecha_desembolso.lt(prior.fecha_evaluacion)]
    n_prior = prior.groupby("id_credito").size()
    c["n_creditos_previos"] = c.id_credito.map(n_prior).fillna(0).astype(int)
    h = h.merge(credits[["id_credito", "id_cliente"]], on="id_credito", validate="many_to_one")
    before = c[["id_credito", "id_cliente", "fecha_evaluacion"]].merge(
        h[["id_cliente", "fecha_proceso", "dias_mora"]], on="id_cliente", how="left")
    prior_window = (before.fecha_proceso.lt(before.fecha_evaluacion) &
                    before.fecha_proceso.ge(before.fecha_evaluacion - pd.DateOffset(months=12)))
    max_prior = before.loc[prior_window].groupby("id_credito").dias_mora.max()
    c["max_dias_atraso_12m"] = c.id_credito.map(max_prior).fillna(0).astype(int)
    c["monto_solicitado"] = c.monto_desembolsado  # proxy explicito del escenario
    c["tasa_interes_anual"] = c.tea
    numeric_valid = (c.monto_solicitado.gt(0) & c.plazo_meses.gt(0) &
                     c.tasa_interes_anual.between(0, 120))
    c.loc[c.estado_preparacion.eq("ETIQUETA_SIMULADA") & ~numeric_valid,
          "estado_preparacion"] = "EXCLUIDA_TERMINOS"

    ready = c.loc[c.estado_preparacion.eq("ETIQUETA_SIMULADA")].copy()
    counts = ready.default_12m_candidato.value_counts().to_dict()
    if len(counts) != 2 or min(counts.values()) < minimum_per_class:
        raise ValueError(f"El escenario no contiene al menos {minimum_per_class} casos de cada clase.")
    ready["default_12m"] = ready.default_12m_candidato.astype(int)
    # ID seudonimos; no persistir identificadores originales ni documentos.
    c["credito_id"] = pseudonymize_series(c.id_credito)
    c["cliente_id"] = pseudonymize_series(c.id_cliente)
    ready["credito_id"] = pseudonymize_series(ready.id_credito)
    ready["cliente_id"] = pseudonymize_series(ready.id_cliente)
    qe["credito_id"] = pseudonymize_series(qe.id_credito)
    cohort = c[["credito_id", "cliente_id", "fecha_evaluacion", "fecha_desembolso",
                "fecha_fin_horizonte", "estado_preparacion", "default_12m_candidato"]].copy()
    events = qe[["credito_id", "numero_cuota", "fecha_vencimiento", "fecha_ejecucion_cargo",
                 "monto_programado", "monto_pagado", "estado_escenario"]].copy()
    dataset = ready[["credito_id", "cliente_id", "fecha_evaluacion", "fecha_desembolso",
                     *FEATURES, "default_12m"]].copy()
    report = {
        "version_escenario": SCENARIO_VERSION, "corte": cutoff,
        "fuente": "ZIP_FIJO_CASO_SINTETICO", "semilla": None,
        "determinista": True, "creditos_fuente": len(c), "cuotas_fuente": len(q),
        "creditos_maduros_calendario": int(mature.sum()),
        "creditos_horizonte_incompleto": int((~mature).sum()),
        "fecha_pago_fuente_distinta_de_vencimiento_en_horizonte": source_mismatch,
        "revision_fechas_discrepantes": "PENDIENTE; la normalizacion del escenario es provisional",
        "estados_preparacion": {str(k): int(v) for k, v in c.estado_preparacion.value_counts().items()},
        "clases_dataset": {str(k): int(v) for k, v in counts.items()},
        "filas_dataset": len(dataset), "eventos_simulados": len(events),
        "factores": FEATURES,
        "datos_sbs_utilizados": False,
        "supuestos": [
            "Fecha de evaluacion simulada = dia anterior al desembolso.",
            "Monto solicitado simulado = monto desembolsado; no es solicitud observada.",
            "TEA se trata como oferta conocida al evaluar; supuesto del escenario.",
            "PAG con pago completo: ejecucion simulada = vencimiento + dias_mora de cuota.",
            "VEN sin pago: obligacion impaga simulada; PAR/PEN dentro del horizonte se excluyen.",
            "fecha_pago original no acredita cargo; el escenario usa fecha_vencimiento canonica.",
            "Cobertura hasta aniversario declarada por el escenario; no observada en la empresa.",
            "Historial previo usa solo cortes registrados antes de evaluar; ausencia se codifica 0 observado.",
        ],
        "regla_target": label_report["regla"],
        "datos_preparados_para_experimento": True,
        "uso_entrenamiento_habilitado": False,
        "hu04_hu06_reejecutadas": False,
        "aceptacion_formal": False,
        "limitacion": "Las etiquetas y metricas futuras describen este escenario, no clientes reales.",
    }
    return cohort, events, dataset, report


def execute(source_zip: Path, output_root: Path, cutoff: str) -> dict:
    if not os.environ.get("RISK_PSEUDO_SALT"):
        raise ValueError("Defina RISK_PSEUDO_SALT para seudonimizar las salidas.")
    if cutoff != "2026-08-31":
        raise ValueError("La version 1 del escenario requiere el corte fijo 2026-08-31.")
    source_hash = sha256_file(source_zip)
    if source_hash != EXPECTED_ZIP_SHA256:
        raise ValueError("El ZIP no coincide con la fuente fija versionada para este escenario.")
    with ZipFile(source_zip) as archive:
        frames = {name: pd.read_csv(archive.open(name), usecols=columns)
                  for name, columns in SOURCE_COLUMNS.items()}
    cohort, events, dataset, report = prepare_frames(
        frames["credito.csv"], frames["cuota.csv"], frames["cliente.csv"],
        frames["historial_mora.csv"], cutoff)
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
    output = output_root / f"{stamp}_escenario_fijo_v1"
    output.mkdir(parents=True, exist_ok=False)
    report["sha256_zip_fuente"] = source_hash
    report["fecha_utc"] = datetime.now(timezone.utc).isoformat()
    report["directorio"] = str(output.resolve())
    for name, frame in [("cohorte_simulada", cohort), ("eventos_cobro_simulados", events),
                        ("dataset_entrenamiento_simulado", dataset)]:
        path = output / f"{name}.parquet"
        frame.to_parquet(path, index=False)
        write_manifest(path, {"version_escenario": SCENARIO_VERSION,
                              "filas": len(frame), "fecha_utc": report["fecha_utc"]})
    (output / "preparacion.json").write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    return report


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-zip", type=Path, required=True)
    parser.add_argument("--cutoff", default="2026-08-31")
    parser.add_argument("--output-root", type=Path, default=Path("data/derived/simulacion_fija"))
    args = parser.parse_args(argv)
    try:
        print(json.dumps(execute(args.source_zip, args.output_root, args.cutoff),
                         indent=2, ensure_ascii=False))
    except (OSError, KeyError, ValueError) as exc:
        parser.exit(2, f"Error preparando simulacion: {exc}\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
