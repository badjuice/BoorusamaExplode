// Dart imports:
import 'dart:math' as math;

// Package imports:
import 'package:i18n/i18n.dart';
import 'package:kurumi/material.dart';

const _kYellow = Color(0xFFFFD100);
const _kBlack = Color(0xFF111111);

/// Shown under the last result: a black and yellow caution tape, slightly
/// tilted, with the end-of-results message on it.
class EndOfResultsTape extends StatelessWidget {
  const EndOfResultsTape({super.key});

  @override
  Widget build(BuildContext context) {
    // Wider than the screen and clipped at its edges, so the tilted tape
    // looks stretched across rather than ending short of the sides.
    return ClipRect(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Transform.rotate(
          angle: -2 * math.pi / 180,
          child: SizedBox(
            height: 40,
            child: OverflowBox(
              maxWidth: double.infinity,
              child: SizedBox(
                width: MediaQuery.sizeOf(context).width + 80,
                height: 40,
                child: CustomPaint(
                  painter: const _StripePainter(),
                  child: Center(
                    child: DecoratedBox(
                      decoration: const BoxDecoration(color: _kBlack),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        child: Text(
                          context.t.infinite_scroll.end_of_results
                              .toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _kYellow,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StripePainter extends CustomPainter {
  const _StripePainter();

  static const _stripe = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..save()
      ..clipRect(rect)
      ..drawRect(rect, Paint()..color = _kYellow);

    final black = Paint()..color = _kBlack;
    for (var x = -size.height; x < size.width + size.height; x += _stripe * 2) {
      canvas.drawPath(
        Path()
          ..moveTo(x, size.height)
          ..lineTo(x + _stripe, size.height)
          ..lineTo(x + _stripe + size.height, 0)
          ..lineTo(x + size.height, 0)
          ..close(),
        black,
      );
    }

    // Thin black edges, like the printed border on real tape.
    final edge = Paint()
      ..color = _kBlack
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas
      ..drawLine(Offset.zero, Offset(size.width, 0), edge)
      ..drawLine(Offset(0, size.height), Offset(size.width, size.height), edge)
      ..restore();
  }

  @override
  bool shouldRepaint(_StripePainter oldDelegate) => false;
}
