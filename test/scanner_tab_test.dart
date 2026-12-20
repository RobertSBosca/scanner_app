import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scanner_app/main.dart';
import 'package:scanner_app/networking/connection.dart';
import 'package:scanner_app/themes/app_theme.dart';

void main() {
  testWidgets('a dropped connection shows a barcode send error', (
    tester,
  ) async {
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

    await tester.tap(find.text('Accept'));
    await tester.pump();
    expect(client.method, 'POST');
    expect(client.uri?.path, '/insert');

    client.pendingRequest.completeError(const SocketException('Network lost'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Check the server connection'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(ServerConnection.connectionHealth, isFalse);
    expect(client.closed, isTrue);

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
    expect(stalledClient.closed, isTrue);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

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
    await tester.tap(find.text('Ember'));
    await tester.pump();
    expect(
      Theme.of(tester.element(find.text('Ember'))).colorScheme,
      AppTheme.ember.light.colorScheme,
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
  Future<void> dispose() async => calls.add('dispose');
}

class _TestHttpOverrides extends HttpOverrides {
  _TestHttpOverrides(this.client);

  final HttpClient client;

  @override
  HttpClient createHttpClient(SecurityContext? context) => client;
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
