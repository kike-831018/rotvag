//lib/features/technician/presentation/technician_home_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/metric_card.dart';
import '../../service_orders/presentation/service_orders_page.dart';
import '../../tickets/presentation/tickets_page.dart';

class TechnicianHomePage extends ConsumerWidget {
  const TechnicianHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tickets = ref.watch(ticketsProvider).value;
    final orders = ref.watch(serviceOrdersProvider).value;
    final activeTickets = tickets?.where((x) => x.estado != 'cerrado').toList();
    final overdue = tickets?.where((x) => x.slaIncumplido).length;
    final openOrders = orders
        ?.where((o) => o.status == 'abierta' || o.status == 'en_progreso')
        .length;
    final toBill = orders
        ?.where(
          (o) =>
              (o.status == 'lista' || o.status == 'entregada') && !o.isInvoiced,
        )
        .toList();
    String n(int? v) => v?.toString() ?? '—';
    final t = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            MetricCard(
              label: 'Tickets activos',
              value: n(activeTickets?.length),
            ),
            MetricCard(
              label: 'SLA vencido',
              value: n(overdue),
              danger: (overdue ?? 0) > 0,
            ),
            MetricCard(label: 'Órdenes en curso', value: n(openOrders)),
            MetricCard(label: 'Listas para cobrar', value: n(toBill?.length)),
          ],
        ),
        const SizedBox(height: 28),
        Text('Tickets que requieren atención', style: t.titleMedium),
        if (activeTickets == null)
          const Padding(
            padding: EdgeInsets.all(8),
            child: LinearProgressIndicator(),
          )
        else if (activeTickets.isEmpty)
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text('No tienes tickets activos.'),
          )
        else
          for (final x in activeTickets.take(5))
            ListTile(
              title: Text(x.titulo),
              subtitle: Text('${x.cliente} · ${x.prioridad} · ${x.estado}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/tecnico/tickets'),
            ),
        const SizedBox(height: 20),
        Text('Órdenes pendientes de cobro', style: t.titleMedium),
        if (toBill == null)
          const Padding(
            padding: EdgeInsets.all(8),
            child: LinearProgressIndicator(),
          )
        else if (toBill.isEmpty)
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text('No tienes órdenes por cobrar.'),
          )
        else
          for (final o in toBill.take(5))
            ListTile(
              title: Text('${o.customerName} · ${o.device}'),
              trailing: TextButton(
                onPressed: () => context.go(
                  '/facturacion?orden=${Uri.encodeComponent(o.id)}',
                ),
                child: const Text('Crear cobro'),
              ),
            ),
      ],
    );
  }
}
