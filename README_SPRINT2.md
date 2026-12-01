# Sprint 2: selección de variables y revisión del objetivo predictivo

> **Actualización 30/11/2026:** las aclaraciones de negocio sustituyen la interpretación de pagos y la procedencia anteriores. Los conteos candidatos v1 quedan retirados como evidencia vigente. Consultar el [informe de cierre](docs/CIERRE_SPRINT2_2026-11-30.md); el Sprint 2 no tiene aceptación integral.

La regla **2.0.0** utiliza evidencia explícita de ejecución; rechaza la
inferencia de cobros desde `fecha_pago` y deriva parciales a revisión manual.
La reejecución de los 100.000 créditos deja todas las etiquetas sin asignar
por evidencia insuficiente. Se aprobaron **111 pruebas** y se midió
**89,80 % de cobertura de `training`**. El detalle que sigue del 27/11 queda
como antecedente; sus 30.100/40.740 candidatos no son resultados vigentes.

**Estado documentado al 27/11/2026, America/Lima.** Este README reúne la base
experimental de HU04–HU06 y los cambios de Fase 2 realizados sobre datos,
fuentes y reconstrucción de la etiqueta. Sprint 2 y Fase 2 pertenecen a dos
organizaciones del trabajo distintas: la implementación de las historias
no implica que la fase metodológica esté cerrada.

La tesis conserva el objetivo **`default_12m`: atraso de al menos 30 días
durante los 12 meses calendario posteriores al desembolso**, evaluando el
riesgo en originación. La Fase 2 permanece abierta por la validación de
pagos, cobertura, población simulada y variables disponibles en originación.

## Cambios realizados

| Componente | Implementación y resultado | Estado |
|---|---|---|
| HU04: Boruta | `BorutaPy` con Random Forest; registra variables confirmadas, tentativas, rechazadas y ranking. | Implementado en la base numérica sintética. |
| HU05: RFECV | Refina las variables confirmadas con validación agrupada por cliente e imputación dentro de cada fold interno. | Implementado; Average Precision es criterio interno de selección. |
| HU06: SMOTE-ENN | Imputación y escalado ajustados con entrenamiento; remuestreo exclusivo de entrenamiento. | Implementado; validación y test conservan sus filas y etiquetas. |
| Auditoría de SQL Server | Consultas `SELECT` fijas de metadatos y agregados; revisa etiquetas, temporalidad, cobertura, población e integridad. | Ejecutada sobre la BD sintética, sin modificarla. |
| Parámetros y fuentes | Copia íntegra del CSV recibido, hash SHA-256, revisión de referencias y separación entre valores declarados oficiales, reglas y supuestos. | Revisión documental realizada; verificación de citas parcial. |
| Reconstrucción de 12 meses | Procedimiento independiente desde créditos y cuotas, con controles de cronograma, pagos y horizonte. | Ejecutado; genera etiquetas candidatas condicionadas a supuestos. |
| Trazabilidad | Plan, decisiones metodológicas, matriz de trazabilidad y bitácora actualizados. | Fase 2 y brecha de HU07 conservadas como pendientes. |

El usuario confirmó que no conserva el generador original del dataset
relacional. La reconstrucción nueva es determinista para las mismas entradas,
versión del algoritmo, pandas y clave de seudonimización; no reproduce el
generador original ni acredita la semilla 42 declarada para aquel dataset.

## Definiciones que deben mantenerse separadas

| Fuente o resultado | Etiqueta | Evento y horizonte |
|---|---|---|
| Demo de HU04–HU06 | `default_12m` | Etiqueta simulada del contrato de laboratorio; no reconstruida desde pagos. |
| BD sintética original | `target_incumplimiento` | ≥1 día de atraso en los 90 días posteriores a `fecha_snapshot`, según la descripción recibida. |
| Reconstrucción desde cuotas | `default_12m_candidato` | ≥30 días durante los primeros 12 meses desde desembolso, bajo supuestos explícitos de pagos. |

La decisión confirmada fue conservar el objetivo de 12 meses de la tesis y
adaptar los datos. La etiqueta de 90 días no se renombra como `default_12m`.
La reconstrucción conserva `objetivo_default_12m_validado = false` y
`uso_entrenamiento_habilitado = false`; no produce la columna final validada
del contrato de entrenamiento.

## Archivos principales

| Archivo | Responsabilidad |
|---|---|
| [training/sprint2.py](training/sprint2.py) | Boruta, RFECV, SMOTE-ENN y particiones agrupadas. |
| [training/run_sprint2.py](training/run_sprint2.py) | Ejecutor de laboratorio y persistencia de resultados. |
| [training/config/sprint2.yaml](training/config/sprint2.yaml) | Semilla, variables numéricas, folds y parámetros. |
| [scripts/audit_phase2_database.py](scripts/audit_phase2_database.py) | Auditoría agregada de BD y registro del hash del archivo de parámetros. |
| [training/labeling.py](training/labeling.py) | Reconstrucción candidata y controles de calidad de créditos/cuotas. |
| [scripts/reconstruct_default12m.py](scripts/reconstruct_default12m.py) | Lectura de ZIP o carpeta y exportación de candidatos seudonimizados. |
| [docs/fuentes/parametros_y_fuentes_original.csv](docs/fuentes/parametros_y_fuentes_original.csv) | Copia íntegra del archivo de parámetros recibido. |
| [test/test_sprint2.py](test/test_sprint2.py) | Pruebas de selección, remuestreo, particiones y persistencia. |
| [test/test_phase2_database_audit.py](test/test_phase2_database_audit.py) | Pruebas de auditoría, procedencia de parámetros y fallos controlados. |
| [test/test_default12m_labeling.py](test/test_default12m_labeling.py) | Fronteras temporales, pagos, calidad y exportación de candidatos. |

## Instalación y ejecución

Entorno de referencia: Windows y Python 3.12. Ejecutar desde la raíz del
repositorio, con el entorno `.venv` creado según el [README principal](README.md).

```powershell
& .\.venv\Scripts\python.exe -m pip install -r requirements-sprint2.txt
```

### 1. Demo sintética de HU04–HU06

```powershell
& .\.venv\Scripts\python.exe scripts/generate_synthetic_dataset.py --n 5000 --seed 42 --out data/source/solicitudes_demo.csv
$env:RISK_PSEUDO_SALT = 'solo-prueba-local-datos-sinteticos'
& .\.venv\Scripts\python.exe -m training.run_sprint2 --demo --source .\data\source\solicitudes_demo.csv
```

`--demo` declara la procedencia sintética y es obligatorio. La configuración
predeterminada usa semilla 42, 5 folds para reservar test, 3 externos y 3
internos. Se puede indicar otra configuración mediante `--config`.

El recorrido reserva test por cliente y vuelve a ajustar selección,
imputación, escalado y remuestreo en cada entrenamiento externo. El ajuste
final utiliza solo desarrollo. Agrupar clientes no sustituye la validación
temporal y la curva de RFECV no mide desempeño predictivo final.

### 2. Auditoría de la BD sintética

Requiere la configuración local `.env`, las dependencias de BD y .NET
Framework según la [guía de conexión](docs/conexion_bd.md).

```powershell
& .\.venv\Scripts\python.exe -m pip install -r requirements-database.txt
& .\.venv\Scripts\python.exe -m scripts.check_db_connection --json
& .\.venv\Scripts\python.exe -m scripts.audit_phase2_database
```

La auditoría consulta el esquema fijo `dbo` y guarda metadatos/agregados en
`reports/fase2/<fechaUTC>_<id>/auditoria_bd.json`. Admite `--env-file`,
`--output-root` y `--parameters-file`; este último usa por defecto la copia
de parámetros versionada. `estado_ejecucion: OK` acredita ejecución técnica,
no aceptación del objetivo ni del contrato definitivo.

### 3. Reconstrucción candidata desde el ZIP conservado

Sustituir la ruta del ZIP por su ubicación local. El ejemplo de clave es
exclusivamente para estos datos sintéticos.

```powershell
$env:RISK_PSEUDO_SALT = 'solo-reconstruccion-local-sintetica'
& .\.venv\Scripts\python.exe -m scripts.reconstruct_default12m `
  --source-zip C:\ruta\dataset_crediticio_sintetico_100k.zip `
  --cutoff 2026-08-31
```

También admite `--source-dir` para una carpeta con `credito.csv` y
`cuota.csv`, o `--output-root` para cambiar el destino. No requiere conexión
a SQL Server. Lee entradas concretas del ZIP sin extraerlo.

La regla considera cuándo cada cuota alcanza 30 días desde su vencimiento
dentro del primer año: pago total al día 29 no alcanza el umbral; al día 30
sí. Un abono parcial no cancela el saldo. Los créditos sin año completo al
corte quedan sin etiqueta, incluso si ya presentaron un evento.

## Evidencia de ejecución

### Base experimental HU04–HU06

La [línea base del 14/11/2026](docs/LINEA_BASE_FASE1.md) registró 4.000 filas
de desarrollo y 1.000 de prueba, tres folds externos y cuatro variables
finales: `antiguedad_negocio_meses`, `n_entidades_sbs`, `deuda_total_sbs` y
`max_dias_atraso_12m`. Ese resultado corresponde a la demo, no a una selección
definitiva para la tesis.

Cada ejecución deja en `artifacts/sprint2/<fechaUTC>_<id>/` el reporte JSON,
rankings y curva de selección, balance de clases, particiones Parquet,
preparador serializado y manifiestos. `preparacion_sprint2.joblib` contiene
transformaciones y selección; no es un clasificador XGBoost.

### Reconstrucción del 27/11/2026

| Control | Resultado |
|---|---:|
| Créditos de entrada | 100.000 |
| Cuotas de entrada | 1.675.637 |
| Créditos con horizonte completo por calendario | 70.840 |
| Positivos candidatos | 30.100 |
| Negativos candidatos, condicionados a los supuestos de pagos | 40.740 |
| Sin etiqueta por horizonte incompleto | 29.160 |
| Positivos maduros observados en historial que coinciden con la reconstrucción | 456 de 456 |

Salida local registrada: `data/derived/fase2/20261128T010059Z_0a0ea9e9/`.
Incluye `default_12m_candidatos.parquet`, su manifiesto,
`reconstruccion.json` y el contraste adicional `contraste_historial.json`.
Los identificadores de cliente y crédito del derivado están seudonimizados.
Los datos y artefactos generados permanecen excluidos de Git.

La concordancia de los 456 positivos no certifica negativos. Estos dependen
de que los montos sean acumulados al corte, la fecha de pago total represente
cancelación efectiva y no existan reversos, reprogramaciones o movimientos
omitidos. El [procedimiento detallado](docs/RECONSTRUCCION_DEFAULT12M.md)
documenta esos supuestos y los controles realizados.

## Pruebas y verificación

La última ejecución funcional registrada el 27/11/2026 terminó con
**109 pruebas aprobadas**, incluidas 11 de auditoría y 20 de reconstrucción.
Persisten cuatro `FutureWarning` del `TargetEncoder` existente.

```powershell
& .\.venv\Scripts\python.exe -m pytest -q -p no:cacheprovider
```

Las pruebas usan datos sintéticos y dobles; no requieren SQL Server ni
credenciales. Cubren algoritmos reales, separación por cliente, test sin
ajustes ni remuestreo, validación dentro de folds, fronteras del objetivo,
año bisiesto, pagos parciales, cronogramas inválidos, integridad,
seudonimización, determinismo y fallos sin artefactos de éxito.

## Pendientes para el cierre

1. Acreditar la semántica de pagos y el seguimiento necesario para aceptar
   `default_12m`, o garantizarla mediante una nueva simulación auditable.
2. Cerrar el contrato de población simulada RUC 10 y variables disponibles
   en originación; los snapshots de la fuente son posteriores al desembolso.
3. Conciliar las discrepancias de la etiqueta original de 90 días y el
   alcance de obligaciones del cliente frente al contraste por crédito.
4. Completar la verificación de referencias y parámetros. Las curvas
   2020–2025 del sintético son supuestos calibrados, no tasas históricas
   oficiales de Interbank.
5. Alinear las menciones mezcladas a 90 días que permanecen en ejecutores y
   demos cuando se integre la adaptación validada.
6. Verificar evidencia externa de XGBoost v1 antes de declarar HU07
   implementada. Entrenamiento, validación temporal y métricas finales
   AUC-ROC, Recall, F1, KS y Brier Score siguen pendientes.

## Documentación relacionada

- [Guía técnica de HU04–HU06](docs/sprint2_hu04_hu06.md).
- [Informe de Fase 2](docs/FASE2_DATOS_OBJETIVO.md).
- [Revisión de parámetros, fuentes y supuestos](docs/REVISION_PARAMETROS_FUENTES.md).
- [Reconstrucción candidata de 12 meses](docs/RECONSTRUCCION_DEFAULT12M.md).
- [Decisiones metodológicas](docs/decisiones_metodologicas.md) y [matriz de trazabilidad](docs/matriz_trazabilidad.md).
- [Plan estratégico](PLAN_ESTRATEGICO_DESARROLLO.md) y [bitácora de cambios](BITACORA_DESARROLLO.md).
