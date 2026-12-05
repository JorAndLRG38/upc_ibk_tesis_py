# Plan estratégico incremental del proyecto

> **Actualización 04/12/2026:** fuente fija para simulación académica; se descarta integrar un dataset real. El [contrato metodológico v2.2](training/config/contrato_metodologico_v2.yaml) cierra las reglas. La reconstrucción estricta conserva 0 etiquetas acreditables; un [escenario derivado](docs/SIMULACION_FUENTE_FIJA.md) prepara 52 958 etiquetas simuladas con seis factores y sin SBS. HU04–HU06 y la aceptación formal siguen pendientes. El [informe anterior](docs/CIERRE_SPRINT2_2026-11-30.md) conserva el diagnóstico histórico.

## Propósito

Este documento establece una ruta de trabajo gradual para desarrollar y documentar el proyecto de tesis. Cada cambio se solicitará y validará por separado. El objetivo es mantener trazabilidad entre el planteamiento de la tesis, los datos, la selección de variables, el entrenamiento y la evaluación final.

El plan evita adelantar una implementación compleja antes de confirmar los criterios metodológicos, las fuentes de datos y el objetivo predictivo.

## Alcance conocido

La revisión actual se realizó sobre el repositorio, su documentación y el documento de tesis proporcionado. La alineación metodológica y su trazabilidad están registradas en [decisiones metodológicas](./docs/decisiones_metodologicas.md) y la [matriz de trazabilidad](./docs/matriz_trazabilidad.md). El proyecto contiene una base experimental para:

- ingesta, limpieza y validación de datos;
- análisis exploratorio;
- selección inicial con Boruta;
- refinamiento con RFECV;
- balanceo experimental con SMOTE-ENN;
- particiones agrupadas por cliente;
- pruebas automatizadas del flujo existente.

La ejecución actual trabaja con variables numéricas y datos académicos. La tesis revisada documenta `default_12m`: atraso de al menos 30 días durante los 12 meses posteriores al desembolso, en solicitudes evaluadas en originación. La regla está cerrada para la simulación; su aplicación a la fuente fija no produce etiquetas acreditables con los cobros y la cobertura disponibles. Debe mantenerse uniforme entre la tesis, el contrato, el código y los reportes.

Actualmente no se consideran implementados:

- cálculo de AUC como métrica de evaluación;
- extracción temporal completa desde SQL Server;
- acreditación de etiquetas `default_12m` en la fuente fija;
- entrenamiento y evaluación final de XGBoost;
- validación temporal y análisis de generalización dentro del escenario sintético; no se afirmará generalización a una cartera real.

## Principios de trabajo

1. **Un cambio por solicitud.** Cada etapa debe poder revisarse, ejecutarse y revertirse de forma independiente.
2. **Primero evidencia, después implementación.** Antes de modificar código se revisarán los archivos, contratos, dependencias, pruebas y resultados existentes.
3. **No mezclar selección con evaluación final.** Boruta y RFECV ayudan a seleccionar variables; AUC debe calcularse sobre predicciones de un clasificador y particiones no utilizadas para ajustar el modelo.
4. **Prevenir fuga de información.** La transformación, selección, balanceo y entrenamiento deben ajustarse únicamente con los datos permitidos en cada partición.
5. **Preservar la trazabilidad.** Cada resultado debe registrar fuente, objetivo, variables, configuración, partición, semilla, versiones y limitaciones.
6. **No presentar datos académicos como validación bancaria.** Las ejecuciones sintéticas servirán para probar el flujo técnico, no para afirmar desempeño real.
7. **Usar la nomenclatura confirmada.** La métrica correcta es KS; K2 fue un error al formular la solicitud inicial y no es una técnica adicional del proyecto.
8. **Registrar cada intervención.** Todo cambio o ejecución relevante debe anotarse en [BITACORA_DESARROLLO.md](./BITACORA_DESARROLLO.md), con fecha, hora, solicitud, archivos afectados y resultado breve.

## Ruta de desarrollo propuesta

Las fases 0 (alineación documental) y 1 (línea base técnica) están completadas. Sus resultados permanecen en la [matriz de trazabilidad](./docs/matriz_trazabilidad.md), las [decisiones metodológicas](./docs/decisiones_metodologicas.md) y la [línea base de Fase 1](./docs/LINEA_BASE_FASE1.md). Las cuestiones que necesitan datos definitivos o evidencia externa siguen abiertas en esos documentos y se resolverán en las fases correspondientes.

### Fase 2. Formalizar datos y objetivo predictivo

**Objetivo:** asegurar que el flujo use una etiqueta coherente con la tesis.

**Estado al 27/11/2026:** iniciada. El usuario confirmó que la BD es sintética,
con objetivo ≥1 día / 90 días desde snapshot, y decidió **conservar ≥30 días /
12 meses desde desembolso en la tesis y adaptar los datos**. Las 341 diferencias
del contraste con 12 meses no demuestran errores de la etiqueta de 90 días.
El contraste dentro de su propia ventana detectó 3.388 discrepancias con
historial que requieren conciliación. Hay 70.840 créditos con horizonte de
12 meses transcurrido al corte; el seguimiento completo sigue sin acreditarse.
`target_incumplimiento` no se adopta como `default_12m`.
El [informe de Fase 2](./docs/FASE2_DATOS_OBJETIVO.md) registra consultas
reproducibles, resultados, contrato propuesto y condiciones para cerrar la
fase. La fase permanece pendiente de validación; no se adelanta modelamiento.
El usuario no conserva el generador original; se implementó una
[reconstrucción candidata desde cuotas](./docs/RECONSTRUCCION_DEFAULT12M.md).
La regla v2 aplicada estrictamente a la fuente fija dejó **0 etiquetas
acreditables**, porque faltan cobros y cobertura; los conteos candidatos
anteriores fueron retirados. La [capa derivada](./docs/SIMULACION_FUENTE_FIJA.md)
simula esos eventos y prepara 52 958 filas, separadas de la fuente original.
No se ha integrado esta salida a HU04–HU06 ni habilitado entrenamiento.

Actividades, en orden:

1. **Primero:** conservar la regla cerrada de `default_12m` y comprobar en la fuente fija los cobros, la cobertura y el horizonte de cada crédito; mantener sin etiqueta los casos sin evidencia.
2. Localizar y revisar el código, las configuraciones y las evidencias de XGBoost v1 mencionados en la tesis. Registrar si existen fuera de este checkout y si son reproducibles; no dar HU07 por implementada sin esa verificación.
3. Precisar la unidad de observación y las fechas de solicitud, desembolso, corte y seguimiento.
4. Identificar las variables disponibles en originación y sus ventanas históricas.
5. Verificar duplicados, clientes compartidos y disponibilidad histórica.
6. Aplicar el [contrato metodológico v2.2](training/config/contrato_metodologico_v2.yaml) sin cambiar el contrato operativo de la demo; corregir referencias heredadas a 90 días cuando se integren salidas nuevas.

**Resultado esperado:** reglas cerradas y estado de datos explícito antes del modelamiento, más el estado verificable de XGBoost v1 registrado para conservar la trazabilidad de HU07. La reejecución de HU04–HU06 y la aceptación formal permanecen pendientes.

### Fase 3. Integrar la fuente sintética fija

**Objetivo:** conectar de forma trazable la fuente fija con el pipeline de simulación, sin incorporar datos reales.

Actividades:

- validar consultas y relaciones de SQL Server;
- extraer un conjunto controlado de desarrollo;
- conservar trazabilidad y seudonimización;
- comparar esquema y distribuciones contra el contrato;
- probar que la extracción no modifica la base de datos.

**Resultado esperado:** dataset reproducible de desarrollo, con controles de seguridad y calidad.

### Fase 4. Definir el protocolo de selección de variables

**Objetivo:** establecer una comparación justa entre los métodos de selección.

Actividades:

- conservar como protocolo base el orden Boruta y RFECV, que es el que aparece en la tesis;
- definir si cada método se ejecutará por separado o como filtro encadenado;
- especificar folds, agrupación por cliente y semilla;
- definir cómo se tratarán variables numéricas, categóricas, booleanas y faltantes;
- evitar que el test o una partición temporal futura participe en la selección;
- registrar variables seleccionadas, ranking, estabilidad entre folds y criterios de descarte.

**Resultado esperado:** protocolo de selección aprobado antes de agregar implementaciones.

### Fase 5. Implementar y validar los métodos faltantes

**Objetivo:** agregar únicamente los componentes necesarios, en cambios pequeños.

Orden sugerido:

1. consolidar el reporte comparable de Boruta y RFECV;
2. entrenar un clasificador base que genere probabilidades;
3. incorporar AUC ROC y, si corresponde, AUC de Precision-Recall;
4. incorporar Recall, F1-score, KS y Brier Score según la tesis;
5. comparar resultados por método y por partición;
6. revisar estabilidad y posibles fugas de información.

**Resultado esperado:** ejecutables independientes o parametrizables, con pruebas enfocadas y reportes reproducibles.

### Fase 6. Entrenar y evaluar el modelo final

**Objetivo:** medir capacidad predictiva sobre datos no utilizados durante la selección.

Actividades:

- definir baseline sin selección y baseline sin remuestreo;
- entrenar XGBoost u otro modelo definido por la tesis;
- evaluar AUC, Average Precision, recall, precisión, F1, KS y calibración cuando corresponda;
- usar validación temporal y mantener un conjunto de prueba final aislado;
- analizar umbrales según el objetivo operativo;
- reportar intervalos o variabilidad entre particiones cuando sea posible.

**Resultado esperado:** evaluación de desempeño, no solo selección de variables.

### Fase 7. Documentación y cierre

**Objetivo:** convertir la evidencia técnica en material utilizable para la tesis.

Actividades:

- actualizar README y documentación de ejecución;
- guardar configuración y manifiestos de cada experimento;
- generar tablas de variables y métricas;
- documentar limitaciones y decisiones descartadas;
- vincular cada resultado con el capítulo o sección correspondiente de la tesis.

**Resultado esperado:** resultados reproducibles y defendibles académicamente.

## Criterios para aceptar cada cambio

Antes de pasar a la siguiente etapa, cada cambio deberá cumplir:

- existe una prueba o verificación concreta;
- no rompe las pruebas anteriores;
- la ejecución se puede repetir con una configuración explícita;
- se conocen las entradas, salidas y artefactos generados;
- se documentan las limitaciones;
- no se afirma desempeño predictivo si solo se ejecutó selección de variables;
- el cambio mantiene separadas las particiones de entrenamiento, validación y prueba.

## Próxima solicitud recomendada

La siguiente acción es validar los supuestos de pagos y la cobertura de la
reconstrucción candidata de `default_12m`, completar las variables de
originación y acreditar población simulada. El usuario no conserva el
generador original. Resolver también las discrepancias de la etiqueta de
origen según el informe de Fase 2. La regla declarada
de `target_incumplimiento` ya se conoce: ≥1 día / 90 días desde snapshot;
corresponde a otro objetivo.
El CSV de parámetros ya fue recibido, preservado y [revisado](./docs/REVISION_PARAMETROS_FUENTES.md);
la verificación de citas sigue parcial. Los ZIP locales contienen los datos,
pero no el código generador.
Después se completará la revisión de evidencia de XGBoost v1. La métrica
confirmada es KS.

