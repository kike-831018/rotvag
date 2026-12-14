//lib/features/leads/presentation/leads_providers.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rotvag/core/firebase/firebase_providers.dart';

import '../data/lead.dart';
import '../data/leads_repository.dart';

final leadsRepositoryProvider = Provider(
  (r) => LeadsRepository(r.watch(firestoreProvider)),
);

typedef LeadsDashboard = ({
  List<Lead> leads,
  List<Client> clients,
  LeadMetrics metrics,
});

final leadsDashboardProvider = FutureProvider.autoDispose<LeadsDashboard>((
  ref,
) async {
  final repo = ref.watch(leadsRepositoryProvider);
  final (leads, clients, metrics) = await (
    repo.leads(),
    repo.clients(),
    repo.metrics(),
  ).wait;
  return (leads: leads, clients: clients, metrics: metrics);
});
