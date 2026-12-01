import 'package:material_ui/material_ui.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/surfaces.dart';

class BalanceCard extends StatelessWidget {
  const BalanceCard({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      gradient: AppGradients.heroGlass,
      shadows: AppShadows.glass,
      child: Stack(
        children: [
          Positioned(
            top: -60,
            right: -50,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.violet.withValues(alpha: 0.22),
                    AppColors.violet.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -90,
            left: -50,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.mint.withValues(alpha: 0.18),
                    AppColors.mint.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 22,
            right: 22,
            child: Container(
              height: 1,
              color: AppColors.white.withValues(alpha: 0.9),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Общий баланс',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  const _SyncPill(),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  const Text(
                    '128 450',
                    style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.5,
                      height: 1.08,
                      color: AppColors.ink,
                      fontFamily: 'Manrope',
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '₽',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkSoft,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Row(
                children: [
                  Expanded(
                    child: _MoneyPill(
                      label: 'Доход',
                      amount: '+85 000 ₽',
                      colors: AppGradients.mintPill,
                      accent: AppColors.mintInk,
                      icon: Icons.add_rounded,
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: _MoneyPill(
                      label: 'Расход',
                      amount: '−32 780 ₽',
                      colors: AppGradients.coralPill,
                      accent: AppColors.coralInk,
                      icon: Icons.remove_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const SizedBox(
                height: 48,
                width: double.infinity,
                child: CustomPaint(painter: _SparklinePainter()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SyncPill extends StatelessWidget {
  const _SyncPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.72),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.mintDeep,
              boxShadow: [
                BoxShadow(
                  color: AppColors.mintDeep.withValues(alpha: 0.45),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          const Text(
            'Синхронизировано',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _MoneyPill extends StatelessWidget {
  const _MoneyPill({
    required this.label,
    required this.amount,
    required this.colors,
    required this.accent,
    required this.icon,
  });

  final String label;
  final String amount;
  final Gradient colors;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: colors,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.58),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 21,
            height: 21,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.white.withValues(alpha: 0.58),
            ),
            child: Icon(icon, size: 14, color: accent),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSoft.withValues(alpha: 0.9),
                  ),
                ),
                MoneyText(
                  amount,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter();

  static const _points = <double>[
    0.18,
    0.34,
    0.27,
    0.46,
    0.39,
    0.58,
    0.51,
    0.68,
    0.61,
    0.79,
    0.72,
    0.9,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }

    const horizontalPadding = 2.0;
    const verticalPadding = 5.0;
    final width = size.width - horizontalPadding * 2;
    final height = size.height - verticalPadding * 2;

    final offsets = <Offset>[
      for (var i = 0; i < _points.length; i++)
        Offset(
          horizontalPadding + width * (i / (_points.length - 1)),
          verticalPadding + height * (1 - _points[i]),
        ),
    ];

    final line = _smoothPath(offsets);
    final fill = Path.from(line)
      ..lineTo(offsets.last.dx, size.height)
      ..lineTo(offsets.first.dx, size.height)
      ..close();

    final rect = Offset.zero & size;
    final fillPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x407C5CFC), Color(0x007C5CFC)],
      ).createShader(rect)
      ..style = PaintingStyle.fill;
    canvas.drawPath(fill, fillPaint);

    final glow = Paint()
      ..color = AppColors.violet.withValues(alpha: 0.22)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(offsets.last, 7, glow);

    final strokePaint = Paint()
      ..shader = AppGradients.sparkline.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(line, strokePaint);

    canvas.drawCircle(offsets.last, 5.6, Paint()..color = AppColors.white);
    canvas.drawCircle(offsets.last, 3.1, Paint()..color = AppColors.violet);
  }

  Path _smoothPath(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = i == 0 ? points[i] : points[i - 1];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = i + 2 < points.length ? points[i + 2] : p2;
      final cp1 = p1 + (p2 - p0) / 6;
      final cp2 = p2 - (p3 - p1) / 6;
      path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, p2.dx, p2.dy);
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) => false;
}
