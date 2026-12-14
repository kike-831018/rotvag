//lib/features/tickets/data/tickets_repository.dart

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firebase/firestore_utils.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/session/session.dart';
import 'ticket.dart';

const ticketStates = ['abierto', 'en_progreso', 'esperando_cliente', 'cerrado'];

class TicketsRepository {
  TicketsRepository(this._db, this._actor);
  final FirebaseFirestore _db;
  final Session Function() _actor;
  CollectionReference<Map<String, dynamic>> get _tickets =>
      _db.collection('tickets');

  Future<List<Ticket>> list() => guard(() async {
    final actor = _actor();
    Query<Map<String, dynamic>> q = _tickets;
    if (actor.role != Role.admin) {
      q = q.where('tecnicoId', isEqualTo: actor.uid);
    }
    final list = (await q.get()).docs
        .map((d) => Ticket.fromJson(withId(d)))
        .toList();
    list.sort(
      (a, b) =>
          (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
    );
    return list;
  });

  Future<List<TicketMessage>> messages(String id) => guard(() async {
    final snap = await _tickets
        .doc(id)
        .collection('messages')
        .orderBy('createdAt')
        .get();
    return snap.docs.map((d) => TicketMessage.fromJson(d.data())).toList();
  });

  Future<void> sendMessage(String id, String mensaje) => guard(() async {
    final text = mensaje.trim();
    if (text.isEmpty || text.length > 2000) {
      throw const ApiException('Mensaje vacío o demasiado largo');
    }
    final actor = _actor();
    await _tickets.doc(id).collection('messages').add({
      'mensaje': text,
      'autorRol': actor.role.name,
      'autorId': actor.uid,
      'autorNombre': actor.nombre,
      'createdAt': FieldValue.serverTimestamp(),
    });
  });

  Future<void> setEstado(String id, String estado) => guard(() async {
    if (!ticketStates.contains(estado)) {
      throw const ApiException('Estado inválido');
    }
    final actor = _actor();
    final batch = _db.batch();
    batch.update(_tickets.doc(id), {
      'estado': estado,
      'updatedAt': FieldValue.serverTimestamp(),
      'closedAt': estado == 'cerrado'
          ? FieldValue.serverTimestamp()
          : FieldValue.delete(),
    });
    batch.set(_db.collection('auditLogs').doc(), {
      'action': 'Cambio de estado de ticket',
      'role': actor.role.name,
      'userId': actor.uid,
      'resource': 'tickets/$id',
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  });
}
