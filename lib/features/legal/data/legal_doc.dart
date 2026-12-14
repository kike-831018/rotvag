//lib/features/legal/data/legal_doc.dart

enum LegalDoc {
  privacidad('Política de Privacidad'),
  postulaciones('Aviso de privacidad para postulantes'),
  contrato('Contrato de prestación de servicios'),
  consentimiento('Tratamiento de datos para contacto comercial'),
  terminos('Términos de servicio');

  const LegalDoc(this.title);
  final String title;
  String get asset => 'assets/legal/$name.md';

  static LegalDoc? fromSlug(String? slug) {
    for (final d in values) {
      if (d.name == slug) return d;
    }
    return null;
  }
}
