//lib/features/legal/presentation/legal_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:go_router/go_router.dart';

import '../../../shared/markdown/mini_markdown.dart';
import '../data/legal_doc.dart';
import 'contract_sign_panel.dart';

class LegalPage extends StatefulWidget {
  const LegalPage({super.key, required this.doc});
  final LegalDoc doc;
  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  late final Future<List<MdBlock>> _blocks = rootBundle
      .loadString(widget.doc.asset)
      .then(parseMarkdown);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.doc.title),
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
      body: FutureBuilder<List<MdBlock>>(
        future: _blocks,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('No se pudo cargar el documento.'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final blocks = snap.data!;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  SelectionArea(child: MiniMarkdown(blocks)),
                  if (widget.doc == LegalDoc.contrato) ...[
                    const Divider(height: 40),
                    ContractSignPanel(blocks: blocks),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
