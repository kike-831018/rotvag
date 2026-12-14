//lib/features/service_orders/data/service_order.dart

import 'package:rotvag/core/firebase/firestore_utils.dart';

const checklistLabels = <String, String>{
  'recepcion': 'Recepción e inspección visual',
  'inspeccion': 'Diagnóstico inicial',
  'limpieza': 'Limpieza realizada',
  'diagnostico': 'Hallazgo documentado',
  'reparacion': 'Reparación o ajuste realizado',
  'pruebas': 'Pruebas funcionales',
  'entrega': 'Equipo entregado y explicado',
};

const orderStatusLabels = <String, String>{
  'abierta': 'Abierta',
  'en_progreso': 'En progreso',
  'lista': 'Lista',
  'entregada': 'Entregada',
};

const chargeLineKindLabels = <String, String>{
  'part': 'Repuesto o material',
  'labor': 'Mano de obra',
  'other': 'Otro servicio',
};

List<String> parseLines(String text) => text
    .split(RegExp(r'\r?\n'))
    .map((p) => p.trim())
    .where((p) => p.isNotEmpty)
    .toList();

List<Map<String, Object>> checklistToJson(Map<String, bool> checks) => [
  for (final e in checks.entries) {'key': e.key, 'done': e.value},
];

class ServiceOrder {
  const ServiceOrder({
    required this.id,
    required this.customerName,
    required this.device,
    required this.kind,
    required this.checklist,
    required this.parts,
    this.chargeLines = const [],
    required this.status,
    required this.isInvoiced,
    this.customerEmail,
    this.customerPhone,
    this.serialNumber,
    this.visitAddress,
    this.notes,
    this.creatorName = '',
    this.createdAt,
  });

  final String id, customerName, device, kind, status, creatorName;
  final String? customerEmail, customerPhone, serialNumber, visitAddress, notes;
  final Map<String, bool> checklist;
  final List<String> parts;
  final List<ServiceChargeLine> chargeLines;
  final bool isInvoiced;
  final DateTime? createdAt;

  bool get isVisit => kind == 'visita';
  int get completed => checklist.values.where((d) => d).length;

  factory ServiceOrder.fromJson(Map<String, dynamic> j) => ServiceOrder(
    id: j['id'] as String,
    customerName: (j['customerName'] ?? '') as String,
    customerEmail: j['customerEmail'] as String?,
    customerPhone: j['customerPhone'] as String?,
    device: (j['device'] ?? '') as String,
    serialNumber: j['serialNumber'] as String?,
    visitAddress: j['visitAddress'] as String?,
    kind: (j['kind'] ?? 'taller') as String,
    checklist: {
      for (final k in checklistLabels.keys) k: false,
      for (final e in (j['checklist'] as List? ?? []))
        (e as Map)['key'] as String: e['done'] == true,
    },
    notes: j['notes'] as String?,
    parts: ((j['parts'] as List?) ?? []).map((e) => e as String).toList(),
    chargeLines: [
      for (final item in (j['chargeLines'] as List? ?? []))
        if (item is Map) ServiceChargeLine.fromJson(item),
    ],
    status: (j['status'] ?? 'abierta') as String,
    isInvoiced: j['isInvoiced'] == true,
    creatorName: (j['creatorName'] ?? '') as String,
    createdAt: toDate(j['createdAt']),
  );
}

class ServiceChargeLine {
  const ServiceChargeLine({
    required this.kind,
    required this.description,
    required this.quantity,
    this.unitPrice,
  });

  final String kind;
  final String description;
  final int quantity;
  final String? unitPrice;

  factory ServiceChargeLine.fromJson(Map<dynamic, dynamic> json) {
    final quantity = int.tryParse('${json['quantity']}') ?? 1;
    final price = json['unitPrice'];
    return ServiceChargeLine(
      kind: chargeLineKindLabels.containsKey(json['kind'])
          ? json['kind'] as String
          : 'other',
      description: json['description'] is String
          ? json['description'] as String
          : '',
      quantity: quantity < 1 ? 1 : quantity,
      unitPrice: price is String && price.trim().isNotEmpty ? price : null,
    );
  }

  Map<String, Object?> toJson() => {
    'kind': kind,
    'description': description.trim(),
    'quantity': quantity,
    'unitPrice': unitPrice?.trim().isNotEmpty == true
        ? unitPrice!.trim()
        : null,
  };
}
