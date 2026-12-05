"""Consulta los casos SQL de presentación y guarda un reporte HTML básico."""
from __future__ import annotations

import argparse
from decimal import Decimal
from datetime import datetime, timezone
from html import escape
import json
from pathlib import Path

from config.settings import load_settings
from database.connection import DatabaseConnection


def fetch_report(connection, tipo: str, documento: str, solicitud: int | None = None,
                 transaction=None) -> dict:
    command = connection.CreateCommand()
    reader = None
    try:
        command.CommandTimeout = 30
        command.CommandText = "EXEC demo_rest_s2.consultar @tipo, @documento, @solicitud"
        if transaction is not None:
            command.Transaction = transaction
        command.Parameters.AddWithValue("@tipo", tipo)
        command.Parameters.AddWithValue("@documento", documento)
        from System import DBNull, Int32
        from System.Data import SqlDbType

        parameter = command.Parameters.Add("@solicitud", SqlDbType.Int)
        parameter.Value = DBNull.Value if solicitud is None else Int32(solicitud)
        reader = command.ExecuteReader()
        rows = []
        while reader.Read():
            rows.append({reader.GetName(i): None if reader.IsDBNull(i)
                         else reader.GetValue(i) for i in range(reader.FieldCount)})
        if len(rows) != 1:
            raise ValueError("La consulta debe devolver un único reporte.")
        return rows[0]
    finally:
        if reader is not None:
            reader.Dispose()
        command.Dispose()


def save_report(report: dict, output: Path) -> Path:
    output.mkdir(parents=True, exist_ok=True)
    fields = [
        ("Cliente", "cliente"), ("DNI de prueba", "dni"), ("RUC de prueba", "ruc"),
        ("Solicitud", "id_solicitud"), ("Solicitudes pendientes", "solicitudes_pendientes"),
        ("Fecha de evaluación", "fecha_evaluacion"), ("Mes financiero", "mes_financiero"),
        ("Monto solicitado", "monto_solicitado"), ("Plazo en meses", "plazo_meses"),
        ("Ingresos mensuales", "ingresos"), ("Gastos del negocio", "gastos"),
        ("Cuotas totales del crédito vigente", "cuotas_totales"),
        ("Cuotas pagadas", "cuotas_pagadas"),
        ("Cuotas vigentes", "cuotas_vigentes"),
        ("Pago mensual de obligaciones vigentes", "pago_mensual_obligaciones"),
        ("Saldo antes de la nueva cuota", "saldo_disponible"),
        ("Cuota propuesta", "cuota_propuesta"),
        ("Saldo después de la nueva cuota", "saldo_despues_cuota"),
        ("Calificación simulada", "calificacion_simulada"), ("Resultado", "resultado"),
        ("Plan de mejora", "plan_mejora"),
    ]
    money = {"monto_solicitado", "ingresos", "gastos", "pago_mensual_obligaciones",
             "saldo_disponible", "cuota_propuesta", "saldo_despues_cuota"}
    rows = []
    for title, key in fields:
        value = report.get(key)
        display = "Pendiente" if value is None else str(value)
        if value is not None and key in money:
            display = "S/ " + f"{Decimal(str(value)):,.2f}".replace(",", " ").replace(".", ",")
        if value is not None and key == "calificacion_simulada":
            display += " %"
        rows.append(f"<tr><th>{escape(title)}</th><td>{escape(display)}</td></tr>")
    html = """<!doctype html><html lang="es"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Evaluación de crédito · Presentación</title><style>
body{font:16px/1.5 system-ui,sans-serif;color:#20313d;max-width:800px;margin:35px auto;padding:0 20px}
h1{font-size:26px}table{border-collapse:collapse;width:100%}th,td{text-align:left;padding:9px;border-bottom:1px solid #dce3e7}th{width:47%}p{color:#435763}
</style><h1>Evaluación de crédito</h1>
<p>Prueba con datos académicos. La calificación y la decisión de este documento
son resultados ficticios para presentar el formato. La integración del modelo está pendiente.
Los importes se expresan en soles.</p><table>""" + "".join(rows) + "</table>"
    path = output / "reporte.html"
    path.write_text(html, encoding="utf-8")
    (output / "reporte.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2, default=str), encoding="utf-8")
    return path


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tipo", choices=["DNI", "RUC"], required=True)
    parser.add_argument("--documento", required=True)
    parser.add_argument("--solicitud", type=int)
    parser.add_argument("--output-root", type=Path, default=Path("reports/demo_rest"))
    args = parser.parse_args()
    with DatabaseConnection(load_settings()) as db, db.connection() as connection:
        report = fetch_report(connection, args.tipo, args.documento, args.solicitud)
    destination = args.output_root / datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
    print(save_report(report, destination).resolve())
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
