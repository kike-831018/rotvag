//lib/shared/widgets/section_title.dart

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.text, {
    super.key,
    this.color = AppColors.primary,
    this.underline = AppColors.accent,
  });
  final String text;
  final Color color, underline;

  @override
  Widget build(BuildContext context) => IntrinsicWidth(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(color: color, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Container(height: 3, color: underline),
      ],
    ),
  );
}
