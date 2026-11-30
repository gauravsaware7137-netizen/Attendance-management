import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Professional enterprise logo for Attendance Admin.
/// Renders the high-definition brand asset with a graceful vector fallback.
class AppLogo extends StatelessWidget {
  final double size;
  final bool showBadge;
  final String? customLabel;
  final bool isDark;
  final bool preferVector;

  const AppLogo({
    super.key,
    this.size = 56,
    this.showBadge = false,
    this.customLabel,
    this.isDark = false,
    this.preferVector = false,
  });

  /// Logo paired with brand title and subtitle
  static Widget withTitle({
    double size = 48,
    String title = 'Attendance Admin',
    String subtitle = 'ENTERPRISE SUITE',
    CrossAxisAlignment alignment = CrossAxisAlignment.center,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        AppLogo(size: size, showBadge: true),
        const SizedBox(height: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
            color: AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 3),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: AppTheme.primaryLight,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            subtitle,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: AppTheme.primary,
            ),
          ),
        ),
      ],
    );
  }

  /// Compact horizontal logo with icon + title (ideal for AppBar or Sidebar)
  static Widget horizontal({
    double size = 32,
    String title = 'Attendance Admin',
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppLogo(size: size),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: AppTheme.textDark,
              ),
            ),
            const Text(
              'Enterprise Staff & Payroll',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(size * 0.24);

    if (preferVector) {
      return _buildVectorEmblem(size, borderRadius);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A8A).withValues(alpha: 0.28),
            blurRadius: size * 0.24,
            offset: Offset(0, size * 0.08),
          ),
        ],
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
          width: 1.2,
        ),
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Image.asset(
          'assets/images/app_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              _buildVectorEmblem(size, borderRadius),
        ),
      ),
    );
  }

  Widget _buildVectorEmblem(double size, BorderRadius borderRadius) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F172A), // Midnight Navy
            Color(0xFF1E3A8A), // Deep Sapphire
            Color(0xFF2563EB), // Vibrant Electric Blue
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A8A).withValues(alpha: 0.35),
            blurRadius: size * 0.28,
            offset: Offset(0, size * 0.10),
          ),
        ],
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.20),
          width: 1.2,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _LogoDialPainter(size: size),
          ),
          Icon(
            Icons.verified_rounded,
            size: size * 0.52,
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}

class _LogoDialPainter extends CustomPainter {
  final double size;

  _LogoDialPainter({required this.size});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.38;

    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.04;

    canvas.drawCircle(center, radius, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _LogoDialPainter oldDelegate) =>
      oldDelegate.size != size;
}
