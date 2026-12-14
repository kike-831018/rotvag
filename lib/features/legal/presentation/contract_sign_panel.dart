//lib/features/legal/presentation/contract_sign_panel.dart

import 'package:material_ui/material_ui.dart';
import 'package:signature/signature.dart';

import '../../../core/files/file_share.dart';
import '../../../core/files/pdf_fonts.dart';
import '../../../shared/markdown/mini_markdown.dart';
import '../data/contract_pdf.dart';

class ContractSignPanel extends StatefulWidget {
  const ContractSignPanel({super.key, required this.blocks});
  final List<MdBlock> blocks;
  @override
  State<ContractSignPanel> createState() => _ContractSignPanelState();
}

class _ContractSignPanelState extends State<ContractSignPanel> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _cedula = TextEditingController();
  final _empresa = TextEditingController();
  final _sig = SignatureController(
    penStrokeWidth: 2,
    penColor: Colors.black,
    exportBackgroundColor: Colors.white,
  );
  bool _busy = false;

  @override
  void dispose() {
    _nombre.dispose();
    _cedula.dispose();
    _empresa.dispose();
    _sig.dispose();
    super.dispose();
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  String? _req(String? v) => (v ?? '').trim().isEmpty ? 'Requerido' : null;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_sig.isEmpty) return _snack('La firma es obligatoria');
    setState(() => _busy = true);
    try {
      final png = await _sig.toPngBytes();
      if (png == null) throw StateError('firma');
      final fonts = await loadPdfFonts();
      final pdf = await buildContractPdf(
        blocks: widget.blocks,
        nombre: _nombre.text.trim(),
        cedula: _cedula.text.trim(),
        empresa: _empresa.text.trim(),
        signaturePng: png,
        regular: fonts.regular,
        bold: fonts.bold,
      );
      await shareBytes(
        pdf,
        filename: 'contrato_servicios.pdf',
        mimeType: 'application/pdf',
      );
    } catch (_) {
      if (mounted) {
        _snack('No se pudo generar el contrato PDF. Intenta de nuevo.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Firma del cliente',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          TextFormField(
            controller: _nombre,
            decoration: const InputDecoration(labelText: 'Nombre completo'),
            validator: _req,
          ),
          TextFormField(
            controller: _cedula,
            decoration: const InputDecoration(labelText: 'Cédula'),
            validator: _req,
          ),
          TextFormField(
            controller: _empresa,
            decoration: const InputDecoration(labelText: 'Empresa'),
            validator: _req,
          ),
          const SizedBox(height: 12),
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
          TextButton(onPressed: _sig.clear, child: const Text('Limpiar')),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: const Text('Firmar y generar contrato'),
          ),
        ],
      ),
    );
  }
}
