//lib/features/service_orders/data/service_orders_repository.dart

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firebase/firestore_utils.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/session/session.dart';
import 'service_order.dart';

String? _nullIfEmpty(String s) => s.trim().isEmpty ? null : s.trim();

void _validateChargeLines(List<ServiceChargeLine> lines) {
  if (lines.length > 30) {
    throw const ApiException('Una orden admite máximo 30 conceptos de cobro.');
  }
  for (final line in lines) {
    if (!chargeLineKindLabels.containsKey(line.kind) ||
        line.description.trim().isEmpty ||
        line.description.trim().length > 500 ||
        line.quantity < 1 ||
        line.quantity > 999999999999) {
      throw const ApiException('Revisa los conceptos y cantidades de cobro.');
    }
    final price = (line.unitPrice ?? '').trim();
    if (price.isNotEmpty &&
        !RegExp(r'^\d{1,12}(?:\.\d{1,2})?$').hasMatch(price)) {
      throw const ApiException(
        'El precio admite hasta 12 dígitos y 2 decimales.',
      );
    }
  }
}

class ServiceOrdersRepository {
  ServiceOrdersRepository(this._db, this._actor);
  final FirebaseFirestore _db;
  final Session Function() _actor;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('serviceOrders');

  Future<List<ServiceOrder>> list() => guard(() async {
    final actor = _actor();
    Query<Map<String, dynamic>> q = _col;
    if (actor.role != Role.admin) {
      q = q.where('createdBy', isEqualTo: actor.uid);
    }
    final list = (await q.get()).docs
        .map((d) => ServiceOrder.fromJson(withId(d)))
        .toList();
    list.sort(
      (a, b) =>
          (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
    );
    return list;
  });

  Future<void> create({
    required String customerName,
    required String device,
    required String kind,
    required Map<String, bool> checklist,
    required List<String> parts,
    required List<ServiceChargeLine> chargeLines,
    String customerEmail = '',
    String customerPhone = '',
    String serialNumber = '',
    String visitAddress = '',
    String notes = '',
  }) => guard(() async {
    _validateChargeLines(chargeLines);
    if (kind == 'visita' && visitAddress.trim().isEmpty) {
      throw const ApiException('Indica la dirección de la visita.');
    }
    final actor = _actor();
    await _col.add({
      'customerName': customerName.trim(),
      'customerEmail': _nullIfEmpty(customerEmail),
      'customerPhone': _nullIfEmpty(customerPhone),
      'device': device.trim(),
      'serialNumber': _nullIfEmpty(serialNumber),
      'visitAddress': kind == 'visita' ? visitAddress.trim() : null,
      'kind': kind,
      'checklist': checklistToJson(checklist),
      'notes': _nullIfEmpty(notes),
      'parts': parts,
      'chargeLines': [for (final line in chargeLines) line.toJson()],
      'status': 'abierta',
      'isInvoiced': false,
      'createdBy': actor.uid,
      'creatorName': actor.nombre,
      'createdAt': FieldValue.serverTimestamp(),
    });
  });

  Future<void> update(
    String id, {
    required Map<String, bool> checklist,
    required String notes,
    required List<String> parts,
    required List<ServiceChargeLine> chargeLines,
    required String status,
  }) => guard(() {
    _validateChargeLines(chargeLines);
    return _col.doc(id).update({
      'checklist': checklistToJson(checklist),
      'notes': _nullIfEmpty(notes),
      'parts': parts,
      'chargeLines': [for (final line in chargeLines) line.toJson()],
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  });
}
