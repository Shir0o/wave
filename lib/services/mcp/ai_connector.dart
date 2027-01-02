import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/models/drink_entry.dart';

/// A connector problem worded for the user. Never carries water data.
class AiConnectorException implements Exception {
  const AiConnectorException(this.message, {this.isGone = false});

  final String message;

  /// Nothing answers for a connector at that address any more.
  final bool isGone;

  @override
  String toString() => message;
}

/// Where the user's own connector runs and the token the app sends to it.
class AiConnectorSettings {
  const AiConnectorSettings._(this.baseUrl, this.token);

  /// Accepts the Worker's address with or without the `/mcp` that AI apps use.
  factory AiConnectorSettings.parse(String url, String token) {
    var text = url.trim().replaceFirst(RegExp(r'/+$'), '');
    if (text.endsWith('/mcp')) text = text.substring(0, text.length - 4);
    final uri = Uri.tryParse(text);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.path.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const AiConnectorException(
        'Enter the connector address, starting with https://',
      );
    }
    final trimmed = token.trim();
    if (trimmed.length < 32) {
      throw const AiConnectorException(
        'The sync token needs at least 32 characters.',
      );
    }
    return AiConnectorSettings._(uri, trimmed);
  }

  final Uri baseUrl;
  final String token;
}

/// The last snapshot this device published.
class AiConnectorPublication {
  const AiConnectorPublication({required this.days, required this.at});

  final int days;
  final DateTime at;
}

/// The optional AI connector: publishes daily water totals to the user's own
/// Cloudflare Worker (`mcp/`), where an AI app the user connects can read them.
///
/// Off until the user turns it on. Only daily totals derived from `hydration`
/// leave the phone: no drink names, caffeine, steps, body weight, or Health
/// Connect entries.
class AiConnector {
  AiConnector({
    http.Client? client,
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  }) : this._(client, storage);

  AiConnector._(this._client, this._storage);

  static const _urlKey = 'connector_url';
  static const _tokenKey = 'connector_sync_token';
  static const _publishedAtKey = 'connector_published_at';
  static const _publishedDaysKey = 'connector_published_days';
  static const _publishedFingerprintKey = 'connector_published_fingerprint';
  static const _timeout = Duration(seconds: 20);

  /// Shown when the Worker cannot be reached at all.
  static const unreachableMessage =
      'Could not reach the connector. Check the address and your connection.';

  /// The `source` value Wave gives entries pulled from Health Connect.
  static const healthConnectSource = 'Health Connect';

  final http.Client? _client;
  final FlutterSecureStorage _storage;

  /// The saved settings, or null while the connector is off.
  Future<AiConnectorSettings?> settings() async {
    final url = await _storage.read(key: _urlKey);
    final token = await _storage.read(key: _tokenKey);
    if (url == null || token == null) return null;
    return AiConnectorSettings.parse(url, token);
  }

  Future<AiConnectorPublication?> lastPublication() async {
    final prefs = await SharedPreferences.getInstance();
    final at = DateTime.tryParse(prefs.getString(_publishedAtKey) ?? '');
    final days = prefs.getInt(_publishedDaysKey);
    if (at == null || days == null) return null;
    return AiConnectorPublication(days: days, at: at);
  }

  /// The request body Wave sends: the goal and one row per logged local day.
  /// Health Connect entries are never included.
  static Map<String, dynamic> snapshotPayload({
    required double goalOz,
    required Iterable<DrinkEntry> entries,
  }) => {'goal_oz': goalOz, 'days': dailyTotals(entries)};

  /// Daily totals grouped on the phone in local time, oldest day first.
  /// Sums `hydration`, not `oz`, and leaves out Health Connect entries.
  static List<Map<String, dynamic>> dailyTotals(Iterable<DrinkEntry> entries) {
    final byDate = <String, _DayTotals>{};
    for (final entry in entries) {
      if (entry.source == healthConnectSource) continue;
      final local = entry.time.toLocal();
      final date = _dateKey(local);
      final time = _timeKey(local);
      byDate.putIfAbsent(date, _DayTotals.new).add(entry.hydration, time);
    }
    final dates = byDate.keys.toList()..sort();
    return [for (final date in dates) byDate[date]!.toJson(date)];
  }

  static String _dateKey(DateTime local) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${local.year.toString().padLeft(4, '0')}-'
        '${two(local.month)}-${two(local.day)}';
  }

  static String _timeKey(DateTime local) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(local.hour)}:${two(local.minute)}';
  }

  /// Publishes with [settings] and, once that worked, keeps them.
  Future<AiConnectorPublication> turnOn(
    AiConnectorSettings settings, {
    required double goalOz,
    required Iterable<DrinkEntry> entries,
  }) async {
    final publication = await _publish(
      settings,
      snapshotPayload(goalOz: goalOz, entries: entries),
    );
    await _storage.write(key: _urlKey, value: settings.baseUrl.toString());
    await _storage.write(key: _tokenKey, value: settings.token);
    return publication;
  }

  /// Replaces the published snapshot with the totals as they are now.
  Future<AiConnectorPublication> publish({
    required double goalOz,
    required Iterable<DrinkEntry> entries,
  }) async {
    final saved = await _required();
    return _publish(saved, snapshotPayload(goalOz: goalOz, entries: entries));
  }

  /// Publishes only when the totals differ from the last ones published.
  /// Returns null while off or unchanged.
  Future<AiConnectorPublication?> publishIfChanged({
    required double goalOz,
    required Iterable<DrinkEntry> entries,
  }) async {
    final saved = await settings();
    if (saved == null) return null;
    final payload = snapshotPayload(goalOz: goalOz, entries: entries);
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_publishedFingerprintKey) == _fingerprint(payload)) {
      return null;
    }
    return _publish(saved, payload);
  }

  Future<AiConnectorPublication> _publish(
    AiConnectorSettings settings,
    Map<String, dynamic> payload,
  ) async {
    await _send(settings, 'PUT', '/sync', payload);
    final days = (payload['days'] as List).length;
    final publication = AiConnectorPublication(days: days, at: DateTime.now());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _publishedAtKey,
      publication.at.toUtc().toIso8601String(),
    );
    await prefs.setInt(_publishedDaysKey, publication.days);
    await prefs.setString(_publishedFingerprintKey, _fingerprint(payload));
    return publication;
  }

  static String _fingerprint(Map<String, dynamic> payload) =>
      sha256.convert(utf8.encode(jsonEncode(payload))).toString();

  /// Erases the published copy, disconnects every AI app and forgets the
  /// settings. Throws, and stays on, when the connector can't be reached,
  /// unless [evenIfUnreachable]. Returns whether the server was erased.
  Future<bool> turnOff({bool evenIfUnreachable = false}) async {
    var erased = true;
    try {
      final saved = await settings();
      if (saved != null) await _send(saved, 'DELETE', '/sync');
    } on AiConnectorException catch (error) {
      if (!error.isGone && !evenIfUnreachable) rethrow;
      erased = error.isGone;
    }
    await _storage.delete(key: _urlKey);
    await _storage.delete(key: _tokenKey);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_publishedAtKey);
    await prefs.remove(_publishedDaysKey);
    await prefs.remove(_publishedFingerprintKey);
    return erased;
  }

  Future<AiConnectorSettings> _required() async =>
      await settings() ??
      (throw const AiConnectorException('The AI connector is off.'));

  Future<Map<String, dynamic>> _send(
    AiConnectorSettings settings,
    String method,
    String path, [
    Object? body,
  ]) async {
    final request = http.Request(method, settings.baseUrl.replace(path: path))
      ..followRedirects =
          false // The token goes to this address only.
      ..headers['authorization'] = 'Bearer ${settings.token}';
    if (body != null) {
      request
        ..headers['content-type'] = 'application/json'
        ..body = jsonEncode(body);
    }

    final client = _client ?? http.Client();
    final http.Response response;
    try {
      response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(_timeout);
    } on Exception {
      throw const AiConnectorException(unreachableMessage);
    } finally {
      if (_client == null) client.close();
    }

    Object? decoded;
    try {
      decoded = jsonDecode(
        utf8.decode(response.bodyBytes, allowMalformed: true),
      );
    } on FormatException {
      decoded = null;
    }
    if (response.statusCode == 200 && decoded is Map<String, dynamic>) {
      return decoded;
    }
    final error = decoded is Map ? decoded['error'] : null;
    throw AiConnectorException(
      error is String
          ? error
          : 'The connector answered ${response.statusCode}.',
      isGone: response.statusCode == 404 && error is! String,
    );
  }
}

class _DayTotals {
  double oz = 0;
  int drinks = 0;
  String? first;
  String? last;

  void add(double hydration, String time) {
    oz += hydration;
    drinks += 1;
    if (first == null || time.compareTo(first!) < 0) first = time;
    if (last == null || time.compareTo(last!) > 0) last = time;
  }

  Map<String, dynamic> toJson(String date) => {
    'date': date,
    'oz': oz,
    'drinks': drinks,
    'first': first,
    'last': last,
  };
}
