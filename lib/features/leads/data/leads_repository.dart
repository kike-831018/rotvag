//lib/features/leads/data/leads_repository.dart

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firebase/firestore_utils.dart';
import '../../../core/network/api_exception.dart';
import 'lead.dart';

class LeadsRepository {
  LeadsRepository(this._db);
  final FirebaseFirestore _db;

  /// Público (sin sesión). Las reglas exigen privacidad + contrato y versiones vigentes.
  Future<void> submit({
    required String nombre,
    required String email,
    required String tipo,
    required String plan,
    required String mensaje,
    required List<String> consents,
  }) => guard(() async {
    final legal = await _db.collection('config').doc('legal').get();
    final versions = Map<String, dynamic>.from(
      (legal.data()?['versions'] as Map?) ?? {},
    );
    await _db.collection('leads').add({
      'nombre': nombre.trim(),
      'email': email.trim().toLowerCase(),
      'tipo': tipo,
      'plan': plan,
      'mensaje': mensaje.trim(),
      'estado': 'validado',
      'consents': consents,
      'legalVersions': {for (final c in consents) c: versions[c]},
      'createdAt': FieldValue.serverTimestamp(),
    });
  });

  Future<List<Lead>> leads() => guard(() async {
    final snap = await _db
        .collection('leads')
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs.map((d) => Lead.fromJson(withId(d))).toList();
  });

  Future<List<Client>> clients() => guard(() async {
    final snap = await _db
        .collection('clients')
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs.map((d) => Client.fromJson(d.data())).toList();
  });

  Future<LeadMetrics> metrics() => guard(() async {
    final leads = _db.collection('leads');
    final r = await Future.wait([
      leads.count().get(),
      leads.where('estado', isEqualTo: 'validado').count().get(),
      leads.where('estado', isEqualTo: 'activo').count().get(),
    ]);
    return LeadMetrics(
      totales: r[0].count ?? 0,
      pendientes: r[1].count ?? 0,
      activos: r[2].count ?? 0,
    );
  });

  Future<void> activate(String id) => guard(
    () => _db.runTransaction((tx) async {
      final ref = _db.collection('leads').doc(id);
      final d = (await tx.get(ref)).data();
      if (d == null) throw const ApiException('Solicitud no encontrada.');
      if (d['estado'] != 'validado') {
        throw const ApiException('El lead no ha pasado la validación legal');
      }
      tx.set(_db.collection('clients').doc(), {
        'nombre': d['nombre'],
        'email': d['email'],
        'tipo': d['tipo'],
        'plan': d['plan'],
        'estado': 'activo',
        'leadId': id,
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.update(ref, {'estado': 'activo'});
    }),
  );

  Future<void> remove(String id) =>
      guard(() => _db.collection('leads').doc(id).delete());
}
