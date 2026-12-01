# Bitácora de desarrollo

## Instrucción para futuras revisiones

Cada vez que un modelo o integrante revise esta documentación o ejecute una solicitud de cambio, debe agregar una entrada al inicio de la sección **Historial de cambios** con:

- fecha y hora local;
- autor o agente;
- prompt o solicitud ejecutada;
- resultado breve;
- archivos modificados o artefactos generados.

La entrada debe ser breve, verificable y no debe reemplazar la documentación técnica detallada de cada fase.

## Historial de cambios

### 2026-11-30 20:51 America/Lima

- Autor: Codex.
- Solicitud: confirmar primero si se generan reportes, actualizar README y validar los comandos de ejecución tras solicitar la nueva información sintética.
- Resultado: README actualizado con estado vigente, instalación que preserva `.env`, comandos de demo, auditoría y reconstrucción, entradas esperadas y tabla de reportes. Se distingue generación solicitada de datos efectivamente recibidos/validados; comprobación SQL y generador solo muestran resumen en consola, mientras los pipelines generan reportes persistentes. Se explica que la reconstrucción no une automáticamente `pago_cuota.csv`.
- Verificación: ayuda de siete CLI revisada; seis comandos operativos ejecutados satisfactoriamente en un directorio aislado, con comprobación de reportes. Suite de 111 pruebas aprobada; cobertura de `training` 89,80 %, con reportes JUnit XML y JSON generados. Sin modificaciones funcionales ni cargas SQL.
- Archivos modificados: `README.md`, `BITACORA_DESARROLLO.md`. Evidencia local: `reports/verificacion_comandos/20261201T015005Z/`, `reports/tests/resultados.xml`, `reports/tests/cobertura.json`.

### 2026-11-30 20:35 America/Lima

- Autor: Codex.
- Solicitud: revisar los dos SQL de `database/sql`, compararlos brevemente con la BD conectada y preparar por chat un prompt para generar datos sintéticos faltantes. El usuario indicó trabajar con datos sintéticos sin obtener información confidencial de la empresa.
- Resultado: revisión estática, sin ejecutar los scripts; 18 tablas del DDL presentes y sin diferencias de nombres de columnas; nombres de restricciones declaradas encontrados, sin certificar equivalencia completa de sus definiciones. Script de correos contiene 71.413 filas y la tabla destino tiene igual conteo; no se afirma identidad de contenido. Conteos exactos confirmaron vacías `cliente_informacion_financiera`, `pago_cuota`, `lote_ingesta`, `modelo_entrenado` y `evaluacion_riesgo`. Las dos últimas son salidas futuras del modelo, no datos a inventar. Persisten 30.949 cuotas parciales y campos financieros/etiquetado/lote completamente nulos en la tabla analítica.
- Entregable: comparación y prompt por chat para una nueva versión 100 % sintética, reproducible y coherente; sin usar registros reales ni copiar información confidencial, sin cargar datos ni modificar la BD.
- Evidencia local: `reports/comparacion_sql/20261201T013519Z/comparacion.json`, con hashes de los SQL, metadatos y conteos agregados. Archivo modificado: esta bitácora. No se modificó código funcional ni se repitió la suite por esta revisión de solo lectura.

### 2026-11-30 20:25 America/Lima

- Autor: Codex.
- Solicitud: revisar `CONSOLIDADO_TECNICO_RIESGO_UPC_2026-11-29.md` y aplicar los pendientes para culminar Sprint 2.
- Resultado: aplicadas definiciones confirmadas de vencimiento frente a ejecución, cargos completos y ausencia de parciales. Regla 2.0.0 y contrato metodológico versionados; candidatos v1 retirados como evidencia vigente y conservados por hash. Corregidos mensajes de 90 días y regenerada demo Colab. Procedencia ampliada desde unos 2.000 registros reales registrada como declaración pendiente de trazabilidad. No se alteró el consolidado del usuario ni se editaron TB3/AP no disponibles.
- Evidencia: consulta agregada SQL de solo lectura detectó 30.949 cuotas parciales, 212.107 fechas distintas y 0 cargos en `pago_cuota`. Reejecución: 100.000 etiquetas sin asignar por falta de evidencia; 29.160 con horizonte incompleto. No se habilitó entrenamiento ni se declaró HU07 cerrada. Cierre integral pendiente por condiciones de datos, no por pruebas fallidas.
- Archivos: `training/labeling.py`, `scripts/reconstruct_default12m.py`, `scripts/audit_phase2_database.py`, `test/test_default12m_labeling.py`, `training/config/contrato_metodologico_v2.yaml`, `training/config/sprint2.yaml`, `training/run_sprint2.py`, `scripts/demo_colab.py`, `scripts/build_colab_demo.py`, `colab/demo_sprint2_colab.py`, `notebooks/demo_sprint2_colab.ipynb`, informe `docs/CIERRE_SPRINT2_2026-11-30.md`, README, plan, inventario, documentos de Fase 2 y esta bitácora.
- Artefactos locales: `reports/cierre_sprint2/20261201T012044Z/`, `reports/cierre_sprint2/cobertura_training.json`, `data/derived/fase2/20261201T012243Z_38472913/`.
- Verificación: 111 pruebas aprobadas; 89,80 % de cobertura del paquete `training` con umbral 70 %. Tras la última regeneración, 14 pruebas de Colab y auditoría aprobadas; cuatro advertencias existentes de `TargetEncoder`. Enlaces e integridad de artefactos históricos comprobados. Cambios locales, sin commit ni push en esta intervención.

### 2026-11-27 20:06 America/Lima

- Autor: Codex.
- Solicitud: “Genera un README_SPRINT2 con los cambios realizados”.
- Resultado: README del Sprint 2 creado con alcance de HU04–HU06, cambios de Fase 2, distinción de etiquetas, archivos, comandos, evidencias, pruebas registradas y pendientes de validación. Enlazado desde README e inventario del proyecto.
- Archivos modificados o creados: `README_SPRINT2.md`, `README.md`, `docs/estructura_proyecto.md`, `BITACORA_DESARROLLO.md`.
- Verificación: enlaces locales y diferencias de documentación; se conserva como evidencia la última suite funcional de 109 pruebas aprobadas, sin repetirla por este cambio exclusivamente documental.

### 2026-11-27 20:04 America/Lima

- Autor: Codex.
- Solicitud: revisión de `C:\Users\jorAN\Downloads\parametros_y_fuentes.csv` para continuar Fase 2. El usuario confirmó después: “No, solo conservo los CSV y ZIP”, respecto del generador original.
- Resultado: CSV recibido preservado íntegro y registrado por SHA-256; 12 parámetros (6 referencias declaradas oficiales, 3 reglas y 3 supuestos). Dos anclas INEI contrastadas; citas SBS, fecha posterior al corte y supuestos documentados con sus límites. ZIP y carpeta extraída revisados sin código generador. Dependencia de recuperación del generador original sustituida por reconstrucción candidata independiente desde créditos y cuotas.
- Adaptación ejecutada: 100.000 créditos y 1.675.637 cuotas; 30.100 positivos y 40.740 negativos **candidatos**, más 29.160 etiquetas nulas por horizonte incompleto. Los 456 positivos maduros del historial coinciden. Semántica de pagos y cobertura aún pendientes: resultado no validado ni habilitado para entrenamiento. La carpeta extraída dejó de estar disponible durante el trabajo; el comando lee directamente el ZIP conservado. No se modificó la BD ni los originales.
- Archivos creados: `docs/fuentes/parametros_y_fuentes_original.csv`, `docs/REVISION_PARAMETROS_FUENTES.md`, `docs/RECONSTRUCCION_DEFAULT12M.md`, `training/labeling.py`, `scripts/reconstruct_default12m.py`, `test/test_default12m_labeling.py`.
- Archivos actualizados: `scripts/audit_phase2_database.py`, `test/test_phase2_database_audit.py`, `docs/FASE2_DATOS_OBJETIVO.md`, `docs/decisiones_metodologicas.md`, `docs/matriz_trazabilidad.md`, `docs/estructura_proyecto.md`, `PLAN_ESTRATEGICO_DESARROLLO.md`, `README.md`, `BITACORA_DESARROLLO.md`.
- Artefactos locales: `reports/fase2/revision_parametros_y_fuentes.json`, auditoría `reports/fase2/20261128T010415Z_5c03352b/`, candidatos y reportes en `data/derived/fase2/20261128T010059Z_0a0ea9e9/`.
- Verificación: 109 pruebas aprobadas, incluidas 20 de reconstrucción y 11 de auditoría; cuatro advertencias existentes de `TargetEncoder`; integridad, copia del CSV, enlaces locales y diferencias revisados. Fase 2 permanece abierta por pendientes metodológicos y de datos.

### 2026-11-27 19:49 America/Lima

- Autor: Codex.
- Solicitud: descripción del dataset sintético aportada por el usuario (corte 31/08/2026, semilla 42, etiqueta ≥1 día / 90 días desde snapshot); decisión posterior: “Conservar ≥30 días / 12 meses desde desembolso y adaptar los datos”.
- Resultado: naturaleza y regla declarada de la fuente registradas; objetivo de la tesis conservado (D-06). Se aclaró que las 341 diferencias entre objetivos no prueban errores de la etiqueta de 90 días. Su propio contraste con historial encontró 3.388 etiquetas 0 con mora ≥1 en la ventana; conciliación con generador pendiente. Para adaptar 100.000 créditos: 70.840 maduros por calendario, 29.160 con horizonte incompleto; entre los maduros, 456 con evento ≥30 observado y 70.384 desconocidos, sin asignar ceros por ausencia de evidencia. No se generó un dataset entrenable ni se modificó la BD.
- Fuentes: `parametros_y_fuentes.csv` referido por el usuario y pendiente de localizar/revisar; curvas 2020–2025 registradas como supuestos calibrados con referencias SBS, no tasas históricas oficiales de Interbank. Generador y reproducibilidad de semilla 42 pendientes.
- Archivos actualizados: `scripts/audit_phase2_database.py`, `test/test_phase2_database_audit.py`, `docs/FASE2_DATOS_OBJETIVO.md`, `PLAN_ESTRATEGICO_DESARROLLO.md`, `README.md`, `docs/decisiones_metodologicas.md`, `docs/matriz_trazabilidad.md`, `BITACORA_DESARROLLO.md`.
- Evidencia local: `reports/fase2/20261128T004720Z_73ce2868/auditoria_bd.json`; 86 pruebas aprobadas, incluidas 8 de auditoría; cuatro advertencias existentes de `TargetEncoder`; enlaces locales y diferencias verificados.

### 2026-11-27 19:41 America/Lima

- Autor: Codex.
- Solicitud: “Hola, chat. Es momento de aplicar la fase 2, por favor”. El usuario precisó que el dataset definitivo está en la BD configurada y señaló la columna `dbo.fact_riesgo_crediticio.target_incumplimiento`.
- Resultado: conexión SQL Server comprobada y auditoría de solo lectura ejecutada sobre metadatos y agregados. Se observaron 341 etiquetas 0 con mora ≥30 días en el primer año, snapshots posteriores al desembolso, cobertura insuficiente y RUC nulos. Objetivo y contrato definitivo no validados; Fase 2 iniciada y conservada en el plan con pendientes explícitos. Registro de modelos de BD vacío; evidencia externa de XGBoost v1 pendiente.
- Verificación: 85 pruebas aprobadas (7 nuevas); cuatro advertencias existentes de `TargetEncoder`; enlaces locales verificados y revisión de diferencias sin errores de espacios.
- Archivos creados: `scripts/audit_phase2_database.py`, `test/test_phase2_database_audit.py`, `docs/FASE2_DATOS_OBJETIVO.md`.
- Archivos actualizados: `PLAN_ESTRATEGICO_DESARROLLO.md`, `README.md`, `docs/decisiones_metodologicas.md`, `docs/matriz_trazabilidad.md`, `docs/estructura_proyecto.md`, `BITACORA_DESARROLLO.md`.
- Artefactos locales: `reports/fase2/` (auditorías exploratorias y `20261128T003758Z_20985900/auditoria_bd.json`). No se modificó la BD ni se cambió el contrato de entrenamiento.

### 2026-11-14 02:04 America/Lima

- Autor: Codex.
- Prompt ejecutado: “1. Deja anotado en el plan, en la fase siguiente, el validar default_12m con el dataset definitivo como punto inicial del mismo, para que sea lo primero que se realice. 2. La métrica es KS, tienes toda la razón. Por el cansancio me había equivocado. 3. Deja pendiente revisar el tema de XGBoost v1. Anotalo como parte de la fase siguiente o indicalo dentro de esta misma fase, para no perder la trazabilidad de que debemos realizarlo. Con eso terminamos por hoy, muchas gracias.” Referencia: `BITACORA_DESARROLLO.md`.
- Resultado: Fase 2 inicia con la validación de `default_12m`; KS confirmado; revisión de XGBoost v1 programada a continuación. D-03 (K2/KS) resuelta.
- Archivos modificados: `PLAN_ESTRATEGICO_DESARROLLO.md`, `docs/decisiones_metodologicas.md`, `docs/matriz_trazabilidad.md`, `docs/LINEA_BASE_FASE1.md`, `BITACORA_DESARROLLO.md`.
- Código funcional: sin cambios.

### 2026-11-14 01:56 America/Lima

- Autor: Codex.
- Prompt ejecutado: “Genial. Ejecuta la fase 0, una vez terminado, retiralo de del plan. Adicional, no olvide registrar los cambios en la bitacora. Con ello vamos a quedar alineados al proyecto principal. Sí queda alguna duda, hazmelo saber.” Referencia: `PLAN_ESTRATEGICO_DESARROLLO.md`.
- Resultado: tesis y repositorio alineados documentalmente; matriz de trazabilidad y decisiones metodológicas creadas; Fase 0 retirada del plan. Quedan abiertas la validación del dataset definitivo, la diferencia K2/KS y la evidencia de XGBoost v1.
- Archivos modificados o generados: `README.md`, `README_SPRINT1.md`, `PLAN_ESTRATEGICO_DESARROLLO.md`, `BITACORA_DESARROLLO.md`, `docs/matriz_trazabilidad.md`, `docs/decisiones_metodologicas.md`, `docs/estructura_proyecto.md`, `docs/guia_run_sprint1.md`, `docs/sprint2_hu04_hu06.md`, `docs/demo_colab.md`, `docs/LINEA_BASE_FASE1.md`.
- Código funcional: sin cambios.

### 2026-11-14 01:35 America/Lima

- Autor: Codex - Jorge La Rosa
- Solicitud: “Ejecuta la Fase 1, vamos a documentar los avances que tenemos. Una vez realices ello, retiralo del plan. Adicional, genera un archivo tipo bitacora donde indiques la fecha, la hora, el prompt ejecutad y el historial de archivos modificados (sin mucho detalle). y que, a su vez, cuando un modelo revise la documentación sepa que debe registrar en ese punto los cambios realizados con fecha y hora.”
- Resultado: Fase 1 ejecutada; pruebas completas aprobadas; Sprint 1 y Sprint 2 ejecutados con datos sintéticos; línea base documentada.
- Archivos modificados o generados: `PLAN_ESTRATEGICO_DESARROLLO.md`, `docs/LINEA_BASE_FASE1.md`, `BITACORA_DESARROLLO.md`, datos y artefactos locales de la ejecución.
- Código funcional: sin cambios.
