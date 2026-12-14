//lib/features/leads/presentation/leads_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'leads_providers.dart';

class LeadsPage extends ConsumerWidget {
  const LeadsPage({super.key});

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      ref.invalidate(leadsDashboardProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<bool> _confirm(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: const Text('¿Eliminar esta solicitud?'),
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
      ) ??
      false;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dash = ref.watch(leadsDashboardProvider);
    final repo = ref.watch(leadsRepositoryProvider);
    return Scaffold(
      body: dash.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (d) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 12,
              children: [
                Chip(label: Text('Leads: ${d.metrics.totales}')),
                Chip(label: Text('Pendientes: ${d.metrics.pendientes}')),
                Chip(label: Text('Activos: ${d.metrics.activos}')),
              ],
            ),
            const SizedBox(height: 16),
            Text('Solicitudes', style: Theme.of(context).textTheme.titleMedium),
            for (final l in d.leads.where((l) => l.estado != 'activo'))
              Card(
                child: ListTile(
                  title: Text('${l.nombre} · ${l.email}'),
                  subtitle: Text(
                    '${l.tipo} · ${l.plan} · ${l.estado}\n'
                    '${l.legalOk ? '✔' : '⚠'} ${l.legalLabel}',
                  ),
                  isThreeLine: true,
                  trailing: Wrap(
                    children: [
                      if (l.canActivate)
                        TextButton(
                          onPressed: () =>
                              _run(context, ref, () => repo.activate(l.id)),
                          child: const Text('Activar'),
                        ),
                      TextButton(
                        onPressed: () async {
                          if (await _confirm(context) && context.mounted) {
                            await _run(context, ref, () => repo.remove(l.id));
                          }
                        },
                        child: const Text('Eliminar'),
                      ),
                    ],
                  ),
                ),
              ),
            const Divider(height: 32),
            Text('Clientes', style: Theme.of(context).textTheme.titleMedium),
            for (final c in d.clients)
              ListTile(
                title: Text('${c.nombre} · ${c.email}'),
                subtitle: Text('${c.tipo} · ${c.plan} · ${c.estado}'),
              ),
          ],
        ),
      ),
    );
  }
}
