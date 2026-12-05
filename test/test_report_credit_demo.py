"""Pruebas del reporte y prueba SQL optativa con reversión completa."""
import os
from pathlib import Path

import pytest

from scripts.report_credit_demo import save_report


def test_report_escapes_customer_text(tmp_path):
    path = save_report({"cliente": "<script>cliente</script>",
                        "ingresos": 5000, "calificacion_simulada": 84}, tmp_path)
    html = path.read_text(encoding="utf-8")
    assert "<script>" not in html
    assert "&lt;script&gt;" in html
    assert "84 %" in html
    assert "S/ 5 000,00" in html
    assert "ficticios" in html
    assert "datos académicos" in html
    assert (tmp_path / "reporte.json").is_file()


def test_remaining_installments_are_a_count_and_monthly_payment_is_money(tmp_path):
    path = save_report({"cuotas_totales": 24, "cuotas_pagadas": 6,
                        "cuotas_vigentes": 18,
                        "pago_mensual_obligaciones": 500}, tmp_path)
    html = path.read_text(encoding="utf-8")
    assert "<th>Cuotas vigentes</th><td>18</td>" in html
    assert "<th>Pago mensual de obligaciones vigentes</th><td>S/ 500,00</td>" in html
    assert "<th>Cuotas pagadas</th><td>6</td>" in html


@pytest.mark.skipif(os.environ.get("UPC_TEST_SQL_DEMO") != "1",
                    reason="Integración SQL optativa con transacción revertida")
def test_sql_cases_rollback():
    from config.settings import load_settings
    from database.connection import DatabaseConnection
    from scripts.report_credit_demo import fetch_report

    root = Path(__file__).resolve().parents[1]
    sql = (root / "database/sql/CASOS_PRUEBA_REPORTE_SPRINT2.sql").read_text(encoding="utf-8")
    with DatabaseConnection(load_settings()) as db, db.connection() as connection:
        command = connection.CreateCommand()
        try:
            command.CommandText = "SELECT SCHEMA_ID('demo_rest_s2')"
            original_schema = command.ExecuteScalar()
            transaction = connection.BeginTransaction()
            command.Transaction = transaction
            try:
                command.CommandTimeout = 60
                command.CommandText = sql
                command.ExecuteNonQuery()
                # La segunda carga verifica repetición sin duplicar filas.
                command.ExecuteNonQuery()
                command.CommandText = "SELECT COUNT(*) FROM demo_rest_s2.cliente"
                assert command.ExecuteScalar() == 8
                command.CommandText = "SELECT COUNT(*) FROM demo_rest_s2.solicitud"
                assert command.ExecuteScalar() == 8
                evidence = root / "reports/demo_rest/verificacion_sql"
                for number, score in enumerate([92, 84, 72, 55, 30], 1):
                    dni = f"9900000{number}"
                    report = fetch_report(connection, "DNI", dni, transaction=transaction)
                    ruc_report = fetch_report(connection, "RUC", f"109900000{number}0", transaction=transaction)
                    assert str(report["id_solicitud"]) == str(ruc_report["id_solicitud"])
                    assert float(str(report["calificacion_simulada"])) == score
                    assert report["resultado"] == ("CALIFICA_SIMULADO" if score >= 80 else "NO_CALIFICA_SIMULADO")
                    assert report["plan_mejora"]
                    save_report(report, evidence / dni)
                first = fetch_report(connection, "DNI", "99000001", transaction=transaction)
                assert str(first["mes_financiero"]) == "2026-07-31"
                assert float(str(first["saldo_disponible"])) == 3000
                assert float(str(first["saldo_despues_cuota"])) == 2240
                assert first["cuotas_totales"] == 24
                assert first["cuotas_pagadas"] == 6
                assert first["cuotas_vigentes"] == 18
                assert float(str(first["pago_mensual_obligaciones"])) == 500
                for document, result in [("99000006", "PENDIENTE_INFORMACION"),
                                         ("99000007", "SELECCIONAR_SOLICITUD"),
                                         ("99000008", "SIN_SOLICITUD")]:
                    report = fetch_report(connection, "DNI", document, transaction=transaction)
                    assert report["resultado"] == result
                    assert report["calificacion_simulada"] is None
                    save_report(report, evidence / document)
                chosen = fetch_report(connection, "DNI", "99000007", 107, transaction)
                assert str(chosen["id_solicitud"]) == "107"
                assert chosen["cuotas_vigentes"] == 12
                assert float(str(chosen["pago_mensual_obligaciones"])) == 1000
                assert float(str(chosen["saldo_disponible"])) == 2000
                # Cada umbral selecciona el intervalo correcto, incluidos sus límites.
                for value in [0, 39.99, 40, 64.99, 65, 79.99, 80, 89.99, 90, 100]:
                    command.CommandText = "UPDATE demo_rest_s2.resultado_simulado SET porcentaje=@valor WHERE id_solicitud=101"
                    command.Parameters.Clear()
                    from System import Decimal as NetDecimal
                    from System.Globalization import CultureInfo
                    command.Parameters.AddWithValue("@valor", NetDecimal.Parse(str(value), CultureInfo.InvariantCulture))
                    command.ExecuteNonQuery()
                    report = fetch_report(connection, "DNI", "99000001", transaction=transaction)
                    assert report["resultado"] == ("CALIFICA_SIMULADO" if value >= 80 else "NO_CALIFICA_SIMULADO")
                    beginning = ("Conserva" if value >= 90 else "Mantén" if value >= 80
                                 else "Revisa" if value >= 65 else "Ordena" if value >= 40 else "Prepara")
                    assert report["plan_mejora"].startswith(beginning)
                from System.Data.SqlClient import SqlException
                for tipo, document, loan, code in [("DNI", "123", None, 52001),
                                                   ("DNI", "99000009", None, 52002),
                                                   ("DNI", "99000001", 107, 52003),
                                                   ("DNI", "' OR 1=1", None, 52001)]:
                    with pytest.raises(SqlException) as error:
                        fetch_report(connection, tipo, document, loan, transaction)
                    assert error.value.Number == code
            finally:
                transaction.Rollback()
                transaction.Dispose()
            command.Parameters.Clear()
            command.Transaction = None
            command.CommandText = "SELECT SCHEMA_ID('demo_rest_s2')"
            assert command.ExecuteScalar() == original_schema
        finally:
            command.Dispose()
