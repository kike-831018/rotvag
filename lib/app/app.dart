//lib/app/app.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'router.dart';
import 'theme.dart';

class RotVagApp extends ConsumerWidget {
  const RotVagApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        title: 'Rot Vag',
        theme: buildAppTheme(),
        routerConfig: ref.watch(routerProvider),
        locale: const Locale('es', 'CO'),
        supportedLocales: const [Locale('es', 'CO'), Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => Material(child: child!),
      );
}