/*
UPC - Cinco tablas complementarias del proyecto. Ejecucion MANUAL en SQL Server.

USO EN SSMS (ejecutar TODO el archivo, sin seleccionar solo un fragmento):
  1. @Modo = 'CREAR': crea las cinco tablas faltantes. No inventa filas.
  2. Extraer el ZIP upc_sintetico_100000_semilla42_datos.zip ya entregado.
     Copiar data/csv al directorio del SERVIDOR indicado en @DirectorioCSV.
  3. Solo si cliente/credito/cuota contienen la cohorte sintetica v1 completa,
     cambiar @Modo a 'CARGAR_SINTETICO_V1' y ejecutar de nuevo.
     Se validan hashes y las filas padre, no solo IDs. Si no coinciden, se aborta.

Este script NO reemplaza clientes, creditos, cuotas, fact ni historial existentes.
NO reconstruye cobros de la BD anterior ni utiliza su informacion para simular.
En particular: cuota.fecha_pago = VENCIMIENTO PROGRAMADO;
              pago_cuota.fecha_pago = EJECUCION EFECTIVA del cobro completo.
No usar cuota.fecha_pago como evidencia de cobro ni fabricar pagos al vencimiento.
El objetivo sigue siendo >=30 dias de atraso en 12 meses calendario, inclusive
aniversario. Aqui no se recalculan etiquetas ni se cambia la fact.

DATOS QUE DEBEN EXISTIR EN EL EXPERIMENTO (carga inicial de CSV sinteticos):
  pago_cuota: 1.943.463 cobros exitosos completos, FK a cuota.
  cliente_informacion_financiera: 1.163.804 referencias historicas, FK a cliente.
  lote_ingesta: se crea una fila SOLO al ejecutar y completar esta carga.

DATOS QUE DEBE PRODUCIR EL SERVICIO, SIN INSERTAR FILAS DE RELLENO:
  modelo_entrenado: al terminar un entrenamiento real del experimento, con
      version, artefacto, hash calculado y metricas efectivamente medidas.
  evaluacion_riesgo: al ejecutar una prediccion real, vinculando cliente,
      credito, modelo, probabilidad y explicacion calculadas.
  Nuevos pagos: el modulo de cobros registra un pago solo despues del exito.
  Nuevas finanzas: la ingesta registra fuente, referencia y disponibilidad.

La carga inicial conserva IDs de los CSV para compatibilidad con el experimento.
Rechaza destinos con pagos/finanzas previos, duplicados o cohortes distintas.
El archivo crea solo las cinco tablas solicitadas. No sustituye la migracion
completa de intentos fallidos, cobertura y objetivo versionado del laboratorio.
SQL Server 2017+ para FORMAT='CSV'. Ninguna conexion/carga fue ejecutada al
preparar este archivo; validar la integracion SQL Server en el entorno elegido.
*/
USE [upc_risk_model_db];
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @Modo varchar(30)='CREAR'; -- CREAR | CARGAR_SINTETICO_V1
DECLARE @DirectorioCSV nvarchar(4000)=N'C:\SQLData\upc_synthetic_v1\csv';

IF DB_NAME()<>N'upc_risk_model_db' THROW 52000,'Base de datos incorrecta.',1;
IF @Modo NOT IN ('CREAR','CARGAR_SINTETICO_V1') THROW 52001,'Modo no reconocido.',1;
IF OBJECT_ID(N'dbo.cliente',N'U') IS NULL OR OBJECT_ID(N'dbo.credito',N'U') IS NULL OR OBJECT_ID(N'dbo.cuota',N'U') IS NULL
    THROW 52002,'Primero deben existir cliente, credito y cuota del DDL del proyecto.',1;
-- El DDL original ya incluye esta clave candidata para la FK credito-cliente.
IF NOT EXISTS (
 SELECT 1 FROM sys.indexes i
 JOIN sys.index_columns a ON a.object_id=i.object_id AND a.index_id=i.index_id AND a.key_ordinal=1
 JOIN sys.columns ac ON ac.object_id=a.object_id AND ac.column_id=a.column_id
 JOIN sys.index_columns b ON b.object_id=i.object_id AND b.index_id=i.index_id AND b.key_ordinal=2
 JOIN sys.columns bc ON bc.object_id=b.object_id AND bc.column_id=b.column_id
 WHERE i.object_id=OBJECT_ID(N'dbo.credito') AND i.is_unique=1 AND i.is_disabled=0 AND i.has_filter=0
 AND ac.name=N'id_credito' AND bc.name=N'id_cliente'
 AND NOT EXISTS(SELECT 1 FROM sys.index_columns x WHERE x.object_id=i.object_id AND x.index_id=i.index_id AND x.key_ordinal>2)
)
 THROW 52003,'Falta UNIQUE(id_credito,id_cliente) del DDL original en credito. Revisar esquema antes de continuar.',1;

DECLARE @lock int;
BEGIN TRY
 BEGIN TRANSACTION;
 EXEC @lock=sys.sp_getapplock @Resource=N'UPC_CincoTablasComplementarias',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=0;
 IF @lock<0 THROW 52004,'Otra ejecucion del script esta activa.',1;

 IF OBJECT_ID(N'dbo.cliente_informacion_financiera',N'U') IS NULL
 BEGIN
  EXEC(N'CREATE TABLE dbo.cliente_informacion_financiera (
id_informacion_financiera BIGINT IDENTITY(1,1) NOT NULL,
        id_cliente               BIGINT NOT NULL,
        fecha_corte              DATE NOT NULL,
        ingresos_mensuales       DECIMAL(18,2) NULL,
        deuda_mensual            DECIMAL(18,2) NULL,
        gastos_mensuales         DECIMAL(18,2) NULL,
        fuente_informacion       VARCHAR(100) NULL,
        fecha_registro           DATETIME2(0) NOT NULL
            CONSTRAINT DF_cliente_finanzas_fecha DEFAULT SYSUTCDATETIME(),
        fecha_disponibilidad DATE NOT NULL,
        ventas_mensuales DECIMAL(18,2) NOT NULL,
        CONSTRAINT CK_finanzas_disponibilidad CHECK(fecha_corte<=fecha_disponibilidad),
        CONSTRAINT CK_finanzas_ventas CHECK(ventas_mensuales>=0 AND (ingresos_mensuales IS NULL OR ingresos_mensuales<=ventas_mensuales)),
        CONSTRAINT PK_cliente_finanzas PRIMARY KEY (id_informacion_financiera),
        CONSTRAINT UQ_cliente_finanzas_fecha UNIQUE (id_cliente, fecha_corte),
        CONSTRAINT FK_cliente_finanzas_cliente FOREIGN KEY (id_cliente)
            REFERENCES dbo.cliente (id_cliente),
        CONSTRAINT CK_cliente_finanzas_montos CHECK (
            (ingresos_mensuales IS NULL OR ingresos_mensuales >= 0) AND
            (deuda_mensual IS NULL OR deuda_mensual >= 0) AND
            (gastos_mensuales IS NULL OR gastos_mensuales >= 0)
        )
);');
  PRINT 'Creada: dbo.cliente_informacion_financiera';
 END
 ELSE PRINT 'Ya existe: dbo.cliente_informacion_financiera; no se borran ni reemplazan sus datos.';

 IF OBJECT_ID(N'dbo.pago_cuota',N'U') IS NULL
 BEGIN
  EXEC(N'CREATE TABLE dbo.pago_cuota (
id_pago        BIGINT IDENTITY(1,1) NOT NULL,
        id_cuota       BIGINT NOT NULL,
        fecha_pago     DATETIME2(0) NOT NULL,
        monto_pagado   DECIMAL(18,2) NOT NULL,
        referencia_pago VARCHAR(100) NULL,
        CONSTRAINT PK_pago_cuota PRIMARY KEY (id_pago),
        CONSTRAINT FK_pago_cuota_cuota FOREIGN KEY (id_cuota)
            REFERENCES dbo.cuota (id_cuota),
        CONSTRAINT CK_pago_cuota_monto CHECK (monto_pagado > 0),
        CONSTRAINT UQ_pago_cuota_unico UNIQUE(id_cuota)
);');
  PRINT 'Creada: dbo.pago_cuota';
 END
 ELSE PRINT 'Ya existe: dbo.pago_cuota; no se borran ni reemplazan sus datos.';

 IF OBJECT_ID(N'dbo.lote_ingesta',N'U') IS NULL
 BEGIN
  EXEC(N'CREATE TABLE dbo.lote_ingesta (
id_lote             BIGINT IDENTITY(1,1) NOT NULL,
        origen              VARCHAR(200) NOT NULL,
        fecha_corte         DATE NULL,
        fecha_inicio        DATETIME2(0) NOT NULL
            CONSTRAINT DF_lote_ingesta_fecha DEFAULT SYSUTCDATETIME(),
        fecha_fin           DATETIME2(0) NULL,
        registros_leidos    INT NULL,
        registros_validos   INT NULL,
        estado              VARCHAR(20) NOT NULL CONSTRAINT DF_lote_ingesta_estado DEFAULT (''INICIADO''),
        observaciones       VARCHAR(1000) NULL,
        CONSTRAINT PK_lote_ingesta PRIMARY KEY (id_lote),
        CONSTRAINT CK_lote_ingesta_estado CHECK (estado IN (''INICIADO'',''COMPLETADO'',''ERROR'')),
        CONSTRAINT CK_lote_ingesta_conteos CHECK (
            (registros_leidos IS NULL OR registros_leidos >= 0) AND
            (registros_validos IS NULL OR registros_validos >= 0)
        )
);');
  PRINT 'Creada: dbo.lote_ingesta';
 END
 ELSE PRINT 'Ya existe: dbo.lote_ingesta; no se borran ni reemplazan sus datos.';

 IF OBJECT_ID(N'dbo.modelo_entrenado',N'U') IS NULL
 BEGIN
  EXEC(N'CREATE TABLE dbo.modelo_entrenado (
id_modelo             BIGINT IDENTITY(1,1) NOT NULL,
        version_modelo        VARCHAR(60) NOT NULL,
        algoritmo             VARCHAR(50) NOT NULL,
        fecha_entrenamiento   DATETIME2(0) NOT NULL
            CONSTRAINT DF_modelo_fecha DEFAULT SYSUTCDATETIME(),
        fecha_corte_datos     DATE NOT NULL,
        ruta_artefacto        VARCHAR(500) NULL,
        hash_artefacto        VARCHAR(64) NULL,
        git_commit            VARCHAR(40) NULL,
        auc_roc               DECIMAL(8,6) NULL,
        recall                DECIMAL(8,6) NULL,
        f1_score              DECIMAL(8,6) NULL,
        ks                    DECIMAL(8,6) NULL,
        brier_score           DECIMAL(8,6) NULL,
        parametros_json       NVARCHAR(MAX) NULL,
        CONSTRAINT PK_modelo_entrenado PRIMARY KEY (id_modelo),
        CONSTRAINT UQ_modelo_version UNIQUE (version_modelo),
        CONSTRAINT CK_modelo_parametros_json CHECK (
            parametros_json IS NULL OR ISJSON(parametros_json) = 1
        )
);');
  PRINT 'Creada: dbo.modelo_entrenado';
 END
 ELSE PRINT 'Ya existe: dbo.modelo_entrenado; no se borran ni reemplazan sus datos.';

 IF OBJECT_ID(N'dbo.evaluacion_riesgo',N'U') IS NULL
 BEGIN
  EXEC(N'CREATE TABLE dbo.evaluacion_riesgo (
id_evaluacion          BIGINT IDENTITY(1,1) NOT NULL,
        id_credito             BIGINT NOT NULL,
        id_cliente             BIGINT NOT NULL,
        id_modelo              BIGINT NOT NULL,
        fecha_snapshot         DATE NOT NULL,
        fecha_evaluacion       DATETIME2(0) NOT NULL
            CONSTRAINT DF_evaluacion_fecha DEFAULT SYSUTCDATETIME(),
        probabilidad_incumplimiento DECIMAL(8,6) NOT NULL,
        nivel_riesgo           VARCHAR(20) NULL,
        explicacion_json       NVARCHAR(MAX) NULL,
        CONSTRAINT PK_evaluacion_riesgo PRIMARY KEY (id_evaluacion),
        CONSTRAINT FK_evaluacion_credito_cliente FOREIGN KEY (id_credito, id_cliente)
            REFERENCES dbo.credito (id_credito, id_cliente),
        CONSTRAINT FK_evaluacion_cliente FOREIGN KEY (id_cliente)
            REFERENCES dbo.cliente (id_cliente),
        CONSTRAINT FK_evaluacion_modelo FOREIGN KEY (id_modelo)
            REFERENCES dbo.modelo_entrenado (id_modelo),
        CONSTRAINT CK_evaluacion_probabilidad CHECK (
            probabilidad_incumplimiento BETWEEN 0 AND 1
        ),
        CONSTRAINT CK_evaluacion_json CHECK (
            explicacion_json IS NULL OR ISJSON(explicacion_json) = 1
        )
);');
  PRINT 'Creada: dbo.evaluacion_riesgo';
 END
 ELSE PRINT 'Ya existe: dbo.evaluacion_riesgo; no se borran ni reemplazan sus datos.';

 -- Las columnas existentes deben conservar los tipos del contrato.
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.cliente_informacion_financiera') AND c.name=N'id_informacion_financiera' AND TYPE_NAME(c.system_type_id)=N'bigint' AND c.is_identity=1) THROW 52005,'Esquema incompatible: cliente_informacion_financiera.id_informacion_financiera. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.cliente_informacion_financiera') AND c.name=N'id_cliente' AND TYPE_NAME(c.system_type_id)=N'bigint') THROW 52005,'Esquema incompatible: cliente_informacion_financiera.id_cliente. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.cliente_informacion_financiera') AND c.name=N'fecha_corte' AND TYPE_NAME(c.system_type_id)=N'date') THROW 52005,'Esquema incompatible: cliente_informacion_financiera.fecha_corte. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.cliente_informacion_financiera') AND c.name=N'ingresos_mensuales' AND TYPE_NAME(c.system_type_id)=N'decimal' AND c.precision=18 AND c.scale=2) THROW 52005,'Esquema incompatible: cliente_informacion_financiera.ingresos_mensuales. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.cliente_informacion_financiera') AND c.name=N'deuda_mensual' AND TYPE_NAME(c.system_type_id)=N'decimal' AND c.precision=18 AND c.scale=2) THROW 52005,'Esquema incompatible: cliente_informacion_financiera.deuda_mensual. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.cliente_informacion_financiera') AND c.name=N'gastos_mensuales' AND TYPE_NAME(c.system_type_id)=N'decimal' AND c.precision=18 AND c.scale=2) THROW 52005,'Esquema incompatible: cliente_informacion_financiera.gastos_mensuales. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.cliente_informacion_financiera') AND c.name=N'fuente_informacion' AND TYPE_NAME(c.system_type_id)=N'varchar' AND c.max_length=100) THROW 52005,'Esquema incompatible: cliente_informacion_financiera.fuente_informacion. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.cliente_informacion_financiera') AND c.name=N'fecha_registro' AND TYPE_NAME(c.system_type_id)=N'datetime2' AND c.scale=0) THROW 52005,'Esquema incompatible: cliente_informacion_financiera.fecha_registro. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.cliente_informacion_financiera') AND c.name=N'fecha_disponibilidad' AND TYPE_NAME(c.system_type_id)=N'date') THROW 52005,'Esquema incompatible: cliente_informacion_financiera.fecha_disponibilidad. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.cliente_informacion_financiera') AND c.name=N'ventas_mensuales' AND TYPE_NAME(c.system_type_id)=N'decimal' AND c.precision=18 AND c.scale=2) THROW 52005,'Esquema incompatible: cliente_informacion_financiera.ventas_mensuales. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.pago_cuota') AND c.name=N'id_pago' AND TYPE_NAME(c.system_type_id)=N'bigint' AND c.is_identity=1) THROW 52005,'Esquema incompatible: pago_cuota.id_pago. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.pago_cuota') AND c.name=N'id_cuota' AND TYPE_NAME(c.system_type_id)=N'bigint') THROW 52005,'Esquema incompatible: pago_cuota.id_cuota. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.pago_cuota') AND c.name=N'fecha_pago' AND TYPE_NAME(c.system_type_id)=N'datetime2' AND c.scale=0) THROW 52005,'Esquema incompatible: pago_cuota.fecha_pago. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.pago_cuota') AND c.name=N'monto_pagado' AND TYPE_NAME(c.system_type_id)=N'decimal' AND c.precision=18 AND c.scale=2) THROW 52005,'Esquema incompatible: pago_cuota.monto_pagado. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.pago_cuota') AND c.name=N'referencia_pago' AND TYPE_NAME(c.system_type_id)=N'varchar' AND c.max_length=100) THROW 52005,'Esquema incompatible: pago_cuota.referencia_pago. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.lote_ingesta') AND c.name=N'id_lote' AND TYPE_NAME(c.system_type_id)=N'bigint' AND c.is_identity=1) THROW 52005,'Esquema incompatible: lote_ingesta.id_lote. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.lote_ingesta') AND c.name=N'origen' AND TYPE_NAME(c.system_type_id)=N'varchar' AND c.max_length=200) THROW 52005,'Esquema incompatible: lote_ingesta.origen. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.lote_ingesta') AND c.name=N'fecha_corte' AND TYPE_NAME(c.system_type_id)=N'date') THROW 52005,'Esquema incompatible: lote_ingesta.fecha_corte. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.lote_ingesta') AND c.name=N'fecha_inicio' AND TYPE_NAME(c.system_type_id)=N'datetime2' AND c.scale=0) THROW 52005,'Esquema incompatible: lote_ingesta.fecha_inicio. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.lote_ingesta') AND c.name=N'fecha_fin' AND TYPE_NAME(c.system_type_id)=N'datetime2' AND c.scale=0) THROW 52005,'Esquema incompatible: lote_ingesta.fecha_fin. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.lote_ingesta') AND c.name=N'registros_leidos' AND TYPE_NAME(c.system_type_id)=N'int') THROW 52005,'Esquema incompatible: lote_ingesta.registros_leidos. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.lote_ingesta') AND c.name=N'registros_validos' AND TYPE_NAME(c.system_type_id)=N'int') THROW 52005,'Esquema incompatible: lote_ingesta.registros_validos. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.lote_ingesta') AND c.name=N'estado' AND TYPE_NAME(c.system_type_id)=N'varchar' AND c.max_length=20) THROW 52005,'Esquema incompatible: lote_ingesta.estado. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.lote_ingesta') AND c.name=N'observaciones' AND TYPE_NAME(c.system_type_id)=N'varchar' AND c.max_length=1000) THROW 52005,'Esquema incompatible: lote_ingesta.observaciones. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.modelo_entrenado') AND c.name=N'id_modelo' AND TYPE_NAME(c.system_type_id)=N'bigint' AND c.is_identity=1) THROW 52005,'Esquema incompatible: modelo_entrenado.id_modelo. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.modelo_entrenado') AND c.name=N'version_modelo' AND TYPE_NAME(c.system_type_id)=N'varchar' AND c.max_length=60) THROW 52005,'Esquema incompatible: modelo_entrenado.version_modelo. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.modelo_entrenado') AND c.name=N'algoritmo' AND TYPE_NAME(c.system_type_id)=N'varchar' AND c.max_length=50) THROW 52005,'Esquema incompatible: modelo_entrenado.algoritmo. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.modelo_entrenado') AND c.name=N'fecha_entrenamiento' AND TYPE_NAME(c.system_type_id)=N'datetime2' AND c.scale=0) THROW 52005,'Esquema incompatible: modelo_entrenado.fecha_entrenamiento. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.modelo_entrenado') AND c.name=N'fecha_corte_datos' AND TYPE_NAME(c.system_type_id)=N'date') THROW 52005,'Esquema incompatible: modelo_entrenado.fecha_corte_datos. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.modelo_entrenado') AND c.name=N'ruta_artefacto' AND TYPE_NAME(c.system_type_id)=N'varchar' AND c.max_length=500) THROW 52005,'Esquema incompatible: modelo_entrenado.ruta_artefacto. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.modelo_entrenado') AND c.name=N'hash_artefacto' AND TYPE_NAME(c.system_type_id)=N'varchar' AND c.max_length=64) THROW 52005,'Esquema incompatible: modelo_entrenado.hash_artefacto. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.modelo_entrenado') AND c.name=N'git_commit' AND TYPE_NAME(c.system_type_id)=N'varchar' AND c.max_length=40) THROW 52005,'Esquema incompatible: modelo_entrenado.git_commit. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.modelo_entrenado') AND c.name=N'auc_roc' AND TYPE_NAME(c.system_type_id)=N'decimal' AND c.precision=8 AND c.scale=6) THROW 52005,'Esquema incompatible: modelo_entrenado.auc_roc. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.modelo_entrenado') AND c.name=N'recall' AND TYPE_NAME(c.system_type_id)=N'decimal' AND c.precision=8 AND c.scale=6) THROW 52005,'Esquema incompatible: modelo_entrenado.recall. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.modelo_entrenado') AND c.name=N'f1_score' AND TYPE_NAME(c.system_type_id)=N'decimal' AND c.precision=8 AND c.scale=6) THROW 52005,'Esquema incompatible: modelo_entrenado.f1_score. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.modelo_entrenado') AND c.name=N'ks' AND TYPE_NAME(c.system_type_id)=N'decimal' AND c.precision=8 AND c.scale=6) THROW 52005,'Esquema incompatible: modelo_entrenado.ks. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.modelo_entrenado') AND c.name=N'brier_score' AND TYPE_NAME(c.system_type_id)=N'decimal' AND c.precision=8 AND c.scale=6) THROW 52005,'Esquema incompatible: modelo_entrenado.brier_score. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.modelo_entrenado') AND c.name=N'parametros_json' AND TYPE_NAME(c.system_type_id)=N'nvarchar' AND c.max_length=-1) THROW 52005,'Esquema incompatible: modelo_entrenado.parametros_json. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.evaluacion_riesgo') AND c.name=N'id_evaluacion' AND TYPE_NAME(c.system_type_id)=N'bigint' AND c.is_identity=1) THROW 52005,'Esquema incompatible: evaluacion_riesgo.id_evaluacion. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.evaluacion_riesgo') AND c.name=N'id_credito' AND TYPE_NAME(c.system_type_id)=N'bigint') THROW 52005,'Esquema incompatible: evaluacion_riesgo.id_credito. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.evaluacion_riesgo') AND c.name=N'id_cliente' AND TYPE_NAME(c.system_type_id)=N'bigint') THROW 52005,'Esquema incompatible: evaluacion_riesgo.id_cliente. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.evaluacion_riesgo') AND c.name=N'id_modelo' AND TYPE_NAME(c.system_type_id)=N'bigint') THROW 52005,'Esquema incompatible: evaluacion_riesgo.id_modelo. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.evaluacion_riesgo') AND c.name=N'fecha_snapshot' AND TYPE_NAME(c.system_type_id)=N'date') THROW 52005,'Esquema incompatible: evaluacion_riesgo.fecha_snapshot. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.evaluacion_riesgo') AND c.name=N'fecha_evaluacion' AND TYPE_NAME(c.system_type_id)=N'datetime2' AND c.scale=0) THROW 52005,'Esquema incompatible: evaluacion_riesgo.fecha_evaluacion. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.evaluacion_riesgo') AND c.name=N'probabilidad_incumplimiento' AND TYPE_NAME(c.system_type_id)=N'decimal' AND c.precision=8 AND c.scale=6) THROW 52005,'Esquema incompatible: evaluacion_riesgo.probabilidad_incumplimiento. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.evaluacion_riesgo') AND c.name=N'nivel_riesgo' AND TYPE_NAME(c.system_type_id)=N'varchar' AND c.max_length=20) THROW 52005,'Esquema incompatible: evaluacion_riesgo.nivel_riesgo. No se modifica automaticamente.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns c WHERE c.object_id=OBJECT_ID(N'dbo.evaluacion_riesgo') AND c.name=N'explicacion_json' AND TYPE_NAME(c.system_type_id)=N'nvarchar' AND c.max_length=-1) THROW 52005,'Esquema incompatible: evaluacion_riesgo.explicacion_json. No se modifica automaticamente.',1;

 -- La unicidad impide varios abonos a una misma cuota en este flujo.
 IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.pago_cuota') AND name=N'UQ_pago_cuota_unico')
  EXEC(N'CREATE UNIQUE INDEX UQ_pago_cuota_unico ON dbo.pago_cuota(id_cuota);');
 -- El importe completo y la fecha efectiva se validan tambien para escrituras del servicio.
 IF OBJECT_ID(N'dbo.TR_pago_cuota_completo',N'TR') IS NULL
  EXEC(N'CREATE TRIGGER dbo.TR_pago_cuota_completo ON dbo.pago_cuota AFTER INSERT,UPDATE AS
  BEGIN
   SET NOCOUNT ON;
   IF EXISTS(SELECT 1 FROM inserted i JOIN dbo.cuota q WITH(UPDLOCK,HOLDLOCK) ON q.id_cuota=i.id_cuota
    WHERE i.monto_pagado<>q.monto_programado+COALESCE(q.mora_programada,0)
       OR CONVERT(date,i.fecha_pago)<q.fecha_vencimiento)
     THROW 52006,''Cobro incompatible: debe ser completo y no anterior al vencimiento.'',1;
  END;');
 COMMIT TRANSACTION;
END TRY
BEGIN CATCH
 IF @@TRANCOUNT>0 ROLLBACK TRANSACTION;
 THROW;
END CATCH;

IF @Modo='CREAR'
BEGIN
 SELECT v.tabla,
  CASE v.tabla WHEN 'pago_cuota' THEN 'CSV sintetico / servicio de cobros exitosos'
   WHEN 'cliente_informacion_financiera' THEN 'CSV sintetico / ingesta financiera historica'
   WHEN 'lote_ingesta' THEN 'Cada ingesta efectivamente ejecutada'
   WHEN 'modelo_entrenado' THEN 'Entrenamiento real del experimento'
   ELSE 'Predicciones reales del servicio' END AS responsable_de_poblar
 FROM (VALUES('pago_cuota'),('cliente_informacion_financiera'),('lote_ingesta'),('modelo_entrenado'),('evaluacion_riesgo'))v(tabla);
 PRINT 'Tablas listas. Para carga inicial revise la cabecera y use CARGAR_SINTETICO_V1. No se insertaron datos ficticios de modelo ni de evaluacion.';
 RETURN;
END;

-- CARGA INICIAL OPCIONAL. DDL ya confirmado; si la carga falla, sus datos se revierten.
-- SQL dinamico separa compilacion de tablas recien creadas y protege rutas con comillas.
DECLARE @Carga nvarchar(max)=N'';
SET @Carga=@Carga+N'SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @lock int,@lote bigint,@identity sysname=NULL;
BEGIN TRY
 BEGIN TRANSACTION;
 EXEC @lock=sys.sp_getapplock @Resource=N''UPC_CincoTablasComplementarias'',@LockMode=''Exclusive'',@LockOwner=''Transaction'',@LockTimeout=0;
 IF @lock<0 THROW 52100,''Otra carga esta activa.'',1;
 IF EXISTS(SELECT 1 FROM dbo.pago_cuota WITH(TABLOCKX,HOLDLOCK)) OR EXISTS(SELECT 1 FROM dbo.cliente_informacion_financiera WITH(TABLOCKX,HOLDLOCK))
  THROW 52101,''Pago o finanzas ya contienen datos. No se duplican ni sobrescriben.'',1;
 IF EXISTS(SELECT 1 FROM dbo.lote_ingesta WITH(UPDLOCK,HOLDLOCK) WHERE origen=''UPC_SINTETICO_V1_42_PAGOS_FINANZAS'')
  THROW 52102,''Este lote ya fue registrado.'',1;

 -- cliente: 74028 registros de fuente completamente sintetica.
IF (SELECT HASHBYTES(''SHA2_256'',BulkColumn) FROM OPENROWSET(BULK N''{CSV}\cliente.csv'',SINGLE_BLOB) b)<>0xd6b11f9f953d0739cfc5c31b5aac0568a40d2a09c315610535c944e8e1dd9231 THROW 52103,''CSV modificado o incorrecto: cliente.csv'',1;
CREATE TABLE #src_cliente([id_cliente] BIGINT NULL,[tipo_documento] VARCHAR(10) NULL,[numero_documento] VARCHAR(20) NULL,[nombres] VARCHAR(200) NULL,[apellido_paterno] VARCHAR(100) NULL,[apellido_materno] VARCHAR(100) NULL,[sexo] CHAR(1) NULL,[estado_civil] VARCHAR(30) NULL,[fecha_nacimiento] DATE NULL,[ocupacion] VARCHAR(200) NULL,[profesion] VARCHAR(200) NULL,[id_actividad] BIGINT NULL,[fecha_registro] DATETIME2(0) NULL,[ruc] VARCHAR(11) NULL);
BULK INSERT #src_cliente FROM ''{CSV}\cliente.csv'' WITH(FORMAT=''CSV'',FIRSTROW=2,CODEPAGE=''65001'',FIELDQUOTE=''"'',FIELDTERMINATOR='','',ROWTERMINATOR=''0x0a'',KEEPNULLS,TABLOCK);
IF (SELECT COUNT_BIG(*) FROM #src_cliente)<>74028 THROW 52104,''Conteo incorrecto: cliente'',1;
CREATE UNIQUE CLUSTERED INDEX PK_src_cliente ON #src_cliente(id_cliente);

 -- credito: 100000 registros de fuente completamente sintetica.
IF (SELECT HASHBYTES(''SHA2_256'',BulkColumn) FROM OPENROWSET(BULK N''{CSV}\credito.csv'',SINGLE_BLOB) b)<>0x33f75f24d996d35c2ae5565820f3752c81c312da3711d058bdf1e782e753dccb THROW 52103,''CSV modificado o incorrecto: credito.csv'',1;
CREATE TABLE #src_credito([id_credito] BIGINT NULL,[numero_credito] VARCHAR(50) NULL,[id_cliente] BIGINT NULL,[id_producto] BIGINT NULL,[id_moneda] BIGINT NULL,[id_estado_credito] BIGINT NULL,[fecha_desembolso] DATE NULL,[fecha_vencimiento] DATE NULL,[plazo_meses] INT NULL,[numero_cuotas] INT NULL,[monto_desembolsado] DECIMAL(18,2) NULL,[tasa_interes] DECIMAL(8,4) NULL,[tea] DECIMAL(8,4) NULL,[tcea] DECIMAL(8,4) NULL,[saldo_actual] DECIMAL(18,2) NULL,[fecha_creacion] DATETIME2(0) NULL,[fecha_solicitud] DATE NULL,[fecha_evaluacion] DATE NULL,[fx_pen_por_unidad] DECIMAL(12,6) NULL);
BULK INSERT #src_credito FROM ''{CSV}\credito.csv'' WITH(FORMAT=''CSV'',FIRSTROW=2,CODEPAGE=''65001'',FIELDQUOTE=''"'',FIELDTERMINATOR='','',ROWTERMINATOR=''0x0a'',KEEPNULLS,TABLOCK);
IF (SELECT COUNT_BIG(*) FROM #src_credito)<>100000 THROW 52104,''Conteo incorrecto: credito'',1;
CREATE UNIQUE CLUSTERED INDEX PK_src_credito ON #src_cred';
SET @Carga=@Carga+N'ito(id_credito);

 -- cuota: 2040102 registros de fuente completamente sintetica.
IF (SELECT HASHBYTES(''SHA2_256'',BulkColumn) FROM OPENROWSET(BULK N''{CSV}\cuota.csv'',SINGLE_BLOB) b)<>0xa0687209018d7500394b7a6bba5b65b56fc58090430f44f94d1a9eba09c00ad2 THROW 52103,''CSV modificado o incorrecto: cuota.csv'',1;
CREATE TABLE #src_cuota([id_cuota] BIGINT NULL,[id_credito] BIGINT NULL,[numero_cuota] INT NULL,[fecha_vencimiento] DATE NULL,[fecha_pago] DATE NULL,[monto_programado] DECIMAL(18,2) NULL,[monto_pagado] DECIMAL(18,2) NULL,[capital_programado] DECIMAL(18,2) NULL,[interes_programado] DECIMAL(18,2) NULL,[mora_programada] DECIMAL(18,2) NULL,[saldo_capital] DECIMAL(18,2) NULL,[dias_mora] INT NULL,[id_estado_cuota] BIGINT NULL);
BULK INSERT #src_cuota FROM ''{CSV}\cuota.csv'' WITH(FORMAT=''CSV'',FIRSTROW=2,CODEPAGE=''65001'',FIELDQUOTE=''"'',FIELDTERMINATOR='','',ROWTERMINATOR=''0x0a'',KEEPNULLS,TABLOCK);
IF (SELECT COUNT_BIG(*) FROM #src_cuota)<>2040102 THROW 52104,''Conteo incorrecto: cuota'',1;
CREATE UNIQUE CLUSTERED INDEX PK_src_cuota ON #src_cuota(id_cuota);

 -- pago_cuota: 1943463 registros de fuente completamente sintetica.
IF (SELECT HASHBYTES(''SHA2_256'',BulkColumn) FROM OPENROWSET(BULK N''{CSV}\pago_cuota.csv'',SINGLE_BLOB) b)<>0x62319c17e861176c333229adccdee5edc40d8064fb69315f984e3558e470921a THROW 52103,''CSV modificado o incorrecto: pago_cuota.csv'',1;
CREATE TABLE #src_pago_cuota([id_pago] BIGINT NULL,[id_cuota] BIGINT NULL,[fecha_pago] DATETIME2(0) NULL,[monto_pagado] DECIMAL(18,2) NULL,[referencia_pago] VARCHAR(100) NULL);
BULK INSERT #src_pago_cuota FROM ''{CSV}\pago_cuota.csv'' WITH(FORMAT=''CSV'',FIRSTROW=2,CODEPAGE=''65001'',FIELDQUOTE=''"'',FIELDTERMINATOR='','',ROWTERMINATOR=''0x0a'',KEEPNULLS,TABLOCK);
IF (SELECT COUNT_BIG(*) FROM #src_pago_cuota)<>1943463 THROW 52104,''Conteo incorrecto: pago_cuota'',1;
CREATE UNIQUE CLUSTERED INDEX PK_src_pago_cuota ON #src_pago_cuota(id_pago);

 -- cliente_informacion_financiera: 1163804 registros de fuente completamente sintetica.
IF (SELECT HASHBYTES(''SHA2_256'',BulkColumn) FROM OPENROWSET(BULK N''{CSV}\cliente_informacion_financiera.csv'',SINGLE_BLOB) b)<>0x8bf0f6cba28b359293a761179c0f1117b9fc8c57a43f1bdc124d2c6e2dbdc4f4 THROW 52103,''CSV modificado o incorrecto: cliente_informacion_financiera.csv'',1;
CREATE TABLE #src_cliente_informacion_financiera([id_informacion_financiera] BIGINT NULL,[id_cliente] BIGINT NULL,[fecha_corte] DATE NULL,[ingresos_mensuales] DECIMAL(18,2) NULL,[deuda_mensual] DECIMAL(18,2) NULL,[gastos_mensuales] DECIMAL(18,2) NULL,[fuente_informacion] VARCHAR(100) NULL,[fecha_registro] DATETIME2(0) NULL,[fecha_disponibilidad] DATE NULL,[ventas_mensuales] DECIMAL(18,2) NULL);
BULK INSERT #src_cliente_informacion_financiera FROM ''{CSV}\cliente_informacion_financiera.csv'' WITH(FORMAT=''CSV'',FIRSTROW=2,CODEPAGE=''65001'',FIELDQUOTE=''"'',FIELDTERMINATOR='','',ROWTERMINATOR=''0x0a'',KEEPNULLS,TABLOCK);
IF (SELECT COUNT_BIG(*) FROM #src_cliente_informacion_financiera)<>1163804 THROW 52104,''Conteo incorrecto: cliente_informa';
SET @Carga=@Carga+N'cion_financiera'',1;
CREATE UNIQUE CLUSTERED INDEX PK_src_cliente_informacion_financiera ON #src_cliente_informacion_financiera(id_informacion_financiera);

IF EXISTS(SELECT [id_cliente],[tipo_documento],[numero_documento],[nombres],[apellido_paterno],[apellido_materno],[sexo],[estado_civil],[fecha_nacimiento],[ocupacion],[profesion],[id_actividad],[fecha_registro],[ruc] FROM dbo.cliente WITH(TABLOCK,HOLDLOCK) EXCEPT SELECT [id_cliente],[tipo_documento],[numero_documento],[nombres],[apellido_paterno],[apellido_materno],[sexo],[estado_civil],[fecha_nacimiento],[ocupacion],[profesion],[id_actividad],[fecha_registro],[ruc] FROM #src_cliente) OR EXISTS(SELECT [id_cliente],[tipo_documento],[numero_documento],[nombres],[apellido_paterno],[apellido_materno],[sexo],[estado_civil],[fecha_nacimiento],[ocupacion],[profesion],[id_actividad],[fecha_registro],[ruc] FROM #src_cliente EXCEPT SELECT [id_cliente],[tipo_documento],[numero_documento],[nombres],[apellido_paterno],[apellido_materno],[sexo],[estado_civil],[fecha_nacimiento],[ocupacion],[profesion],[id_actividad],[fecha_registro],[ruc] FROM dbo.cliente WITH(TABLOCK,HOLDLOCK))
 THROW 52105,''Los registros de cliente no coinciden con la cohorte sintetica v1. No asociar datos por coincidencia de IDs. Use el laboratorio separado del paquete anterior.'',1;

IF EXISTS(SELECT [id_credito],[numero_credito],[id_cliente],[id_producto],[id_moneda],[id_estado_credito],[fecha_desembolso],[fecha_vencimiento],[plazo_meses],[numero_cuotas],[monto_desembolsado],[tasa_interes],[tea],[tcea],[saldo_actual],[fecha_creacion] FROM dbo.credito WITH(TABLOCK,HOLDLOCK) EXCEPT SELECT [id_credito],[numero_credito],[id_cliente],[id_producto],[id_moneda],[id_estado_credito],[fecha_desembolso],[fecha_vencimiento],[plazo_meses],[numero_cuotas],[monto_desembolsado],[tasa_interes],[tea],[tcea],[saldo_actual],[fecha_creacion] FROM #src_credito) OR EXISTS(SELECT [id_credito],[numero_credito],[id_cliente],[id_producto],[id_moneda],[id_estado_credito],[fecha_desembolso],[fecha_vencimiento],[plazo_meses],[numero_cuotas],[monto_desembolsado],[tasa_interes],[tea],[tcea],[saldo_actual],[fecha_creacion] FROM #src_credito EXCEPT SELECT [id_credito],[numero_credito],[id_cliente],[id_producto],[id_moneda],[id_estado_credito],[fecha_desembolso],[fecha_vencimiento],[plazo_meses],[numero_cuotas],[monto_desembolsado],[tasa_interes],[tea],[tcea],[saldo_actual],[fecha_creacion] FROM dbo.credito WITH(TABLOCK,HOLDLOCK))
 THROW 52105,''Los registros de credito no coinciden con la cohorte sintetica v1. No asociar datos por coincidencia de IDs. Use el laboratorio separado del paquete anterior.'',1;

IF EXISTS(SELECT [id_cuota],[id_credito],[numero_cuota],[fecha_vencimiento],[fecha_pago],[monto_programado],[monto_pagado],[capital_programado],[interes_programado],[mora_programada],[saldo_capital],[dias_mora],[id_estado_cuota] FROM dbo.cuota WITH(TABLOCK,HOLDLOCK) EXCEPT SELECT [id_cuota],[id_credito],[numero_cuota],[fecha_vencimiento],[fecha_pago],[monto_programado],';
SET @Carga=@Carga+N'[monto_pagado],[capital_programado],[interes_programado],[mora_programada],[saldo_capital],[dias_mora],[id_estado_cuota] FROM #src_cuota) OR EXISTS(SELECT [id_cuota],[id_credito],[numero_cuota],[fecha_vencimiento],[fecha_pago],[monto_programado],[monto_pagado],[capital_programado],[interes_programado],[mora_programada],[saldo_capital],[dias_mora],[id_estado_cuota] FROM #src_cuota EXCEPT SELECT [id_cuota],[id_credito],[numero_cuota],[fecha_vencimiento],[fecha_pago],[monto_programado],[monto_pagado],[capital_programado],[interes_programado],[mora_programada],[saldo_capital],[dias_mora],[id_estado_cuota] FROM dbo.cuota WITH(TABLOCK,HOLDLOCK))
 THROW 52105,''Los registros de cuota no coinciden con la cohorte sintetica v1. No asociar datos por coincidencia de IDs. Use el laboratorio separado del paquete anterior.'',1;

IF EXISTS(SELECT 1 FROM #src_pago_cuota p JOIN #src_cuota q ON q.id_cuota=p.id_cuota
 WHERE p.monto_pagado<>q.monto_programado+COALESCE(q.mora_programada,0)
 OR p.monto_pagado<>q.monto_pagado OR CONVERT(date,p.fecha_pago)<q.fecha_vencimiento
 OR CONVERT(date,p.fecha_pago)>''2026-08-31'') THROW 52106,''Pago incompleto, fuera de fecha o no conciliado.'',1;
IF EXISTS(SELECT 1 FROM #src_cliente_informacion_financiera f WHERE f.fecha_corte>f.fecha_disponibilidad OR f.fuente_informacion<>''SIMULACION_EXPERIMENTAL'' OR f.ingresos_mensuales>f.ventas_mensuales)
 THROW 52107,''Finanzas historicas inconsistentes.'',1;
INSERT dbo.lote_ingesta(origen,fecha_corte,fecha_inicio,estado,observaciones)
 VALUES(''UPC_SINTETICO_V1_42_PAGOS_FINANZAS'',''2026-08-31'',SYSUTCDATETIME(),''INICIADO'',
 ''Carga efectivamente ejecutada de pagos y finanzas sinteticos v1, semilla 42. Hashes verificados; padres comparados integralmente. Los conteos se refieren a las dos tablas importadas.'');
SET @lote=SCOPE_IDENTITY();
SET @identity=N''pago_cuota'';
SET IDENTITY_INSERT dbo.pago_cuota ON;
INSERT dbo.pago_cuota([id_pago],[id_cuota],[fecha_pago],[monto_pagado],[referencia_pago]) SELECT [id_pago],[id_cuota],[fecha_pago],[monto_pagado],[referencia_pago] FROM #src_pago_cuota;
SET IDENTITY_INSERT dbo.pago_cuota OFF;
SET @identity=NULL;
IF (SELECT COUNT_BIG(*) FROM dbo.pago_cuota)<>1943463 THROW 52108,''Conteo final incorrecto: pago_cuota'',1;
SET @identity=N''cliente_informacion_financiera'';
SET IDENTITY_INSERT dbo.cliente_informacion_financiera ON;
INSERT dbo.cliente_informacion_financiera([id_informacion_financiera],[id_cliente],[fecha_corte],[ingresos_mensuales],[deuda_mensual],[gastos_mensuales],[fuente_informacion],[fecha_registro],[fecha_disponibilidad],[ventas_mensuales]) SELECT [id_informacion_financiera],[id_cliente],[fecha_corte],[ingresos_mensuales],[deuda_mensual],[gastos_mensuales],[fuente_informacion],[fecha_registro],[fecha_disponibilidad],[ventas_mensuales] FROM #src_cliente_informacion_financiera;
SET IDENTITY_INSERT dbo.cliente_informacion_financiera OFF;
SET @identity=NULL;
IF (SELECT COUNT_BIG(*) FROM dbo.cliente_informacion_financiera)<>1163804 THROW 52108,''Conteo final incor';
SET @Carga=@Carga+N'recto: cliente_informacion_financiera'',1;
UPDATE dbo.lote_ingesta SET fecha_fin=SYSUTCDATETIME(),registros_leidos=3107267,registros_validos=3107267,estado=''COMPLETADO'' WHERE id_lote=@lote;
COMMIT TRANSACTION;
SELECT @lote AS id_lote_creado, (SELECT COUNT_BIG(*) FROM dbo.pago_cuota) AS pagos,
 (SELECT COUNT_BIG(*) FROM dbo.cliente_informacion_financiera) AS referencias_financieras;
END TRY
BEGIN CATCH
 IF @@TRANCOUNT>0 ROLLBACK TRANSACTION;
 IF @identity IS NOT NULL
 BEGIN
  DECLARE @off nvarchar(300)=N''SET IDENTITY_INSERT dbo.''+QUOTENAME(@identity)+N'' OFF;'';
  EXEC sys.sp_executesql @off;
 END;
 THROW;
END CATCH;
';
SET @Carga=REPLACE(@Carga,N'{CSV}',REPLACE(@DirectorioCSV,N'''',N''''''));
EXEC sys.sp_executesql @Carga;
