import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../features/auth/presentation/auth_controller.dart';
import 'inventory_receipt_providers.dart';

class ScanStoreReceptionPage extends ConsumerStatefulWidget {
  const ScanStoreReceptionPage({super.key});
  @override
  ConsumerState<ScanStoreReceptionPage> createState() => _ScanStoreReceptionPageState();
}

class _ScanStoreReceptionPageState extends ConsumerState<ScanStoreReceptionPage> {
  bool _done = false;
  String? _message;
  Future<void> _scan(BarcodeCapture capture) async {
    if (_done) return;
    final value = capture.barcodes.firstOrNull?.rawValue;
    if (value == null) return;
    _done = true;
    final user = ref.read(authControllerProvider).value;
    if (user == null) return;
    try {
      final count = await ref.read(inventoryReceiptRepositoryProvider).receiveTechnicianActs(technicianId: user.uid, scannedValue: value);
      if (mounted) setState(() => _message = 'Recepción registrada: $count acta(s) del mes.');
    } catch (e) {
      if (mounted) setState(() { _message = '$e'; _done = false; });
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: _message == null
      ? MobileScanner(onDetect: _scan)
      : Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_message!, textAlign: TextAlign.center), const SizedBox(height: 16), if (!_message!.startsWith('Recepción registrada')) FilledButton(onPressed: () => setState(() => _message = null), child: const Text('Intentar de nuevo'))]))),
  );
}
