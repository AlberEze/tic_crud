import 'dart:math';

import 'modelos.dart';

/// Banco de datos en memoria con datos de ejemplo de 2024 y 2025.
/// Usa una semilla fija: los datos son siempre los mismos.
class BancoDatos {
  final productos = <Producto>[];
  final clientes = <Cliente>[];
  final facturas = <Factura>[];
  final compras = <Compra>[];

  List<int> get anios => {for (final f in facturas) f.fecha.year}.toList()..sort();

  int get totalRegistros =>
      productos.length +
      clientes.length +
      facturas.length +
      compras.length +
      facturas.fold(0, (a, f) => a + f.lineas.length);

  BancoDatos.generar({int semilla = 7}) {
    final r = Random(semilla);

    const catalogo = [
      ('Coca-Cola 600ml', 'Bebidas', 18.0, 25.0),
      ('Agua 1L', 'Bebidas', 8.0, 15.0),
      ('Jugo de naranja', 'Bebidas', 15.0, 24.0),
      ('Bebida energética', 'Bebidas', 25.0, 38.0),
      ('Café americano', 'Café', 6.0, 22.0),
      ('Café capuchino', 'Café', 9.0, 30.0),
      ('Hot dog', 'Comida rápida', 12.0, 30.0),
      ('Sándwich de jamón', 'Comida rápida', 20.0, 42.0),
      ('Pizza (rebanada)', 'Comida rápida', 15.0, 35.0),
      ('Burrito', 'Comida rápida', 18.0, 40.0),
      ('Papas fritas', 'Snacks', 10.0, 18.0),
      ('Chocolate', 'Snacks', 9.0, 17.0),
      ('Galletas', 'Snacks', 8.0, 15.0),
      ('Cacahuates', 'Snacks', 7.0, 14.0),
      ('Helado paleta', 'Helados', 10.0, 20.0),
      ('Helado de vaso', 'Helados', 18.0, 35.0),
      ('Cerveza lata', 'Alcohol', 17.0, 28.0),
      ('Six pack cerveza', 'Alcohol', 90.0, 140.0),
      ('Cigarros cajetilla', 'Tabaco', 60.0, 80.0),
      ('Pan dulce', 'Panadería', 6.0, 14.0),
      ('Leche 1L', 'Abarrotes', 20.0, 28.0),
      ('Pan de caja', 'Abarrotes', 30.0, 45.0),
      ('Huevos 12 pzas', 'Abarrotes', 35.0, 52.0),
      ('Jabón de manos', 'Higiene', 12.0, 22.0),
      ('Papel higiénico 4 rollos', 'Higiene', 25.0, 40.0),
      ('Recarga celular', 'Servicios', 95.0, 100.0),
    ];
    for (final (i, p) in catalogo.indexed) {
      productos.add(Producto(i + 1, p.$1, p.$2, p.$3, p.$4));
    }

    const nombresF = [
      'Ana',
      'María',
      'Sofía',
      'Lucía',
      'Valeria',
      'Camila',
      'Fernanda',
      'Paola',
      'Daniela',
      'Gabriela',
    ];
    const nombresM = ['Luis', 'Carlos', 'Jorge', 'Pedro', 'Diego', 'Miguel', 'José', 'Andrés', 'Ricardo', 'Juan'];
    const apellidos = [
      'García',
      'López',
      'Martínez',
      'Pérez',
      'Gómez',
      'Sánchez',
      'Ramírez',
      'Torres',
      'Flores',
      'Díaz',
      'Cruz',
      'Reyes',
    ];
    const zonas = ['Centro', 'Norte', 'Sur', 'Este', 'Oeste'];

    T elegir<T>(List<T> items) => items[r.nextInt(items.length)];
    int entre(int a, int b) => a + r.nextInt(b - a + 1);

    // 150 clientes
    for (var i = 1; i <= 150; i++) {
      final genero = r.nextBool() ? 'M' : 'F';
      final nombre = '${elegir(genero == 'M' ? nombresM : nombresF)} ${elegir(apellidos)}';
      final edad = _ponderado(
        r,
        [
          entre(16, 24), entre(25, 39), entre(40, 59), entre(60, 80), //
        ],
        [35, 35, 20, 10],
      );
      clientes.add(Cliente(i, nombre, edad, genero, elegir(zonas)));
    }

    // Popularidad base: bebidas, café y comida rápida se venden más
    final pesos = [for (final _ in productos) entre(1, 4).toDouble()];
    for (final i in [0, 1, 4, 6, 10, 16]) {
      pesos[i] += 8;
    }
    // Preferencias según la edad del cliente
    const preferencias = {
      'joven': {'Snacks': 3, 'Alcohol': 2, 'Helados': 2, 'Servicios': 2},
      'adulto': {'Café': 3, 'Comida rápida': 2, 'Tabaco': 2},
      'mayor': {'Abarrotes': 4, 'Panadería': 4, 'Higiene': 3},
    };
    List<double> pesosCliente(Cliente c) {
      final grupo = c.edad < 25 ? 'joven' : (c.edad < 50 ? 'adulto' : 'mayor');
      return [for (final (i, p) in productos.indexed) pesos[i] * (preferencias[grupo]![p.categoria] ?? 1)];
    }

    final inicio = DateTime(2024, 1, 1);
    final dias = DateTime(2025, 12, 31).difference(inicio).inDays + 1;
    final horas = [for (var h = 6; h < 24; h++) h];
    const pesosHora = [4, 9, 9, 6, 4, 5, 8, 8, 5, 4, 5, 6, 7, 8, 7, 5, 4, 3];

    // 1,200 facturas con su detalle de venta
    for (var id = 1; id <= 1200; id++) {
      final fecha = inicio.add(Duration(days: r.nextInt(dias)));
      final cliente = elegir(clientes);
      final metodo = _ponderado(r, ['Efectivo', 'Tarjeta', 'Transferencia'], [50, 40, 10]);
      final pc = pesosCliente(cliente);
      final elegidos = <Producto>{for (var k = entre(1, 4); k > 0; k--) _ponderado(r, productos, pc)};
      final verano = fecha.month >= 5 && fecha.month <= 8;
      final lineas = [
        for (final p in elegidos)
          LineaVenta(p, entre(1, 3) + (verano && (p.categoria == 'Helados' || p.categoria == 'Bebidas') ? 2 : 0)),
      ];
      facturas.add(Factura(id, fecha, _ponderado(r, horas, pesosHora), cliente, metodo, lineas));
    }
    facturas.sort((a, b) => a.fecha.compareTo(b.fecha));

    // 300 compras a proveedores
    const proveedores = [
      'Distribuidora Central',
      'Bebidas del Norte',
      'Snacks SA',
      'Lácteos del Valle',
      'Mayorista Express',
    ];
    for (var id = 1; id <= 300; id++) {
      compras.add(
        Compra(id, inicio.add(Duration(days: r.nextInt(dias))), elegir(proveedores), elegir(productos), entre(5, 30)),
      );
    }
  }

  static T _ponderado<T>(Random r, List<T> items, List<num> pesos) {
    final total = pesos.fold<num>(0, (a, b) => a + b);
    var x = r.nextDouble() * total;
    for (var i = 0; i < items.length; i++) {
      x -= pesos[i];
      if (x < 0) return items[i];
    }
    return items.last;
  }
}
