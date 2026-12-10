"""Lambda de migración: crea el esquema de Guzfarma en Oracle.

Ejecuta esquema.sql (viaja en el mismo paquete) con el usuario maestro de RDS.
RDS está en subredes privadas: esta Lambda corre en la VPC con el mismo rol y
security group que stock-monitor. Se invoca a mano, una vez después del apply:

    aws lambda invoke --function-name <proyecto>-<entorno>-db-migrate salida.json

Es idempotente: si la tabla, el índice o una fila ya existen, los omite.
"""
import os

from handler import conectar  # misma conexión que stock-monitor (agrega vendor/ al path)

# ORA-00955: el nombre ya existe (tabla o índice). ORA-00001: fila repetida (clave primaria).
# ORA-01408: ya hay un índice sobre esas columnas.
YA_EXISTE = ("ORA-00955", "ORA-00001", "ORA-01408")


def leer_sentencias(ruta):
    """Parte el archivo SQL en sentencias, sin comentarios ni COMMIT (se confirma al final)."""
    with open(ruta, encoding="utf-8") as archivo:
        lineas = [l for l in archivo if not l.strip().startswith("--")]
    sentencias = [s.strip() for s in "".join(lineas).split(";")]
    return [s for s in sentencias if s and s.upper() != "COMMIT"]


def lambda_handler(event, context):
    ruta = os.path.join(os.path.dirname(os.path.abspath(__file__)), "esquema.sql")
    resultado = {"ejecutadas": 0, "omitidas": 0, "detalle": []}

    conexion = conectar()
    try:
        with conexion.cursor() as cursor:
            for sentencia in leer_sentencias(ruta):
                resumen = " ".join(sentencia.split())[:60]
                try:
                    cursor.execute(sentencia)
                    resultado["ejecutadas"] += 1
                    resultado["detalle"].append(f"OK      {resumen}")
                except Exception as error:  # oracledb.DatabaseError
                    if any(codigo in str(error) for codigo in YA_EXISTE):
                        resultado["omitidas"] += 1
                        resultado["detalle"].append(f"EXISTE  {resumen}")
                    else:
                        raise
        conexion.commit()
    finally:
        conexion.close()

    print("\n".join(resultado["detalle"]))
    return resultado
