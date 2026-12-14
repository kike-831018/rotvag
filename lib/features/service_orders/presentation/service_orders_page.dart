//lib/features/service_orders/presentation/service_orders_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:rotvag/core/firebase/firebase_providers.dart';
import 'package:rotvag/features/auth/presentation/auth_controller.dart';

import '../data/service_order.dart';
import '../data/service_orders_repository.dart';

final serviceOrdersRepositoryProvider = Provider(
  (r) => ServiceOrdersRepository(
    r.watch(firestoreProvider),
    () => requireSession(r),
  ),
);
final serviceOrdersProvider = FutureProvider.autoDispose<List<ServiceOrder>>((
  r,
) {
  r.watch(authControllerProvider);
  return r.watch(serviceOrdersRepositoryProvider).list();
});

final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

void _snack(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

class _ChargeLineDraft {
  _ChargeLineDraft({
    this.kind = 'part',
    String description = '',
    String quantity = '1',
    String unitPrice = '',
  }) : description = TextEditingController(text: description),
       quantity = TextEditingController(text: quantity),
       unitPrice = TextEditingController(text: unitPrice);

  factory _ChargeLineDraft.fromLine(ServiceChargeLine line) => _ChargeLineDraft(
    kind: line.kind,
    description: line.description,
    quantity: '${line.quantity}',
    unitPrice: line.unitPrice ?? '',
  );

  String kind;
  final TextEditingController description, quantity, unitPrice;

  ServiceChargeLine toLine() => ServiceChargeLine(
    kind: kind,
    description: description.text.trim(),
    quantity: int.tryParse(quantity.text.trim()) ?? 0,
    unitPrice: unitPrice.text.trim().isEmpty ? null : unitPrice.text.trim(),
  );

  void dispose() {
    description.dispose();
    quantity.dispose();
    unitPrice.dispose();
  }
}

Widget _chargeLinesEditor({
  required BuildContext context,
  required List<_ChargeLineDraft> lines,
  required VoidCallback refresh,
  required VoidCallback addLine,
  required ValueChanged<int> removeLine,
}) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text('Conceptos cobrables', style: Theme.of(context).textTheme.titleSmall),
    const Text(
      'Registra repuestos o mano de obra y el precio acordado. Déjalo vacío si aún no está definido.',
    ),
    for (var index = 0; index < lines.length; index++)
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                initialValue: lines[index].kind,
                decoration: const InputDecoration(labelText: 'Tipo'),
                items: [
                  for (final kind in chargeLineKindLabels.entries)
                    DropdownMenuItem(value: kind.key, child: Text(kind.value)),
                ],
                onChanged: (value) {
                  lines[index].kind = value ?? 'other';
                  refresh();
                },
              ),
              TextField(
                controller: lines[index].description,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Descripción del concepto',
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: lines[index].quantity,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(labelText: 'Cantidad'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: lines[index].unitPrice,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Precio unitario COP',
                      ),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => removeLine(index),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Quitar'),
                ),
              ),
            ],
          ),
        ),
      ),
    TextButton.icon(
      onPressed: lines.length >= 30 ? null : addLine,
      icon: const Icon(Icons.add),
      label: const Text('Agregar concepto cobrable'),
    ),
  ],
);

class ServiceOrdersPage extends ConsumerWidget {
  const ServiceOrdersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(serviceOrdersProvider);
    final fmt = DateFormat.yMd('es_CO');
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Nueva orden'),
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => const _NewOrderForm(),
        ),
      ),
      body: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (list) => list.isEmpty
            ? const Center(child: Text('Todavía no hay órdenes técnicas.'))
            : ListView(
                padding: const EdgeInsets.only(bottom: 88),
                children: [
                  for (final o in list)
                    ExpansionTile(
                      title: Text('${o.customerName} · ${o.device}'),
                      subtitle: Text(
                        '${o.createdAt == null ? '' : '${fmt.format(o.createdAt!.toLocal())} · '}'
                        '${o.isVisit ? 'Visita' : 'Taller'} · ${orderStatusLabels[o.status] ?? o.status} · '
                        '${o.completed}/${checklistLabels.length}',
                      ),
                      childrenPadding: const EdgeInsets.all(16),
                      children: [
                        if (o.serialNumber != null)
                          Text('Serie: ${o.serialNumber}'),
                        if (o.isVisit)
                          Text('Dirección: ${o.visitAddress ?? 'pendiente'}'),
                        if (o.creatorName.isNotEmpty)
                          Text('Creada por: ${o.creatorName}'),
                        const SizedBox(height: 8),
                        _OrderUpdateForm(order: o),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: o.isInvoiced
                              ? const Chip(label: Text('Cobro registrado'))
                              : OutlinedButton(
                                  onPressed: () => context.go(
                                    '/facturacion?orden=${Uri.encodeComponent(o.id)}',
                                  ),
                                  child: const Text('Crear cobro'),
                                ),
                        ),
                      ],
                    ),
                ],
              ),
      ),
    );
  }
}

class _OrderUpdateForm extends ConsumerStatefulWidget {
  const _OrderUpdateForm({required this.order});
  final ServiceOrder order;
  @override
  ConsumerState<_OrderUpdateForm> createState() => _OrderUpdateFormState();
}

class _OrderUpdateFormState extends ConsumerState<_OrderUpdateForm> {
  late final Map<String, bool> _checks = Map.of(widget.order.checklist);
  late final _notes = TextEditingController(text: widget.order.notes ?? '');
  late final _parts = TextEditingController(
    text: widget.order.parts.join('\n'),
  );
  late final _chargeLines = widget.order.chargeLines
      .map(_ChargeLineDraft.fromLine)
      .toList();
  late String _status = widget.order.status;
  bool _busy = false;

  @override
  void dispose() {
    _notes.dispose();
    _parts.dispose();
    for (final line in _chargeLines) {
      line.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(serviceOrdersRepositoryProvider)
          .update(
            widget.order.id,
            checklist: _checks,
            notes: _notes.text,
            parts: parseLines(_parts.text),
            chargeLines: [for (final line in _chargeLines) line.toLine()],
            status: _status,
          );
      ref.invalidate(serviceOrdersProvider);
      if (mounted) _snack(context, 'Avance guardado.');
    } catch (e) {
      if (mounted) _snack(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final e in checklistLabels.entries)
          CheckboxListTile(
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            value: _checks[e.key] ?? false,
            title: Text(e.value),
            onChanged: (v) => setState(() => _checks[e.key] = v ?? false),
          ),
        TextField(
          controller: _notes,
          maxLines: 3,
          maxLength: 10000,
          decoration: const InputDecoration(
            labelText: 'Observaciones del trabajo',
          ),
        ),
        TextField(
          controller: _parts,
          maxLines: 3,
          maxLength: 5000,
          decoration: const InputDecoration(
            labelText: 'Repuestos o materiales (uno por línea)',
          ),
        ),
        _chargeLinesEditor(
          context: context,
          lines: _chargeLines,
          refresh: () => setState(() {}),
          addLine: () => setState(() => _chargeLines.add(_ChargeLineDraft())),
          removeLine: (index) => setState(() {
            _chargeLines.removeAt(index).dispose();
          }),
        ),
        DropdownButtonFormField<String>(
          initialValue: _status,
          decoration: const InputDecoration(labelText: 'Estado'),
          items: [
            for (final e in orderStatusLabels.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) => setState(() => _status = v ?? _status),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Guardar avance'),
        ),
      ],
    );
  }
}

class _NewOrderForm extends ConsumerStatefulWidget {
  const _NewOrderForm();
  @override
  ConsumerState<_NewOrderForm> createState() => _NewOrderFormState();
}

class _NewOrderFormState extends ConsumerState<_NewOrderForm> {
  final _form = GlobalKey<FormState>();
  final _customer = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _device = TextEditingController();
  final _serial = TextEditingController();
  final _address = TextEditingController();
  final _notes = TextEditingController();
  final _parts = TextEditingController();
  final _chargeLines = <_ChargeLineDraft>[];
  final Map<String, bool> _checks = {
    for (final k in checklistLabels.keys) k: false,
  };
  String _kind = 'taller';
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [
      _customer,
      _email,
      _phone,
      _device,
      _serial,
      _address,
      _notes,
      _parts,
    ]) {
      c.dispose();
    }
    for (final line in _chargeLines) {
      line.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(serviceOrdersRepositoryProvider)
          .create(
            customerName: _customer.text.trim(),
            customerEmail: _email.text.trim(),
            customerPhone: _phone.text.trim(),
            device: _device.text.trim(),
            serialNumber: _serial.text.trim(),
            kind: _kind,
            visitAddress: _address.text.trim(),
            notes: _notes.text.trim(),
            parts: parseLines(_parts.text),
            chargeLines: [for (final line in _chargeLines) line.toLine()],
            checklist: _checks,
          );
      ref.invalidate(serviceOrdersProvider);
      if (mounted) {
        Navigator.pop(context);
        _snack(
          context,
          'Orden creada. Puedes registrar el cobro al terminar el servicio.',
        );
      }
    } catch (e) {
      if (mounted) _snack(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _required160(String? v) {
    final t = (v ?? '').trim();
    return t.isEmpty || t.length > 160
        ? 'Requerido (máx. 160 caracteres)'
        : null;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          shrinkWrap: true,
          children: [
            TextFormField(
              controller: _customer,
              decoration: const InputDecoration(labelText: 'Cliente'),
              validator: _required160,
            ),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Correo (opcional)'),
              validator: (v) {
                final t = (v ?? '').trim();
                return t.isEmpty || (_emailRe.hasMatch(t) && t.length <= 254)
                    ? null
                    : 'Correo inválido';
              },
            ),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              maxLength: 40,
              decoration: const InputDecoration(
                labelText: 'Teléfono (opcional)',
              ),
            ),
            TextFormField(
              controller: _device,
              decoration: const InputDecoration(labelText: 'Equipo'),
              validator: _required160,
            ),
            TextFormField(
              controller: _serial,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'Número de serie (opcional)',
              ),
            ),
            DropdownButtonFormField<String>(
              initialValue: _kind,
              decoration: const InputDecoration(labelText: 'Tipo de servicio'),
              items: const [
                DropdownMenuItem(value: 'taller', child: Text('Taller')),
                DropdownMenuItem(value: 'visita', child: Text('Visita')),
              ],
              onChanged: (v) => setState(() => _kind = v ?? _kind),
            ),
            if (_kind == 'visita')
              TextFormField(
                controller: _address,
                maxLength: 240,
                decoration: const InputDecoration(
                  labelText: 'Dirección de la visita',
                ),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Indica la dirección de la visita'
                    : null,
              ),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              maxLength: 10000,
              decoration: const InputDecoration(labelText: 'Observaciones'),
            ),
            TextFormField(
              controller: _parts,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Repuestos o materiales (uno por línea)',
              ),
            ),
            _chargeLinesEditor(
              context: context,
              lines: _chargeLines,
              refresh: () => setState(() {}),
              addLine: () =>
                  setState(() => _chargeLines.add(_ChargeLineDraft())),
              removeLine: (index) => setState(() {
                _chargeLines.removeAt(index).dispose();
              }),
            ),
            for (final e in checklistLabels.entries)
              CheckboxListTile(
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                value: _checks[e.key],
                title: Text(e.value),
                onChanged: (v) => setState(() => _checks[e.key] = v ?? false),
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: const Text('Crear orden'),
            ),
          ],
        ),
      ),
    );
  }
}
