import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

const careersFormUrl =
    'https://docs.google.com/forms/d/e/1FAIpQLScecLwTXumXaFp7-Eg3q3cjDkcKv0vGJRJaxSTXkiIYdw9QZA/viewform?usp=dialog';

class CareersPage extends StatelessWidget {
  const CareersPage({super.key});

  Future<void> _openForm(BuildContext context) async {
    final opened = await launchUrl(
      Uri.parse(careersFormUrl),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el formulario.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Trabaje con nosotros')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.work_outline,
                    size: 48,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Construyamos soluciones juntos',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Completa el formulario y adjunta tu hoja de vida en PDF. '
                    'Para cargar el archivo, debes iniciar sesión con una cuenta de Google.',
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => context.push('/legal/postulaciones'),
                      child: const Text(
                        'Leer aviso para postulantes (borrador)',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _openForm(context),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Abrir formulario de postulación'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
