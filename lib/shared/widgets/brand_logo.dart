//lib/shared/widgets/brand_logo.dart

import 'package:material_ui/material_ui.dart';
import 'package:lottie/lottie.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.height = 80,
    this.width,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
  });
  final double height;
  final double? width;
  final BoxFit fit;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/video/RotVag.gif',
    height: height,
    width: width,
    fit: fit,
    alignment: alignment,
    cacheHeight: (height * 2).round(),
    semanticLabel: 'Rotundos Vagabundos',
    errorBuilder: (_, _, _) => Lottie.asset(
      'assets/lottie/RotVag.json',
      width: width,
      height: height,
      fit: fit,
      repeat: true,
      errorBuilder: (_, _, _) => Image.asset(
        'assets/img/logo.png',
        width: width,
        height: height,
        fit: fit,
      ),
    ),
  );
}
