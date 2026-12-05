/* Ejecutar TODO el archivo en SSMS. SQL Server 2017+.
   Destino: upc_risk_model_db, esquema demo_rest_s2. Datos 100% ficticios.
   Carga independiente y repetible para la presentación del reporte.
   Los porcentajes son fixtures simulados, sin modelo entrenado.
   Al finalizar se muestran los documentos de prueba.
   Ejemplo posterior en SSMS:
   EXEC demo_rest_s2.consultar 'DNI', '99000001', NULL;
   EXEC demo_rest_s2.consultar 'RUC', '10990000010', NULL;
   Cliente con dos solicitudes:
   EXEC demo_rest_s2.consultar 'DNI', '99000007', 107;
*/
USE [upc_risk_model_db];
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRY
 BEGIN TRANSACTION;
 DECLARE @lock int;
 EXEC @lock=sys.sp_getapplock @Resource=N'UPC_demo_rest_s2_v1',
      @LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000;
 IF @lock<0 THROW 52000,'Otra carga de casos de prueba está activa.',1;
 IF SCHEMA_ID('demo_rest_s2') IS NULL EXEC('CREATE SCHEMA demo_rest_s2');
 IF OBJECT_ID('demo_rest_s2.cliente','U') IS NULL
 CREATE TABLE demo_rest_s2.cliente(
  id_cliente int NOT NULL PRIMARY KEY,
  dni varchar(8) NOT NULL UNIQUE CHECK(LEN(dni)=8 AND dni NOT LIKE '%[^0-9]%'),
  ruc varchar(11) NOT NULL UNIQUE CHECK(LEN(ruc)=11 AND ruc LIKE '10%' AND ruc NOT LIKE '%[^0-9]%'),
  nombre nvarchar(100) NOT NULL
 );
 IF OBJECT_ID('demo_rest_s2.solicitud','U') IS NULL
 CREATE TABLE demo_rest_s2.solicitud(
  id_solicitud int NOT NULL PRIMARY KEY,
  id_cliente int NOT NULL REFERENCES demo_rest_s2.cliente(id_cliente),
  fecha_evaluacion date NOT NULL,
  monto decimal(18,2) NOT NULL CHECK(monto>0),
  plazo_meses int NOT NULL CHECK(plazo_meses>0),
  cuota_propuesta decimal(18,2) NOT NULL CHECK(cuota_propuesta>0),
  estado varchar(10) NOT NULL CHECK(estado='PENDIENTE')
 );
 IF OBJECT_ID('demo_rest_s2.finanzas','U') IS NULL
 CREATE TABLE demo_rest_s2.finanzas(
  id_cliente int NOT NULL REFERENCES demo_rest_s2.cliente(id_cliente),
  mes_referencia date NOT NULL,
  fecha_disponibilidad date NOT NULL,
  ingresos decimal(18,2) NOT NULL CHECK(ingresos>=0),
  gastos decimal(18,2) NOT NULL CHECK(gastos>=0),
  -- Nombre heredado: importe mensual de obligaciones, no cantidad de cuotas.
  cuotas_vigentes decimal(18,2) NOT NULL CHECK(cuotas_vigentes>=0),
  PRIMARY KEY(id_cliente,mes_referencia),
  CHECK(fecha_disponibilidad>=mes_referencia)
 );
 IF OBJECT_ID('demo_rest_s2.plan_cuotas','U') IS NULL
 CREATE TABLE demo_rest_s2.plan_cuotas(
  id_cliente int NOT NULL,
  mes_referencia date NOT NULL,
  cuotas_totales int NOT NULL CHECK(cuotas_totales>0),
  cuotas_pagadas int NOT NULL CHECK(cuotas_pagadas>=0),
  PRIMARY KEY(id_cliente,mes_referencia),
  FOREIGN KEY(id_cliente,mes_referencia)
    REFERENCES demo_rest_s2.finanzas(id_cliente,mes_referencia),
  CHECK(cuotas_pagadas<=cuotas_totales)
 );
 IF OBJECT_ID('demo_rest_s2.resultado_simulado','U') IS NULL
 CREATE TABLE demo_rest_s2.resultado_simulado(
  id_solicitud int NOT NULL PRIMARY KEY REFERENCES demo_rest_s2.solicitud(id_solicitud),
  porcentaje decimal(5,2) NOT NULL CHECK(porcentaje BETWEEN 0 AND 100)
 );
 -- Los números son identificadores de prueba, sin contrastar con registros oficiales.
 INSERT demo_rest_s2.cliente(id_cliente,dni,ruc,nombre)
 SELECT v.* FROM (VALUES
 (1,'99000001','10990000010',N'Cliente Sintético Uno'),
 (2,'99000002','10990000020',N'Cliente Sintético Dos'),
 (3,'99000003','10990000030',N'Cliente Sintético Tres'),
 (4,'99000004','10990000040',N'Cliente Sintético Cuatro'),
 (5,'99000005','10990000050',N'Cliente Sintético Cinco'),
 (6,'99000006','10990000060',N'Cliente Sintético Sin Finanzas'),
 (7,'99000007','10990000070',N'Cliente Sintético Dos Solicitudes'),
 (8,'99000008','10990000080',N'Cliente Sintético Sin Solicitud')
 )v(id_cliente,dni,ruc,nombre)
 WHERE NOT EXISTS(SELECT 1 FROM demo_rest_s2.cliente c WHERE c.id_cliente=v.id_cliente);
 INSERT demo_rest_s2.solicitud(id_solicitud,id_cliente,fecha_evaluacion,monto,plazo_meses,cuota_propuesta,estado)
 SELECT v.id,v.cliente,CONVERT(date,'20260831'),v.monto,12,v.cuota,'PENDIENTE'
 FROM (VALUES (101,1,8000,760),(102,2,7000,670),(103,3,6000,580),
 (104,4,5000,480),(105,5,4000,390),(106,6,3000,290),
 (107,7,8000,760),(108,7,4000,390))v(id,cliente,monto,cuota)
 WHERE NOT EXISTS(SELECT 1 FROM demo_rest_s2.solicitud s WHERE s.id_solicitud=v.id);
 -- Gastos del negocio EXCLUYEN pagos de obligaciones. El importe mensual heredado
 -- incluye obligaciones internas y externas una sola vez. La propuesta va aparte.
 INSERT demo_rest_s2.finanzas(id_cliente,mes_referencia,fecha_disponibilidad,ingresos,gastos,cuotas_vigentes)
 SELECT v.cliente,CONVERT(date,'20260731'),CONVERT(date,'20260830'),v.ingresos,v.gastos,v.cuotas
 FROM (VALUES (1,6000,2500,500),(2,5000,2800,700),(3,4200,2600,900),
 (4,3500,2500,800),(5,2500,2000,800),(7,6000,3000,1000),(8,4500,2400,500))v(cliente,ingresos,gastos,cuotas)
 WHERE NOT EXISTS(SELECT 1 FROM demo_rest_s2.finanzas f WHERE f.id_cliente=v.cliente AND f.mes_referencia='20260731');
 -- Referencia futura: la consulta debe descartarla al evaluar el 31/08.
 IF NOT EXISTS(SELECT 1 FROM demo_rest_s2.finanzas WHERE id_cliente=1 AND mes_referencia='20260831')
 INSERT demo_rest_s2.finanzas VALUES(1,'20260831','20260930',99999,100,10);
 -- Cantidades ficticias del plan vigente. No se derivan del plazo de la nueva solicitud.
 INSERT demo_rest_s2.plan_cuotas(id_cliente,mes_referencia,cuotas_totales,cuotas_pagadas)
 SELECT v.cliente,CONVERT(date,v.mes,112),v.total,v.pagadas
 FROM (VALUES (1,'20260731',24,6),(2,'20260731',18,6),
 (3,'20260731',24,18),(4,'20260731',12,4),(5,'20260731',24,20),
 (7,'20260731',24,12),(8,'20260731',12,6),(1,'20260831',24,7))
 v(cliente,mes,total,pagadas)
 WHERE NOT EXISTS(SELECT 1 FROM demo_rest_s2.plan_cuotas p
                  WHERE p.id_cliente=v.cliente AND p.mes_referencia=CONVERT(date,v.mes,112));
 INSERT demo_rest_s2.resultado_simulado(id_solicitud,porcentaje)
 SELECT v.* FROM (VALUES(101,92),(102,84),(103,72),(104,55),(105,30),(107,85),(108,91))v(id,p)
 WHERE NOT EXISTS(SELECT 1 FROM demo_rest_s2.resultado_simulado r WHERE r.id_solicitud=v.id);
 EXEC(N'CREATE OR ALTER PROCEDURE demo_rest_s2.consultar
  @tipo varchar(3), @documento varchar(20), @solicitud int=NULL
 AS
 BEGIN
  SET NOCOUNT ON;
  SET XACT_ABORT OFF;
  IF @tipo NOT IN (''DNI'',''RUC'') OR @tipo IS NULL OR @documento IS NULL
     OR @documento LIKE ''%[^0-9]%''
     OR LEN(@documento)<>CASE WHEN @tipo=''DNI'' THEN 8 ELSE 11 END
    THROW 52001,''Documento de prueba inválido.'',1;
  IF NOT EXISTS(SELECT 1 FROM demo_rest_s2.cliente WHERE
      (@tipo=''DNI'' AND dni=@documento) OR (@tipo=''RUC'' AND ruc=@documento))
    THROW 52002,''Cliente de prueba no encontrado.'',1;
  IF @solicitud IS NOT NULL AND NOT EXISTS(
    SELECT 1 FROM demo_rest_s2.solicitud s JOIN demo_rest_s2.cliente c ON c.id_cliente=s.id_cliente
    WHERE s.id_solicitud=@solicitud AND ((@tipo=''DNI'' AND c.dni=@documento) OR (@tipo=''RUC'' AND c.ruc=@documento)))
    THROW 52003,''La solicitud no pertenece al cliente.'',1;
  SELECT c.nombre cliente,c.dni,c.ruc,s.id_solicitud,n.total solicitudes_pendientes,
   CONVERT(varchar(10),s.fecha_evaluacion,23) fecha_evaluacion,
   CONVERT(varchar(10),f.mes_referencia,23) mes_financiero,
   s.monto monto_solicitado,s.plazo_meses,s.cuota_propuesta,
   f.ingresos,f.gastos,p.cuotas_totales,p.cuotas_pagadas,
   p.cuotas_totales-p.cuotas_pagadas cuotas_vigentes,
   f.cuotas_vigentes pago_mensual_obligaciones,
   f.ingresos-f.gastos-f.cuotas_vigentes saldo_disponible,
   f.ingresos-f.gastos-f.cuotas_vigentes-s.cuota_propuesta saldo_despues_cuota,
   CASE WHEN f.id_cliente IS NOT NULL AND p.id_cliente IS NOT NULL THEN r.porcentaje END calificacion_simulada,
   CASE WHEN n.total=0 THEN ''SIN_SOLICITUD''
        WHEN n.total>1 AND @solicitud IS NULL THEN ''SELECCIONAR_SOLICITUD''
        WHEN f.id_cliente IS NULL OR p.id_cliente IS NULL THEN ''PENDIENTE_INFORMACION''
        WHEN r.porcentaje IS NULL THEN ''PENDIENTE_MODELO''
        WHEN r.porcentaje>=80 THEN ''CALIFICA_SIMULADO'' ELSE ''NO_CALIFICA_SIMULADO'' END resultado,
   CASE WHEN n.total=0 THEN N''Registra una solicitud para iniciar la evaluación.''
        WHEN n.total>1 AND @solicitud IS NULL THEN N''Selecciona el identificador de la solicitud que deseas evaluar.''
        WHEN f.id_cliente IS NULL OR p.id_cliente IS NULL THEN N''Completa ingresos, gastos, pagos mensuales y el plan de cuotas vigente.''
        WHEN r.porcentaje IS NULL THEN N''La calificación está pendiente de la ejecución del modelo.''
        WHEN r.porcentaje>=90 THEN N''Conserva tu historial de pago puntual. Verifica tu saldo mensual antes de asumir una nueva cuota.''
        WHEN r.porcentaje>=80 THEN N''Mantén tus pagos al día y reserva el importe de la próxima cuota antes de su vencimiento.''
        WHEN r.porcentaje>=65 THEN N''Revisa tu presupuesto mensual. Considera solicitar un monto menor y una nueva evaluación.''
        WHEN r.porcentaje>=40 THEN N''Ordena tus obligaciones por vencimiento. Si tienes atrasos, prioriza regularizarlos.''
        ELSE N''Prepara un presupuesto de ingresos, gastos y cuotas. Consulta las opciones disponibles para regularizar tus obligaciones.'' END plan_mejora,
   ''DATOS_Y_CALIFICACION_SIMULADOS'' origen
  FROM demo_rest_s2.cliente c
  CROSS APPLY(SELECT COUNT(*) total FROM demo_rest_s2.solicitud x WHERE x.id_cliente=c.id_cliente) n
  LEFT JOIN demo_rest_s2.solicitud s ON s.id_cliente=c.id_cliente
     AND ((@solicitud IS NOT NULL AND s.id_solicitud=@solicitud) OR (@solicitud IS NULL AND n.total=1))
  OUTER APPLY(SELECT TOP(1) * FROM demo_rest_s2.finanzas x
    WHERE x.id_cliente=c.id_cliente AND x.fecha_disponibilidad<=s.fecha_evaluacion
    ORDER BY x.mes_referencia DESC) f
  LEFT JOIN demo_rest_s2.plan_cuotas p ON p.id_cliente=f.id_cliente
    AND p.mes_referencia=f.mes_referencia
  LEFT JOIN demo_rest_s2.resultado_simulado r ON r.id_solicitud=s.id_solicitud
  WHERE (@tipo=''DNI'' AND c.dni=@documento) OR (@tipo=''RUC'' AND c.ruc=@documento);
 END');
 COMMIT TRANSACTION;
 SELECT c.dni,c.ruc,c.nombre,s.id_solicitud,r.porcentaje calificacion_simulada
 FROM demo_rest_s2.cliente c LEFT JOIN demo_rest_s2.solicitud s ON s.id_cliente=c.id_cliente
 LEFT JOIN demo_rest_s2.resultado_simulado r ON r.id_solicitud=s.id_solicitud
 ORDER BY c.id_cliente,s.id_solicitud;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 THROW;
END CATCH;
