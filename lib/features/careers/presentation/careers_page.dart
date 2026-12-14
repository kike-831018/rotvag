import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

const careersFormUrl =
    'https://docs.google.com/forms/d/e/1FAIpQLScecLwTXumXaFp7-Eg3q3cjDkcKv0vGJRJaxSTXkiIYdw9QZA/viewform?usp=publish-editor';

final _careersEnabledProvider = FutureProvider.autoDispose<bool>((ref) async {
  final legal = await FirebaseFirestore.instance
      .collection('config')
      .doc('legal')
      .get();
  final settings = legal.data();
  return settings?['careersEnabled'] == true &&
      settings?['careersPrivacyReady'] == true &&
      settings?['careersConsentConfigured'] == true;
});

class CareersPage extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(_careersEnabledProvider);
    return Scaffold(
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
                    enabled.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (error, _) => Text(
                        'No se pudo verificar si se reciben postulaciones: $error',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      data: (isEnabled) => isEnabled
                          ? FilledButton.icon(
                              onPressed: () => _openForm(context),
                              icon: const Icon(Icons.open_in_new),
                              label: const Text(
                                'Abrir formulario de postulación',
                              ),
                            )
                          : const Text(
                              'La recepción de hojas de vida está desactivada hasta completar el aviso, configurar el consentimiento en Google Forms y habilitar la recepción de forma expresa.',
                            ),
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
}
