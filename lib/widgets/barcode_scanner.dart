import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scanner_app/dialog/dialog_builder.dart';
import 'package:scanner_app/networking/connection.dart';
import 'package:scanner_app/state_management/tabs_controller.dart';
import 'package:scanner_app/widgets/navbar.dart';
import 'package:scanner_app/l10n/app_localizations.dart';
import 'package:scanner_app/widgets/snack_bar_message.dart';

class BarcodeScannerPage extends StatefulWidget {
  const BarcodeScannerPage({super.key});

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage>
    with WidgetsBindingObserver {
  late final MobileScannerController _mobileScannerController;
  Future<void> _cameraWork = Future<void>.value();
  bool _isInputTab = false;
  bool _isForeground = true;

  bool get _shouldRunCamera => _isInputTab && _isForeground;

  bool reverseCam = false;
  bool _canScan = false;
  bool _sending = false;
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
      if (!_shouldRunCamera) {
        await controller.stop();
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
    return SafeArea(
      top: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(labels.barcodeScanner),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
          ),
        ),

        body: Stack(
          children: [
            MobileScanner(
              controller: _mobileScannerController,
              onDetect: (result) async {
                if (!_canScan || !_shouldRunCamera || _sending) return;
                _canScan = false;
                final scanned = result.barcodes.firstOrNull?.rawValue;
                if (scanned == null || scanned.isEmpty) return;
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (BuildContext context) => DialogBuilder.buildDialog(
                    context,
                    '${labels.inputPrompt} $scanned\n${labels.proceed}',
                  ),
                );
                if (!mounted) return;
                if (confirmed == true) {
                  await _sendBarcode(scanned);
                } else if (confirmed == false) {
                  _showCancelled();
                }
              },
            ),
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
                    child: Icon(Icons.lens_outlined),
                  ),
                  Center(
                    widthFactor: 1.7,
                    child: Slider(
                      value: _currentZoom,
                      min: 0,
                      max: 1,
                      onChanged: (value) {
                        setState(() {
                          _currentZoom = value;
                        });
                        _mobileScannerController.setZoomScale(value);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: Row(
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
                child: _sending
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.barcode_reader),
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
              child: Icon(reverseCam ? Icons.camera_rear : Icons.camera_front),
            ),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        bottomNavigationBar: const Navbar(),
      ),
    );
  }

  Future<void> _sendBarcode(String text) async {
    setState(() => _sending = true);
    final succeeded = await ServerConnection.sendIdToServer(text);
    if (!mounted) return;
    setState(() => _sending = false);
    showBarcodeSendResult(context, succeeded);
  }

  void _showCancelled() {
    showMessage(
      context,
      text: AppLocalizations.of(context)!.barcodeCancel,
      background: Colors.yellow,
    );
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
