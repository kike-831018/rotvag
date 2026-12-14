import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../data/user_repository.dart';

final userRepositoryProvider = Provider(
  (ref) => UserRepository(ref.watch(firestoreProvider)),
);

final usersProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(userRepositoryProvider).list(),
);
