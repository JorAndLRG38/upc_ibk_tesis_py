"""Fronteras temporales y calidad de la reconstrucción candidata; no consulta BD."""
import pandas as pd
import pytest
from pathlib import Path
from zipfile import ZipFile

from scripts.reconstruct_default12m import execute, main
from training.labeling import LabelValidationError, reconstruct_default12m
from training.security import verify_manifest


def frames(disbursement="2024-01-01", due="2024-02-01", delay=0, amount=100):
    credits = pd.DataFrame([{"id_credito": 1, "id_cliente": 11, "numero_cuotas": 1,
                             "fecha_desembolso": disbursement, "cobertura_completa": True,
                             "fecha_fin_observacion": str((pd.Timestamp(disbursement)+pd.DateOffset(months=12)).date())}])
    installments = pd.DataFrame([{"id_cuota": 1, "id_credito": 1, "numero_cuota": 1,
        "fecha_vencimiento": due, "fecha_pago": due,
        "fecha_ejecucion_cargo": str((pd.Timestamp(due)+pd.Timedelta(days=delay)).date()) if amount else None,
        "cargo_no_ejecutado_confirmado": amount == 0,
        "monto_programado": 100, "monto_pagado": amount}])
    return credits, installments


@pytest.mark.parametrize("delay,expected", [(0, 0), (29, 0), (30, 1), (31, 1)])
def test_paid_at_day_30_reaches_threshold(delay, expected):
    result, report = reconstruct_default12m(*frames(delay=delay), cutoff="2025-01-01")
    assert result.default_12m_candidato.iloc[0] == expected
    assert not report["objetivo_default_12m_validado"]
    assert not result.uso_entrenamiento_habilitado.any()
    assert "default_12m" not in result


def test_partial_payment_requires_manual_review():
    result, _ = reconstruct_default12m(*frames(delay=5, amount=40), cutoff="2025-01-01")
    assert pd.isna(result.default_12m_candidato.iloc[0])
    assert result.pago_parcial.iloc[0]
    assert result.estado_etiqueta.iloc[0] == "REVISION_MANUAL_INCONSISTENCIA"


def test_unpaid_installment_reaches_threshold_before_cutoff():
    result, _ = reconstruct_default12m(*frames(amount=0), cutoff="2025-01-01")
    assert result.default_12m_candidato.iloc[0] == 1


def test_late_payment_outside_first_year_does_not_define_target():
    result, _ = reconstruct_default12m(*frames(due="2024-12-15", delay=62), cutoff="2025-03-01")
    assert result.default_12m_candidato.iloc[0] == 0


@pytest.mark.parametrize("due,expected", [("2025-01-29", 1), ("2025-01-30", 0)])
def test_calendar_anniversary_in_leap_year(due, expected):
    result, _ = reconstruct_default12m(*frames(disbursement="2024-02-29", due=due, amount=0),
                                       cutoff="2025-03-31")
    assert result.fecha_fin_horizonte.iloc[0] == pd.Timestamp("2025-02-28")
    assert result.default_12m_candidato.iloc[0] == expected


def test_incomplete_horizon_is_null_even_after_observed_positive():
    result, report = reconstruct_default12m(*frames(delay=30), cutoff="2024-10-01")
    assert result.evento_30_en_12m.iloc[0]
    assert pd.isna(result.default_12m_candidato.iloc[0])
    assert report["excluidos_horizonte_incompleto"] == 1


@pytest.mark.parametrize("problem", ["schedule", "overpaid", "future_payment",
                                     "orphan", "duplicate", "invalid_date"])
def test_inconsistent_sources_do_not_produce_labels(problem):
    c, q = frames()
    if problem == "schedule": c.loc[0, "numero_cuotas"] = 2
    if problem == "overpaid": q.loc[0, "monto_pagado"] = 101
    if problem == "future_payment": q.loc[0, "fecha_ejecucion_cargo"] = "2026-01-01"
    if problem == "orphan": q.loc[0, "id_credito"] = 2
    if problem == "duplicate": q = pd.concat([q, q], ignore_index=True)
    if problem == "invalid_date": q.loc[0, "fecha_ejecucion_cargo"] = "no-fecha"
    with pytest.raises(LabelValidationError):
        reconstruct_default12m(c, q, cutoff="2025-01-01")


def test_reconstruction_is_deterministic_and_preserves_source():
    c, q = frames(delay=30)
    original = q.copy(deep=True)
    first, r1 = reconstruct_default12m(c, q, cutoff="2025-01-01")
    second, r2 = reconstruct_default12m(c, q, cutoff="2025-01-01")
    pd.testing.assert_frame_equal(first, second)
    pd.testing.assert_frame_equal(q, original)
    assert r1 == r2


def test_zip_execution_exports_only_pseudonyms_and_reproducible_candidates(tmp_path, monkeypatch):
    c, q = frames(delay=30)
    archive = tmp_path / "source.zip"
    with ZipFile(archive, "w") as z:
        z.writestr("credito.csv", c.to_csv(index=False))
        z.writestr("cuota.csv", q.to_csv(index=False))
    monkeypatch.setenv("RISK_PSEUDO_SALT", "solo-test-sintetico")
    first = execute(archive, tmp_path / "out", "2025-01-01")
    second = execute(archive, tmp_path / "out", "2025-01-01")
    assert first["huella_salida_logica"] == second["huella_salida_logica"]
    output = Path(first["directorio"]) / "default_12m_candidatos.parquet"
    result = pd.read_parquet(output)
    assert result.id_credito.iloc[0] != "1"
    assert result.id_cliente.iloc[0] != "11"
    assert len(result.id_credito.iloc[0]) == 16
    assert verify_manifest(output)
    assert not first["uso_entrenamiento_habilitado"]


def test_missing_source_does_not_create_success_artifact(tmp_path, capsys):
    destination = tmp_path / "out"
    assert main(["--source-dir", str(tmp_path / "missing"), "--output-root", str(destination)]) == 2
    assert not destination.exists()
    assert not capsys.readouterr().out


def test_scheduled_date_and_amount_do_not_prove_payment():
    c, q = frames(delay=0)
    q = q.drop(columns=["fecha_ejecucion_cargo", "cargo_no_ejecutado_confirmado"])
    result, _ = reconstruct_default12m(c, q, cutoff="2025-01-01")
    assert result.default_12m_candidato.isna().all()


def test_negative_requires_declared_observation_coverage():
    c, q = frames()
    c = c.drop(columns=["cobertura_completa", "fecha_fin_observacion"])
    result, _ = reconstruct_default12m(c, q, cutoff="2025-01-01")
    assert result.default_12m_candidato.isna().all()


def test_conflicting_scheduled_dates_require_review():
    c, q = frames(delay=30)
    q.loc[0, "fecha_pago"] = "2024-02-02"
    result, _ = reconstruct_default12m(c, q, cutoff="2025-01-01")
    assert result.default_12m_candidato.isna().all()
