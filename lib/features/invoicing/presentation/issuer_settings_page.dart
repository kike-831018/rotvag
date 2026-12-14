import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/invoice.dart';
import 'invoicing_providers.dart';

class IssuerSettingsPage extends ConsumerStatefulWidget {
  const IssuerSettingsPage({super.key});

  @override
  ConsumerState<IssuerSettingsPage> createState() => _IssuerSettingsPageState();
}

class _IssuerSettingsPageState extends ConsumerState<IssuerSettingsPage> {
  final _form = GlobalKey<FormState>();
  final _nit = TextEditingController();
  final _dv = TextEditingController();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  bool _loaded = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_nit, _dv, _name, _address, _email, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  void _load(Issuer issuer) {
    if (_loaded) return;
    _nit.text = issuer.nit;
    _dv.text = issuer.verificationDigit;
    _name.text = issuer.legalName;
    _address.text = issuer.address;
    _email.text = issuer.email;
    _phone.text = issuer.phone;
    _loaded = true;
  }

  String? _required(String? value, int max) {
    final text = (value ?? '').trim();
    return text.isEmpty || text.length > max
        ? 'Obligatorio (máximo $max caracteres)'
        : null;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(invoicingRepositoryProvider).saveProfile({
        'personType': 'natural_person',
        'nit': _nit.text.trim(),
        'verificationDigit': _dv.text.trim(),
        'legalName': _name.text.trim(),
        'address': _address.text.trim(),
        'email': _email.text.trim(),
        'phone': _phone.text.trim(),
        'complete': true,
      });
      ref.invalidate(issuerProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Datos del emisor guardados.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudieron guardar los datos: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final issuer = ref.watch(issuerProvider);
    final theme = Theme.of(context);
    return issuer.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('No se pudieron cargar los datos del emisor.\n$error'),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => ref.invalidate(issuerProvider),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
      data: (current) {
        _load(current);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Responsable de la empresa',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Estos datos se guardan en Firestore y se copian en los nuevos comprobantes. '
                    'Confirma el NIT, el dígito de verificación y el nombre legal con el RUT.',
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    initialValue: 'Persona natural',
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de persona',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nit,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'NIT',
                      helperText: 'Solo números, sin puntos ni guion.',
                    ),
                    validator: (v) =>
                        RegExp(r'^\d{1,15}$').hasMatch((v ?? '').trim())
                        ? null
                        : 'Ingresa entre 1 y 15 dígitos.',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _dv,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(1),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Dígito de verificación (DV)',
                    ),
                    validator: (v) => RegExp(r'^\d$').hasMatch((v ?? '').trim())
                        ? null
                        : 'Ingresa el DV de un solo dígito.',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _name,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      labelText: 'Nombre legal según el RUT',
                    ),
                    validator: (v) => _required(v, 200),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _address,
                    maxLength: 240,
                    decoration: const InputDecoration(labelText: 'Dirección'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Correo'),
                    validator: (v) {
                      final value = (v ?? '').trim();
                      return value.isEmpty ||
                              RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                  .hasMatch(value)
                          ? null
                          : 'Ingresa un correo válido.';
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    maxLength: 40,
                    decoration: const InputDecoration(labelText: 'Teléfono'),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _busy ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(
                      _busy ? 'Guardando…' : 'Guardar datos del emisor',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
