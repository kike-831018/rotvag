//lib/app/router.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/session/session.dart';
import '../features/admin/presentation/admin_home_page.dart';
import '../features/admin/presentation/operations_page.dart';
import '../features/admin/presentation/plan_prices_page.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/invoicing/presentation/invoicing_page.dart';
import '../features/invoicing/presentation/issuer_settings_page.dart';
import '../features/landing/presentation/landing_page.dart';
import '../features/careers/presentation/careers_page.dart';
import '../features/careers/presentation/careers_admin_page.dart';
import '../features/leads/presentation/contact_page.dart';
import '../features/leads/presentation/leads_page.dart';
import '../features/legal/data/legal_doc.dart';
import '../features/legal/presentation/legal_page.dart';
import '../features/service_orders/presentation/service_orders_page.dart';
import '../features/technical_report/presentation/acta_page.dart';
import '../features/technical_report/presentation/store_reception_page.dart';
import '../features/technical_report/presentation/scan_store_reception_page.dart';
import '../features/technician/presentation/technician_home_page.dart';
import '../features/tickets/presentation/tickets_page.dart';
import '../features/users/presentation/users_page.dart';
import '../features/users/presentation/my_profile_page.dart';
import 'shell/app_shell.dart';

const _home = {
  Role.admin: '/admin',
  Role.tecnico: '/tecnico',
  Role.tendero: '/facturacion',
};

/// Prefijo de ruta -> roles permitidos (misma matriz que las reglas de Firestore).
const _guards = <String, Set<Role>>{
  '/admin': {Role.admin},
  '/tecnico': {Role.admin, Role.tecnico},
  '/facturacion': {Role.admin, Role.tecnico, Role.tendero},
  '/tendero': {Role.tendero},
};

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);

  return GoRouter(
    refreshListenable: refresh,
    errorBuilder: (context, state) => const _NotFoundPage(),
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      if (auth.isLoading) return null;
      final session = auth.value;
      final loc = state.matchedLocation;
      final isPublic =
          loc == '/' ||
          loc == '/login' ||
          loc == '/contacto' ||
          loc == '/trabaje-con-nosotros' ||
          loc.startsWith('/legal/');

      if (session == null) return isPublic ? null : '/login';
      if (loc == '/login') return _home[session.role];
      for (final e in _guards.entries) {
        if (loc.startsWith(e.key) && !e.value.contains(session.role)) {
          return _home[session.role];
        }
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const LandingPage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(
        path: '/contacto',
        builder: (_, state) =>
            ContactPage(initialPlan: state.uri.queryParameters['plan']),
      ),
      GoRoute(
        path: '/trabaje-con-nosotros',
        builder: (_, _) => const CareersPage(),
      ),
      GoRoute(
        path: '/legal/:doc',
        builder: (_, state) {
          final doc = LegalDoc.fromSlug(state.pathParameters['doc']);
          return doc == null
              ? const _NotFoundPage()
              : LegalPage(key: ValueKey(doc), doc: doc);
        },
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(path: '/admin', builder: (_, _) => const AdminHomePage()),
          GoRoute(
            path: '/admin/tickets',
            builder: (_, _) => const TicketsPage(),
          ),
          GoRoute(path: '/admin/leads', builder: (_, _) => const LeadsPage()),
          GoRoute(
            path: '/admin/operaciones',
            builder: (_, _) => const OperationsPage(),
          ),
          GoRoute(
            path: '/admin/usuarios',
            builder: (_, _) => const UsersPage(),
          ),
          GoRoute(
            path: '/admin/postulaciones',
            builder: (_, _) => const CareersAdminPage(),
          ),
          GoRoute(
            path: '/admin/emisor',
            builder: (_, _) => const IssuerSettingsPage(),
          ),
          GoRoute(
            path: '/admin/planes',
            builder: (_, _) => const PlanPricesPage(),
          ),
          GoRoute(path: '/perfil', builder: (_, _) => const MyProfilePage()),
          GoRoute(
            path: '/tecnico',
            builder: (_, _) => const TechnicianHomePage(),
          ),
          GoRoute(
            path: '/tecnico/tickets',
            builder: (_, _) => const TicketsPage(),
          ),
          GoRoute(
            path: '/tendero/tickets',
            builder: (_, _) => const TicketsPage(),
          ),
          GoRoute(
            path: '/tecnico/ordenes',
            builder: (_, _) => const ServiceOrdersPage(),
          ),
          GoRoute(path: '/tecnico/acta', builder: (_, _) => const ActaPage()),
          GoRoute(path: '/tecnico/recepcion', builder: (_, _) => const ScanStoreReceptionPage()),
          GoRoute(path: '/admin/recepcion', builder: (_, _) => const StoreReceptionPage()),
          GoRoute(
            path: '/facturacion',
            builder: (_, state) => InvoicingPage(
              initialOrderId: state.uri.queryParameters['orden'],
            ),
          ),
        ],
      ),
    ],
  );
});

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Esta página no existe.'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => context.go('/'),
            child: const Text('Ir al inicio'),
          ),
        ],
      ),
    ),
  );
}
