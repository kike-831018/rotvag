//lib/shared/widgets/brand_animation.dart

import 'package:material_ui/material_ui.dart';
import 'package:lottie/lottie.dart';

class BrandAnimation extends StatefulWidget {
  const BrandAnimation({super.key, this.height = 200, this.paused = false});
  final double height;
  final bool paused;
  @override
  State<BrandAnimation> createState() => _BrandAnimationState();
}

class _BrandAnimationState extends State<BrandAnimation> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _show = true);
    });
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: widget.height,
    child: _show
        ? Lottie.asset(
            'assets/lottie/RotVag.json',
            fit: BoxFit.contain,
            repeat: true,
            animate: !widget.paused,
            errorBuilder: (_, _, _) =>
                Image.asset('assets/img/rotvag.png', fit: BoxFit.contain),
          )
        : Image.asset('assets/img/rotvag.png', fit: BoxFit.contain),
  );
}
