import 'package:cloud_firestore/cloud_firestore.dart';

const defaultPlanPrices = <String, int>{
  'rotundo-digital': 39900,
  'vagabundo-digital': 69900,
  'rotundo-vagabundo': 99900,
  'rot-vag-empresarial': 0,
  'otros-vagabundos-soporte': 30000,
  'otros-vagabundos-instalaciones': 30000,
};

class PlanPricesRepository {
  PlanPricesRepository(this._db);
  final FirebaseFirestore _db;
  DocumentReference<Map<String, dynamic>> get _doc =>
      _db.collection('config').doc('planPrices');

  Future<Map<String, int>> read() async {
    final snapshot = await _doc.get();
    final data = snapshot.data();
    return {
      for (final entry in defaultPlanPrices.entries)
        entry.key: data?[entry.key] is int && (data![entry.key] as int) >= 0
            ? data[entry.key] as int
            : entry.value,
    };
  }

  Future<void> save(Map<String, int> prices, String uid) => _doc.set({
    ...prices,
    'updatedAt': FieldValue.serverTimestamp(),
    'updatedBy': uid,
  });
}
