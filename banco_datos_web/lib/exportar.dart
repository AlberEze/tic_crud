import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:web/web.dart' as web;

import 'datos/tabla.dart';

/// Descarga un archivo en el navegador.
void descargar(Uint8List bytes, String nombre, String tipoMime) {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: tipoMime));
  final url = web.URL.createObjectURL(blob);
  final enlace = web.HTMLAnchorElement()
    ..href = url
    ..download = nombre;
  web.document.body!.append(enlace);
  enlace.click();
  enlace.remove();
  web.URL.revokeObjectURL(url);
}

String _celdaCsv(String v) => v.contains(RegExp(r'[",\n]')) ? '"${v.replaceAll('"', '""')}"' : v;

/// CSV con todas las tablas, separadas por una línea en blanco.
void exportarCsv(List<Tabla> tablas, String nombreArchivo, String subtitulo) {
  final sb = StringBuffer()
    ..writeln(_celdaCsv(subtitulo))
    ..writeln();
  for (final t in tablas) {
    if (tablas.length > 1) sb.writeln(_celdaCsv(t.titulo));
    sb.writeln(t.columnas.map((c) => _celdaCsv(c.nombre)).join(','));
    for (final f in t.filas) {
      sb.writeln([for (var i = 0; i < f.length; i++) _celdaCsv(formatearCsv(f[i], t.columnas[i].tipo))].join(','));
    }
    sb.writeln();
  }
  // BOM para que Excel reconozca los acentos
  descargar(
    Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(sb.toString())]),
    '$nombreArchivo.csv',
    'text/csv;charset=utf-8',
  );
}

Future<Uint8List> generarPdf(List<Tabla> tablas, String titulo, String subtitulo) {
  const verde = PdfColor.fromInt(0xFF00704A);
  final hoy = DateTime.now();
  final doc = pw.Document(title: titulo);
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      margin: const pw.EdgeInsets.all(36),
      header: (ctx) => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 8),
        margin: const pw.EdgeInsets.only(bottom: 12),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: verde, width: 2)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Banco de datos - Tienda de conveniencia',
              style: pw.TextStyle(color: verde, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text('${hoy.day}/${hoy.month}/${hoy.year}', style: const pw.TextStyle(color: PdfColors.grey700)),
          ],
        ),
      ),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Página ${ctx.pageNumber} de ${ctx.pagesCount}',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
        ),
      ),
      build: (ctx) => [
        pw.Text(titulo, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(subtitulo, style: const pw.TextStyle(color: PdfColors.grey700)),
        for (final t in tablas) ...[
          pw.SizedBox(height: 16),
          if (tablas.length > 1)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 6),
              child: pw.Text(t.titulo, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
            ),
          pw.TableHelper.fromTextArray(
            headers: [for (final c in t.columnas) c.nombre],
            data: [
              for (final f in t.filas) [for (var i = 0; i < f.length; i++) formatear(f[i], t.columnas[i].tipo)],
            ],
            headerStyle: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 10),
            headerDecoration: const pw.BoxDecoration(color: verde),
            cellStyle: const pw.TextStyle(fontSize: 9),
            oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
            border: null,
            cellAlignments: {
              for (var i = 0; i < t.columnas.length; i++)
                i: t.columnas[i].numerica ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
            },
          ),
        ],
      ],
    ),
  );
  return doc.save();
}

Future<void> exportarPdf(List<Tabla> tablas, String nombreArchivo, String titulo, String subtitulo) async {
  descargar(await generarPdf(tablas, titulo, subtitulo), '$nombreArchivo.pdf', 'application/pdf');
}
