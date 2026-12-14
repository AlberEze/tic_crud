# Proyecto final: Banco de datos — Tienda de conveniencia

> **Versión web (Flutter):** ver [`banco_datos_web/`](banco_datos_web/README.md).
> Abajo se describe la versión de consola en Python (`tienda.py`).

Programa de consola en Python (solo librería estándar + SQLite) que simula una tienda estilo 7-Eleven
con datos de **compras a proveedores, facturación y ventas**, y ofrece filtros y comparativas
para apoyar la toma de decisiones.

## Cómo ejecutar

```bash
python tienda.py
```

La primera vez se crea `tienda.db` automáticamente con datos de 2024 y 2025.

## Datos (más de 4,000 registros)

| Tabla | Registros | Contenido |
|---|---|---|
| productos | 26 | nombre, categoría, precio de compra y de venta |
| clientes | 150 | nombre, edad, género, zona |
| facturas | 1,200 | fecha, hora, cliente, método de pago, total |
| detalle_venta | ~3,000 | productos vendidos en cada factura |
| compras | 300 | pedidos a proveedores |

## Menú y decisiones que apoya

1. **Resumen general**: ventas, ganancia bruta, ticket promedio, compras.
2. **Listado de facturas**: filtro por año/mes y ordenamiento por fecha, total, cliente u hora.
3. **Productos más / menos vendidos**: ranking por unidades, ingresos o ganancia (asc/desc).
4. **Ventas por categoría**: participación (%) de cada categoría.
5. **Tendencia mes a mes**: gráfica de barras en texto, mejor y peor mes.
6. **Comparar dos periodos**: mes vs mes o año vs año, con % de variación.
7. **Público objetivo**: edad, género, horario, método de pago y categoría favorita por edad.
8. **Mejores clientes**: ordenados por gasto, número de compras o edad.
9. **Compras vs ventas**: gasto por proveedor y sugerencia de inventario por producto.

Todos los reportes permiten filtrar por **año** y **mes** (Enter = sin filtro).
