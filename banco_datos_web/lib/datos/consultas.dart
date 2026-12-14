import 'generador.dart';
import 'modelos.dart';
import 'tabla.dart';

/// Indicadores principales de un periodo.
class Resumen {
  final int facturas;
  final int unidades;
  final double ventas;
  final double costo;
  final double compras;
  final String productoEstrella;
  final String categoriaLider;
  const Resumen(
    this.facturas,
    this.unidades,
    this.ventas,
    this.costo,
    this.compras,
    this.productoEstrella,
    this.categoriaLider,
  );

  double get ganancia => ventas - costo;
  double get ticketPromedio => facturas == 0 ? 0 : ventas / facturas;
  double get margen => ventas == 0 ? 0 : ganancia / ventas * 100;
}

/// Todas las consultas trabajan sobre un periodo (filtro por año y mes).
class Consultas {
  final BancoDatos db;
  const Consultas(this.db);

  Iterable<Factura> facturasDe(Periodo p) => db.facturas.where((f) => p.incluye(f.fecha));
  Iterable<LineaVenta> lineasDe(Periodo p) => facturasDe(p).expand((f) => f.lineas);

  Map<K, double> _sumar<K, T>(Iterable<T> items, K Function(T) clave, num Function(T) valor) {
    final m = <K, double>{};
    for (final i in items) {
      m.update(clave(i), (v) => v + valor(i), ifAbsent: () => valor(i).toDouble());
    }
    return m;
  }

  String _mayor(Map<String, double> m) =>
      m.isEmpty ? '-' : (m.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;

  Resumen resumen(Periodo p) {
    final fs = facturasDe(p).toList();
    final lineas = fs.expand((f) => f.lineas);
    return Resumen(
      fs.length,
      fs.fold(0, (a, f) => a + f.unidades),
      fs.fold(0.0, (a, f) => a + f.total),
      fs.fold(0.0, (a, f) => a + f.costo),
      db.compras.where((c) => p.incluye(c.fecha)).fold(0.0, (a, c) => a + c.costoTotal),
      _mayor(_sumar(lineas, (l) => l.producto.nombre, (l) => l.cantidad)),
      _mayor(_sumar(lineas, (l) => l.producto.categoria, (l) => l.subtotal)),
    );
  }

  Tabla tablaResumen(Periodo p) {
    final r = resumen(p);
    return Tabla(
      'Resumen general',
      const [Columna('Indicador'), Columna('Valor', Tipo.entero)],
      [
        ['Facturas emitidas', r.facturas],
        ['Unidades vendidas', r.unidades],
        ['Ventas totales', '\$${miles(r.ventas, 2)}'],
        ['Costo de lo vendido', '\$${miles(r.costo, 2)}'],
        ['Ganancia bruta', '\$${miles(r.ganancia, 2)}'],
        ['Margen', '${r.margen.toStringAsFixed(1)} %'],
        ['Ticket promedio', '\$${miles(r.ticketPromedio, 2)}'],
        ['Compras a proveedores', '\$${miles(r.compras, 2)}'],
        ['Producto estrella', r.productoEstrella],
        ['Categoría líder', r.categoriaLider],
      ],
    );
  }

  /// Ventas por mes de un año: [mes 1..12] -> total
  List<double> ventasPorMes(int anio) {
    final v = List.filled(12, 0.0);
    for (final f in facturasDe(Periodo(anio))) {
      v[f.fecha.month - 1] += f.total;
    }
    return v;
  }

  /// Ranking de productos (incluye los que no vendieron nada).
  Tabla productos(Periodo p, {bool masVendidos = true}) {
    final unidades = {for (final pr in db.productos) pr: 0};
    final ingresos = {for (final pr in db.productos) pr: 0.0};
    final ganancia = {for (final pr in db.productos) pr: 0.0};
    for (final l in lineasDe(p)) {
      unidades[l.producto] = unidades[l.producto]! + l.cantidad;
      ingresos[l.producto] = ingresos[l.producto]! + l.subtotal;
      ganancia[l.producto] = ganancia[l.producto]! + l.subtotal - l.costo;
    }
    final orden = db.productos.toList()
      ..sort((a, b) => masVendidos ? unidades[b]!.compareTo(unidades[a]!) : unidades[a]!.compareTo(unidades[b]!));
    return Tabla(
      masVendidos ? 'Productos más vendidos' : 'Productos menos vendidos',
      const [
        Columna('#', Tipo.entero),
        Columna('Producto'),
        Columna('Categoría'),
        Columna('Unidades', Tipo.entero),
        Columna('Ingresos', Tipo.dinero),
        Columna('Ganancia', Tipo.dinero),
      ],
      [
        for (final (i, pr) in orden.indexed)
          [i + 1, pr.nombre, pr.categoria, unidades[pr]!, ingresos[pr]!, ganancia[pr]!],
      ],
    );
  }

  Tabla categorias(Periodo p) {
    final lineas = lineasDe(p).toList();
    final ingresos = _sumar(lineas, (l) => l.producto.categoria, (l) => l.subtotal);
    final unidades = _sumar(lineas, (l) => l.producto.categoria, (l) => l.cantidad);
    final total = ingresos.values.fold(0.0, (a, b) => a + b);
    final orden = ingresos.keys.toList()..sort((a, b) => ingresos[b]!.compareTo(ingresos[a]!));
    return Tabla(
      'Ventas por categoría',
      const [
        Columna('Categoría'),
        Columna('Unidades', Tipo.entero),
        Columna('Ingresos', Tipo.dinero),
        Columna('% del total', Tipo.porcentaje),
      ],
      [
        for (final c in orden) [c, unidades[c]!.round(), ingresos[c]!, ingresos[c]! / total * 100],
      ],
    );
  }

  Tabla _agrupar(String titulo, String nombreGrupo, Periodo p, String Function(Factura) grupo, {List<String>? orden}) {
    final fs = facturasDe(p).toList();
    final n = _sumar(fs, grupo, (_) => 1);
    final total = _sumar(fs, grupo, (f) => f.total);
    final claves =
        orden?.where(n.containsKey).toList() ?? (n.keys.toList()..sort((a, b) => total[b]!.compareTo(total[a]!)));
    final suma = total.values.fold(0.0, (a, b) => a + b);
    return Tabla(
      titulo,
      [
        Columna(nombreGrupo),
        const Columna('Compras', Tipo.entero),
        const Columna('Ventas', Tipo.dinero),
        const Columna('Ticket prom.', Tipo.dinero),
        const Columna('%', Tipo.porcentaje),
      ],
      [
        for (final k in claves) [k, n[k]!.round(), total[k]!, total[k]! / n[k]!, total[k]! / suma * 100],
      ],
    );
  }

  Tabla porEdad(Periodo p) =>
      _agrupar('Por rango de edad', 'Edad', p, (f) => f.cliente.rangoEdad, orden: ['16-24', '25-39', '40-59', '60+']);
  Tabla porGenero(Periodo p) =>
      _agrupar('Por género', 'Género', p, (f) => f.cliente.genero == 'F' ? 'Femenino' : 'Masculino');
  Tabla porTurno(Periodo p) => _agrupar(
    'Por horario',
    'Turno',
    p,
    (f) => f.hora < 12 ? 'Mañana (6-11 h)' : (f.hora < 18 ? 'Tarde (12-17 h)' : 'Noche (18-23 h)'),
    orden: ['Mañana (6-11 h)', 'Tarde (12-17 h)', 'Noche (18-23 h)'],
  );
  Tabla porPago(Periodo p) => _agrupar('Por método de pago', 'Método', p, (f) => f.metodoPago);
  Tabla porZona(Periodo p) => _agrupar('Por zona', 'Zona', p, (f) => f.cliente.zona);

  /// Número de facturas por hora del día (6 a 23).
  List<int> facturasPorHora(Periodo p) {
    final v = List.filled(18, 0);
    for (final f in facturasDe(p)) {
      v[f.hora - 6]++;
    }
    return v;
  }

  Tabla favoritaPorEdad(Periodo p) {
    final filas = <List<Object>>[];
    for (final rango in ['16-24', '25-39', '40-59', '60+']) {
      final lineas = facturasDe(p).where((f) => f.cliente.rangoEdad == rango).expand((f) => f.lineas);
      final cat = _sumar(lineas, (l) => l.producto.categoria, (l) => l.cantidad);
      final prod = _sumar(lineas, (l) => l.producto.nombre, (l) => l.cantidad);
      if (cat.isNotEmpty) filas.add([rango, _mayor(cat), _mayor(prod)]);
    }
    return Tabla('Preferencias por rango de edad', const [
      Columna('Edad'),
      Columna('Categoría favorita'),
      Columna('Producto favorito'),
    ], filas);
  }

  Tabla mejoresClientes(Periodo p, {int top = 10}) {
    final fs = facturasDe(p).toList();
    final gasto = _sumar(fs, (f) => f.cliente, (f) => f.total);
    final compras = _sumar(fs, (f) => f.cliente, (_) => 1);
    final orden = gasto.keys.toList()..sort((a, b) => gasto[b]!.compareTo(gasto[a]!));
    return Tabla(
      'Mejores clientes',
      const [
        Columna('Cliente'),
        Columna('Edad', Tipo.entero),
        Columna('Género'),
        Columna('Zona'),
        Columna('Compras', Tipo.entero),
        Columna('Gasto', Tipo.dinero),
      ],
      [
        for (final c in orden.take(top)) [c.nombre, c.edad, c.genero, c.zona, compras[c]!.round(), gasto[c]!],
      ],
    );
  }

  Tabla facturas(Periodo p) => Tabla(
    'Facturas',
    const [
      Columna('Factura', Tipo.entero),
      Columna('Fecha'),
      Columna('Hora'),
      Columna('Cliente'),
      Columna('Pago'),
      Columna('Artículos', Tipo.entero),
      Columna('Total', Tipo.dinero),
    ],
    [
      for (final f in facturasDe(p).toList().reversed)
        [
          f.id,
          '${f.fecha.year}-${f.fecha.month.toString().padLeft(2, '0')}-${f.fecha.day.toString().padLeft(2, '0')}',
          '${f.hora}:00',
          f.cliente.nombre,
          f.metodoPago,
          f.unidades,
          f.total,
        ],
    ],
  );

  Tabla proveedores(Periodo p) {
    final cs = db.compras.where((c) => p.incluye(c.fecha)).toList();
    final pedidos = _sumar(cs, (c) => c.proveedor, (_) => 1);
    final unidades = _sumar(cs, (c) => c.proveedor, (c) => c.cantidad);
    final costo = _sumar(cs, (c) => c.proveedor, (c) => c.costoTotal);
    final orden = costo.keys.toList()..sort((a, b) => costo[b]!.compareTo(costo[a]!));
    return Tabla(
      'Compras por proveedor',
      const [
        Columna('Proveedor'),
        Columna('Pedidos', Tipo.entero),
        Columna('Unidades', Tipo.entero),
        Columna('Costo', Tipo.dinero),
      ],
      [
        for (final k in orden) [k, pedidos[k]!.round(), unidades[k]!.round(), costo[k]!],
      ],
    );
  }

  /// Comprado vs vendido: ayuda a detectar falta o exceso de inventario.
  Tabla inventario(Periodo p) {
    final comprado = _sumar(db.compras.where((c) => p.incluye(c.fecha)), (c) => c.producto, (c) => c.cantidad);
    final vendido = _sumar(lineasDe(p), (l) => l.producto, (l) => l.cantidad);
    final filas = [
      for (final pr in db.productos)
        () {
          final c = (comprado[pr] ?? 0).round(), v = (vendido[pr] ?? 0).round();
          return <Object>[pr.nombre, c, v, v - c, v > c ? 'Comprar más' : (c > v ? 'Sobra inventario' : 'OK')];
        }(),
    ]..sort((a, b) => (b[3] as int).compareTo(a[3] as int));
    return Tabla('Comprado vs vendido', const [
      Columna('Producto'),
      Columna('Comprado', Tipo.entero),
      Columna('Vendido', Tipo.entero),
      Columna('Diferencia', Tipo.entero),
      Columna('Sugerencia'),
    ], filas);
  }

  /// Comparativa entre dos periodos con % de variación.
  Tabla comparar(Periodo a, Periodo b) {
    final ra = resumen(a), rb = resumen(b);
    double variacion(num x, num y) => x == 0 ? 0 : (y - x) / x * 100;
    List<Object> fila(String nombre, num x, num y, String Function(num) f) => [nombre, f(x), f(y), variacion(x, y)];
    String dinero(num v) => '\$${miles(v, 2)}';
    return Tabla(
      'Comparativa de periodos',
      [
        const Columna('Indicador'),
        Columna(a.descripcion, Tipo.entero),
        Columna(b.descripcion, Tipo.entero),
        const Columna('Variación', Tipo.variacion),
      ],
      [
        fila('Facturas', ra.facturas, rb.facturas, miles),
        fila('Unidades vendidas', ra.unidades, rb.unidades, miles),
        fila('Ventas', ra.ventas, rb.ventas, dinero),
        fila('Ganancia bruta', ra.ganancia, rb.ganancia, dinero),
        fila('Ticket promedio', ra.ticketPromedio, rb.ticketPromedio, dinero),
        fila('Compras a proveedores', ra.compras, rb.compras, dinero),
        ['Producto estrella', ra.productoEstrella, rb.productoEstrella, ''],
        ['Categoría líder', ra.categoriaLider, rb.categoriaLider, ''],
      ],
    );
  }
}
