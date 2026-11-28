"""Reconstrucción candidata de default_12m desde cronogramas y pagos al corte.

No reemplaza el generador original. La fecha de pago se interpreta como fecha
de cancelación total cuando el monto pagado alcanza el programado. Esa semántica
y la ausencia de reversos deben validarse antes de habilitar entrenamiento.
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
    cuenta como evento. Un saldo parcial al corte no equivale a cancelación.
    Se rechazan cronogramas incompletos y estados inconsistentes.
    """
    credit_cols = ["id_credito", "id_cliente", "numero_cuotas", "fecha_desembolso"]
    installment_cols = ["id_cuota", "id_credito", "numero_cuota", "fecha_vencimiento",
                        "fecha_pago", "monto_programado", "monto_pagado"]
    if not set(credit_cols) <= set(credits) or not set(installment_cols) <= set(installments):
        raise LabelValidationError("Faltan columnas para reconstruir el objetivo.")
    c, q = credits[credit_cols].copy(), installments[installment_cols].copy()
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
    q["fecha_pago"] = _dates(q.fecha_pago, nullable=True)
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
    if (q.monto_pagado.gt(0) != q.fecha_pago.notna()).any() or q.fecha_pago.gt(cut).any():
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
    q["evento_30_en_12m"] = (event_date.le(q.fecha_fin_horizonte) & event_date.le(cut)
                             & (~fully_paid | q.fecha_pago.ge(event_date)))
    q["pago_parcial"] = q.monto_pagado.gt(0) & ~fully_paid
    events = q.groupby("id_credito")[["evento_30_en_12m", "pago_parcial"]].any()
    result = c.merge(events, on="id_credito", validate="one_to_one")
    result["fecha_corte"] = cut
    result["horizonte_calendario_completo"] = result.fecha_fin_horizonte.le(cut)
    result["default_12m_candidato"] = result.evento_30_en_12m.astype("Int64").where(
        result.horizonte_calendario_completo)
    result["uso_entrenamiento_habilitado"] = False
    report = {
        "creditos": len(c), "cuotas": len(q),
        "horizonte_calendario_completo": int(result.horizonte_calendario_completo.sum()),
        "excluidos_horizonte_incompleto": int((~result.horizonte_calendario_completo).sum()),
        "clases_candidatas": {str(k): int(v) for k, v in result.default_12m_candidato.value_counts().items()},
        "etiquetas_candidatas_nulas": int(result.default_12m_candidato.isna().sum()),
        "creditos_con_pagos_parciales": int(result.pago_parcial.sum()),
        "corte": cut.strftime("%Y-%m-%d"),
        "objetivo_default_12m_validado": False,
        "uso_entrenamiento_habilitado": False,
        "supuestos_pendientes_de_validar": [
            "Montos pagados son acumulados al corte; no existen reversos o pagos anulados omitidos.",
            "Con pago total, fecha_pago es la fecha en que se completó la obligación.",
            "Una cuota con saldo parcial al corte no se considera cancelada en su fecha_pago.",
            "Cronograma completo y consecutivo refleja las obligaciones efectivas, sin reprogramaciones omitidas.",
            "Las fechas de pago representan observación hasta el corte declarado, no solo eventos muestreados.",
        ],
        "regla": "Evento al alcanzar 30 días desde vencimiento dentro de los primeros 12 meses calendario; pago total al día 30 cuenta.",
        "limitacion": "Candidatos condicionados a semántica de pagos; no son negativos acreditados por el historial disperso.",
    }
    return result.drop(columns="numero_cuotas"), report
