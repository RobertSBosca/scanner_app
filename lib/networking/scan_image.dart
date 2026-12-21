import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

typedef EncodedScanImage = ({Uint8List bytes, String filename});

const _imageEncoder = MethodChannel('scanner_app/scan_image');
const _uploadBitsPerSecond = 1000000;

Duration _uploadTime(int bytes) => Duration(
  microseconds:
      bytes * 8 * Duration.microsecondsPerSecond ~/ _uploadBitsPerSecond,
);

bool webpSavesUploadTime({
  required int pngBytes,
  required int webpBytes,
  required Duration conversionTime,
}) {
  return webpBytes > 0 &&
      webpBytes < pngBytes &&
      conversionTime <= _uploadTime(pngBytes - webpBytes);
}

Future<EncodedScanImage> encodeScanImage(ui.Image image) async {
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  if (png == null) {
    throw StateError('Could not encode the scanned image');
  }
  final pngBytes = png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
  final fallback = (bytes: pngBytes, filename: 'scan.png');
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return fallback;
  }

  // PNG was already needed by the previous upload path. Only spend additional
  // time on WebP when the smaller payload earns that time back on the wire.
  final timer = Stopwatch()..start();
  try {
    final budget = _uploadTime(pngBytes.length);
    final pixels = await image
        .toByteData(format: ui.ImageByteFormat.rawStraightRgba)
        .timeout(budget);
    final remaining = budget - timer.elapsed;
    if (pixels == null || remaining <= Duration.zero) return fallback;
    final result = await _imageEncoder
        .invokeMethod<Uint8List>('encodeWebp', {
          'width': image.width,
          'height': image.height,
          'pixels': pixels.buffer.asUint8List(
            pixels.offsetInBytes,
            pixels.lengthInBytes,
          ),
        })
        .timeout(remaining);
    if (result != null &&
        webpSavesUploadTime(
          pngBytes: pngBytes.length,
          webpBytes: result.length,
          conversionTime: timer.elapsed,
        )) {
      return (bytes: result, filename: 'scan.webp');
    }
  } on TimeoutException {
    return fallback;
  } on MissingPluginException {
    return fallback;
  } on PlatformException catch (error) {
    debugPrint('WebP encoding failed: ${error.code}');
  }
  return fallback;
}
