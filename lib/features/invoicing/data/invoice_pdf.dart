//lib/features/invoicing/data/invoice_pdf.dart

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/files/pdf_text.dart';
import 'invoice.dart';

final _navy = PdfColor.fromHex('#0b2749');
final _orange = PdfColor.fromHex('#ff8c00');
final _muted = PdfColor.fromHex('#5b6470');
final _ink = PdfColor.fromHex('#333333');
final _line = PdfColor.fromHex('#d9e0e8');
final _panel = PdfColor.fromHex('#f2f5f8');

String _t(Object? v) => latin1Safe('${v ?? ''}');

pw.TextStyle _s(double size, {bool bold = false, PdfColor? color}) =>
    pw.TextStyle(
      fontSize: size,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: color ?? _ink,
    );

String _sourceLabel(String s) => switch (s) {
  'service' => 'Servicio técnico',
  'store' => 'Venta de tienda',
  _ => 'Otro registro',
};

String _documentTypeLabel(String code) => switch (code) {
  '13' => 'Cédula de ciudadanía',
  '31' => 'NIT',
  '22' => 'Cédula de extranjería',
  '41' => 'Pasaporte',
  '42' => 'Documento extranjero',
  _ => code,
};

Future<Uint8List> buildInvoicePdf({
  required String id,
  required Invoice invoice,
  required String sourceType,
  required String paymentMethod,
  Uint8List? logo,
}) {
  final issuer = invoice.issuer;
  final dv = issuer?.verificationDigit ?? '';
  final nit = (issuer?.nit ?? '').isEmpty ? 'Pendiente' : issuer!.nit;
  final nitText = 'NIT: $nit${dv.isEmpty ? '' : '-$dv'}';
  final cufe = invoice.cufe.trim();
  final buyer = invoice.buyer;

  pw.Widget section(String title) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 12, bottom: 4),
    child: pw.Text(
      title.toUpperCase(),
      style: _s(10, bold: true, color: _navy),
    ),
  );

  pw.Widget header() => pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      if (logo != null)
        pw.Padding(
          padding: const pw.EdgeInsets.only(right: 14),
          child: pw.Image(
            pw.MemoryImage(logo),
            width: 76,
            height: 76,
            fit: pw.BoxFit.contain,
          ),
        ),
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              _t(
                (issuer?.legalName ?? '').isEmpty
                    ? 'RESPONSABLE DE LA EMPRESA'
                    : issuer!.legalName,
              ),
              style: _s(12, bold: true, color: _navy),
            ),
            pw.SizedBox(height: 4),
            pw.Text(_t(nitText), style: _s(8)),
            if ((issuer?.address ?? '').isNotEmpty)
              pw.Text(_t(issuer!.address), style: _s(8)),
            if ((issuer?.email ?? '').isNotEmpty)
              pw.Text('Correo: ${_t(issuer!.email)}', style: _s(8)),
            if ((issuer?.phone ?? '').isNotEmpty)
              pw.Text('Teléfono: ${_t(issuer!.phone)}', style: _s(8)),
          ],
        ),
      ),
      pw.SizedBox(
        width: 190,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'FACTURA',
              style: _s(12, bold: true, color: _orange),
            ),
            pw.SizedBox(height: 8),
            pw.Text(
              'Referencia interna',
              style: _s(8, bold: true, color: _navy),
            ),
            pw.Text(_t(id), style: _s(7)),
            pw.SizedBox(height: 6),
            pw.Text(
              'Fecha de expedición',
              style: _s(8, bold: true, color: _navy),
            ),
            pw.Text(_t(invoice.issueDate), style: _s(8)),
            pw.SizedBox(height: 4),
            pw.Text(
              'Hora local (Colombia)',
              style: _s(8, bold: true, color: _navy),
            ),
            pw.Text(_t(invoice.colombiaLocalTime), style: _s(8)),
          ],
        ),
      ),
    ],
  );

  pw.Widget cell(
    String text, {
    bool right = false,
    bool bold = false,
    PdfColor? color,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 7),
    child: pw.Text(
      text,
      textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
      style: _s(8, bold: bold, color: color),
    ),
  );

  pw.Widget itemsTable() => pw.Table(
    columnWidths: {
      0: pw.FlexColumnWidth(4),
      1: pw.FixedColumnWidth(44),
      2: pw.FixedColumnWidth(78),
      3: pw.FixedColumnWidth(78),
      4: pw.FixedColumnWidth(84),
    },
    border: pw.TableBorder(
      horizontalInside: pw.BorderSide(color: _line, width: 0.6),
      bottom: pw.BorderSide(color: _line, width: 0.6),
    ),
    children: [
      pw.TableRow(
        repeat: true,
        decoration: pw.BoxDecoration(color: _navy),
        children: [
          cell('Concepto', bold: true, color: PdfColors.white),
          cell('Cant.', right: true, bold: true, color: PdfColors.white),
          cell('Vr. unitario', right: true, bold: true, color: PdfColors.white),
          cell('Impuesto', right: true, bold: true, color: PdfColors.white),
          cell('Total', right: true, bold: true, color: PdfColors.white),
        ],
      ),
      for (final i in invoice.items)
        pw.TableRow(
          children: [
            cell(_t(i.description)),
            cell(_t(displayQuantity(i.quantity)), right: true),
            cell(_t(i.unitPrice), right: true),
            cell(
              i.taxes.isEmpty
                  ? 'No aplica'
                  : _t(i.taxes.map((t) => '${t.code} ${t.rate}%').join(', ')),
              right: true,
            ),
            cell(_t(i.total), right: true, bold: true),
          ],
        ),
    ],
  );

  pw.Widget totalRow(String label, String value, {bool strong = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              label,
              style: _s(
                strong ? 11 : 9,
                bold: strong,
                color: strong ? _navy : _ink,
              ),
            ),
            pw.Text(
              'COP ${_t(value)}',
              style: _s(
                strong ? 11 : 9,
                bold: strong,
                color: strong ? _navy : _ink,
              ),
            ),
          ],
        ),
      );

  pw.Widget totals() => pw.Align(
    alignment: pw.Alignment.centerRight,
    child: pw.SizedBox(
      width: 250,
      child: pw.Column(
        children: [
          totalRow('Subtotal', invoice.totals.subtotal),
          totalRow('Descuentos', invoice.totals.discounts),
          totalRow('Impuestos', invoice.totals.taxTotal),
          pw.SizedBox(height: 4),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: pw.BoxDecoration(
              color: _panel,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: totalRow('TOTAL', invoice.totals.payable, strong: true),
          ),
        ],
      ),
    ),
  );

  final doc = pw.Document(
    title: 'Factura $id',
    author: 'Rotundos Vagabundos',
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      margin: const pw.EdgeInsets.all(42),
      build: (_) => [
        header(),
        pw.SizedBox(height: 10),
        pw.Divider(color: _orange, thickness: 1.5),
        section('Datos del comprador'),
        pw.Text(_t(buyer.name), style: _s(9, bold: true)),
        pw.Text(
          'Documento: ${_documentTypeLabel(buyer.documentType)} ${_t(buyer.documentNumber)}',
          style: _s(8, color: _muted),
        ),
        if (buyer.email.isNotEmpty)
          pw.Text('Correo: ${_t(buyer.email)}', style: _s(8, color: _muted)),
        if (buyer.address.isNotEmpty)
          pw.Text(
            'Dirección: ${_t(buyer.address)}',
            style: _s(8, color: _muted),
          ),
        section('Detalle de venta'),
        itemsTable(),
        pw.SizedBox(height: 14),
        totals(),
        pw.SizedBox(height: 16),
        pw.Text(
          'Origen: ${_sourceLabel(sourceType)}    Pago: ${_t(paymentMethod)}',
          style: _s(8, color: _muted),
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          'Factura válida para efectos fiscales. La referencia mostrada no es numeración autorizada ni corresponde a un CUFE.',
          style: _s(8, bold: true, color: _muted),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'CUFE: ${cufe.isEmpty ? 'Pendiente de validación DIAN' : _t(cufe)}',
          style: _s(7, color: _muted),
        ),
      ],
    ),
  );
  return doc.save();
}
