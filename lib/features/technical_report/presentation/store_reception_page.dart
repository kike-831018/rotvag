import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../features/auth/presentation/auth_controller.dart';
import '../data/inventory_receipt_repository.dart';
import 'inventory_receipt_providers.dart';

class StoreReceptionPage extends ConsumerStatefulWidget {
  const StoreReceptionPage({super.key});
  @override
  ConsumerState<StoreReceptionPage> createState() => _StoreReceptionPageState();
}

class _StoreReceptionPageState extends ConsumerState<StoreReceptionPage> {
  String? _token;
  bool _busy = false;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final token = await ref.read(inventoryReceiptRepositoryProvider).tokenForCurrentMonth();
    if (mounted) setState(() => _token = token);
    if (token == null && mounted) await _generate();
  }
  Future<void> _generate() async {
    final user = ref.read(authControllerProvider).value;
    if (user == null) return;
    setState(() => _busy = true);
    try {
      final token = await ref.read(inventoryReceiptRepositoryProvider).generateMonthToken(user.uid);
      if (mounted) setState(() => _token = token);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo generar el QR: $e')));
    } finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) {
    final month = currentReceiptMonth();
    return ListView(padding: const EdgeInsets.all(24), children: [
      Text('Recepción de actas en tienda', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text('QR compartido para todos los técnicos. Vigencia: $month. Al escanearlo, se marcan recibidas todas las actas de visita del mes del técnico que inició sesión.'),
      const SizedBox(height: 20),
      if (_token != null) ...[
        Center(child: QrImageView(data: 'rotvag-store-reception:$month:$_token', size: 260)),
        SelectableText('rotvag-store-reception:$month:$_token', textAlign: TextAlign.center),
        Align(alignment: Alignment.center, child: TextButton.icon(
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(ClipboardData(text: 'rotvag-store-reception:$month:$_token'));
            if (!mounted) return;
            messenger.showSnackBar(const SnackBar(content: Text('Código QR copiado.')));
          },
          icon: const Icon(Icons.copy),
          label: const Text('Copiar código para ingreso manual'),
        )),
      ],
      if (_token == null) const Text('Aún no se ha generado el QR de este mes.'),
      Align(alignment: Alignment.centerLeft, child: FilledButton.icon(onPressed: _busy ? null : _generate, icon: const Icon(Icons.qr_code), label: Text(_busy ? 'Generando…' : 'Generar / renovar QR mensual'))),
    ]);
  }
}
