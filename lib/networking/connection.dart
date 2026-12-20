import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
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

  static Future<bool> test() => _request('/health.txt');

  static Future<bool> sendIdToServer(String text) =>
      _request('/insert', text: text);

  static Future<bool> _request(String path, {String? text}) async {
    final host = serverHost;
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
              headers: {'Content-Type': 'text/plain'},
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
