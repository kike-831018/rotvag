//lib/shared/widgets/floating_mascot.dart

import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'brand_animation.dart';

class FloatingMascot extends StatefulWidget {
  const FloatingMascot({super.key});
  @override
  State<FloatingMascot> createState() => _FloatingMascotState();
}

class _FloatingMascotState extends State<FloatingMascot> {
  final _rnd = Random();
  Timer? _timer;
  Offset _pos = Offset.zero;
  bool _placed = false;

  double _box(Size s) => s.width < 768 ? 150 : 250;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _move());
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _move());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _move() {
    if (!mounted) return;
    final s = MediaQuery.sizeOf(context);
    final box = _box(s);
    final pad = s.width * 0.05;
    final maxX = s.width - box - pad;
    final maxY = s.height - box - pad;
    if (maxX <= pad || maxY <= pad) return;
    setState(() {
      _pos = Offset(
        pad + _rnd.nextDouble() * (maxX - pad),
        pad + _rnd.nextDouble() * (maxY - pad),
      );
      _placed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final box = _box(MediaQuery.sizeOf(context));
    return AnimatedPositioned(
      duration: _placed ? const Duration(seconds: 15) : Duration.zero,
      curve: Curves.easeInOut,
      left: _pos.dx,
      top: _pos.dy,
      width: box,
      height: box,
      child: IgnorePointer(child: BrandAnimation(height: box)),
    );
  }
}
