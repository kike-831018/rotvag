//lib/core/files/pdf_text.dart

const _replacements = <String, String>{
  '→': '->',
  '←': '<-',
  '—': '-',
  '–': '-',
  '•': '-',
  '…': '...',
  '“': '"',
  '”': '"',
  '‘': "'",
  '’': "'",
  '✔': 'OK',
  '☐': '[ ]',
};

String latin1Safe(String s) {
  final out = StringBuffer();
  for (final r in s.runes) {
    final ch = String.fromCharCode(r);
    final mapped = _replacements[ch];
    if (mapped != null) {
      out.write(mapped);
    } else if (r <= 0xFF) {
      out.write(ch);
    }
  }
  return out.toString();
}
