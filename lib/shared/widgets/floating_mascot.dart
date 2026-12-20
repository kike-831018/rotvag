//lib/shared/widgets/floating_mascot.dart

import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'brand_animation.dart';

class FloatingMascot extends StatefulWidget {
  const FloatingMascot({super.key});
  @override
  State<FloatingMascot> createState() => _FloatingMascotState();
}

class _FloatingMascotState extends State<FloatingMascot> {
  static const _whatsAppNumber = '573016986598';
  static final _whatsAppUri = Uri.parse(
    'https://wa.me/$_whatsAppNumber?text=${Uri.encodeComponent('Hola, necesito ayuda.')} ',
  );
  final _rnd = Random();
  Timer? _timer;
  Offset _pos = Offset.zero;
  bool _placed = false;
  bool _hovered = false;
  static const _moveInterval = Duration(seconds: 15);
  static const _moveDuration = Duration(milliseconds: 3600);

  double _box(Size s) => s.width < 768 ? 150 : 250;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _move());
    _timer = Timer.periodic(_moveInterval, (_) => _move());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _move() {
    if (!mounted || _hovered) return;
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
      duration: _placed ? _moveDuration : Duration.zero,
      curve: Curves.easeInOut,
      left: _pos.dx,
      top: _pos.dy,
      width: box,
      height: box,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) {
          _timer?.cancel();
          setState(() => _hovered = true);
        },
        onExit: (_) {
          setState(() => _hovered = false);
          // Resume movement immediately after the pointer leaves.
          _move();
          _timer = Timer.periodic(_moveInterval, (_) => _move());
        },
        child: GestureDetector(
          onTap: () =>
              launchUrl(_whatsAppUri, mode: LaunchMode.externalApplication),
          child: Stack(
            alignment: Alignment.center,
            children: [
              BrandAnimation(height: box, paused: _hovered),
              if (_hovered)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text(
                      '¿Necesitas ayuda?\nPresióname e irás a nuestro canal de WhatsApp',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
