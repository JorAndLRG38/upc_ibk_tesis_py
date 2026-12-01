# Consolidado técnico y de negocio — Riesgo de incumplimiento

- **Proyecto:** Proyecto de Investigación — UPC.
- **Tema:** Modelo predictivo basado en XGBoost para la identificación temprana del riesgo de incumplimiento en créditos otorgados a microempresas unipersonales.
- **Versión de este consolidado:** 1.0.
- **Fecha:** 29 de noviembre de 2026.
- **Finalidad:** trasladar al proyecto de código las definiciones académicas, las aclaraciones de negocio y las verificaciones pendientes.
- **Base documental vigente:** TB3 y AP compartidos el 29/11/2026 [D1, D2].
- **Estado:** consolidación documental; no constituye aceptación del dataset, ejecución de pruebas ni certificación de resultados del modelo.

> Las aclaraciones finales de Jorge sobre este flujo sustituyen las interpretaciones anteriores: los cargos son automáticos por la cuota completa, no se admiten pagos parciales y el campo denominado `fecha_pago` representa el vencimiento del cronograma. La correspondencia de estas definiciones con los datos físicos todavía debe verificarse.

## 1. Cómo interpretar este documento

| Estado | Significado |
|---|---|
| Confirmado para el proyecto | Definición expresamente comunicada por Jorge. Su aplicación efectiva a los datos debe comprobarse. |
| Documentado | Contenido presente en el TB3 o AP vigente. No demuestra por sí solo que ya esté implementado. |
| Propuesto | Recomendación técnica o convención aún no formalizada como regla definitiva. |
| Pendiente de evidencia | Requiere inspección de datos, código, resultados o documentación de procedencia. |

El responsable del sintético debe garantizar cómo se generaron los registros. Una regla de negocio confirmada no prueba retrospectivamente que el generador anterior la haya respetado.

## 2. Decisiones principales

| Tema | Decisión o situación vigente | Estado |
|---|---|---|
| Modelo principal | XGBoost. | Documentado |
| Población | Microempresas unipersonales/personas naturales con negocio del segmento RUC 10; Jorge confirma que la base del caso contiene exclusivamente microempresas. | Confirmado y documentado |
| Unidad de análisis | Un crédito otorgado. | Documentado |
| Momento de predicción | Evaluación de la solicitud, durante la originación. | Documentado |
| Evento objetivo | Atraso de al menos 30 días dentro de los doce meses posteriores al desembolso. | Documentado |
| Forma de pago | Cargo automático por la cuota completa. | Confirmado |
| Pagos parciales | No permitidos en este flujo. | Confirmado |
| `fecha_pago` | Fecha límite del cronograma, no evidencia de ejecución del cargo. | Confirmado |
| Días de atraso | Días calendario; sin periodo de gracia. | Confirmado |
| Casos especiales | Revisión manual con asesor financiero, fuera de la automatización principal. | Confirmado |
| Refinanciación/reprogramación | Nuevo crédito con nuevo código y fechas; el anterior queda cancelado por sustitución. | Confirmado como simplificación |
| Origen del conjunto | Aproximadamente 2.000 registros reales utilizados para generar registros adicionales. | Confirmado por Jorge; método pendiente |
| Estadísticas agregadas autorizadas | No disponibles. | Confirmado |
| Información SBS | Referencia interna mensual el día 30; utilizar la última información efectivamente disponible al evaluar. | Día 30 confirmado; implementación pendiente |
| Etiquetas reconstruidas | 30.100 positivos y 40.740 negativos candidatos; 29.160 registros con horizonte incompleto excluidos. | Conteos reportados, no recalculados aquí |
| HU07 | Continúa abierta hasta acreditar sus criterios técnicos y evidencias reproducibles. | Documentado |

## 3. Pagos y cronograma

### 3.1. Definiciones vigentes

| Elemento | Interpretación para el proyecto |
|---|---|
| Importe programado | Importe de la cuota establecido en el cronograma, con sus componentes financieros. |
| `monto_pagado` | Cuando el cargo se ejecuta, corresponde al importe completo pagado según el cronograma, incluidos los intereses y cargos que correspondan. |
| `fecha_pago` | Fecha límite para pagar la cuota vigente. Su significado de negocio es el vencimiento. |
| Pago puntual | Cargo efectivamente ejecutado a más tardar en la fecha límite del cronograma. |
| Cuota pendiente | Obligación cuyo pago completo no se ha acreditado. |
| Inicio del atraso | Día calendario siguiente al vencimiento, si la obligación sigue pendiente. |
| Gracia | No existe periodo de gracia en este flujo. |
| Intereses posteriores | Un pago posterior al vencimiento genera intereses adicionales según la regla que se documente para la simulación. |

**No se admiten pagos parciales.** Se retira del contrato de este flujo la explicación previa de aplicar un abono parcial primero a intereses y después a la cuota.

La composición monetaria de una cuota no equivale a la existencia de pagos parciales. El registro de un importe tampoco demuestra por sí solo que el cargo haya sido exitoso.

### 3.2. Correspondencia con el esquema físico

Antes de modificar consultas o columnas:

1. Inspeccionar el significado real de `fecha_pago`, `fecha_vencimiento`, `monto_pagado`, estados y campos de mora en las tablas.
2. Identificar cuál representa la fecha programada y cuál acredita la ejecución efectiva, si esta última existe.
3. Si ya existe una columna de vencimiento, verificar su correspondencia con la definición comunicada.
4. Registrar el mapeo en el diccionario; no renombrar o sobrescribir columnas automáticamente.
5. Documentar cómo se representa un cargo no ejecutado. No asumir que un cero, un nulo o un estado concreto lo significan sin verificarlo.
6. Si hay importes parciales en el dataset, registrarlos como incompatibilidades con este flujo y resolverlos; no convertirlos silenciosamente en pagos completos.

Nombres conceptuales propuestos para evitar ambigüedad:

| Nombre conceptual | Uso |
|---|---|
| `fecha_vencimiento_cuota` | Fecha límite del cronograma. |
| `fecha_ejecucion_cargo` | Fecha real del cobro exitoso, cuando la fuente la conserve. |
| `monto_cuota_programada` | Importe exigible según cronograma. |
| `monto_cobrado` | Importe efectivamente cobrado. |
| `estado_cargo` | Resultado del intento de cobro, si se dispone de esa información. |

Estos nombres son una propuesta de contrato, no columnas cuya existencia esté confirmada.

### 3.3. Evidencia necesaria para reconstruir el comportamiento

La etiqueta puede sustentarse en cargos ejecutados con fecha real o en un historial de mora consistente y con cobertura suficiente. La automatización del cobro no sustituye esa evidencia.

Si solo se conservan el importe del cronograma y su fecha límite, no es posible concluir si el cliente pagó a tiempo, tarde o no pagó.

Si se crea una nueva simulación, debe representar resultados del cobro y atrasos. Si todos los cargos fueran exitosos y puntuales, el conjunto no tendría eventos positivos bajo la definición del estudio.

La tasa, base de cálculo, redondeo y eventual capitalización de intereses posteriores al vencimiento no quedaron especificados. No deben inventarse como política de la empresa. La reconstrucción temporal debe priorizar el estado de la obligación y la evidencia de su cancelación.

## 4. Etiqueta de incumplimiento

### 4.1. Definición vigente

- Nombre usado por el código: `target_incumplimiento`.
- Nombre presente en el contrato académico: `default_12m`.
- Ambos deben remitir a una única definición y a un único cálculo versionado.
- Unidad: el crédito evaluado.
- Horizonte: doce meses calendario posteriores al desembolso.
- Umbral: al menos 30 días calendario de atraso.
- El horizonte del resultado comienza en el desembolso; la información predictora se limita a la disponible al evaluar la solicitud. Son dos referencias temporales diferentes.

| Valor | Condición |
|---|---|
| `1` | Se acredita que el crédito alcanzó un atraso ≥30 días dentro del horizonte. |
| `0` | Existe seguimiento completo y suficiente de los doce meses y no se acredita ningún evento que alcance el umbral. |
| Sin etiqueta aceptada | Horizonte incompleto, cobertura insuficiente, inconsistencia o caso pendiente de revisión. |

Un pago posterior no elimina un evento ya ocurrido dentro del horizonte. El incumplimiento de otro crédito del cliente no convierte automáticamente en positivo al crédito evaluado.

**Criterio de elegibilidad para la reconstrucción actual:** los registros con horizonte incompleto permanecen excluidos del entrenamiento supervisado, incluso si se conserva evidencia parcial de un evento. La detección del evento y la elegibilidad para el experimento deben registrarse por separado.

### 4.2. Reglas temporales y casos de borde

Reglas confirmadas:

- Pagar en la fecha límite del cronograma es puntual.
- El primer día de atraso es el día calendario siguiente.
- No hay gracia.
- El umbral objetivo es ≥30 días.

Convenciones técnicas propuestas para formalizar en el contrato y en las pruebas:

- Utilizar fechas calendario coherentes con el contexto del sistema.
- Calcular el final del horizonte añadiendo doce meses calendario, sin sustituirlos por 360 o 365 días fijos.
- Incluir el día del aniversario como límite final.
- Cuando se reconstruya desde la cancelación efectiva, un pago realizado 30 días después del vencimiento acredita el umbral de 30 días.
- Documentar el tratamiento de años bisiestos y fechas de fin de mes.

Las convenciones propuestas requieren quedar explícitas en la versión implementada; no son políticas bancarias acreditadas.

| Caso | Resultado esperado para la cuota, bajo esas convenciones |
|---|---|
| Cargo exitoso en el vencimiento | Cero días de atraso. |
| Cancelación efectiva 29 días después del vencimiento | No alcanza el umbral de 30 días. |
| Cancelación efectiva 30 días después del vencimiento | Alcanza el umbral, si ocurre dentro del horizonte. |
| Cuota impaga que alcanza 30 días durante el horizonte | Genera evento positivo. |
| Regularización después de alcanzar el umbral | Conserva el evento positivo. |
| Alcanza 30 días exactamente en el aniversario | Incluido bajo la convención propuesta de límite inclusivo. |
| Alcanza 30 días después del aniversario | Ese episodio queda fuera del horizonte evaluado. |
| No se conoce si el cargo se ejecutó y falta historial suficiente | Resultado indeterminado; no convertir a cero. |

El resultado de una cuota no es automáticamente el del crédito: la etiqueta se determina revisando todas las obligaciones relevantes del crédito dentro del horizonte.

Un seguimiento mensual puede omitir un episodio que se regularice entre dos cortes. Deben conservarse los eventos necesarios o un agregado que registre el máximo atraso alcanzado durante el mes.

### 4.3. Estado de los conteos reportados

| Grupo | Cantidad | Situación |
|---|---:|---|
| Positivos candidatos | 30.100 | Pendientes de verificar con la semántica correcta. |
| Negativos candidatos | 40.740 | Pendientes de demostrar cobertura y ausencia del evento. |
| Horizonte incompleto | 29.160 | Excluidos de la reconstrucción actual. |
| Total de origen | 100.000 | Conteo reportado. |
| Total candidato evaluable | 70.840 | No equivale todavía al total aceptado. |

Los positivos representan aproximadamente el **42,49 %** de los candidatos. Ese porcentaje es un cálculo sobre los conteos comunicados, no una estimación validada de la cartera de la empresa.

La coincidencia de 456 positivos con el historial respalda únicamente los casos contrastados y solo si ese historial no reproduce el mismo error de interpretación. No acredita por sí sola los negativos ni la totalidad de las etiquetas.

Si la reconstrucción utilizó `fecha_pago` como fecha de cancelación efectiva, debe revisarse y recalcularse. Conservar el resultado anterior como versión histórica; no presentarlo como aceptación definitiva.

### 4.4. Diferencia entre el AP y la reconstrucción actual

El AP plantea alrededor de 100.000 créditos con trayectorias simuladas completas de doce meses. La reconstrucción reportada deja 70.840 candidatos.

| Ruta | Tratamiento |
|---|---|
| Continuar con los datos actuales | Documentar 100.000 créditos de origen, 70.840 candidatos y 29.160 excluidos. El total aceptado puede disminuir por inconsistencias. |
| Generar una nueva versión completa | Conservar un generador reproducible, simular el horizonte completo por crédito y recalcular todos los conteos y etiquetas. |

Esta consolidación no selecciona una ruta de generación ni reincluye registros excluidos. La ruta que se implemente debe reflejarse en código, contrato, TB3 y AP.

La referencia histórica de corte 31/08/2026 proviene del diseño anterior. Si se conserva, una condición temporal necesaria será:

`fecha_desembolso + 12 meses <= fecha_corte`

Con ese corte, el último desembolso compatible con doce meses completos sería el 31/08/2025. Esta condición no demuestra cobertura de pagos. Los documentos actualizados no ratifican por sí solos ese corte para una nueva versión del experimento.

## 5. Casos especiales, refinanciaciones y reprogramaciones

### 5.1. Alcance simplificado

Confirmado por Jorge:

- Reversos, condonaciones y otras excepciones no se desarrollarán dentro del flujo automático principal.
- Los casos especiales se derivarán a revisión manual con un asesor financiero.
- Una refinanciación o reprogramación se representará como un crédito nuevo, con nuevo código y nuevas fechas.
- El crédito anterior quedará cancelado para abrir la nueva operación.

Controles técnicos propuestos:

- Conservar el identificador del cliente entre las operaciones.
- Distinguir la cancelación por sustitución de una cancelación ordinaria, si la fuente lo permite.
- Conservar una relación entre el crédito nuevo y el anterior cuando esté disponible.
- Mantener el historial y los eventos ya ocurridos en el crédito anterior.
- No convertir una cancelación por sustitución en una etiqueta negativa.
- Excluir de la aceptación automática los casos cuya sustitución impida interpretar el horizonte y derivarlos a revisión manual.

Dejar estos casos fuera de la automatización no equivale a declarar que nunca existieron en los datos históricos.

## 6. Originación y predictores

### 6.1. Regla de disponibilidad

El modelo evalúa al solicitante durante la originación. Cada predictor debe corresponder a información conocida en ese momento.

Condición de control:

`fecha_disponibilidad_predictor <= fecha_evaluacion`

Una fecha de referencia antigua no demuestra que la información estuviera disponible a tiempo: también importa cuándo se recibió o pudo consultar.

Para simplificar el prototipo, se propone conservar una ficha por evaluación con los valores realmente utilizados y su fecha. No es necesario construir todo un sistema de versiones históricas para la interfaz. Los registros ya existentes siguen requiriendo evidencia si sus snapshots son posteriores al desembolso.

Jorge indicó que existen históricos, pero no se conoce todavía la tabla o campo físico que acredita la disponibilidad en originación. Registrar esa fuente como pendiente, sin inventarla.

### 6.2. Contrato académico disponible

La Tabla 56 del TB3 contiene los siguientes campos [D1]. Los rangos son reglas del documento académico, no límites oficiales de la empresa.

| Campo | Tipo / regla documentada | Observación para implementación |
|---|---|---|
| `cliente_id` | Texto; seudonimizado | Identificación y agrupación; excluir como predictor. |
| `fecha_solicitud` | Fecha | Confirmar su relación con el momento efectivo de evaluación. |
| `edad` | Entero; 18–85 | Calcular a la fecha de evaluación. |
| `estado_civil` | Categórica | Utilizar el valor disponible al evaluar. |
| `nivel_educativo` | Categórica | Fuente pendiente de identificar. |
| `departamento` | Categórica | Ubicación disponible al evaluar. |
| `actividad_economica` | Categórica | Actividad conocida al evaluar. |
| `tipo_vivienda` | Categórica | Fuente pendiente de identificar. |
| `canal_originacion` | Categórica | Canal de la solicitud evaluada. |
| `antiguedad_negocio_meses` | Entero; 0–600 | Antigüedad al momento de evaluación. |
| `ingreso_mensual` | Decimal; 0–500.000 | Precisar moneda y significado del ingreso. |
| `ventas_mensuales` | Decimal; 0–2.000.000 | Precisar moneda, periodo y diferencia respecto de ingresos. |
| `monto_solicitado` | Decimal; 100–500.000 | Revisar nombre por el flujo de monto propuesto explicado por Jorge. |
| `plazo_meses` | Entero; 1–60 | Condición conocida del escenario antes de calcular su riesgo. |
| `tasa_interes_anual` | Decimal; 0–120 | Precisar tipo de tasa y unidad: porcentaje o fracción. |
| `n_entidades_sbs` | Entero; 0–30 | Último reporte disponible al evaluar. |
| `deuda_total_sbs` | Decimal; 0–5.000.000 | Precisar moneda y fecha del reporte. |
| `max_dias_atraso_12m` | Entero; 0–720 | Ventana histórica anterior a la evaluación; definir cálculo. |
| `n_creditos_previos` | Entero; 0–100 | Operaciones anteriores conocidas al evaluar. |
| `calificacion_sbs` | Ordinal: Normal, CPP, Deficiente, Dudoso, Pérdida | Último reporte disponible al evaluar. |
| `tiene_garantia` | Booleana | Condición conocida antes de obtener la predicción. |
| `default_12m` | Entero binario | Objetivo; equivalente semántico de `target_incumplimiento`. |

El contrato documental no acredita que todos los campos existan en la base o tengan valores utilizables. La solicitud de nuevas definiciones de obligatoriedad al negocio quedó fuera de esta ronda por indicación de Jorge; la revisión técnica de disponibilidad continúa siendo necesaria.

El rango de `max_dias_atraso_12m` no debe interpretarse como duración de la ventana. Un atraso ya iniciado antes de la ventana puede tener una antigüedad superior a doce meses; es necesario documentar qué mide realmente ese campo.

### 6.3. Diccionario que debe completar el código

Por predictor:

- Nombre funcional y nombre físico.
- Significado y fórmula de cálculo.
- Fuente, tabla y campo.
- Tipo, unidad y moneda.
- Ventana histórica o periodo de referencia.
- Fecha en que estuvo disponible.
- Tratamiento de nulos, categorías y valores inválidos.
- Evidencia de disponibilidad en originación.
- Estado: disponible, reconstruible con evidencia, simulado o excluido.

Tratamientos:

- Recalcular edad y antigüedad respecto de la evaluación.
- No utilizar mora futura, cuotas pagadas posteriores, saldo posterior o estado final del crédito evaluado como predictores.
- Admitir antecedentes de otros créditos únicamente cuando fueran conocidos antes de evaluar el nuevo crédito.
- No completar columnas totalmente nulas con cero para aparentar que el dato existe.
- Resolver su fuente, excluirlas justificadamente o generarlas de forma explícita en una nueva simulación.
- La imputación de faltantes parciales se ajusta exclusivamente con entrenamiento.

### 6.4. Información SBS

Jorge informa una referencia interna el día 30 de cada mes.

- Utilizar el último reporte efectivamente disponible al evaluar.
- Conservar por separado el periodo del reporte y su fecha de disponibilidad.
- No asignar a una evaluación anterior información recibida después.
- Para febrero, usar el último día del mes es una **convención propuesta**, todavía no confirmada como regla de negocio.

### 6.5. Montos y evaluación visual

Jorge indica que el prototipo evaluará al cliente y establecerá montos y condiciones.

Propuesta de implementación:

1. Conservar la ficha del solicitante.
2. Definir el monto y plazo del escenario que se evaluará.
3. Calcular el riesgo de ese escenario.
4. Mostrar el resultado y las condiciones propuestas.

Si el importe lo establece el sistema, `monto_propuesto` es un nombre funcional más preciso que `monto_solicitado`. Si existe un importe solicitado por el cliente, conservar ambos por separado.

Un monto fijado antes de la predicción puede ser entrada del escenario. Un monto calculado como consecuencia de esa misma predicción debe tratarse como salida, para evitar circularidad.

La forma exacta de proponer montos no quedó definida. No atribuir al modelo de riesgo una función de recomendación de montos que aún no esté implementada.

## 7. Población, procedencia y límites del sintético

### 7.1. Confirmaciones de Jorge

- La información del caso de estudio corresponde exclusivamente a microempresas.
- Se utilizaron aproximadamente 2.000 registros reales para generar los registros adicionales.
- No se dispone de estadísticas agregadas autorizadas de la empresa.

El TB3 precisa que la microempresa unipersonal debe cumplir los criterios de actividad y segmentación del estudio. RUC 10 identifica parte de la población, pero la pertenencia al segmento debe quedar descrita en los metadatos, sin introducir otros segmentos al experimento.

### 7.2. Redacción consolidada de procedencia

> El conjunto experimental comprende registros de microempresas del caso de estudio. Su construcción utilizó aproximadamente 2.000 registros reales como base para generar registros adicionales mediante un procedimiento sintético. Las reglas de generación, las relaciones entre variables y los parámetros empleados deben documentarse. No se dispone de estadísticas agregadas autorizadas para demostrar la representatividad de la distribución resultante respecto de la cartera de la empresa.

El AP afirma que los sintéticos se construyeron a partir de datos reales. La aclaración de Jorge respalda ese origen declarado, pero no reemplaza la descripción técnica del procedimiento.

Pendientes:

- Identificar la fuente y periodo de los registros base.
- Precisar si los aproximadamente 2.000 corresponden a créditos, clientes o filas de otra unidad.
- Determinar si permanecen dentro del conjunto final.
- Distinguir registros reales y sintéticos.
- Documentar las transformaciones utilizadas para ampliar el conjunto.
- Conservar generador, configuración, semilla y dependencias en futuras versiones.
- Si no se recupera el generador original, declarar esa limitación o crear una versión nueva reproducible.

### 7.3. Separación de registros relacionados

El AP establece que todos los créditos de un cliente deben permanecer en el mismo grupo.

Recomendación adicional para la ampliación sintética:

- Si varias filas derivan de un mismo registro o cliente real, conservar su procedencia cuando sea posible.
- Evitar repartir variantes del mismo origen entre entrenamiento y prueba.
- Si se ajusta un generador con datos reales para una nueva evaluación, separar primero los datos que se reservarán para evaluación.
- Si no existe trazabilidad de origen, documentar la limitación.

El rendimiento sobre sintéticos describe el comportamiento bajo esa simulación. No acredita por sí solo desempeño bancario real.

### 7.4. Parámetros históricos que no deben trasladarse como hechos vigentes

El diseño anterior y `parametros_y_fuentes.csv` [D3, D4] contienen estas referencias. Su vigencia y cumplimiento deben contrastarse con el dataset definitivo:

| Parámetro histórico | Tratamiento |
|---|---|
| Periodo 2020–31/08/2026 | Antecedente del diseño original; ratificar para la versión actual. |
| Entre 1 y 3 créditos por cliente | Regla histórica de simulación; verificar su cumplimiento. |
| Capital de trabajo / activo fijo: 80 % / 20 % | Regla del proyecto, no estadística autorizada de la cartera. |
| Plazos máximos de 24 y 36 meses por producto | Conciliar con el rango general 1–60 del contrato académico. |
| USD ≤15 % | Restricción histórica del proyecto, pendiente de verificar. |
| Edad mínima 18 sin máximo rígido en el diseño original | Conciliar con el máximo 85 del contrato académico vigente. |
| Tasas 2020–2025 y distribución geográfica aproximadas | Supuestos de simulación; no presentarlos como series oficiales. |
| Tasas SBS de septiembre de 2026 | Posteriores al corte histórico de agosto; revisar compatibilidad temporal y fuente exacta. |
| Rango TEA 30–55 % atribuido a activo fijo | Referencia histórica cuya fuente exacta continúa pendiente de verificación. |
| Objetivo ≥1 día de atraso en 90 días | Definición anterior, sustituida por ≥30 días en doce meses. |

En una nueva versión, clasificar cada parámetro como referencia pública verificada, regla del proyecto o supuesto de simulación.

El 5,3 % encontrado en la fuente SBS de junio de 2025 corresponde a cartera de alto riesgo de bancos no especializados en MYPE [R3]. No es la proporción de créditos que alcanza ≥30 días en sus primeros doce meses. No debe imponerse como prevalencia del target.

La ausencia de estadísticas autorizadas de la empresa no impide consultar fuentes públicas; exige distinguir su población, periodo y significado. No se debe declarar una calibración verificada cuando no se dispone de su evidencia.

## 8. Diseño experimental documentado

### 8.1. Preparación y evaluación

El AP [D2] establece:

- Aproximadamente 80 % para desarrollo y 20 % para prueba final.
- Separación antes de ajustar transformaciones.
- Cinco particiones de validación cruzada estratificada, respetando los grupos por cliente.
- Mismas particiones y registros de evaluación entre experimentos.
- Imputación, codificación, selección y remuestreo dentro del entrenamiento correspondiente.
- Codificación supervisada fuera de muestra, sin utilizar etiquetas de validación.
- Validación y prueba conservan la distribución original.
- Hiperparámetros y umbral seleccionados con datos de desarrollo y fijados antes de la prueba final.
- Presupuesto comparable de ajuste entre modelos.

Estos son requisitos documentados que deben demostrarse en los artefactos de ejecución.

### 8.2. Experimentos

| Experimento | Configuración | Propósito |
|---|---|---|
| E1: réplica metodológica adaptada | Preparación → RFECV → SMOTE-ENN → XGBoost. | Establecer referencia metodológica adaptada a la población y al sintético. |
| E2: propuesta | Preparación → Boruta → RFECV → SMOTE-ENN → XGBoost. | Evaluar el aporte de incorporar Boruta, la estabilidad y el desempeño. |

El AP toma como antecedente a Akinjole et al. [R4] y señala recall de la clase incumplidora como criterio de RFECV en E1. Esto es la configuración declarada por el AP; no se ha replicado ni verificado el código del artículo en esta consolidación.

Comparaciones adicionales documentadas:

- Regresión logística.
- Random Forest.
- LightGBM.
- CatBoost.
- Flujo con y sin remuestreo.

XGBoost permanece como modelo principal. Los demás son referencias comparativas.

### 8.3. Métricas y explicabilidad

Métricas previstas:

- AUC-ROC.
- Recall de la clase incumplidora.
- Precisión de la clase positiva.
- F1-score.
- Kolmogorov-Smirnov (KS).
- Brier Score.
- Matriz de confusión y curva de calibración.
- Media y dispersión entre particiones, más resultados de prueba final.

SMOTE-ENN debe evaluarse, no darse por beneficioso automáticamente. Revisar también la coherencia de los ejemplos generados cuando existen variables categóricas codificadas.

SHAP y LIME permanecen en el alcance global del proyecto para explicar las predicciones y revisar estabilidad. El TB3 actualizado posterga las tareas de explicabilidad y consulta individual al siguiente sprint.

## 9. Sprint 3, HU07 y reproducibilidad

El Sprint 3 se titula **Entrenamiento y evaluación comparativa del modelo** [D1].

Prioridades:

- Continuidad de HU07: ajuste y evaluación de XGBoost.
- HU08: entrenamiento de modelos de referencia.
- HU09: comparación y documentación.
- Cierre de verificaciones pendientes de HU04, HU05 y HU06.

Estimación consignada en el Planning: 52 horas de tareas técnicas y 8 de reserva, 60 horas referenciales en total. Es una propuesta de planificación, no evidencia de horas ejecutadas.

El TB3 registra primeras pruebas y código habilitado; las métricas, persistencia y verificación integral requieren consolidación. HU07 no debe cerrarse solo por existir código o un reporte preliminar.

Evidencias mínimas para XGBoost v1:

1. Identificador de la ejecución.
2. Versión del contrato y regla de etiquetado.
3. Versiones o hashes de los datasets.
4. Versión del código.
5. Identificadores de las particiones y agrupación por cliente.
6. Lista y orden de predictores.
7. Parámetros y semillas de cada etapa.
8. Versiones de dependencias.
9. Modelo y transformadores persistidos.
10. Predicciones de evaluación y etiqueta observada.
11. Métricas, umbral y criterio de selección.
12. Comando o instrucciones para reproducir.
13. Resultados de pruebas y limitaciones.

El TB3 plantea pruebas sin fallos y cobertura mínima de 70 % dentro de la DoD del sprint. Las 27 pruebas aprobadas y 94 % de cobertura reportadas para preparación de datos corresponden al Sprint 1; no acreditan la nueva reconstrucción ni el cierre de HU07.

El cumplimiento técnico de la DoD se evalúa por separado de lograr una mejora predictiva. Si un experimento no mejora, debe quedar registrado con sus resultados; no se debe presentar como mejora lograda.

## 10. Aceptación de etiquetas y predictores

### 10.1. Evidencias por cada uno de los seis puntos iniciales

| Punto | Evidencia necesaria | Estado actual |
|---|---|---|
| 1. Interpretación de pagos | Mapeo de campos, estados, fechas y verificación de ausencia de parciales en este flujo. | Regla aclarada; datos pendientes de contraste. |
| 2. Etiqueta reconstruida | Cálculo versionado, casos de borde, evidencia de positivos y cobertura de negativos. | Definición confirmada; conteos candidatos. |
| 3. Predictores en originación | Diccionario y disponibilidad temporal por variable. | Contrato preliminar disponible; fuentes incompletas. |
| 4. Población y sintético | Procedencia de los aproximadamente 2.000 registros, método de ampliación y parámetros. | Origen declarado; trazabilidad incompleta. |
| 5. Trazabilidad técnica y académica | Consistencia entre contrato, código, TB3/AP y experimentos reproducibles. | Diseño definido; cierre pendiente. |
| 6. Contrato y aceptación | Versión consolidada, informe de controles, exclusiones y registro de revisión. | Este documento prepara el trabajo; no sustituye la validación. |

### 10.2. Campos de control propuestos

No son automáticamente predictores:

| Campo conceptual | Finalidad |
|---|---|
| `credito_id` | Identificar la unidad analítica. |
| `cliente_id` | Agrupar operaciones relacionadas. |
| `fecha_evaluacion` | Fijar el conocimiento permitido para predictores. |
| `fecha_desembolso` | Iniciar el horizonte del resultado. |
| `fecha_fin_horizonte` | Límite contractual de doce meses. |
| `fecha_fin_observacion` | Última observación acreditada. |
| `cobertura_completa` | Resultado de verificar seguimiento suficiente. |
| `horizonte_completo` | Resultado de verificar madurez temporal. |
| `fecha_evento` | Primera fecha acreditada del evento objetivo. |
| `cuota_evento_id` | Obligación que sustenta el evento. |
| `target_incumplimiento` | Etiqueta aceptada o sin asignación. |
| `estado_etiqueta` | Candidata, aceptada, excluida o pendiente de revisión. |
| `motivo_exclusion` | Razón trazable de exclusión. |
| `version_regla_target` | Regla que generó la etiqueta. |
| `origen_dato` | Real o sintético, cuando pueda determinarse. |
| `id_origen_sintetico` | Procedencia de filas relacionadas, cuando se conserve. |

### 10.3. Controles mínimos

- Una fila analítica por crédito en esta formulación.
- Integridad de relaciones entre cliente, crédito, cuota e historial.
- Fechas y estados compatibles con el cronograma.
- Cargo programado distinguido de cargo exitoso.
- Ausencia de pagos parciales aceptados automáticamente en este flujo.
- Revisión de días 29 y 30, aniversario, impagos y regularización posterior.
- Negativos con cobertura acreditada; un historial vacío no equivale a ausencia de mora.
- Exclusión de los registros con horizonte incompleto de la reconstrucción actual.
- Identificadores y objetivo fuera de los predictores.
- Predictores disponibles antes o en la evaluación.
- Separación por cliente y consideración de procedencia sintética.
- Transformaciones ajustadas solo dentro del entrenamiento.
- Reejecución consistente con versiones y semillas registradas.
- Registro de todas las exclusiones y correcciones.

La revisión manual de una muestra complementa los controles sobre el conjunto; no basta por sí sola para aceptar todos los negativos.

### 10.4. Validación con expertos

El AP propone cuatro expertos con experiencia conjunta en créditos, riesgos y ciencia de datos. Se prevé revisar los mismos casos sintéticos, incluyendo aciertos, falsos positivos y falsos negativos, mediante siete preguntas cerradas y una abierta [D2].

Esta evaluación se orienta a claridad, coherencia y utilidad del reporte. No sustituye la auditoría de etiquetas, la trazabilidad temporal ni la evaluación predictiva reproducible.

## 11. Correcciones documentales pendientes

1. **Objetivo único:** sustituir referencias operativas a ≥1 día/90 días por ≥30 días/doce meses. Conservar la definición anterior únicamente como antecedente de versiones.
2. **Nombres de etiqueta:** unificar semánticamente `default_12m` y `target_incumplimiento`, con una sola rutina de cálculo.
3. **Semántica de pagos:** actualizar el diccionario y retirar supuestos de pagos parciales y de `fecha_pago` como fecha de cancelación.
4. **Tamaño del experimento:** conciliar 100.000 créditos con seguimiento completo del AP frente a 70.840 candidatos de la reconstrucción.
5. **Origen del sintético:** incorporar los aproximadamente 2.000 registros reales y describir el método de ampliación.
6. **Estado del Sprint 2:** los anexos aún muestran 29/29 puntos y HU04–HU07 aceptadas, mientras el desarrollo y Sprint 3 describen trabajo pendiente. Unificar con evidencia, sin contar planificación como ejecución.
7. **Alcance del Sprint 3:** alinear tablas anteriores con HU07–HU09 y la postergación de explicabilidad/consulta individual.
8. **Normativa:** el Reglamento de Gestión de Riesgos de Modelo fue aprobado mediante Resolución SBS N.º 053-2023, también expresada con ceros iniciales como 00053-2023 [R1]. La corrección aparece parcialmente en el TB3, pero otras secciones y la bibliografía del AP mantienen la N.º 04347-2024.
9. **Uso de la N.º 04347-2024:** esa norma trata modificaciones sobre compromisos, créditos no desembolsados y normativa relacionada [R2]. Revisar cada cita por su contenido; no sustituir referencias de forma indiscriminada.
10. **Parámetros y rangos:** conciliar límites por producto y reglas del diseño anterior con el contrato actual; identificar cuáles son simulados y cuáles tienen respaldo público verificable.

Alinear documentación con una norma no acredita por sí solo cumplimiento regulatorio ni validación institucional del experimento.

## 12. Orden de trabajo para el proyecto de código

1. Congelar una copia identificable de los datos y resultados actuales.
2. Inspeccionar el esquema y comprobar la semántica de los campos de pagos.
3. Localizar la evidencia de cobro real o el historial de mora utilizable.
4. Formalizar las convenciones temporales y la regla única de etiquetado.
5. Recalcular o verificar las etiquetas y generar el informe de cobertura y exclusiones.
6. Resolver el mapeo y disponibilidad de los predictores; ajustar el contrato a lo demostrable.
7. Documentar el origen real/sintético y agrupar registros relacionados.
8. Definir las particiones comunes de desarrollo y prueba.
9. Ejecutar E1, E2 y comparaciones bajo las mismas condiciones.
10. Guardar modelo, transformadores, predicciones, métricas y configuración.
11. Consolidar evidencias para HU04–HU09 según corresponda.
12. Actualizar TB3 y AP con los resultados efectivamente obtenidos.

La decisión entre mantener la reconstrucción o generar una nueva versión debe tomarse después de identificar qué evidencia existe. Si se genera una nueva versión, conservar el generador desde el inicio.

## 13. Mensaje breve para incorporar al contexto del proyecto

> Trabajamos con un modelo XGBoost de riesgo en originación para microempresas unipersonales. La unidad analítica es un crédito y el evento es atraso ≥30 días dentro de los doce meses posteriores al desembolso. Este flujo utiliza cargos automáticos completos y no admite pagos parciales. `fecha_pago` representa el vencimiento programado, por lo que no acredita la fecha real de cancelación. La reconstrucción debe sustentarse en cobros efectivos o en historial de mora consistente. Los 30.100 positivos y 40.740 negativos siguen siendo candidatos, y los 29.160 registros con horizonte incompleto permanecen excluidos de la reconstrucción actual. Los predictores deben estar disponibles al evaluar la solicitud. El conjunto se amplió a partir de aproximadamente 2.000 registros reales y no contamos con estadísticas agregadas autorizadas de la empresa; falta documentar el procedimiento de generación. Las excepciones se derivan a revisión manual. Refinanciaciones y reprogramaciones se representan como nuevos créditos, conservando cliente e historial anterior. La evaluación compara RFECV–SMOTE-ENN–XGBoost frente a Boruta–RFECV–SMOTE-ENN–XGBoost, con particiones comunes por cliente, prueba independiente y transformaciones ajustadas solo con entrenamiento. HU07 continúa abierta hasta consolidar evidencias reproducibles.

## 14. Fuentes y alcance de la revisión

### Documentos del proyecto

- **[D1]** [TB3-261-2097-02-YL-u202316942-u201922641.docx](https://chatgpt.com/library?file_id=libfile_c3caba2ae7408191afc2f7acfe37c500&account_id=personal). Versión compartida el 29/11/2026. Se revisaron las secciones relevantes de alcance, contrato, sprints, glosario y anexos.
- **[D2]** [AP-261-2097-02-YL-u202316942-u201922641.docx](https://chatgpt.com/library?file_id=libfile_c39e10341c8c819190388d9ec2607e55&account_id=personal). Versión compartida el 29/11/2026. Propuesta, validación, experimentos y juicio de expertos.
- **[D3]** [parametros_y_fuentes.csv](https://chatgpt.com/library?file_id=libfile_e8e042b559c081919849a4d9e7d83297&account_id=personal). Antecedente histórico; conserva una definición de target sustituida.
- **[D4]** [prompt_maestro_dataset_crediticio.txt](https://chatgpt.com/library?file_id=libfile_bc939eb9257c8191b0d44f4faed5f497&account_id=personal). Especificación histórica del dataset; no equivale al código del generador ni demuestra su ejecución.
- **[D5]** Aclaraciones de Jorge La Rosa en esta conversación, 29/11/2026: cargos automáticos completos, sin pagos parciales; vencimiento; días calendario; excepciones manuales; sustitución de créditos; información SBS; población y origen de los sintéticos.

### Referencias externas

- **[R1]** SBS. [SBS aprueba el Reglamento de Gestión de Riesgos de Modelo](https://www.sbs.gob.pe/noticia/detallenoticia/idnoticia/2647/trk/article-ssr-frontend-pulse_little-text-block). Resolución N.º 053-2023.
- **[R2]** SBS. [Resolución N.º 04347-2024](https://intranet2.sbs.gob.pe/dv_int_cn/2470/v1.0/Adjuntos/R.4347-2024.pdf).
- **[R3]** SBS. [Oficio N.º 50615-2025-SBS e Informe Conjunto N.º 00146-2025-SBS](https://www.sbs.gob.pe/Portals/0/OFICIO%20N%2050615%20-%202025%20-%20SBS-PRI.pdf). Contexto del 5,3 % de cartera de alto riesgo; no equivale al target del proyecto.
- **[R4]** Akinjole et al. (2024). [Ensemble-Based Machine Learning Algorithm for Loan Default Risk Prediction](https://doi.org/10.3390/math12213423). Antecedente identificado en el AP; la descripción experimental de este consolidado procede del AP.

Las fuentes externas R1–R3 fueron consultadas durante la revisión de esta conversación. No se ejecutaron consultas a la base de datos, no se recalcularon etiquetas y no se entrenaron modelos al preparar este archivo.

