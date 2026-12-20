import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rotvag/core/firebase/firebase_providers.dart';
import '../data/plan_prices_repository.dart';

final planPricesRepositoryProvider = Provider(
  (ref) => PlanPricesRepository(ref.watch(firestoreProvider)),
);

final planPricesProvider = FutureProvider<Map<String, int>>(
  (ref) => ref.watch(planPricesRepositoryProvider).read(),
);
