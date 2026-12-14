//lib/features/leads/data/lead.dart

class Lead {
  const Lead({
    required this.id,
    required this.nombre,
    required this.email,
    required this.tipo,
    required this.plan,
    required this.estado,
    required this.consents,
  });
  final String id;
  final String nombre, email, tipo, plan, estado;
  final Set<String> consents;

  factory Lead.fromJson(Map<String, dynamic> j) => Lead(
    id: (j['id'] as String),
    nombre: (j['nombre'] ?? '') as String,
    email: (j['email'] ?? '') as String,
    tipo: (j['tipo'] ?? '') as String,
    plan: (j['plan'] ?? '') as String,
    estado: (j['estado'] ?? '') as String,
    consents: ((j['consents'] as List?) ?? []).map((c) => '$c').toSet(),
  );

  bool get canActivate => estado == 'validado';
  bool get legalOk => consents.containsAll(const ['privacidad', 'contrato']);
  String get legalLabel {
    if (consents.isEmpty) return 'Sin consentimiento';
    if (!consents.contains('privacidad')) return 'Falta privacidad';
    if (!consents.contains('contrato')) return 'Falta contrato';
    return 'Legal OK';
  }
}

class Client {
  const Client({
    required this.nombre,
    required this.email,
    required this.tipo,
    required this.plan,
    required this.estado,
  });
  final String nombre, email, tipo, plan, estado;

  factory Client.fromJson(Map<String, dynamic> j) => Client(
    nombre: (j['nombre'] ?? '') as String,
    email: (j['email'] ?? '') as String,
    tipo: (j['tipo'] ?? '') as String,
    plan: (j['plan'] ?? '') as String,
    estado: (j['estado'] ?? '') as String,
  );
}

class LeadMetrics {
  const LeadMetrics({
    required this.totales,
    required this.pendientes,
    required this.activos,
  });
  final int totales, pendientes, activos;

  factory LeadMetrics.fromJson(Map<String, dynamic> j) => LeadMetrics(
    totales: (j['leadsTotales'] as num?)?.toInt() ?? 0,
    pendientes: (j['pendientes'] as num?)?.toInt() ?? 0,
    activos: (j['activos'] as num?)?.toInt() ?? 0,
  );
}
