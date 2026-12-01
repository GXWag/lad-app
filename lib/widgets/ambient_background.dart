import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Soft ambient light behind the whole dashboard.
///
/// The blobs are plain radial gradients instead of blurred widgets so they
/// stay cheap to paint while scrolling.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: AppColors.background),
          _Blob(top: -80, right: -120, size: 380, color: Color(0xFFDCCBFF)),
          _Blob(top: 305, left: -160, size: 390, color: Color(0xFFCBF7EA)),
          _Blob(bottom: -140, right: -150, size: 440, color: Color(0xFFFFDCCB)),
          _Blob(top: 590, right: -170, size: 320, color: Color(0xFFFFF0C9)),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({
    required this.size,
    required this.color,
    this.top,
    this.left,
    this.right,
    this.bottom,
  });

  final double size;
  final Color color;
  final double? top;
  final double? left;
  final double? right;
  final double? bottom;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      bottom: bottom,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.82),
              color.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 1.0],
          ),
        ),
      ),
    );
  }
}
