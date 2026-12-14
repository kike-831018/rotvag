//lib/core/firebase/firestore_utils.dart

import 'package:cloud_firestore/cloud_firestore.dart';

import '../network/api_exception.dart';

DateTime? toDate(Object? v) =>
    v is Timestamp ? v.toDate() : (v is String ? DateTime.tryParse(v) : null);

Map<String, dynamic> withId(DocumentSnapshot<Map<String, dynamic>> d) => {
  ...?d.data(),
  'id': d.id,
};

Future<T> guard<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on FirebaseException catch (e) {
    throw ApiException(
      e.plugin == 'firebase_auth'
          ? _authMessage(e.code)
          : _storeMessage(e.code),
    );
  }
}

String _authMessage(String code) => switch (code) {
  'invalid-credential' ||
  'wrong-password' ||
  'user-not-found' ||
  'invalid-email' => 'Credenciales inválidas',
  'too-many-requests' => 'Demasiados intentos. Intenta más tarde.',
  'network-request-failed' => 'No se pudo conectar con el servidor.',
  'email-already-in-use' => 'Ya existe un usuario con ese correo.',
  'weak-password' => 'La contraseña es demasiado débil.',
  'user-disabled' => 'Este usuario está deshabilitado.',
  _ => 'No se pudo completar la operación.',
};

String _storeMessage(String code) => switch (code) {
  'permission-denied' => 'No tienes permiso para realizar esta acción.',
  'unavailable' => 'No se pudo conectar con el servidor.',
  'not-found' => 'El registro no existe.',
  _ => 'Ocurrió un error inesperado.',
};
