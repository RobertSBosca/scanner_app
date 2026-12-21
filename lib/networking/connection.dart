import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:scanner_app/networking/scan_image.dart';

class ServerConnection {
  static const defaultPort = 8443;
  static String serverHost = '';
  static bool connectionHealth = false;
  static SecurityContext? _tlsContext;
  static Future<SecurityContext>? _loadingTlsContext;

  static Future<void> initializeTls() async {
    _tlsContext ??= await (_loadingTlsContext ??= _loadTrustedCertificates());
  }

  static Future<IOClient> newIoClient() async {
    if (_tlsContext == null) await initializeTls();
    return IOClient(HttpClient(context: _tlsContext));
  }

  static Future<SecurityContext> _loadTrustedCertificates() async {
    final context = SecurityContext(withTrustedRoots: true);
    for (final asset in [
      'assets/certs/apache.crt',
      'assets/certs/scanner-lan-ca.crt',
    ]) {
      final certificate = await rootBundle.load(asset);
      context.setTrustedCertificatesBytes(
        certificate.buffer.asUint8List(
          certificate.offsetInBytes,
          certificate.lengthInBytes,
        ),
      );
    }
    return context;
  }

  static Uri? parseServerAddress(String address) {
    final input = address.trim();
    if (input.isEmpty || RegExp(r'\s').hasMatch(input)) return null;
    final schemeEnd = input.indexOf('://');
    final uri = Uri.tryParse(schemeEnd < 0 ? 'https://$input' : input);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.port < 1 ||
        uri.port > 65535) {
      return null;
    }
    // Uri normalizes an explicit HTTPS port of 443 out of the authority.
    final authority = input
        .substring(schemeEnd < 0 ? 0 : schemeEnd + 3)
        .split('/')
        .first;
    final hasExplicitPort = RegExp(r':[0-9]+$').hasMatch(authority);
    return hasExplicitPort ? uri : uri.replace(port: defaultPort);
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
    required EncodedScanImage image,
  }) async {
    IOClient? client;
    var succeeded = false;
    try {
      final server = parseServerAddress(host);
      if (server == null) return false;
      final request =
          http.MultipartRequest('POST', server.replace(path: '/scans'))
            ..fields['scan_id'] = scanId
            ..fields['codes'] = jsonEncode([
              for (final code in codes)
                {'code': code.code, 'regex_failed': code.regexFailed},
            ])
            ..files.add(
              http.MultipartFile.fromBytes(
                'image',
                image.bytes,
                filename: image.filename,
              ),
            );
      client = await newIoClient();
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
      final server = parseServerAddress(host);
      if (server == null) return false;
      final uri = server.replace(path: path);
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
