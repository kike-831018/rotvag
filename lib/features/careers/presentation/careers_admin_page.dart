import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'careers_page.dart';

const _careersEditorUrl =
    'https://docs.google.com/forms/d/1FAIpQLScecLwTXumXaFp7-Eg3q3cjDkcKv0vGJRJaxSTXkiIYdw9QZA/edit';

class CareersAdminPage extends StatelessWidget {
  const CareersAdminPage({super.key});

  Future<void> _open(BuildContext context, String url) async {
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el enlace de Google.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Postulaciones y hojas de vida',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Google Forms guarda las respuestas y recibe los PDF en el Drive de la cuenta propietaria. '
                  'Administra las respuestas y los archivos desde esa cuenta. Antes de recibir postulaciones, completa y aprueba el aviso para candidatos, configura una autorización expresa en el formulario y define el plazo de eliminación.',
                ),
                const SizedBox(height: 8),
                const Text(
                  'El botón público de RotVag abre el formulario directamente. Para pausar la recepción, desactiva “Aceptar respuestas” en Google Forms; el sitio no controla ese estado. Confirma que el formulario tenga autorización expresa y que el aviso y el plazo de conservación estén completos antes de recibir hojas de vida.',
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => _open(context, _careersEditorUrl),
                  icon: const Icon(Icons.settings_outlined),
                  label: const Text('Administrar formulario y respuestas'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _open(context, careersFormUrl),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Abrir formulario público'),
                ),
                const SizedBox(height: 8),
                Text(
                  'Si no tienes permiso de edición, inicia sesión en la cuenta Google propietaria del formulario.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
