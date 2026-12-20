import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/session/session.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../landing/data/plan_prices_repository.dart';
import '../../landing/presentation/plan_prices_providers.dart';

class PlanPricesPage extends ConsumerStatefulWidget {
  const PlanPricesPage({super.key});
  @override
  ConsumerState<PlanPricesPage> createState() => _PlanPricesPageState();
}

class _PlanPricesPageState extends ConsumerState<PlanPricesPage> {
  final _controllers = <String, TextEditingController>{};
  bool _saving = false;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final values = <String, int>{};
    for (final entry in defaultPlanPrices.entries) {
      final value = int.tryParse(_controllers[entry.key]!.text.trim());
      if (value == null || value < 0 || value > 999999999) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ingresa valores enteros válidos en COP.')),
        );
        return;
      }
      values[entry.key] = value;
    }
    final session = ref.read(authControllerProvider).value;
    if (session == null || session.role != Role.admin) return;
    setState(() => _saving = true);
    try {
      await ref.read(planPricesRepositoryProvider).save(values, session.uid);
      ref.invalidate(planPricesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Precios actualizados.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudieron guardar los precios.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, int>>(
    future: ref.read(planPricesRepositoryProvider).read(),
    builder: (context, snapshot) {
      final prices = snapshot.data ?? defaultPlanPrices;
      for (final entry in prices.entries) {
        final controller = _controllers.putIfAbsent(
          entry.key,
          () => TextEditingController(text: entry.value.toString()),
        );
        if (!controller.value.composing.isValid && controller.text.isEmpty) {
          controller.text = entry.value.toString();
        }
      }
      const labels = {
        'rotundo-digital': 'Rotundo Digital',
        'vagabundo-digital': 'Vagabundo Digital',
        'rotundo-vagabundo': 'Rotundo Vagabundo',
        'rot-vag-empresarial': 'Rot-Vag Empresarial (valor mensual; 0 = consultar)',
        'otros-vagabundos-soporte': 'Otros Vagabundos · soporte, sistemas y mantenimiento (desde)',
        'otros-vagabundos-instalaciones': 'Otros Vagabundos · instalaciones, redes y configuración (desde)',
      };
      return ListView(padding: const EdgeInsets.all(20), children: [
        Text('Landing · Precios de planes', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text('Valores mensuales en pesos colombianos (COP). El plan empresarial muestra “Hablemos” cuando su valor es 0.'),
        const SizedBox(height: 20),
        for (final entry in defaultPlanPrices.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: TextField(
              controller: _controllers[entry.key],
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: labels[entry.key], prefixText: '\$ ', border: const OutlineInputBorder()),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator()) : const Icon(Icons.save),
            label: const Text('Guardar precios'),
          ),
        ),
      ]);
    },
  );
}
