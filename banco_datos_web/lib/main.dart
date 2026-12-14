import 'package:material_ui/material_ui.dart';

import 'datos/consultas.dart';
import 'datos/generador.dart';
import 'datos/modelos.dart';
import 'datos/tabla.dart';
import 'exportar.dart';
import 'paginas.dart';
import 'widgets.dart';

void main() => runApp(const App());

const colorMarca = Color(0xFF00805A);

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    final esquema = ColorScheme.fromSeed(seedColor: colorMarca, surface: Colors.white);
    return MaterialApp(
      title: 'Banco de datos · Tienda',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: esquema,
        scaffoldBackgroundColor: const Color(0xFFF5F7F6),
        cardTheme: CardThemeData(
          elevation: 0,
          margin: EdgeInsets.zero,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: esquema.outlineVariant.withValues(alpha: 0.6)),
          ),
        ),
      ),
      home: const Inicio(),
    );
  }
}

/// Cada sección del menú.
class Seccion {
  final String titulo;
  final IconData icono;
  final String descripcion;
  final bool conFiltro;
  final List<Tabla> Function(Periodo)? exportables;
  const Seccion(this.titulo, this.icono, this.descripcion, {this.conFiltro = true, this.exportables});
}

class Inicio extends StatefulWidget {
  const Inicio({super.key});

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  final db = BancoDatos.generar();
  late final c = Consultas(db);
  var periodo = const Periodo();
  var indice = 0;
  var masVendidos = true;

  late final secciones = [
    Seccion(
      'Resumen',
      Icons.dashboard_outlined,
      'Indicadores principales y ventas por mes',
      exportables: (p) => [c.tablaResumen(p), c.productos(p)],
    ),
    Seccion(
      'Productos',
      Icons.local_mall_outlined,
      'Cuáles se venden más y cuáles menos',
      exportables: (p) => [c.productos(p, masVendidos: masVendidos)],
    ),
    Seccion(
      'Categorías',
      Icons.category_outlined,
      'Participación de cada categoría en las ventas',
      exportables: (p) => [c.categorias(p)],
    ),
    Seccion(
      'Público objetivo',
      Icons.groups_outlined,
      'Quién compra, cuándo y cómo paga',
      exportables: (p) => tablasPublico(c, p),
    ),
    Seccion('Comparar', Icons.compare_arrows, 'Mes contra mes o año contra año', conFiltro: false),
    Seccion('Facturas', Icons.receipt_long_outlined, 'Detalle de facturación', exportables: (p) => [c.facturas(p)]),
    Seccion(
      'Inventario',
      Icons.inventory_outlined,
      'Compras a proveedores vs ventas',
      exportables: (p) => [c.proveedores(p), c.inventario(p)],
    ),
  ];

  Widget _contenido() => switch (indice) {
    0 => PaginaResumen(c, periodo),
    1 => PaginaProductos(c, periodo, masVendidos: masVendidos, alCambiar: (v) => setState(() => masVendidos = v)),
    2 => PaginaCategorias(c, periodo),
    3 => PaginaPublico(c, periodo),
    4 => PaginaComparar(c),
    5 => PaginaFacturas(c, periodo),
    _ => PaginaInventario(c, periodo),
  };

  void _exportar(bool pdf) {
    final s = secciones[indice];
    final tablas = s.exportables!(periodo);
    final archivo = '${s.titulo.toLowerCase().replaceAll(' ', '_')}_${periodo.sufijoArchivo}';
    final subtitulo = 'Periodo: ${periodo.descripcion}';
    if (pdf) {
      exportarPdf(tablas, archivo, s.titulo, subtitulo);
    } else {
      exportarCsv(tablas, archivo, '${s.titulo} - $subtitulo');
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Descargando $archivo.${pdf ? 'pdf' : 'csv'}'),
        behavior: SnackBarBehavior.floating,
        width: 360,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width >= 900;
    final s = secciones[indice];
    final tema = Theme.of(context);

    final menu = NavigationRail(
      extended: ancho,
      minExtendedWidth: 220,
      backgroundColor: Colors.white,
      selectedIndex: indice,
      onDestinationSelected: (i) {
        setState(() => indice = i);
        if (!ancho) Navigator.of(context).maybePop();
      },
      leading: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              backgroundColor: colorMarca,
              foregroundColor: Colors.white,
              child: const Icon(Icons.storefront),
            ),
            if (ancho) ...[
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Banco de datos', style: tema.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  Text('${miles(db.totalRegistros)} registros', style: tema.textTheme.bodySmall),
                ],
              ),
            ],
          ],
        ),
      ),
      destinations: [for (final x in secciones) NavigationRailDestination(icon: Icon(x.icono), label: Text(x.titulo))],
    );

    return Scaffold(
      appBar: ancho
          ? null
          : AppBar(title: const Text('Banco de datos'), backgroundColor: colorMarca, foregroundColor: Colors.white),
      drawer: ancho ? null : Drawer(child: SafeArea(child: menu)),
      body: Row(
        children: [
          if (ancho) ...[menu, const VerticalDivider(width: 1)],
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(s.titulo, style: tema.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                        Text(
                          s.conFiltro ? '${s.descripcion} · ${periodo.descripcion}' : s.descripcion,
                          style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                    if (s.conFiltro)
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FiltroPeriodo(
                            periodo: periodo,
                            anios: db.anios,
                            alCambiar: (p) => setState(() => periodo = p),
                          ),
                          BotonesExportar(alCsv: () => _exportar(false), alPdf: () => _exportar(true)),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                _contenido(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
