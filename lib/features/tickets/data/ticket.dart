//lib/features/tickets/data/ticket.dart

import '../../../core/firebase/firestore_utils.dart';

class Ticket {
  const Ticket({
    required this.id,
    required this.titulo,
    required this.cliente,
    required this.prioridad,
    required this.estado,
    this.descripcion = '',
    this.tecnicoNombre = '',
    this.assigned = false,
    this.pendingReason = '',
    this.slaDeadline,
    this.createdAt,
  });
  final String id, titulo, cliente, prioridad, estado, descripcion, tecnicoNombre;
  final bool assigned;
  final String pendingReason;
  final DateTime? slaDeadline, createdAt;

  bool get slaIncumplido =>
      slaDeadline != null &&
      estado != 'cerrado' &&
      DateTime.now().isAfter(slaDeadline!);

  factory Ticket.fromJson(Map<String, dynamic> j) => Ticket(
    id: j['id'] as String,
    titulo: (j['titulo'] ?? '') as String,
    cliente: (j['clienteNombre'] ?? '-') as String,
    prioridad: (j['prioridad'] ?? '') as String,
    estado: (j['estado'] ?? '') as String,
    descripcion: (j['descripcion'] ?? '') as String,
    tecnicoNombre: (j['tecnicoNombre'] ?? '') as String,
    assigned: (j['tecnicoId'] as String?)?.isNotEmpty == true,
    pendingReason: (j['pendingReason'] ?? '') as String,
    slaDeadline: toDate(j['slaDeadline']),
    createdAt: toDate(j['createdAt']),
  );
}

class TicketMessage {
  const TicketMessage({
    required this.autor,
    required this.rol,
    required this.mensaje,
    this.createdAt,
  });
  final String autor, rol, mensaje;
  final DateTime? createdAt;

  factory TicketMessage.fromJson(Map<String, dynamic> j) {
    final rol = (j['autorRol'] ?? '') as String;
    return TicketMessage(
      autor: ((j['autorNombre'] ?? rol) as String),
      rol: rol,
      mensaje: (j['mensaje'] ?? '') as String,
      createdAt: toDate(j['createdAt']),
    );
  }
}
