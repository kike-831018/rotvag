//lib/features/invoicing/presentation/invoice_form.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/session/session.dart';
import '../../service_orders/data/service_order.dart';
import '../../service_orders/presentation/service_orders_page.dart'
    show serviceOrdersProvider;
import '../data/invoice.dart';
import 'invoicing_providers.dart';

const _docTypes = {
  '13': 'Cédula de ciudadanía',
  '31': 'NIT',
  '22': 'Cédula de extranjería',
  '41': 'Pasaporte',
  '42': 'Documento extranjero',
};
const _payments = {
  'pendiente': 'Pendiente',
  'efectivo': 'Efectivo',
  'transferencia': 'Transferencia',
  'tarjeta': 'Tarjeta',
};
const _sources = {
  'store': 'Venta de tienda',
  'service': 'Servicio técnico',
  'manual': 'Otro registro',
};
const _taxes = {'': 'Sin impuesto', '01': 'IVA', '04': 'INC', '03': 'ICA'};

final _decimalFilter = FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'));
final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

class _ItemRow {
  final description = TextEditingController();
  final quantity = TextEditingController(text: '1');
  final unitPrice = TextEditingController();
  final rate = TextEditingController();
  String tax = '';

  void dispose() {
    for (final c in [description, quantity, unitPrice, rate]) {
      c.dispose();
    }
  }

  Map<String, Object> toJson() => {
    'description': description.text.trim(),
    'quantity': quantity.text.trim(),
    'unitPrice': unitPrice.text.trim(),
    'discount': '0',
    'taxes': tax.isEmpty
        ? <Object>[]
        : [
            {'code': tax, 'rate': rate.text.trim()},
          ],
  };
}

class InvoiceDraftForm extends ConsumerStatefulWidget {
  const InvoiceDraftForm({
    super.key,
    required this.role,
    required this.onCreated,
    this.initialOrderId,
  });
  final Role role;
  final String? initialOrderId;
  final void Function(CreatedInvoice) onCreated;

  @override
  ConsumerState<InvoiceDraftForm> createState() => _InvoiceDraftFormState();
}

class _InvoiceDraftFormState extends ConsumerState<InvoiceDraftForm> {
  final _form = GlobalKey<FormState>();
  final _now = DateTime.now().toUtc().subtract(const Duration(hours: 5));
  late final _date = TextEditingController(
    text: DateFormat('yyyy-MM-dd').format(_now),
  );
  late final _time = TextEditingController(
    text: DateFormat('HH:mm:ss').format(_now),
  );
  final _docNumber = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _items = <_ItemRow>[_ItemRow()];
  String _docType = '13', _payment = 'pendiente', _adminSource = 'store';
  String? _orderId;
  String? _prefillAttemptedOrderId;
  bool _orderTouched = false, _busy = false;

  String get _source => switch (widget.role) {
    Role.tecnico => 'service',
    Role.tendero => 'store',
    Role.admin => _adminSource,
  };
  bool get _showOrder => widget.role != Role.tendero && _source == 'service';

  @override
  void dispose() {
    for (final c in [_date, _time, _docNumber, _name, _email, _address]) {
      c.dispose();
    }
    for (final i in _items) {
      i.dispose();
    }
    super.dispose();
  }

  String? _currentOrderId(List<ServiceOrder> pending) {
    final candidate = _orderTouched ? _orderId : widget.initialOrderId;
    return pending.any((o) => o.id == candidate) ? candidate : null;
  }

  ServiceOrder? _findOrder(List<ServiceOrder> orders, String? id) {
    for (final order in orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  void _applyOrder(ServiceOrder order) {
    // Keep manually entered buyer data; an order does not store fiscal ID data.
    if (_name.text.trim().isEmpty) _name.text = order.customerName;
    if (_email.text.trim().isEmpty) _email.text = order.customerEmail ?? '';
    if (_address.text.trim().isEmpty) _address.text = order.visitAddress ?? '';
    if (_items.length == 1 && _items.first.description.text.trim().isEmpty) {
      if (order.chargeLines.isEmpty) {
        _items.first.description.text =
            'Servicio técnico · ${order.device}${(order.serialNumber ?? '').trim().isEmpty ? '' : ' · Serie ${order.serialNumber}'}';
      } else {
        for (var index = 0; index < order.chargeLines.length; index++) {
          final source = order.chargeLines[index];
          final target = index == 0 ? _items.first : _ItemRow();
          if (index > 0) _items.add(target);
          target.description.text = source.description;
          target.quantity.text = '${source.quantity}';
          target.unitPrice.text = source.unitPrice ?? '';
        }
      }
    }
  }

  Widget _orderSummary(ServiceOrder order) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Datos cargados desde la orden',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Text('Cliente: ${order.customerName}'),
          Text('Equipo: ${order.device}'),
          if (order.chargeLines.isNotEmpty)
            Text(
              'Se cargaron ${order.chargeLines.length} conceptos y sus cantidades. ${order.chargeLines.any((line) => (line.unitPrice ?? '').isEmpty) ? 'Completa los precios pendientes.' : 'Revisa los precios importados.'} Confirma también los impuestos.',
            ),
          if (order.parts.isNotEmpty)
            Text('Piezas registradas: ${order.parts.join(', ')}'),
          const SizedBox(height: 4),
          Text(
            'Confirma el documento del comprador y revisa cada concepto, precio e impuesto antes de guardar el borrador.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );

  String? _required(String? v, int max) {
    final t = (v ?? '').trim();
    return t.isEmpty || t.length > max
        ? 'Requerido (máx. $max caracteres)'
        : null;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final pending =
        ref
            .read(serviceOrdersProvider)
            .value
            ?.where((o) => !o.isInvoiced)
            .toList() ??
        const <ServiceOrder>[];
    final orderId = _showOrder ? _currentOrderId(pending) : null;
    setState(() => _busy = true);
    try {
      final created = await ref.read(invoicingRepositoryProvider).create({
        'sourceType': _source,
        'sourceId': orderId,
        'paymentMethod': _payment,
        'buyer': {
          'documentType': _docType,
          'documentNumber': _docNumber.text.trim(),
          'name': _name.text.trim(),
          'email': _email.text.trim(),
          'address': _address.text.trim(),
        },
        'issueDate': _date.text.trim(),
        'issueTime': '${_time.text.trim()}-05:00',
        'items': [for (final i in _items) i.toJson()],
      });
      ref.invalidate(draftsProvider);
      ref.invalidate(serviceOrdersProvider);
      widget.onCreated(created);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _orderField() {
    return ref
        .watch(serviceOrdersProvider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text(e.toString()),
          data: (all) {
            final pending = all.where((o) => !o.isInvoiced).toList();
            final selectedId = _currentOrderId(pending);
            final selectedOrder = _findOrder(pending, selectedId);
            if (!_orderTouched &&
                widget.initialOrderId != null &&
                selectedOrder != null &&
                _prefillAttemptedOrderId != selectedOrder.id) {
              _prefillAttemptedOrderId = selectedOrder.id;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                setState(() => _applyOrder(selectedOrder));
              });
            }
            final fmt = DateFormat.yMd('es_CO');
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String?>(
                  initialValue: _currentOrderId(pending),
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Orden de servicio',
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        widget.role == Role.admin
                            ? 'Sin orden vinculada (opcional)'
                            : 'Selecciona una orden pendiente',
                      ),
                    ),
                    for (final o in pending)
                      DropdownMenuItem<String?>(
                        value: o.id,
                        child: Text(
                          '${o.customerName} · ${o.device}${o.createdAt == null ? '' : ' · ${fmt.format(o.createdAt!.toLocal())}'}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    final order = _findOrder(pending, v);
                    setState(() {
                      _orderTouched = true;
                      _orderId = v;
                      if (order != null) _applyOrder(order);
                    });
                  },
                  validator: (v) => widget.role == Role.tecnico && v == null
                      ? 'Selecciona una orden pendiente'
                      : null,
                ),
                if (selectedOrder != null) _orderSummary(selectedOrder),
              ],
            );
          },
        );
  }

  Widget _fieldPair(Widget first, Widget second) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 560) {
        return Column(children: [first, const SizedBox(height: 12), second]);
      }
      return Row(
        children: [
          Expanded(child: first),
          const SizedBox(width: 12),
          Expanded(child: second),
        ],
      );
    },
  );

  Widget _itemCard(int index, _ItemRow row) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            TextFormField(
              controller: row.description,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Descripción del producto o servicio',
              ),
              validator: (v) => _required(v, 500),
            ),
            const SizedBox(height: 12),
            _fieldPair(
              TextFormField(
                controller: row.quantity,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Cantidad'),
                validator: (v) =>
                    (int.tryParse(v ?? '') ?? 0) < 1 ? 'Mínimo 1' : null,
              ),
              TextFormField(
                controller: row.unitPrice,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [_decimalFilter],
                decoration: const InputDecoration(
                  labelText: 'Precio unitario (COP)',
                  hintText: '0.00',
                ),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Requerido' : null,
              ),
            ),
            const SizedBox(height: 12),
            _fieldPair(
              DropdownButtonFormField<String>(
                initialValue: row.tax,
                decoration: const InputDecoration(
                  labelText: 'Impuesto porcentual',
                ),
                items: [
                  for (final e in _taxes.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => setState(() => row.tax = v ?? ''),
              ),
              TextFormField(
                controller: row.rate,
                enabled: row.tax.isNotEmpty,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [_decimalFilter],
                decoration: const InputDecoration(
                  labelText: 'Tarifa (%)',
                  hintText: 'Ej. 19.00',
                ),
                validator: (v) => row.tax.isNotEmpty && (v ?? '').trim().isEmpty
                    ? 'Requerido'
                    : null,
              ),
            ),
            if (_items.length > 1)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () =>
                      setState(() => _items.removeAt(index).dispose()),
                  child: const Text('Quitar concepto'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Operación', style: Theme.of(context).textTheme.titleMedium),
          if (widget.role == Role.admin)
            DropdownButtonFormField<String>(
              initialValue: _adminSource,
              decoration: const InputDecoration(labelText: 'Tipo de operación'),
              items: [
                for (final e in _sources.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) =>
                  setState(() => _adminSource = v ?? _adminSource),
            ),
          if (widget.role == Role.admin) const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _payment,
            decoration: const InputDecoration(labelText: 'Método de pago'),
            items: [
              for (final e in _payments.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) => setState(() => _payment = v ?? _payment),
          ),
          const SizedBox(height: 12),
          if (_showOrder) _orderField(),
          if (_showOrder) const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(switch (widget.role) {
              Role.tendero => 'Venta de mostrador. La factura queda asociada al responsable que inició sesión.',
              Role.tecnico => 'La factura quedará vinculada a la orden de servicio seleccionada.',
              Role.admin =>
                _source == 'service'
                    ? 'Puedes asociar una orden pendiente o guardar el cobro del servicio sin vincular una orden.'
                    : 'La factura quedará asociada al responsable que inició sesión.',
            }, style: Theme.of(context).textTheme.bodySmall),
          ),
          const Divider(),
          Text('Comprador', style: Theme.of(context).textTheme.titleMedium),
          DropdownButtonFormField<String>(
            initialValue: _docType,
            decoration: const InputDecoration(labelText: 'Tipo de documento'),
            items: [
              for (final e in _docTypes.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) => setState(() => _docType = v ?? _docType),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _docNumber,
            maxLength: 30,
            decoration: const InputDecoration(labelText: 'Número de documento'),
            validator: (v) => _required(v, 30),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _name,
            maxLength: 200,
            decoration: const InputDecoration(
              labelText: 'Nombre o razón social',
            ),
            validator: (v) => _required(v, 200),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Correo (opcional)'),
            validator: (v) {
              final t = (v ?? '').trim();
              return t.isEmpty || _emailRe.hasMatch(t)
                  ? null
                  : 'Correo inválido';
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _address,
            decoration: const InputDecoration(
              labelText: 'Dirección (opcional)',
            ),
          ),
          const Divider(),
          _fieldPair(
            TextFormField(
              controller: _date,
              decoration: const InputDecoration(
                labelText: 'Fecha (AAAA-MM-DD)',
              ),
              validator: (v) =>
                  RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch((v ?? '').trim())
                  ? null
                  : 'Formato AAAA-MM-DD',
            ),
            TextFormField(
              controller: _time,
              decoration: const InputDecoration(labelText: 'Hora (HH:MM:SS)'),
              validator: (v) =>
                  RegExp(r'^\d{2}:\d{2}:\d{2}$').hasMatch((v ?? '').trim())
                  ? null
                  : 'Formato HH:MM:SS',
            ),
          ),
          const SizedBox(height: 8),
          Text('Conceptos', style: Theme.of(context).textTheme.titleMedium),
          for (var i = 0; i < _items.length; i++) _itemCard(i, _items[i]),
          TextButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Agregar concepto'),
            onPressed: _items.length >= 100
                ? null
                : () => setState(() => _items.add(_ItemRow())),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: const Text('Guardar factura'),
          ),
        ],
      ),
    );
  }
}
