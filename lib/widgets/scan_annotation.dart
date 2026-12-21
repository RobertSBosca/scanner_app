import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

typedef ScannedCode = ({String value, List<Offset> corners, bool regexFailed});

class ScanAnnotationPainter extends CustomPainter {
  const ScanAnnotationPainter({
    required this.codes,
    required this.imageSize,
    required this.color,
    this.strokeScale = 1,
  });

  final List<ScannedCode> codes;
  final Size imageSize;
  final Color color;
  final double strokeScale;

  @override
  void paint(Canvas canvas, Size size) {
    if (imageSize.isEmpty || size.isEmpty) return;
    final fittedSize = applyBoxFit(BoxFit.contain, imageSize, size).destination;
    final imageRect = Alignment.center.inscribe(fittedSize, Offset.zero & size);
    final outline = Path();
    final labels = <({String value, Rect bounds})>[];

    for (final code in codes.where((code) => code.corners.length >= 4)) {
      final path = Path()
        ..addPolygon([
          for (final corner in code.corners)
            Offset(
              imageRect.left + corner.dx * imageRect.width / imageSize.width,
              imageRect.top + corner.dy * imageRect.height / imageSize.height,
            ),
        ], true);
      outline.addPath(path, Offset.zero);
      labels.add((value: code.value, bounds: path.getBounds()));
    }

    canvas
      ..save()
      ..clipRect(imageRect)
      ..drawPath(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 10 * strokeScale
          ..color = Colors.black,
      )
      ..drawPath(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 4 * strokeScale
          ..color = color,
      );
    for (final label in labels) {
      _paintLabel(canvas, imageRect, label.bounds, label.value);
    }
    canvas.restore();
  }

  void _paintLabel(Canvas canvas, Rect image, Rect bounds, String value) {
    final padding = 4 * strokeScale;
    final gap = 6 * strokeScale;
    if (image.width <= 2 * padding) return;
    final text = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          color: Colors.white,
          fontSize: 13 * strokeScale,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: image.width - 2 * padding);
    final width = text.width + 2 * padding;
    final height = text.height + 2 * padding;
    if (height <= image.height) {
      final left = (bounds.center.dx - width / 2)
          .clamp(image.left, image.right - width)
          .toDouble();
      final below = bounds.bottom + gap;
      final top =
          (below + height <= image.bottom ? below : bounds.top - gap - height)
              .clamp(image.top, image.bottom - height)
              .toDouble();
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, width, height),
          Radius.circular(padding),
        ),
        Paint()..color = const Color(0xE6000000),
      );
      text.paint(canvas, Offset(left + padding, top + padding));
    }
    text.dispose();
  }

  @override
  bool shouldRepaint(ScanAnnotationPainter oldDelegate) {
    return oldDelegate.codes != codes ||
        oldDelegate.imageSize != imageSize ||
        oldDelegate.color != color ||
        oldDelegate.strokeScale != strokeScale;
  }
}

Future<Uint8List> renderAnnotatedScan({
  required Uint8List frame,
  required List<ScannedCode> codes,
  required Size imageSize,
  required Color color,
}) async {
  final codec = await ui.instantiateImageCodec(frame);
  try {
    final source = (await codec.getNextFrame()).image;
    try {
      final size = Size(source.width.toDouble(), source.height.toDouble());
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawImage(source, Offset.zero, Paint());
      ScanAnnotationPainter(
        codes: codes,
        imageSize: imageSize.isEmpty ? size : imageSize,
        color: color,
        strokeScale: (size.shortestSide / 480).clamp(1.0, 3.0),
      ).paint(canvas, size);
      final picture = recorder.endRecording();
      try {
        final annotated = await picture.toImage(source.width, source.height);
        try {
          final data = await annotated.toByteData(
            format: ui.ImageByteFormat.png,
          );
          if (data == null) {
            throw StateError('Could not encode the scanned image');
          }
          return data.buffer.asUint8List(
            data.offsetInBytes,
            data.lengthInBytes,
          );
        } finally {
          annotated.dispose();
        }
      } finally {
        picture.dispose();
      }
    } finally {
      source.dispose();
    }
  } finally {
    codec.dispose();
  }
}
