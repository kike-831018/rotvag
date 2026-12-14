//lib/features/invoicing/presentation/drafts_list.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/invoice.dart';
import 'invoice_actions.dart';
import 'invoicing_providers.dart';

class DraftsList extends ConsumerWidget {
  const DraftsList({super.key});

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    DraftSummary d,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: const Text('¿Eliminar esta factura preparada?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await runAction(context, () async {
      await ref.read(invoicingRepositoryProvider).remove(d.id);
      ref.invalidate(draftsProvider);
      return 'Factura eliminada.';
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final drafts = ref.watch(draftsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Borradores recientes',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => runAction(context, openDianFreeBillingGuide),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Guía Facturación Gratuita DIAN'),
            ),
          ],
        ),
        drafts.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(),
          ),
          error: (e, _) => Text(e.toString()),
          data: (list) => list.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('Todavía no hay facturas guardadas.'),
                )
              : Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text('Se muestran hasta 50 facturas recientes.'),
                    ),
                    for (final d in list)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${d.buyerName} · COP ${d.payable}',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                '${d.issueDate} · ${d.status == 'draft' ? 'Preparada' : d.status}',
                              ),
                              SelectableText(
                                d.id,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              Text(
                                'Firestore: ${d.delivery.archived ? 'Guardado' : 'Pendiente'} · '
                                'DIAN: pendiente de emitir desde el portal gratuito',
                              ),
                              Wrap(
                                spacing: 8,
                                children: [
                                  TextButton(
                                    onPressed: () => runAction(
                                      context,
                                      () => downloadPdf(ref, d.id),
                                    ),
                                    child: const Text('PDF'),
                                  ),
                                  TextButton(
                                    onPressed: () => _delete(context, ref, d),
                                    child: const Text('Eliminar'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
