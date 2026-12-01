# Revisión de parámetros y fuentes del sintético

> **Actualización 30/11/2026:** las aclaraciones de negocio sustituyen la interpretación de pagos y la procedencia anteriores. Los conteos candidatos v1 quedan retirados como evidencia vigente. Consultar el [informe de cierre](CIERRE_SPRINT2_2026-11-30.md); el Sprint 2 no tiene aceptación integral.

## Archivo recibido y trazabilidad

El usuario proporcionó el 27/11/2026 el archivo local
`C:\Users\jorAN\Downloads\parametros_y_fuentes.csv`. Se conserva una
[copia íntegra](./fuentes/parametros_y_fuentes_original.csv), sin modificar el
original. Contiene **12 filas y 7 columnas**, sin filas incompletas: 6
clasificadas por el archivo como `OFICIAL`, 3 como `REGLA_PROYECTO` y 3 como
`SUPUESTO_CALIBRADO`. Hay 5 URL distintas. La clasificación `OFICIAL` se
interpreta como declaración del archivo, no como verificación automática.

SHA-256 de los bytes recibidos:
`8dcfe0db160c63ace798c5bf8a8f387fc4aada8a3a6a69a417ea6be1a8500395`.

El CSV es idéntico al contenido con ese nombre en los ZIP locales
`dataset_crediticio_sintetico_100k.zip` (16 entradas) y `dataset.zip` (14).
También se revisaron el README, los encabezados y el resumen de validación
del primer ZIP, su carpeta extraída, y `prompt_dataset_crediticio.txt`.
**Ninguno de los dos ZIP ni la carpeta extraída revisada contiene código generador
Python o SQL.** El usuario confirmó después que no conserva ese código. El prompt describe requisitos; no es código ejecutable ni
prueba de cumplimiento. El DDL encontrado describe el esquema; no se lo
considera un generador ni se ejecutó.

El `validacion_resumen.json` del ZIP declara los mismos conteos de créditos,
clientes, cuotas, historial, snapshots y clases observados en la auditoría de
BD. Declara además semilla 42 y controles satisfactorios, pero no incluye el
código que los produjo. Esa coincidencia de conteos no acredita identidad
fila a fila ni reproducibilidad. El CSV de la tabla analítica excluye
`dias_mora_max`; la columna persiste físicamente en la BD con valores nulos,
lo que aclara la diferencia entre el archivo y el esquema de carga.

## Referencias declaradas oficiales

Contraste realizado el 27/11/2026. No se sustituyen valores del archivo ni se
completan cifras históricas con cifras actuales de páginas dinámicas.

| Parámetro y valor del CSV | Resultado de la revisión | Uso admisible / pendiente |
|---|---|---|
| Ingreso promedio mensual INEI: S/ 1.925,9; abril 2025–marzo 2026 | Confirmado en el cuadro 1.28, página 25 del [informe INEI, primer trimestre 2026](https://www.inei.gob.pe/media/MenuRecursivo/boletines/empleo-nacional-i-trimestre-2026.pdf). También constan S/ 2.093,7 urbano y S/ 996,0 rural. | Es ingreso proveniente del trabajo de la población ocupada, no una distribución de ingresos de prestatarios RUC 10. Su uso como ancla de simulación necesita una transformación explícita. |
| Comercio y reparación: 38,9 % de altas empresariales, II trimestre 2025 | Confirmado en la página 7 del [boletín de demografía empresarial INEI](https://www.inei.gob.pe/media/MenuRecursivo/boletines/boletin_demografia_empresarial_iit2025.pdf). | Mide altas empresariales por actividad, no composición de una cartera crediticia ni exclusivamente personas naturales con RUC 10. Es una referencia indirecta. |
| Tasa microempresa MN: 58,13 % anual, septiembre 2026 | La [página SBS citada](https://www.sbs.gob.pe/app/stats/TasaDiaria_3micro.asp) es dinámica y muestra la tasa para una fecha concreta. La consulta actual no verifica el valor histórico del CSV, que no especifica día. | Recuperar fecha exacta y evidencia histórica. Septiembre 2026 es posterior al corte 31/08/2026; justificar calibración retrospectiva o reemplazar la referencia para simular información disponible en originación. |
| Tasa microempresa ME: 20,94 % anual, septiembre 2026 | Misma limitación de fecha y evidencia de la [consulta SBS](https://www.sbs.gob.pe/app/stats/TasaDiaria_3micro.asp). | No tratar la tasa del sistema financiero como tasa propia de Interbank ni sustituirla por la tasa actual. |
| Activo fijo Interbank: TEA de 30 a 55 % | El [enlace al tarifario](https://www.sbs.gob.pe/download/TipoTasa/files/00083_2_15.htm) devolvió HTTP 404 en esta revisión. | Rango no verificado; falta documento accesible, fecha, moneda y condiciones. El fallo del enlace no demuestra que el rango sea falso. |
| Cartera de alto riesgo, bancos no especializados en MYPE: 5,3 %, junio 2025 | Se identificó el [Oficio SBS 50615-2025](https://www.sbs.gob.pe/Portals/0/OFICIO%20N%2050615%20-%202025%20-%20SBS-PRI.pdf); la recuperación posterior agotó el tiempo. La cifra y su ubicación exacta quedan pendientes de confirmar. | Es un indicador agregado de cartera, no tasa de eventos de la etiqueta de 90 días ni de `default_12m`. No fijar la prevalencia del sintético en 5,3 %. |

La comprobación del valor publicado y la pertinencia para esta población son
controles distintos. Las dos referencias INEI verificadas no bastan para
validar una distribución crediticia de microempresas unipersonales.

## Reglas del proyecto y supuestos

| Fila del CSV | Clasificación declarada | Tratamiento para la adaptación |
|---|---|---|
| Capital de trabajo / activo fijo: 80 / 20 % | Regla del proyecto | Mantener como regla explícita, no atribuir a SBS. El resumen del ZIP declara 80.001 y 19.999 créditos. |
| Créditos USD: ≤15 % | Regla del proyecto | El resumen del ZIP declara 10.013 USD de 100.000; es resultado declarado de esa ejecución, no cuota oficial de mercado. |
| Objetivo: ≥1 día en próximos 90 días | Regla del proyecto | Describe la fuente original. El usuario confirmó **conservar ≥30 días / 12 meses desde desembolso** en la tesis; hay que reconstruir la etiqueta. |
| Tasas 2020–2025: curva anual por fecha | Supuesto calibrado | No se publica la curva ni sus parámetros en este CSV. No citarla como serie histórica oficial de Interbank. Falta el código/configuración de calibración. |
| Tipo de cambio: valores anuales aproximados | Supuesto calibrado | El CSV no aporta valores ni series BCRP. El prompt pedía tipos históricos oficiales; la evidencia recibida documenta una aproximación. Declarar la diferencia y revisar unidades y conversiones. |
| Distribución geográfica: ponderación sintética | Supuesto calibrado | No incluye pesos reproducibles. Ubigeos válidos no acreditan una distribución oficial; recuperar pesos y regla de muestreo. |

## Consecuencias para Fase 2

- Se resuelve la localización y revisión documental de
  `parametros_y_fuentes.csv`. La verificación de todas sus citas y su
  implementación en el generador continúa parcial.
- El prompt original declara población RUC 10, pero la BD no contiene RUC
  poblados. Se requiere acreditar la regla de simulación, sin contrastar
  personas ficticias con registros reales. El prompt permite edades avanzadas
  sin tope rígido; el límite de 85 del contrato de demo no queda validado por
  este documento.
- El prompt define el objetivo de 90 días en términos de **obligaciones del
  cliente**; la auditoría existente contrasta eventos **del crédito**. La
  selección de obligaciones y la distinción entre un nuevo atraso y mora
  persistente requieren el algoritmo original. Las 3.388 discrepancias
  observadas siguen siendo un diagnóstico por crédito, no una reconstrucción
  completa del generador.
- El nuevo objetivo permanece en **≥30 días / 12 meses calendario desde el
  desembolso**, con horizonte completo y variables de originación. El CSV no
  aporta historial diario, transacciones de pagos parciales ni algoritmo para
  certificar negativos. No convierte los 70.384 candidatos maduros sin evento
  observado en negativos acreditados.
- Al confirmar que el generador original no se conserva, se implementó una
  [reconstrucción candidata desde créditos y cuotas](./RECONSTRUCCION_DEFAULT12M.md).
  Generó 30.100 positivos y 40.740 negativos candidatos, con 29.160 etiquetas
  nulas por horizonte incompleto. Sus supuestos de pagos siguen pendientes
  de validación y el resultado no está habilitado para entrenamiento. El
  [informe de Fase 2](./FASE2_DATOS_OBJETIVO.md) conserva los demás controles.

La auditoría de BD registra desde esta revisión la huella del archivo de
parámetros; acepta `--parameters-file` para seleccionar explícitamente otra
copia. La revisión estructural y de procedencia local está en
`reports/fase2/revision_parametros_y_fuentes.json`. Las referencias externas
se verificaron solo con fuentes primarias INEI y SBS.
