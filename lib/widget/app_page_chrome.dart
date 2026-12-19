import 'dart:async';
import 'dart:ui' as ui;

import 'package:apm/theme/app_tokens.dart';
import 'package:apm/theme/app_typography.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Header premium APM RSU Sakina Idaman.
class ApMHeaderWidget extends StatefulWidget {
  const ApMHeaderWidget({
    super.key,
    this.title = 'RSU SAKINA IDAMAN',
    this.subtitle,
    this.badge = 'ANJUNGAN PENDAFTARAN MANDIRI',
    this.onBack,
    this.trailing,
    this.showDateTime = true,
    this.isOnline = true,
  });

  final String title;
  final String? subtitle;
  final String? badge;
  final VoidCallback? onBack;
  final Widget? trailing;
  final bool showDateTime;
  final bool isOnline;

  @override
  State<ApMHeaderWidget> createState() => _ApMHeaderWidgetState();
}

class _ApMHeaderWidgetState extends State<ApMHeaderWidget> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final compact = width < 700;
        final veryNarrow = width < 390;
        final headerHeight = veryNarrow ? 132.0 : (compact ? 150.0 : 176.0);
        final logoSize = veryNarrow ? 66.0 : (compact ? 84.0 : 124.0);
        final backSize = veryNarrow ? 36.0 : 44.0;

        return Container(
          width: double.infinity,
          height: headerHeight,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0xFF075B63),
                Color(0xFF087B7E),
                Color(0xFF079A91),
                Color(0xFF34D399),
              ],
              stops: [0.0, 0.38, 0.78, 1.0],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.22),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF075B63).withValues(alpha: 0.28),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.10),
                blurRadius: 8,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Stack(
            children: [
              const Positioned.fill(child: _HeaderMedicalPattern()),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: compact ? 78 : 130,
                child: CustomPaint(painter: _HeaderMonogramPainter()),
              ),
              Positioned(
                right: compact ? 70 : 118,
                bottom: -24,
                child: Transform.rotate(
                  angle: -0.5,
                  child: Container(
                    width: compact ? 54 : 82,
                    height: compact ? 190 : 230,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.14),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: compact ? -62 : -48,
                top: -72,
                child: Container(
                  width: compact ? 190 : 270,
                  height: compact ? 190 : 270,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.055),
                  ),
                ),
              ),
              if (widget.onBack != null)
                Positioned(
                  left: veryNarrow ? 8 : 16,
                  top: 10,
                  child: SizedBox(
                    width: backSize,
                    height: backSize,
                    child: _HeaderBackButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Kembali',
                      onTap: widget.onBack,
                      compact: veryNarrow,
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  veryNarrow ? 8 : 16,
                  10,
                  veryNarrow ? 8 : 14,
                  10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: logoSize * 1.38),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: veryNarrow ? 2 : (compact ? 8 : 16),
                          right: veryNarrow ? 2 : (compact ? 8 : 16),
                        ),
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 720),
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 8 : 18,
                            vertical: compact ? 7 : 10,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              left: BorderSide(
                                color: Colors.white.withValues(alpha: 0.32),
                                width: 1,
                              ),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(
                                  fontSize: veryNarrow
                                      ? 16
                                      : (compact ? 21 : 32),
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: compact ? 0.2 : 0.9,
                                  height: 1.0,
                                  color: Colors.white,
                                  shadows: const [
                                    Shadow(
                                      color: Color(0x33006468),
                                      blurRadius: 10,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                              ),
                              if (widget.subtitle != null) ...[
                                SizedBox(height: compact ? 4 : 7),
                                Text(
                                  widget.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(
                                    fontSize: veryNarrow
                                        ? 8.5
                                        : (compact ? 10.5 : 14),
                                    fontWeight: FontWeight.w600,
                                    fontStyle: FontStyle.italic,
                                    color: Colors.white.withValues(alpha: 0.92),
                                  ),
                                ),
                              ],
                              if (widget.showDateTime) ...[
                                SizedBox(height: compact ? 7 : 11),
                                _HeaderDateTime(
                                  now: _now,
                                  compact: compact,
                                  veryCompact: veryNarrow,
                                ),
                              ],
                              if (widget.badge != null) ...[
                                SizedBox(height: compact ? 7 : 10),
                                Container(
                                  constraints: BoxConstraints(
                                    maxWidth: compact ? 270 : 430,
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: compact ? 9 : 16,
                                    vertical: compact ? 5 : 8,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white.withValues(alpha: 0.26),
                                        const Color(
                                          0xFF34D399,
                                        ).withValues(alpha: 0.14),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.pill,
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.48,
                                      ),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.06,
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    widget.badge!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.inter(
                                      fontSize: veryNarrow
                                          ? 7.5
                                          : (compact ? 9.5 : 12),
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.6,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: logoSize * 1.38,
                      child: Center(
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            widget.trailing ??
                                _HeaderIdentityLogo(
                                  size: logoSize,
                                  compact: compact,
                                ),
                            Positioned(
                              right: compact ? -3 : 2,
                              bottom: compact ? 13 : 18,
                              child: Container(
                                width: compact ? 8 : 10,
                                height: compact ? 8 : 10,
                                decoration: BoxDecoration(
                                  color: widget.isOnline
                                      ? const Color(0xFF34D399)
                                      : const Color(0xFFF59E0B),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF34D399,
                                      ).withValues(alpha: 0.55),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SizedBox(height: 24, child: _HeaderWave()),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Header halaman dengan gradien brand, tombol kembali, dan logo.
///
/// Dipakai konsisten di semua halaman proses (cek-in, daftar poli, booking)
/// supaya patient's eye sudah tahu"Letakkan scanner di bawah" begitu masuk.
class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.badge,
    this.badgeIcon,
    this.onBack,
    this.showLogo = true,
    this.accent = AppColors.accent,
    this.height,
    this.dense = false,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final String? badge;
  final IconData? badgeIcon;
  final VoidCallback? onBack;
  final bool showLogo;
  final Color accent;
  final double? height;

  /// Versi ramping untuk halaman yang harus muat dalam satu layar.
  final bool dense;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: ApMHeaderWidget(
        title: 'RSU SAKINA IDAMAN',
        subtitle: subtitle == null
            ? '$title  •  ANJUNGAN PENDAFTARAN MANDIRI'
            : '$title  •  $subtitle',
        badge: badge ?? 'ANJUNGAN PENDAFTARAN MANDIRI',
        onBack: onBack ?? () => Navigator.maybePop(context),
        trailing: trailing,
      ),
    );
  }
}

class _LogoBadgePainter extends CustomPainter {
  const _LogoBadgePainter({required this.borderColor});

  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final inset = 2.0;
    final outer = RRect.fromRectAndCorners(
      Rect.fromLTWH(
        inset,
        inset,
        size.width - inset * 2,
        size.height - inset * 2,
      ),
      topLeft: Radius.circular(size.height * 0.42),
      topRight: Radius.circular(size.height * 0.18),
      bottomLeft: Radius.circular(size.height * 0.18),
      bottomRight: Radius.circular(size.height * 0.42),
    );

    canvas.drawRRect(
      outer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x66FFFFFF), Color(0x2234D399), Color(0x22FFFFFF)],
        ).createShader(outer.outerRect),
    );
    canvas.drawRRect(
      outer,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final accent = Paint()
      ..color = const Color(0xFF34D399)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx - size.height * 0.28, size.height - 4),
      Offset(center.dx + size.height * 0.12, size.height - 4),
      accent,
    );

    canvas.drawCircle(
      Offset(size.width - 5, 5),
      2.5,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(covariant _LogoBadgePainter oldDelegate) =>
      oldDelegate.borderColor != borderColor;
}

class _HeaderIdentityLogo extends StatelessWidget {
  const _HeaderIdentityLogo({required this.size, required this.compact});

  final double size;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final frame = size;
    final frameWidth = frame * 1.38;
    final radius = compact ? 18.0 : 24.0;

    return SizedBox(
      width: frameWidth,
      height: frame,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(frameWidth, frame),
            painter: _LogoBadgePainter(
              borderColor: Colors.white.withValues(alpha: 0.58),
            ),
          ),
          Container(
            width: frameWidth - (compact ? 16 : 22),
            height: frame - (compact ? 16 : 22),
            padding: EdgeInsets.all(compact ? 5 : 7),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(radius),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF075B63).withValues(alpha: 0.16),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius - 5),
              child: Image.asset(
                'assets/images/logo_sakina.png',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  Icons.local_hospital_rounded,
                  size: frame * 0.48,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          Positioned(
            right: compact ? 2 : 4,
            bottom: compact ? 4 : 6,
            child: Container(
              width: compact ? 10 : 12,
              height: compact ? 10 : 12,
              decoration: BoxDecoration(
                color: const Color(0xFF34D399),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF34D399).withValues(alpha: 0.7),
                    blurRadius: 10,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderBackButton extends StatelessWidget {
  const _HeaderBackButton({
    required this.icon,
    required this.compact,
    this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final bool compact;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: Colors.white.withValues(alpha: 0.14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(compact ? 10 : 14),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(compact ? 10 : 14),
        onTap: onTap,
        child: Icon(icon, color: Colors.white, size: compact ? 18 : 22),
      ),
    );

    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class _HeaderWave extends StatelessWidget {
  const _HeaderWave();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _HeaderWavePainter());
  }
}

class _HeaderWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.075);
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, 16)
      ..quadraticBezierTo(size.width * 0.20, 2, size.width * 0.43, 14)
      ..quadraticBezierTo(size.width * 0.68, 27, size.width, 8)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, paint);

    final ecg = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final ecgPath = Path()
      ..moveTo(size.width * 0.18, 15)
      ..lineTo(size.width * 0.24, 15)
      ..lineTo(size.width * 0.255, 8)
      ..lineTo(size.width * 0.275, 20)
      ..lineTo(size.width * 0.295, 15)
      ..lineTo(size.width * 0.35, 15);
    canvas.drawPath(ecgPath, ecg);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeaderDateTime extends StatelessWidget {
  const _HeaderDateTime({
    required this.now,
    required this.compact,
    this.veryCompact = false,
  });

  final DateTime now;
  final bool compact;
  final bool veryCompact;

  @override
  Widget build(BuildContext context) {
    const weekdays = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final date =
        '${weekdays[now.weekday - 1]}, ${now.day.toString().padLeft(2, '0')} '
        '${months[now.month - 1]} ${now.year}';
    final time =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}:'
        '${now.second.toString().padLeft(2, '0')}';

    return Row(
      mainAxisSize: veryCompact ? MainAxisSize.max : MainAxisSize.min,
      children: [
        Icon(
          Icons.calendar_month_rounded,
          size: veryCompact ? 10 : (compact ? 13 : 16),
          color: Colors.white.withValues(alpha: 0.82),
        ),
        SizedBox(width: veryCompact ? 3 : 6),
        Flexible(
          child: Text(
            date,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: veryCompact ? 8 : (compact ? 9.5 : 12),
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
        ),
        SizedBox(width: veryCompact ? 5 : (compact ? 8 : 14)),
        Icon(
          Icons.schedule_rounded,
          size: veryCompact ? 10 : (compact ? 13 : 16),
          color: Colors.white.withValues(alpha: 0.82),
        ),
        SizedBox(width: veryCompact ? 3 : 6),
        Text(
          time,
          style: GoogleFonts.inter(
            fontFeatures: const [FontFeature.tabularFigures()],
            fontSize: veryCompact ? 8 : (compact ? 9.5 : 12),
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _HeaderMonogramPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.055)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.18, size.height * 0.48),
      size.width * 0.72,
      paint,
    );

    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(size.width * 0.72, 20),
      Offset(size.width * 0.72, size.height - 20),
      line,
    );

    final textPainter = TextPainter(
      text: TextSpan(
        text: 'SI',
        style: TextStyle(
          fontFamily: AppText.family,
          fontSize: size.width * 0.42,
          fontWeight: FontWeight.w900,
          color: Colors.white.withValues(alpha: 0.16),
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(size.width * 0.12, (size.height - textPainter.height) / 2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeaderMedicalPattern extends StatelessWidget {
  const _HeaderMedicalPattern();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _HeaderMedicalPatternPainter());
  }
}

class _HeaderMedicalPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final crossPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.055)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    const step = 58.0;
    for (var x = 20.0; x < size.width; x += step) {
      for (var y = 18.0; y < size.height; y += step) {
        canvas.drawLine(Offset(x - 6, y), Offset(x + 6, y), crossPaint);
        canvas.drawLine(Offset(x, y - 6), Offset(x, y + 6), crossPaint);
      }
    }

    final ecgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final ecg = Path();
    final y = size.height * 0.68;
    ecg.moveTo(size.width * 0.42, y);
    ecg.lineTo(size.width * 0.48, y);
    ecg.lineTo(size.width * 0.50, y - 10);
    ecg.lineTo(size.width * 0.52, y + 8);
    ecg.lineTo(size.width * 0.54, y);
    ecg.lineTo(size.width * 0.68, y);
    canvas.drawPath(ecg, ecgPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Footer slim dengan identitas dan jam operasional.
class AppPageFooter extends StatelessWidget {
  const AppPageFooter({
    super.key,
    this.message,
    this.left,
    this.showClock = true,
  });

  final String? message;
  final String? left;
  final bool showClock;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: compact ? 10 : 12,
      ),
      decoration: const BoxDecoration(
        gradient: AppGradients.footer,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message ??
                  left ??
                  'RSU Sakina Idaman • Anjungan Pendaftaran Mandiri',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: AppText.family,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          Container(width: 1, height: 14, color: Colors.white24),
          const SizedBox(width: 12),
          Text(
            AppInfo.label,
            style: const TextStyle(
              fontFamily: AppText.family,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Colors.white70,
            ),
          ),
          if (showClock && !compact) ...[
            const SizedBox(width: 12),
            Container(width: 1, height: 14, color: Colors.white24),
            const SizedBox(width: 12),
            const LiveClock(),
          ],
        ],
      ),
    );
  }
}

class LiveClock extends StatefulWidget {
  const LiveClock({super.key});

  @override
  State<LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<LiveClock> {
  DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scheduleNextTick();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Timer dijadwalkan ulang tepat di detik berikutnya agar jam tidak meleset.
  void _scheduleNextTick() {
    final now = DateTime.now();
    final delay = Duration(
      milliseconds: (60 - now.second) * 1000 - now.millisecond,
    );
    _timer = Timer(delay, () {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
      _scheduleNextTick();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _format(_now),
      style: const TextStyle(
        fontFamily: AppText.family,
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: Colors.white,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    );
  }

  static String _format(DateTime value) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final hh = value.hour.toString().padLeft(2, '0');
    final mm = value.minute.toString().padLeft(2, '0');
    return '${value.day} ${months[value.month - 1]} ${value.year}  $hh:$mm';
  }
}

/// Latar dekoratif untuk seluruh halaman APM.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child, this.animate = true});

  final Widget child;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: AppGradients.brandSoft),
          ),
        ),
        const Positioned.fill(child: _StripedBackdrop()),
        Positioned(
          right: -80,
          top: -60,
          child: _GlowBubble(
            color: AppColors.primary,
            size: 260,
            alignment: Alignment.bottomRight,
          ),
        ),
        Positioned(
          left: -90,
          bottom: -70,
          child: _GlowBubble(
            color: AppColors.accent,
            size: 240,
            alignment: Alignment.topRight,
          ),
        ),
        Positioned(
          right: 80,
          bottom: -40,
          child: _GlowBubble(
            color: AppColors.bpjs,
            size: 180,
            alignment: Alignment.topLeft,
          ),
        ),
        child,
      ],
    );
  }
}

class _StripedBackdrop extends StatelessWidget {
  const _StripedBackdrop();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _DiagonalStripePainter());
  }
}

class _DiagonalStripePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    canvas.save();
    canvas.clipRect(rect);

    // 1. Background gradient
    final background = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const ui.Color.fromARGB(255, 106, 190, 221),
          const Color(0xFFD8EFF4),
          const ui.Color.fromARGB(255, 15, 109, 81),
          const Color(0xFFC7DDF2),
        ],
        stops: const [0.0, 0.36, 0.72, 1.0],
      ).createShader(rect);

    canvas.drawRect(rect, background);

    // 2. Aurora-like color blooms
    final blueBloom = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.95, -0.85),
        radius: 1.15,
        colors: [
          const Color(0xFF55B9E8).withValues(alpha: 0.22),
          const Color(0xFF55B9E8).withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, blueBloom);

    final tealBloom = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.95, 0.65),
        radius: 1.0,
        colors: [
          const Color(0xFF42CBA2).withValues(alpha: 0.18),
          const Color(0xFF42CBA2).withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, tealBloom);

    // 3. Diagonal stripes
    const spacing = 145.0;
    const bandWidth = 65.0;

    final stripePaint = Paint()..style = PaintingStyle.fill;

    for (
      double x = -size.height - bandWidth;
      x < size.width + size.height;
      x += spacing
    ) {
      final index = (x / spacing).round();

      final colors = index % 3 == 0
          ? [
              AppColors.primary.withValues(alpha: 0.0),
              AppColors.primary.withValues(alpha: 0.045),
              AppColors.accent.withValues(alpha: 0.025),
              AppColors.primary.withValues(alpha: 0.0),
            ]
          : [
              Colors.white.withValues(alpha: 0.0),
              Colors.white.withValues(alpha: 0.45),
              Colors.white.withValues(alpha: 0.0),
            ];

      stripePaint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
      ).createShader(rect);

      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + bandWidth, 0)
        ..lineTo(x + bandWidth + size.height, size.height)
        ..lineTo(x + size.height, size.height)
        ..close();

      canvas.drawPath(path, stripePaint);
    }

    // 4. Soft glow
    final glow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.65, -0.75),
        radius: 1.15,
        colors: [
          Colors.white.withValues(alpha: 0.32),
          AppColors.primary.withValues(alpha: 0.035),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(rect);

    canvas.drawRect(rect, glow);

    // 5. Watermark SAKINA
    final fontSize = (size.width * 0.17).clamp(36.0, 150.0);

    final textPainter = TextPainter(
      text: TextSpan(
        style: TextStyle(
          fontFamily: AppText.family,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: fontSize * 0.055,
          color: AppColors.primary.withValues(alpha: 0.065),
        ),
        children: const [TextSpan(text: 'RSU SAKINA\nIDAMAN')],
      ),
      textDirection: ui.TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: size.width * 1.5);

    canvas.save();

    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.12);

    textPainter.paint(
      canvas,
      Offset(-textPainter.width / 2, -textPainter.height / 2),
    );

    canvas.restore();

    // 6. Brand text kecil
    final brandPainter = TextPainter(
      text: TextSpan(
        text: 'RSU SAKINA IDAMAN',
        style: TextStyle(
          fontFamily: AppText.family,
          fontSize: (size.width * 0.018).clamp(9.0, 15.0),
          fontWeight: FontWeight.w800,
          letterSpacing: 3.0,
          color: AppColors.primary.withValues(alpha: 0.12),
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();

    brandPainter.paint(
      canvas,
      Offset(
        size.width - brandPainter.width - 24,
        size.height - brandPainter.height - 20,
      ),
    );

    // 7. Decorative glow bottom
    final bottomGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.85, 0.95),
        radius: 0.8,
        colors: [AppColors.primary.withValues(alpha: 0.07), Colors.transparent],
      ).createShader(rect);

    canvas.drawRect(rect, bottomGlow);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DiagonalStripePainter oldDelegate) => false;
}

class _GlowBubble extends StatelessWidget {
  const _GlowBubble({
    required this.color,
    required this.size,
    required this.alignment,
  });

  final Color color;
  final double size;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.16),
              color.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lottie-free animated "scan capsule" untuk memberi kesan scanner aktif.
class ScanPulse extends StatefulWidget {
  const ScanPulse({super.key, this.color = AppColors.accent});

  final Color color;

  @override
  State<ScanPulse> createState() => _ScanPulseState();
}

class _ScanPulseState extends State<ScanPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final progress = Curves.easeInOut.transform(_controller.value);
        return SizedBox(
          width: 64,
          height: 10,
          child: Stack(
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 3,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: widget.color.withValues(alpha: 0.14),
                  ),
                ),
              ),
              Positioned(
                left: 23 * progress,
                top: 3,
                child: Transform.scale(
                  scale: 0.82 + (0.18 * (1 - (progress - 0.5).abs() * 2)),
                  child: Container(
                    width: 18,
                    height: 4,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      color: widget.color,
                      boxShadow: [
                        BoxShadow(
                          color: widget.color.withValues(alpha: 0.7),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
