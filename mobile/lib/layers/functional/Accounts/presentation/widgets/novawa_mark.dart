import 'package:flutter/material.dart';

class NovawaMark extends StatelessWidget {
  const NovawaMark({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: const _NovawaMarkPainter()),
      );
}

class _NovawaMarkPainter extends CustomPainter {
  const _NovawaMarkPainter();

  static const double _viewBoxSize = 100;

  Path _roundedSquare(double halfSize, double cornerStart) => Path()
    ..moveTo(-cornerStart, -halfSize)
    ..lineTo(cornerStart, -halfSize)
    ..quadraticBezierTo(halfSize, -halfSize, halfSize, -cornerStart)
    ..lineTo(halfSize, cornerStart)
    ..quadraticBezierTo(halfSize, halfSize, cornerStart, halfSize)
    ..lineTo(-cornerStart, halfSize)
    ..quadraticBezierTo(-halfSize, halfSize, -halfSize, cornerStart)
    ..lineTo(-halfSize, -cornerStart)
    ..quadraticBezierTo(-halfSize, -halfSize, -cornerStart, -halfSize)
    ..close();

  Path _polygon(List<Offset> corners) => Path()..addPolygon(corners, true);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / _viewBoxSize, size.height / _viewBoxSize)
      ..translate(_viewBoxSize / 2, _viewBoxSize / 2);
    canvas
      ..drawPath(_roundedSquare(50, 28), Paint()..color = Colors.white)
      ..drawPath(_roundedSquare(46, 27), Paint()..color = const Color(0xFF0B0B0F));
    final octagon = _polygon(const [
      Offset(-38.4, 24.0), Offset(-35.6, -24.0), Offset(-14.4, -44.0), Offset(19.6, -44.0),
      Offset(38.4, -24.0), Offset(35.6, 24.0), Offset(14.4, 44.0), Offset(-19.6, 44.0),
    ]);
    final star = _polygon(const [
      Offset(-5.6, -6.0), Offset(-25.0, 0.0), Offset(-6.4, 6.0), Offset(-1.9, 32.5),
      Offset(5.6, 6.0), Offset(25.0, 0.0), Offset(6.4, -6.0), Offset(1.9, -32.5),
    ]);
    canvas
      ..drawPath(Path.combine(PathOperation.difference, octagon, star), Paint()..color = Colors.white)
      ..restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
