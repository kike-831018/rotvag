//lib/core/session/session.dart

enum Role {
  admin,
  tecnico,
  tendero;

  static Role? parse(String? v) {
    for (final r in Role.values) {
      if (r.name == v) return r;
    }
    return null;
  }

  String get label => switch (this) {
        Role.admin => 'Administrador',
        Role.tecnico => 'Técnico',
        Role.tendero => 'Tendero',
      };
}

class Session {
  const Session({required this.uid, required this.email, required this.nombre, required this.role});
  final String uid, email, nombre;
  final Role role;
}