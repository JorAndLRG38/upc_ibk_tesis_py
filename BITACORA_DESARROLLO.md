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

### 2026-12-04 20:51 America/Lima

- Autor: Codex. Solicitud: crear un MD breve con comandos para probar distintos clientes y estados de la demo.
- Resultado: lista de nueve comandos PowerShell para conexión, consultas por DNI/RUC, decisiones simuladas, información pendiente, selección de solicitud, ausencia de solicitud y prueba automatizada.
- Archivos: `COMANDOS_PRUEBA_DEMO.md` y esta bitácora. Verificación: siete consultas ejecutadas en secuencia con estado e identidad esperados; conexión correcta; dos pruebas aprobadas y una integración SQL optativa omitida.

### 2026-12-04 20:48 America/Lima

- Autor: Codex. Solicitud: sustituir en todo el proyecto la expresión indicada por «datos académicos».
- Resultado: terminología actualizada en documentación, mensajes de código, notebook, reporte HTML y artefactos locales ya generados. La prueba del reporte comprueba el nuevo texto; la búsqueda completa no halló la expresión anterior.
- Archivos: README, plan, bitácora, documentos, scripts, notebook y reportes HTML/JSON locales con esa expresión. Verificación: 2 pruebas aprobadas y 1 integración SQL optativa omitida; notebook JSON válido.

### 2026-12-04 20:45 America/Lima

- Autor: Codex. Solicitud: corregir «Cuotas vigentes» en la demo individual para que represente cuotas totales menos pagadas, no soles.
- Resultado: se añadió un plan de cuotas sintético por cliente y mes; la consulta devuelve `cuotas_totales`, `cuotas_pagadas`, `cuotas_vigentes` como conteo y `pago_mensual_obligaciones` como importe separado. El primer caso muestra `24 − 6 = 18` y conserva el saldo de S/ 3 000,00. Se aplicó el SQL repetible a la base de demostración y se generaron los reportes de los casos `99000001` y `99000007`.
- Archivos: SQL de casos, generador HTML/JSON, prueba enfocada, `README.md`, `README_SPRINT3.md`, guion de exposición y esta bitácora. Verificación: 3 pruebas aprobadas, incluida integración SQL con reversión; reportes generados con 18 y 12 cuotas vigentes, respectivamente.

### 2026-12-04 20:17 America/Lima

- Autor: Codex. Solicitud: actualizar `README_SPRINT3.md` con el estado vigente del Sprint 3.
- Resultado: resumen de cierre al inicio, distinción entre seis predictores aprobados y los importes ilustrativos de la demo por DNI, y comandos para verificar la preparación y el etiquetado simulados. Se conserva la exclusión sin etiqueta de los 29.160 créditos con horizonte incompleto y la revisión pendiente de fechas discrepantes.
- Archivos: `README_SPRINT3.md` y esta bitácora. Código y datos sin cambios.

### 2026-12-04 20:16 America/Lima

- Autor: Codex. Solicitud: mantener sin etiqueta los créditos con horizonte incompleto y actualizar `README_SPRINT3.md` para validar el trabajo necesario para cerrar Sprint 3.
- Resultado: tabla de cierre revisada con estados «preparado», «parcial» y «pendiente», criterios verificables para datos, HU04–HU09 y demo por documento. Los 29.160 créditos sin doce meses completos permanecen con etiqueta nula fuera del entrenamiento; las fechas discrepantes y HU04–HU06 siguen pendientes. HU10–HU12 permanecen en el siguiente sprint según TB3 §4.3.1.
- Archivos: `README_SPRINT3.md` y esta bitácora. Código, fuente fija y artefactos de datos sin cambios en esta intervención.

### 2026-12-04 20:12 America/Lima

- Autor: Codex. Solicitud: cerrar decisiones del punto 1 de Sprint 3 sobre cobros, fechas discrepantes, exclusiones, horizonte y factores.
- Resultado: regla de cobros simulados aceptada; cuotas incompatibles permanecen excluidas; seis factores aprobados y SBS fuera del alcance. Las 142.264 discrepancias de `fecha_pago` quedan pendientes de revisión, con normalización provisional solo en la capa derivada. Los 29.160 créditos sin horizonte completo mantienen etiqueta nula al corte fijo; se documentó que incluirlos requeriría simular resultados posteriores al corte en otra versión del escenario.
- Archivos: contrato metodológico v2.2, reporte del script de preparación v1.0.1, guía del escenario, README principal y de Sprint 3, plan, decisiones metodológicas, nota de Fase 2, comentarios de contratos de laboratorio, prueba enfocada y esta bitácora. Salida local: `data/derived/simulacion_fija/20261205T011214534990Z_escenario_fijo_v1/`.
- Verificación: 26 pruebas de etiquetado y simulación aprobadas; ejecución final con 52.958 etiquetas simuladas y `uso_entrenamiento_habilitado = false`. HU04–HU06 y aceptación formal siguen pendientes.

### 2026-12-04 19:59 America/Lima

- Autor: Codex. Solicitud: preparar los datos para el futuro entrenamiento mediante una simulación derivada de la fuente fija, sin reejecutar HU04–HU06 ni aceptar formalmente los resultados.
- Resultado: se creó `scripts/prepare_fixed_source_simulation.py`, que exige el hash del ZIP, simula cargos desde estado y `dias_mora`, fija fecha de evaluación del escenario, calcula `default_12m` con la rutina común y exporta cohorte, eventos y seis factores con IDs seudonimizados. Se prepararon 52.958 filas: 39.872 clase 0 y 13.086 clase 1. Se excluyeron 29.160 por horizonte, 17.802 por cuotas incompatibles y 80 por edad; la reconstrucción estricta permanece en 0 etiquetas acreditables.
- Archivos: script nuevo, `test/test_fixed_source_simulation.py`, `docs/SIMULACION_FUENTE_FIJA.md`, contrato v2.1, README principal y de Sprint 3, plan, decisiones metodológicas, nota de Fase 2 y esta bitácora. Artefacto local final: `data/derived/simulacion_fija/20261205T005920890184Z_escenario_fijo_v1/`.
- Verificación: 26 pruebas enfocadas aprobadas; dos ejecuciones previas produjeron DataFrames idénticos y manifiestos válidos. Entrenamiento, HU04–HU06 y aceptación formal siguen pendientes.

### 2026-12-04 19:44 America/Lima

- Autor: Codex. Solicitud: fijar la fuente del caso para simulación académica, aplicar la regla ≥30 días / 12 meses, cerrar el contrato con cambios mínimos y mantener pendientes HU04–HU06 y la aceptación formal.
- Resultado: contrato metodológico v2.1 con reglas de fuente, población, fechas, etiqueta y predictores; contrato operativo v1 y flujo de la demo conservados. Se descartó del plan la integración de un dataset real. La regla se reejecutó sobre el ZIP fijo: 100.000 créditos, 70.840 maduros por calendario y 0 etiquetas asignables; entrenamiento deshabilitado.
- Archivos: `training/config/contrato_metodologico_v2.yaml`, comentario de `training/config/data_contract.yaml`, `README.md`, `README_SPRINT3.md`, `PLAN_ESTRATEGICO_DESARROLLO.md`, `docs/decisiones_metodologicas.md`, `docs/FASE2_DATOS_OBJETIVO.md` y esta bitácora. Artefacto local: `data/derived/fase2/20261205T004159Z_5af459fc/` (UTC).
- Verificación: 22 pruebas de etiquetado aprobadas; YAML v2.1 leído correctamente. Reejecución de HU04–HU06 y aceptación formal no realizadas.

### 2026-12-01 00:09 America/Lima

- Autor: Codex. Solicitud: preparar un guion de exposición de máximo cinco minutos con pantallas, archivos y tiempo de ejecución del ejemplo.
- Entregable: `docs/GUION_EXPOSICION_SPRINT2.md`, con recorrido de 4:40, reserva de 45 segundos para ejecutar y abrir el reporte y 20 segundos finales de margen. Incluye preparación previa, comando de consulta por DNI, importes esperados, respaldo y alcance simulado de la calificación.
- Verificación: referencias contrastadas con archivos existentes, comando del generador de reportes e importes del caso SQL. Se reutilizó la evidencia de 113 pruebas aprobadas. El presupuesto de tiempo se presenta como estimación para ensayar.

### 2026-11-30 23:57 America/Lima

- Autor: Codex. Solicitud: preparar un SQL con casos sintéticos para ejecución manual y generar un reporte básico de presentación, probándolo en SQL Server.
- Se agregó `database/sql/CASOS_PRUEBA_REPORTE_SPRINT2.sql`, con esquema `demo_rest_s2`, ocho clientes, ocho solicitudes, finanzas y porcentajes ficticios. La consulta resuelve DNI/RUC, selección de solicitud y estados pendientes. El cálculo descuenta gastos y cuotas una sola vez y filtra por disponibilidad financiera.
- Se agregó `scripts/report_credit_demo.py`, que consulta el procedimiento y guarda HTML y JSON. README incluye instrucciones de carga y consulta. Las calificaciones son fixtures marcados como simulados. Modelo y servicio REST siguen pendientes.
- Verificación: suite de 113 pruebas aprobada y prueba SQL repetida tras endurecer la comprobación de errores esperados. Se probó carga doble, ambos documentos, cinco rangos, diez valores de frontera, importes, datos futuros, selección de solicitud, información ausente y documentos inválidos. Se generaron ocho reportes en `reports/demo_rest/verificacion_sql/`. La transacción SQL se revirtió y se comprobó la ausencia del esquema tras terminar. Evidencias JUnit en `reports/demo_rest/pruebas_completas.xml` y `pruebas_sql.xml`.

### 2026-11-30 22:31 America/Lima

- Codex verificó la consulta por documento y el resumen mensual previsto para el servicio REST. En la BD conectada encontró cero RUC informados y tablas de finanzas y pagos vacías. En la entrega sintética comprobó 74.028 RUC distintos, cero DNI de ocho dígitos y 100.000 créditos ya desembolsados.
- Para los 100.000 créditos, la referencia financiera fue la última disponible al evaluar y el saldo cuadró al céntimo tras descontar gastos y cuotas una sola vez. Se probó una búsqueda histórica por RUC. Se preparó por chat una solicitud de datos de prueba para DNI y solicitudes pendientes. Evidencia agregada en `reports/punto1/20261201T033154Z/verificacion.json`.

### 2026-11-30 22:01 America/Lima

- Codex repitió las pruebas, comprobó la nueva entrega sintética y ejecutó el flujo del README en una carpeta propia para conservar las corridas anteriores.
- Los 81 controles sobre los CSV aprobaron. De 100.000 créditos, 12.969 alcanzaron 30 días de atraso en el primer año. El reconstructor del proyecto coincidió en sus 89.182 etiquetas asignadas y dejó 10.818 créditos con cuotas futuras pendientes. En la BD conectada se confirmaron cero filas de pagos y de información financiera.
- Las 111 pruebas aprobaron con 89,80 % de cobertura de `training`. La demo de los sprints 1 y 2 reservó 1.000 filas para la prueba del Sprint 2. Reporte y evidencias locales en `reports/ejecuciones/20261201T024808Z/REPORTE_SPRINT2.html`.

### 2026-11-30 20:51 America/Lima

- Autor: Codex.
- Solicitud: confirmar primero si se generan reportes, actualizar README y validar los comandos de ejecución tras solicitar la nueva información sintética.
- Resultado: README actualizado con estado vigente, instalación que preserva `.env`, comandos de demo, auditoría y reconstrucción, entradas esperadas y tabla de reportes. Se distingue generación solicitada de datos efectivamente recibidos/validados; comprobación SQL y generador solo muestran resumen en consola, mientras los pipelines generan reportes persistentes. Se explica que la reconstrucción no une automáticamente `pago_cuota.csv`.
- Verificación: ayuda de siete CLI revisada; seis comandos operativos ejecutados satisfactoriamente en un directorio aislado, con comprobación de reportes. Suite de 111 pruebas aprobada; cobertura de `training` 89,80 %, con reportes JUnit XML y JSON generados. Sin modificaciones funcionales ni cargas SQL.
- Archivos modificados: `README.md`, `BITACORA_DESARROLLO.md`. Evidencia local: `reports/verificacion_comandos/20261201T015005Z/`, `reports/tests/resultados.xml`, `reports/tests/cobertura.json`.

### 2026-11-30 20:35 America/Lima

- Autor: Codex.
- Solicitud: revisar los dos SQL de `database/sql`, compararlos brevemente con la BD conectada y preparar por chat un prompt para generar datos académicos faltantes. El usuario indicó trabajar con datos académicos sin obtener información confidencial de la empresa.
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
- Resultado: Fase 1 ejecutada; pruebas completas aprobadas; Sprint 1 y Sprint 2 ejecutados con datos académicos; línea base documentada.
- Archivos modificados o generados: `PLAN_ESTRATEGICO_DESARROLLO.md`, `docs/LINEA_BASE_FASE1.md`, `BITACORA_DESARROLLO.md`, datos y artefactos locales de la ejecución.
- Código funcional: sin cambios.
