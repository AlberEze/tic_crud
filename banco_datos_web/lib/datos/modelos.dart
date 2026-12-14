// Modelos del banco de datos de la tienda de conveniencia.

class Producto {
  final int id;
  final String nombre;
  final String categoria;
  final double costo; // precio de compra al proveedor
  final double precio; // precio de venta al cliente
  const Producto(this.id, this.nombre, this.categoria, this.costo, this.precio);
}

class Cliente {
  final int id;
  final String nombre;
  final int edad;
  final String genero; // 'F' o 'M'
  final String zona;
  const Cliente(this.id, this.nombre, this.edad, this.genero, this.zona);

  String get rangoEdad => edad < 25
      ? '16-24'
      : edad < 40
      ? '25-39'
      : edad < 60
      ? '40-59'
      : '60+';
}

/// Una linea de la factura: que producto se vendio y cuanto.
class LineaVenta {
  final Producto producto;
  final int cantidad;
  const LineaVenta(this.producto, this.cantidad);
  double get subtotal => cantidad * producto.precio;
  double get costo => cantidad * producto.costo;
}

/// Facturacion: encabezado de cada venta.
class Factura {
  final int id;
  final DateTime fecha;
  final int hora;
  final Cliente cliente;
  final String metodoPago;
  final List<LineaVenta> lineas;
  Factura(this.id, this.fecha, this.hora, this.cliente, this.metodoPago, this.lineas);

  double get total => lineas.fold(0, (a, l) => a + l.subtotal);
  double get costo => lineas.fold(0, (a, l) => a + l.costo);
  int get unidades => lineas.fold(0, (a, l) => a + l.cantidad);
}

/// Compra a proveedor (abastecimiento de inventario).
class Compra {
  final int id;
  final DateTime fecha;
  final String proveedor;
  final Producto producto;
  final int cantidad;
  const Compra(this.id, this.fecha, this.proveedor, this.producto, this.cantidad);
  double get costoTotal => cantidad * producto.costo;
}

const meses = [
  'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', //
  'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
];
const mesesCortos = [
  'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', //
  'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic',
];

/// Filtro por año y/o mes. null = todos.
class Periodo {
  final int? anio;
  final int? mes;
  const Periodo([this.anio, this.mes]);

  bool incluye(DateTime d) => (anio == null || d.year == anio) && (mes == null || d.month == mes);

  String get descripcion {
    if (anio == null && mes == null) return 'Todo el periodo';
    if (anio == null) return '${meses[mes! - 1]} (todos los años)';
    if (mes == null) return '$anio';
    return '${meses[mes! - 1]} $anio';
  }

  String get sufijoArchivo =>
      [if (anio != null) '$anio', if (mes != null) mes.toString().padLeft(2, '0')].join('_').ifEmpty('todo');
}

extension on String {
  String ifEmpty(String otro) => isEmpty ? otro : this;
}
