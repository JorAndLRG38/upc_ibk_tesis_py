"""Controles de los supuestos de la capa derivada; no ejecuta HU04-HU06."""
from __future__ import annotations

import pandas as pd
import pytest

from scripts.prepare_fixed_source_simulation import execute, prepare_frames


def source_frames():
    c = pd.DataFrame([
        {"id_credito": 1, "id_cliente": 11, "numero_cuotas": 1,
         "fecha_desembolso": "2023-01-01", "monto_desembolsado": 1000,
         "plazo_meses": 12, "tea": 30},
        {"id_credito": 2, "id_cliente": 11, "numero_cuotas": 1,
         "fecha_desembolso": "2024-06-01", "monto_desembolsado": 2000,
         "plazo_meses": 12, "tea": 35},
        {"id_credito": 3, "id_cliente": 12, "numero_cuotas": 1,
         "fecha_desembolso": "2024-07-01", "monto_desembolsado": 3000,
         "plazo_meses": 12, "tea": 40},
        {"id_credito": 4, "id_cliente": 13, "numero_cuotas": 1,
         "fecha_desembolso": "2025-06-01", "monto_desembolsado": 4000,
         "plazo_meses": 12, "tea": 42},
    ])
    q = pd.DataFrame([
        {"id_cuota": 1, "id_credito": 1, "numero_cuota": 1,
         "fecha_vencimiento": "2023-02-01", "fecha_pago": "2023-02-01",
         "monto_programado": 100, "monto_pagado": 100, "dias_mora": 0,
         "id_estado_cuota": 2},
        {"id_cuota": 2, "id_credito": 2, "numero_cuota": 1,
         "fecha_vencimiento": "2024-07-01", "fecha_pago": "2024-07-03",
         "monto_programado": 100, "monto_pagado": 100, "dias_mora": 30,
         "id_estado_cuota": 2},
        {"id_cuota": 3, "id_credito": 3, "numero_cuota": 1,
         "fecha_vencimiento": "2024-08-01", "fecha_pago": None,
         "monto_programado": 100, "monto_pagado": 40, "dias_mora": 10,
         "id_estado_cuota": 4},
        {"id_cuota": 4, "id_credito": 4, "numero_cuota": 1,
         "fecha_vencimiento": "2025-07-01", "fecha_pago": "2025-07-01",
         "monto_programado": 100, "monto_pagado": 100, "dias_mora": 0,
         "id_estado_cuota": 2},
    ])
    people = pd.DataFrame([
        {"id_cliente": 11, "tipo_documento": "RUC10", "fecha_nacimiento": "1985-01-01"},
        {"id_cliente": 12, "tipo_documento": "RUC10", "fecha_nacimiento": "1980-01-01"},
        {"id_cliente": 13, "tipo_documento": "RUC10", "fecha_nacimiento": "1990-01-01"},
    ])
    h = pd.DataFrame([
        {"id_credito": 1, "fecha_proceso": "2024-05-01", "dias_mora": 12},
        {"id_credito": 1, "fecha_proceso": "2024-06-02", "dias_mora": 60},
    ])
    return c, q, people, h


def test_preparation_uses_only_mature_compatible_cases_and_prior_history(monkeypatch):
    monkeypatch.setenv("RISK_PSEUDO_SALT", "prueba-simulacion-fija")
    frames = source_frames()
    originals = [x.copy(deep=True) for x in frames]
    cohort, events, dataset, report = prepare_frames(*frames, "2025-12-31", 1)
    assert report["clases_dataset"] == {"0": 1, "1": 1}
    assert report["fecha_pago_fuente_distinta_de_vencimiento_en_horizonte"] == 1
    assert report["revision_fechas_discrepantes"].startswith("PENDIENTE")
    assert report["datos_sbs_utilizados"] is False
    assert set(dataset.default_12m) == {0, 1}
    assert dataset.loc[dataset.default_12m.eq(1), "max_dias_atraso_12m"].iloc[0] == 12
    assert dataset.loc[dataset.default_12m.eq(1), "n_creditos_previos"].iloc[0] == 1
    assert all(dataset.fecha_evaluacion.lt(dataset.fecha_desembolso))
    assert events.fecha_ejecucion_cargo.max() == pd.Timestamp("2024-07-31")
    assert cohort.estado_preparacion.value_counts()["EXCLUIDA_CUOTA_INCOMPATIBLE"] == 1
    assert cohort.estado_preparacion.value_counts()["EXCLUIDA_HORIZONTE"] == 1
    assert "id_cliente" not in dataset and "id_credito" not in dataset
    assert all(dataset.cliente_id.str.len().eq(16))
    for actual, original in zip(frames, originals):
        pd.testing.assert_frame_equal(actual, original)


def test_day_29_does_not_become_positive(monkeypatch):
    monkeypatch.setenv("RISK_PSEUDO_SALT", "prueba-simulacion-fija")
    c, q, people, h = source_frames()
    q.loc[q.id_credito.eq(2), "dias_mora"] = 29
    with pytest.raises(ValueError, match="cada clase"):
        prepare_frames(c, q, people, h, "2025-12-31", 1)


def test_overdue_unpaid_installment_is_positive_in_scenario(monkeypatch):
    monkeypatch.setenv("RISK_PSEUDO_SALT", "prueba-simulacion-fija")
    c, q, people, h = source_frames()
    q.loc[q.id_credito.eq(2), ["id_estado_cuota", "monto_pagado", "dias_mora"]] = [3, 0, 35]
    _, events, dataset, _ = prepare_frames(c, q, people, h, "2025-12-31", 1)
    assert dataset.default_12m.value_counts().to_dict() == {0: 1, 1: 1}
    unpaid = events.loc[events.estado_escenario.eq("IMPAGO_SIMULADO")]
    assert len(unpaid) == 1 and unpaid.fecha_ejecucion_cargo.isna().all()


def test_fixed_source_hash_is_required_before_output(tmp_path, monkeypatch):
    monkeypatch.setenv("RISK_PSEUDO_SALT", "prueba-simulacion-fija")
    source = tmp_path / "otro.zip"
    source.write_bytes(b"no es la fuente fija")
    with pytest.raises(ValueError, match="fuente fija"):
        execute(source, tmp_path / "out", "2026-08-31")
    assert not (tmp_path / "out").exists()
