"""Controles de la auditoría, sin credenciales ni conexión SQL real."""
import json
from types import SimpleNamespace

import pytest

from database.connection import DatabaseConnectionError
from scripts import audit_phase2_database as audit


def observations(events, source_events=None):
    return {
        "eventos_12m": events,
        "eventos_90d": source_events or [],
        "cobertura_fact": [{"sin_historial": 8}],
        "temporalidad": [{"despues_desembolso": 10}],
        "adaptacion_12m": [{"creditos_candidatos": 10, "horizonte_calendario_completo": 8,
                            "excluir_horizonte_calendario_incompleto": 2,
                            "positivos_observados_maduros": 3,
                            "maduros_sin_evento_observado_no_equivale_0": 5}],
    }


def test_distinguishes_thesis_target_from_declared_source_target():
    result = audit.summarize(observations([
        {"target_incumplimiento": 0, "con_atraso_30_observado_12m": 3},
        {"target_incumplimiento": 1, "con_atraso_30_observado_12m": 7},
    ]))
    assert result["estado_objetivo"] == "DEFINICIONES_DISTINTAS_90D_Y_12M"
    assert result["filas_etiqueta_0_con_evento_30_dias_en_12m"] == 3
    assert result["objetivo_default_12m_validado"] is False
    assert result["estado_etiqueta_fuente"] == "RECONSTRUCCION_COMPLETA_PENDIENTE"
    assert result["filas_etiqueta_0_con_evento_1_dia_en_90d"] == 0
    assert result["objetivo_estudio_confirmado"]["umbral_atraso_dias"] == 30
    assert result["adaptacion_12m"]["negativos_acreditados_por_esta_auditoria"] == 0


@pytest.mark.parametrize("events", [[], [
    {"target_incumplimiento": 0, "con_atraso_30_observado_12m": 0},
    {"target_incumplimiento": 1, "con_atraso_30_observado_12m": 0},
]])
def test_no_observed_event_does_not_validate_negatives_or_empty_source(events):
    result = audit.summarize(observations(events))
    assert result["estado_objetivo"] == "DEFINICIONES_DISTINTAS_90D_Y_12M"
    assert result["objetivo_fuente_90d_validado"] is False
    assert result["objetivo_default_12m_validado"] is False
    assert result["contrato_definitivo_validado"] is False


def test_flags_source_discrepancies_only_in_source_window():
    result = audit.summarize(observations([], [
        {"target_incumplimiento": 0, "con_atraso_1_observado_90d": 2},
        {"target_incumplimiento": 1, "con_atraso_1_observado_90d": 5},
    ]))
    assert result["estado_etiqueta_fuente"] == "DISCREPANCIAS_CON_HISTORIAL_OBSERVADO"
    assert result["filas_etiqueta_0_con_evento_1_dia_en_90d"] == 2
    assert result["objetivo_fuente_90d_validado"] is False


def test_parameter_provenance_preserves_official_as_declared_not_verified():
    result = audit.parameters_provenance(audit.DEFAULT_PARAMETERS)
    assert result["sha256"] == "8dcfe0db160c63ace798c5bf8a8f387fc4aada8a3a6a69a417ea6be1a8500395"
    assert result["tipos_declarados"] == {"OFICIAL": 6, "REGLA_PROYECTO": 3, "SUPUESTO_CALIBRADO": 3}
    assert result["clasificacion_oficial_no_implica_validacion"] is True


@pytest.mark.parametrize("content", ["parametro,valor\na,1\n",
    "parametro,valor,unidad,periodo,tipo,fuente_url,nota\na,1\n"])
def test_parameter_provenance_rejects_missing_schema_or_incomplete_row(tmp_path, content):
    path = tmp_path / "parametros.csv"
    path.write_text(content, encoding="utf-8")
    with pytest.raises(ValueError):
        audit.parameters_provenance(path)


@pytest.mark.parametrize("failure", ["execute", "read", None])
def test_query_always_disposes_reader_and_command(failure):
    state = {"command_closed": False, "reader_closed": False, "row": -1}

    def read():
        if failure == "read":
            raise RuntimeError("Fallo de lectura")
        state["row"] += 1
        return state["row"] < 1

    reader = SimpleNamespace(
        Read=read, FieldCount=2, GetName=lambda i: ["filas", "fecha"][i],
        IsDBNull=lambda i: i == 1, GetValue=lambda i: 10,
        Dispose=lambda: state.update(reader_closed=True),
    )

    def execute():
        if failure == "execute":
            raise RuntimeError("Fallo de consulta")
        return reader

    command = SimpleNamespace(ExecuteReader=execute,
                              Dispose=lambda: state.update(command_closed=True))
    connection = SimpleNamespace(CreateCommand=lambda: command)
    if failure:
        with pytest.raises(RuntimeError):
            audit.read_query(connection, "SELECT COUNT_BIG(*) filas", 10)
    else:
        assert audit.read_query(connection, "SELECT COUNT_BIG(*) filas", 10) == [
            {"filas": 10, "fecha": None}]
    assert state["command_closed"]
    assert state["reader_closed"] == (failure != "execute")


def test_connection_error_exposes_only_safe_code_and_no_success_file(tmp_path, monkeypatch, capsys):
    def unavailable(*args):
        raise DatabaseConnectionError("DB_UNREACHABLE", "detalle privado del proveedor")

    monkeypatch.setattr(audit, "audit", unavailable)
    assert audit.main(["--output-root", str(tmp_path)]) == 1
    captured = capsys.readouterr()
    assert not captured.out
    assert json.loads(captured.err) == {"estado_ejecucion": "ERROR", "codigo": "DB_UNREACHABLE"}
    assert not list(tmp_path.iterdir())
