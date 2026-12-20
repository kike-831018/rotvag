//lib/features/technical_report/data/acta_pdf.dart

import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:rotvag/core/files/pdf_text.dart';

final _navy = PdfColor.fromHex('#0b2749');
final _orange = PdfColor.fromHex('#ff8c00');
final _muted = PdfColor.fromHex('#5b6470');
final _line = PdfColor.fromHex('#d9e0e8');
final _panel = PdfColor.fromHex('#f2f5f8');

const actaDeclaration =
    'El propietario acepta los términos del servicio técnico y manifiesta conformidad con la intervención descrita.';

Future<Uint8List> buildActaPdf({
  required List<(String label, String value)> fields,
  required Uint8List signaturePng,
  required pw.Font regular,
  required pw.Font bold,
  Uint8List? logo,
}) {
  final doc = pw.Document(
    title: 'Acta de inventario e intervención',
    author: 'Rotundos Vagabundos',
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );
  final generated = DateFormat(
    'd/M/y, h:mm:ss a',
    'es_CO',
  ).format(DateTime.now().toUtc().subtract(const Duration(hours: 5)));
  final safe = [for (final (l, v) in fields) (latin1Safe(l), latin1Safe(v))];
  pw.Widget cell(String text, {bool heading = false}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
    child: pw.Text(text, style: pw.TextStyle(
      fontSize: 9,
      fontWeight: heading ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: heading ? PdfColors.white : PdfColor.fromHex('#333333'),
    )),
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      margin: pw.EdgeInsets.all(12 * PdfPageFormat.mm),
      build: (_) => [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            if (logo != null) pw.Padding(
              padding: const pw.EdgeInsets.only(right: 12),
              child: pw.Image(pw.MemoryImage(logo), width: 62, height: 62, fit: pw.BoxFit.contain),
            ),
            pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('ROTUNDOS VAGABUNDOS', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _navy)),
              pw.SizedBox(height: 4),
              pw.Text('ACTA DE INVENTARIO E INTERVENCIÓN TÉCNICA', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _orange)),
              pw.SizedBox(height: 4),
              pw.Text('Generado: $generated', style: pw.TextStyle(fontSize: 8, color: _muted)),
            ])),
          ],
        ),
        pw.SizedBox(height: 14),
        pw.Table(
          border: pw.TableBorder(
            horizontalInside: pw.BorderSide(color: _line, width: 0.6),
            bottom: pw.BorderSide(color: _line, width: 0.6),
          ),
          columnWidths: {0: const pw.FixedColumnWidth(150), 1: const pw.FlexColumnWidth()},
          children: [
            pw.TableRow(decoration: pw.BoxDecoration(color: _navy), children: [cell('DATO', heading: true), cell('DETALLE', heading: true)]),
            for (final (label, value) in safe)
              pw.TableRow(children: [
                pw.Container(color: _panel, child: cell(label, heading: true)),
                cell(value.isEmpty ? '-' : value),
              ]),
          ],
        ),
        pw.SizedBox(height: 14),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(color: _panel, border: pw.Border(left: pw.BorderSide(color: _orange, width: 3))),
          child: pw.Text(actaDeclaration, style: const pw.TextStyle(fontSize: 9)),
        ),
        pw.SizedBox(height: 16),
        pw.Text(
          'Firma del propietario',
          style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _navy),
        ),
        pw.SizedBox(height: 6),
        pw.Container(
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(border: pw.Border.all(color: _line)),
          child: pw.Image(pw.MemoryImage(signaturePng), width: 220, height: 90, fit: pw.BoxFit.contain),
        ),
        pw.SizedBox(height: 12),
        pw.Divider(color: _line),
        pw.Text('Documento generado por el sistema de Rotundos Vagabundos.', style: pw.TextStyle(fontSize: 7, color: _muted)),
      ],
    ),
  );
  return doc.save();
}
