//lib/features/technical_report/presentation/acta_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:rotvag/core/files/pdf_fonts.dart';
import 'package:signature/signature.dart';

import '../../../core/files/file_share.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/acta_pdf.dart';
import 'inventory_receipt_providers.dart';

const _labels = <String, String>{
  'propietarioNombre': 'Propietario',
  'propietarioDocumento': 'Documento',
  'propietarioTelefono': 'Teléfono',
  'propietarioDireccion': 'Dirección',
  'propietarioEmail': 'Correo',
  'equipoTipo': 'Tipo de equipo',
  'equipoMarca': 'Marca',
  'equipoModelo': 'Modelo',
  'equipoSerial': 'Número de serie',
  'inventario': 'Inventario recibido (accesorios y estado)',
  'fecha': 'Fecha de intervención',
  'diagnostico': 'Diagnóstico',
  'trabajo': 'Trabajo realizado',
  'observaciones': 'Observaciones',
  'tecnico': 'Técnico responsable',
};
const _required = {
  'propietarioNombre',
  'propietarioDocumento',
  'equipoTipo',
  'fecha',
  'tecnico',
};
const _multiline = {'inventario', 'diagnostico', 'trabajo', 'observaciones'};
const _sections = {
  'propietarioNombre': 'Datos del propietario',
  'equipoTipo': 'Datos del equipo',
  'diagnostico': 'Intervención',
};
final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

class ActaPage extends ConsumerStatefulWidget {
  const ActaPage({super.key});
  @override
  ConsumerState<ActaPage> createState() => _ActaPageState();
}

class _ActaPageState extends ConsumerState<ActaPage> {
  final _form = GlobalKey<FormState>();
  final _c = {for (final k in _labels.keys) k: TextEditingController()};
  final _sig = SignatureController(
    penStrokeWidth: 2,
    penColor: Colors.black,
    exportBackgroundColor: Colors.white,
  );
  bool _accepted = false, _busy = false;

  @override
  void initState() {
    super.initState();
    _c['fecha']!.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    _sig.dispose();
    super.dispose();
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_c['fecha']!.text) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      _c['fecha']!.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_accepted) {
      return _snack(
        'Debes aceptar los términos y condiciones del servicio técnico.',
      );
    }
    if (_sig.isEmpty) return _snack('La firma del propietario es obligatoria.');
    setState(() => _busy = true);
    try {
      final png = await _sig.toPngBytes();
      if (png == null) throw StateError('firma');
      final fonts = await loadPdfFonts();
      final logoData = await rootBundle.load('assets/img/logo.png');
      final pdf = await buildActaPdf(
        fields: [
          for (final e in _labels.entries) (e.value, _c[e.key]!.text.trim()),
        ],
        signaturePng: png,
        regular: fonts.regular,
        bold: fonts.bold,
        logo: logoData.buffer.asUint8List(
          logoData.offsetInBytes,
          logoData.lengthInBytes,
        ),
      );
      final fecha = _c['fecha']!.text.trim();
      await shareBytes(
        pdf,
        filename: 'acta-inventario-intervencion-${fecha.isEmpty ? 'servicio' : fecha}.pdf',
        mimeType: 'application/pdf',
      );
      final actor = ref.read(authControllerProvider).value;
      if (actor != null) {
        await ref.read(inventoryReceiptRepositoryProvider).saveActa(
          technicianId: actor.uid,
          technicianName: actor.nombre,
          customerName: _c['propietarioNombre']!.text.trim(),
          device: '${_c['equipoTipo']!.text.trim()} ${_c['equipoMarca']!.text.trim()} ${_c['equipoModelo']!.text.trim()}'.trim(),
          serial: _c['equipoSerial']!.text.trim(),
          inventory: _c['inventario']!.text.trim(),
          interventionDate: fecha,
        );
      }
    } catch (_) {
      if (mounted) _snack('No se pudo generar el PDF. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final e in _labels.entries) ...[
                  if (_sections.containsKey(e.key))
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 4),
                      child: Text(_sections[e.key]!, style: text.titleMedium),
                    ),
                  TextFormField(
                    controller: _c[e.key],
                    maxLines: _multiline.contains(e.key) ? 3 : 1,
                    readOnly: e.key == 'fecha',
                    onTap: e.key == 'fecha' ? _pickDate : null,
                    keyboardType: e.key == 'propietarioEmail'
                        ? TextInputType.emailAddress
                        : null,
                    decoration: InputDecoration(labelText: e.value),
                    validator: (v) {
                      final t = (v ?? '').trim();
                      if (_required.contains(e.key) && t.isEmpty) {
                        return 'Requerido';
                      }
                      if (e.key == 'propietarioEmail' &&
                          t.isNotEmpty &&
                          !_emailRe.hasMatch(t)) {
                        return 'Correo inválido';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 16),
                Text('Declaración y Aceptación', style: text.titleMedium),
                const SizedBox(height: 8),
                const Text(
                  'El propietario declara que la información suministrada en este documento es veraz '
                  'y autoriza expresamente a Rotundos Vagabundos a realizar la intervención técnica '
                  'descrita sobre el equipo indicado.',
                ),
                const SizedBox(height: 8),
                const Text(
                  'El servicio prestado se limita exclusivamente a las actividades detalladas en este '
                  'reporte. Rotundos Vagabundos y el técnico responsable no se hacen responsables por fallas '
                  'preexistentes, pérdida de información, configuraciones previas o daños derivados del uso '
                  'posterior del equipo.',
                ),
                const SizedBox(height: 8),
                const Text(
                  'Con la aceptación de este documento, el propietario manifiesta su conformidad con el '
                  'trabajo realizado y declara recibir el equipo en el estado descrito.',
                ),
                CheckboxListTile(
                  value: _accepted,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'Acepto los términos y condiciones del servicio técnico',
                  ),
                  onChanged: (v) => setState(() => _accepted = v ?? false),
                ),
                const SizedBox(height: 8),
                Text('Firma del Propietario', style: text.titleMedium),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Signature(
                    controller: _sig,
                    height: 200,
                    backgroundColor: Colors.white,
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: _sig.clear,
                    child: const Text('Limpiar firma'),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: const Text('Generar acta en PDF'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
