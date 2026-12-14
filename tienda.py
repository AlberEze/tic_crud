"""
Proyecto final: "Banco de datos"
Tienda de conveniencia estilo 7-Eleven.

Programa de consola que:
  - Genera una base de datos SQLite con mas de 500 registros
    (productos, clientes, compras a proveedores, facturas y detalle de ventas).
  - Permite filtrar por mes y año, comparar periodos y ordenar resultados.
  - Muestra metricas para la toma de decisiones:
      * productos mas y menos vendidos
      * ventas por categoria
      * perfil del publico objetivo (edad, genero, horario, metodo de pago)
      * compras vs ventas (margen de ganancia)

Solo usa la libreria estandar de Python (no hay que instalar nada).
Ejecutar:  python tienda.py
"""

import os
import random
import sqlite3
from datetime import date, timedelta

DB = "tienda.db"

MESES = ["Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio", "Julio",
         "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"]

# ----------------------------------------------------------------------
# 1. CREACION Y CARGA DE DATOS
# ----------------------------------------------------------------------

# (nombre, categoria, precio_compra, precio_venta)
PRODUCTOS = [
    ("Coca-Cola 600ml", "Bebidas", 18, 25),
    ("Agua 1L", "Bebidas", 8, 15),
    ("Jugo de naranja", "Bebidas", 15, 24),
    ("Bebida energetica", "Bebidas", 25, 38),
    ("Cafe americano", "Cafe", 6, 22),
    ("Cafe capuchino", "Cafe", 9, 30),
    ("Hot dog", "Comida rapida", 12, 30),
    ("Sandwich de jamon", "Comida rapida", 20, 42),
    ("Pizza (rebanada)", "Comida rapida", 15, 35),
    ("Burrito", "Comida rapida", 18, 40),
    ("Papas fritas", "Snacks", 10, 18),
    ("Chocolate", "Snacks", 9, 17),
    ("Galletas", "Snacks", 8, 15),
    ("Cacahuates", "Snacks", 7, 14),
    ("Helado paleta", "Helados", 10, 20),
    ("Helado de vaso", "Helados", 18, 35),
    ("Cerveza lata", "Alcohol", 17, 28),
    ("Six pack cerveza", "Alcohol", 90, 140),
    ("Cigarros cajetilla", "Tabaco", 60, 80),
    ("Pan dulce", "Panaderia", 6, 14),
    ("Leche 1L", "Abarrotes", 20, 28),
    ("Pan de caja", "Abarrotes", 30, 45),
    ("Huevos 12 pzas", "Abarrotes", 35, 52),
    ("Jabon de manos", "Higiene", 12, 22),
    ("Papel higienico 4 rollos", "Higiene", 25, 40),
    ("Recarga celular", "Servicios", 95, 100),
]

NOMBRES_F = ["Ana", "Maria", "Sofia", "Lucia", "Valeria", "Camila", "Fernanda",
             "Paola", "Daniela", "Gabriela"]
NOMBRES_M = ["Luis", "Carlos", "Jorge", "Pedro", "Diego", "Miguel", "Jose",
             "Andres", "Ricardo", "Juan"]
APELLIDOS = ["Garcia", "Lopez", "Martinez", "Perez", "Gomez", "Sanchez",
             "Ramirez", "Torres", "Flores", "Diaz", "Cruz", "Reyes"]
ZONAS = ["Centro", "Norte", "Sur", "Este", "Oeste"]
PROVEEDORES = ["Distribuidora Central", "Bebidas del Norte", "Snacks SA",
               "Lacteos del Valle", "Mayorista Express"]
METODOS_PAGO = ["Efectivo", "Tarjeta", "Transferencia"]


def crear_tablas(con):
    con.executescript("""
        DROP TABLE IF EXISTS detalle_venta;
        DROP TABLE IF EXISTS facturas;
        DROP TABLE IF EXISTS compras;
        DROP TABLE IF EXISTS clientes;
        DROP TABLE IF EXISTS productos;

        CREATE TABLE productos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nombre TEXT, categoria TEXT,
            precio_compra REAL, precio_venta REAL
        );
        CREATE TABLE clientes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nombre TEXT, edad INTEGER, genero TEXT, zona TEXT
        );
        -- Compras a proveedores (abastecimiento de inventario)
        CREATE TABLE compras (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            fecha TEXT, proveedor TEXT, producto_id INTEGER,
            cantidad INTEGER, costo_total REAL,
            FOREIGN KEY (producto_id) REFERENCES productos(id)
        );
        -- Facturacion: encabezado de cada venta
        CREATE TABLE facturas (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            fecha TEXT, hora INTEGER, cliente_id INTEGER,
            metodo_pago TEXT, total REAL,
            FOREIGN KEY (cliente_id) REFERENCES clientes(id)
        );
        -- Ventas: productos vendidos en cada factura
        CREATE TABLE detalle_venta (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            factura_id INTEGER, producto_id INTEGER,
            cantidad INTEGER, precio_unitario REAL, subtotal REAL,
            FOREIGN KEY (factura_id) REFERENCES facturas(id),
            FOREIGN KEY (producto_id) REFERENCES productos(id)
        );
    """)


def generar_datos():
    """Crea la base de datos con datos de ejemplo (2024 y 2025)."""
    random.seed(7)  # misma semilla = mismos datos cada vez
    con = sqlite3.connect(DB)
    crear_tablas(con)

    con.executemany(
        "INSERT INTO productos (nombre, categoria, precio_compra, precio_venta) "
        "VALUES (?, ?, ?, ?)", PRODUCTOS)

    # 150 clientes
    clientes = []
    for _ in range(150):
        genero = random.choice(["M", "F"])
        nombres = NOMBRES_M if genero == "M" else NOMBRES_F
        nombre = f"{random.choice(nombres)} {random.choice(APELLIDOS)}"
        edad = random.choices([random.randint(16, 24), random.randint(25, 39),
                               random.randint(40, 59), random.randint(60, 80)],
                              weights=[35, 35, 20, 10])[0]
        clientes.append((nombre, edad, genero, random.choice(ZONAS)))
    con.executemany("INSERT INTO clientes (nombre, edad, genero, zona) "
                    "VALUES (?, ?, ?, ?)", clientes)

    # Popularidad: los primeros productos (bebidas, cafe, comida) se venden mas
    pesos = [random.randint(1, 4) for _ in PRODUCTOS]
    for i in (0, 1, 4, 6, 10, 16):
        pesos[i] += 8

    # Preferencias segun la edad del cliente (para que el analisis de
    # publico objetivo muestre diferencias reales)
    preferencias = {
        "joven":  {"Snacks": 3, "Alcohol": 2, "Helados": 2, "Servicios": 2},
        "adulto": {"Cafe": 3, "Comida rapida": 2, "Tabaco": 2},
        "mayor":  {"Abarrotes": 4, "Panaderia": 4, "Higiene": 3},
    }

    def pesos_cliente(edad):
        grupo = "joven" if edad < 25 else "adulto" if edad < 50 else "mayor"
        return [w * preferencias[grupo].get(p[1], 1) for w, p in zip(pesos, PRODUCTOS)]

    inicio = date(2024, 1, 1)
    dias = (date(2025, 12, 31) - inicio).days + 1

    # 1200 facturas con su detalle de venta
    for _ in range(1200):
        fecha = inicio + timedelta(days=random.randrange(dias))
        hora = random.choices(range(6, 24),
                              weights=[4, 9, 9, 6, 4, 5, 8, 8, 5, 4, 5, 6,
                                       7, 8, 7, 5, 4, 3])[0]
        cliente_id = random.randint(1, len(clientes))
        metodo = random.choices(METODOS_PAGO, weights=[50, 40, 10])[0]
        cur = con.execute(
            "INSERT INTO facturas (fecha, hora, cliente_id, metodo_pago, total) "
            "VALUES (?, ?, ?, ?, 0)", (fecha.isoformat(), hora, cliente_id, metodo))
        factura_id = cur.lastrowid

        total = 0
        edad = clientes[cliente_id - 1][1]
        elegidos = set(random.choices(range(len(PRODUCTOS)),
                                      weights=pesos_cliente(edad),
                                      k=random.randint(1, 4)))
        for idx in elegidos:
            # En verano se venden mas helados y bebidas
            extra = 2 if fecha.month in (5, 6, 7, 8) and PRODUCTOS[idx][1] in (
                "Helados", "Bebidas") else 0
            cantidad = random.randint(1, 3) + extra
            precio = PRODUCTOS[idx][3]
            subtotal = cantidad * precio
            total += subtotal
            con.execute(
                "INSERT INTO detalle_venta (factura_id, producto_id, cantidad, "
                "precio_unitario, subtotal) VALUES (?, ?, ?, ?, ?)",
                (factura_id, idx + 1, cantidad, precio, subtotal))
        con.execute("UPDATE facturas SET total = ? WHERE id = ?", (total, factura_id))

    # 300 compras a proveedores
    for _ in range(300):
        fecha = inicio + timedelta(days=random.randrange(dias))
        idx = random.randrange(len(PRODUCTOS))
        cantidad = random.randint(5, 30)
        con.execute(
            "INSERT INTO compras (fecha, proveedor, producto_id, cantidad, costo_total) "
            "VALUES (?, ?, ?, ?, ?)",
            (fecha.isoformat(), random.choice(PROVEEDORES), idx + 1, cantidad,
             cantidad * PRODUCTOS[idx][2]))

    con.commit()
    con.close()


# ----------------------------------------------------------------------
# 2. UTILIDADES DE CONSOLA
# ----------------------------------------------------------------------

def conectar():
    if not os.path.exists(DB):
        print("Creando base de datos de ejemplo...")
        generar_datos()
    return sqlite3.connect(DB)


def imprimir_tabla(encabezados, filas):
    """Imprime una tabla alineada en consola."""
    if not filas:
        print("\n  (sin resultados)\n")
        return
    filas = [[f"{v:,.2f}" if isinstance(v, float) else str(v) for v in f]
             for f in filas]
    anchos = [max(len(str(h)), *(len(f[i]) for f in filas))
              for i, h in enumerate(encabezados)]
    linea = "+-" + "-+-".join("-" * a for a in anchos) + "-+"
    print("\n" + linea)
    print("| " + " | ".join(h.ljust(a) for h, a in zip(encabezados, anchos)) + " |")
    print(linea)
    for f in filas:
        print("| " + " | ".join(v.ljust(a) for v, a in zip(f, anchos)) + " |")
    print(linea)
    print(f"  {len(filas)} fila(s)\n")


def pedir_entero(mensaje, minimo=None, maximo=None, vacio_ok=True):
    """Pide un numero; Enter vacio devuelve None (si se permite)."""
    while True:
        txt = input(mensaje).strip()
        if txt == "" and vacio_ok:
            return None
        if txt.isdigit():
            n = int(txt)
            if (minimo is None or n >= minimo) and (maximo is None or n <= maximo):
                return n
        print("  Valor invalido, intente de nuevo.")


def pedir_periodo():
    """Pide año y mes. Devuelve (condicion_sql, parametros, descripcion)."""
    anio = pedir_entero("  Año (2024/2025, Enter = todos): ", 2000, 2100)
    mes = pedir_entero("  Mes (1-12, Enter = todos): ", 1, 12)
    return armar_filtro(anio, mes)


def armar_filtro(anio, mes, campo="f.fecha"):
    condiciones, params, desc = [], [], []
    if anio:
        condiciones.append(f"strftime('%Y', {campo}) = ?")
        params.append(str(anio))
        desc.append(str(anio))
    if mes:
        condiciones.append(f"strftime('%m', {campo}) = ?")
        params.append(f"{mes:02d}")
        desc.insert(0, MESES[mes - 1])
    where = " AND ".join(condiciones) if condiciones else "1=1"
    return where, params, " ".join(desc) or "Todo el periodo"


def pedir_orden(opciones):
    """opciones: lista de (texto, columna_sql). Devuelve 'columna ASC|DESC'."""
    print("  Ordenar por:")
    for i, (texto, _) in enumerate(opciones, 1):
        print(f"    {i}. {texto}")
    n = pedir_entero("  Opcion (Enter = 1): ", 1, len(opciones)) or 1
    sentido = input("  ¿Ascendente o descendente? (a/d, Enter = d): ").strip().lower()
    return f"{opciones[n - 1][1]} {'ASC' if sentido == 'a' else 'DESC'}"


# ----------------------------------------------------------------------
# 3. REPORTES
# ----------------------------------------------------------------------

def listar_facturas(con):
    print("\n== Listado de facturas ==")
    where, params, desc = pedir_periodo()
    orden = pedir_orden([("Fecha", "f.fecha"), ("Total", "f.total"),
                         ("Cliente", "c.nombre"), ("Hora", "f.hora")])
    limite = pedir_entero("  ¿Cuantas filas mostrar? (Enter = 20): ", 1) or 20
    filas = con.execute(f"""
        SELECT f.id, f.fecha, f.hora || ':00', c.nombre, f.metodo_pago, f.total
        FROM facturas f JOIN clientes c ON c.id = f.cliente_id
        WHERE {where} ORDER BY {orden} LIMIT ?""", params + [limite]).fetchall()
    print(f"\nFacturas - {desc}")
    imprimir_tabla(["Factura", "Fecha", "Hora", "Cliente", "Pago", "Total $"], filas)


def resumen_general(con):
    print("\n== Resumen general ==")
    anio = pedir_entero("  Año (2024/2025, Enter = todos): ", 2000, 2100)
    mes = pedir_entero("  Mes (1-12, Enter = todos): ", 1, 12)
    where, params, desc = armar_filtro(anio, mes)
    n, total, ticket = con.execute(f"""
        SELECT COUNT(*), COALESCE(SUM(total), 0), COALESCE(AVG(total), 0)
        FROM facturas f WHERE {where}""", params).fetchone()
    unidades = con.execute(f"""
        SELECT COALESCE(SUM(d.cantidad), 0) FROM detalle_venta d
        JOIN facturas f ON f.id = d.factura_id WHERE {where}""", params).fetchone()[0]
    costo = con.execute(f"""
        SELECT COALESCE(SUM(d.cantidad * p.precio_compra), 0) FROM detalle_venta d
        JOIN facturas f ON f.id = d.factura_id
        JOIN productos p ON p.id = d.producto_id WHERE {where}""", params).fetchone()[0]

    where_c, params_c, _ = armar_filtro(anio, mes, campo="fecha")
    compras = con.execute(f"SELECT COALESCE(SUM(costo_total), 0) FROM compras "
                          f"WHERE {where_c}", params_c).fetchone()[0]
    print(f"\nResumen - {desc}")
    imprimir_tabla(["Indicador", "Valor"], [
        ["Facturas emitidas", n],
        ["Unidades vendidas", unidades],
        ["Ventas totales $", float(total)],
        ["Ticket promedio $", float(ticket)],
        ["Costo de lo vendido $", float(costo)],
        ["Ganancia bruta $", float(total - costo)],
        ["Compras a proveedores $", float(compras)],
    ])


def ranking_productos(con):
    print("\n== Productos mas / menos vendidos ==")
    where, params, desc = pedir_periodo()
    orden = pedir_orden([("Unidades vendidas", "unidades"),
                         ("Ingresos", "ingresos"),
                         ("Ganancia", "ganancia")])
    limite = pedir_entero("  ¿Top cuantos? (Enter = 10): ", 1) or 10
    filas = con.execute(f"""
        SELECT p.nombre, p.categoria,
               COALESCE(SUM(d.cantidad), 0) AS unidades,
               COALESCE(SUM(d.subtotal), 0.0) AS ingresos,
               COALESCE(SUM(d.subtotal - d.cantidad * p.precio_compra), 0.0) AS ganancia
        FROM productos p
        LEFT JOIN detalle_venta d ON d.producto_id = p.id
             AND d.factura_id IN (SELECT f.id FROM facturas f WHERE {where})
        GROUP BY p.id ORDER BY {orden} LIMIT ?""", params + [limite]).fetchall()
    print(f"\nRanking de productos - {desc}  (orden: {orden})")
    imprimir_tabla(["Producto", "Categoria", "Unidades", "Ingresos $", "Ganancia $"], filas)


def ventas_por_categoria(con):
    print("\n== Ventas por categoria ==")
    where, params, desc = pedir_periodo()
    filas = con.execute(f"""
        SELECT p.categoria, SUM(d.cantidad), SUM(d.subtotal) AS ingresos,
               ROUND(100.0 * SUM(d.subtotal) / (
                   SELECT SUM(d2.subtotal) FROM detalle_venta d2
                   JOIN facturas f ON f.id = d2.factura_id WHERE {where}), 1) || ' %'
        FROM detalle_venta d
        JOIN productos p ON p.id = d.producto_id
        JOIN facturas f ON f.id = d.factura_id
        WHERE {where}
        GROUP BY p.categoria ORDER BY ingresos DESC""", params + params).fetchall()
    print(f"\nCategorias - {desc}")
    imprimir_tabla(["Categoria", "Unidades", "Ingresos $", "% del total"], filas)


def tendencia_mensual(con):
    print("\n== Ventas mes a mes ==")
    anio = pedir_entero("  Año (2024/2025, Enter = todos): ", 2000, 2100)
    where, params, desc = armar_filtro(anio, None)
    filas = con.execute(f"""
        SELECT strftime('%Y', f.fecha), CAST(strftime('%m', f.fecha) AS INTEGER),
               COUNT(*), SUM(f.total)
        FROM facturas f WHERE {where}
        GROUP BY 1, 2 ORDER BY 1, 2""", params).fetchall()
    if not filas:
        print("  (sin resultados)")
        return
    maximo = max(f[3] for f in filas)
    tabla = [[a, MESES[m - 1], n, float(t), "#" * int(30 * t / maximo)]
             for a, m, n, t in filas]
    print(f"\nTendencia - {desc}")
    imprimir_tabla(["Año", "Mes", "Facturas", "Ventas $", "Grafica"], tabla)
    mejor = max(tabla, key=lambda x: x[3])
    peor = min(tabla, key=lambda x: x[3])
    print(f"  Mejor mes: {mejor[1]} {mejor[0]} (${mejor[3]:,.2f})")
    print(f"  Peor mes:  {peor[1]} {peor[0]} (${peor[3]:,.2f})\n")


def comparar_periodos(con):
    print("\n== Comparar dos periodos ==")
    print("  Periodo A:")
    a = pedir_periodo()
    print("  Periodo B:")
    b = pedir_periodo()

    def metricas(where, params):
        n, total, ticket = con.execute(f"""
            SELECT COUNT(*), COALESCE(SUM(total), 0), COALESCE(AVG(total), 0)
            FROM facturas f WHERE {where}""", params).fetchone()
        unidades = con.execute(f"""
            SELECT COALESCE(SUM(d.cantidad), 0) FROM detalle_venta d
            JOIN facturas f ON f.id = d.factura_id WHERE {where}""", params).fetchone()[0]
        top = con.execute(f"""
            SELECT p.nombre FROM detalle_venta d
            JOIN facturas f ON f.id = d.factura_id
            JOIN productos p ON p.id = d.producto_id WHERE {where}
            GROUP BY p.id ORDER BY SUM(d.cantidad) DESC LIMIT 1""", params).fetchone()
        return [n, unidades, float(total), float(ticket), top[0] if top else "-"]

    ma, mb = metricas(a[0], a[1]), metricas(b[0], b[1])
    nombres = ["Facturas", "Unidades vendidas", "Ventas $", "Ticket promedio $",
               "Producto estrella"]
    filas = []
    for nombre, va, vb in zip(nombres, ma, mb):
        if isinstance(va, str):
            filas.append([nombre, va, vb, ""])
        else:
            var = f"{(vb - va) / va * 100:+.1f} %" if va else "-"
            filas.append([nombre, va, vb, var])
    imprimir_tabla(["Indicador", a[2], b[2], "Variacion B vs A"], filas)


def publico_objetivo(con):
    print("\n== Publico objetivo ==")
    where, params, desc = pedir_periodo()
    print(f"\nPerfil de clientes - {desc}")

    rango = """CASE WHEN c.edad < 25 THEN '16-24' WHEN c.edad < 40 THEN '25-39'
                    WHEN c.edad < 60 THEN '40-59' ELSE '60+' END"""
    filas = con.execute(f"""
        SELECT {rango} AS rango, COUNT(*), SUM(f.total), AVG(f.total)
        FROM facturas f JOIN clientes c ON c.id = f.cliente_id
        WHERE {where} GROUP BY rango ORDER BY SUM(f.total) DESC""", params).fetchall()
    print("Por rango de edad:")
    imprimir_tabla(["Edad", "Compras", "Gasto total $", "Ticket prom. $"], filas)

    filas = con.execute(f"""
        SELECT CASE c.genero WHEN 'M' THEN 'Masculino' ELSE 'Femenino' END,
               COUNT(*), SUM(f.total)
        FROM facturas f JOIN clientes c ON c.id = f.cliente_id
        WHERE {where} GROUP BY c.genero""", params).fetchall()
    print("Por genero:")
    imprimir_tabla(["Genero", "Compras", "Gasto total $"], filas)

    filas = con.execute(f"""
        SELECT CASE WHEN f.hora < 12 THEN 'Mañana (6-11)'
                    WHEN f.hora < 18 THEN 'Tarde (12-17)'
                    ELSE 'Noche (18-23)' END AS turno,
               COUNT(*), SUM(f.total)
        FROM facturas f WHERE {where} GROUP BY turno
        ORDER BY COUNT(*) DESC""", params).fetchall()
    print("Por horario:")
    imprimir_tabla(["Turno", "Compras", "Ventas $"], filas)

    filas = con.execute(f"""
        SELECT f.metodo_pago, COUNT(*), SUM(f.total) FROM facturas f
        WHERE {where} GROUP BY f.metodo_pago ORDER BY COUNT(*) DESC""",
                        params).fetchall()
    print("Por metodo de pago:")
    imprimir_tabla(["Metodo", "Compras", "Ventas $"], filas)

    # Categoria favorita de cada rango de edad
    filas = con.execute(f"""
        SELECT rango, categoria, unidades FROM (
            SELECT {rango} AS rango, p.categoria, SUM(d.cantidad) AS unidades,
                   ROW_NUMBER() OVER (PARTITION BY {rango}
                                      ORDER BY SUM(d.cantidad) DESC) AS pos
            FROM detalle_venta d
            JOIN facturas f ON f.id = d.factura_id
            JOIN clientes c ON c.id = f.cliente_id
            JOIN productos p ON p.id = d.producto_id
            WHERE {where} GROUP BY rango, p.categoria)
        WHERE pos = 1 ORDER BY rango""", params).fetchall()
    print("Categoria favorita por rango de edad:")
    imprimir_tabla(["Edad", "Categoria favorita", "Unidades"], filas)


def mejores_clientes(con):
    print("\n== Mejores clientes ==")
    where, params, desc = pedir_periodo()
    orden = pedir_orden([("Gasto total", "gasto"), ("Numero de compras", "compras"),
                         ("Edad", "c.edad")])
    limite = pedir_entero("  ¿Cuantos clientes? (Enter = 10): ", 1) or 10
    filas = con.execute(f"""
        SELECT c.nombre, c.edad, c.genero, c.zona,
               COUNT(f.id) AS compras, SUM(f.total) AS gasto
        FROM clientes c JOIN facturas f ON f.cliente_id = c.id
        WHERE {where} GROUP BY c.id ORDER BY {orden} LIMIT ?""",
                        params + [limite]).fetchall()
    print(f"\nClientes - {desc}")
    imprimir_tabla(["Cliente", "Edad", "Genero", "Zona", "Compras", "Gasto $"], filas)


def compras_proveedores(con):
    print("\n== Compras a proveedores (abastecimiento) ==")
    anio = pedir_entero("  Año (2024/2025, Enter = todos): ", 2000, 2100)
    mes = pedir_entero("  Mes (1-12, Enter = todos): ", 1, 12)
    where, params, desc = armar_filtro(anio, mes, campo="co.fecha")
    filas = con.execute(f"""
        SELECT co.proveedor, COUNT(*), SUM(co.cantidad), SUM(co.costo_total) AS costo
        FROM compras co WHERE {where}
        GROUP BY co.proveedor ORDER BY costo DESC""", params).fetchall()
    print(f"\nCompras por proveedor - {desc}")
    imprimir_tabla(["Proveedor", "Pedidos", "Unidades", "Costo $"], filas)

    # Comprado vs vendido por producto: ayuda a detectar exceso o falta de inventario
    where_f, params_f, _ = armar_filtro(anio, mes)
    filas = con.execute(f"""
        SELECT p.nombre,
               (SELECT COALESCE(SUM(co.cantidad), 0) FROM compras co
                 WHERE co.producto_id = p.id AND {where}) AS comprado,
               (SELECT COALESCE(SUM(d.cantidad), 0) FROM detalle_venta d
                 JOIN facturas f ON f.id = d.factura_id
                 WHERE d.producto_id = p.id AND {where_f}) AS vendido
        FROM productos p ORDER BY vendido - comprado DESC""",
                        params + params_f).fetchall()
    filas = [[n, c, v, v - c,
              "Comprar mas" if v > c else "Sobra inventario" if c > v else "OK"]
             for n, c, v in filas]
    print("Comprado vs vendido por producto:")
    imprimir_tabla(["Producto", "Comprado", "Vendido", "Diferencia", "Sugerencia"], filas)


# ----------------------------------------------------------------------
# 4. MENU PRINCIPAL
# ----------------------------------------------------------------------

def main():
    con = conectar()
    total = sum(con.execute(f"SELECT COUNT(*) FROM {t}").fetchone()[0]
                for t in ("productos", "clientes", "compras", "facturas", "detalle_venta"))
    opciones = {
        "1": ("Resumen general (ventas, ganancia, ticket promedio)", resumen_general),
        "2": ("Listado de facturas (filtrar y ordenar)", listar_facturas),
        "3": ("Productos mas / menos vendidos", ranking_productos),
        "4": ("Ventas por categoria", ventas_por_categoria),
        "5": ("Tendencia mes a mes", tendencia_mensual),
        "6": ("Comparar dos periodos (mes vs mes, año vs año)", comparar_periodos),
        "7": ("Publico objetivo (edad, genero, horario, pago)", publico_objetivo),
        "8": ("Mejores clientes", mejores_clientes),
        "9": ("Compras a proveedores vs ventas", compras_proveedores),
        "R": ("Regenerar base de datos", None),
        "0": ("Salir", None),
    }
    while True:
        print("=" * 56)
        print("  BANCO DE DATOS - TIENDA DE CONVENIENCIA")
        print(f"  ({total} registros en la base de datos)")
        print("=" * 56)
        for k, (texto, _) in opciones.items():
            print(f"  {k}. {texto}")
        op = input("Seleccione una opcion: ").strip().upper()
        if op == "0":
            print("¡Hasta luego!")
            break
        if op == "R":
            con.close()
            generar_datos()
            con = sqlite3.connect(DB)
            print("Base de datos regenerada.\n")
        elif op in opciones:
            opciones[op][1](con)
            input("Presione Enter para continuar...")
        else:
            print("Opcion invalida.\n")
    con.close()


if __name__ == "__main__":
    main()
