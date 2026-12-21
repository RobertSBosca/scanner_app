import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scanner_app/networking/scan_image.dart';
import 'package:scanner_app/state_management/scan_validation.dart';
import 'package:scanner_app/state_management/tabs_controller.dart';
import 'package:scanner_app/widgets/navbar.dart';
import 'package:scanner_app/l10n/app_localizations.dart';
import 'package:scanner_app/widgets/barcode_feedback.dart';
import 'package:scanner_app/widgets/scan_annotation.dart';

class BarcodeScannerPage extends StatefulWidget {
  const BarcodeScannerPage({
    super.key,
    required this.scanValidation,
    required this.multipleCodes,
    required this.onMultipleCodesChanged,
  });

  final ScanValidation scanValidation;
  final bool multipleCodes;
  final ValueChanged<bool> onMultipleCodesChanged;

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage>
    with WidgetsBindingObserver {
  late final MobileScannerController _mobileScannerController;
  Future<void> _cameraWork = Future<void>.value();
  bool _isInputTab = false;
  bool _isForeground = true;

  bool get _cameraVisible => _isInputTab && _isForeground;
  bool get _cameraPaused => _pendingScan != null || _showingScanError;
  bool get _shouldRunCamera => _cameraVisible && !_cameraPaused;

  bool reverseCam = false;
  bool _canScan = false;
  bool _sending = false;
  bool _showingScanError = false;
  _PendingScan? _pendingScan;
  double _currentZoom = 0;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    final lifecycle = binding.lifecycleState;
    _isForeground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    binding.addObserver(this);
    _mobileScannerController = MobileScannerController(
      autoStart: false,
      autoZoom: true,
      initialZoom: 0,
      returnImage: true,
      cameraResolution: Size(1920, 1080),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isInputTab = TabsController.of(context).selectedIndex == 0;
    if (_isInputTab == isInputTab) return;
    _isInputTab = isInputTab;
    if (!isInputTab) _canScan = false;
    // Let MobileScanner attach its controller before issuing camera commands.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncCamera();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isForeground = state == AppLifecycleState.resumed;
    if (_isForeground == isForeground) return;
    _isForeground = isForeground;
    if (!isForeground) _canScan = false;
    _syncCamera();
  }

  // A camera switch can start another session, so it must finish before
  // stopping the camera when the tab is hidden.
  void _queueCameraWork(Future<void> Function() work) {
    _cameraWork = _cameraWork.then((_) async {
      if (!mounted) return;
      try {
        await work();
      } catch (error) {
        debugPrint('Camera operation failed: $error');
      }
    });
  }

  void _syncCamera() {
    _queueCameraWork(() async {
      final controller = _mobileScannerController;
      final camera = controller.value;
      if (!_cameraVisible) {
        await controller.stop();
      } else if (_cameraPaused) {
        await controller.pause();
      } else if (!camera.isRunning) {
        await controller.start(
          cameraDirection: camera.cameraDirection == CameraFacing.unknown
              ? null
              : camera.cameraDirection,
          cameraLensType: camera.cameraLensType,
        );
        if (mounted &&
            _shouldRunCamera &&
            controller.value.isRunning &&
            _currentZoom > 0) {
          await controller.setZoomScale(_currentZoom);
        }
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_cameraWork.whenComplete(_mobileScannerController.dispose));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    final pendingScan = _pendingScan;
    return SafeArea(
      top: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(labels.barcodeScanner),
          actions: [
            if (!_cameraPaused)
              IconButton(
                tooltip: labels.scanMultipleCodes,
                iconSize: 20,
                isSelected: widget.multipleCodes,
                icon: const Icon(Icons.layers_outlined),
                selectedIcon: const Icon(Icons.layers),
                color: widget.multipleCodes
                    ? Theme.of(context).colorScheme.primary
                    : null,
                onPressed: () =>
                    widget.onMultipleCodesChanged(!widget.multipleCodes),
              ),
          ],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
          ),
        ),

        body: Stack(
          children: [
            MobileScanner(
              controller: _mobileScannerController,
              fit: pendingScan == null ? BoxFit.cover : BoxFit.contain,
              overlayBuilder: pendingScan == null
                  ? null
                  : (context, constraints) => Stack(
                      fit: StackFit.expand,
                      children: [
                        if (pendingScan.frame case final frame?)
                          ColoredBox(
                            color: Colors.black,
                            child: Image.memory(frame, fit: BoxFit.contain),
                          ),
                        CustomPaint(
                          key: const ValueKey('frozen-barcode-outline'),
                          painter: ScanAnnotationPainter(
                            codes: pendingScan.codes,
                            imageSize: pendingScan.imageSize,
                            color: pendingScan.outlineColor,
                          ),
                        ),
                      ],
                    ),
              onDetect: _handleCapture,
            ),
            if (!_cameraPaused)
              Positioned(
                top: 10,
                left: 10,
                child: Row(
                  children: [
                    FloatingActionButton.small(
                      onPressed: () => _queueCameraWork(() async {
                        if (!_shouldRunCamera) return;
                        await _mobileScannerController.toggleTorch();
                        if (mounted && _shouldRunCamera) {
                          await changeLense(_mobileScannerController);
                        }
                      }),
                      child: const Icon(Icons.lens_outlined),
                    ),
                    Center(
                      widthFactor: 1.7,
                      child: Slider(
                        value: _currentZoom,
                        min: 0,
                        max: 1,
                        onChanged: (value) {
                          setState(() => _currentZoom = value);
                          _mobileScannerController.setZoomScale(value);
                        },
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        floatingActionButton: _cameraPaused
            ? null
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ValueListenableBuilder<MobileScannerState>(
                    valueListenable: _mobileScannerController,
                    builder: (context, camera, _) => FloatingActionButton.small(
                      onPressed: () => _queueCameraWork(() async {
                        if (_shouldRunCamera) {
                          await _mobileScannerController.toggleTorch();
                        }
                      }),
                      child: Icon(
                        camera.torchState == TorchState.on
                            ? Icons.flash_on
                            : Icons.flash_off,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTapDown: (_) {
                      _canScan = !_sending;
                    },
                    onTapUp: (_) {
                      _canScan = false;
                    },
                    onTapCancel: () {
                      _canScan = false;
                    },
                    child: FloatingActionButton(
                      onPressed: () => (),
                      child: const Icon(Icons.barcode_reader),
                    ),
                  ),
                  FloatingActionButton.small(
                    onPressed: () => _queueCameraWork(() async {
                      if (!_shouldRunCamera) return;
                      await _mobileScannerController.switchCamera();
                      if (mounted) {
                        setState(() {
                          reverseCam =
                              _mobileScannerController.value.cameraDirection ==
                              CameraFacing.front;
                        });
                      }
                    }),
                    child: Icon(
                      reverseCam ? Icons.camera_rear : Icons.camera_front,
                    ),
                  ),
                ],
              ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        bottomNavigationBar: pendingScan == null
            ? const Navbar()
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PendingScanBar(
                    codes: pendingScan.codes,
                    sending: _sending,
                    onSend: _sendPendingScan,
                    onCancel: _clearScan,
                  ),
                  const Navbar(),
                ],
              ),
      ),
    );
  }

  Future<void> _handleCapture(BarcodeCapture capture) async {
    if (!_canScan || !_shouldRunCamera || _sending) return;
    _canScan = false;

    final barcodes = widget.multipleCodes
        ? capture.barcodes
        : capture.barcodes.take(1);
    final scanned = <String, ScannedCode>{};
    var unreadable = capture.barcodes.isEmpty;
    for (final barcode in barcodes) {
      final value = barcode.rawValue;
      if (value == null || value.isEmpty) {
        unreadable = true;
      } else {
        scanned.putIfAbsent(
          value,
          () => (
            value: value,
            corners: barcode.corners,
            regexFailed: !widget.scanValidation.accepts(value),
          ),
        );
      }
    }

    if (scanned.isNotEmpty) {
      final isLandscape =
          switch (_mobileScannerController.value.deviceOrientation) {
            DeviceOrientation.landscapeLeft ||
            DeviceOrientation.landscapeRight => true,
            _ => false,
          };
      final scan = _PendingScan(
        codes: scanned.values.toList(),
        // Android reports the returned JPEG's dimensions. iOS reports
        // portrait-oriented dimensions even for a landscape frame.
        imageSize:
            isLandscape &&
                (capture.image == null ||
                    defaultTargetPlatform == TargetPlatform.iOS)
            ? capture.size.flipped
            : capture.size,
        frame: capture.image,
        outlineColor: _outlineColor(context),
      );
      setState(() => _pendingScan = scan);
      _syncCamera();
      if (scan.frame != null) {
        // Show the frozen preview first, then prepare the upload during review.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && identical(_pendingScan, scan)) {
            scan.prepareImage().ignore();
          }
        });
      }
    }

    final mismatches = [
      for (final code in scanned.values)
        if (code.regexFailed) code.value,
    ];
    if (mismatches.isNotEmpty || unreadable) {
      final labels = AppLocalizations.of(context)!;
      final message = [
        if (mismatches.isNotEmpty)
          scanned.length == 1
              ? labels.scanPatternMismatch
              : labels.scanMarkedPattern,
        if (unreadable)
          scanned.isEmpty
              ? labels.unreadableBarcode
              : labels.scanSkippedUnreadable,
      ].join('\n');
      await _showScanError(
        message: message,
        code: mismatches.isEmpty ? null : mismatches.join('\n'),
        type: mismatches.isEmpty
            ? BarcodeErrorType.input
            : BarcodeErrorType.pattern,
      );
    }
  }

  Future<void> _sendPendingScan() async {
    final scan = _pendingScan;
    if (_sending || scan == null) return;
    setState(() => _sending = true);
    final submissions = [
      for (final code in scan.codes)
        (code: code.value, regexFailed: code.regexFailed),
    ];
    final sentCount = scan.frame == null
        ? await sendBarcodesWithFeedback(context, submissions)
        : await sendScanImageWithFeedback(
            context,
            scanId: scan.id,
            submissions: submissions,
            renderImage: scan.prepareImage,
          );
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (sentCount == scan.codes.length) {
        _pendingScan = null;
      } else {
        scan.codes = scan.codes.sublist(sentCount);
      }
    });
    if (_pendingScan == null) _syncCamera();
  }

  void _clearScan() {
    setState(() => _pendingScan = null);
    _syncCamera();
  }

  Future<void> _showScanError({
    required String message,
    String? code,
    BarcodeErrorType type = BarcodeErrorType.input,
  }) async {
    setState(() => _showingScanError = true);
    _syncCamera();
    await showBarcodeError(context, message: message, code: code, type: type);
    if (!mounted) return;
    setState(() => _showingScanError = false);
    _syncCamera();
  }

  Future<void> changeLense(MobileScannerController con) async {
    await con.switchCamera(ToggleLensType());
    if (!mounted || !_shouldRunCamera) return;
    setState(() {
      _currentZoom = 0;
    });
    await con.resetZoomScale();
  }
}

Color _outlineColor(BuildContext context) =>
    Color.lerp(Colors.white, Theme.of(context).colorScheme.primary, 0.22)!;

class _PendingScan {
  _PendingScan({
    required this.codes,
    required this.imageSize,
    required this.frame,
    required this.outlineColor,
  });

  static final _random = Random.secure();
  final id = List.generate(
    16,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  final Size imageSize;
  final Uint8List? frame;
  final Color outlineColor;
  List<ScannedCode> codes;
  Future<EncodedScanImage>? _imagePreparation;

  Future<EncodedScanImage> prepareImage() async {
    final attempt = _imagePreparation ??= renderAnnotatedScan(
      frame: frame!,
      codes: codes,
      imageSize: imageSize,
      color: outlineColor,
    );
    try {
      return await attempt;
    } catch (_) {
      if (identical(_imagePreparation, attempt)) _imagePreparation = null;
      rethrow;
    }
  }
}

class _PendingScanBar extends StatelessWidget {
  const _PendingScanBar({
    required this.codes,
    required this.sending,
    required this.onSend,
    required this.onCancel,
  });

  final List<ScannedCode> codes;
  final bool sending;
  final VoidCallback onSend;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    codes.length == 1
                        ? labels.scanPreviewTitle
                        : labels.scanBatchPreviewTitle(codes.length),
                    style: theme.textTheme.labelMedium,
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 88),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final code in codes) ...[
                            if (code.regexFailed)
                              Text(
                                labels.scanPatternFailedLabel,
                                style: theme.textTheme.labelSmall,
                              ),
                            SelectableText(code.value, maxLines: 2),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: sending ? null : onSend,
              child: sending
                  ? const BarcodeSendingIndicator()
                  : Text(
                      codes.length == 1
                          ? labels.sendBarcode
                          : labels.sendAllBarcodes,
                    ),
            ),
            IconButton(
              tooltip: MaterialLocalizations.of(context).cancelButtonLabel,
              onPressed: sending ? null : onCancel,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}
