//lib/core/files/pdf_fonts.dart

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

Future<({pw.Font regular, pw.Font bold})> loadPdfFonts() async {
  final regular = pw.Font.ttf(
    await rootBundle.load('assets/fonts/helvetica.ttf'),
  );
  // El proyecto solo incluye Helvetica regular; usarla como respaldo evita
  // que la generación del PDF falle intentando cargar un recurso inexistente.
  return (regular: regular, bold: regular);
}
