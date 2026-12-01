/*
  UPC - Tesis: Identificacion temprana de riesgo de incumplimiento crediticio
  Motor: Microsoft SQL Server 2025 Express (compatible con T-SQL de versiones recientes)
  Base de datos: upc_risk_model_db

  Diseno:
  - 13 tablas reproducidas del diagrama ER proporcionado.
  - 5 tablas ADICIONALES recomendadas, claramente marcadas.
  - IDENTITY(1,1) para claves surrogate internas (ajustar si se importan IDs externos).
  - DATETIME2(0) en vez de TIMESTAMP: en SQL Server TIMESTAMP es ROWVERSION.
  - Scripts de creacion condicional: ejecutar en SSMS o sqlcmd (soporta GO).
  - Las etiquetas de 90 dias solo deben completarse con ventana de observacion madura.
  - No se generan datos ni usuarios/credenciales con este script.
*/

USE [master];
GO
IF DB_ID(N'upc_risk_model_db') IS NULL
BEGIN
    CREATE DATABASE [upc_risk_model_db];
END;
GO
USE [upc_risk_model_db];
GO

/* ======================= 01. CATALOGOS ======================= */
IF OBJECT_ID(N'dbo.actividad_economica', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.actividad_economica (
        id_actividad     BIGINT IDENTITY(1,1) NOT NULL,
        codigo_actividad VARCHAR(20) NOT NULL,
        descripcion      VARCHAR(200) NOT NULL,
        sector           VARCHAR(100) NULL,
        CONSTRAINT PK_actividad_economica PRIMARY KEY (id_actividad),
        CONSTRAINT UQ_actividad_economica_codigo UNIQUE (codigo_actividad)
    );
END;
GO

IF OBJECT_ID(N'dbo.producto_credito', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.producto_credito (
        id_producto     BIGINT IDENTITY(1,1) NOT NULL,
        codigo_producto VARCHAR(20) NOT NULL,
        nombre_producto VARCHAR(200) NOT NULL,
        tipo_producto   VARCHAR(100) NULL,
        CONSTRAINT PK_producto_credito PRIMARY KEY (id_producto),
        CONSTRAINT UQ_producto_credito_codigo UNIQUE (codigo_producto)
    );
END;
GO

IF OBJECT_ID(N'dbo.estado_credito', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.estado_credito (
        id_estado_credito BIGINT IDENTITY(1,1) NOT NULL,
        codigo_estado     VARCHAR(20) NOT NULL,
        descripcion       VARCHAR(100) NOT NULL,
        CONSTRAINT PK_estado_credito PRIMARY KEY (id_estado_credito),
        CONSTRAINT UQ_estado_credito_codigo UNIQUE (codigo_estado)
    );
END;
GO

IF OBJECT_ID(N'dbo.moneda', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.moneda (
        id_moneda   BIGINT IDENTITY(1,1) NOT NULL,
        codigo      VARCHAR(10) NOT NULL,
        descripcion VARCHAR(50) NOT NULL,
        CONSTRAINT PK_moneda PRIMARY KEY (id_moneda),
        CONSTRAINT UQ_moneda_codigo UNIQUE (codigo)
    );
END;
GO

IF OBJECT_ID(N'dbo.ubigeo', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ubigeo (
        id_ubigeo     BIGINT IDENTITY(1,1) NOT NULL,
        codigo_ubigeo VARCHAR(20) NOT NULL,
        departamento  VARCHAR(100) NOT NULL,
        provincia     VARCHAR(100) NOT NULL,
        distrito      VARCHAR(100) NOT NULL,
        CONSTRAINT PK_ubigeo PRIMARY KEY (id_ubigeo),
        CONSTRAINT UQ_ubigeo_codigo UNIQUE (codigo_ubigeo)
    );
END;
GO

IF OBJECT_ID(N'dbo.estado_cuota', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.estado_cuota (
        id_estado_cuota BIGINT IDENTITY(1,1) NOT NULL,
        codigo_estado   VARCHAR(20) NOT NULL,
        descripcion     VARCHAR(100) NOT NULL,
        CONSTRAINT PK_estado_cuota PRIMARY KEY (id_estado_cuota),
        CONSTRAINT UQ_estado_cuota_codigo UNIQUE (codigo_estado)
    );
END;
GO

/* ======================= 02. CLIENTE ======================= */
IF OBJECT_ID(N'dbo.cliente', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.cliente (
        id_cliente       BIGINT IDENTITY(1,1) NOT NULL,
        tipo_documento   VARCHAR(10) NOT NULL,
        numero_documento VARCHAR(20) NOT NULL,
        nombres          VARCHAR(200) NOT NULL,
        apellido_paterno VARCHAR(100) NULL,
        apellido_materno VARCHAR(100) NULL,
        sexo             CHAR(1) NULL,
        estado_civil     VARCHAR(30) NULL,
        fecha_nacimiento DATE NULL,
        ocupacion        VARCHAR(200) NULL,
        profesion        VARCHAR(200) NULL,
        id_actividad     BIGINT NULL,
        fecha_registro   DATETIME2(0) NOT NULL
            CONSTRAINT DF_cliente_fecha_registro DEFAULT SYSUTCDATETIME(),
        /* AMPLIACION: RUC 10 de microempresa unipersonal, si se tiene separado del DNI. */
        ruc              VARCHAR(11) NULL,
        CONSTRAINT PK_cliente PRIMARY KEY (id_cliente),
        CONSTRAINT UQ_cliente_numero_documento UNIQUE (numero_documento),
        CONSTRAINT FK_cliente_actividad FOREIGN KEY (id_actividad)
            REFERENCES dbo.actividad_economica (id_actividad),
        CONSTRAINT CK_cliente_ruc10 CHECK (
            ruc IS NULL OR
            (LEN(ruc) = 11 AND LEFT(ruc, 2) = '10' AND ruc NOT LIKE '%[^0-9]%')
        )
    );
END;
GO

IF OBJECT_ID(N'dbo.cliente_direccion', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.cliente_direccion (
        id_direccion       BIGINT IDENTITY(1,1) NOT NULL,
        id_cliente         BIGINT NOT NULL,
        id_ubigeo          BIGINT NOT NULL,
        direccion          VARCHAR(500) NOT NULL,
        es_principal       BIT NOT NULL CONSTRAINT DF_cliente_direccion_principal DEFAULT (0),
        fecha_actualizacion DATETIME2(0) NOT NULL
            CONSTRAINT DF_cliente_direccion_fecha DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_cliente_direccion PRIMARY KEY (id_direccion),
        CONSTRAINT FK_cliente_direccion_cliente FOREIGN KEY (id_cliente)
            REFERENCES dbo.cliente (id_cliente),
        CONSTRAINT FK_cliente_direccion_ubigeo FOREIGN KEY (id_ubigeo)
            REFERENCES dbo.ubigeo (id_ubigeo)
    );
END;
GO

IF OBJECT_ID(N'dbo.direccion_virtual', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.direccion_virtual (
        id_direccion_virtual BIGINT IDENTITY(1,1) NOT NULL,
        id_cliente           BIGINT NOT NULL,
        tipo_direccion       VARCHAR(30) NOT NULL,
        valor                VARCHAR(300) NOT NULL,
        es_principal         BIT NOT NULL CONSTRAINT DF_direccion_virtual_principal DEFAULT (0),
        estado               VARCHAR(20) NULL,
        fecha_creacion       DATETIME2(0) NOT NULL
            CONSTRAINT DF_direccion_virtual_fecha DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_direccion_virtual PRIMARY KEY (id_direccion_virtual),
        CONSTRAINT FK_direccion_virtual_cliente FOREIGN KEY (id_cliente)
            REFERENCES dbo.cliente (id_cliente)
    );
END;
GO

/* ======================= 03. CREDITO ======================= */
IF OBJECT_ID(N'dbo.credito', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.credito (
        id_credito        BIGINT IDENTITY(1,1) NOT NULL,
        numero_credito    VARCHAR(50) NOT NULL,
        id_cliente        BIGINT NOT NULL,
        id_producto       BIGINT NOT NULL,
        id_moneda         BIGINT NOT NULL,
        id_estado_credito BIGINT NOT NULL,
        fecha_desembolso  DATE NOT NULL,
        fecha_vencimiento DATE NOT NULL,
        plazo_meses       INT NOT NULL,
        numero_cuotas     INT NOT NULL,
        monto_desembolsado DECIMAL(18,2) NOT NULL,
        tasa_interes      DECIMAL(8,4) NULL,
        tea               DECIMAL(8,4) NULL,
        tcea              DECIMAL(8,4) NULL,
        saldo_actual      DECIMAL(18,2) NOT NULL,
        fecha_creacion    DATETIME2(0) NOT NULL
            CONSTRAINT DF_credito_fecha_creacion DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_credito PRIMARY KEY (id_credito),
        CONSTRAINT UQ_credito_numero UNIQUE (numero_credito),
        /* Permite verificar que un registro de riesgo pertenece al cliente correcto. */
        CONSTRAINT UQ_credito_id_credito_cliente UNIQUE (id_credito, id_cliente),
        CONSTRAINT FK_credito_cliente FOREIGN KEY (id_cliente)
            REFERENCES dbo.cliente (id_cliente),
        CONSTRAINT FK_credito_producto FOREIGN KEY (id_producto)
            REFERENCES dbo.producto_credito (id_producto),
        CONSTRAINT FK_credito_moneda FOREIGN KEY (id_moneda)
            REFERENCES dbo.moneda (id_moneda),
        CONSTRAINT FK_credito_estado FOREIGN KEY (id_estado_credito)
            REFERENCES dbo.estado_credito (id_estado_credito),
        CONSTRAINT CK_credito_fechas CHECK (fecha_vencimiento >= fecha_desembolso),
        CONSTRAINT CK_credito_plazo CHECK (plazo_meses > 0 AND numero_cuotas > 0),
        CONSTRAINT CK_credito_montos CHECK (monto_desembolsado > 0 AND saldo_actual >= 0),
        CONSTRAINT CK_credito_tasas CHECK (
            (tasa_interes IS NULL OR tasa_interes >= 0) AND
            (tea IS NULL OR tea >= 0) AND
            (tcea IS NULL OR tcea >= 0)
        )
    );
END;
GO

IF OBJECT_ID(N'dbo.cuota', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.cuota (
        id_cuota           BIGINT IDENTITY(1,1) NOT NULL,
        id_credito         BIGINT NOT NULL,
        numero_cuota       INT NOT NULL,
        fecha_vencimiento  DATE NOT NULL,
        fecha_pago         DATE NULL,
        monto_programado   DECIMAL(18,2) NOT NULL,
        monto_pagado       DECIMAL(18,2) NOT NULL CONSTRAINT DF_cuota_pagado DEFAULT (0),
        capital_programado DECIMAL(18,2) NULL,
        interes_programado DECIMAL(18,2) NULL,
        mora_programada    DECIMAL(18,2) NULL,
        saldo_capital      DECIMAL(18,2) NULL,
        dias_mora          INT NOT NULL CONSTRAINT DF_cuota_dias_mora DEFAULT (0),
        id_estado_cuota    BIGINT NOT NULL,
        CONSTRAINT PK_cuota PRIMARY KEY (id_cuota),
        CONSTRAINT UQ_cuota_credito_numero UNIQUE (id_credito, numero_cuota),
        CONSTRAINT FK_cuota_credito FOREIGN KEY (id_credito)
            REFERENCES dbo.credito (id_credito),
        CONSTRAINT FK_cuota_estado FOREIGN KEY (id_estado_cuota)
            REFERENCES dbo.estado_cuota (id_estado_cuota),
        CONSTRAINT CK_cuota_numero CHECK (numero_cuota > 0),
        CONSTRAINT CK_cuota_no_negativos CHECK (
            monto_programado >= 0 AND monto_pagado >= 0 AND dias_mora >= 0 AND
            (capital_programado IS NULL OR capital_programado >= 0) AND
            (interes_programado IS NULL OR interes_programado >= 0) AND
            (mora_programada IS NULL OR mora_programada >= 0) AND
            (saldo_capital IS NULL OR saldo_capital >= 0)
        )
    );
END;
GO

IF OBJECT_ID(N'dbo.historial_mora', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.historial_mora (
        id_historial_mora BIGINT IDENTITY(1,1) NOT NULL,
        id_credito        BIGINT NOT NULL,
        fecha_proceso     DATE NOT NULL,
        dias_mora         INT NOT NULL,
        saldo_vencido     DECIMAL(18,2) NOT NULL,
        cuotas_vencidas   INT NOT NULL,
        CONSTRAINT PK_historial_mora PRIMARY KEY (id_historial_mora),
        CONSTRAINT UQ_historial_mora_credito_fecha UNIQUE (id_credito, fecha_proceso),
        CONSTRAINT FK_historial_mora_credito FOREIGN KEY (id_credito)
            REFERENCES dbo.credito (id_credito),
        CONSTRAINT CK_historial_mora_valores CHECK (
            dias_mora >= 0 AND saldo_vencido >= 0 AND cuotas_vencidas >= 0
        )
    );
END;
GO

/* ============= 04. AMPLIACION: FINANZAS HISTORICAS =============
   No figura en el diagrama. Necesaria para ingresos y ratio deuda/ingreso
   conocidos en cada fecha de corte; no usar valores actuales para cortes pasados.
*/
IF OBJECT_ID(N'dbo.cliente_informacion_financiera', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.cliente_informacion_financiera (
        id_informacion_financiera BIGINT IDENTITY(1,1) NOT NULL,
        id_cliente               BIGINT NOT NULL,
        fecha_corte              DATE NOT NULL,
        ingresos_mensuales       DECIMAL(18,2) NULL,
        deuda_mensual            DECIMAL(18,2) NULL,
        gastos_mensuales         DECIMAL(18,2) NULL,
        fuente_informacion       VARCHAR(100) NULL,
        fecha_registro           DATETIME2(0) NOT NULL
            CONSTRAINT DF_cliente_finanzas_fecha DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_cliente_finanzas PRIMARY KEY (id_informacion_financiera),
        CONSTRAINT UQ_cliente_finanzas_fecha UNIQUE (id_cliente, fecha_corte),
        CONSTRAINT FK_cliente_finanzas_cliente FOREIGN KEY (id_cliente)
            REFERENCES dbo.cliente (id_cliente),
        CONSTRAINT CK_cliente_finanzas_montos CHECK (
            (ingresos_mensuales IS NULL OR ingresos_mensuales >= 0) AND
            (deuda_mensual IS NULL OR deuda_mensual >= 0) AND
            (gastos_mensuales IS NULL OR gastos_mensuales >= 0)
        )
    );
END;
GO

/* ============= 05. AMPLIACION: PAGOS PARCIALES =============
   No figura en el diagrama. Permite reconstruir flujo de pagos por fecha,
   incluso con varios abonos a una misma cuota. La cuota conserva el agregado.
*/
IF OBJECT_ID(N'dbo.pago_cuota', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.pago_cuota (
        id_pago        BIGINT IDENTITY(1,1) NOT NULL,
        id_cuota       BIGINT NOT NULL,
        fecha_pago     DATETIME2(0) NOT NULL,
        monto_pagado   DECIMAL(18,2) NOT NULL,
        referencia_pago VARCHAR(100) NULL,
        CONSTRAINT PK_pago_cuota PRIMARY KEY (id_pago),
        CONSTRAINT FK_pago_cuota_cuota FOREIGN KEY (id_cuota)
            REFERENCES dbo.cuota (id_cuota),
        CONSTRAINT CK_pago_cuota_monto CHECK (monto_pagado > 0)
    );
END;
GO

/* ============= 06. AMPLIACION: TRAZABILIDAD DE INGESTAS ============= */
IF OBJECT_ID(N'dbo.lote_ingesta', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.lote_ingesta (
        id_lote             BIGINT IDENTITY(1,1) NOT NULL,
        origen              VARCHAR(200) NOT NULL,
        fecha_corte         DATE NULL,
        fecha_inicio        DATETIME2(0) NOT NULL
            CONSTRAINT DF_lote_ingesta_fecha DEFAULT SYSUTCDATETIME(),
        fecha_fin           DATETIME2(0) NULL,
        registros_leidos    INT NULL,
        registros_validos   INT NULL,
        estado              VARCHAR(20) NOT NULL CONSTRAINT DF_lote_ingesta_estado DEFAULT ('INICIADO'),
        observaciones       VARCHAR(1000) NULL,
        CONSTRAINT PK_lote_ingesta PRIMARY KEY (id_lote),
        CONSTRAINT CK_lote_ingesta_estado CHECK (estado IN ('INICIADO','COMPLETADO','ERROR')),
        CONSTRAINT CK_lote_ingesta_conteos CHECK (
            (registros_leidos IS NULL OR registros_leidos >= 0) AND
            (registros_validos IS NULL OR registros_validos >= 0)
        )
    );
END;
GO

/* ======================= 07. HECHOS / MODELO ML ======================= */
IF OBJECT_ID(N'dbo.fact_riesgo_crediticio', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.fact_riesgo_crediticio (
        id_registro              BIGINT IDENTITY(1,1) NOT NULL,
        id_credito               BIGINT NOT NULL,
        id_cliente               BIGINT NOT NULL,
        edad_cliente             INT NULL,
        sexo                     VARCHAR(1) NULL,
        estado_civil             VARCHAR(30) NULL,
        actividad_economica      VARCHAR(200) NULL,
        monto_credito            DECIMAL(18,2) NULL,
        plazo_meses              INT NULL,
        cuotas_totales           INT NULL,
        cuotas_pagadas           INT NULL,
        cuotas_vencidas          INT NULL,
        dias_mora_max            INT NULL,
        dias_mora_promedio       DECIMAL(10,2) NULL,
        mora_acumulada           DECIMAL(18,2) NULL,
        saldo_actual             DECIMAL(18,2) NULL,
        antiguedad_credito_dias  INT NULL,
        target_incumplimiento    SMALLINT NULL,
        fecha_snapshot           DATE NOT NULL,
        /* AMPLIACIONES: variables acordadas para la tesis y trazabilidad. */
        ingresos_mensuales       DECIMAL(18,2) NULL,
        deuda_mensual            DECIMAL(18,2) NULL,
        ratio_deuda_ingreso      DECIMAL(12,6) NULL,
        proporcion_cuotas_atrasadas DECIMAL(10,6) NULL,
        dias_desde_ultimo_atraso INT NULL,
        fecha_etiquetado         DATETIME2(0) NULL,
        id_lote                  BIGINT NULL,
        CONSTRAINT PK_fact_riesgo_crediticio PRIMARY KEY (id_registro),
        CONSTRAINT UQ_fact_riesgo_credito_snapshot UNIQUE (id_credito, fecha_snapshot),
        /* Garantiza que el credito asociado pertenece al cliente indicado. */
        CONSTRAINT FK_fact_credito_cliente FOREIGN KEY (id_credito, id_cliente)
            REFERENCES dbo.credito (id_credito, id_cliente),
        CONSTRAINT FK_fact_cliente FOREIGN KEY (id_cliente)
            REFERENCES dbo.cliente (id_cliente),
        CONSTRAINT FK_fact_lote FOREIGN KEY (id_lote)
            REFERENCES dbo.lote_ingesta (id_lote),
        CONSTRAINT CK_fact_target CHECK (target_incumplimiento IN (0,1)),
        CONSTRAINT CK_fact_edad CHECK (edad_cliente IS NULL OR edad_cliente >= 0),
        CONSTRAINT CK_fact_proporcion CHECK (
            proporcion_cuotas_atrasadas IS NULL OR
            proporcion_cuotas_atrasadas BETWEEN 0 AND 1
        ),
        CONSTRAINT CK_fact_ratios CHECK (
            ratio_deuda_ingreso IS NULL OR ratio_deuda_ingreso >= 0
        ),
        CONSTRAINT CK_fact_importes CHECK (
            (monto_credito IS NULL OR monto_credito >= 0) AND
            (saldo_actual IS NULL OR saldo_actual >= 0) AND
            (ingresos_mensuales IS NULL OR ingresos_mensuales >= 0) AND
            (deuda_mensual IS NULL OR deuda_mensual >= 0)
        )
    );
END;
GO

/* ============= 08. AMPLIACION: GOBIERNO DEL MODELO =============
   Registro de experimentos CONTROLADOS; no implica despliegue productivo
   ni aprobacion automatica de creditos.
*/
IF OBJECT_ID(N'dbo.modelo_entrenado', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.modelo_entrenado (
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
    );
END;
GO

IF OBJECT_ID(N'dbo.evaluacion_riesgo', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.evaluacion_riesgo (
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
    );
END;
GO

/* ======================= 09. INDICES ======================= */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_cliente_ruc' AND object_id = OBJECT_ID(N'dbo.cliente'))
    CREATE UNIQUE INDEX IX_cliente_ruc ON dbo.cliente(ruc) WHERE ruc IS NOT NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_credito_cliente' AND object_id = OBJECT_ID(N'dbo.credito'))
    CREATE INDEX IX_credito_cliente ON dbo.credito(id_cliente);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_credito_estado' AND object_id = OBJECT_ID(N'dbo.credito'))
    CREATE INDEX IX_credito_estado ON dbo.credito(id_estado_credito);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_cuota_credito_vencimiento' AND object_id = OBJECT_ID(N'dbo.cuota'))
    CREATE INDEX IX_cuota_credito_vencimiento ON dbo.cuota(id_credito, fecha_vencimiento);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_historial_mora_fecha' AND object_id = OBJECT_ID(N'dbo.historial_mora'))
    CREATE INDEX IX_historial_mora_fecha ON dbo.historial_mora(fecha_proceso);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_direccion_cliente' AND object_id = OBJECT_ID(N'dbo.cliente_direccion'))
    CREATE INDEX IX_direccion_cliente ON dbo.cliente_direccion(id_cliente);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_direccion_virtual_cliente' AND object_id = OBJECT_ID(N'dbo.direccion_virtual'))
    CREATE INDEX IX_direccion_virtual_cliente ON dbo.direccion_virtual(id_cliente);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_direccion_principal' AND object_id = OBJECT_ID(N'dbo.cliente_direccion'))
    CREATE UNIQUE INDEX IX_direccion_principal ON dbo.cliente_direccion(id_cliente) WHERE es_principal = 1;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_direccion_virtual_principal' AND object_id = OBJECT_ID(N'dbo.direccion_virtual'))
    CREATE UNIQUE INDEX IX_direccion_virtual_principal ON dbo.direccion_virtual(id_cliente, tipo_direccion) WHERE es_principal = 1;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_pago_cuota_fecha' AND object_id = OBJECT_ID(N'dbo.pago_cuota'))
    CREATE INDEX IX_pago_cuota_fecha ON dbo.pago_cuota(id_cuota, fecha_pago);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_pago_cuota_referencia' AND object_id = OBJECT_ID(N'dbo.pago_cuota'))
    CREATE UNIQUE INDEX IX_pago_cuota_referencia ON dbo.pago_cuota(id_cuota, referencia_pago) WHERE referencia_pago IS NOT NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_finanzas_cliente_corte' AND object_id = OBJECT_ID(N'dbo.cliente_informacion_financiera'))
    CREATE INDEX IX_finanzas_cliente_corte ON dbo.cliente_informacion_financiera(id_cliente, fecha_corte DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_fact_cliente_snapshot' AND object_id = OBJECT_ID(N'dbo.fact_riesgo_crediticio'))
    CREATE INDEX IX_fact_cliente_snapshot ON dbo.fact_riesgo_crediticio(id_cliente, fecha_snapshot);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_fact_snapshot_target' AND object_id = OBJECT_ID(N'dbo.fact_riesgo_crediticio'))
    CREATE INDEX IX_fact_snapshot_target ON dbo.fact_riesgo_crediticio(fecha_snapshot, target_incumplimiento);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_evaluacion_cliente_fecha' AND object_id = OBJECT_ID(N'dbo.evaluacion_riesgo'))
    CREATE INDEX IX_evaluacion_cliente_fecha ON dbo.evaluacion_riesgo(id_cliente, fecha_evaluacion DESC);
GO

/* ======================= 10. COMPROBACIONES ======================= */
SELECT name AS tabla FROM sys.tables WHERE schema_id = SCHEMA_ID('dbo') ORDER BY name;
SELECT COUNT(*) AS total_tablas FROM sys.tables WHERE schema_id = SCHEMA_ID('dbo');
SELECT fk.name AS clave_foranea,
       OBJECT_NAME(fk.parent_object_id) AS tabla_origen,
       OBJECT_NAME(fk.referenced_object_id) AS tabla_destino
FROM sys.foreign_keys AS fk
WHERE OBJECT_SCHEMA_NAME(fk.parent_object_id) = 'dbo'
ORDER BY tabla_origen, clave_foranea;
GO
