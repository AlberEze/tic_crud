import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import 'datos/consultas.dart';
import 'datos/modelos.dart';
import 'datos/tabla.dart';
import 'exportar.dart';
import 'widgets.dart';

/// Diseño adaptable: dos columnas en pantallas anchas, una en móviles.
Widget dosColumnas(List<Widget> hijos, {double minimo = 460}) => LayoutBuilder(
  builder: (context, c) {
    final cols = c.maxWidth >= minimo * 2 ? 2 : 1;
    final ancho = (c.maxWidth - 16 * (cols - 1)) / cols;
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [for (final h in hijos) SizedBox(width: ancho, child: h)],
    );
  },
);

// ---------------------------------------------------------------- Resumen

class PaginaResumen extends StatelessWidget {
  final Consultas c;
  final Periodo p;
  const PaginaResumen(this.c, this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    final r = c.resumen(p);
    final esquema = Theme.of(context).colorScheme;
    final anios = p.anio != null ? [p.anio!] : c.db.anios;
    final series = {for (final a in anios) a: c.ventasPorMes(a)};
    final maximo = series.values.expand((v) => v).fold(0.0, (a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, lim) {
            final cols = lim.maxWidth < 600 ? 2 : (lim.maxWidth / 230).floor().clamp(2, 6);
            final ancho = (lim.maxWidth - 8 * (cols - 1)) / cols;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (t, v, ic, col) in [
                  ('Ventas', '\$${miles(r.ventas)}', Icons.payments_outlined, null),
                  ('Ganancia bruta', '\$${miles(r.ganancia)}', Icons.trending_up, paleta[6]),
                  ('Facturas', miles(r.facturas), Icons.receipt_long_outlined, paleta[3]),
                  ('Ticket promedio', '\$${miles(r.ticketPromedio, 2)}', Icons.shopping_basket_outlined, paleta[1]),
                  ('Unidades vendidas', miles(r.unidades), Icons.inventory_2_outlined, paleta[4]),
                  ('Compras a proveedores', '\$${miles(r.compras)}', Icons.local_shipping_outlined, paleta[2]),
                ])
                  Indicador(titulo: t, valor: v, icono: ic, color: col, ancho: ancho),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Tarjeta(
          titulo: 'Ventas por mes',
          accion: Wrap(
            spacing: 12,
            children: [
              for (final (i, a) in anios.indexed)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(radius: 5, backgroundColor: paleta[i]),
                    const SizedBox(width: 4),
                    Text('$a'),
                  ],
                ),
            ],
          ),
          child: SizedBox(
            height: 280,
            child: BarChart(
              BarChartData(
                maxY: maximo * 1.1,
                gridData: FlGridData(
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(color: esquema.outlineVariant, strokeWidth: 0.6),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      maxIncluded: false,
                      getTitlesWidget: (v, meta) => Text('\$${abreviado(v)}', style: const TextStyle(fontSize: 11)),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, meta) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(mesesCortos[v.toInt() - 1], style: const TextStyle(fontSize: 11)),
                      ),
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (grupo, _, barra, i) => BarTooltipItem(
                      '${mesesCortos[grupo.x - 1]} ${anios[i]}\n\$${miles(barra.toY, 2)}',
                      const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                barGroups: [
                  for (var m = 1; m <= 12; m++)
                    BarChartGroupData(
                      x: m,
                      barsSpace: 3,
                      barRods: [
                        for (final (i, a) in anios.indexed)
                          BarChartRodData(
                            toY: series[a]![m - 1],
                            width: anios.length > 1 ? 9 : 16,
                            color: paleta[i].withValues(alpha: p.mes == null || p.mes == m ? 1 : 0.3),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        dosColumnas([
          Tarjeta(titulo: 'Top 5 productos', child: TablaView(_top(c.productos(p), 5))),
          Tarjeta(
            titulo: 'Top 5 productos con menos ventas',
            child: TablaView(_top(c.productos(p, masVendidos: false), 5)),
          ),
        ]),
      ],
    );
  }

  Tabla _top(Tabla t, int n) => Tabla(
    t.titulo,
    [t.columnas[1], t.columnas[3], t.columnas[4]],
    [
      for (final f in t.filas.take(n)) [f[1], f[3], f[4]],
    ],
  );
}

// ---------------------------------------------------------------- Productos

class PaginaProductos extends StatelessWidget {
  final Consultas c;
  final Periodo p;
  final bool masVendidos;
  final ValueChanged<bool> alCambiar;
  const PaginaProductos(this.c, this.p, {super.key, required this.masVendidos, required this.alCambiar});

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      titulo: 'Ranking de productos',
      accion: SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: true, label: Text('Más vendidos'), icon: Icon(Icons.arrow_upward)),
          ButtonSegment(value: false, label: Text('Menos vendidos'), icon: Icon(Icons.arrow_downward)),
        ],
        selected: {masVendidos},
        onSelectionChanged: (s) => alCambiar(s.first),
      ),
      child: TablaView(c.productos(p, masVendidos: masVendidos), filasPorPagina: 26),
    );
  }
}

// ---------------------------------------------------------------- Categorías

class PaginaCategorias extends StatelessWidget {
  final Consultas c;
  final Periodo p;
  const PaginaCategorias(this.c, this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = c.categorias(p);
    return dosColumnas([
      Tarjeta(
        titulo: 'Participación en ventas',
        child: Column(
          children: [
            SizedBox(
              height: 280,
              child: PieChart(
                PieChartData(
                  centerSpaceRadius: 55,
                  sectionsSpace: 2,
                  sections: [
                    for (final (i, f) in t.filas.indexed)
                      PieChartSectionData(
                        value: f[2] as double,
                        color: paleta[i % paleta.length],
                        radius: 70,
                        title: (f[3] as double) >= 5 ? '${(f[3] as double).toStringAsFixed(0)}%' : '',
                        titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                for (final (i, f) in t.filas.indexed)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(radius: 5, backgroundColor: paleta[i % paleta.length]),
                      const SizedBox(width: 4),
                      Text(f[0] as String, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
      Tarjeta(titulo: 'Detalle por categoría', child: TablaView(t)),
    ]);
  }
}

// ---------------------------------------------------------------- Público objetivo

class PaginaPublico extends StatelessWidget {
  final Consultas c;
  final Periodo p;
  const PaginaPublico(this.c, this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    final horas = c.facturasPorHora(p);
    final maximo = horas.fold(0, (a, b) => a > b ? a : b);
    final esquema = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Tarjeta(
          titulo: 'Afluencia por hora del día',
          child: SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                maxY: maximo * 1.15 + 1,
                gridData: FlGridData(
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(color: esquema.outlineVariant, strokeWidth: 0.6),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      maxIncluded: false,
                      getTitlesWidget: (v, meta) => Text('${v.toInt()}', style: const TextStyle(fontSize: 11)),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, meta) => Text('${v.toInt()}h', style: const TextStyle(fontSize: 11)),
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (g, _, barra, _) => BarTooltipItem(
                      '${g.x}:00 h\n${barra.toY.toInt()} compras',
                      const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < horas.length; i++)
                    BarChartGroupData(
                      x: i + 6,
                      barRods: [
                        BarChartRodData(
                          toY: horas[i].toDouble(),
                          width: 14,
                          color: horas[i] == maximo ? paleta[1] : paleta[0],
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        dosColumnas([for (final t in tablasPublico(c, p)) Tarjeta(titulo: t.titulo, child: TablaView(t))]),
      ],
    );
  }
}

List<Tabla> tablasPublico(Consultas c, Periodo p) => [
  c.porEdad(p),
  c.porGenero(p),
  c.porTurno(p),
  c.porPago(p),
  c.porZona(p),
  c.favoritaPorEdad(p),
  c.mejoresClientes(p),
];

// ---------------------------------------------------------------- Comparar

class PaginaComparar extends StatefulWidget {
  final Consultas c;
  const PaginaComparar(this.c, {super.key});

  @override
  State<PaginaComparar> createState() => _PaginaCompararState();
}

class _PaginaCompararState extends State<PaginaComparar> {
  Periodo a = const Periodo(2024);
  Periodo b = const Periodo(2025);

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final t = c.comparar(a, b);
    final va = c.ventasPorMesDe(a), vb = c.ventasPorMesDe(b);
    final ca = c.categorias(a), cb = c.categorias(b);
    final ingresosB = {for (final f in cb.filas) f[0]: f[2] as double};
    final porCategoria = Tabla(
      'Ventas por categoría',
      [
        const Columna('Categoría'),
        Columna(a.descripcion, Tipo.dinero),
        Columna(b.descripcion, Tipo.dinero),
        const Columna('Variación', Tipo.variacion),
      ],
      [
        for (final f in ca.filas)
          () {
            final x = f[2] as double, y = ingresosB[f[0]] ?? 0.0;
            return <Object>[f[0], x, y, x == 0 ? 0.0 : (y - x) / x * 100];
          }(),
      ],
    );
    final titulo = '${a.descripcion} vs ${b.descripcion}';
    final archivo = 'comparativa_${a.sufijoArchivo}_vs_${b.sufijoArchivo}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Tarjeta(
          child: Wrap(
            spacing: 24,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FiltroPeriodo(
                etiqueta: 'Periodo A',
                periodo: a,
                anios: c.db.anios,
                alCambiar: (x) => setState(() => a = x),
              ),
              FiltroPeriodo(
                etiqueta: 'Periodo B',
                periodo: b,
                anios: c.db.anios,
                alCambiar: (x) => setState(() => b = x),
              ),
              BotonesExportar(
                alCsv: () => exportarCsv([t, porCategoria], archivo, 'Comparativa: $titulo'),
                alPdf: () => exportarPdf([t, porCategoria], archivo, 'Comparativa de periodos', titulo),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        dosColumnas([
          Tarjeta(titulo: 'Indicadores', child: TablaView(t)),
          Tarjeta(
            titulo: 'Ventas por mes',
            accion: Wrap(
              spacing: 12,
              children: [
                for (var i = 0; i < 2; i++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(radius: 5, backgroundColor: paleta[i]),
                      const SizedBox(width: 4),
                      Text(i == 0 ? 'A' : 'B'),
                    ],
                  ),
              ],
            ),
            child: SizedBox(height: 300, child: _lineas(context, va, vb)),
          ),
        ]),
        const SizedBox(height: 16),
        Tarjeta(titulo: 'Ventas por categoría', child: TablaView(porCategoria)),
      ],
    );
  }

  Widget _lineas(BuildContext context, List<double> va, List<double> vb) {
    LineChartBarData serie(List<double> v, Color color) => LineChartBarData(
      spots: [for (var i = 0; i < 12; i++) FlSpot(i + 1.0, v[i])],
      color: color,
      barWidth: 3,
      isCurved: true,
      preventCurveOverShooting: true,
      dotData: const FlDotData(show: true),
      belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.08)),
    );
    return LineChart(
      LineChartData(
        minX: 1,
        maxX: 12,
        minY: 0,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: Theme.of(context).colorScheme.outlineVariant, strokeWidth: 0.6),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              maxIncluded: false,
              getTitlesWidget: (v, meta) => Text('\$${abreviado(v)}', style: const TextStyle(fontSize: 11)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              getTitlesWidget: (v, meta) => Text(mesesCortos[v.toInt() - 1], style: const TextStyle(fontSize: 11)),
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (puntos) => [
              for (final s in puntos)
                LineTooltipItem(
                  '${s.barIndex == 0 ? 'A' : 'B'}: \$${miles(s.y)}',
                  TextStyle(color: s.bar.color, fontWeight: FontWeight.w600),
                ),
            ],
          ),
        ),
        lineBarsData: [serie(va, paleta[0]), serie(vb, paleta[1])],
      ),
    );
  }
}

extension on Consultas {
  /// Ventas por mes dentro de un periodo (los 12 meses; si hay mes, solo ese tiene valor).
  List<double> ventasPorMesDe(Periodo p) {
    final v = List.filled(12, 0.0);
    for (final f in facturasDe(p)) {
      v[f.fecha.month - 1] += f.total;
    }
    return v;
  }
}

// ---------------------------------------------------------------- Facturas

class PaginaFacturas extends StatelessWidget {
  final Consultas c;
  final Periodo p;
  const PaginaFacturas(this.c, this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = c.facturas(p);
    return Tarjeta(titulo: '${miles(t.filas.length)} facturas', child: TablaView(t, filasPorPagina: 20));
  }
}

// ---------------------------------------------------------------- Inventario

class PaginaInventario extends StatelessWidget {
  final Consultas c;
  final Periodo p;
  const PaginaInventario(this.c, this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Tarjeta(titulo: 'Compras por proveedor', child: TablaView(c.proveedores(p))),
        const SizedBox(height: 16),
        Tarjeta(titulo: 'Comprado vs vendido', child: TablaView(c.inventario(p), filasPorPagina: 26)),
      ],
    );
  }
}
