//lib/features/admin/presentation/admin_home_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/widgets/metric_card.dart';
import '../../invoicing/presentation/invoicing_providers.dart';
import '../../leads/presentation/leads_providers.dart';
import '../../tickets/presentation/tickets_page.dart';

class AdminHomePage extends ConsumerWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leads = ref.watch(leadsDashboardProvider).value;
    final tickets = ref.watch(ticketsProvider).value;
    final drafts = ref.watch(draftsProvider).value;
    final overdue = tickets?.where((t) => t.slaIncumplido).toList();
    final toActivate = leads?.leads.where((l) => l.canActivate).toList();
    String n(int? v) => v?.toString() ?? '—';
    final t = Theme.of(context).textTheme;

    return ListView(padding: const EdgeInsets.all(20), children: [
      Wrap(spacing: 16, runSpacing: 16, children: [
        MetricCard(label: 'Leads totales', value: n(leads?.metrics.totales)),
        MetricCard(label: 'Pendientes de activar', value: n(leads?.metrics.pendientes)),
        MetricCard(label: 'Clientes activos', value: n(leads?.metrics.activos)),
        MetricCard(label: 'Tickets', value: n(tickets?.length)),
        MetricCard(label: 'Abiertos', value: n(tickets?.where((x) => x.estado == 'abierto').length)),
        MetricCard(label: 'Cerrados', value: n(tickets?.where((x) => x.estado == 'cerrado').length)),
        MetricCard(
            label: 'SLA vencido', value: n(overdue?.length), danger: (overdue?.isNotEmpty ?? false)),
        MetricCard(label: 'Facturas recientes', value: n(drafts?.length)),
      ]),
      const SizedBox(height: 28),
      Text('Tickets con SLA vencido', style: t.titleMedium),
      if (overdue == null)
        const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator())
      else if (overdue.isEmpty)
        const Padding(padding: EdgeInsets.all(8), child: Text('Sin tickets vencidos.'))
      else
        for (final x in overdue.take(5))
          ListTile(
            title: Text(x.titulo),
            subtitle: Text('${x.cliente} · ${x.prioridad}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/admin/tickets'),
          ),
      const SizedBox(height: 20),
      Text('Solicitudes por activar', style: t.titleMedium),
      if (toActivate == null)
        const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator())
      else if (toActivate.isEmpty)
        const Padding(padding: EdgeInsets.all(8), child: Text('No hay solicitudes pendientes.'))
      else
        for (final l in toActivate.take(5))
          ListTile(
            title: Text('${l.nombre} · ${l.email}'),
            subtitle: Text('${l.plan} · ${l.legalLabel}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/admin/leads'),
          ),
    ]);
  }
}