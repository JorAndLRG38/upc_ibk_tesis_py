# Reconstrucción candidata de `default_12m`

> **Actualización 30/11/2026:** las aclaraciones de negocio sustituyen la interpretación de pagos y la procedencia anteriores. Los conteos candidatos v1 quedan retirados como evidencia vigente. Consultar el [informe de cierre](CIERRE_SPRINT2_2026-11-30.md); el Sprint 2 no tiene aceptación integral.

## Resultado y alcance

El 27/11/2026 el usuario confirmó que conserva los CSV y ZIP, pero **no el
código generador original**. Se implementó un procedimiento independiente
para reconstruir una etiqueta candidata desde créditos y cuotas. No regenera
el sintético original ni reproduce la semilla 42.

Se conserva el objetivo acordado: **atraso ≥30 días dentro de los 12 meses
calendario posteriores al desembolso**, con horizonte completo al corte
31/08/2026. El resultado se llama `default_12m_candidato`, permanece separado
de la etiqueta original de 90 días y **no está habilitado para entrenamiento**.
Todavía deben acreditarse la semántica de pagos, cobertura y variables de
originación para cerrar el contrato y la Fase 2.

| Resultado de la reconstrucción | Créditos |
|---|---:|
| Créditos de entrada | 100.000 |
| Cuotas de entrada | 1.675.637 |
| Horizonte de 12 meses completo por calendario | 70.840 |
| Candidatos positivos | 30.100 |
| Candidatos negativos, condicionados a los supuestos siguientes | 40.740 |
| Horizonte incompleto: etiqueta candidata nula | 29.160 |
| Créditos con algún pago parcial en el cronograma al corte | 25.014 |

La tasa candidata no se calibró para alcanzar una meta. Resulta de aplicar
la regla a los pagos conservados y no es evidencia de prevalencia bancaria.
Los 70.384 candidatos maduros sin evento en el historial disperso **no se
convirtieron automáticamente en ceros**: la reconstrucción utiliza el
cronograma completo y los campos de pago bajo supuestos explícitos.

## Procedimiento

La [función de reconstrucción](../training/labeling.py) usa únicamente:

- `credito`: identificadores, fecha de desembolso y número de cuotas.
- `cuota`: identificadores, número, vencimiento, fecha de pago y montos
  programado/pagado.

Antes de calcular etiquetas comprueba claves y relaciones, números de cuota
consecutivos, cronogramas completos, vencimientos estrictamente crecientes,
fechas válidas, pagos no anteriores al desembolso ni posteriores al corte,
montos con precisión de centavos y ausencia de negativos o sobrepagos sin
explicación. Datos inconsistentes generan error, no eliminación silenciosa
de cuotas. El origen observado superó esos controles.

Para cada cuota define la fecha de alcanzar el umbral como
`fecha_vencimiento + 30 días`. Hay evento candidato si esa fecha está dentro
de los primeros 12 meses, ya ocurrió al corte y:

- el monto pagado al corte es menor que el programado; o
- la cuota está completamente pagada, pero se completó en el día 30 de
  atraso o después.

Un pago completo al día 29 no alcanza el umbral; al día 30 sí. Un pago
parcial no cancela el saldo pendiente. Un atraso que alcanza 30 días después
del aniversario no define el objetivo, aunque el atraso final sea mayor.
Se usan meses calendario: el aniversario del 29/02/2024 es 28/02/2025.

La etiqueta candidata por crédito es 1 cuando existe algún evento en la
ventana. Es 0 cuando no existe evento según ese procedimiento y el año
completo ya transcurrió. Los créditos con año incompleto conservan `null`,
incluso si ya se observó un evento, conforme al requisito de cohorte con
horizonte completo del plan.

## Supuestos pendientes de acreditar

1. `monto_pagado` es el acumulado observado al corte, sin reversos o pagos
   anulados omitidos.
2. Si el acumulado completa la obligación, `fecha_pago` es la fecha en que
   quedó totalmente pagada, no la fecha de un abono parcial anterior.
3. Una cuota con saldo parcial al corte sigue pendiente; su fecha de abono
   no implica cancelación total.
4. Los cronogramas completos reflejan las obligaciones efectivas, sin
   reprogramaciones, condonaciones o cancelaciones omitidas que alteren la
   obligación original.
5. Las fechas y montos representan observación al corte y no un muestreo
   incompleto de pagos.

Son condiciones de interpretación del procedimiento nuevo. El CSV de
parámetros, el prompt y el resumen de validación no prueban por sí solos que
el sintético original cumpla todas ellas. Por eso los negativos son
**candidatos condicionales**, no negativos ya acreditados. Todas las filas
incluyen `uso_entrenamiento_habilitado = false`, y el reporte conserva
`objetivo_default_12m_validado = false`. No se incluye una columna final
`default_12m` que pueda confundirse con la etiqueta validada del contrato.

## Ejecución y artefactos

Desde PowerShell, usando exclusivamente el ZIP sintético conservado:

```powershell
$env:RISK_PSEUDO_SALT = 'solo-reconstruccion-local-sintetica'
& .\.venv\Scripts\python.exe -m scripts.reconstruct_default12m `
  --source-zip C:\Users\jorAN\Downloads\dataset_crediticio_sintetico_100k.zip `
  --cutoff 2026-08-31
```

También admite `--source-dir` si existe una carpeta con `credito.csv` y
`cuota.csv`, y `--output-root` para el destino. Lee entradas concretas del
ZIP sin extraerlo. El comando es determinista para las mismas entradas,
versión del algoritmo, pandas y clave de seudonimización; los nombres de
carpeta y las fechas de ejecución cambian entre ejecuciones.

Ejecución observada: **27/11/2026 20:00:59 America/Lima**.
Directorio: `data/derived/fase2/20261128T010059Z_0a0ea9e9/`.

- `default_12m_candidatos.parquet`: 100.000 créditos, con identificadores de
  crédito y cliente seudonimizados, fechas, etiqueta candidata e indicadores
  diagnósticos. No es un vector de predictores.
- `default_12m_candidatos.parquet.manifest.json`: integridad de la salida.
- `reconstruccion.json`: conteos, supuestos, hashes de los dos CSV y del
  algoritmo, versión de pandas y huella lógica del resultado.
- `contraste_historial.json`: verificación adicional agregada contra los
  positivos observados en el historial; no certifica negativos.

Los archivos originales y la BD permanecen sin cambios. Los resultados
locales están excluidos de Git; el código, las pruebas y esta documentación
quedan versionados.

## Verificación y pendientes

Los **456 créditos maduros con evento ≥30 observado** en el historial dentro
del primer año resultaron positivos en la reconstrucción; ninguno quedó
como candidato negativo. Esta concordancia positiva no valida los supuestos
de cobertura para los restantes créditos.

Las [20 pruebas de reconstrucción](../test/test_default12m_labeling.py) cubren
el umbral, el límite del aniversario y año bisiesto, pagos parciales,
horizonte incompleto, cronogramas inconsistentes, fechas/montos inválidos,
lectura ZIP, seudonimización, integridad de salida, determinismo y fallos sin
artefacto de éxito. La suite completa del proyecto aprobó 109 pruebas.

El pendiente ya no es localizar un generador que el usuario no conserva.
Se deben validar los supuestos de los campos de pagos con evidencia
suficiente o definir una nueva simulación auditable que los garantice,
además de cerrar población simulada y variables de originación. Hasta
entonces se conserva el resultado como candidato y la Fase 2 permanece
abierta. El entrenamiento y las métricas finales siguen fuera de este cambio.
