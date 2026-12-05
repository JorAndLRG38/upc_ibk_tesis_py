# Decisiones metodológicas y cuestiones abiertas

> **Actualización 04/12/2026:** el alcance queda fijado en una simulación académica con la fuente conservada; no se buscará un dataset real. El [contrato metodológico v2.2](../training/config/contrato_metodologico_v2.yaml) cierra las reglas. La [capa derivada](SIMULACION_FUENTE_FIJA.md) prepara 52 958 etiquetas simuladas con seis factores, sin SBS; HU04–HU06 y la aceptación formal siguen pendientes. Los registros fechados anteriores se conservan como historia de decisiones.

## Fuente y criterio de estado

La referencia es la tesis **Modelo predictivo basado en XGBoost para la identificación temprana del riesgo de incumplimiento en créditos otorgados a microempresas unipersonales**, proporcionada el 14/11/2026. Esta página distingue lo **documentado en la tesis**, lo **implementado en el repositorio** y lo **pendiente de validación**. El contrato académico de reglas está cerrado para la fuente fija; la aptitud de sus datos sigue siendo una cuestión distinta.

## Definiciones documentadas en la tesis

| Tema | Definición documentada | Estado técnico actual |
|---|---|---|
| Población y momento de decisión | Solicitudes de microempresas unipersonales (RUC 10) en originación; *application scoring*. | [Contrato](../training/config/data_contract.yaml) y [README](../README.md) alineados en su descripción; datos actuales sintéticos. |
| Variable objetivo | `default_12m`: al menos 30 días de atraso durante los 12 meses posteriores al desembolso, según el glosario de la tesis. | El usuario confirmó conservarla. La fuente sintética usa ≥1 día / 90 días desde snapshot: es otro objetivo. La [adaptación de Fase 2](./FASE2_DATOS_OBJETIVO.md) requiere reconstruir y validar la etiqueta de 12 meses. |
| Selección de variables | Boruta seguido de RFECV. | [Sprint 2](../training/sprint2.py) implementa ambos en la base experimental numérica. |
| Balanceo | SMOTE-ENN solo en entrenamiento. | Implementado en [Sprint 2](../training/sprint2.py), sin remuestrear validación o test. |
| Modelo principal | XGBoost. | No existe entrenamiento XGBoost en el checkout revisado. |
| Modelos de referencia | Regresión logística, Random Forest, LightGBM y CatBoost. | Comparación pendiente. |
| Explicabilidad | SHAP global y LIME local. | Pendiente. |
| Evaluación | AUC-ROC, Recall, F1-score, KS y Brier Score en validación cruzada; metas preliminares AUC-ROC ≥ 0,80, Recall ≥ 85 % y KS ≥ 0,30. | Pendiente; primero se requieren probabilidades de un clasificador. Las metas deben sustentarse y aprobarse antes de la prueba final, no ajustarse según sus resultados. |

## Distinciones necesarias

- La curva de RFECV usa `average_precision` para elegir subconjuntos dentro de los folds internos. No es AUC-ROC ni una evaluación independiente del modelo final.
- El experimento de Sprint 2 utiliza `StratifiedGroupKFold` para separar clientes. La tesis habla de validación cruzada estratificada; agrupar por cliente añade una salvaguarda, pero no demuestra por sí solo validación temporal. La estrategia exacta de evaluación se definirá antes de entrenar el modelo final.
- El objetivo `default_12m` debe observarse después del desembolso, mientras las variables predictoras deben estar disponibles en originación. La fecha efectiva, el tratamiento de solicitudes no desembolsadas y la madurez de la ventana requieren evidencia del dataset definitivo.
- `max_dias_atraso_12m` necesita una definición temporal inequívoca. Si resume atrasos **posteriores** a la solicitud, sería fuga de información; si resume historial **anterior**, debe documentarse y comprobarse.
- El documento de tesis narra avances iniciales de XGBoost, pero este checkout no contiene un ejecutable que los reproduzca. Se conserva esta diferencia como brecha de trazabilidad, sin presentar la narración como resultado verificado del repositorio.

## Aclaración confirmada

El 14/11/2026 el usuario confirmó que “K2” fue un error al escribir y que la métrica prevista es **KS** (Kolmogorov-Smirnov), tal como figura en la tesis. No se incorporará un método K2 a la selección de variables. Se conserva el identificador D-03 como decisión resuelta para trazabilidad.

## Cuestiones abiertas, no decisiones adoptadas

| ID | Pregunta | Responsable o momento de resolución |
|---|---|---|
| D-01 | ¿La fuente fija permite asignar `default_12m` bajo la regla cerrada? **No con la evidencia actual:** 0 etiquetas asignables; faltan cobros y cobertura. | Regla resuelta; disponibilidad de datos pendiente, sin buscar otra fuente. |
| D-02 | ¿Qué variables financieras, tributarias y crediticias estaban disponibles en la fecha de originación? ¿Cuál es la ventana de `max_dias_atraso_12m`? | Regla cerrada: usar solo valores disponibles al evaluar e historial previo; mapeo físico y datos faltantes aún pendientes. |
| D-04 | ¿Existen código o registros de XGBoost v1 fuera de este checkout que sustenten el cap. 4, §4.2 de la tesis? | Revisar después de validar `default_12m`, en la Fase 2, antes de afirmar HU07 implementada. |
| D-05 | ¿Cómo combinar agrupación por cliente y control temporal con la validación cruzada estratificada descrita en la tesis? | Protocolo experimental de Fases 4 y 6. |

La métrica **KS forma parte de la evaluación prevista**. Ningún resultado sintético demuestra cumplimiento de las metas de desempeño de la tesis.

**D-09, resuelta el 04/12/2026:** usar únicamente la fuente fija del caso para
simulación académica. No obtener ni integrar datos reales de clientes. Se
aplica la regla de 30 días en 12 meses; su ejecución más reciente sobre el ZIP
conservado dejó 100 000 etiquetas nulas. El contrato v2.1 establece exclusión
ante falta de fecha de evaluación, cobro, cobertura o disponibilidad de un
predictor, sin alterar el contrato v1 ni el funcionamiento actual de la demo.
Las tareas de reejecución HU04–HU06 y aceptación formal siguen pendientes.

**D-10, implementación del 04/12/2026:** se preserva el ZIP fijo (SHA-256
registrado en el contrato) y se construye una capa de eventos de cargo
simulados desde estados de cuota y `dias_mora`. Una fecha de evaluación
simulada y seis factores disponibles en el escenario producen un dataset
separado de 52 958 créditos, con 13 086 etiquetas positivas. La
[documentación del escenario](SIMULACION_FUENTE_FIJA.md) detalla los supuestos,
17 802 exclusiones por cuotas incompatibles y el tratamiento de los 29 160
horizontes incompletos. La reconstrucción estricta sigue en 0 etiquetas
acreditables; `uso_entrenamiento_habilitado` permanece en `false`.

**D-11, alcance del escenario confirmado por el usuario:** se acepta la regla
de cobros simulados y la exclusión de cuotas incompatibles. Los seis factores
preparados bastan para el proyecto; SBS queda fuera del alcance. Las 142 264
fechas discrepantes quedan pendientes de revisión, con normalización
provisional solo en la capa derivada. Los 29 160 créditos sin doce meses
completos conservan etiqueta nula al corte fijo; incluirlos requeriría
simular hechos posteriores al corte en otra versión del escenario. HU04–HU06
y la aceptación formal siguen pendientes.

## Evidencia de Fase 2 (27/11/2026)

La fuente definitiva indicada por el usuario está en SQL Server y se consultó
con la configuración existente. El [informe de auditoría](./FASE2_DATOS_OBJETIVO.md)
registra snapshots posteriores al desembolso, seguimiento incompleto y RUC nulos.
El usuario aclaró que la fuente es sintética y su etiqueta corresponde a
≥1 día de atraso en los 90 días posteriores al snapshot. Las 341 diferencias
al compararla con el objetivo de 12 meses no son prueba de error de origen.
En la ventana de 90 días hay 3.388 etiquetas 0 con eventos ≥1 observados en
el historial; falta conciliar su construcción con el generador.
D-01 y D-02 siguen abiertas: no se renombra `target_incumplimiento`, no se
adopta el snapshot como originación ni se cambia la población de la tesis.
El contrato definitivo requiere resolver esas brechas. D-04 también continúa
abierta: el registro de modelos de BD está vacío y falta localizar evidencia
externa de XGBoost v1.

**D-06, resuelta el 27/11/2026:** el usuario confirmó conservar el objetivo
de la tesis (≥30 días / 12 meses desde desembolso, en originación) y adaptar
los datos académicos. No se cambia el estudio a seguimiento de 90 días. La
adaptación requiere cobertura de resultados; entre los 70.840 créditos maduros
por calendario, 456 tienen eventos ≥30 observados y 70.384 no pueden tratarse
como negativos solo por ausencia de evidencia.

**D-07, trazabilidad de fuentes, revisión parcial el 27/11/2026:** el CSV
recibido en Descargas se preservó íntegro y se [revisó](./REVISION_PARAMETROS_FUENTES.md).
Contiene 6 referencias declaradas oficiales, 3 reglas y 3 supuestos; se
confirmaron dos anclas INEI, con límites de población. Las referencias SBS
quedan pendientes de completar; las tasas de septiembre 2026 son posteriores
al corte y requieren justificación. Las curvas 2020–2025 siguen siendo
supuestos, no tasas históricas oficiales de Interbank. Los ZIP inspeccionados
no contienen generador ejecutable; semilla 42 declarada, reproducibilidad no
verificada. El prompt describe obligaciones del cliente y el contraste actual
es por crédito; falta precisar el alcance de la etiqueta de origen.

**D-08, reconstrucción candidata el 27/11/2026:** el usuario confirmó que no
conserva el generador original. Se implementó un procedimiento independiente
desde los cronogramas completos y los campos de pago, con [supuestos
explícitos](./RECONSTRUCCION_DEFAULT12M.md). Genera 30.100 positivos y 40.740
negativos candidatos; 29.160 créditos de horizonte incompleto quedan sin
etiqueta. Los 456 positivos maduros del historial coinciden. La semántica de
pagos aún requiere acreditación: `objetivo_default_12m_validado` y
`uso_entrenamiento_habilitado` permanecen en `false`.
