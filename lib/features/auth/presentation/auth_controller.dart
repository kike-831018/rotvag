//lib/features/auth/presentation/auth_controller.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../../core/firebase/firestore_utils.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/session/session.dart';

import 'package:flutter/foundation.dart' show kDebugMode;

final authControllerProvider = AsyncNotifierProvider<AuthController, Session?>(
  AuthController.new,
);

/// Sesión actual o UnauthorizedException (para los repositorios).
Session requireSession(Ref ref) =>
    ref.read(authControllerProvider).value ??
    (throw const UnauthorizedException());

class AuthController extends AsyncNotifier<Session?> {
  FirebaseAuth get _auth => ref.read(firebaseAuthProvider);
  FirebaseFirestore get _db => ref.read(firestoreProvider);

  @override
  Future<Session?> build() async {
    final first = await _auth.authStateChanges().first;
    final sub = _auth.authStateChanges().skip(1).listen((user) async {
      state = AsyncData(await _sessionFor(user));
    });
    ref.onDispose(sub.cancel);
    return _sessionFor(first);
  }

  Future<Session?> _sessionFor(User? user, {bool strict = false}) async {
    if (user == null) return null;
    try {
      final data = (await _db.collection('users').doc(user.uid).get()).data();
      if (data == null) {
        if (!strict) return null;
        throw ApiException(
          kDebugMode
              ? 'Tu usuario existe en Authentication pero no tiene perfil en Firestore. '
                    'Crea el documento users/${user.uid} con nombre, email, role y createdAt.'
              : 'Tu usuario no tiene un perfil asignado. Contacta al administrador.',
        );
      }
      final role = Role.parse(data['role'] as String?);
      if (role == null) {
        if (!strict) return null;
        throw ApiException(
          kDebugMode
              ? 'El perfil tiene un rol inválido ("${data['role']}"). Debe ser admin, tecnico o tendero, en minúsculas.'
              : 'Tu perfil tiene un rol inválido. Contacta al administrador.',
        );
      }
      return Session(
        uid: user.uid,
        email: user.email ?? '',
        nombre: (data['nombre'] ?? '') as String,
        role: role,
      );
    } on FirebaseException catch (e) {
      if (!strict) return null;
      throw ApiException(
        kDebugMode
            ? 'No se pudo leer tu perfil en Firestore (${e.code}). '
                  '${e.code == 'permission-denied' ? 'Despliega firestore.rules con: firebase deploy --only firestore' : ''}'
            : 'No se pudo cargar tu perfil. Intenta de nuevo.',
      );
    }
  }

  Future<void> login(String email, String password) => guard(() async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    try {
      state = AsyncData(await _sessionFor(cred.user, strict: true));
    } on ApiException {
      await _auth.signOut();
      rethrow;
    }
  });

  Future<void> logout() async {
    await _auth.signOut();
    state = const AsyncData(null);
  }

  Future<void> refreshProfile() async {
    state = AsyncData(await _sessionFor(_auth.currentUser, strict: true));
  }
}
