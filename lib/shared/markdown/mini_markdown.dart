//lib/shared/markdown/mini_markdown.dart

import 'package:material_ui/material_ui.dart';

enum MdKind { h1, h2, h3, bullet, paragraph }

class MdBlock {
  const MdBlock(this.kind, this.text);
  final MdKind kind;
  final String text;
}

List<MdBlock> parseMarkdown(String src) {
  final blocks = <MdBlock>[];
  final para = StringBuffer();
  void flush() {
    if (para.isNotEmpty) {
      blocks.add(MdBlock(MdKind.paragraph, para.toString().trim()));
      para.clear();
    }
  }

  for (final raw in src.split(RegExp(r'\r?\n'))) {
    final line = raw.trim();
    if (line.isEmpty) {
      flush();
    } else if (line.startsWith('### ')) {
      flush();
      blocks.add(MdBlock(MdKind.h3, line.substring(4)));
    } else if (line.startsWith('## ')) {
      flush();
      blocks.add(MdBlock(MdKind.h2, line.substring(3)));
    } else if (line.startsWith('# ')) {
      flush();
      blocks.add(MdBlock(MdKind.h1, line.substring(2)));
    } else if (line.startsWith('- ')) {
      flush();
      blocks.add(MdBlock(MdKind.bullet, line.substring(2)));
    } else {
      if (para.isNotEmpty) para.write(' ');
      para.write(line);
    }
  }
  flush();
  return blocks;
}

/// Parte un texto por `**` y marca los tramos en negrita.
List<(String text, bool bold)> parseInline(String text) {
  final parts = text.split('**');
  return [
    for (var i = 0; i < parts.length; i++)
      if (parts[i].isNotEmpty) (parts[i], i.isOdd),
  ];
}

class MiniMarkdown extends StatelessWidget {
  const MiniMarkdown(this.blocks, {super.key});
  final List<MdBlock> blocks;

  TextSpan _span(String text, TextStyle? base) => TextSpan(
    style: base,
    children: [
      for (final (t, bold) in parseInline(text))
        TextSpan(
          text: t,
          style: bold ? const TextStyle(fontWeight: FontWeight.bold) : null,
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final b in blocks)
          Padding(
            padding: EdgeInsets.only(
              top: b.kind == MdKind.h2 || b.kind == MdKind.h3 ? 16 : 0,
              bottom: 6,
              left: b.kind == MdKind.bullet ? 12 : 0,
            ),
            child: switch (b.kind) {
              MdKind.h1 => Text(b.text, style: t.headlineSmall),
              MdKind.h2 => Text(
                b.text,
                style: t.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              MdKind.h3 => Text(
                b.text,
                style: t.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              MdKind.bullet => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  '),
                  Expanded(child: Text.rich(_span(b.text, t.bodyMedium))),
                ],
              ),
              MdKind.paragraph => Text.rich(_span(b.text, t.bodyMedium)),
            },
          ),
      ],
    );
  }
}
