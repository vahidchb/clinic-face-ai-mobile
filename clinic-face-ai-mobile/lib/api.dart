import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// One error type for everything the user can see, already in Persian.
class ApiError implements Exception {
  ApiError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// A zone of the face (1..10), as returned by /api/analyze.
class Zone {
  Zone({required this.id, required this.name, required this.value, required this.note});
  final int id;
  final String name;
  final int value;
  final String note;

  factory Zone.fromJson(Map<String, dynamic> j) => Zone(
        id: _asInt(j['id']),
        name: (j['name'] ?? '').toString(),
        value: _asInt(j['value']),
        note: (j['note'] ?? '').toString(),
      );
}

/// One skin metric (hydration, wrinkles, ...), 0..100.
class Metric {
  Metric({required this.key, required this.label, required this.value, required this.evidence});
  final String key;
  final String label;
  final int value;
  final String evidence;

  factory Metric.fromJson(Map<String, dynamic> j) => Metric(
        key: (j['key'] ?? '').toString(),
        label: (j['label'] ?? '').toString(),
        value: _asInt(j['value']),
        evidence: (j['evidence'] ?? '').toString(),
      );
}

/// A treatment the analysis suggests, with priority 1..3.
class SuggestedTreatment {
  SuggestedTreatment({
    required this.id,
    required this.name,
    required this.zone,
    required this.priority,
    required this.intensity,
  });
  final String id;
  final String name;
  final String zone;
  final int priority;
  final String intensity;

  factory SuggestedTreatment.fromJson(Map<String, dynamic> j) => SuggestedTreatment(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        zone: (j['zone'] ?? '').toString(),
        priority: _asInt(j['priority'], fallback: 3),
        intensity: (j['intensity'] ?? 'ملایم').toString(),
      );
}

/// Full /api/analyze result.
class Analysis {
  Analysis({
    required this.glowScore,
    required this.overallImpression,
    required this.metrics,
    required this.zones,
    required this.treatments,
    required this.doNotTouch,
    required this.demo,
    this.photoQualityNote,
    required this.disclaimer,
  });
  final int glowScore;
  final String overallImpression;
  final List<Metric> metrics;
  final List<Zone> zones;
  final List<SuggestedTreatment> treatments;
  final List<String> doNotTouch;
  final bool demo;
  final String? photoQualityNote;
  final String disclaimer;

  factory Analysis.fromJson(Map<String, dynamic> j) {
    final metrics = (j['metrics'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(Metric.fromJson)
        .toList();
    final zones = (j['zones'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(Zone.fromJson)
        .toList();
    final treatments = (j['treatments'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(SuggestedTreatment.fromJson)
        .toList();
    final doNotTouch = (j['do_not_touch'] as List? ?? []).map((e) => e.toString()).toList();
    final pq = j['photo_quality'];
    return Analysis(
      glowScore: _asInt(j['glow_score']),
      overallImpression: (j['overall_impression'] ?? '').toString(),
      metrics: metrics,
      zones: zones,
      treatments: treatments,
      doNotTouch: doNotTouch,
      demo: j['demo'] == true,
      photoQualityNote: pq is Map ? (pq['note'] ?? '').toString() : null,
      disclaimer: (j['disclaimer'] ?? '').toString(),
    );
  }
}

int _asInt(dynamic v, {int fallback = 0}) {
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

/// Thin client for the clinic-face-ai FastAPI backend.
///
/// The backend runs on the doctor's PC (run.bat, port 8000). A phone cannot
/// reach the PC's localhost, so [baseUrl] is configurable in Settings and
/// must point at the PC's LAN address, e.g. http://192.168.1.5:8000
/// (the backend has to listen on 0.0.0.0 for that — see README.md).
class ApiClient {
  ApiClient(this.baseUrl, {http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  String baseUrl;
  final http.Client _http;

  Uri _uri(String path) {
    final base = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (base.isEmpty) {
      throw ApiError('آدرس سرور تنظیم نشده است — از تنظیمات، آدرس کامپیوتر را وارد کنید.');
    }
    final uri = Uri.tryParse('$base$path');
    if (uri == null || !uri.hasScheme) {
      throw ApiError('آدرس سرور درست نیست — مثلاً http://192.168.1.5:8000');
    }
    return uri;
  }

  /// GET /api/health -> true when the server answers.
  /// Throws ApiError with a Persian message on any failure.
  Future<bool> checkHealth() async {
    try {
      final res = await _http.get(_uri('/api/health')).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return false;
      final body = jsonDecode(res.body);
      return body is Map && body['ok'] == true;
    } on ApiError {
      rethrow;
    } on TimeoutException {
      throw ApiError('سرور جواب نداد (تایم‌اوت) — مطمئن شوید برنامه روی کامپیوتر در حال اجراست.');
    } on SocketException {
      throw ApiError('به سرور وصل نشد — آدرس را چک کنید و مطمئن شوید گوشی و کامپیوتر به یک وای‌فای وصل‌اند.');
    } catch (_) {
      throw ApiError('ارتباط با سرور برقرار نشد.');
    }
  }

  /// POST /api/analyze with the photo bytes. Returns the analysis.
  /// The server returns demo data when it has no gateway key; a real
  /// analysis comes back with demo == false.
  Future<Analysis> analyze(Uint8List jpegBytes) async {
    final req = http.MultipartRequest('POST', _uri('/api/analyze'))
      ..files.add(http.MultipartFile.fromBytes('file', jpegBytes, filename: 'photo.jpg'));
    final streamed = await _send(req, const Duration(seconds: 120));
    final body = await streamed.stream.bytesToString();
    final parsed = _parseJson(body, streamed.statusCode);
    if (parsed is Map<String, dynamic> && parsed['error'] != null) {
      throw ApiError(parsed['message']?.toString() ?? parsed['error'].toString());
    }
    if (parsed is! Map<String, dynamic>) {
      throw ApiError('پاسخ سرور قابل خواندن نبود.');
    }
    return Analysis.fromJson(parsed);
  }

  /// POST /api/simulate with the photo + chosen treatments.
  /// Returns the after-photo JPEG bytes. The backend answers JSON, not raw
  /// JPEG: {"image": "data:image/jpeg;base64,...", ...} on success, or
  /// {"error": ..., "message": ...} on failure — never a faked photo.
  /// Without a gateway key the server answers {"error": "not_ready"}.
  Future<Uint8List> simulate(Uint8List jpegBytes, List<Map<String, dynamic>> treatments) async {
    final req = http.MultipartRequest('POST', _uri('/api/simulate'))
      ..fields['treatments'] = jsonEncode(treatments)
      ..files.add(http.MultipartFile.fromBytes('file', jpegBytes, filename: 'photo.jpg'));
    final streamed = await _send(req, const Duration(seconds: 180));
    final bytes = await streamed.stream.toBytes();
    if (streamed.statusCode != 200) {
      final parsed = _tryParseJson(bytes);
      final msg = parsed is Map
          ? (parsed['message']?.toString() ?? parsed['error']?.toString() ?? '')
          : '';
      if (msg.isNotEmpty) throw ApiError(msg);
      throw ApiError('ساخت عکس «بعد» ناموفق بود (خطای ${streamed.statusCode}).');
    }
    final contentType = streamed.headers['content-type'] ?? '';
    if (contentType.contains('application/json')) {
      final parsed = _tryParseJson(bytes);
      if (parsed is Map) {
        final err = parsed['error']?.toString() ?? '';
        if (err.isNotEmpty) {
          throw ApiError(parsed['message']?.toString() ?? err);
        }
        final image = parsed['image']?.toString() ?? '';
        if (image.isNotEmpty) {
          // data:image/jpeg;base64,.... -> bytes after the comma.
          final comma = image.indexOf(',');
          final b64 = comma >= 0 ? image.substring(comma + 1) : image;
          try {
            return base64Decode(b64);
          } catch (_) {
            throw ApiError('پاسخ سرور قابل خواندن نبود.');
          }
        }
      }
      throw ApiError('پاسخ سرور قابل خواندن نبود.');
    }
    return bytes;
  }

  Future<http.StreamedResponse> _send(http.MultipartRequest req, Duration timeout) async {
    try {
      return await _http.send(req).timeout(timeout);
    } on ApiError {
      rethrow;
    } on TimeoutException {
      throw ApiError('سرور جواب نداد (تایم‌اوت) — دوباره تلاش کنید.');
    } on SocketException {
      throw ApiError('به سرور وصل نشد — آدرس را چک کنید و مطمئن شوید گوشی و کامپیوتر به یک وای‌فای وصل‌اند.');
    } on http.ClientException catch (e) {
      throw ApiError('ارتباط با سرور برقرار نشد: ${e.message}');
    }
  }

  dynamic _parseJson(String body, int status) {
    final parsed = _tryParseJson(utf8.encode(body));
    if (parsed == null) {
      throw ApiError('پاسخ سرور قابل خواندن نبود (خطای $status).');
    }
    return parsed;
  }

  dynamic _tryParseJson(List<int> bytes) {
    try {
      return jsonDecode(utf8.decode(bytes));
    } catch (_) {
      return null;
    }
  }
}
