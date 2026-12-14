import 'package:banco_datos/datos/consultas.dart';
import 'package:banco_datos/datos/generador.dart';
import 'package:banco_datos/datos/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final db = BancoDatos.generar();
  final c = Consultas(db);

  test('tiene más de 500 registros', () {
    expect(db.totalRegistros, greaterThan(500));
    expect(db.facturas.length, 1200);
  });

  test('filtro por año y mes', () {
    final todo = c.resumen(const Periodo());
    final a24 = c.resumen(const Periodo(2024));
    final a25 = c.resumen(const Periodo(2025));
    expect(a24.facturas + a25.facturas, todo.facturas);
    final meses = [for (var m = 1; m <= 12; m++) c.resumen(Periodo(2024, m)).facturas];
    expect(meses.reduce((a, b) => a + b), a24.facturas);
  });

  test('ranking ordenado', () {
    final t = c.productos(const Periodo(2025));
    final u = [for (final f in t.filas) f[3] as int];
    expect(u, [...u]..sort((a, b) => b.compareTo(a)));
    expect(t.filas.length, db.productos.length);
  });

  test('comparativa', () {
    final t = c.comparar(const Periodo(2024), const Periodo(2025));
    expect(t.filas.first[0], 'Facturas');
  });
}
