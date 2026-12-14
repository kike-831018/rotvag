//lib/core/files/pdf_fonts.dart

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

Future<({pw.Font regular, pw.Font bold})> loadPdfFonts() async => (
  regular: pw.Font.ttf(
    await rootBundle.load('assets/fonts/helvetica.ttf'),
  ),
  bold: pw.Font.ttf(await rootBundle.load('assets/fonts/helvetica-bold.ttf')),
);
