import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

String currentReceiptMonth([DateTime? date]) {
  final d = date ?? DateTime.now();
  return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';
}

class InventoryReceiptRepository {
  InventoryReceiptRepository(this._db);
  final FirebaseFirestore _db;
  DocumentReference<Map<String, dynamic>> get _config =>
      _db.collection('config').doc('storeReception');
  CollectionReference<Map<String, dynamic>> get _acts =>
      _db.collection('inventoryActas');

  Future<String?> tokenForCurrentMonth() async {
    final data = (await _config.get()).data();
    final month = currentReceiptMonth();
    if (data == null || data['month'] != month) return null;
    final token = data['token'];
    return token is String ? token : null;
  }

  Future<String> generateMonthToken(String uid) async {
    final month = currentReceiptMonth();
    final random = Random.secure();
    final token = List.generate(
      32,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await _config.set({
      'month': month,
      'token': token,
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return token;
  }

  Future<void> saveActa({
    required String technicianId,
    required String technicianName,
    required String customerName,
    required String device,
    required String serial,
    required String inventory,
    required String interventionDate,
  }) => _acts.add({
    'technicianId': technicianId,
    'technicianName': technicianName,
    'customerName': customerName,
    'device': device,
    'serial': serial,
    'inventory': inventory,
    'interventionDate': interventionDate,
    'month': currentReceiptMonth(),
    'receivedAtStore': false,
    'createdAt': FieldValue.serverTimestamp(),
  });

  Future<int> receiveTechnicianActs({
    required String technicianId,
    required String scannedValue,
  }) async {
    final month = currentReceiptMonth();
    final data = (await _config.get()).data();
    final token = data?['token'] as String?;
    final expected = 'rotvag-store-reception:$month:$token';
    if (data?['month'] != month || scannedValue != expected) {
      throw StateError('El QR no corresponde al código vigente de este mes.');
    }
    final snapshot = await _acts
        .where('technicianId', isEqualTo: technicianId)
        .where('month', isEqualTo: month)
        .where('receivedAtStore', isEqualTo: false)
        .get();
    final chunks = [
      for (var i = 0; i < snapshot.docs.length; i += 400)
        snapshot.docs.skip(i).take(400),
    ];
    for (final chunk in chunks) {
      final batch = _db.batch();
      for (final doc in chunk) {
        batch.update(doc.reference, {
          'receivedAtStore': true,
          'receivedAt': FieldValue.serverTimestamp(),
          'receiptMonth': month,
          'receiptToken': token,
        });
      }
      await batch.commit();
    }
    return snapshot.docs.length;
  }
}
