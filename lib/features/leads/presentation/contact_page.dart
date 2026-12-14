//lib/features/leads/presentation/contact_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'contact_form.dart';

class ContactPage extends StatelessWidget {
  const ContactPage({super.key, this.initialPlan});
  final String? initialPlan;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Contáctanos'),
      leading: BackButton(
        onPressed: () => context.canPop() ? context.pop() : context.go('/'),
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ContactForm(initialPlan: initialPlan),
        ),
      ),
    ),
  );
}
