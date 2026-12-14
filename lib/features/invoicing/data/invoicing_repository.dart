//lib/features/invoicing/data/invoicing_repository.dart

import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../../core/firebase/firestore_utils.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/session/session.dart';
import 'invoice.dart';
import 'invoice_calculator.dart';
import 'invoice_pdf.dart';

const _notice =
    'Factura preparada. La expedición electrónica se completa al transmitirla y recibir validación DIAN.';
const _payments = ['efectivo', 'transferencia', 'tarjeta', 'pendiente'];

class InvoicingRepository {
  InvoicingRepository(this._db, this._actor);
  final FirebaseFirestore _db;
  final Session Function() _actor;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('invoices');

  Future<Issuer> profile() => guard(() async {
    final snap = await _db.collection('config').doc('issuer').get();
    return Issuer.fromConfig(snap.data());
  });

  Future<void> saveProfile(Map<String, dynamic> data) => guard(() async {
    await _db.collection('config').doc('issuer').set(data);
  });

  Future<List<DraftSummary>> list() => guard(() async {
    final actor = _actor();
    Query<Map<String, dynamic>> q = _col;
    if (actor.role != Role.admin) {
      q = q.where('createdBy', isEqualTo: actor.uid);
    }
    final snap = await q.orderBy('createdAt', descending: true).limit(50).get();
    return snap.docs.map((d) => DraftSummary.fromJson(_summary(d))).toList();
  });

  Future<CreatedInvoice> create(Map<String, dynamic> body) => guard(() async {
    final actor = _actor();
    final sourceType =
        (body['sourceType'] as String?) ??
        (actor.role == Role.tecnico ? 'service' : 'store');
    if ((actor.role == Role.tecnico && sourceType != 'service') ||
        (actor.role == Role.tendero && sourceType != 'store') ||
        !['store', 'service', 'manual'].contains(sourceType)) {
      throw const ApiException(
        'No tienes permiso para registrar este tipo de cobro.',
      );
    }
    final payment = (body['paymentMethod'] as String?) ?? 'pendiente';
    if (!_payments.contains(payment)) {
      throw const ApiException('Método de pago inválido.');
    }

    final requested = sourceType == 'service'
        ? ((body['sourceId'] as String?)?.trim() ?? '')
        : '';
    if (sourceType == 'service' &&
        requested.isEmpty &&
        actor.role != Role.admin) {
      throw const ApiException('Selecciona una orden técnica válida.');
    }

    final issuer = await profile();
    if (issuer.nit.isEmpty) {
      throw const ApiException(
        'Configura el NIT del responsable (documento config/issuer en Firestore) para guardar facturas.',
      );
    }
    final invoice = calculateInvoice(body, issuer);
    final delivery = {'archiveStatus': 'archived'};
    final ref = _col.doc();

    await _db.runTransaction((tx) async {
      if (requested.isNotEmpty) {
        final orderRef = _db.collection('serviceOrders').doc(requested);
        final order = (await tx.get(orderRef)).data();
        if (order == null ||
            (actor.role != Role.admin && order['createdBy'] != actor.uid)) {
          throw const ApiException('Orden técnica no encontrada.');
        }
        if (order['isInvoiced'] == true) {
          throw const ApiException('Esta orden ya tiene un cobro asociado.');
        }
        tx.update(orderRef, {
          'isInvoiced': true,
          'invoiceId': ref.id,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      tx.set(ref, {
        'issueDate': invoice['issueDate'],
        'issueTime': invoice['issueTime'],
        'currency': 'COP',
        'issuer': invoice['issuer'],
        'buyer': invoice['buyer'],
        'items': invoice['items'],
        'totals': invoice['totals'],
        'status': 'draft',
        'electronic': false,
        'sourceType': sourceType,
        'sourceId': requested.isEmpty ? null : requested,
        'paymentMethod': payment,
        'createdBy': actor.uid,
        'creatorName': actor.nombre,
        'createdAt': FieldValue.serverTimestamp(),
        'delivery': delivery,
      });
    });

    return CreatedInvoice.fromJson({
      'id': ref.id,
      'notice': _notice,
      'paymentMethod': payment,
      'invoice': invoice,
      'delivery': delivery,
    });
  });

  Future<void> remove(String id) => guard(() async {
    final ref = _col.doc(id);
    final data = (await ref.get()).data();
    if (data == null) throw const ApiException('Comprobante no encontrado.');
    if (data['electronic'] == true) {
      throw const ApiException(
        'Solo se pueden eliminar facturas que aún no hayan sido expedidas electrónicamente.',
      );
    }
    final batch = _db.batch()..delete(ref);
    final sourceId = data['sourceId'] as String?;
    if (sourceId != null) {
      batch.update(_db.collection('serviceOrders').doc(sourceId), {
        'isInvoiced': false,
        'invoiceId': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  });

  Future<Uint8List> pdf(String id) => guard(() async {
    final raw = await _raw(id);
    return buildInvoicePdf(
      id: id,
      invoice: Invoice.fromJson(raw),
      sourceType: '${raw['sourceType'] ?? ''}',
      paymentMethod: '${raw['paymentMethod'] ?? ''}',
      logo: await _logo(),
    );
  });

  Future<Map<String, dynamic>> _raw(String id) async {
    final snap = await _col.doc(id).get();
    if (snap.data() == null) {
      throw const ApiException('Comprobante no encontrado.');
    }
    return withId(snap);
  }

  Map<String, dynamic> _summary(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = withId(d);
    final buyer = (m['buyer'] as Map?) ?? const {};
    final totals = (m['totals'] as Map?) ?? const {};
    return {
      ...m,
      'buyerName': buyer['name'],
      'payable': totals['payable'],
      'createdAt': toDate(m['createdAt'])?.toIso8601String(),
    };
  }

  Future<Uint8List?> _logo() async {
    try {
      final d = await rootBundle.load('assets/img/rotvaga.png');
      return d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
    } catch (_) {
      return null;
    }
  }
}
