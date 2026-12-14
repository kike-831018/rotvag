//lib/features/invoicing/presentation/invoicing_providers.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/invoice.dart';
import '../data/invoicing_repository.dart';

final invoicingRepositoryProvider = Provider(
  (r) =>
      InvoicingRepository(r.watch(firestoreProvider), () => requireSession(r)),
);

final issuerProvider = FutureProvider.autoDispose(
  (r) => r.watch(invoicingRepositoryProvider).profile(),
);

final draftsProvider = FutureProvider.autoDispose<List<DraftSummary>>((r) {
  r.watch(authControllerProvider);
  return r.watch(invoicingRepositoryProvider).list();
});
