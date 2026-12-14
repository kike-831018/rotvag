//lib/features/invoicing/presentation/invoice_result_card.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/invoice.dart';
import 'invoice_actions.dart';

class InvoiceResultCard extends ConsumerWidget {
  const InvoiceResultCard({super.key, required this.result});
  final CreatedInvoice result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = result;
    final inv = r.invoice;
    final date = DateTime.tryParse('${inv.issueDate}T00:00:00');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(r.notice, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            const Text(
              'Borrador guardado en Firebase. No es una factura electrónica validada.',
            ),
            const Text(
              'RotVag guarda un borrador. Para expedirla gratis, registra los datos en Facturación Gratuita DIAN; esa plataforma valida la factura y la envía al correo del comprador.',
            ),
            const SizedBox(height: 8),
            SelectableText(
              inv.cufe.isEmpty
                  ? 'CUFE: Pendiente de transmisión y validación DIAN'
                  : 'CUFE: ${inv.cufe}',
            ),
            const Divider(),
            SelectableText('Comprobante: ${r.id}'),
            Text(
              'Fecha del borrador: ${date == null ? inv.issueDate : DateFormat.yMd('es_CO').format(date)}',
            ),
            Text('Hora local (Colombia): ${inv.colombiaLocalTime}'),
            Text(inv.issuer?.summary ?? 'Perfil del emisor pendiente'),
            const SizedBox(height: 8),
            Text('Comprador: ${inv.buyer.name} · ${inv.buyer.documentNumber}'),
            Text('Correo: ${inv.buyer.email.isEmpty ? '—' : inv.buyer.email}'),
            Text(
              'Dirección: ${inv.buyer.address.isEmpty ? '—' : inv.buyer.address}',
            ),
            Text('Pago: ${r.paymentMethod}'),
            const Divider(),
            for (final i in inv.items)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(i.description),
                subtitle: Text(
                  '${displayQuantity(i.quantity)} × COP ${i.unitPrice} · ${i.taxDescription}',
                ),
                trailing: Text('COP ${i.total}'),
              ),
            const Divider(),
            Text('Subtotal: COP ${inv.totals.subtotal}'),
            Text('Descuentos: COP ${inv.totals.discounts}'),
            Text('Impuestos: COP ${inv.totals.taxTotal}'),
            Text(
              'Total: COP ${inv.totals.payable}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: () =>
                      runAction(context, () => downloadPdf(ref, r.id)),
                  child: const Text('Descargar borrador PDF'),
                ),
                OutlinedButton.icon(
                  onPressed: () => runAction(context, openDianFreeBillingGuide),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Ver guía Facturación Gratuita DIAN'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
