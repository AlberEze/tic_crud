# Banco de datos — Tienda de conveniencia (Flutter Web)

Interfaz web del proyecto final. Simula una tienda estilo 7-Eleven con datos de
**compras a proveedores, facturación y ventas** (más de 4,000 registros de 2024 y 2025),
con filtros por año y mes, comparativas, ordenamiento y descarga en **CSV** y **PDF**.

## Ejecutar

Requiere Flutter 3.35 o superior (Dart 3.8+). Probado con Flutter 3.47.9 y 3.50.3.

```bash
cd banco_datos_web
flutter pub get
flutter run -d chrome
```

Para publicar: `flutter build web --release` y subir la carpeta `build/web`.

## Pantallas

| Sección | Qué muestra |
|---|---|
| Resumen | Ventas, ganancia, facturas, ticket promedio, gráfica mensual, top 5 más y menos vendidos |
| Productos | Ranking completo (más / menos vendidos), unidades, ingresos y ganancia |
| Categorías | Gráfica de pastel y % de participación |
| Público objetivo | Afluencia por hora, edad, género, horario, método de pago, zona, preferencias y mejores clientes |
| Comparar | Periodo A vs periodo B (mes o año) con % de variación y gráfica |
| Facturas | Listado paginado de facturación |
| Inventario | Compras por proveedor y comprado vs vendido con sugerencia |

- **Filtro**: año y mes en la parte superior (aplica a toda la sección).
- **Ordenar**: clic en el encabezado de cualquier columna.
- **Descargar**: botones CSV y PDF de cada sección (descargan lo que se ve con el filtro actual).

## Estructura

```
lib/
  main.dart            menú lateral, tema y encabezado con filtros
  paginas.dart         las 7 secciones
  widgets.dart         tarjetas, indicadores, tabla ordenable, selector de periodo
  exportar.dart        descarga CSV y PDF
  datos/
    modelos.dart       Producto, Cliente, Factura, Compra, Periodo
    generador.dart     genera los datos de ejemplo (semilla fija)
    consultas.dart     filtros, rankings, comparativas
    tabla.dart         formato de números y tablas
```

Para cambiar los colores, edita `colorMarca` en `lib/main.dart`.
