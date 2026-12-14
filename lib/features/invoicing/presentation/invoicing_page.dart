//lib/features/invoicing/presentation/invoicing_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../data/invoice.dart';
import 'drafts_list.dart';
import 'invoice_form.dart';
import 'invoice_result_card.dart';
import 'invoicing_providers.dart';

class InvoicingPage extends ConsumerStatefulWidget {
  const InvoicingPage({super.key, this.initialOrderId});
  final String? initialOrderId;
  @override
  ConsumerState<InvoicingPage> createState() => _InvoicingPageState();
}

class _InvoicingPageState extends ConsumerState<InvoicingPage> {
  CreatedInvoice? _result;

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(authControllerProvider).value?.role;
    if (role == null) return const SizedBox.shrink();
    final issuer = ref.watch(issuerProvider);

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              issuer.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text(
                  e.toString(),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                data: (i) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Responsable de la empresa',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(
                          'Tipo de persona: ${i.personType == 'natural_person' ? 'Persona natural' : 'Pendiente'}',
                        ),
                        Text(
                          'NIT: ${i.nit.isEmpty ? 'No configurado' : i.nit}',
                        ),
                        Text(
                          'DV: ${i.verificationDigit.isEmpty ? 'Pendiente de confirmar con el RUT' : i.verificationDigit}',
                        ),
                        Text(
                          'Nombre: ${i.legalName.isEmpty ? 'Pendiente de confirmar con el RUT' : i.legalName}',
                        ),
                        Text(
                          'Dirección: ${i.address.isEmpty ? '—' : i.address}',
                        ),
                        Text(
                          'Correo: ${i.email.isEmpty ? '—' : i.email} · Teléfono: ${i.phone.isEmpty ? '—' : i.phone}',
                        ),
                        if (!i.complete)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'El NIT se muestra como dato informado; falta confirmar con el RUT el dígito de '
                              'verificación y el nombre legal antes de preparar documentos DIAN.',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              InvoiceDraftForm(
                role: role,
                initialOrderId: widget.initialOrderId,
                onCreated: (r) => setState(() => _result = r),
              ),
              if (_result != null) ...[
                const SizedBox(height: 16),
                InvoiceResultCard(key: ValueKey(_result!.id), result: _result!),
              ],
              const Divider(height: 40),
              const DraftsList(),
            ],
          ),
        ),
      ),
    );
  }
}
