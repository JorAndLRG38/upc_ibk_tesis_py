# Guion para exponer el Sprint 2

Fecha de preparación 01/12/2026. Duración prevista de **4 minutos y 40 segundos**, con **20 segundos de margen**. Incluye 45 segundos para ejecutar el ejemplo y abrir el reporte. Ese tiempo es una reserva para la presentación y debe comprobarse en el ensayo.

## Preparación antes de clase

- Ejecuta completo en SSMS el archivo [CASOS_PRUEBA_REPORTE_SPRINT2.sql](../database/sql/CASOS_PRUEBA_REPORTE_SPRINT2.sql). Confirma que aparecen los ocho clientes de prueba. La carga se hace antes de iniciar los cinco minutos.
- Deja abierta la carpeta del proyecto en VS Code y PowerShell situado en esa carpeta. El entorno `.venv` y la conexión `.env` deben estar configurados.
- Deja abiertas las pestañas de [README.md](../README.md), el SQL, [report_credit_demo.py](../scripts/report_credit_demo.py) y [la evidencia de pruebas](../reports/demo_rest/pruebas_completas.xml).
- Ensaya una vez el comando del ejemplo. Verifica que el HTML se abra en el navegador.
- Ten abierto como respaldo el [reporte ya generado](../reports/demo_rest/verificacion_sql/99000001/reporte.html). Si lo usas, di que corresponde a una ejecución previa.

## Recorrido durante la exposición

### 0:00–0:30 · Objetivo del proyecto

**Mostrar** el inicio del README en VS Code.

**Decir**

> Nuestro proyecto busca apoyar la evaluación de créditos para microempresas. El objetivo final es consultar por DNI o RUC y obtener un reporte que ayude a entender si el cliente califica. Hoy mostraré el avance con datos académicos y un reporte básico por cliente.

### 0:30–1:00 · Avance del Sprint 2

**Mostrar** la tabla de estado del README y señalar HU04, HU05 y HU06. Evita desplazarte por todo el documento.

**Decir**

> En el Sprint 2 implementamos la selección de variables con Boruta y RFECV, y el balanceo de los datos de entrenamiento con SMOTE-ENN. También revisamos la calidad de la información. La definición del objetivo es alcanzar al menos 30 días de atraso dentro de los primeros 12 meses del crédito.

### 1:00–1:30 · Datos del ejemplo

**Mostrar** el encabezado y los registros de clientes del SQL. El archivo ya debe estar cargado en la BD.

**Decir**

> Para esta presentación preparamos ocho clientes ficticios. Hay casos con diferentes calificaciones y otros con información pendiente. Podemos buscar por DNI o RUC. Las calificaciones de esta demostración son simuladas y permiten revisar el formato y los textos del reporte. El modelo entrenado y la conexión REST siguen pendientes.

### 1:30–2:15 · Ejecutar la consulta y abrir el reporte

**Mostrar** PowerShell en la raíz del proyecto. Pega este bloque y ejecútalo una sola vez.

```powershell
$reporteClase = & .\.venv\Scripts\python.exe -m scripts.report_credit_demo --tipo DNI --documento 99000001
if ($LASTEXITCODE -eq 0) {
    $reporteClase
    Invoke-Item -LiteralPath ($reporteClase.Trim())
}
```

**Decir mientras se ejecuta**

> Estoy consultando el DNI de prueba 99000001. El programa busca al cliente, recupera su solicitud y utiliza la información financiera disponible en la fecha de evaluación. Después guarda el reporte en HTML y JSON. El HTML es el documento que veremos en pantalla.

**Tiempo incluido** hasta 45 segundos para pegar el comando, esperar y abrir el navegador. Si a los 2:15 el proceso continúa o aparece un error, muestra el respaldo y di «Este reporte corresponde a una ejecución previa del mismo caso». Conserva el mensaje de error para revisarlo después de la exposición.

### 2:15–3:35 · Explicar el reporte

**Mostrar** el HTML en el navegador. Primero señala cliente y solicitud, después los importes y finalmente resultado y plan de mejora. Desplázate solo lo necesario.

**Decir**

> Aquí tenemos al cliente, la solicitud y el mes financiero utilizado. Sus ingresos son 6.000 soles y los gastos del negocio son 2.500. De 24 cuotas del crédito vigente, pagó 6 y le quedan 18; el pago mensual de obligaciones es de 500 soles. El saldo disponible es de 3.000 soles. Si descontamos la nueva cuota de 760, quedarían 2.240 soles.
>
> El reporte resume la información en estos importes. Así el usuario puede entender su situación sin revisar un listado extenso de pagos y préstamos.
>
> Para este ejemplo fijamos una calificación simulada de 92 por ciento y el resultado es «Califica simulado». El plan de mejora usa un texto fijo según el rango de calificación. En este caso recomienda conservar los pagos puntuales y revisar el saldo antes de asumir otra cuota.

### 3:35–4:10 · Pruebas realizadas

**Mostrar** `reports/demo_rest/pruebas_completas.xml` en VS Code. Usa la búsqueda de `tests="113"` para ubicar el resumen. También puedes señalar `failures="0"` y `errors="0"`.

**Decir**

> La suite aprobó 113 pruebas. En SQL Server comprobamos la búsqueda por ambos documentos, la repetición de la carga y los casos con información pendiente. También verificamos que las cuotas se descuenten una sola vez y que se descarte información disponible después de la evaluación. Las pruebas de integración se ejecutaron dentro de una transacción que se revirtió al terminar.

### 4:10–4:40 · Próxima etapa

**Mostrar** nuevamente el reporte HTML, dejando visibles el resultado y el plan de mejora.

**Decir**

> Con este avance ya podemos presentar el recorrido desde un documento de prueba hasta un reporte individual. La siguiente etapa es integrar el modelo entrenado para obtener el porcentaje de riesgo, validar el umbral de aprobación y exponer la consulta como servicio REST. Este formato básico nos permite revisar con el docente si la información del reporte es suficiente.

**4:40–5:00** queda disponible para una pausa, un cambio de pantalla o cerrar la exposición.

## Referencia rápida para el expositor

| Pantalla | Archivo o ubicación |
|---|---|
| Objetivo y estado | `README.md` |
| Casos sintéticos | `database/sql/CASOS_PRUEBA_REPORTE_SPRINT2.sql` |
| Programa que genera el reporte, si preguntan | `scripts/report_credit_demo.py` |
| Ejecución en vivo | PowerShell en la raíz del proyecto |
| Resultado en vivo | Ruta que imprime el comando, dentro de `reports/demo_rest/` |
| Resultado de respaldo | `reports/demo_rest/verificacion_sql/99000001/reporte.html` |
| Evidencia de pruebas | `reports/demo_rest/pruebas_completas.xml` |

Los reportes y la evidencia XML son archivos locales excluidos de Git. Conserva estos archivos en el equipo de presentación junto con el código.
