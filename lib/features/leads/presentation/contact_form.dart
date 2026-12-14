//lib/features/leads/presentation/contact_form.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'leads_providers.dart';

const _whatsappNumber = '573011759163';
const _tipos = {
  'individual': 'Usuario Individual (Hogar)',
  'empresa': 'Empresa / Negocio',
};
const _planes = {
  'rotundo-digital': 'Rotundo Digital',
  'vagabundo-digital': 'Vagabundo Digital',
  'rotundo-vagabundo': 'Rotundo Vagabundo',
  'rot-vag-empresarial': 'Rot-Vag Empresarial',
  'otros': 'Otros',
};
final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

class ContactForm extends ConsumerStatefulWidget {
  const ContactForm({super.key, this.initialPlan});
  final String? initialPlan;
  @override
  ConsumerState<ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends ConsumerState<ContactForm> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _email = TextEditingController();
  final _mensaje = TextEditingController();
  String? _tipo, _plan;
  bool _privacidad = false,
      _contrato = false,
      _comercial = false,
      _busy = false;

  @override
  void initState() {
    super.initState();
    if (_planes.containsKey(widget.initialPlan)) _plan = widget.initialPlan;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _email.dispose();
    _mensaje.dispose();
    super.dispose();
  }

  void _snack(String m, {SnackBarAction? action}) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(m),
          action: action,
          duration: Duration(seconds: action == null ? 4 : 10),
        ),
      );

  Future<void> _openWhatsApp(String texto) => launchUrl(
    Uri.parse(
      'https://wa.me/$_whatsappNumber?text=${Uri.encodeComponent(texto)}',
    ),
    mode: LaunchMode.externalApplication,
  );

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_privacidad || !_contrato) {
      _snack('Debes aceptar la Política de Privacidad y el Contrato');
      return;
    }
    setState(() => _busy = true);
    final nombre = _nombre.text.trim(),
        email = _email.text.trim(),
        mensaje = _mensaje.text.trim();
    try {
      await ref
          .read(leadsRepositoryProvider)
          .submit(
            nombre: nombre,
            email: email,
            tipo: _tipo!,
            plan: _plan!,
            mensaje: mensaje,
            consents: [
              'privacidad',
              'contrato',
              if (_comercial) 'consentimiento',
            ],
          );
      final texto =
          'Nuevo lead recibido:\nHola, soy $nombre, mi correo es $email\n'
          'soy usuario $_tipo\nQuiero obtener este plan: $_plan\ntengo estas inquietudes: $mensaje';
      _form.currentState!.reset();
      _nombre.clear();
      _email.clear();
      _mensaje.clear();
      setState(() {
        _tipo = _plan = null;
        _privacidad = _contrato = _comercial = false;
      });
      _snack(
        'Solicitud enviada. ¡Gracias!',
        action: SnackBarAction(
          label: 'Abrir WhatsApp',
          onPressed: () => _openWhatsApp(texto),
        ),
      );
      await _openWhatsApp(texto);
    } catch (e) {
      if (mounted) _snack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _consent(
    bool value,
    ValueChanged<bool> onChanged,
    String label,
    String doc,
  ) => CheckboxListTile(
    value: value,
    onChanged: (v) => onChanged(v ?? false),
    title: Text(label),
    secondary: TextButton(
      onPressed: () => context.push('/legal/$doc'),
      child: const Text('Leer'),
    ),
    controlAffinity: ListTileControlAffinity.leading,
    contentPadding: EdgeInsets.zero,
  );

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nombre,
            decoration: const InputDecoration(labelText: 'Nombre'),
            validator: (v) {
              final t = (v ?? '').trim();
              return t.isEmpty || t.length > 120 ? 'Nombre inválido' : null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Correo'),
            validator: (v) {
              final t = (v ?? '').trim();
              return !_emailRe.hasMatch(t) || t.length > 254
                  ? 'Correo inválido'
                  : null;
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _tipo,
            decoration: const InputDecoration(labelText: 'Soy...'),
            items: [
              for (final e in _tipos.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) => setState(() => _tipo = v),
            validator: (v) => v == null ? 'Requerido' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _plan,
            decoration: const InputDecoration(labelText: 'Plan de interés'),
            items: [
              for (final e in _planes.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) => setState(() => _plan = v),
            validator: (v) => v == null ? 'Requerido' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _mensaje,
            maxLines: 4,
            maxLength: 2000,
            decoration: const InputDecoration(
              labelText: '¿Cómo podemos ayudarte hoy?',
            ),
          ),
          _consent(
            _privacidad,
            (v) => setState(() => _privacidad = v),
            'Acepto la Política de Privacidad',
            'privacidad',
          ),
          _consent(
            _contrato,
            (v) => setState(() => _contrato = v),
            'Acepto el Contrato',
            'contrato',
          ),
          _consent(
            _comercial,
            (v) => setState(() => _comercial = v),
            'Autorizo el tratamiento de mis datos para contacto comercial',
            'consentimiento',
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Enviar'),
          ),
        ],
      ),
    );
  }
}
