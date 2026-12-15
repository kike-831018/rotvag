import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/careers_vacancy.dart';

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
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Oportunidades laborales',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Explora las vacantes disponibles y envía tu hoja de vida en PDF. Google Forms puede pedirte iniciar sesión con una cuenta de Google.',
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('careersVacancies')
                  .where('active', isEqualTo: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('No se pudieron cargar las vacantes.'),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final vacancies =
                    snapshot.data!.docs
                        .map(CareersVacancy.fromDocument)
                        .toList()
                      ..sort((a, b) => a.title.compareTo(b.title));
                if (vacancies.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Por ahora no hay vacantes publicadas. Puedes enviar tu hoja de vida para futuras oportunidades.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: vacancies.length,
                  itemBuilder: (context, index) =>
                      _VacancyCard(vacancy: vacancies[index]),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: FilledButton.icon(
              onPressed: () => _openForm(context),
              icon: const Icon(Icons.upload_file_outlined),
              label: const Text('Enviar hoja de vida en PDF'),
            ),
          ),
        ],
      ),
    ),
  );
}

class _VacancyCard extends StatelessWidget {
  const _VacancyCard({required this.vacancy});
  final CareersVacancy vacancy;

  @override
  Widget build(BuildContext context) {
    final requirements = vacancy.requirements
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(vacancy.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (vacancy.location.isNotEmpty)
                  Chip(label: Text(vacancy.location)),
                if (vacancy.modality.isNotEmpty)
                  Chip(label: Text(vacancy.modality)),
                if (vacancy.employmentType.isNotEmpty)
                  Chip(label: Text(vacancy.employmentType)),
              ],
            ),
            if (vacancy.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(vacancy.description),
            ],
            if (requirements.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Requisitos', style: Theme.of(context).textTheme.titleSmall),
              for (final requirement in requirements)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('• $requirement'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
