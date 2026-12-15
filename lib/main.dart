// lib/main.dart

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await initializeDateFormatting('es_CO');
  } catch (e, st) {
    debugPrint('Error de arranque: $e\n$st');
    runApp(_StartupError('$e'));
    return;
  }
  runApp(const ProviderScope(child: RotVagApp()));
}

class _StartupError extends StatelessWidget {
  const _StartupError(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: const Color(0xFFFFFFFF),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'No se pudo iniciar la aplicación.\n\n$message',
          style: const TextStyle(
            color: Color(0xFFA12622),
            fontSize: 16,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    ),
  );
}


git add .
git commit -m "Correcion en el lottie"
git remote add origin https://github.com/kike-831018/rotvag.git
git push -u origin main