import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/careers_vacancy.dart';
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

  Future<void> _editVacancy(
    BuildContext context, {
    CareersVacancy? vacancy,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _VacancyEditorDialog(vacancy: vacancy),
    );
  }

  Future<void> _setActive(
    BuildContext context,
    CareersVacancy vacancy,
    bool active,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('careersVacancies')
          .doc(vacancy.id)
          .update({
            'active': active,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo actualizar la vacante: $error')),
        );
      }
    }
  }

  Future<void> _setApplicationsOpen(
    BuildContext context,
    bool acceptingApplications,
  ) async {
    try {
      await FirebaseFirestore.instance.collection('config').doc('careers').set({
        'acceptingApplications': acceptingApplications,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No se pudo cambiar la recepción de hojas de vida: $error',
            ),
          ),
        );
      }
    }
  }

  Future<void> _delete(BuildContext context, CareersVacancy vacancy) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar vacante'),
        content: Text('¿Eliminar “${vacancy.title}”?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await FirebaseFirestore.instance
          .collection('careersVacancies')
          .doc(vacancy.id)
          .delete();
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo eliminar la vacante: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('careersVacancies')
          .snapshots(),
      builder: (context, snapshot) {
        final vacancies =
            snapshot.data?.docs.map(CareersVacancy.fromDocument).toList() ?? []
              ..sort((a, b) => a.title.compareTo(b.title));
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Vacantes y postulaciones',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Crea vacantes y publícalas en “Trabaje con nosotros”. El formulario de Google recibe las hojas de vida PDF y guarda las respuestas en el Drive de su cuenta propietaria.',
                ),
                const SizedBox(height: 8),
                const Text(
                  'Agrega en Google Forms una pregunta obligatoria para que la persona indique a qué vacante se postula. Desde aquí puedes abrir o cerrar la recepción de hojas de vida; el cambio se refleja en la página pública.',
                ),
                const SizedBox(height: 16),
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('config')
                      .doc('careers')
                      .snapshots(),
                  builder: (context, settingsSnapshot) {
                    final acceptingApplications =
                        settingsSnapshot.data
                            ?.data()?['acceptingApplications'] ==
                        true;
                    return Card(
                      child: SwitchListTile(
                        secondary: Icon(
                          acceptingApplications
                              ? Icons.mark_email_read_outlined
                              : Icons.pause_circle_outline,
                        ),
                        title: const Text('Habilitar formulario en el sitio'),
                        subtitle: Text(
                          acceptingApplications
                              ? 'La página permite abrir el formulario.'
                              : 'La página muestra que la recepción está cerrada.',
                        ),
                        value: acceptingApplications,
                        onChanged: settingsSnapshot.hasError
                            ? null
                            : (value) => _setApplicationsOpen(context, value),
                      ),
                    );
                  },
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Este control habilita o deshabilita el botón del sitio. Para bloquear también el enlace directo, desactiva “Aceptar respuestas” en Google Forms.',
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _editVacancy(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Agregar vacante'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _open(context, _careersEditorUrl),
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Editar formulario y respuestas'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _open(context, careersFormUrl),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Ver formulario público'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (snapshot.hasError)
                  Text('No se pudieron cargar las vacantes: ${snapshot.error}'),
                if (!snapshot.hasData && !snapshot.hasError)
                  const Center(child: CircularProgressIndicator()),
                if (snapshot.hasData && vacancies.isEmpty)
                  const Text('Aún no has creado vacantes.'),
                for (final vacancy in vacancies)
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          title: Text(vacancy.title),
                          subtitle: Text(
                            [
                              vacancy.location,
                              vacancy.modality,
                              vacancy.employmentType,
                            ].where((value) => value.isNotEmpty).join(' · '),
                          ),
                          trailing: Wrap(
                            children: [
                              IconButton(
                                tooltip: 'Editar vacante',
                                onPressed: () =>
                                    _editVacancy(context, vacancy: vacancy),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Eliminar vacante',
                                onPressed: () => _delete(context, vacancy),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        ),
                        SwitchListTile(
                          title: Text(vacancy.active ? 'Publicada' : 'Oculta'),
                          value: vacancy.active,
                          onChanged: (value) =>
                              _setActive(context, vacancy, value),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  'Google Forms maneja su propia recepción de respuestas. Para pausarla, desactiva “Aceptar respuestas” en Forms.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _VacancyEditorDialog extends StatefulWidget {
  const _VacancyEditorDialog({this.vacancy});
  final CareersVacancy? vacancy;

  @override
  State<_VacancyEditorDialog> createState() => _VacancyEditorDialogState();
}

class _VacancyEditorDialogState extends State<_VacancyEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.vacancy?.title ?? '');
  late final _description = TextEditingController(
    text: widget.vacancy?.description ?? '',
  );
  late final _requirements = TextEditingController(
    text: widget.vacancy?.requirements ?? '',
  );
  late final _location = TextEditingController(
    text: widget.vacancy?.location ?? '',
  );
  late final _modality = TextEditingController(
    text: widget.vacancy?.modality ?? '',
  );
  late final _employmentType = TextEditingController(
    text: widget.vacancy?.employmentType ?? '',
  );
  late bool _active = widget.vacancy?.active ?? false;
  bool _saving = false;

  @override
  void dispose() {
    for (final controller in [
      _title,
      _description,
      _requirements,
      _location,
      _modality,
      _employmentType,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final firestore = FirebaseFirestore.instance;
    final values = {
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'requirements': _requirements.text.trim(),
      'location': _location.text.trim(),
      'modality': _modality.text.trim(),
      'employmentType': _employmentType.text.trim(),
      'active': _active,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    try {
      if (widget.vacancy == null) {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid == null) throw StateError('Inicia sesión como administrador.');
        await firestore.collection('careersVacancies').add({
          ...values,
          'createdBy': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        await firestore
            .collection('careersVacancies')
            .doc(widget.vacancy!.id)
            .update(values);
      }
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo guardar la vacante: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _optionalText(String? value, int max) =>
      (value ?? '').length > max ? 'Máximo $max caracteres' : null;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.vacancy == null ? 'Nueva vacante' : 'Editar vacante'),
    content: SizedBox(
      width: 520,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _title,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'Título'),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Escribe el nombre de la vacante'
                    : null,
              ),
              TextFormField(
                controller: _description,
                maxLength: 3000,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Descripción'),
                validator: (value) => _optionalText(value, 3000),
              ),
              TextFormField(
                controller: _requirements,
                maxLength: 3000,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Requisitos (uno por línea)',
                ),
                validator: (value) => _optionalText(value, 3000),
              ),
              TextFormField(
                controller: _location,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'Ubicación'),
                validator: (value) => _optionalText(value, 120),
              ),
              TextFormField(
                controller: _modality,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Modalidad (remota, presencial, híbrida)',
                ),
                validator: (value) => _optionalText(value, 80),
              ),
              TextFormField(
                controller: _employmentType,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Tipo de vinculación',
                ),
                validator: (value) => _optionalText(value, 80),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Publicar esta vacante'),
                value: _active,
                onChanged: (value) => setState(() => _active = value),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Guardando…' : 'Guardar'),
      ),
    ],
  );
}
