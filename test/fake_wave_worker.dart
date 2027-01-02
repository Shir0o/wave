import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const testConnectorToken = 'test-sync-token-0123456789-0123456789';
const testConnectorBase = 'https://wave.example.com';

/// Stands in for the Worker in `mcp/` for app-side tests.
class FakeWaveWorker {
  final List<http.Request> requests = [];
  Map<String, dynamic>? snapshot;
  http.Response? answer;
  bool isOffline = false;

  late final client = MockClient((request) async {
    requests.add(request);
    if (isOffline) throw http.ClientException('offline');
    if (answer != null) return answer!;
    if (request.headers['authorization'] != 'Bearer $testConnectorToken') {
      return _json({'error': 'The sync token was not accepted.'}, 401);
    }
    switch ('${request.method} ${request.url.path}') {
      case 'PUT /sync':
        snapshot = jsonDecode(request.body) as Map<String, dynamic>;
        return _json({
          'days': (snapshot!['days'] as List).length,
          'publishedAt': DateTime.utc(2026, 3, 1).toIso8601String(),
        });
      case 'DELETE /sync':
        snapshot = null;
        return _json({'erased': true, 'disconnected': 1});
    }
    return _json({'error': 'Not found.'}, 404);
  });

  http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json'},
  );
}
