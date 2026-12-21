import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scanner_app/main.dart';
import 'package:scanner_app/networking/connection.dart';
import 'package:scanner_app/networking/scan_image.dart';
import 'package:scanner_app/state_management/scan_validation.dart';
import 'package:scanner_app/themes/app_theme.dart';
import 'package:scanner_app/widgets/barcode_feedback.dart';
import 'package:scanner_app/widgets/scan_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(ServerConnection.initializeTls);

  testWidgets('Settings restores the address and regex on app restart', (
    tester,
  ) async {
    final oldHost = ServerConnection.serverHost;
    final oldHealth = ServerConnection.connectionHealth;
    final oldPlatform = MobileScannerPlatform.instance;
    final oldOverrides = HttpOverrides.current;
    final camera = _TestScannerPlatform()..initialStartup.complete();
    final client = _DisconnectedHttpClient();
    MobileScannerPlatform.instance = camera;
    HttpOverrides.global = _TestHttpOverrides(client);
    addTearDown(() async {
      MobileScannerPlatform.instance = oldPlatform;
      HttpOverrides.global = oldOverrides;
      ServerConnection.changeHost(oldHost);
      ServerConnection.connectionHealth = oldHealth;
      await camera.captures.close();
    });
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(MyApp(preferences: preferences));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();

    final address = find.widgetWithText(
      TextField,
      'Server address (optional port)',
    );
    final pattern = find.widgetWithText(TextField, 'QR code pattern (regex)');
    await tester.enterText(address, '192.0.2.1:9443');
    await tester.tap(find.text('Save and test connection'));
    await tester.pump();
    expect(client.uri?.port, 9443);
    client.pendingRequest.completeError(
      const SocketException('Server offline'),
    );
    await tester.pumpAndSettle();

    await tester.enterText(pattern, '[0-9]{6}');
    final savePattern = find.text('Save pattern');
    await tester.ensureVisible(savePattern);
    await tester.tap(savePattern);
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    ServerConnection.changeHost('');
    await preferences.reload();
    await tester.pumpWidget(MyApp(preferences: preferences));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    expect(ServerConnection.serverHost, '192.0.2.1:9443');
    expect(
      tester.widget<TextField>(address).controller?.text,
      '192.0.2.1:9443',
    );
    expect(tester.widget<TextField>(pattern).controller?.text, '[0-9]{6}');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('WebP must earn back its conversion time at 1 Mbps', () {
    expect(
      webpSavesUploadTime(
        pngBytes: 200000,
        webpBytes: 50000,
        conversionTime: const Duration(milliseconds: 1200),
      ),
      isTrue,
    );
    expect(
      webpSavesUploadTime(
        pngBytes: 200000,
        webpBytes: 50000,
        conversionTime: const Duration(milliseconds: 1201),
      ),
      isFalse,
    );
    expect(
      webpSavesUploadTime(
        pngBytes: 10000,
        webpBytes: 12000,
        conversionTime: Duration.zero,
      ),
      isFalse,
    );
  });

  test('uses the Android WebP encoder when the result saves time', () async {
    const channel = MethodChannel('scanner_app/scan_image');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final webp = base64Decode(
      'UklGRiQAAABXRUJQVlA4IBgAAAAwAQCdASoQABAAAQAcJaQAA3AA/v3AgAA=',
    );
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(channel, null);
    });
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'encodeWebp');
      expect(call.arguments['width'], 320);
      expect(call.arguments['height'], 240);
      expect(call.arguments['pixels'], hasLength(320 * 240 * 4));
      return webp;
    });

    final random = Random(42);
    final pixels = Uint8List(320 * 240 * 4);
    for (var index = 0; index < pixels.length; index += 4) {
      pixels[index] = random.nextInt(256);
      pixels[index + 1] = random.nextInt(256);
      pixels[index + 2] = random.nextInt(256);
      pixels[index + 3] = 255;
    }
    final decoded = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      320,
      240,
      ui.PixelFormat.rgba8888,
      decoded.complete,
    );
    final image = await decoded.future;
    addTearDown(image.dispose);
    final encoded = await encodeScanImage(image);
    expect(encoded.filename, 'scan.webp');
    expect(encoded.bytes, webp);
  });

  test(
    'server addresses default to HTTPS on 8443 and preserve explicit ports',
    () {
      final bareHost = ServerConnection.parseServerAddress('192.0.2.1');
      final lanHost = ServerConnection.parseServerAddress('192.0.2.1:9443');
      expect(bareHost?.scheme, 'https');
      expect(bareHost?.port, 8443);
      expect(lanHost?.host, '192.0.2.1');
      expect(lanHost?.port, 9443);
      expect(
        ServerConnection.parseServerAddress('https://192.0.2.1:443/')?.port,
        443,
      );
      expect(
        ServerConnection.parseServerAddress('https://192.0.2.1/')?.port,
        8443,
      );
      expect(ServerConnection.parseServerAddress('[::1]')?.port, 8443);
      expect(
        ServerConnection.parseServerAddress('http://192.0.2.1:8443'),
        isNull,
      );
      expect(ServerConnection.parseServerAddress('192.0.2.1:99999'), isNull);
    },
  );

  test(
    'uploads one annotated PNG with both codes and their regex flags',
    () async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(Colors.blue, BlendMode.src);
      final picture = recorder.endRecording();
      final frame = await picture.toImage(160, 120);
      picture.dispose();
      final data = (await frame.toByteData(format: ui.ImageByteFormat.png))!;
      frame.dispose();

      final image = await renderAnnotatedScan(
        frame: data.buffer.asUint8List(),
        codes: const [
          (
            value: 'QR-1',
            corners: [
              Offset(20, 20),
              Offset(70, 20),
              Offset(70, 50),
              Offset(20, 50),
            ],
            regexFailed: false,
          ),
        ],
        imageSize: const Size(160, 120),
        color: Colors.white,
      );
      expect(image.filename, 'scan.png');
      final codec = await ui.instantiateImageCodec(image.bytes);
      final annotated = (await codec.getNextFrame()).image;
      final pixels = (await annotated.toByteData())!;
      expect(pixels.getUint32((20 * 160 + 45) * 4), 0xFFFFFFFF);
      expect(pixels.getUint32((58 * 160 + 45) * 4), isNot(0x2196F3FF));
      annotated.dispose();
      codec.dispose();

      final client = _DisconnectedHttpClient();
      final request = _SuccessfulHttpRequest();
      client.pendingRequest.complete(request);
      final succeeded = await HttpOverrides.runZoned(
        () => ServerConnection.sendScanWithImage(
          host: '192.0.2.1:8443',
          scanId: '0123456789abcdef0123456789abcdef',
          codes: const [
            (code: 'QR-1', regexFailed: false),
            (code: 'QR-2', regexFailed: true),
          ],
          image: image,
        ),
        createHttpClient: (_) => client,
      );
      expect(succeeded, isTrue);
      expect(client.uri?.path, '/scans');
      expect(client.uri?.port, 8443);
      final body = latin1.decode(request.body);
      expect(body, contains('name="scan_id"'));
      expect(body, contains('0123456789abcdef0123456789abcdef'));
      expect(body, contains('{"code":"QR-1","regex_failed":false}'));
      expect(body, contains('{"code":"QR-2","regex_failed":true}'));
      expect(
        body.indexOf('filename="scan.png"'),
        body.lastIndexOf('filename="scan.png"'),
      );
      expect(body, contains('filename="scan.png"'));
      expect(body, contains(latin1.decode(image.bytes)));
    },
  );

  testWidgets(
    'multiple mode flags regex mismatches and keeps unsent codes on failure',
    (tester) async {
      final oldPlatform = MobileScannerPlatform.instance;
      final oldOverrides = HttpOverrides.current;
      final oldHost = ServerConnection.serverHost;
      final oldHealth = ServerConnection.connectionHealth;
      final camera = _TestScannerPlatform()..initialStartup.complete();
      final first = _DisconnectedHttpClient();
      final second = _DisconnectedHttpClient();
      final third = _DisconnectedHttpClient();
      final fourth = _DisconnectedHttpClient();
      final clients = Queue<HttpClient>.of([first, second, third, fourth]);
      MobileScannerPlatform.instance = camera;
      HttpOverrides.global = _TestHttpOverrides.create(clients.removeFirst);
      ServerConnection.changeHost('192.0.2.1');
      addTearDown(() async {
        MobileScannerPlatform.instance = oldPlatform;
        HttpOverrides.global = oldOverrides;
        ServerConnection.changeHost(oldHost);
        ServerConnection.connectionHealth = oldHealth;
        await camera.captures.close();
      });
      SharedPreferences.setMockInitialValues({'scanRegex': '[0-9]+'});
      final preferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(MyApp(preferences: preferences));
      await tester.pumpAndSettle();

      Future<void> scan() async {
        final gesture = await tester.startGesture(
          tester.getCenter(find.byIcon(Icons.barcode_reader)),
        );
        await tester.pump(const Duration(milliseconds: 150));
        camera.captures.add(
          const BarcodeCapture(
            barcodes: [
              Barcode(rawValue: '101'),
              Barcode(rawValue: 'invalid'),
              Barcode(rawValue: '202'),
              Barcode(rawValue: '202'),
              Barcode(rawValue: '303'),
            ],
          ),
        );
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();
      }

      await scan();
      expect(find.text('Code ready to send'), findsOneWidget);
      expect(find.text('101'), findsOneWidget);
      expect(find.text('202'), findsNothing);
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();

      final toggle = find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == 'Multiple codes',
      );
      final appBar = tester.getRect(find.byType(AppBar).hitTestable());
      expect(tester.getRect(toggle).center.dx, greaterThan(appBar.right - 64));
      expect(tester.widget<IconButton>(toggle).isSelected, isFalse);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(toggle).isSelected, isTrue);
      await scan();
      expect(find.textContaining('will be flagged when sent'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('4 codes ready to send'), findsOneWidget);
      expect(find.text('Pattern mismatch'), findsOneWidget);
      expect(find.text('202'), findsOneWidget);
      expect(first.method, isNull);
      await tester.tap(find.text('Send all'));
      await tester.pump();
      expect(first.method, 'POST');
      expect(second.method, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      final acceptedRequest = _SuccessfulHttpRequest();
      first.pendingRequest.complete(acceptedRequest);
      await tester.pump();
      expect(utf8.decode(acceptedRequest.body), '101');
      expect(acceptedRequest.headers.value('X-Barcode-Regex-Match'), isNull);
      expect(second.method, 'POST');
      final flaggedRequest = _SuccessfulHttpRequest();
      second.pendingRequest.complete(flaggedRequest);
      await tester.pump();
      expect(utf8.decode(flaggedRequest.body), 'invalid');
      expect(flaggedRequest.headers.value('X-Barcode-Regex-Match'), 'false');
      expect(third.method, 'POST');
      third.pendingRequest.completeError(const SocketException('Network lost'));
      await tester.pumpAndSettle();
      expect(find.text('Barcode: 202'), findsOneWidget);
      expect(fourth.method, isNull);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('2 codes ready to send'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Barcodes sent: 101, invalid'), findsOneWidget);
      expect(find.text('101'), findsNothing);
      expect(find.text('202'), findsOneWidget);
      expect(find.text('303'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Settings saves a full-match regex and scanner warns about mismatches',
    (tester) async {
      final originalPlatform = MobileScannerPlatform.instance;
      final camera = _TestScannerPlatform()..initialStartup.complete();
      MobileScannerPlatform.instance = camera;
      addTearDown(() async {
        MobileScannerPlatform.instance = originalPlatform;
        await camera.captures.close();
      });
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();

      await tester.pumpWidget(MyApp(preferences: preferences));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();

      final patternField = find.widgetWithText(
        TextField,
        'QR code pattern (regex)',
      );
      final save = find.text('Save pattern');
      await tester.enterText(patternField, '[0-9]{6}');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      final savedValidation = ScanValidation(preferences);
      expect(savedValidation.accepts('123456'), isTrue);
      expect(savedValidation.accepts('A123456'), isFalse);
      expect(savedValidation.accepts('123456\n'), isFalse);

      await tester.enterText(patternField, '[');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid regular expression.'), findsOneWidget);
      expect(ScanValidation(preferences).pattern, '[0-9]{6}');

      await tester.tap(find.byIcon(Icons.input));
      await tester.pumpAndSettle();

      Future<void> scan(String value) async {
        final gesture = await tester.startGesture(
          tester.getCenter(find.byIcon(Icons.barcode_reader)),
        );
        await tester.pump(const Duration(milliseconds: 150));
        camera.captures.add(
          BarcodeCapture(
            size: const Size(1920, 1080),
            barcodes: [
              Barcode(
                rawValue: value,
                corners: const [
                  Offset(780, 400),
                  Offset(1140, 400),
                  Offset(1140, 680),
                  Offset(780, 680),
                ],
              ),
            ],
          ),
        );
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();
      }

      await scan('A123456');
      expect(
        find.textContaining('does not match the scan pattern'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Barcode: A123456'), findsOneWidget);
      final warning = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(
        HSVColor.fromColor(warning.backgroundColor!).hue,
        inInclusiveRange(25, 65),
      );
      expect(find.text('Accept'), findsNothing);
      await tester.tapAt(const Offset(8, 8));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Pattern mismatch'), findsOneWidget);
      expect(find.text('A123456'), findsOneWidget);
      expect(find.text('Send'), findsOneWidget);
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();

      await scan('123456');
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Code ready to send'), findsOneWidget);
      expect(find.text('123456'), findsOneWidget);
      final preview = tester.getRect(find.byType(MobileScanner));
      final outline = find.byKey(const ValueKey('frozen-barcode-outline'));
      expect(tester.getRect(outline), preview);
      expect(
        outline,
        paints
          ..path(
            includes: [preview.size.center(Offset.zero)],
            excludes: [Offset.zero],
            color: Colors.black,
            strokeWidth: 10,
          )
          ..path(
            color: Color.lerp(
              Colors.white,
              AppTheme.ember.light.colorScheme.primary,
              0.22,
            ),
            strokeWidth: 4,
          )
          ..rrect(color: const Color(0xE6000000)),
      );
      expect(
        tester.getRect(find.text('Send')).top,
        greaterThan(preview.bottom),
      );
      expect(camera.calls.last, 'pause');
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
      expect(camera.calls.last, 'start');
      expect(outline, findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'sending errors require acknowledgement and success shows the code',
    (tester) async {
      final originalPlatform = MobileScannerPlatform.instance;
      final originalHost = ServerConnection.serverHost;
      final originalHealth = ServerConnection.connectionHealth;
      final originalOverrides = HttpOverrides.current;
      final camera = _TestScannerPlatform()..initialStartup.complete();
      final client = _DisconnectedHttpClient();
      HttpOverrides.global = _TestHttpOverrides(client);
      MobileScannerPlatform.instance = camera;
      ServerConnection.changeHost('192.0.2.1');
      ServerConnection.connectionHealth = true;
      addTearDown(() async {
        MobileScannerPlatform.instance = originalPlatform;
        ServerConnection.changeHost(originalHost);
        ServerConnection.connectionHealth = originalHealth;
        HttpOverrides.global = originalOverrides;
        await camera.captures.close();
      });

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      final gesture = await tester.startGesture(
        tester.getCenter(find.byIcon(Icons.barcode_reader)),
      );
      await tester.pump(const Duration(milliseconds: 150));
      camera.captures.add(BarcodeCapture(barcodes: [Barcode(rawValue: '123')]));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(client.method, isNull);
      expect(camera.calls.last, 'pause');
      await tester.tap(find.text('Send'));
      await tester.pump();
      expect(client.method, 'POST');
      expect(client.uri?.path, '/insert');

      client.pendingRequest.completeError(
        const SocketException('Network lost'),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Check the server connection'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Barcode: 123'), findsOneWidget);
      final errorDialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(
        errorDialog.backgroundColor,
        AppTheme.ember.light.colorScheme.errorContainer,
      );
      expect(ServerConnection.connectionHealth, isFalse);
      expect(client.closed, isTrue);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Send'), findsOneWidget);
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();

      final stalledClient = _DisconnectedHttpClient();
      HttpOverrides.global = _TestHttpOverrides(stalledClient);
      await tester.tap(find.widgetWithText(FilledButton, 'Manual input'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '456');
      await tester.tap(find.text('Submit'));
      await tester.pump();
      expect(stalledClient.method, 'POST');
      expect(
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull,
      );

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(stalledClient.closed, isTrue);
      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Barcode: 456'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await showBarcodeSendResult(
        tester.element(find.byIcon(Icons.barcode_reader)),
        'ABC-123',
        succeeded: true,
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Barcode sent: ABC-123'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Barcode sent: ABC-123'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('scanner and manual input tabs meet at the page edge', (
    tester,
  ) async {
    final originalPlatform = MobileScannerPlatform.instance;
    final camera = _TestScannerPlatform()..initialStartup.complete();
    MobileScannerPlatform.instance = camera;
    addTearDown(() => MobileScannerPlatform.instance = originalPlatform);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    final manualInput = find.widgetWithText(FilledButton, 'Manual input');
    final scanner = find.widgetWithText(FilledButton, 'Barcode Scanner');
    final tab = tester.getRect(manualInput);
    final preview = tester.getRect(find.byType(MobileScanner));
    expect(tab.height, greaterThan(tab.width));
    expect(preview.contains(tab.center), isTrue);
    expect(tab.right, closeTo(preview.right, 1));
    await tester.tap(manualInput);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 140));
    final outgoing = tester.getRect(manualInput);
    final incoming = tester.getRect(scanner);
    expect(outgoing.right, closeTo(incoming.left, 1));
    expect(outgoing.top, closeTo(incoming.top, 1));
    expect(outgoing.size, incoming.size);

    await tester.pumpAndSettle();
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
    expect(tester.getRect(find.byType(TextField)).left, closeTo(16, 1));

    await tester.tap(scanner);
    await tester.pumpAndSettle();
    expect(manualInput.hitTestable(), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-500, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.byType(TextField).hitTestable(), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(manualInput.hitTestable(), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('camera runs only while Input is visible and foregrounded', (
    tester,
  ) async {
    final originalPlatform = MobileScannerPlatform.instance;
    final camera = _TestScannerPlatform();
    MobileScannerPlatform.instance = camera;
    addTearDown(() => MobileScannerPlatform.instance = originalPlatform);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(camera.calls, ['start']);

    // Leave Input while the native camera is still starting.
    await tester.tap(find.byIcon(Icons.home));
    await tester.pumpAndSettle();
    camera.initialStartup.complete();
    await tester.pumpAndSettle();
    expect(camera.calls, ['start', 'stop']);

    final outgoingFrame = find.descendant(
      of: find.byType(FadeTransition),
      matching: find.byType(RawImage),
    );
    await tester.tap(find.text('Neutral'));
    await tester.pump();
    expect(
      Theme.of(tester.element(find.text('Neutral'))).colorScheme,
      AppTheme.neutral.light.colorScheme,
    );
    expect(outgoingFrame, findsOneWidget);
    await tester.pumpAndSettle();
    expect(outgoingFrame, findsNothing);
    expect(camera.calls, ['start', 'stop']);

    await tester.tap(find.byIcon(Icons.input));
    await tester.pumpAndSettle();
    expect(camera.calls, ['start', 'stop', 'start']);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    expect(camera.calls, ['start', 'stop', 'start', 'stop']);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(camera.calls, ['start', 'stop', 'start', 'stop', 'start']);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(camera.calls.last, 'dispose');
  });
}

class _TestScannerPlatform extends MobileScannerPlatform {
  final initialStartup = Completer<void>();
  final calls = <String>[];
  final captures = StreamController<BarcodeCapture?>.broadcast();

  @override
  Stream<BarcodeCapture?> get barcodesStream => captures.stream;

  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();

  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();

  @override
  Widget buildCameraView() => const SizedBox.expand();

  @override
  Future<MobileScannerViewAttributes> start(StartOptions startOptions) async {
    calls.add('start');
    await initialStartup.future;
    return MobileScannerViewAttributes(
      cameraDirection: startOptions.cameraDirection,
      currentTorchMode: TorchState.off,
      size: const Size(1920, 1080),
    );
  }

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> dispose() async => calls.add('dispose');
}

class _TestHttpOverrides extends HttpOverrides {
  _TestHttpOverrides(HttpClient client) : create = (() => client);
  _TestHttpOverrides.create(this.create);

  final HttpClient Function() create;

  @override
  HttpClient createHttpClient(SecurityContext? context) => create();
}

class _DisconnectedHttpClient extends Fake implements HttpClient {
  final pendingRequest = Completer<HttpClientRequest>();
  String? method;
  Uri? uri;
  bool closed = false;

  @override
  set badCertificateCallback(
    bool Function(X509Certificate, String, int)? callback,
  ) {}

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) {
    this.method = method;
    uri = url;
    return pendingRequest.future;
  }

  @override
  void close({bool force = false}) {
    closed = true;
  }
}

class _SuccessfulHttpRequest extends Fake implements HttpClientRequest {
  final body = <int>[];

  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 0;
  @override
  int contentLength = 0;
  @override
  bool persistentConnection = true;
  @override
  final HttpHeaders headers = _TestHttpHeaders();

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      body.addAll(chunk);
    }
  }

  @override
  Future<HttpClientResponse> close() async => _SuccessfulHttpResponse();
}

class _SuccessfulHttpResponse extends Stream<List<int>>
    implements HttpClientResponse {
  @override
  final HttpHeaders headers = _TestHttpHeaders();
  @override
  int get statusCode => HttpStatus.ok;
  @override
  int get contentLength => 0;
  @override
  bool get isRedirect => false;
  @override
  List<RedirectInfo> get redirects => const [];
  @override
  bool get persistentConnection => true;
  @override
  String get reasonPhrase => 'OK';

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => const Stream<List<int>>.empty().listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestHttpHeaders extends Fake implements HttpHeaders {
  final _values = <String, String>{};

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _values[name.toLowerCase()] = value.toString();
  }

  @override
  String? value(String name) => _values[name.toLowerCase()];

  @override
  void forEach(void Function(String name, List<String> values) action) {}
}
