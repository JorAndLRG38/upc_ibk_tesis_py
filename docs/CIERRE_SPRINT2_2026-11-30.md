# Revisión de cierre del Sprint 2 — 30/11/2026

## Resultado

**Correcciones implementadas y verificadas; cierre integral no acreditado.**
La referencia de esta intervención es el [consolidado aportado por el
usuario](../CONSOLIDADO_TECNICO_RIESGO_UPC_2026-11-29.md). Se aplicaron sus
definiciones confirmadas al código. Sus propuestas, planificación, citas y
conteos anteriores no se trataron como resultados ejecutados ni como
autorización para inventar datos o declarar HU07 terminada. TB3 y AP no se
editaron: no están disponibles como archivos locales en esta intervención.

## Cambios realizados

- Regla de etiquetado **2.0.0**: `fecha_pago` es vencimiento programado;
  no se utiliza para inferir cancelación ni mora efectiva.
- Los cobros se sustentan exclusivamente en `fecha_ejecucion_cargo` explícita,
  o en un estado no ejecutado confirmado. Un importe sin fecha real de
  ejecución no acredita un pago puntual. Un cero o un nulo no acredita un
  intento fallido.
- Los importes parciales y las discrepancias entre fechas programadas se
  marcan para revisión manual. No se convierten en cuotas completas.
- Un negativo candidato requiere cobertura declarada, fecha de fin de
  observación suficiente y estados de todas las cuotas acreditados. La
  madurez por calendario no sustituye cobertura. Los positivos preservan el
  evento de atraso aunque se regularice después; el horizonte incompleto
  sigue excluido.
- Se conserva la convención de meses calendario, aniversario inclusivo y
  pago efectivo al día 30 como evento. El cálculo continúa siendo único
  en `training.labeling.reconstruct_default12m`.
- El nuevo [contrato metodológico](../training/config/contrato_metodologico_v2.yaml)
  identifica unidad crédito, origen declarado real/sintético, alias del
  objetivo, mapeos y estados de los predictores. No modifica silenciosamente
  el contrato de demo ni asigna al target físico anterior de 90 días el
  significado de 12 meses.
- Se corrigieron nombres y mensajes operativos de 90 días en Sprint 2 y
  Colab. Se regeneraron el script autónomo y el notebook. Las referencias
  históricas del dataset anterior se conservan como antecedentes.
- Se retiraron como evidencia vigente los 30.100 positivos y 40.740
  negativos candidatos v1. Los archivos originales permanecen conservados.

## Congelación y contraste físico

Se guardaron hashes de los artefactos anteriores en:
`reports/cierre_sprint2/20261201T012044Z/congelacion.json`.
La versión de código previa es el commit `b790134`. No se modificó la BD.

Consulta realizada sobre SQL Server en modo de solo lectura, con metadatos
y agregados; no se exportaron datos personales:

| Control físico | Resultado |
|---|---:|
| Cuotas | 1.675.637 |
| `fecha_pago` igual a vencimiento | 1.052.987 |
| Fechas distintas | 212.107 |
| `fecha_pago` nula | 410.543 |
| Importes parciales | 30.949 |
| Cuotas con estado `PAR` | 30.949; todas coinciden con importes parciales |
| Filas de `pago_cuota` | 0 |
| Cortes en `historial_mora` | 214.585 |
| Registros de información financiera | 0 |

La columna conceptual `fecha_ejecucion_cargo` no existe en `cuota` según el
esquema inspeccionado. `pago_cuota.fecha_pago` podría aportar ejecución si
estuviera poblada y verificada, pero esa tabla está vacía. No se renombran
campos ni se sobrescriben fechas. El historial disperso no se certificó como
fuente completa ni independiente del error anterior.

Evidencia: `reports/cierre_sprint2/20261201T012044Z/contraste_fisico.json`.
La consulta reproducible de correspondencia de fechas y parciales está
incluida en `scripts/audit_phase2_database.py` como `semantica_pagos_v2`.

## Reejecución de la fuente conservada

Se volvió a ejecutar el comando existente sobre el ZIP, manteniendo el
31/08/2026 **solo como corte histórico de esta comparación**, no como corte
aprobado para una nueva simulación:

```powershell
$env:RISK_PSEUDO_SALT = 'solo-reconstruccion-local-sintetica'
& .\.venv\Scripts\python.exe -m scripts.reconstruct_default12m `
  --source-zip C:\Users\jorAN\Downloads\dataset_crediticio_sintetico_100k.zip `
  --cutoff 2026-08-31
```

| Resultado de la regla v2 | Créditos |
|---|---:|
| Entrada | 100.000 |
| Maduros por calendario | 70.840 |
| Horizonte incompleto | 29.160 |
| Con algún importe parcial | 25.014 |
| Con discrepancia entre fechas programadas | 76.027 |
| Sin evidencia completa de ejecución de cargos | 100.000 |
| Etiquetas candidatas asignadas con esta fuente | **0** |
| Etiquetas sin asignación | **100.000** |

Las razones pueden coexistir; no deben sumarse como grupos excluyentes. El
resultado no significa que los 100.000 créditos sean incumplidores ni buenos
pagadores: la fuente no acredita el cálculo con la semántica confirmada.

Salida nueva: `data/derived/fase2/20261201T012243Z_38472913/`.
Los identificadores se seudonimizan; todas las filas mantienen
`uso_entrenamiento_habilitado = false`. Los artefactos v1 no se borraron.

## Pruebas y cobertura

La suite completa aprobó **111 pruebas**, incluidas 22 de etiquetado.
Se midió **89,80 % de cobertura del paquete `training`**, frente al mínimo
de 70 %. Esta cobertura no se extiende por afirmación a toda la aplicación
ni demuestra desempeño predictivo. Persisten cuatro advertencias del
`TargetEncoder` existente.

```powershell
& .\.venv\Scripts\python.exe -m pytest -q -p no:cacheprovider `
  --cov=training --cov-report=term-missing `
  --cov-report=json:reports/cierre_sprint2/cobertura_training.json `
  --cov-fail-under=70
```

Después de la corrección final de mensajes y regeneración de Colab, las
pruebas del bundle y de auditoría también se ejecutaron satisfactoriamente.
Se prueban explícitamente fecha programada sin cobro, negativos sin
cobertura, parciales, discrepancias y fronteras temporales. No se entrenó un
modelo para forzar un cierre sobre etiquetas desconocidas.

## Condiciones pendientes de cierre integral

1. Aportar evidencia de ejecución de cargos o un historial de mora verificable
   con cobertura suficiente; resolver parciales y fechas incompatibles. La
   alternativa es una nueva versión reproducible con trayectoria completa,
   ruta que no se seleccionó automáticamente.
2. Identificar fecha de evaluación y disponibilidad de predictores. El
   diccionario v2 marca individualmente fuentes pendientes; no rellena
   columnas completamente nulas. La información SBS debe ser la última
   efectivamente disponible, sin inventar un calendario para el día 30.
3. Precisar la unidad, periodo, permanencia y transformaciones de los
   aproximadamente 2.000 registros reales declarados. La afirmación anterior
   de que toda la fuente era ficticia queda sustituida por esta procedencia
   declarada pendiente de trazabilidad. No se afirma representatividad ni
   se publican datos base reales.
4. Mantener HU07 abierta, sin inventar evidencia de XGBoost v1. E1/E2,
   comparación de modelos y explicabilidad se mantienen en el alcance
   documentado del Sprint 3; no se confunden con esta corrección de datos.
5. Actualizar y revisar TB3/AP con el resultado efectivamente aceptado. No
   declarar HU04–HU07 aceptadas ni 29/29 puntos por el solo paso de pruebas.

El cierre requiere evidencia de datos además de pruebas del código. Estas
correcciones dejan el impedimento medido y una implementación que no acepta
etiquetas por una interpretación de pagos ya descartada.
