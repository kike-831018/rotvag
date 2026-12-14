//lib/features/technical_report/data/acta_pdf.dart

import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:rotvag/core/files/pdf_text.dart';

const actaDeclaration =
    'El propietario acepta los términos del servicio técnico y manifiesta conformidad con la intervención descrita.';

Future<Uint8List> buildActaPdf({
  required List<(String label, String value)> fields,
  required Uint8List signaturePng,
  required pw.Font regular,
  required pw.Font bold,
}) {
  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );
  final generated = DateFormat(
    'd/M/y, h:mm:ss a',
    'es_CO',
  ).format(DateTime.now().toUtc().subtract(const Duration(hours: 5)));
  final safe = [for (final (l, v) in fields) (latin1Safe(l), latin1Safe(v))];

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      margin: pw.EdgeInsets.all(12 * PdfPageFormat.mm),
      build: (_) => [
        pw.Header(
          level: 0,
          child: pw.Text(
            'Acta de intervención técnica',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
        ),
        for (final (label, value) in safe)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 4),
            child: pw.RichText(
              text: pw.TextSpan(
                children: [
                  pw.TextSpan(
                    text: '$label: ',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.TextSpan(text: value.isEmpty ? '-' : value),
                ],
              ),
            ),
          ),
        pw.SizedBox(height: 10),
        pw.Text(actaDeclaration),
        pw.Text('Generado: $generated'),
        pw.SizedBox(height: 10),
        pw.Text(
          'Firma del propietario',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 6),
        pw.Image(pw.MemoryImage(signaturePng), width: 220),
      ],
    ),
  );
  return doc.save();
}
