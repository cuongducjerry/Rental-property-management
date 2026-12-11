import 'package:flutter/material.dart';

enum AppIcon {
  dashboard,
  room,
  invoice,
  issue,
  profile,
  contract,
  residents,
  qr,
  bell,
  chat,
  bolt,
  water,
  bank,
  mapPin,
  camera,
  share,
  shield,
  plus,
  check,
  home,
  edit,
  trash,
  logout,
  search,
  key,
  moon,
  lock,
  copy,
  alert,
}

class AppSvgIcon extends StatelessWidget {
  final AppIcon icon;
  final double size;
  final Color? color;
  final double strokeWidth;

  const AppSvgIcon(
    this.icon, {
    super.key,
    this.size = 22,
    this.color,
    this.strokeWidth = 2.0,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        color ?? IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _VectorIconPainter(
          icon: icon,
          color: effectiveColor,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _VectorIconPainter extends CustomPainter {
  final AppIcon icon;
  final Color color;
  final double strokeWidth;

  const _VectorIconPainter({
    required this.icon,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / 24.0;
    final scaleY = size.height / 24.0;
    canvas.save();
    canvas.scale(scaleX, scaleY);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (icon) {
      case AppIcon.dashboard:
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(3, 3, 7, 9), const Radius.circular(1.5)), paint);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 3, 7, 5), const Radius.circular(1.5)), paint);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 12, 7, 9), const Radius.circular(1.5)), paint);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(3, 16, 7, 5), const Radius.circular(1.5)), paint);
      case AppIcon.room:
        canvas.drawPath(
          Path()
            ..moveTo(13, 4)..lineTo(18, 4)..lineTo(18, 20)
            ..moveTo(2, 20)..lineTo(5, 20)
            ..moveTo(13, 20)..lineTo(22, 20)
            ..moveTo(5, 20)..lineTo(5, 5.5)..lineTo(13, 3.5)..lineTo(13, 20.5)..lineTo(5, 20),
          paint,
        );
        canvas.drawCircle(const Offset(10, 12), 0.7, paint);
      case AppIcon.invoice:
        canvas.drawPath(
          Path()
            ..moveTo(4, 2)..lineTo(4, 22)..lineTo(6, 21)..lineTo(8, 22)..lineTo(10, 21)
            ..lineTo(12, 22)..lineTo(14, 21)..lineTo(16, 22)..lineTo(18, 21)..lineTo(20, 22)
            ..lineTo(20, 2)..lineTo(18, 3)..lineTo(16, 2)..lineTo(14, 3)..lineTo(12, 2)
            ..lineTo(10, 3)..lineTo(8, 2)..lineTo(6, 3)..close(),
          paint,
        );
        canvas.drawLine(const Offset(8, 9), const Offset(16, 9), paint);
        canvas.drawLine(const Offset(8, 13), const Offset(16, 13), paint);
        canvas.drawLine(const Offset(8, 17), const Offset(13, 17), paint);
      case AppIcon.issue:
        canvas.drawPath(
          Path()
            ..moveTo(14.7, 6.3)..lineTo(17.7, 9.3)
            ..moveTo(19, 3)..lineTo(21, 5)..lineTo(14, 12)..lineTo(12, 10)..close()
            ..moveTo(12, 12)..lineTo(4.5, 19.5)..lineTo(3, 18)..lineTo(10.5, 10.5),
          paint,
        );
      case AppIcon.profile:
        canvas.drawCircle(const Offset(12, 7.5), 4, paint);
        canvas.drawPath(
          Path()..moveTo(4, 21)..quadraticBezierTo(4, 15, 12, 15)..quadraticBezierTo(20, 15, 20, 21),
          paint,
        );
      case AppIcon.contract:
        canvas.drawPath(
          Path()
            ..moveTo(6, 2)..lineTo(14, 2)..lineTo(20, 8)..lineTo(20, 22)..lineTo(6, 22)..close()
            ..moveTo(14, 2)..lineTo(14, 8)..lineTo(20, 8)
            ..moveTo(9, 13)..lineTo(16, 13)
            ..moveTo(9, 17)..lineTo(16, 17),
          paint,
        );
      case AppIcon.residents:
        canvas.drawCircle(const Offset(9, 7.5), 3.5, paint);
        canvas.drawPath(
          Path()..moveTo(2, 21)..quadraticBezierTo(2, 15.5, 9, 15.5)..quadraticBezierTo(16, 15.5, 16, 21),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(16.5, 4.5)..quadraticBezierTo(19.5, 5.5, 19.5, 8)..quadraticBezierTo(19.5, 10.5, 16.5, 11.5)
            ..moveTo(17.5, 15.5)..quadraticBezierTo(22, 16.5, 22, 21),
          paint,
        );
      case AppIcon.qr:
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(3, 3, 6, 6), const Radius.circular(1)), paint);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(15, 3, 6, 6), const Radius.circular(1)), paint);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(3, 15, 6, 6), const Radius.circular(1)), paint);
        canvas.drawPath(
          Path()
            ..moveTo(15, 15)..lineTo(21, 15)..moveTo(15, 15)..lineTo(15, 21)
            ..moveTo(19, 19)..lineTo(21, 19)..moveTo(21, 19)..lineTo(21, 21)
            ..moveTo(12, 4)..lineTo(12, 12)..lineTo(4, 12),
          paint,
        );
      case AppIcon.bell:
        canvas.drawPath(
          Path()
            ..moveTo(6, 9)..quadraticBezierTo(6, 3, 12, 3)..quadraticBezierTo(18, 3, 18, 9)
            ..lineTo(19.5, 17)..lineTo(4.5, 17)..close()
            ..moveTo(10, 20)..quadraticBezierTo(12, 22, 14, 20),
          paint,
        );
      case AppIcon.chat:
        canvas.drawPath(
          Path()
            ..moveTo(21, 11.5)..cubicTo(21, 16.2, 17, 20, 12, 20)
            ..lineTo(8.5, 20)..lineTo(3, 22)..lineTo(4.5, 17)
            ..cubicTo(3.5, 15.4, 3, 13.5, 3, 11.5)
            ..cubicTo(3, 6.8, 7, 3, 12, 3)..cubicTo(17, 3, 21, 6.8, 21, 11.5),
          paint,
        );
      case AppIcon.bolt:
        canvas.drawPath(
          Path()
            ..moveTo(13, 2)..lineTo(4, 14)..lineTo(12, 14)..lineTo(11, 22)..lineTo(20, 10)..lineTo(12, 10)..close(),
          paint,
        );
      case AppIcon.water:
        canvas.drawPath(
          Path()
            ..moveTo(12, 2.5)
            ..cubicTo(12, 2.5, 19, 10, 19, 15)
            ..cubicTo(19, 18.9, 15.9, 22, 12, 22)
            ..cubicTo(8.1, 22, 5, 18.9, 5, 15)
            ..cubicTo(5, 10, 12, 2.5, 12, 2.5),
          paint,
        );
      case AppIcon.bank:
        canvas.drawPath(
          Path()
            ..moveTo(3, 21)..lineTo(21, 21)
            ..moveTo(3, 8)..lineTo(12, 3)..lineTo(21, 8)..close()
            ..moveTo(6, 10)..lineTo(6, 19)
            ..moveTo(10, 10)..lineTo(10, 19)
            ..moveTo(14, 10)..lineTo(14, 19)
            ..moveTo(18, 10)..lineTo(18, 19),
          paint,
        );
      case AppIcon.mapPin:
        canvas.drawPath(
          Path()
            ..moveTo(12, 21)
            ..cubicTo(12, 21, 19, 14.5, 19, 9.5)
            ..cubicTo(19, 5.5, 15.9, 2.5, 12, 2.5)
            ..cubicTo(8.1, 2.5, 5, 5.5, 5, 9.5)
            ..cubicTo(5, 14.5, 12, 21, 12, 21),
          paint,
        );
        canvas.drawCircle(const Offset(12, 9.5), 2.8, paint);
      case AppIcon.camera:
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(2.5, 7, 19, 13), const Radius.circular(2.5)), paint);
        canvas.drawPath(Path()..moveTo(7.5, 7)..lineTo(9.5, 4)..lineTo(14.5, 4)..lineTo(16.5, 7), paint);
        canvas.drawCircle(const Offset(12, 13.5), 3.2, paint);
      case AppIcon.share:
        canvas.drawCircle(const Offset(18, 5), 2.8, paint);
        canvas.drawCircle(const Offset(6, 12), 2.8, paint);
        canvas.drawCircle(const Offset(18, 19), 2.8, paint);
        canvas.drawLine(const Offset(8.5, 10.6), const Offset(15.5, 6.4), paint);
        canvas.drawLine(const Offset(8.5, 13.4), const Offset(15.5, 17.6), paint);
      case AppIcon.shield:
        canvas.drawPath(
          Path()
            ..moveTo(12, 2.5)..lineTo(4, 6)..lineTo(4, 12)
            ..cubicTo(4, 17, 7.5, 20.5, 12, 22)
            ..cubicTo(16.5, 20.5, 20, 17, 20, 12)..lineTo(20, 6)..close()
            ..moveTo(9, 12)..lineTo(11, 14)..lineTo(15.5, 9.5),
          paint,
        );
      case AppIcon.plus:
        canvas.drawLine(const Offset(12, 5), const Offset(12, 19), paint);
        canvas.drawLine(const Offset(5, 12), const Offset(19, 12), paint);
      case AppIcon.check:
        canvas.drawPath(Path()..moveTo(4.5, 12.5)..lineTo(9.5, 17.5)..lineTo(19.5, 6.5), paint);
      case AppIcon.home:
        canvas.drawPath(
          Path()
            ..moveTo(3, 10.5)..lineTo(12, 3)..lineTo(21, 10.5)..lineTo(21, 20.5)
            ..lineTo(3, 20.5)..close()
            ..moveTo(9.5, 20.5)..lineTo(9.5, 13.5)..lineTo(14.5, 13.5)..lineTo(14.5, 20.5),
          paint,
        );
      case AppIcon.edit:
        canvas.drawPath(
          Path()
            ..moveTo(16.5, 3.5)..lineTo(20.5, 7.5)..lineTo(8, 20)..lineTo(3, 21)..lineTo(4, 16)..close(),
          paint,
        );
      case AppIcon.trash:
        canvas.drawPath(
          Path()
            ..moveTo(3, 6)..lineTo(21, 6)
            ..moveTo(8, 6)..lineTo(8, 3.5)..lineTo(16, 3.5)..lineTo(16, 6)
            ..moveTo(6, 6)..lineTo(7, 20.5)..lineTo(17, 20.5)..lineTo(18, 6),
          paint,
        );
      case AppIcon.logout:
        canvas.drawPath(
          Path()
            ..moveTo(9, 21)..lineTo(4, 21)..lineTo(4, 3)..lineTo(9, 3)
            ..moveTo(16, 17)..lineTo(21, 12)..lineTo(16, 7)
            ..moveTo(21, 12)..lineTo(9, 12),
          paint,
        );
      case AppIcon.search:
        canvas.drawCircle(const Offset(11, 11), 7, paint);
        canvas.drawLine(const Offset(16.2, 16.2), const Offset(21, 21), paint);
      case AppIcon.key:
        canvas.drawCircle(const Offset(7.5, 15.5), 4.5, paint);
        canvas.drawPath(
          Path()
            ..moveTo(10.8, 12.2)..lineTo(20.5, 2.5)
            ..moveTo(16, 7)..lineTo(19, 10)
            ..moveTo(18.5, 4.5)..lineTo(21, 7),
          paint,
        );
      case AppIcon.moon:
        canvas.drawPath(
          Path()
            ..moveTo(13.5, 3.2)
            ..cubicTo(8.2, 3.8, 4.5, 8.6, 5.2, 13.8)
            ..cubicTo(6, 19, 11, 22, 16.2, 20.8)
            ..cubicTo(18.5, 20.2, 20.3, 18.6, 21.2, 16.5)
            ..cubicTo(16.5, 17.5, 12.2, 13.8, 12.2, 9)
            ..cubicTo(12.2, 6.8, 12.7, 4.8, 13.5, 3.2),
          paint,
        );
      case AppIcon.lock:
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(4, 11, 16, 10), const Radius.circular(2.5)), paint);
        canvas.drawPath(
          Path()..moveTo(7.5, 11)..lineTo(7.5, 7.5)..cubicTo(7.5, 4.5, 16.5, 4.5, 16.5, 7.5)..lineTo(16.5, 11),
          paint,
        );
      case AppIcon.copy:
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(8, 8, 13, 13), const Radius.circular(2)), paint);
        canvas.drawPath(
          Path()..moveTo(5, 16)..cubicTo(3.8, 16, 3, 15.2, 3, 14)..lineTo(3, 5)..cubicTo(3, 3.8, 3.8, 3, 5, 3)..lineTo(14, 3)..cubicTo(15.2, 3, 16, 3.8, 16, 5),
          paint,
        );
      case AppIcon.alert:
        canvas.drawPath(
          Path()..moveTo(12, 3)..lineTo(21.5, 19.5)..lineTo(2.5, 19.5)..close(),
          paint,
        );
        canvas.drawLine(const Offset(12, 9.5), const Offset(12, 14), paint);
        canvas.drawCircle(const Offset(12, 16.8), 0.6, paint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_VectorIconPainter old) =>
      old.icon != icon || old.color != color || old.strokeWidth != strokeWidth;
}
