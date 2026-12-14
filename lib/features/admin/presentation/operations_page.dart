//lib/features/admin/presentation/operations_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../invoicing/data/invoice.dart';
import '../../invoicing/presentation/invoicing_providers.dart';
import '../../service_orders/data/service_order.dart';
import '../../service_orders/presentation/service_orders_page.dart'
    show serviceOrdersProvider;

class OperationsPage extends ConsumerWidget {
  const OperationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoices = ref.watch(draftsProvider);
    final orders = ref.watch(serviceOrdersProvider);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Los registros muestran quién los creó y mantienen el vínculo entre el cobro y la orden '
                  'técnica. Los documentos actuales son borradores internos.',
                ),
              ),
              IconButton(
                tooltip: 'Actualizar',
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  ref.invalidate(draftsProvider);
                  ref.invalidate(serviceOrdersProvider);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Facturas y cobros registrados', style: t.titleMedium),
          invoices.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(e.toString()),
            data: (list) => list.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('Todavía no hay cobros registrados.'),
                  )
                : Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('Se muestran hasta 50 facturas recientes.'),
                      ),
                      for (final d in list) _InvoiceTile(d),
                    ],
                  ),
          ),
          const Divider(height: 32),
          Text('Órdenes técnicas', style: t.titleMedium),
          orders.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(e.toString()),
            data: (list) => list.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('Todavía no hay órdenes técnicas.'),
                  )
                : Column(children: [for (final o in list) _OrderTile(o)]),
          ),
        ],
      ),
    );
  }
}

String _day(DateTime? d) =>
    d == null ? '—' : DateFormat.yMd('es_CO').format(d.toLocal());

class _InvoiceTile extends StatelessWidget {
  const _InvoiceTile(this.d);
  final DraftSummary d;

  @override
  Widget build(BuildContext context) {
    final source = switch (d.sourceType) {
      'service' => 'Servicio técnico',
      'store' => 'Venta de tienda',
      _ => 'Otro',
    };
    final b = d.buyer;
    return ExpansionTile(
      title: Text('${_day(d.createdAt)} · ${d.buyerName} · COP ${d.payable}'),
      subtitle: Text(
        '$source · ${d.paymentMethod} · ${d.status == 'draft' ? 'Preparada' : d.status}\n'
        'Creado por: ${d.creatorName.isEmpty ? 'Usuario' : d.creatorName}',
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      children: [
        SelectableText('Referencia: ${d.id}'),
        Text('Orden vinculada: ${d.sourceId ?? '—'}'),
        Text(
          '${b.documentType} ${b.documentNumber} · ${b.email.isEmpty ? 'Sin correo' : b.email} · '
          '${b.address.isEmpty ? 'Sin dirección' : b.address}',
        ),
        const SizedBox(height: 8),
        for (final i in d.items)
          Text(
            '${i.description} · ${displayQuantity(i.quantity)} × COP ${i.unitPrice} · COP ${i.total}',
          ),
        const SizedBox(height: 8),
        Text(
          'Subtotal COP ${d.totals.subtotal} · Impuestos COP ${d.totals.taxTotal} · Total COP ${d.totals.payable}',
        ),
      ],
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile(this.o);
  final ServiceOrder o;

  @override
  Widget build(BuildContext context) {
    final contact = [
      o.customerPhone,
      o.customerEmail,
    ].whereType<String>().where((s) => s.isNotEmpty);
    return ExpansionTile(
      title: Text(
        '${_day(o.createdAt)} · ${o.customerName}${contact.isEmpty ? '' : ' · ${contact.join(' · ')}'}',
      ),
      subtitle: Text(
        '${o.device}${o.serialNumber == null ? '' : ' · ${o.serialNumber}'}\n'
        '${o.isVisit ? 'Visita · ${o.visitAddress ?? 'Dirección pendiente'}' : 'Taller'} · '
        '${orderStatusLabels[o.status] ?? o.status} · ${o.completed}/${checklistLabels.length} · '
        'Cobro: ${o.isInvoiced ? 'Registrado' : 'Pendiente'}\n'
        'Técnico: ${o.creatorName.isEmpty ? '—' : o.creatorName}',
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      children: [
        for (final e in checklistLabels.entries)
          Text('${o.checklist[e.key] == true ? '✔' : '☐'} ${e.value}'),
        const SizedBox(height: 8),
        Text(
          'Repuestos/materiales: ${o.parts.isEmpty ? 'Ninguno registrado' : o.parts.join(', ')}',
        ),
        Text(
          'Observaciones: ${(o.notes ?? '').isEmpty ? 'Sin observaciones' : o.notes}',
        ),
      ],
    );
  }
}
