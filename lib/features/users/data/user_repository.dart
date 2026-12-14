//lib/features/users/data/user_repository.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../core/firebase/firestore_utils.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/session/session.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.nombre,
    required this.email,
    required this.role,
    this.createdAt,
  });
  final String id, nombre, email;
  final Role role;
  final DateTime? createdAt;

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
    id: j['id'] as String,
    nombre: (j['nombre'] ?? '') as String,
    email: (j['email'] ?? '') as String,
    role: Role.parse(j['role'] as String?) ?? Role.tecnico,
    createdAt: toDate(j['createdAt']),
  );
}

class UserRepository {
  UserRepository(this._db);
  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection('users');

  Future<List<AppUser>> list() => guard(() async {
    final snap = await _col.get();
    final users = snap.docs.map((d) => AppUser.fromJson(withId(d))).toList();
    users.sort(
      (a, b) =>
          (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
    );
    return users;
  });

  /// [id] == null crea; si no, actualiza nombre y rol (correo y clave no se cambian desde el cliente).
  Future<void> save({
    String? id,
    required String nombre,
    required String email,
    required Role role,
    String? password,
  }) => guard(() async {
    if (id != null) {
      await _col.doc(id).update({'nombre': nombre.trim(), 'role': role.name});
      return;
    }
    final pass = password ?? '';
    if (pass.length < 12 || pass.length > 72) {
      throw const ApiException(
        'La contraseña debe tener entre 12 y 72 caracteres.',
      );
    }
    final cleanEmail = email.trim().toLowerCase();
    final uid = await _createAuthUser(cleanEmail, pass);
    await _col.doc(uid).set({
      'nombre': nombre.trim(),
      'email': cleanEmail,
      'role': role.name,
      'createdAt': FieldValue.serverTimestamp(),
    });
  });

  Future<void> sendPasswordReset(String email) => guard(
    () => FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim()),
  );

  Future<void> remove(String id) => guard(() => _col.doc(id).delete());

  Future<void> updateOwnName({required String uid, required String nombre}) =>
      guard(() async {
        final cleanName = nombre.trim();
        if (cleanName.isEmpty || cleanName.length > 120) {
          throw const ApiException(
            'El nombre es obligatorio y admite máximo 120 caracteres.',
          );
        }
        await _col.doc(uid).update({'nombre': cleanName});
      });

  Future<String> _createAuthUser(String email, String password) async {
    FirebaseApp app;
    try {
      app = Firebase.app('admin-create');
    } on FirebaseException {
      app = await Firebase.initializeApp(
        name: 'admin-create',
        options: Firebase.app().options,
      );
    }
    final auth = FirebaseAuth.instanceFor(app: app);
    try {
      final cred = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return cred.user!.uid;
    } finally {
      await auth.signOut();
    }
  }
}
