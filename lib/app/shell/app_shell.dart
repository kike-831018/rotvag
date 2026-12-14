//lib/app/shell/app_shell.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../shared/widgets/brand_logo.dart';
import '../theme.dart';
import 'nav_items.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider).value;
    if (session == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final items = navItemsFor(session.role);
    final current = currentItem(items, location);
    final title = current?.label ?? 'Panel';
    final menu = _NavMenu(session: session, items: items, current: current);

    if (MediaQuery.sizeOf(context).width >= 900) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(width: 264, child: menu),
            Expanded(
              child: Column(
                children: [
                  Material(
                    color: Colors.white,
                    elevation: 2,
                    child: SizedBox(
                      height: 64,
                      width: double.infinity,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      drawer: Drawer(child: menu),
      body: child,
    );
  }
}

class _NavMenu extends ConsumerWidget {
  const _NavMenu({
    required this.session,
    required this.items,
    required this.current,
  });
  final Session session;
  final List<NavItem> items;
  final NavItem? current;

  void _go(BuildContext context, String path) {
    Scaffold.maybeOf(context)?.closeDrawer();
    context.go(path);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = session.nombre.isEmpty ? session.email : session.nombre;
    return Material(
      color: AppColors.primary,
      child: SafeArea(
        child: ListTileTheme(
          textColor: Colors.white,
          iconColor: Colors.white,
          selectedColor: AppColors.secondary,
          selectedTileColor: const Color(0x1FFFFFFF),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 264,
                height: 132,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const BrandLogo(
                      width: 240,
                      height: 108,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
                child: Text(
                  session.role.label,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
              const Divider(color: Colors.white24, height: 1),
              Expanded(
                child: ListView(
                  children: [
                    for (final i in items)
                      ListTile(
                        leading: Icon(i.icon),
                        title: Text(i.label),
                        selected: i == current,
                        onTap: () => _go(context, i.path),
                      ),
                  ],
                ),
              ),
              const Divider(color: Colors.white24, height: 1),
              ListTile(
                leading: const Icon(Icons.public),
                title: const Text('Sitio público'),
                onTap: () => _go(context, '/'),
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Cerrar sesión'),
                onTap: () => ref.read(authControllerProvider.notifier).logout(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
