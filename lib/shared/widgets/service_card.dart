//lib/shared/widgets/service_card.dart

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class ServiceCard extends StatefulWidget {
  const ServiceCard({super.key, required this.child, this.width = 300});
  final Widget child;
  final double width;
  @override
  State<ServiceCard> createState() => _ServiceCardState();
}

class _ServiceCardState extends State<ServiceCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hover = true),
    onExit: (_) => setState(() => _hover = false),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      width: widget.width,
      transform: Matrix4.translationValues(0, _hover ? -8 : 0, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(kRadius),
        boxShadow: [
          BoxShadow(
            color: _hover ? AppColors.shadowMedium : AppColors.shadow,
            blurRadius: _hover ? 20 : 10,
            offset: Offset(0, _hover ? 10 : 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(kRadius),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: 5, color: AppColors.accent),
            Padding(padding: const EdgeInsets.all(30), child: widget.child),
          ],
        ),
      ),
    ),
  );
}
