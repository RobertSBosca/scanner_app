import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

class ServerConnection {
  static String serverHost = '';
  static bool connectionHealth = false;

  static Future<IOClient> newIoClient() async {
    //TODO(implement real security)
    final httpClient = HttpClient();
    httpClient.badCertificateCallback = (_, _, _) => true;
    final client = IOClient(httpClient);

    return client;
  }

  static void changeHost(String newHost) {
    if (serverHost == newHost) return;
    serverHost = newHost;
    connectionHealth = false;
  }

  static Future<bool> test() => _request('/health.txt', host: serverHost);

  static Future<bool> sendIdToServer(
    String text, {
    String? host,
    bool regexFailed = false,
  }) => _request(
    '/insert',
    host: host ?? serverHost,
    text: text,
    regexFailed: regexFailed,
  );

  static Future<bool> sendScanWithImage({
    required String host,
    required String scanId,
    required List<({String code, bool regexFailed})> codes,
    required Uint8List image,
  }) async {
    IOClient? client;
    var succeeded = false;
    try {
      if (host.isEmpty) return false;
      final request =
          http.MultipartRequest(
              'POST',
              Uri(scheme: 'https', host: host, port: 443, path: '/scans'),
            )
            ..fields['scan_id'] = scanId
            ..fields['codes'] = jsonEncode([
              for (final code in codes)
                {'code': code.code, 'regex_failed': code.regexFailed},
            ])
            ..files.add(
              http.MultipartFile.fromBytes(
                'image',
                image,
                filename: 'scan.png',
              ),
            );
      final certificate = await rootBundle.load('assets/certs/apache.crt');
      final tls = SecurityContext(withTrustedRoots: true)
        ..setTrustedCertificatesBytes(
          certificate.buffer.asUint8List(
            certificate.offsetInBytes,
            certificate.lengthInBytes,
          ),
        );
      client = IOClient(HttpClient(context: tls));
      final statusCode = await client
          .send(request)
          .then((response) async {
            await response.stream.drain<void>();
            return response.statusCode;
          })
          .timeout(const Duration(seconds: 30));
      succeeded = statusCode >= 200 && statusCode < 300;
      if (!succeeded) {
        debugPrint('Scan upload failed with HTTP $statusCode');
      }
      return succeeded;
    } catch (error) {
      debugPrint('Scan upload failed: $error');
      return false;
    } finally {
      if (serverHost == host) connectionHealth = succeeded;
      client?.close();
    }
  }

  static Future<bool> _request(
    String path, {
    required String host,
    String? text,
    bool regexFailed = false,
  }) async {
    IOClient? client;
    var succeeded = false;
    try {
      if (host.isEmpty) return false;
      final uri = Uri(scheme: 'https', host: host, port: 443, path: path);
      client = await newIoClient();
      final request = text == null
          ? client.get(uri)
          : client.post(
              uri,
              headers: {
                'Content-Type': 'text/plain',
                if (regexFailed) 'X-Barcode-Regex-Match': 'false',
              },
              body: text,
            );
      final response = await request.timeout(const Duration(seconds: 10));
      succeeded = response.statusCode == 200;
      if (!succeeded) {
        debugPrint('Request to $path failed with HTTP ${response.statusCode}');
      }
      return succeeded;
    } catch (error) {
      debugPrint('Request to $path failed: $error');
      return false;
    } finally {
      if (serverHost == host) connectionHealth = succeeded;
      client?.close();
    }
  }
}
