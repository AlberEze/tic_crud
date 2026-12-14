import 'package:material_ui/material_ui.dart';

import 'datos/modelos.dart';
import 'datos/tabla.dart';

/// Colores para gráficas.
const paleta = [
  Color(0xFF00805A),
  Color(0xFFF28C28),
  Color(0xFFD7263D),
  Color(0xFF2E86AB),
  Color(0xFF8E6C8A),
  Color(0xFFF2C14E),
  Color(0xFF3BB273),
  Color(0xFF5C6B73),
  Color(0xFFE15A97),
  Color(0xFF7768AE),
  Color(0xFF1B998B),
];

/// Selector de año y mes.
class FiltroPeriodo extends StatelessWidget {
  final Periodo periodo;
  final List<int> anios;
  final ValueChanged<Periodo> alCambiar;
  final String? etiqueta;
  const FiltroPeriodo({super.key, required this.periodo, required this.anios, required this.alCambiar, this.etiqueta});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (etiqueta != null) Text(etiqueta!, style: Theme.of(context).textTheme.titleSmall),
        _Selector<int?>(
          icono: Icons.calendar_today_outlined,
          valor: periodo.anio,
          opciones: {null: 'Todos los años', for (final a in anios) a: '$a'},
          alCambiar: (a) => alCambiar(Periodo(a, periodo.mes)),
        ),
        _Selector<int?>(
          icono: Icons.event_note_outlined,
          valor: periodo.mes,
          opciones: {null: 'Todos los meses', for (var m = 1; m <= 12; m++) m: meses[m - 1]},
          alCambiar: (m) => alCambiar(Periodo(periodo.anio, m)),
        ),
      ],
    );
  }
}

class _Selector<T> extends StatelessWidget {
  final IconData icono;
  final T valor;
  final Map<T, String> opciones;
  final ValueChanged<T> alCambiar;
  const _Selector({required this.icono, required this.valor, required this.opciones, required this.alCambiar});

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: esquema.surface,
        border: Border.all(color: esquema.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 18, color: esquema.primary),
          const SizedBox(width: 8),
          DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: valor,
              borderRadius: BorderRadius.circular(10),
              items: [for (final e in opciones.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
              onChanged: (v) => alCambiar(v as T),
            ),
          ),
        ],
      ),
    );
  }
}

/// Botones de descarga CSV y PDF.
class BotonesExportar extends StatelessWidget {
  final VoidCallback alCsv;
  final VoidCallback alPdf;
  const BotonesExportar({super.key, required this.alCsv, required this.alPdf});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      OutlinedButton.icon(onPressed: alCsv, icon: const Icon(Icons.table_view_outlined), label: const Text('CSV')),
      FilledButton.icon(onPressed: alPdf, icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('PDF')),
    ],
  );
}

/// Tarjeta con borde suave y título opcional.
class Tarjeta extends StatelessWidget {
  final String? titulo;
  final Widget child;
  final Widget? accion;
  const Tarjeta({super.key, this.titulo, required this.child, this.accion});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (titulo != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      titulo!,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  ?accion,
                ],
              ),
              const SizedBox(height: 12),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// Indicador clave (KPI).
class Indicador extends StatelessWidget {
  final String titulo;
  final String valor;
  final IconData icono;
  final Color? color;
  final double ancho;
  const Indicador({
    super.key,
    required this.titulo,
    required this.valor,
    required this.icono,
    this.color,
    this.ancho = 230,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = color ?? tema.colorScheme.primary;
    return SizedBox(
      width: ancho,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              if (ancho >= 200) ...[
                CircleAvatar(backgroundColor: c.withValues(alpha: 0.12), foregroundColor: c, child: Icon(icono)),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 2),
                    Text(
                      valor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tabla ordenable: clic en el encabezado de una columna para ordenar.
/// Con muchas filas se pagina automáticamente.
class TablaView extends StatefulWidget {
  final Tabla tabla;
  final int filasPorPagina;
  const TablaView(this.tabla, {super.key, this.filasPorPagina = 15});

  @override
  State<TablaView> createState() => _TablaViewState();
}

class _TablaViewState extends State<TablaView> {
  int? _columna;
  bool _asc = true;

  @override
  void didUpdateWidget(TablaView old) {
    super.didUpdateWidget(old);
    if (old.tabla.titulo != widget.tabla.titulo) _columna = null;
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tabla;
    final filas = t.filas.toList();
    if (_columna != null) {
      filas.sort((a, b) => _asc ? comparar(a[_columna!], b[_columna!]) : comparar(b[_columna!], a[_columna!]));
    }
    final columnas = [
      for (final (i, c) in t.columnas.indexed)
        DataColumn(
          label: Text(c.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
          numeric: c.numerica,
          onSort: (_, _) => setState(() {
            _asc = _columna == i ? !_asc : !c.numerica; // números: mayor a menor primero
            _columna = i;
          }),
        ),
    ];

    if (filas.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('Sin datos para este periodo')),
      );
    }
    if (filas.length > widget.filasPorPagina) {
      return PaginatedDataTable(
        columns: columnas,
        source: _Fuente(filas, t, context),
        rowsPerPage: widget.filasPorPagina,
        sortColumnIndex: _columna,
        sortAscending: _asc,
        showFirstLastButtons: true,
        columnSpacing: 24,
        horizontalMargin: 16,
        headingRowHeight: 44,
        dataRowMinHeight: 38,
        dataRowMaxHeight: 38,
      );
    }
    return LayoutBuilder(
      builder: (context, limites) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: limites.maxWidth),
          child: DataTable(
            columnSpacing: 24,
            horizontalMargin: 16,
            columns: columnas,
            rows: [for (final f in filas) _fila(f, t, context)],
            sortColumnIndex: _columna,
            sortAscending: _asc,
            headingRowHeight: 44,
            dataRowMinHeight: 38,
            dataRowMaxHeight: 38,
            headingRowColor: WidgetStatePropertyAll(Theme.of(context).colorScheme.surfaceContainerHighest),
          ),
        ),
      ),
    );
  }
}

DataRow _fila(List<Object> f, Tabla t, BuildContext context) =>
    DataRow(cells: [for (var i = 0; i < f.length; i++) DataCell(_celda(f[i], t.columnas[i].tipo, context))]);

Widget _celda(Object v, Tipo tipo, BuildContext context) {
  final texto = formatear(v, tipo);
  if (tipo == Tipo.variacion && v is num && v != 0) {
    final c = v > 0 ? const Color(0xFF1E8E3E) : const Color(0xFFD93025);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(v > 0 ? Icons.arrow_upward : Icons.arrow_downward, size: 14, color: c),
        Text(
          texto,
          style: TextStyle(color: c, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
  if (v == 'Comprar más' || v == 'Sobra inventario') {
    final c = v == 'Comprar más' ? const Color(0xFFF28C28) : const Color(0xFF2E86AB);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(
        texto,
        style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }
  return Text(texto);
}

class _Fuente extends DataTableSource {
  final List<List<Object>> filas;
  final Tabla tabla;
  final BuildContext context;
  _Fuente(this.filas, this.tabla, this.context);

  @override
  DataRow? getRow(int index) => index < filas.length ? _fila(filas[index], tabla, context) : null;
  @override
  int get rowCount => filas.length;
  @override
  bool get isRowCountApproximate => false;
  @override
  int get selectedRowCount => 0;
}
