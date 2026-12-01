"""Fase 2: auditoría agregada de SQL Server, sin extraer datos de clientes.

Un resultado técnico OK significa que se ejecutaron las consultas, no que el
objetivo ni el contrato definitivo estén validados. Solo contiene SELECT fijos.
"""
from __future__ import annotations

import argparse
from collections import Counter
import csv
import hashlib
import json
from pathlib import Path
import sys
import uuid

if __package__ in (None, ""):
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from pydantic import ValidationError

from config.settings import load_settings
from database.connection import DatabaseConnection, DatabaseConnectionError
from training.common import utc_now

DEFAULT_PARAMETERS = Path(__file__).resolve().parents[1] / "docs/fuentes/parametros_y_fuentes_original.csv"

SOURCE_DECLARATION = {
    "procedencia": "Descripción del dataset proporcionada por el usuario el 27/11/2026",
    "naturaleza": "AMPLIACION_SINTETICA_CON_BASE_REAL_DECLARADA",
    "corte_operacional": "2026-08-31",
    "semilla_declarada": 42,
    "creditos_declarados": 100000,
    "maximo_creditos_por_cliente_declarado": 3,
    "datos_personales": "Descripción inicial ficticia sustituida por origen declarado de unos 2000 registros reales; mezcla y procedencia pendientes de verificar",
    "objetivo_columna": "target_incumplimiento",
    "umbral_atraso_dias": 1,
    "horizonte_dias": 90,
    "ancla_temporal": "fecha_snapshot",
    "ultimo_snapshot_etiquetado_declarado": "2026-06-02",
    "dias_mora_max": "Excluido de fact_riesgo_crediticio según la descripción; verificar esquema",
    "archivo_fuentes_referido": "docs/fuentes/parametros_y_fuentes_original.csv",
    "archivo_fuentes_revisado": True,
    "tasas_2020_2025": "Supuestos calibrados con referencias SBS; no tasas históricas oficiales de Interbank",
    "generador_reproducido": False,
    "generador_original_conservado": False,
    "alternativa_documentada": "docs/RECONSTRUCCION_DEFAULT12M.md",
}

STUDY_OBJECTIVE = {
    "decision": "Usuario confirmó conservar el objetivo de la tesis el 27/11/2026",
    "columna": "default_12m",
    "umbral_atraso_dias": 30,
    "horizonte_meses_calendario": 12,
    "ancla_temporal": "fecha_desembolso",
    "momento_predictivo": "originacion",
    "horizonte_completo_requerido": True,
    "negativo": "Solo con seguimiento completo acreditado y sin evento",
    "ausencia_de_evidencia": "Desconocido; no convertir a 0",
    "adaptacion": "Reconstruir desde la fuente o regenerar el sintético; no renombrar la etiqueta de 90 días",
}


QUERIES = {
    "semantica_pagos_v2": """SELECT COUNT_BIG(*) cuotas,
        SUM(CASE WHEN fecha_pago=fecha_vencimiento THEN 1 ELSE 0 END) fecha_pago_igual_vencimiento,
        SUM(CASE WHEN fecha_pago<>fecha_vencimiento THEN 1 ELSE 0 END) fechas_distintas,
        SUM(CASE WHEN fecha_pago IS NULL THEN 1 ELSE 0 END) sin_fecha_pago,
        SUM(CASE WHEN monto_pagado>0 AND monto_pagado<monto_programado THEN 1 ELSE 0 END) importes_parciales
        FROM dbo.cuota""",
    "columnas": """SELECT TABLE_SCHEMA, TABLE_NAME, COLUMN_NAME, DATA_TYPE, IS_NULLABLE
        FROM INFORMATION_SCHEMA.COLUMNS ORDER BY TABLE_SCHEMA,TABLE_NAME,ORDINAL_POSITION""",
    "creditos": """SELECT COUNT_BIG(*) filas, COUNT(DISTINCT id_cliente) clientes,
        CONVERT(char(10),MIN(fecha_desembolso),23) primer_desembolso,
        CONVERT(char(10),MAX(fecha_desembolso),23) ultimo_desembolso FROM dbo.credito""",
    "fact": """SELECT COUNT_BIG(*) filas,COUNT(DISTINCT id_credito) creditos,
        COUNT(DISTINCT id_cliente) clientes,
        CONVERT(char(10),MIN(fecha_snapshot),23) primer_snapshot,
        CONVERT(char(10),MAX(fecha_snapshot),23) ultimo_snapshot,
        COUNT(fecha_etiquetado) fechas_etiquetado_presentes,
        COUNT(ingresos_mensuales) ingresos_presentes,COUNT(deuda_mensual) deudas_presentes,
        COUNT(dias_mora_max) dias_mora_max_presentes,
        COUNT(ratio_deuda_ingreso) ratios_presentes,
        SUM(CASE WHEN target_incumplimiento IS NULL OR target_incumplimiento NOT IN (0,1)
            THEN 1 ELSE 0 END) etiquetas_invalidas FROM dbo.fact_riesgo_crediticio""",
    "clases": """SELECT target_incumplimiento,COUNT_BIG(*) filas
        FROM dbo.fact_riesgo_crediticio GROUP BY target_incumplimiento""",
    "historial": """SELECT COUNT_BIG(*) filas,COUNT(DISTINCT id_credito) creditos,
        CONVERT(char(10),MIN(fecha_proceso),23) primera_fecha,
        CONVERT(char(10),MAX(fecha_proceso),23) ultima_fecha FROM dbo.historial_mora""",
    "cobertura_cortes": """SELECT COUNT_BIG(*) creditos,MIN(n) minimo_cortes,
        MAX(n) maximo_cortes,AVG(CONVERT(float,n)) promedio_cortes,
        SUM(CASE WHEN n<12 THEN 1 ELSE 0 END) menos_12_cortes
        FROM (SELECT id_credito,COUNT(*) n FROM dbo.historial_mora GROUP BY id_credito) h""",
    "temporalidad": """SELECT COUNT_BIG(*) filas,
        SUM(CASE WHEN f.fecha_snapshot<c.fecha_desembolso THEN 1 ELSE 0 END) antes_desembolso,
        SUM(CASE WHEN f.fecha_snapshot=c.fecha_desembolso THEN 1 ELSE 0 END) en_desembolso,
        SUM(CASE WHEN f.fecha_snapshot>c.fecha_desembolso THEN 1 ELSE 0 END) despues_desembolso,
        MIN(DATEDIFF(day,c.fecha_desembolso,f.fecha_snapshot)) antiguedad_minima_dias,
        MAX(DATEDIFF(day,c.fecha_desembolso,f.fecha_snapshot)) antiguedad_maxima_dias,
        SUM(CASE WHEN DATEADD(month,12,c.fecha_desembolso)<=h.corte THEN 1 ELSE 0 END)
            horizonte_transcurrido_hasta_corte_global
        FROM dbo.fact_riesgo_crediticio f JOIN dbo.credito c ON f.id_credito=c.id_credito
        CROSS JOIN (SELECT MAX(fecha_proceso) corte FROM dbo.historial_mora) h""",
    "cobertura_fact": """SELECT COUNT_BIG(*) filas,
        SUM(CASE WHEN h.id_credito IS NULL THEN 1 ELSE 0 END) sin_historial,
        SUM(CASE WHEN h.ultima_fecha>=DATEADD(month,12,c.fecha_desembolso)
            THEN 1 ELSE 0 END) historial_alcanza_aniversario
        FROM dbo.fact_riesgo_crediticio f JOIN dbo.credito c ON c.id_credito=f.id_credito
        LEFT JOIN (SELECT id_credito,MAX(fecha_proceso) ultima_fecha
            FROM dbo.historial_mora GROUP BY id_credito) h ON h.id_credito=f.id_credito""",
    "eventos_12m": """SELECT f.target_incumplimiento,COUNT_BIG(*) filas,
        SUM(CASE WHEN e.id_credito IS NOT NULL THEN 1 ELSE 0 END) con_atraso_30_observado_12m
        FROM dbo.fact_riesgo_crediticio f
        LEFT JOIN (SELECT DISTINCT c.id_credito FROM dbo.credito c
            JOIN dbo.historial_mora h ON c.id_credito=h.id_credito
            WHERE h.fecha_proceso>c.fecha_desembolso
            AND h.fecha_proceso<=DATEADD(month,12,c.fecha_desembolso)
            AND h.dias_mora>=30) e ON e.id_credito=f.id_credito
        GROUP BY f.target_incumplimiento""",
    "eventos_90d": """SELECT f.target_incumplimiento,COUNT_BIG(*) filas,
        SUM(CASE WHEN e.id_registro IS NOT NULL THEN 1 ELSE 0 END) con_atraso_1_observado_90d
        FROM dbo.fact_riesgo_crediticio f
        LEFT JOIN (SELECT DISTINCT f2.id_registro FROM dbo.fact_riesgo_crediticio f2
            JOIN dbo.historial_mora h ON f2.id_credito=h.id_credito
            WHERE h.fecha_proceso>f2.fecha_snapshot
            AND h.fecha_proceso<=DATEADD(day,90,f2.fecha_snapshot)
            AND h.dias_mora>=1) e ON e.id_registro=f.id_registro
        GROUP BY f.target_incumplimiento""",
    "cohorte_90d": """SELECT COUNT_BIG(*) filas,
        SUM(CASE WHEN DATEADD(day,90,fecha_snapshot)>CONVERT(date,'20260831',112)
            THEN 1 ELSE 0 END) horizonte_excede_corte_declarado,
        SUM(CASE WHEN fecha_snapshot>CONVERT(date,'20260602',112)
            THEN 1 ELSE 0 END) snapshot_excede_maximo_declarado
        FROM dbo.fact_riesgo_crediticio""",
    "creditos_por_cliente": """SELECT MAX(n) maximo_creditos,
        SUM(CASE WHEN n>3 THEN 1 ELSE 0 END) clientes_superan_maximo_declarado
        FROM (SELECT id_cliente,COUNT_BIG(*) n FROM dbo.credito GROUP BY id_cliente) c""",
    "adaptacion_12m": """SELECT COUNT_BIG(*) creditos_candidatos,
        SUM(CASE WHEN DATEADD(month,12,c.fecha_desembolso)<=CONVERT(date,'20260831',112)
            THEN 1 ELSE 0 END) horizonte_calendario_completo,
        SUM(CASE WHEN DATEADD(month,12,c.fecha_desembolso)>CONVERT(date,'20260831',112)
            THEN 1 ELSE 0 END) excluir_horizonte_calendario_incompleto,
        SUM(CASE WHEN DATEADD(month,12,c.fecha_desembolso)<=CONVERT(date,'20260831',112)
            AND e.id_credito IS NOT NULL THEN 1 ELSE 0 END) positivos_observados_maduros,
        SUM(CASE WHEN DATEADD(month,12,c.fecha_desembolso)<=CONVERT(date,'20260831',112)
            AND e.id_credito IS NULL THEN 1 ELSE 0 END) maduros_sin_evento_observado_no_equivale_0
        FROM dbo.credito c
        LEFT JOIN (SELECT DISTINCT c2.id_credito FROM dbo.credito c2
            JOIN dbo.historial_mora h ON c2.id_credito=h.id_credito
            WHERE h.fecha_proceso>c2.fecha_desembolso
            AND h.fecha_proceso<=DATEADD(month,12,c2.fecha_desembolso)
            AND h.dias_mora>=30) e ON e.id_credito=c.id_credito""",
    "poblacion": """SELECT COUNT_BIG(*) clientes,
        SUM(CASE WHEN ruc IS NULL THEN 1 ELSE 0 END) ruc_nulos,
        SUM(CASE WHEN LEN(ruc)=11 AND LEFT(ruc,2)='10' AND ruc NOT LIKE '%[^0-9]%'
            THEN 1 ELSE 0 END) formato_ruc10 FROM dbo.cliente""",
    "integridad": """SELECT
        (SELECT COUNT_BIG(*) FROM dbo.fact_riesgo_crediticio f LEFT JOIN dbo.credito c
            ON f.id_credito=c.id_credito WHERE c.id_credito IS NULL) fact_sin_credito,
        (SELECT COUNT_BIG(*) FROM dbo.fact_riesgo_crediticio f JOIN dbo.credito c
            ON f.id_credito=c.id_credito WHERE f.id_cliente<>c.id_cliente) clientes_discrepantes,
        (SELECT COUNT_BIG(*) FROM (SELECT id_credito,fecha_snapshot
            FROM dbo.fact_riesgo_crediticio GROUP BY id_credito,fecha_snapshot
            HAVING COUNT(*)>1) d) claves_fact_duplicadas,
        (SELECT COUNT_BIG(*) FROM (SELECT id_cliente FROM dbo.fact_riesgo_crediticio
            GROUP BY id_cliente HAVING COUNT(DISTINCT id_credito)>1) d) clientes_multicredito,
        (SELECT COUNT_BIG(*) FROM dbo.cliente_informacion_financiera) registros_financieros,
        (SELECT COUNT_BIG(*) FROM dbo.pago_cuota) pagos_detallados,
        (SELECT COUNT_BIG(*) FROM dbo.modelo_entrenado) modelos_registrados,
        (SELECT COUNT_BIG(*) FROM dbo.evaluacion_riesgo) evaluaciones_registradas,
        (SELECT COUNT_BIG(*) FROM dbo.lote_ingesta) lotes_registrados""",
    "cuotas": """SELECT COUNT_BIG(*) filas,
        SUM(CASE WHEN fecha_pago IS NULL THEN 1 ELSE 0 END) sin_fecha_pago,
        SUM(CASE WHEN monto_pagado>0 AND monto_pagado<monto_programado
            THEN 1 ELSE 0 END) pagos_parciales,
        SUM(CASE WHEN fecha_pago IS NOT NULL AND monto_pagado<monto_programado
            THEN 1 ELSE 0 END) fecha_pago_con_saldo,
        CONVERT(char(10),MAX(fecha_pago),23) ultimo_pago FROM dbo.cuota""",
    "definicion_etiqueta": """SELECT
        HAS_PERMS_BY_NAME(DB_NAME(),'DATABASE','VIEW DEFINITION') permite_ver_definiciones,
        (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
            WHERE COLUMN_NAME='default_12m') columnas_default_12m,
        (SELECT COUNT(*) FROM sys.tables WHERE name LIKE '%solicitud%') tablas_solicitud,
        (SELECT COUNT(*) FROM sys.sql_modules m JOIN sys.objects o ON m.object_id=o.object_id
            WHERE o.is_ms_shipped=0 AND (m.definition LIKE '%target_incumplimiento%'
            OR m.definition LIKE '%default_12m%')) modulos_etiqueta_visibles""",
}


def parameters_provenance(path: Path) -> dict:
    """Registra el archivo recibido; OFICIAL es una declaración, no una validación."""
    content = path.read_bytes()
    rows = list(csv.DictReader(content.decode("utf-8-sig").splitlines()))
    expected = {"parametro", "valor", "unidad", "periodo", "tipo", "fuente_url", "nota"}
    if not rows or set(rows[0]) != expected:
        raise ValueError("El archivo de parámetros no contiene el esquema esperado")
    if any(None in row or any(value is None for value in row.values()) for row in rows):
        raise ValueError("El archivo de parámetros contiene filas incompletas o mal formadas")
    return {
        "archivo": path.name,
        "sha256": hashlib.sha256(content).hexdigest(),
        "filas": len(rows),
        "tipos_declarados": dict(Counter(row["tipo"] for row in rows)),
        "clasificacion_oficial_no_implica_validacion": True,
        "revision_documentada": "docs/REVISION_PARAMETROS_FUENTES.md",
    }


def read_query(connection, sql: str, timeout: int) -> list[dict]:
    """Materializa metadatos/agregados y libera recursos incluso si falla la lectura."""
    command = connection.CreateCommand()
    reader = None
    try:
        command.CommandTimeout = timeout
        command.CommandText = sql
        reader = command.ExecuteReader()
        rows = []
        while reader.Read():
            rows.append({reader.GetName(i): None if reader.IsDBNull(i) else reader.GetValue(i)
                         for i in range(reader.FieldCount)})
        return rows
    finally:
        try:
            if reader is not None:
                reader.Dispose()
        finally:
            command.Dispose()


def summarize(results: dict) -> dict:
    """No interpreta ausencia de eventos como etiqueta negativa ni acredita madurez."""
    different_target_events = sum(int(r["con_atraso_30_observado_12m"] or 0)
                                 for r in results["eventos_12m"] if r["target_incumplimiento"] == 0)
    source_discrepancies = sum(int(r["con_atraso_1_observado_90d"] or 0)
                              for r in results["eventos_90d"] if r["target_incumplimiento"] == 0)
    return {
        "estado_objetivo": "DEFINICIONES_DISTINTAS_90D_Y_12M",
        "fuente_declarada": SOURCE_DECLARATION,
        "objetivo_estudio_confirmado": STUDY_OBJECTIVE,
        "estado_etiqueta_fuente": ("DISCREPANCIAS_CON_HISTORIAL_OBSERVADO" if source_discrepancies
                                   else "RECONSTRUCCION_COMPLETA_PENDIENTE"),
        "objetivo_fuente_90d_validado": False,
        "objetivo_default_12m_validado": False,
        "contrato_definitivo_validado": False,
        "filas_etiqueta_0_con_evento_30_dias_en_12m": different_target_events,
        "filas_etiqueta_0_con_evento_1_dia_en_90d": source_discrepancies,
        "filas_sin_historial": int(results["cobertura_fact"][0]["sin_historial"] or 0),
        "filas_snapshot_posterior_desembolso": int(results["temporalidad"][0]["despues_desembolso"] or 0),
        "adaptacion_12m": {
            **results["adaptacion_12m"][0],
            "negativos_acreditados_por_esta_auditoria": 0,
            "dataset_para_entrenar_generado": False,
        },
        "limites": [
            "Los eventos de 12 meses contrastan otro objetivo; no son errores de la etiqueta declarada de 90 días.",
            "El usuario no conserva el generador original; la reconstrucción candidata es un procedimiento independiente.",
            "El prompt de generación habla de obligaciones del cliente; el contraste de 90 días es por crédito.",
            "Contraste de 90 días: (snapshot, snapshot+90 días]; los cortes no muestran todos los eventos diarios.",
            "Ventana diagnóstica: (desembolso, DATEADD(month,12,desembolso)]; confirmar límites con la fuente.",
            "Máxima fecha global e historial que alcanza el aniversario no acreditan seguimiento completo.",
            "Ausencia de mora en cortes dispersos no demuestra ausencia de eventos entre cortes.",
            "Formato RUC 10 no acredita por sí solo elegibilidad ni procedencia bancaria.",
            "Snapshots posteriores al desembolso requieren reconstruir variables disponibles en originación.",
            "Modelo registrado o métrica almacenada no demuestran reproducibilidad de XGBoost v1.",
            "Consultas secuenciales sin snapshot transaccional: repetir si la fuente cambia durante la auditoría.",
        ],
    }


def audit(env_file: Path | None, output_root: Path, parameters_file: Path = DEFAULT_PARAMETERS) -> dict:
    started = utc_now()
    parameters = parameters_provenance(parameters_file)
    settings = load_settings(env_file)
    with DatabaseConnection(settings) as database:
        with database.connection() as connection:
            results = {name: read_query(connection, sql, settings.db_query_timeout_seconds)
                       for name, sql in QUERIES.items()}
    report = {
        "estado_ejecucion": "OK", "inicio_utc": started, "fin_utc": utc_now(),
        "alcance": "SELECT fijos sobre dbo; solo metadatos y agregados, sin exportar registros individuales",
        "consultas_sha256": hashlib.sha256(json.dumps(QUERIES, sort_keys=True).encode()).hexdigest(),
        "parametros_fuente": parameters,
        **summarize(results), "resultados": results,
    }
    destination = output_root / (started.replace(":", "").replace("-", "") + "_" + uuid.uuid4().hex[:8])
    destination.mkdir(parents=True, exist_ok=False)
    (destination / "auditoria_bd.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    return {k: report[k] for k in ("estado_ejecucion", "estado_objetivo", "estado_etiqueta_fuente",
                                   "objetivo_fuente_90d_validado", "objetivo_default_12m_validado")} | {
        "reporte": str((destination / "auditoria_bd.json").resolve())}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Fase 2: auditoría agregada de BD (solo SELECT)")
    parser.add_argument("--env-file", type=Path)
    parser.add_argument("--output-root", type=Path, default=Path("reports/fase2"))
    parser.add_argument("--parameters-file", type=Path, default=DEFAULT_PARAMETERS)
    args = parser.parse_args(argv)
    try:
        if args.env_file is not None and not args.env_file.is_file():
            raise ValueError("Archivo de configuración inexistente")
        result = audit(args.env_file, args.output_root, args.parameters_file)
    except DatabaseConnectionError as exc:
        print(json.dumps({"estado_ejecucion": "ERROR", "codigo": exc.code}), file=sys.stderr)
        return 1
    except (ValidationError, ValueError, OSError):
        print(json.dumps({"estado_ejecucion": "ERROR", "codigo": "CONFIG_O_REPORT_ERROR"}), file=sys.stderr)
        return 2
    print(json.dumps(result, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
