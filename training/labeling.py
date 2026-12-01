"""Reconstrucción candidata de default_12m desde cronogramas y pagos al corte.

Regla 2.0: fecha_pago es vencimiento, nunca cancelación. Solo una fecha de
ejecución explícita o un estado no ejecutado confirmado sustenta el evento.
"""
from __future__ import annotations

import numpy as np
import pandas as pd


class LabelValidationError(ValueError):
    pass


def _dates(series: pd.Series, nullable: bool = False) -> pd.Series:
    parsed = pd.to_datetime(series, errors="coerce")
    supplied = series.notna() & series.astype(str).str.strip().ne("")
    if (parsed.isna() & supplied).any() or (not nullable and parsed.isna().any()):
        raise LabelValidationError("Fechas ausentes o no convertibles en campos requeridos.")
    if parsed.dt.tz is not None or (parsed.notna() & parsed.ne(parsed.dt.normalize())).any():
        raise LabelValidationError("Se requieren fechas sin zona horaria ni componente de hora.")
    return parsed


def reconstruct_default12m(credits: pd.DataFrame, installments: pd.DataFrame,
                          cutoff: str = "2026-08-31") -> tuple[pd.DataFrame, dict]:
    """Devuelve candidatos; nunca acredita automáticamente negativos ni habilita ML.

    Con horizonte completo, existe evento cuando una cuota alcanza 30 días
    impaga dentro de (desembolso, desembolso+12 meses]. Pago total al día 30
    cuenta como evento. Los parciales se derivan a revisión manual.
    Nunca se interpreta fecha_pago como fecha de cancelación efectiva.
    """
    credit_cols = ["id_credito", "id_cliente", "numero_cuotas", "fecha_desembolso"]
    installment_cols = ["id_cuota", "id_credito", "numero_cuota", "fecha_vencimiento",
                        "fecha_pago", "monto_programado", "monto_pagado"]
    if not set(credit_cols) <= set(credits) or not set(installment_cols) <= set(installments):
        raise LabelValidationError("Faltan columnas para reconstruir el objetivo.")
    c = credits[credit_cols + [n for n in ["cobertura_completa", "fecha_fin_observacion"] if n in credits]].copy()
    q = installments[installment_cols + [n for n in ["fecha_ejecucion_cargo", "cargo_no_ejecutado_confirmado"] if n in installments]].copy()
    if c.empty or q.empty:
        raise LabelValidationError("La fuente de créditos/cuotas está vacía.")
    if c[["id_credito", "id_cliente"]].isna().any().any() or c.id_credito.duplicated().any():
        raise LabelValidationError("Identificadores de crédito/cliente ausentes o créditos duplicados.")
    if q[["id_cuota", "id_credito"]].isna().any().any() or q.id_cuota.duplicated().any():
        raise LabelValidationError("Identificadores de cuota ausentes o duplicados.")
    if not q.id_credito.isin(c.id_credito).all():
        raise LabelValidationError("Existen cuotas sin crédito en la fuente.")
    for frame, column in [(c, "numero_cuotas"), (q, "numero_cuota")]:
        number = pd.to_numeric(frame[column], errors="coerce")
        if number.isna().any() or (~np.isfinite(number)).any() or (number < 1).any() or (number % 1 != 0).any():
            raise LabelValidationError("Números de cuota/cantidad inválidos.")
        frame[column] = number.astype("int64")
    if q.duplicated(["id_credito", "numero_cuota"]).any():
        raise LabelValidationError("Hay cuotas repetidas en un cronograma.")
    schedules = q.groupby("id_credito").numero_cuota.agg(["size", "min", "max"])
    control = c.set_index("id_credito").join(schedules)
    if (control["size"].ne(control.numero_cuotas) | control["min"].ne(1)
            | control["max"].ne(control.numero_cuotas)).any():
        raise LabelValidationError("El cronograma no está completo o no es consecutivo.")
    cut = pd.Timestamp(cutoff)
    if pd.isna(cut) or cut.tz is not None or cut != cut.normalize():
        raise LabelValidationError("Corte inválido; use una fecha sin hora.")
    c["fecha_desembolso"] = _dates(c.fecha_desembolso)
    q["fecha_vencimiento"] = _dates(q.fecha_vencimiento)
    scheduled = _dates(q.fecha_pago, nullable=True)
    q["inconsistencia_fecha_programada"] = scheduled.notna() & scheduled.ne(q.fecha_vencimiento)
    q["fecha_pago"] = (_dates(q.fecha_ejecucion_cargo, nullable=True)
                       if "fecha_ejecucion_cargo" in q else pd.NaT)
    if c.fecha_desembolso.gt(cut).any():
        raise LabelValidationError("Hay desembolsos posteriores al corte.")
    for column in ["monto_programado", "monto_pagado"]:
        amounts = pd.to_numeric(q[column], errors="coerce")
        if amounts.isna().any() or (~np.isfinite(amounts)).any():
            raise LabelValidationError("Montos ausentes o inválidos.")
        cents = (amounts * 100).round()
        if ((amounts * 100 - cents).abs() > 0.00001).any():
            raise LabelValidationError("Los montos deben tener precisión de centavos.")
        q[column] = cents.astype("int64")
    if (q.monto_programado.le(0) | q.monto_pagado.lt(0)
            | q.monto_pagado.gt(q.monto_programado)).any():
        raise LabelValidationError("Montos no positivos, negativos o sobrepagos sin explicar.")
    if (q.fecha_pago.notna() & q.monto_pagado.le(0)).any() or q.fecha_pago.gt(cut).any():
        raise LabelValidationError("Fechas de pago inconsistentes con monto o corte.")
    c["fecha_fin_horizonte"] = c.fecha_desembolso + pd.DateOffset(months=12)
    q = q.merge(c[["id_credito", "fecha_desembolso", "fecha_fin_horizonte"]],
                on="id_credito", validate="many_to_one")
    if (q.fecha_vencimiento.le(q.fecha_desembolso) | q.fecha_pago.lt(q.fecha_desembolso)).any():
        raise LabelValidationError("Vencimientos o pagos anteriores al desembolso.")
    ordered = q.sort_values(["id_credito", "numero_cuota"])
    if ordered.groupby("id_credito").fecha_vencimiento.diff().le(pd.Timedelta(0)).any():
        raise LabelValidationError("Los vencimientos no son estrictamente crecientes.")
    event_date = q.fecha_vencimiento + pd.Timedelta(days=30)
    fully_paid = q.monto_pagado.eq(q.monto_programado)
    q["pago_parcial"] = q.monto_pagado.gt(0) & ~fully_paid
    no_charge = q.get("cargo_no_ejecutado_confirmado", pd.Series(False, index=q.index))
    if not no_charge.isin([True, False]).all():
        raise LabelValidationError("El estado no ejecutado debe ser booleano explícito.")
    if (no_charge & (q.fecha_pago.notna() | q.monto_pagado.ne(0))).any():
        raise LabelValidationError("Cargo declarado no ejecutado con cobro registrado.")
    q["evidencia_faltante"] = ~(fully_paid & q.fecha_pago.notna() | no_charge)
    q["evento_30_en_12m"] = (event_date.le(q.fecha_fin_horizonte) & event_date.le(cut)
                             & ((fully_paid & q.fecha_pago.ge(event_date)) | no_charge))
    events = q.groupby("id_credito")[["evento_30_en_12m", "pago_parcial",
        "inconsistencia_fecha_programada", "evidencia_faltante"]].any()
    result = c.merge(events, on="id_credito", validate="one_to_one")
    result["fecha_corte"] = cut
    result["horizonte_calendario_completo"] = result.fecha_fin_horizonte.le(cut)
    coverage = result.get("cobertura_completa", pd.Series(False, index=result.index))
    if not coverage.isin([True, False]).all():
        raise LabelValidationError("Cobertura requiere booleanos explícitos.")
    if "fecha_fin_observacion" in result:
        observed = _dates(result.fecha_fin_observacion, nullable=True)
        coverage = coverage & observed.ge(result.fecha_fin_horizonte) & observed.le(cut)
    else:
        coverage = pd.Series(False, index=result.index)
    consistent = ~result.pago_parcial & ~result.inconsistencia_fecha_programada
    eligible = result.horizonte_calendario_completo & consistent
    result["default_12m_candidato"] = pd.Series(pd.NA, index=result.index, dtype="Int64")
    result.loc[eligible & result.evento_30_en_12m, "default_12m_candidato"] = 1
    result.loc[eligible & ~result.evento_30_en_12m & coverage & ~result.evidencia_faltante,
               "default_12m_candidato"] = 0
    result["cobertura_completa_acreditada"] = coverage
    result["estado_etiqueta"] = "PENDIENTE_EVIDENCIA"
    result.loc[~consistent, "estado_etiqueta"] = "REVISION_MANUAL_INCONSISTENCIA"
    result.loc[~result.horizonte_calendario_completo, "estado_etiqueta"] = "EXCLUIDA_HORIZONTE"
    result.loc[result.default_12m_candidato.notna(), "estado_etiqueta"] = "CANDIDATA_CON_EVIDENCIA"
    result["uso_entrenamiento_habilitado"] = False
    report = {
        "creditos": len(c), "cuotas": len(q),
        "horizonte_calendario_completo": int(result.horizonte_calendario_completo.sum()),
        "excluidos_horizonte_incompleto": int((~result.horizonte_calendario_completo).sum()),
        "clases_candidatas": {str(k): int(v) for k, v in result.default_12m_candidato.value_counts().items()},
        "etiquetas_candidatas_nulas": int(result.default_12m_candidato.isna().sum()),
        "creditos_con_pagos_parciales": int(result.pago_parcial.sum()),
        "creditos_fecha_programada_inconsistente": int(result.inconsistencia_fecha_programada.sum()),
        "creditos_sin_evidencia_completa_cargos": int(result.evidencia_faltante.sum()),
        "version_regla_target": "2.0.0",
        "corte": cut.strftime("%Y-%m-%d"),
        "objetivo_default_12m_validado": False,
        "uso_entrenamiento_habilitado": False,
        "supuestos_pendientes_de_validar": [
            "La evidencia de ejecución debe provenir de cobros efectivos; fecha_pago solo es vencimiento.",
            "Cobertura completa requiere fecha_fin_observacion y justificación del seguimiento.",
            "Parciales, excepciones y sustituciones no resueltas requieren revisión manual.",
        ],
        "regla": "Evento al alcanzar 30 días desde vencimiento dentro de los primeros 12 meses calendario; pago total al día 30 cuenta.",
        "limitacion": "Los candidatos v1 quedan retirados; ningún importe ni fecha programada acredita ejecución.",
    }
    return result.drop(columns="numero_cuotas"), report
