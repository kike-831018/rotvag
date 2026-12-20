//lib/features/tickets/presentation/tickets_page.dart

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:rotvag/core/firebase/firebase_providers.dart';
import 'package:rotvag/features/auth/presentation/auth_controller.dart';
import 'package:rotvag/core/session/session.dart';
import 'package:rotvag/features/users/data/user_repository.dart';
import 'package:rotvag/features/users/presentation/user_providers.dart';

import '../data/ticket.dart';
import '../data/tickets_repository.dart';

final ticketsRepositoryProvider = Provider(
  (r) => TicketsRepository(r.watch(firestoreProvider), () => requireSession(r)),
);
final ticketsProvider = FutureProvider.autoDispose<List<Ticket>>((r) {
  r.watch(authControllerProvider);
  return r.watch(ticketsRepositoryProvider).list();
});

final _fmt = DateFormat.yMd('es_CO').add_Hm();
String _date(DateTime? d) => d == null ? '-' : _fmt.format(d.toLocal());

class TicketsPage extends ConsumerWidget {
  const TicketsPage({super.key});

  Future<void> _setEstado(
    BuildContext context,
    WidgetRef ref,
    Ticket t,
    String estado,
    {String? pendingReason}
  ) async {
    try {
      await ref.read(ticketsRepositoryProvider).setEstado(t.id, estado, pendingReason: pendingReason);
      ref.invalidate(ticketsProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  String _statusLabel(Ticket ticket) => switch (ticket.estado) {
    'en_progreso' => 'En progreso',
    'cerrado' => 'Completo',
    _ => 'Pendiente',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tickets = ref.watch(ticketsProvider);
    final session = ref.watch(authControllerProvider).value;
    final canManage = session?.role == Role.admin || session?.role == Role.tecnico;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      floatingActionButton: (session?.role == Role.admin || session?.role == Role.tendero)
          ? FloatingActionButton.extended(
              onPressed: () => _newTicket(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('Crear ticket'),
            )
          : null,
      body: tickets.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (list) => list.isEmpty
            ? const Center(child: Text('No hay tickets.'))
            : ListView(
                children: [
                  if (session?.role == Role.tecnico)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Tickets asignados este mes · '
                        'Pendientes: ${list.where((t) => t.estado == 'abierto' || t.estado == 'pendiente' || t.estado == 'esperando_cliente').length} · '
                        'En progreso: ${list.where((t) => t.estado == 'en_progreso').length} · '
                        'Completos: ${list.where((t) => t.estado == 'cerrado').length}',
                      ),
                    ),
                  for (final t in list)
                    ListTile(
                      tileColor: t.slaIncumplido ? scheme.errorContainer : null,
                      title: Text(t.titulo),
                      subtitle: Text(
                        '${t.cliente} · ${t.prioridad} · Estado: ${_statusLabel(t)}\n'
                        '${session?.role == Role.admin || t.estado != 'pendiente' || t.pendingReason.isEmpty ? '' : 'Motivo: ${t.pendingReason} · '}'
                        '${t.assigned ? 'Técnico: ${t.tecnicoNombre.isEmpty ? 'asignado' : t.tecnicoNombre}' : 'SIN ASIGNAR · requiere responsable'}'
                        ' · SLA: ${_date(t.slaDeadline)}',
                      ),
                      isThreeLine: true,
                      onTap: () =>
                          Navigator.of(context, rootNavigator: true).push(
                            MaterialPageRoute<void>(
                              builder: (_) => TicketChatPage(ticket: t),
                            ),
                          ),
                      trailing: Wrap(
                        children: [
                          if (session?.role == Role.admin)
                            IconButton(
                              tooltip: 'Asignar técnico',
                              icon: const Icon(Icons.person_add_alt_1),
                              onPressed: () => _assignTicket(context, ref, t),
                            ),
                          IconButton(
                            tooltip: 'Marcar pendiente',
                            icon: const Icon(Icons.pause_circle_outline),
                            onPressed: session?.role == Role.tecnico
                                ? () => _choosePendingReason(context, ref, t)
                                : null,
                          ),
                          IconButton(
                            tooltip: 'En progreso',
                            icon: const Icon(Icons.play_arrow),
                            onPressed: canManage
                                ? () => _setEstado(context, ref, t, 'en_progreso')
                                : null,
                          ),
                          IconButton(
                            tooltip: 'Cerrar',
                            icon: const Icon(Icons.check),
                            onPressed: canManage
                                ? () => _setEstado(context, ref, t, 'cerrado')
                                : null,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

Future<void> _choosePendingReason(BuildContext context, WidgetRef ref, Ticket ticket) async {
  const reasons = ['Esperando respuesta del cliente', 'Esperando repuesto', 'Pendiente de aprobación', 'Visita por agendar', 'Otro'];
  final reason = await showDialog<String>(context: context, builder: (context) => SimpleDialog(
    title: const Text('Motivo pendiente'),
    children: [for (final value in reasons) SimpleDialogOption(onPressed: () => Navigator.pop(context, value), child: Text(value))],
  ));
  if (reason == null || !context.mounted) return;
  try {
    await ref.read(ticketsRepositoryProvider).setEstado(ticket.id, 'pendiente', pendingReason: reason);
    ref.invalidate(ticketsProvider);
  } catch (e) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
  }
}

Future<void> _assignTicket(BuildContext context, WidgetRef ref, Ticket ticket) async {
  final users = await ref.read(usersProvider.future);
  final technicians = users.where((u) => u.role == Role.tecnico).toList();
  if (!context.mounted) return;
  AppUser? selected;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
      title: const Text('Asignar ticket'),
      content: DropdownButtonFormField<AppUser>(
        decoration: const InputDecoration(labelText: 'Técnico'),
        items: [for (final user in technicians) DropdownMenuItem(value: user, child: Text(user.nombre.isEmpty ? user.email : user.nombre))],
        onChanged: (value) => setDialogState(() => selected = value),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
        FilledButton(onPressed: selected == null ? null : () async {
          await ref.read(ticketsRepositoryProvider).assign(ticket.id, selected!.id, selected!.nombre);
          if (dialogContext.mounted) Navigator.pop(dialogContext);
          ref.invalidate(ticketsProvider);
        }, child: const Text('Asignar')),
      ],
    )),
  );
}

Future<void> _newTicket(BuildContext context, WidgetRef ref) async {
  final session = ref.read(authControllerProvider).value;
  final users = session?.role == Role.admin
      ? await ref.read(usersProvider.future)
      : <AppUser>[];
  final technicians = users.where((u) => u.role == Role.tecnico).toList();
  if (!context.mounted) return;
  if (session?.role == Role.admin && technicians.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Crea primero un usuario con rol técnico.')),
    );
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (_) => _CreateTicketDialog(technicians: technicians),
  );
  ref.invalidate(ticketsProvider);
}

class _CreateTicketDialog extends ConsumerStatefulWidget {
  const _CreateTicketDialog({required this.technicians});
  final List<AppUser> technicians;
  @override
  ConsumerState<_CreateTicketDialog> createState() => _CreateTicketDialogState();
}

class _CreateTicketDialogState extends ConsumerState<_CreateTicketDialog> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _client = TextEditingController();
  final _email = TextEditingController();
  final _description = TextEditingController();
  String _priority = 'media';
  String? _technicianId;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose(); _client.dispose(); _email.dispose(); _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final technician = _technicianId == null
        ? null
        : widget.technicians.firstWhere((u) => u.id == _technicianId);
    setState(() => _busy = true);
    try {
      await ref.read(ticketsRepositoryProvider).create(
        titulo: _title.text,
        clienteNombre: _client.text,
        clienteEmail: _email.text,
        descripcion: _description.text,
        prioridad: _priority,
        tecnicoId: technician?.id,
        tecnicoNombre: technician?.nombre ?? '',
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Registrar ticket'),
    content: SizedBox(width: 480, child: SingleChildScrollView(child: Form(
      key: _form,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: _title, decoration: const InputDecoration(labelText: 'Asunto'), validator: _required),
        TextFormField(controller: _client, decoration: const InputDecoration(labelText: 'Cliente'), validator: _required),
        TextFormField(controller: _email, decoration: const InputDecoration(labelText: 'Correo del cliente (opcional)'), keyboardType: TextInputType.emailAddress),
        TextFormField(controller: _description, decoration: const InputDecoration(labelText: 'Descripción'), minLines: 2, maxLines: 4, validator: _required),
        DropdownButtonFormField<String>(initialValue: _priority, decoration: const InputDecoration(labelText: 'Prioridad'), items: const [
          DropdownMenuItem(value: 'baja', child: Text('Baja · SLA 48 h')),
          DropdownMenuItem(value: 'media', child: Text('Media · SLA 24 h')),
          DropdownMenuItem(value: 'alta', child: Text('Alta · SLA 8 h')),
          DropdownMenuItem(value: 'critica', child: Text('Crítica · SLA 4 h')),
        ], onChanged: (value) => setState(() => _priority = value ?? 'media')),
        if (widget.technicians.isNotEmpty)
          DropdownButtonFormField<String>(initialValue: _technicianId, decoration: const InputDecoration(labelText: 'Asignar técnico (opcional)'), items: [
            const DropdownMenuItem(value: null, child: Text('Asignar después')),
            for (final user in widget.technicians) DropdownMenuItem(value: user.id, child: Text(user.nombre.isEmpty ? user.email : user.nombre)),
          ], onChanged: (value) => setState(() => _technicianId = value)),
      ]),
    ))),
    actions: [TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancelar')), FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Guardando…' : 'Crear ticket'))],
  );
}

String? _required(String? value) => (value ?? '').trim().isEmpty ? 'Campo obligatorio.' : null;

class TicketChatPage extends ConsumerStatefulWidget {
  const TicketChatPage({super.key, required this.ticket});
  final Ticket ticket;
  @override
  ConsumerState<TicketChatPage> createState() => _TicketChatPageState();
}

class _TicketChatPageState extends ConsumerState<TicketChatPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  List<TicketMessage> _messages = const [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final m = await ref
          .read(ticketsRepositoryProvider)
          .messages(widget.ticket.id);
      if (!mounted) return;
      setState(() => _messages = m);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    } catch (_) {
      /* el sondeo reintenta en 5 s */
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    try {
      await ref
          .read(ticketsRepositoryProvider)
          .sendMessage(widget.ticket.id, text);
      _input.clear();
      await _refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.ticket;
    return Scaffold(
      appBar: AppBar(
        title: Text(t.titulo),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(24),
          child: Text('Estado: ${t.estado} · Prioridad: ${t.prioridad}'),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              children: [
                for (final m in _messages)
                  ListTile(
                    dense: true,
                    title: Text(m.autor),
                    subtitle: Text(m.mensaje),
                    trailing: Text(
                      _date(m.createdAt),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: TextField(
                      controller: _input,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Escribe un mensaje',
                      ),
                    ),
                  ),
                ),
                IconButton(icon: const Icon(Icons.send), onPressed: _send),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
