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
  final _manualCode = TextEditingController();
  @override
  void dispose() { _manualCode.dispose(); super.dispose(); }

  Future<void> _scan(BarcodeCapture capture) async {
    final value = capture.barcodes.firstOrNull?.rawValue;
    if (value != null) await _receive(value);
  }

  Future<void> _receive(String value) async {
    if (_done || value.trim().isEmpty) return;
    _done = true;
    final user = ref.read(authControllerProvider).value;
    if (user == null) return;
    try {
      final count = await ref.read(inventoryReceiptRepositoryProvider).receiveTechnicianActs(technicianId: user.uid, scannedValue: value.trim());
      if (mounted) setState(() => _message = 'Recepción registrada: $count acta(s) del mes.');
    } catch (e) {
      if (mounted) setState(() { _message = 'No se pudo registrar la recepción. Verifica que sea el QR vigente del mes y que tengas conexión. Detalle: $e'; _done = false; });
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Recibir equipos en tienda')),
    body: _message != null && _message!.startsWith('Recepción registrada')
      ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_message!, textAlign: TextAlign.center)))
      : ListView(padding: const EdgeInsets.all(16), children: [
          SizedBox(
            height: 320,
            child: MobileScanner(
              onDetect: _scan,
              errorBuilder: (context, error, child) => Center(
                child: Text('No se pudo iniciar la cámara (${error.errorCode}). Puedes pegar el contenido del QR abajo.'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Si la cámara no funciona, pega aquí el contenido del QR mensual:'),
          TextField(controller: _manualCode, decoration: const InputDecoration(labelText: 'Código QR')),
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: _done ? null : () => _receive(_manualCode.text), icon: const Icon(Icons.check), label: const Text('Registrar recepción')),
          if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ]),
  );
}
