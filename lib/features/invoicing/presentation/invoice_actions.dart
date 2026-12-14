//lib/features/invoicing/presentation/invoice_actions.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/files/file_share.dart';
import 'invoicing_providers.dart';

const _dianFreeBillingInfoUrl =
    'https://micrositios.dian.gov.co/sistema-de-facturacion-electronica/facturacion-gratuita-dian/';

/// Ejecuta [action]; muestra su mensaje de éxito o el error en un SnackBar.
Future<void> runAction(
  BuildContext context,
  Future<String?> Function() action,
) async {
  String? message;
  try {
    message = await action();
  } catch (e) {
    message = e.toString();
  }
  if (message != null && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

Future<String?> downloadPdf(WidgetRef ref, String id) async {
  final bytes = await ref.read(invoicingRepositoryProvider).pdf(id);
  await shareBytes(
    bytes,
    filename: 'factura-$id.pdf',
    mimeType: 'application/pdf',
  );
  return null;
}

Future<String?> openDianFreeBillingGuide() async {
  final opened = await launchUrl(
    Uri.parse(_dianFreeBillingInfoUrl),
    mode: LaunchMode.externalApplication,
  );
  return opened
      ? 'Se abrió la guía oficial de Facturación Gratuita DIAN.'
      : 'No se pudo abrir la página de la DIAN.';
}
