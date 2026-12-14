//lib/features/legal/data/contract_pdf.dart

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:rotvag/core/files/pdf_text.dart';

import '../../../shared/markdown/mini_markdown.dart';

pw.Widget _rich(String text) => pw.RichText(
  text: pw.TextSpan(
    children: [
      for (final (t, bold) in parseInline(text))
        pw.TextSpan(
          text: t,
          style: bold ? pw.TextStyle(fontWeight: pw.FontWeight.bold) : null,
        ),
    ],
  ),
);

pw.Widget _block(MdBlock b) => switch (b.kind) {
  MdKind.h1 => pw.Header(
    level: 0,
    child: pw.Text(
      b.text,
      style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
    ),
  ),
  MdKind.h2 => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 10, bottom: 4),
    child: pw.Text(
      b.text,
      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
    ),
  ),
  MdKind.h3 => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 6, bottom: 2),
    child: pw.Text(b.text, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
  ),
  MdKind.bullet => pw.Padding(
    padding: const pw.EdgeInsets.only(left: 12, bottom: 2),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 4, right: 6),
          child: pw.Container(
            width: 3,
            height: 3,
            decoration: const pw.BoxDecoration(
              color: PdfColors.black,
              shape: pw.BoxShape.circle,
            ),
          ),
        ),
        pw.Expanded(child: _rich(b.text)),
      ],
    ),
  ),
  MdKind.paragraph => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 4),
    child: _rich(b.text),
  ),
};

Future<Uint8List> buildContractPdf({
  required List<MdBlock> blocks,
  required String nombre,
  required String cedula,
  required String empresa,
  required Uint8List signaturePng,
  required pw.Font regular,
  required pw.Font bold,
}) {
  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      margin: pw.EdgeInsets.all(0.4 * PdfPageFormat.inch),
      build: (_) => [
        for (final b in blocks) _block(MdBlock(b.kind, latin1Safe(b.text))),
        pw.SizedBox(height: 16),
        pw.Text('Nombre: ${latin1Safe(nombre)}'),
        pw.Text('Cédula: ${latin1Safe(cedula)}'),
        pw.Text('Empresa: ${latin1Safe(empresa)}'),
        pw.SizedBox(height: 8),
        pw.Text(
          'Firma del cliente',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        pw.Image(pw.MemoryImage(signaturePng), width: 200),
      ],
    ),
  );
  return doc.save();
}
