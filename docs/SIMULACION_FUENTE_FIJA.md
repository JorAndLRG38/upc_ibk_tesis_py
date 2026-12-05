# Preparación del escenario derivado de la fuente fija

**Estado al 04/12/2026:** datos preparados para experimentar dentro de una
simulación académica. Se aceptó la regla de cobros del escenario, se mantienen
excluidas las cuotas incompatibles y se fijan seis factores sin datos SBS.
No se han reejecutado HU04–HU06 ni aceptado formalmente las etiquetas o un
modelo. El ZIP original permanece intacto.

## Cómo reproducir la preparación

Desde la raíz del proyecto en PowerShell, con el entorno `.venv` instalado:

```powershell
$env:RISK_PSEUDO_SALT = 'solo-simulacion-academica-fuente-fija'
& .\.venv\Scripts\python.exe -m scripts.prepare_fixed_source_simulation `
  --source-zip 'C:\Users\jorAN\Downloads\dataset_crediticio_sintetico_100k.zip' `
  --cutoff 2026-08-31
Remove-Item Env:RISK_PSEUDO_SALT
```

El comando exige el SHA-256 `29db76791c76b09ba65a53ad8f9e5c0141256a463ffb1d91f25d9e14edefd014`
del ZIP fijado. No modifica los CSV ni SQL Server. Crea una carpeta nueva en
`data/derived/simulacion_fija/` y guarda `preparacion.json`, tres Parquet y
manifiestos SHA-256. Los IDs de cliente y crédito se seudonimizan; no se
guardan nombres, DNI ni RUC. Para repetir exactamente los seudónimos se debe
usar la misma sal local.

## Reglas del escenario

La fecha de evaluación **se simula** como el día anterior al desembolso. El
crédito es la unidad y el objetivo sigue siendo atraso de **al menos 30 días
en los 12 meses calendario posteriores al desembolso**, con aniversario
inclusivo. Solo se consideran créditos cuyo aniversario no excede el corte.

Para las cuotas del primer año, `PAG` con importe completo produce una fecha
de cargo **simulada** igual a `fecha_vencimiento + dias_mora`; `VEN` sin pago
permanece impaga. Créditos con cuota `PAR`, `PEN`, importes incompatibles o
cronograma incompleto se excluyen. La `fecha_pago` original no se interpreta
como ejecución: el escenario usa el vencimiento canónico y registra cuántas
filas originales tenían fechas discrepantes. La cobertura hasta el
aniversario se declara **dentro del escenario**, no como observación de la
empresa. La regla de etiquetado común está en
[`training/labeling.py`](../training/labeling.py).

Los seis factores del dataset son edad a la fecha simulada; monto solicitado
**simulado** igual al desembolsado; plazo y TEA asumidos conocidos al evaluar;
número de créditos desembolsados antes de evaluar; y máximo atraso registrado
en el historial de *otros* créditos del cliente durante los doce meses previos.
Un cero en este último factor significa «ningún atraso previo observado en los
cortes disponibles», no prueba de historial perfecto. Ingreso, ventas, SBS,
antigüedad del negocio y dirección no se inventan ni se sustituyen por
snapshots posteriores. Los datos SBS quedan fuera del proyecto por decisión
del equipo. El [contrato metodológico](../training/config/contrato_metodologico_v2.yaml)
registra la excepción explícita del proxy de monto para este escenario.

## Decisiones y revisión pendiente

- **Cobros:** se acepta el mapeo `PAG` completo a fecha simulada y `VEN` a
  impago simulado. Es una regla de escenario, no un registro de cobro real.
- **Cuotas incompatibles:** se mantienen excluidos los 17 802 créditos del
  primer año con estados o importes incompatibles; no se transforman pagos
  parciales en pagos completos.
- **Fechas discrepantes:** las 142 264 diferencias entre `fecha_pago` original
  y `fecha_vencimiento` quedan **pendientes de revisión**. La normalización
  actual se limita a la copia derivada y es provisional; el reporte de cada
  ejecución conserva el conteo y el estado de revisión. La aceptación formal
  del escenario depende de resolver esta discrepancia.
- **Factores:** se conservan exactamente los seis listados arriba. No se
  incorporan ni generan datos SBS.

Los **29 160 créditos con horizonte incompleto** permanecen en
`cohorte_simulada.parquet` con etiqueta nula. Con el corte fijo 31/08/2026 no
han transcurrido doce meses desde su desembolso, por lo que no pueden entrar
al entrenamiento supervisado bajo la regla vigente. Se pueden mostrar como
expedientes aún sin resultado final en una consulta individual. Para
etiquetarlos habría que crear **otra versión del escenario** que simule los
cobros y la cobertura después del corte hasta cada aniversario, con reglas
propias para las cuotas futuras. Eso aumentaría los supuestos del experimento;
por ahora se conserva la exclusión.

## Resultado comprobado

La ejecución repetida sobre el ZIP fijo y el corte 31/08/2026 produjo:

| Estado | Créditos |
|---|---:|
| Fuente | 100 000 |
| Horizonte incompleto | 29 160 |
| Cuota incompatible en el primer año | 17 802 |
| Edad fuera del rango del contrato | 80 |
| Dataset del escenario | **52 958** |
| Etiqueta simulada `0` | 39 872 |
| Etiqueta simulada `1` | 13 086 |

El escenario genera 618 667 eventos de cuota derivados. Encontró 142 264
filas del primer año en las que `fecha_pago` original difiere del vencimiento;
se normalizan **solo en la copia del escenario**, quedan pendientes de
revisión y el conteo queda visible en el reporte. Las ejecuciones repetidas
dieron los mismos tres DataFrames y sus
manifiestos de integridad se verificaron. La salida comprobada está en
`data/derived/simulacion_fija/20261205T011214534990Z_escenario_fijo_v1/`.

`dataset_entrenamiento_simulado.parquet` contiene una fila por crédito
elegible, los seis factores, `default_12m`, fechas y seudónimos. El nombre del
archivo indica su uso previsto; **el entrenamiento aún no está habilitado**.
`cohorte_simulada.parquet` conserva los estados de los 100 000 créditos, y
`eventos_cobro_simulados.parquet` permite revisar el cálculo por cuota.

La reconstrucción estricta, sin suponer fechas de cargo ni cobertura, sigue
produciendo **0 etiquetas acreditables**. Los 52 958 casos etiquetados existen
únicamente bajo los supuestos descritos aquí. Un modelo entrenado con ellos
aprendería el escenario; sus métricas no medirían desempeño en una cartera
real. La reejecución de Boruta, RFECV y SMOTE-ENN, el adaptador al pipeline y
la aceptación formal permanecen pendientes.
