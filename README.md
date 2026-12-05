# Identificación temprana del riesgo de atraso — UPC

> **Actualización 04/12/2026:** el proyecto usa la fuente fija como simulación académica y no incorporará un dataset de clientes reales. La reconstrucción estricta da 0 etiquetas acreditables; un [escenario derivado reproducible](docs/SIMULACION_FUENTE_FIJA.md) prepara 52 958 etiquetas **simuladas** con seis factores, sin datos SBS. Las reglas están en el [contrato metodológico v2.2](training/config/contrato_metodologico_v2.yaml). HU04–HU06 y la aceptación formal siguen pendientes; el entrenamiento no está habilitado. El [informe anterior](docs/CIERRE_SPRINT2_2026-11-30.md) conserva el diagnóstico histórico.

Proyecto de tesis en desarrollo para estimar, **en la originación de una
solicitud de crédito**, el riesgo de incumplimiento de microempresas
unipersonales (RUC 10). La definición operativa documentada de `default_12m`
es un atraso de al menos 30 días durante los 12 meses posteriores al
desembolso. El proyecto busca
apoyar la gestión preventiva del riesgo en un entorno controlado de
investigación.

## Estado del desarrollo

| Componente | Estado actual |
|---|---|
| Sprint 1 | Ingesta de CSV, validación, seudonimización, análisis exploratorio y preprocesamiento. |
| Conexión SQL Server | Configuración externa, clase de conexión y comprobación de lectura con `SELECT 1`. |
| Fase 2: datos y objetivo | Contrato cerrado; la fuente no acredita cobros, pero la capa derivada prepara un escenario con 52 958 etiquetas simuladas. Entrenamiento y aceptación pendientes. |
| HU04: Boruta | Selección inicial implementada con `BorutaPy` y Random Forest. |
| HU05: RFECV | Refinamiento del subconjunto con validación agrupada por cliente. |
| HU06: SMOTE-ENN | Remuestreo aplicado únicamente al entrenamiento; validación y test conservan sus filas. |

El Sprint 2 es una **base experimental con variables numéricas de datos
sintéticos**. El contrato usa `default_12m`, pero el generador sintético no
demuestra que la etiqueta corresponda a cobros y seguimiento completos durante
los 12 meses posteriores al desembolso. Quedan pendientes la integración de
la fuente fija al pipeline, la acreditación temporal de la etiqueta y de las
variables disponibles en originación, el entrenamiento y evaluación de
XGBoost y el servicio de inferencia. No se dispone todavía de un modelo
validado para evaluar solicitudes. La tesis contempla AUC-ROC, Recall, F1-score, KS
y Brier Score; ninguna de estas métricas finales se calcula en la demo actual.

El trabajo continuará con la **fuente sintética fija del caso** para replicar
escenarios académicos; no se solicitará una nueva fuente ni datos reales de
clientes. La BD y el ZIP conservan una etiqueta de un día de atraso en 90
días, que no equivale al objetivo vigente de 12 meses.

El contraste actual encontró cuotas parciales incompatibles con el flujo y
falta de evidencia de ejecución de cobros. Los candidatos anteriores se
retiraron como evidencia vigente. `fecha_pago` en `cuota` representa
vencimiento; la rutina v2 requiere evidencia explícita del cargo y cobertura
para asignar candidatos. La reconstrucción estricta produjo **0 etiquetas
acreditables**; la [capa derivada](docs/SIMULACION_FUENTE_FIJA.md) simula cargos
y cobertura con supuestos explícitos, sin alterar el ZIP. Las tasas 2020–2025 del diseño anterior son
supuestos, no tasas históricas oficiales de Interbank. Véase el
[informe vigente](docs/CIERRE_SPRINT2_2026-11-30.md).

## Instalación

Entorno de referencia: **Windows y Python 3.12**. El adaptador SQL Server
requiere .NET Framework 4.7.2 o posterior y utiliza `System.Data.SqlClient`
mediante `pythonnet`. La demostración con CSV y las pruebas no necesitan
conexión a la base de datos.

Desde PowerShell:

```powershell
git clone https://github.com/JorAndLRG38/upc_ibk_tesis_py.git
cd upc_ibk_tesis_py
python -m venv .venv
& .\.venv\Scripts\python.exe -m pip install -r requirements-sprint2.txt -r requirements-database.txt
if (-not (Test-Path -LiteralPath .env)) { Copy-Item .env.example .env }
```

Configura `.env` con los valores de tu entorno según la
[guía de conexión](docs/conexion_bd.md). Este archivo es local y está excluido
de Git; `.env.example` contiene únicamente valores de referencia.
El comando anterior conserva un `.env` que ya exista. Ejecuta los comandos
siguientes desde la raíz del repositorio; no requieren activar el entorno
porque utilizan directamente su intérprete.

## Comprobar la conexión a SQL Server

```powershell
& .\.venv\Scripts\python.exe -m scripts.check_db_connection --json
```

Con una configuración válida y un servidor accesible, el resultado esperado
es `{"status":"OK","database":"connected"}`. Esta comprobación ejecuta
`SELECT 1`: no extrae tablas para entrenamiento ni modifica la base de datos.
Este comando muestra JSON en consola; no guarda un reporte automáticamente.

## Ejecutar la demostración

Genera un CSV sintético local y establece la clave de seudonimización para
esa sesión. El valor del ejemplo es exclusivamente para datos académicos;
la clave utilizada con información autorizada debe mantenerse privada y
estable para conservar los mismos seudónimos.

```powershell
& .\.venv\Scripts\python.exe -m scripts.generate_synthetic_dataset --n 5000 --seed 42 --out data/source/solicitudes_demo.csv
$env:RISK_PSEUDO_SALT = 'solo-prueba-local-datos-sinteticos'

# Sprint 1: ingesta, análisis exploratorio y preparación.
& .\.venv\Scripts\python.exe -m training.run_sprint1 --source .\data\source\solicitudes_demo.csv

# Sprint 2: Boruta, RFECV y SMOTE-ENN con particiones propias.
& .\.venv\Scripts\python.exe -m training.run_sprint2 --demo --source .\data\source\solicitudes_demo.csv
```

El Sprint 1 genera datos preparados y reportes en `data/` y `reports/`.
El Sprint 2 crea una carpeta por ejecución en `artifacts/sprint2/`, con
selección de variables, conteos de clases, particiones transformadas,
preparador serializado y manifiestos de integridad. Ese preparador **no es
un clasificador XGBoost**. Los datos, logs y artefactos generados se mantienen
fuera de Git.

El generador anterior crea exclusivamente el CSV plano de la demo; no
reproduce la fuente relacional fija de 100.000 créditos ni completa las tablas
vacías de SQL Server. Sprint 1 no es un prerrequisito de ejecución de Sprint 2:
ambos leen el CSV de origen y Sprint 2 realiza sus propias particiones.

Para elegir otro destino de Sprint 2:

```powershell
& .\.venv\Scripts\python.exe -m training.run_sprint2 --demo `
  --source .\data\source\solicitudes_demo.csv `
  --config .\training\config\sprint2.yaml `
  --output-root .\artifacts\sprint2
```

## Auditar la base de datos

Con `.env` configurado:

```powershell
& .\.venv\Scripts\python.exe -m scripts.audit_phase2_database `
  --output-root .\reports\fase2
```

Ejecuta consultas `SELECT` sobre el esquema fijo `dbo` y registra metadatos,
conteos y controles de calidad. Usa por defecto la copia de parámetros en
`docs/fuentes/parametros_y_fuentes_original.csv`; permite seleccionar otra
mediante `--parameters-file`. El estado técnico `OK` no acredita aceptación
de etiquetas ni disponibilidad de datos para entrenamiento.

Los SQL en `database/sql/` son referencias de estructura y carga de correos;
no se ejecutan desde estos comandos ni generan los cobros y finanzas faltantes.
La fuente fija conserva esas brechas; no se habilita su integración al
entrenamiento solo por completar una consulta o cambiar nombres de columnas.

## Reconstruir candidatos desde CSV o ZIP

Este procedimiento no requiere conexión a SQL Server. Sustituye la ruta del
ZIP por la del archivo que conserves y utiliza el corte documentado para esa
versión. El corte del ejemplo corresponde al dataset histórico.

```powershell
$env:RISK_PSEUDO_SALT = 'solo-reconstruccion-local-sintetica'
& .\.venv\Scripts\python.exe -m scripts.reconstruct_default12m `
  --source-zip C:\ruta\dataset_crediticio_sintetico_100k.zip `
  --cutoff 2026-08-31 `
  --output-root .\data\derived\fase2
```

Alternativa con una carpeta extraída:

```powershell
& .\.venv\Scripts\python.exe -m scripts.reconstruct_default12m `
  --source-dir C:\ruta\dataset_crediticio_sintetico_100k `
  --cutoff 2026-08-31
```

La carpeta o el ZIP deben contener `credito.csv` y `cuota.csv` en su raíz.
`--source-dir` y `--source-zip` son excluyentes. La versión actual lee evidencia
de cobro de las columnas `fecha_ejecucion_cargo` y
`cargo_no_ejecutado_confirmado` de `cuota.csv`; para candidatos negativos
requiere además `cobertura_completa` y `fecha_fin_observacion` en `credito.csv`.
Estos campos deben provenir de evidencia o de la simulación documentada.
El comando aún no une automáticamente `pago_cuota.csv` ni acepta cualquier
estructura relacional sin adaptación.

El ZIP histórico puede ejecutarse para diagnóstico, pero con la regla v2
sus 100.000 créditos quedan sin etiqueta acreditable. Un código de salida 0
indica que terminó el proceso, no que existan etiquetas aceptadas. Los
parciales se derivan a revisión y las salidas conservan
`uso_entrenamiento_habilitado = false`.

## Reportes generados

**Sí: las ejecuciones exitosas de los pipelines, la auditoría y la
reconstrucción guardan reportes en disco.** No generan todavía un informe de
desempeño XGBoost ni métricas predictivas finales.

| Ejecución | Reporte o salida | Ubicación predeterminada |
|---|---|---|
| Generador de demo | CSV y resumen en consola; sin reporte JSON propio | `data/source/solicitudes_demo.csv` con el comando mostrado |
| Comprobación SQL | JSON en consola; sin archivo automático | Salida del comando `--json` |
| Sprint 1: EDA | `eda_summary.json`, tablas CSV y figuras | `reports/eda/` |
| Sprint 1: preparación | `preparation_report.json`, diccionario y datos preparados | `data/prepared/` |
| Sprint 1: resumen general | JSON en consola y registro JSONL | `logs/pipeline_log.jsonl` |
| Sprint 2 | `reporte_sprint2.json`, `LEER_RESULTADOS.md`, selección, balance y manifiestos | `artifacts/sprint2/<fechaUTC>_<id>/` |
| Auditoría de BD | `auditoria_bd.json` | `reports/fase2/<fechaUTC>_<id>/` |
| Reconstrucción v2 | `reconstruccion.json`, candidatos Parquet y manifiesto | `data/derived/fase2/<fechaUTC>_<id>/` |
| Pruebas con el comando de cobertura siguiente | `resultados.xml` y `cobertura.json` | `reports/tests/` |

Sprint 2 imprime `directorio`, la auditoría imprime `reporte` y la
reconstrucción imprime `directorio` para localizar las salidas. Sus carpetas
por ejecución conservan resultados anteriores. Sprint 1 reutiliza los
destinos fijos de EDA/preparación y puede reemplazar esos archivos; los logs
JSONL acumulan registros. Los reportes y datos generados están excluidos de
Git. Ante un error, comprobar el código de salida y no interpretar una
salida parcial o un reporte antiguo como una ejecución correcta.

## Pruebas

Para presentar una prueba inicial en Google Colab, sube
[`notebooks/demo_sprint2_colab.ipynb`](notebooks/demo_sprint2_colab.ipynb).
Incluye el código necesario y genera datos académicos sin depender de GitHub
ni SQL Server. También está disponible el
[script autónomo](colab/demo_sprint2_colab.py) y la
[guía de ejecución](docs/demo_colab.md).

```powershell
& .\.venv\Scripts\python.exe -m pytest
```

Las pruebas usan datos académicos y dobles de conexión; no requieren
credenciales de una base bancaria. Incluyen validación de datos,
seudonimización, configuración de conexión, selección de variables y
controles para que el remuestreo no altere validación ni test.

Para guardar también un reporte de pruebas y cobertura:

```powershell
& .\.venv\Scripts\python.exe -m pytest -q -p no:cacheprovider `
  --junitxml=reports/tests/resultados.xml `
  --cov=training --cov-report=term-missing `
  --cov-report=json:reports/tests/cobertura.json --cov-fail-under=70
```

El mínimo del 70 % se aplica aquí al paquete `training`, no a toda la
aplicación. Las pruebas no acreditan por sí solas la validez metodológica del
dataset. Los argumentos de los comandos se contrastaron con sus CLI y se
verificó la generación de reportes mediante ejecuciones aisladas.

Verificación ejecutada el **30/11/2026**: seis comandos operativos finalizaron
con código 0; los reportes esperados se comprobaron en disco. La suite aprobó
**111 pruebas**, con **89,80 % de cobertura de `training`**. La evidencia local
de los comandos está en
`reports/verificacion_comandos/20261201T015005Z/resumen_verificacion.json`;
el nombre de la carpeta utiliza UTC. Estas ejecuciones comprobaron el flujo
de laboratorio y la fuente histórica fija, sin acreditar etiquetas para
entrenamiento.

## Casos sintéticos para presentar el reporte individual

Ejecuta todo el archivo [CASOS_PRUEBA_REPORTE_SPRINT2.sql](database/sql/CASOS_PRUEBA_REPORTE_SPRINT2.sql)
en SSMS, conectado al servidor del proyecto. Crea el esquema `demo_rest_s2`
en `upc_risk_model_db`, ocho clientes ficticios y ocho solicitudes pendientes.
El script contiene todos los datos y puede repetirse. Requiere permisos de creación
de esquema, tablas y procedimiento. Esta demo tiene fecha de evaluación 31/08/2026.

Consulta desde SSMS para obtener el resultado tabular:

```sql
EXEC demo_rest_s2.consultar 'DNI', '99000001', NULL;
EXEC demo_rest_s2.consultar 'RUC', '10990000010', NULL;
```

Después de ejecutar el SQL manualmente, genera el reporte básico HTML y JSON
desde la raíz del proyecto usando la conexión `.env`:

```powershell
& .\.venv\Scripts\python.exe -m scripts.report_credit_demo --tipo DNI --documento 99000001
& .\.venv\Scripts\python.exe -m scripts.report_credit_demo --tipo RUC --documento 10990000010
& .\.venv\Scripts\python.exe -m scripts.report_credit_demo --tipo DNI --documento 99000007 --solicitud 107
```

Cada comando imprime la ruta de `reporte.html`, dentro de `reports/demo_rest/`.
El documento muestra cliente, solicitud, mes financiero, ingresos, gastos,
cuotas totales, pagadas y vigentes, pago mensual de obligaciones, saldo disponible,
cuota propuesta, porcentaje simulado, resultado y
un texto fijo de mejora. Las calificaciones y decisiones son fixtures ficticios
para presentar el formato. La integración del modelo y el endpoint REST quedan pendientes.

| DNI de prueba | Caso |
|---|---|
| `99000001` | 92 %, califica simulado |
| `99000002` | 84 %, califica simulado |
| `99000003` | 72 %, no califica simulado |
| `99000004` | 55 %, no califica simulado |
| `99000005` | 30 %, no califica simulado |
| `99000006` | Información financiera pendiente |
| `99000007` | Elegir solicitud 107 u 108 |
| `99000008` | Sin solicitud pendiente |

«Cuotas vigentes» es una cantidad: cuotas totales menos cuotas pagadas. En el
caso `99000001`, son `24 − 6 = 18`. El importe `S/ 500,00` se muestra aparte
como pago mensual de obligaciones vigentes. Los gastos excluyen ese pago;
el saldo disponible descuenta gastos y pagos mensuales una sola vez. Un segundo
campo descuenta además la cuota propuesta. Si el esquema de demostración ya
estaba instalado, vuelve a ejecutar el SQL completo para agregar los planes de
cuotas y actualizar la consulta.
La referencia de agosto disponible en septiembre permite verificar que se usa
solo información disponible al evaluar. Los datos de la demo tienen tablas
propias y sus identificadores se resuelven dentro de `demo_rest_s2`.

La prueba SQL optativa carga o actualiza los casos dentro de una transacción,
verifica las consultas y genera ejemplos HTML antes de revertirla. Puede
ejecutarse con el esquema de demo instalado o ausente:

```powershell
$env:UPC_TEST_SQL_DEMO = '1'
& .\.venv\Scripts\python.exe -m pytest test/test_report_credit_demo.py -q -p no:cacheprovider
Remove-Item Env:UPC_TEST_SQL_DEMO
```

## Documentación

- [Plan estratégico y fases pendientes](PLAN_ESTRATEGICO_DESARROLLO.md).
- [Revisión vigente de cierre del Sprint 2](docs/CIERRE_SPRINT2_2026-11-30.md).
- [Fase 2: auditoría de la BD, objetivo y contrato pendiente](docs/FASE2_DATOS_OBJETIVO.md).
- [Revisión del archivo de parámetros, fuentes y supuestos](docs/REVISION_PARAMETROS_FUENTES.md).
- [Reconstrucción candidata de `default_12m` desde los CSV conservados](docs/RECONSTRUCCION_DEFAULT12M.md).
- [Matriz de trazabilidad entre tesis y repositorio](docs/matriz_trazabilidad.md).
- [Decisiones metodológicas y cuestiones abiertas](docs/decisiones_metodologicas.md).
- [Línea base verificada de la Fase 1](docs/LINEA_BASE_FASE1.md).
- [Bitácora de desarrollo](BITACORA_DESARROLLO.md).
- [Sprint 1 y trazabilidad de historias](docs/README_SPRINT1.md).
- [Sprint 2: cambios, ejecución, evidencias y pendientes](README_SPRINT2.md).
- [Sprint 3: alcance, brechas y prueba individual por comando](README_SPRINT3.md).
- [Escenario reproducible derivado de la fuente fija](docs/SIMULACION_FUENTE_FIJA.md).
- [Guía de ejecución del Sprint 1](docs/guia_run_sprint1.md).
- [Configuración y comprobación de SQL Server](docs/conexion_bd.md).
- [Sprint 2: implementación, evidencias y límites de HU04–HU06](docs/sprint2_hu04_hu06.md).

Los PDF de exposición, exportaciones del notebook y entregables de datos
permanecen como archivos locales; no forman parte de esta publicación del
código. El notebook se versiona sin sus salidas de ejecución.
