-- Esquema mínimo de Guzfarma en Oracle (RDS).
-- La Lambda stock-monitor consulta esta tabla una vez al día:
--   SELECT codigo, nombre, stock, stock_minimo FROM productos WHERE stock < stock_minimo
--
-- Cómo cargarlo: RDS está en subredes privadas y solo acepta conexiones desde los
-- security groups app y lambda. Se ejecuta desde el contenedor de la API (ECS Exec)
-- o desde la herramienta de migraciones de la app, con el usuario maestro cuyo
-- secreto administra RDS en Secrets Manager.

CREATE TABLE productos (
  codigo        VARCHAR2(20)   NOT NULL,
  nombre        VARCHAR2(150)  NOT NULL,
  stock         NUMBER(10)     DEFAULT 0  NOT NULL,
  stock_minimo  NUMBER(10)     DEFAULT 10 NOT NULL,
  precio        NUMBER(10, 2),
  actualizado   TIMESTAMP      DEFAULT SYSTIMESTAMP NOT NULL,
  CONSTRAINT pk_productos PRIMARY KEY (codigo),
  CONSTRAINT ck_productos_stock CHECK (stock >= 0),
  CONSTRAINT ck_productos_stock_minimo CHECK (stock_minimo >= 0)
);

-- Índice para la consulta diaria de stock bajo.
CREATE INDEX ix_productos_stock ON productos (stock, stock_minimo);

-- Datos de prueba para la demo: los dos primeros quedan por debajo del mínimo
-- y deben aparecer en el correo de alerta de SNS.
INSERT INTO productos (codigo, nombre, stock, stock_minimo, precio) VALUES ('DEMO-001', 'Paracetamol 500 mg x 100 tab', 4, 20, 12.50);
INSERT INTO productos (codigo, nombre, stock, stock_minimo, precio) VALUES ('DEMO-002', 'Amoxicilina 500 mg x 21 cap', 0, 10, 18.90);
INSERT INTO productos (codigo, nombre, stock, stock_minimo, precio) VALUES ('DEMO-003', 'Alcohol medicinal 70% 1 L', 55, 15, 9.80);
COMMIT;
