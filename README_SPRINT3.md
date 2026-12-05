# Sprint 3: contraste con TB3 y prototipo de evaluación por documento

**Revisión al 04/12/2026:** contraste del TB3 recibido con el repositorio. Este
archivo describe el avance comprobable, el alcance propuesto del Sprint 3 y los
cambios necesarios para mostrar un prototipo. La consulta individual existente
usa datos y porcentajes ficticios; todavía no evalúa los factores con un modelo
predictivo ni calcula una puntuación a partir de ellos.

**Estado de cierre:** hay un dataset derivado reproducible para el escenario
académico, pero Sprint 3 continúa abierto. La revisión de fechas discrepantes,
la integración y reejecución de HU04–HU06, el entrenamiento y comparación de
HU07–HU09 y la aceptación de sus evidencias siguen pendientes. Los créditos
sin horizonte completo permanecen sin etiqueta.

## Alcance que rige este README

La sección **4.3, «Desarrollo del Sprint 3: Entrenamiento y evaluación
comparativa del modelo»**, del documento
`TB3-261-2097-02-YL-u202316942-u201922641.docx` (archivo recibido el
04/12/2026) define como objetivo una versión ajustada y reproducible de XGBoost
y un reporte que la compare con modelos de referencia. Prioriza **HU07,
HU08 y HU09** y reserva trabajo para cerrar las verificaciones pendientes de
**HU04–HU06**. Su planificación propone 52 horas de tareas técnicas más 8
horas de reserva; son estimaciones por validar con el equipo, no avance ganado.

El Product Backlog y roadmap de 3.2.6–3.2.7 todavía ubican HU10–HU12 en el
Sprint 3. La arquitectura de 3.3.1 promete factores explicativos y sustitución
de reglas por XGBoost en ese sprint; el inicio del capítulo 4 también le
atribuye explicabilidad. En cambio, 4.3.1 traslada **explicabilidad y consulta
individual al siguiente sprint**. Hay que corregir el TB3 para que sus tablas,
arquitectura temporal y texto de avance reflejen un mismo compromiso. Este
README usa 4.3.1 para los criterios de cierre del Sprint 3 y conserva la
consulta por documento como **demostración adicional del flujo solicitado**,
sin dar por aceptadas HU10–HU12.

También hay una discrepancia de evidencia: 4.2 describe un código XGBoost y
primeras pruebas del Sprint 2; en este repositorio no se encuentra el
entrenador, su artefacto, los registros de ejecución ni las métricas que
permitirían reproducirlas. Es posible que ese trabajo exista fuera de este
checkout; debe localizarse e integrarse o corregirse la afirmación en TB3.
No se puede tratar el texto del documento como prueba de una funcionalidad.

**Decisión de alcance del 04/12/2026:** el proyecto utilizará la fuente fija
del caso como **simulación académica**. Se descarta obtener o integrar un
dataset de clientes reales. Las reglas de población, originación, etiqueta,
pagos, disponibilidad y exclusión quedan definidas en el
[contrato metodológico v2.2](training/config/contrato_metodologico_v2.yaml).
Cerrar estas reglas no convierte en válidos los campos ausentes ni habilita el
entrenamiento. La reejecución de HU04–HU06 y la aceptación formal de datos y
resultados permanecen pendientes por indicación del equipo.

**Preparación nueva:** el [escenario derivado de la fuente fija](docs/SIMULACION_FUENTE_FIJA.md)
construye fechas de cargo **simuladas** a partir de estados y días de mora del
ZIP, aplica la regla `default_12m` y guarda 52 958 filas con seis factores
de originación simulada. No cambia el ZIP ni adopta su objetivo físico de
90 días. El archivo preparado permite la siguiente experimentación, pero no
se ha conectado ni ejecutado HU04–HU06 con él y
`uso_entrenamiento_habilitado` permanece en `false`.
Los 29 160 créditos sin doce meses completos permanecen **sin etiqueta** en
la cohorte y fuera del dataset de entrenamiento; no se simularán resultados
posteriores al corte para incluirlos. La regla de cobros del escenario está
aceptada, se conservan las exclusiones por cuotas incompatibles, se usan solo
los seis factores acordados y no se usan datos SBS. Las discrepancias entre
`fecha_pago` y `fecha_vencimiento` siguen pendientes de revisión.

## Qué se quiere mostrar en esta etapa

El entregable inmediato es un **prototipo de investigación**, no una versión
final ni una decisión crediticia de Interbank. Debe permitir ingresar un DNI
ficticio (o RUC 10 ficticio), recuperar una solicitud de prueba y mostrar qué
datos y factores estarían disponibles al evaluarla. Debe presentar un resumen
de los resultados experimentales realmente obtenidos, sus límites, y cómo
funcionaría la futura evaluación individual. La probabilidad de
`default_12m = 1` solo podrá mostrarse como resultado del modelo cuando haya
datos, contrato, entrenamiento y validación acreditados.

El flujo mínimo para la demostración es: **documento → cliente sintético →
solicitud pendiente → información disponible a la fecha de evaluación →
factores calculables → reporte**. Si hay varias solicitudes se elige una; si
falta información crítica se informa qué falta. El documento es una clave de
búsqueda, nunca una variable predictora. La consulta por comando ya cubre
parte de este recorrido; todavía no existe un formulario ni un servicio REST
en este repositorio.

La **Figura 8 de 3.2.4** dibuja un campo para ingresar el ID, una ficha de
resultado, factores SHAP/LIME, histórico y exportación. Es un prototipo de
baja fidelidad: su 23 %, la versión «XGBoost v1.2», las direcciones de los
factores y los registros del histórico son ilustrativos. Para esta etapa,
la entrada por comando y el reporte individual demuestran el recorrido
mínimo; un campo visual para el ID sería una mejora de presentación. La carga
por lotes, el histórico, las exportaciones y la explicación del modelo se
tratarán según sus historias y datos disponibles, sin simular que ya existen.
La **Figura 7 de 3.2.4** es asimismo un diseño del reporte comparativo: sus
conteos y métricas de ejemplo no son resultados experimentales del proyecto.

| Factor revisado | Estado para la demo actual | Cambio requerido |
|---|---|---|
| Ingresos, gastos del negocio, plan de cuotas vigente y cuota propuesta | Las cuotas vigentes son una cantidad: `cuotas_totales - cuotas_pagadas`. El pago mensual de obligaciones es un importe separado; `saldo_disponible = ingresos - gastos - pago_mensual_obligaciones` y `saldo_despues_cuota = saldo_disponible - cuota_propuesta`. | Mostrar el conteo, el cálculo del saldo y la fecha de disponibilidad como indicadores ilustrativos de capacidad de pago. |
| Monto solicitado y plazo | Se muestran desde la solicitud ficticia. | Indicar sus unidades y procedencia; comprobar que corresponden a la solicitud seleccionada. |
| Historial de atrasos **previos** y número de créditos previos | El escenario derivado los calcula con información anterior a la evaluación; aún no están integrados en los casos SQL de la consulta por documento. | Mantener su ventana temporal y unirlos a la demo solo con procedencia visible. |
| Ventas, antigüedad del negocio e información SBS | No forman parte de los seis factores acordados para este proyecto. | Indicarlos fuera del alcance del escenario; no completar la demo con valores inventados. |
| Probabilidad de incumplimiento y factores explicativos SHAP/LIME | No se calculan. El porcentaje SQL es un fixture y el texto de mejora una regla fija. | Integrar el modelo y su contrato validados para HU12; producir explicaciones reales al abordar HU10–HU11. |

Los **seis predictores acordados para el experimento** son `edad`,
`monto_solicitado` (proxy simulado del desembolso), `plazo_meses`,
`tasa_interes_anual` (TEA asumida como oferta), `n_creditos_previos` y
`max_dias_atraso_12m` (solo historial anterior a la evaluación). Los ingresos,
gastos, cantidad de cuotas vigentes, pagos mensuales y saldos del reporte por DNI son **indicadores ilustrativos de
la demo SQL**, no variables de este dataset de entrenamiento. No se usan
datos SBS. La consulta por documento aún no une estos seis predictores al
expediente de demostración.

Para que la **simulación por factores** sea honesta, el siguiente incremento de
la demo debe sustituir el porcentaje precargado por una regla ilustrativa,
versionada y calculada con los indicadores disponibles, mostrando entradas,
fórmula, resultado y supuestos. Las ponderaciones y umbrales requieren acuerdo
explícito del equipo; este README no los inventa. Esa salida se llamará
«indicador de simulación» y jamás «probabilidad de incumplimiento», métrica
predictiva validada o aprobación de crédito. El reporte podrá presentar
factores aún no disponibles sin asignarles una contribución ficticia.

## Entregable de demostración solicitado

Desde la raíz del proyecto, el evaluador envía el identificador de un cliente
ficticio por línea de comandos. El sistema localiza su solicitud pendiente,
revisa la información disponible a la fecha de evaluación y entrega un reporte
individual HTML y JSON. Si hay varias solicitudes, se indica cuál evaluar.
Esta interfaz puede mantenerse durante la simulación por factores y, más
adelante, durante la integración de un modelo validado. El endpoint REST
descrito en la arquitectura del documento no está implementado en este
repositorio y no es necesario para ejecutar la prueba por comando.

### Prueba que se puede ejecutar hoy

Requiere Windows, Python 3.12, el entorno `.venv`, `.env` configurado para SQL
Server y la carga previa, **manual y completa**, de
[`database/sql/CASOS_PRUEBA_REPORTE_SPRINT2.sql`](database/sql/CASOS_PRUEBA_REPORTE_SPRINT2.sql)
en la base de pruebas `upc_risk_model_db`. La instalación y la conexión se
describen en el [README principal](README.md) y en la
[guía de BD](docs/conexion_bd.md). El SQL crea el esquema aislado
`demo_rest_s2`; no alimenta el pipeline de entrenamiento.

```powershell
& .\.venv\Scripts\python.exe -m scripts.check_db_connection --json
& .\.venv\Scripts\python.exe -m scripts.report_credit_demo --tipo DNI --documento 99000001
& .\.venv\Scripts\python.exe -m scripts.report_credit_demo --tipo DNI --documento 99000007 --solicitud 107
```

También se admite `--tipo RUC --documento 10990000010`. Cada ejecución
correcta imprime la ruta de `reports/demo_rest/<fechaUTC>/reporte.html` y
guarda `reporte.json` en la misma carpeta. `99000007` tiene dos solicitudes:
sin `--solicitud` la salida solicita elegir una. `99000006` muestra finanzas
pendientes y `99000008` no tiene solicitud. Los casos están en el
[README principal](README.md#casos-sintéticos-para-presentar-el-reporte-individual).

**Cómo interpretar la salida actual:** `calificacion_simulada` (por ejemplo,
92 %) y `CALIFICA_SIMULADO` provienen de fixtures SQL y de un umbral fijo. Ese
92 % **no es** una probabilidad de incumplimiento. El texto de mejora es una
regla fija, no una explicación SHAP/LIME. El reporte demuestra resolución del
identificador, selección de solicitud, corte temporal y presentación; no
demuestra una evaluación calculada a partir de los factores, HU07, HU08, HU09
ni una predicción individual validada. El HTML/JSON actual incluye nombre,
DNI y RUC **ficticios**; antes de usar otros datos habrá que separar la
identificación de entrada de los artefactos persistidos. No se deben presentar
sus porcentajes como resultados del modelo.

### Siguiente incremento demostrable: simulación por factores

Este trabajo responde al objetivo de presentación expresado para TB3. Su
aceptación es independiente de las historias HU07–HU09 y no implica completar
HU10–HU12:

1. Ingresar un documento sintético válido; resolver cero, una o varias
   solicitudes y mostrar la elegida, su fecha de evaluación y la procedencia
   de los datos. Mantener mensajes claros para documento inválido o ausente,
   solicitud ajena y datos faltantes. Preparar una carga reproducible de casos
   sintéticos para que la presentación no dependa de una instalación manual
   previa en SSMS; la demo actual sí depende de ella.
2. Calcular de forma reproducible los indicadores financieros disponibles,
   con fórmula y valores de entrada visibles. Mostrar cada factor revisado
   con estado «utilizado», «no disponible» o «pendiente de validar»; excluir
   los registros conocidos después de la evaluación.
3. Si se requiere un resultado agregado, definir y versionar primero una
   regla ilustrativa con sus umbrales y supuestos. Calcularla a partir de los
   factores utilizados, en lugar de leer `resultado_simulado.porcentaje`.
   Con faltantes críticos, devolver «evaluación pendiente» sin puntuación.
   Presentar el resultado como **simulación académica**, sin interpretar
   «califica» como aprobación bancaria.
4. Mostrar en la presentación un resumen separado de lo comprobado en los
   Sprints 1 y 2, los experimentos de Sprint 3 que lleguen a ejecutarse y
   las brechas de datos. No colocar AUC, Recall, F1, KS, Brier ni tasas de
   incumplimiento inventadas en el reporte individual.
5. Verificar con casos reproducibles que cambiar un factor altera el
   indicador conforme a la regla documentada, que un dato posterior no se
   utiliza y que HTML y JSON expresan el mismo escenario. Usar solo
   identidades ficticias y evitar conservar el documento en artefactos de
   evaluación cuando se amplíe la demo.

La salida mínima esperada es: solicitud y fecha, factores con valores y
disponibilidad, cálculos trazables, resultado de **simulación** o motivo de
pendiente, versión de la regla y aviso de que la decisión final correspondería
al analista. Este paso permite explicar cómo funcionaría la aplicación aunque
la evidencia suficiente en la fuente fija, los umbrales de negocio y el
modelo final aún falten.

### Resultado que debe tener la prueba al integrar el modelo

1. El comando recibe `--tipo`, `--documento` y, cuando haga falta,
   `--solicitud`; resuelve el cliente y **una** solicitud pendiente. El
   identificador se usa solo para localizar el expediente, nunca como
   predictor ni en el reporte de métricas.
2. La consulta arma las variables del contrato aprobado con información cuya
   `fecha_disponibilidad` no exceda la `fecha_evaluacion`. Ante solicitud
   inexistente, ambigua, ajena al cliente o variables críticas faltantes,
   devuelve un estado claro **sin inventar una predicción**.
3. Carga el preprocesador, el subconjunto de variables y el XGBoost
   **versionados juntos**. Verifica nombres, tipos, orden y versión del
   contrato antes de inferir. Usa `predict_proba` para la clase
   `default_12m = 1`; registra el umbral elegido con datos de desarrollo.
4. Produce una probabilidad de incumplimiento entre 0 y 1, su clasificación
   técnica según ese umbral, fecha de evaluación, identificador de solicitud,
   versión del modelo y origen de datos. La decisión crediticia corresponde
   al analista. El HTML y el JSON deben conservar la misma semántica. Una
   explicación individual se añadirá cuando se aborde HU11.
5. El ejemplo ejecutable y sus pruebas deben acreditar que el porcentaje
   salió del modelo cargado. Hasta entonces se conserva la palabra
   **«simulado»** en toda salida de la demo.

La implementación de esta inferencia individual corresponde funcionalmente
a **HU12**, que la sección 4.3 aplaza. Si se exige como evidencia obligatoria
del entregable actual, debe registrarse explícitamente como cambio de alcance
del Sprint Backlog y verificarse por separado de HU07–HU09.

## Trabajo necesario para cerrar Sprint 3

**Estado de validación del plan:** la preparación de datos del punto 1 está
hecha para un escenario académico, pero **el punto 1 no está cerrado**.
«Preparado» significa que existe un artefacto reproducible; «cerrado» exigiría
resolver las fechas discrepantes, reejecutar y verificar HU04–HU06 con esta
cohorte y registrar su aceptación. Ninguna historia obtiene puntos por el
solo hecho de existir el dataset.

| Orden | Historia / dependencia | Criterio de cierre y siguiente trabajo | Estado comprobado |
|---|---|---|---|
| 1 | Datos y objetivo | Conservar fuente y corte fijos, `default_12m` simulado, seis factores sin SBS y trazabilidad por hash. Mantener 29 160 créditos sin horizonte completo **sin etiqueta** y fuera del entrenamiento; conservar excluidos los casos de cuotas incompatibles. Revisar las discrepancias entre `fecha_pago` y `fecha_vencimiento` antes de aceptar el escenario. | **Preparado, pendiente de revisión.** Reconstrucción estricta: 0 etiquetas acreditables. Escenario: 52 958 etiquetas simuladas (13 086 positivas), 17 802 exclusiones por cuotas incompatibles y 80 por edad. Hay 142 264 fechas discrepantes con normalización provisional solo en la copia derivada. |
| 2 | HU04–HU06, dependencia de HU07–HU09 | Conectar los seis factores y la etiqueta simulada al pipeline; separar por cliente y controlar el tiempo; reejecutar Boruta, RFECV y SMOTE-ENN solo en entrenamiento, guardar selección, balance, particiones, pruebas y limitaciones. Registrar aceptación de las historias por separado. | **Pendiente por indicación del equipo.** La ejecución previa usa el CSV de laboratorio y no acredita esta cohorte. El contrato y el artefacto mantienen `uso_entrenamiento_habilitado: false`. |
| 3 | HU07 | Entrenar y ajustar XGBoost sobre la cohorte simulada habilitada; guardar modelo, transformadores, variables, semilla, dependencias, hiperparámetros, umbral y versión; evaluar sin usar test para elegir configuración. | **Pendiente.** No hay entrenador XGBoost ni clasificador validado en el repositorio. |
| 4 | HU08 | Entrenar regresión logística, Random Forest, LightGBM y CatBoost con las mismas particiones, seis factores y protocolo; registrar configuración y resultados. | **Pendiente.** El Random Forest de Boruta es auxiliar de selección, no el baseline evaluado. |
| 5 | HU09 | Comparar XGBoost y baselines en un reporte reproducible con AUC-ROC, Recall de incumplidores, F1-score, KS y Brier Score, variabilidad y limitaciones del escenario académico. | **Pendiente.** No existe reporte comparativo final. |
| 6 | Prototipo por documento, demostración adicional | Calcular indicadores con factores disponibles y una regla ilustrativa documentada; mostrar avances, límites y estados sin solicitud o con información faltante. Verificar que el documento solo identifica el expediente. | **Parcial.** La entrada DNI/RUC y la salida HTML/JSON existen, pero el porcentaje es fijo y la carga SQL es manual. No es evidencia de HU07–HU09. |

HU10–HU12 (explicabilidad y consulta individual con inferencia real del modelo)
permanecen en el **siguiente sprint** según 4.3.1 de TB3. La demo por documento
de la fila 6 es una muestra adicional del flujo, no aceptación anticipada de
esas historias.

La fuente fija conserva una etiqueta de **≥1 día en 90 días**, distinta de
`default_12m`. La regla de 30 días en 12 meses se aplicó nuevamente al ZIP
con corte 31/08/2026: 100 000 créditos, 70 840 con horizonte calendario
completo y **0 etiquetas acreditables** por falta de cobros y cobertura. El
reporte estricto local está en
`data/derived/fase2/20261205T004159Z_5af459fc/reconstruccion.json`.
La capa derivada genera **52 958 etiquetas simuladas** (13 086 de clase 1)
mediante supuestos explícitos sobre estados de cuota y cobertura. Su salida
está en `data/derived/simulacion_fija/20261205T011214534990Z_escenario_fijo_v1/`.
El [contrato metodológico v2.2](training/config/contrato_metodologico_v2.yaml)
mantiene `uso_entrenamiento_habilitado: false`. **No presentar estas etiquetas
o futuras métricas como observación o validación de cartera real.** El CSV
plano anterior de HU04–HU06 continúa como prueba de laboratorio y no se ha
reejecutado sobre la capa derivada. Los 29 160 casos sin horizonte completo
solo permanecen en `cohorte_simulada.parquet` con etiqueta nula; no se crean
eventos posteriores al corte para incorporarlos al entrenamiento.

## Protocolo de evaluación y evidencia mínima

- Fijar la unidad de análisis, la población RUC 10, la fecha de evaluación y
  la procedencia de cada variable. Separar desarrollo y test **por cliente**
  antes de ajustar imputación, codificación, Boruta, RFECV o SMOTE-ENN;
  comprobar además la ausencia de fuga temporal. Aplicar SMOTE-ENN únicamente
  a los folds de entrenamiento. No usar identificadores, mora posterior ni
  resultado de la solicitud como predictores.
- Registrar para cada ejecución ID, hash/versión de datos, commit de código,
  lista de variables, particiones, semillas, versiones de librerías,
  hiperparámetros y umbral. Guardar el modelo y transformadores como un
  conjunto verificable, más el comando para repetir entrenamiento y
  evaluación. El éxito de un script, por sí solo, no acredita validez del
  objetivo ni mejora predictiva.
- Elegir hiperparámetros y umbral con datos de desarrollo. Evaluar una sola
  vez el test reservado bajo el mismo protocolo para todos los modelos.
  Registrar AUC-ROC, Recall de la clase 1, F1-score, KS y Brier Score junto
  con variabilidad entre folds, tamaños de muestra y distribución de clases.
  Comparar con la versión anterior **solo si** objetivo, población,
  particiones y métricas son comparables; explicar las diferencias cuando no
  lo sean. Documentar también si XGBoost no mejora.
- Aportar `pytest` sin fallos, cobertura de al menos **70 %** para el código
  comprometido en el sprint, criterios HU07–HU09 comprobados, artefactos
  reproducibles, reporte con limitaciones, revisión del incremento y ausencia
  de defectos altos o críticos abiertos. La cobertura histórica de `training`
  no acredita automáticamente el código nuevo.

## Comprobaciones disponibles ahora

Desde la raíz del repositorio, el escenario de datos se reproduce con el
[comando y supuestos documentados](docs/SIMULACION_FUENTE_FIJA.md). Esta
comprobación ejecuta la regla de etiquetado y las pruebas del preparador, sin
reejecutar HU04–HU06 ni entrenar un modelo:

```powershell
& .\.venv\Scripts\python.exe -m pytest test/test_fixed_source_simulation.py test/test_default12m_labeling.py -q -p no:cacheprovider
```

La última ejecución produjo 52 958 filas etiquetadas solo para el escenario,
con 39 872 casos de clase 0 y 13 086 de clase 1. El reporte
`data/derived/simulacion_fija/20261205T011214534990Z_escenario_fijo_v1/preparacion.json`
registra las 142 264 fechas discrepantes como **pendientes de revisión** y
mantiene `uso_entrenamiento_habilitado: false`. Los Parquet y manifiestos
están en esa misma carpeta local, fuera de Git.

La prueba rápida del formato de reporte individual no necesita SQL Server:

```powershell
& .\.venv\Scripts\python.exe -m pytest test/test_report_credit_demo.py -q -p no:cacheprovider
```

La prueba de integración SQL es opcional: instala los casos en una transacción,
verifica consultas y revierte la carga. Exige conexión y que el esquema de
demo aún no esté instalado:

```powershell
$env:UPC_TEST_SQL_DEMO = '1'
& .\.venv\Scripts\python.exe -m pytest test/test_report_credit_demo.py -q -p no:cacheprovider
Remove-Item Env:UPC_TEST_SQL_DEMO
```

Estas pruebas cubren el reporte actual, no sustituyen las pruebas de HU07–HU09.
Para la prueba integrada futura se necesitarán casos de documento válido,
inexistente o mal formado; cero, una o varias solicitudes; datos financieros
faltantes o posteriores a la fecha de evaluación; solicitud ajena al cliente;
y consistencia entre probabilidad, clase positiva, umbral y versión del
modelo. Los reportes y artefactos generados permanecen fuera de Git.

## Documentos de apoyo

- [Cierre vigente del Sprint 2](docs/CIERRE_SPRINT2_2026-11-30.md).
- [README del Sprint 2](README_SPRINT2.md).
- [Fase 2: datos y objetivo](docs/FASE2_DATOS_OBJETIVO.md).
- [Código de la demo individual](scripts/report_credit_demo.py).
- [Pruebas de la demo](test/test_report_credit_demo.py).
- [Preparación reproducible de la fuente fija](docs/SIMULACION_FUENTE_FIJA.md).
