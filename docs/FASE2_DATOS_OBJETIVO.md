# Fase 2: datos y objetivo predictivo

> **Decisión posterior, 04/12/2026:** se conserva la fuente del caso para una
> simulación académica y se descarta buscar un dataset real. Las reglas están
> cerradas en el [contrato metodológico v2.2](../training/config/contrato_metodologico_v2.yaml).
> La reconstrucción estricta del ZIP fijo produjo 0 etiquetas acreditables. Una
> [capa derivada](SIMULACION_FUENTE_FIJA.md) prepara 52 958 etiquetas
> simuladas, separadas de la fuente. La reejecución de HU04–HU06 y la
> aceptación formal permanecen pendientes. Los diagnósticos fechados más
> abajo conservan su valor histórico.

> **Actualización 30/11/2026:** las aclaraciones de negocio sustituyen la interpretación de pagos y la procedencia anteriores. Los conteos candidatos v1 quedan retirados como evidencia vigente. Consultar el [informe de cierre](CIERRE_SPRINT2_2026-11-30.md); el Sprint 2 no tiene aceptación integral.

## Estado al 27/11/2026

**Fase iniciada; validación de `default_12m` no superada.** Se comprobó la
conexión existente a SQL Server y se auditó la fuente indicada por el usuario
mediante consultas `SELECT` de metadatos y agregados. La tabla analítica existe,
pero su etiqueta no puede adoptarse como `default_12m` con la evidencia actual.
El contrato definitivo continúa pendiente. El usuario aclaró después que la
BD es **sintética**, con datos personales ficticios no contrastados con
registros reales, y confirmó **conservar el objetivo de la tesis y adaptar
los datos**. La definición del estudio queda decidida; falta construir y
validar su etiqueta en esta fuente.

La definición vigente de la tesis es **atraso ≥30 días durante los 12 meses
posteriores al desembolso**, para solicitudes de microempresas unipersonales
(RUC 10) evaluadas en originación. La BD utiliza `target_incumplimiento`;
no contiene una columna `default_12m` ni una tabla de solicitudes identificable
por ese nombre. No se establece equivalencia entre ambas etiquetas.

## Descripción de la fuente y decisión confirmadas por el usuario

| Elemento | Descripción recibida el 27/11/2026 |
|---|---|
| Naturaleza | Dataset crediticio sintético; personas ficticias sin contraste con registros reales. |
| Corte y semilla | 31/08/2026; semilla reproducible declarada 42. El generador no se ha reproducido. |
| Tamaño | Exactamente 100.000 créditos; máximo de 3 por cliente. Ambos controles coinciden con la BD. |
| Objetivo de la fuente | `target_incumplimiento = 1` ante al menos 1 día de atraso en los 90 días posteriores a `fecha_snapshot`. |
| Último snapshot etiquetado | 02/06/2026. Todas las 79.858 filas tienen 90 días de horizonte por calendario hasta el corte declarado. |
| `dias_mora_max` | La descripción dice que fue excluido; en el esquema consultado la columna permanece, con 0 valores no nulos. No usarla como variable disponible. |
| Fuentes y supuestos | CSV recibido en Descargas, preservado íntegro y [revisado](./REVISION_PARAMETROS_FUENTES.md): 12 parámetros, con verificación de citas parcial. Los ZIP y la carpeta extraída no incluyen generador ejecutable. |
| Tasas 2020–2025 | Supuestos calibrados con referencias SBS. **No son tasas históricas oficiales de Interbank** ni deben citarse como tales. |
| Decisión del estudio | El usuario confirmó mantener ≥30 días / 12 meses desde el desembolso y adaptar los datos. Se conserva el momento predictivo en originación. |

El usuario confirmó después que **no conserva el generador original**.
Se preparó una [reconstrucción candidata independiente](./RECONSTRUCCION_DEFAULT12M.md)
desde los CSV de créditos y cuotas: 30.100 positivos y 40.740 negativos
candidatos, con 29.160 etiquetas nulas por horizonte incompleto. La semántica
de pagos sigue pendiente de acreditación; el resultado no está habilitado
para entrenamiento y no sustituye un objetivo validado.

La descripción recibida documenta la regla prevista del sintético. No
sustituye la revisión del generador ni demuestra que cada etiqueta almacenada
la cumpla. La [revisión del CSV](./REVISION_PARAMETROS_FUENTES.md) confirmó dos
anclas INEI y registró referencias SBS pendientes, supuestos y diferencias
temporales; no se atribuyen cifras del sintético a fuentes oficiales.

## Ejecución reproducible

Desde la raíz del repositorio, con las dependencias del proyecto instaladas:

```powershell
& .\.venv\Scripts\python.exe -m scripts.check_db_connection --json
& .\.venv\Scripts\python.exe -m scripts.audit_phase2_database
```

El [auditor](../scripts/audit_phase2_database.py) reutiliza la configuración
existente, ejecuta consultas fijas sobre `dbo` y genera una carpeta por
ejecución en `reports/fase2/`. No extrae filas individuales, nombres,
documentos, credenciales ni artefactos de modelos. Puede recibir `--env-file`
y `--output-root`. `--parameters-file` permite seleccionar el CSV de parámetros;
por defecto se usa la copia íntegra versionada y su hash se añade al reporte.
Un esquema diferente de `dbo` requiere revisar las consultas;
`DB_SCHEMA` no cambia los nombres fijos de esta auditoría.

El código de salida 0 y `estado_ejecucion: OK` significan que terminó la
auditoría técnica. La aceptación del objetivo se informa por separado:
`objetivo_default_12m_validado: false`. Un fallo de consulta no genera un
reporte de éxito. Los reportes registran inicio/fin UTC y hash de las consultas.
Las lecturas son secuenciales, sin snapshot transaccional; repetir si la fuente
cambia durante la ejecución.

Evidencia actualizada local: `reports/fase2/20261128T010415Z_5c03352b/auditoria_bd.json`.
Su ejecución comenzó el **27/11/2026 a las 20:04:15 America/Lima**. La primera
auditoría, anterior a la aclaración de la fuente, se conserva en
`reports/fase2/20261128T003758Z_20985900/auditoria_bd.json`. Los reportes
están excluidos de Git; las consultas y este resumen permanecen versionados.

## Resultado de la primera actividad: validar el objetivo

| Control | Resultado observado | Implicación |
|---|---|---|
| Créditos | 100.000 créditos; 71.413 clientes; desembolsos del 01/01/2020 al 28/08/2026 | La fuente contiene créditos desembolsados; falta identificar solicitudes y población elegible. |
| Tabla analítica | 79.858 filas, 79.858 créditos y 62.799 clientes | La unidad observada es crédito/snapshot, todavía no solicitud en originación. |
| Etiqueta disponible | `target_incumplimiento`: 56.981 ceros y 22.877 unos; sin valores inválidos ni nulos | La validez binaria no demuestra umbral, horizonte ni regla de construcción. |
| Fecha de etiquetado | 0 valores presentes | No hay evidencia de cuándo se calculó la etiqueta. |
| Snapshots | Del 04/05/2020 al 02/06/2026; las 79.858 filas están entre 120 y 720 días después del desembolso | No equivalen a variables disponibles al solicitar el crédito. |
| Historial | 214.585 cortes, 76.889 créditos; del 29/02/2020 al 31/08/2026 | El último corte global es una referencia diagnóstica, no un corte certificado por crédito. |
| Madurez por calendario | 70.840 filas alcanzan el aniversario de 12 meses antes o en el máximo corte global; 9.018 no lo alcanzan | El tiempo transcurrido no prueba seguimiento completo. |
| Cobertura por crédito | 8.162 filas analíticas sin historial; solo 35.729 tienen un corte que llega al aniversario o lo supera | Llegar al aniversario tampoco acredita cobertura entre cortes. |
| Densidad del historial | Promedio de 2,79 cortes por crédito; 76.872 de 76.889 créditos tienen menos de 12 cortes | No se puede convertir ausencia de eventos observados en etiqueta 0. Incluso 12 cortes no prueban continuidad. |
| Comparación con otro objetivo | 341 filas con etiqueta 0 tienen mora ≥30 registrada dentro del primer año; 167 filas con etiqueta 1 también tienen ese evento observado | Son ventanas y umbrales diferentes. Estos 341 casos **no demuestran errores** de la etiqueta declarada de 90 días. |
| Cuotas y pagos | 1.675.637 cuotas; 30.949 pagos parciales y 30.949 cuotas con fecha de pago y saldo pendiente; `pago_cuota` vacía | La fecha de pago de la cuota, por sí sola, no acredita cancelación total ni permite reconstruir todos los saldos históricos. |
| Población RUC 10 | Los 71.413 clientes tienen `ruc` nulo | No se puede acreditar la población de la tesis con ese campo. |

El contraste de eventos une `credito` con `historial_mora` por `id_credito`
y busca `dias_mora >= 30` en **(fecha_desembolso, DATEADD(month, 12,
fecha_desembolso)]**. Usa meses calendario, no 365 días. Es una convención
diagnóstica explícita; los límites deben confirmarse con el responsable de
datos. Un evento registrado en esa ventana es evidencia positiva; su ausencia
en un historial disperso no demuestra un negativo. La aclaración del usuario
resuelve la diferencia de definiciones; los 341 casos no se usan para juzgar
la corrección del objetivo de 90 días.

La consulta aportada por el usuario, `SELECT TOP (1000) target_incumplimiento
FROM dbo.fact_riesgo_crediticio`, confirma la existencia de la columna. Su
significado previsto fue aclarado después por el usuario: ≥1 día / 90 días
desde el snapshot. Falta revisar la transformación que la construye y
conciliarla con el historial observado. No se localizaron módulos SQL visibles que
contengan `target_incumplimiento` o `default_12m`, teniendo permiso de lectura
de definiciones. Esto no descarta un proceso externo de carga.

## Contraste de la regla de 90 días y adaptación a 12 meses

Se contrastó la regla declarada de la fuente con `historial_mora`, usando
`dias_mora >= 1` en **(fecha_snapshot, fecha_snapshot + 90 días]**. Se
observaron eventos en 20.305 filas con etiqueta 1 y **3.388 con etiqueta 0**.
Esta es una discrepancia bajo la interpretación literal de la descripción;
requiere conciliar el generador, la semántica de los cortes y el tratamiento
de mora preexistente. El prompt original localizado describe obligaciones
del cliente, mientras este contraste usa el crédito de cada fila; falta
precisar las obligaciones consideradas. No se asigna una regla alternativa por inferencia.
Las 2.572 etiquetas 1 sin evento en estos cortes no se consideran falsos
positivos: el historial disperso puede omitir eventos entre cortes.

Para adaptar los datos al objetivo de la tesis se auditó la cohorte completa
de **100.000 créditos**, sin limitarla a los 79.858 snapshots de 90 días:

| Estado al corte 31/08/2026 | Créditos | Uso posible |
|---|---:|---|
| Horizonte de 12 meses transcurrido | 70.840 | Candidatos por calendario; todavía se requiere cobertura de resultados. |
| Horizonte incompleto | 29.160 | Excluir de la cohorte de horizonte completo, aunque ya presentaran un evento. |
| Candidatos maduros con evento ≥30 observado en el primer año | 456 | Evidencia positiva para `default_12m`; falta validar procedencia y cobertura exigida de la observación. |
| Candidatos maduros sin evento observado | 70.384 | Estado desconocido; no convertir a 0 sin seguimiento completo acreditado. |

Los 70.840 candidatos por calendario equivalen a desembolsos hasta el
31/08/2025 inclusive. La adaptación requiere recuperar o regenerar eventos
de pago/mora con cobertura suficiente para construir positivos y negativos,
y predictores anteriores o disponibles en originación. La auditoría deja
estas reglas y conteos reproducibles; **no genera un dataset entrenable ni
sobrescribe las etiquetas de la BD**. La reconstrucción posterior desde cuotas
produce candidatos condicionados a supuestos, documentados por separado.
La definición confirmada se registra
también en `objetivo_estudio_confirmado` dentro de los nuevos reportes.

## Unidad, fechas y contrato que falta cerrar

Este es un **contrato propuesto para contrastar con la fuente**, no un cambio
aprobado del esquema de entrenamiento. El [contrato v1.0.0](../training/config/data_contract.yaml)
se conserva para la demo sintética.

| Elemento | Requisito para el contrato definitivo | Evidencia actual / pendiente |
|---|---|---|
| Unidad | Una solicitud elegible vinculada con el crédito desembolsado; definir rechazos, renovaciones, refinanciaciones y desembolsos múltiples | Existen `id_credito` e `id_cliente`; falta la solicitud y su relación con el desembolso. |
| Claves | Identificadores estables de solicitud, crédito y cliente; unicidad de la observación | La clave actual `(id_credito, fecha_snapshot)` no tiene duplicados; no define una solicitud. |
| Momento de decisión | Fecha de solicitud/evaluación y disponibilidad efectiva de cada predictor | `fecha_solicitud` no está en el esquema observado. `fecha_creacion` no se asume equivalente. |
| Desembolso | Inicio del horizonte de resultado | Existe `credito.fecha_desembolso`. |
| Corte y seguimiento | Corte de extracción y cobertura efectiva por crédito durante los 12 meses | El usuario declara `31/08/2026`, consistente con el máximo observado; falta acreditar cobertura por crédito y `lote_ingesta` está vacía. |
| Resultado | `default_12m = 1` ante evento ≥30 días en la ventana; 0 solo con seguimiento completo y sin evento | Precisar límites, pagos parciales, prepago, cancelaciones, reprogramaciones y censura. La fase exige horizonte completo para toda observación elegible. |
| Población | En el sintético, reglas explícitas que simulen microempresas unipersonales/RUC 10 en originación | RUC vacío; falta acreditar la regla de generación de esa población, sin contrastar personas ficticias con registros reales. |
| Trazabilidad | Fuente, regla SQL/versionada de etiqueta, corte, versión del contrato y huella de la extracción | No hay registros de lotes ni fechas de etiquetado. |

## Variables y disponibilidad en originación

Ninguna variable queda validada para modelamiento únicamente por existir en
un snapshot posterior. Se debe recuperar la versión conocida en la fecha de
decisión, incluyendo la fecha de disponibilidad, no solo la fecha del hecho.

| Variables del contrato actual | Fuente candidata o brecha |
|---|---|
| `edad` | Derivable de `cliente.fecha_nacimiento` en la fecha de decisión; `edad_cliente` del snapshot puede corresponder a otra fecha. |
| `estado_civil`, `actividad_economica`, `departamento` | Cliente, actividad y dirección/ubigeo. Falta historial que acredite el valor conocido en originación; la dirección tiene fecha de actualización. |
| `monto_solicitado`, `plazo_meses`, `tasa_interes_anual` | El crédito tiene monto **desembolsado**, plazo y tasas. No se equipara monto solicitado con desembolsado; confirmar oferta conocida, unidades y tasa aplicable. |
| `ingreso_mensual` | `ingresos_mensuales` está nulo en las 79.858 filas; `cliente_informacion_financiera` está vacía. |
| `deuda_total_sbs`, `n_entidades_sbs`, `calificacion_sbs` | No se identificó fuente SBS. `deuda_mensual` no es deuda total y también está nula. |
| `max_dias_atraso_12m`, `n_creditos_previos` | Requieren historial del cliente **anterior** a la decisión y ventanas explícitas. La mora del crédito actual después del desembolso no es sustituto. `dias_mora_max` está completamente nulo. |
| `nivel_educativo`, `tipo_vivienda`, `canal_originacion`, `antiguedad_negocio_meses`, `ventas_mensuales`, `tiene_garantia` | No se identificaron columnas equivalentes en el esquema observado. Confirmar otra fuente o ajustar el contrato con sustento. |

`cuotas_pagadas`, `cuotas_vencidas`, mora, saldo actual, antigüedad del crédito,
proporción de cuotas atrasadas y días desde el último atraso describen
comportamiento durante la vida del crédito. Su valor posterior al desembolso
no se admite como predictor de originación. Etiqueta, fechas de seguimiento
e identificadores se mantienen fuera del vector de predictores.

## Reglas de calidad y clientes compartidos

- Comprobar elegibilidad, claves únicas, relaciones entre solicitud/crédito/
  cliente, fechas válidas y cronología antes de preparar los datos.
- No imputar identificadores, etiqueta ni fechas que determinan elegibilidad
  o madurez. Las ventanas incompletas deben quedar identificadas y excluidas
  de la cohorte de horizonte completo, con conteos y motivo.
- Contrastar la etiqueta almacenada contra la reconstrucción documentada;
  registrar discrepancias antes de adoptar un alias `default_12m`.
- Exigir disponibilidad histórica de cada predictor y su ventana. Un campo
  financiero completamente nulo requiere resolver la fuente, no imputarlo
  para aparentar disponibilidad.
- Verificar rangos, unidades, categorías, faltantes y duplicados contra el
  contrato que se cierre; las reglas sintéticas actuales no validan la BD.
- Se observaron 0 créditos huérfanos en la tabla analítica, 0 discrepancias
  de cliente entre crédito y tabla analítica, y 0 claves duplicadas de
  crédito/snapshot. Hay **14.112 clientes con más de un crédito** en la tabla
  analítica: las futuras particiones deberán controlar esos grupos, además
  del protocolo temporal pendiente de Fases 4 y 6. No se generaron particiones.
- Conservar seudonimización estable en las futuras extracciones. Esta
  auditoría guarda exclusivamente agregados y metadatos.

## XGBoost v1 / HU07 y referencias heredadas

La inspección preliminar conserva la brecha de HU07: no se identificó un
entrenador XGBoost en el checkout ni archivos con ese nombre en el historial
Git local consultado. `modelo_entrenado` y `evaluacion_riesgo` contienen 0
registros. Esto no descarta código o resultados externos; su ubicación y
reproducción siguen pendientes, después de resolver la validación inicial
del objetivo. Un registro de BD tampoco sustituiría código, configuración,
particiones, versiones y artefacto verificable.

La descripción recibida explica el objetivo de 90 días de la fuente. La
demo actual sigue usando el contrato sintético de 12 meses, por lo que sus
referencias mezcladas a ambos objetivos necesitan alineación. La elección de
12 meses ya está confirmada; su adaptación funcional depende de disponer de
la etiqueta y variables reconstruidas. No se cambió el contrato de
entrenamiento ni se entrenaron modelos durante esta auditoría.

## Qué falta para cerrar la fase

1. Validar los supuestos y la cobertura de la reconstrucción candidata de
   12 meses o garantizar esa semántica con una nueva simulación auditable:
   el usuario no conserva el generador original. El CSV de parámetros ya se
   recibió y revisó; permanecen referencias históricas por sustentar. Conciliar las 3.388
   discrepancias observadas dentro de la ventana declarada de 90 días; los
   341 casos de la comparación con 12 meses no son errores de esa etiqueta.
2. Documentar la población simulada, solicitud y fecha de decisión;
   reconstruir seguimiento completo por crédito al corte declarado, con
   reglas para pagos parciales y censura, sin convertir desconocidos a 0.
3. Cerrar el mapa de variables disponibles en originación y sus ventanas;
   formalizar el contrato con las fuentes que realmente puedan sustentarlo.
4. Revisar y reproducir las evidencias externas de XGBoost v1, si existen;
   actualizar HU07 solo con evidencia verificable.
5. Corregir las referencias funcionales mezcladas al integrar la adaptación,
   actualizar las demos derivadas y verificar las pruebas afectadas.

La integración del dataset al entrenamiento corresponde a la Fase 3 y queda
supeditada a estos controles. La Fase 2 permanece en el plan hasta cumplirlos.

## Verificación técnica

La auditoría actualizada se ejecutó contra SQL Server y terminó con código 0,
informando `DEFINICIONES_DISTINTAS_90D_Y_12M` y validación de ambos objetivos
en `false`. El estado de la etiqueta de la fuente informa las discrepancias
con el historial, separado de la comparación con la tesis.
El comando siguiente aprobó **109 pruebas**, incluidas 11 de auditoría y 20
de reconstrucción candidata:

```powershell
& .\.venv\Scripts\python.exe -m pytest -q -p no:cacheprovider
```

Persisten cuatro `FutureWarning` del `TargetEncoder` existente. Las pruebas
nuevas no consultan la BD; verifican discrepancias, ausencia de aceptación
automática, cierre de recursos y salida segura ante fallo de conexión.
Los enlaces locales de los documentos modificados también se verificaron.
