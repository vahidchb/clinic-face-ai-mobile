import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clinic_face_ai_mobile/api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The demo analysis shape, copied from the backend's demo_analysis()
/// (clinic-face-ai/app.py, read-only). The mobile parser must accept
/// exactly this shape — real gateway answers have the same fields.
const String demoJson = '''
{
  "glow_score": 76,
  "overall_impression": "چهره‌ی کلی سالم با خطوط متوسط پیشانی و خط اخم؛ اولویت با پیشانی و خط اخم است.",
  "metrics": [
    {"key": "hydration", "label": "آبرسانی (تخمین ظاهری)", "value": 72, "evidence": "پوست کمی خشک به نظر می‌رسد."},
    {"key": "wrinkles", "label": "چروک ریز", "value": 64, "evidence": "خطوط ریز روی پیشانی دیده می‌شود."}
  ],
  "zones": [
    {"id": 1, "name": "پیشانی", "value": 70, "note": "خطوط افقی خفیف تا متوسط"},
    {"id": 7, "name": "لب", "value": 80, "note": "حجم طبیعی، تقارن خوب"}
  ],
  "treatments": [
    {"id": "forehead-botox", "name": "بوتاکس پیشانی", "zone": "پیشانی", "priority": 1, "intensity": "محسوس"},
    {"id": "lip-filler", "name": "فیلر لب", "zone": "لب", "priority": 3, "intensity": "خفیف"}
  ],
  "do_not_touch": ["لب را بیش‌ازحد پر نکنید."],
  "demo": true,
  "photo_quality": {"ok": true, "note": "عکس نمایشی."},
  "disclaimer": "نتیجه نمایشی است."
}
''';

void main() {
  test('Analysis parses the demo shape', () {
    final a = Analysis.fromJson(jsonDecode(demoJson) as Map<String, dynamic>);
    expect(a.glowScore, 76);
    expect(a.demo, isTrue);
    expect(a.zones.length, 2);
    expect(a.zones.first.id, 1);
    expect(a.zones.first.name, 'پیشانی');
    expect(a.metrics.length, 2);
    expect(a.treatments.map((t) => t.id), contains('lip-filler'));
    expect(a.treatments.firstWhere((t) => t.id == 'lip-filler').intensity, 'خفیف');
    expect(a.doNotTouch, hasLength(1));
    expect(a.photoQualityNote, 'عکس نمایشی.');
  });

  test('analyze() returns Analysis from a mocked backend', () async {
    final client = ApiClient(
      'http://127.0.0.1:8000',
      httpClient: MockClient((req) async {
        expect(req.url.path, '/api/analyze');
        return http.Response(demoJson, 200,
            headers: {'content-type': 'application/json'});
      }),
    );
    final a = await client.analyze(Uint8List.fromList([1, 2, 3]));
    expect(a.glowScore, 76);
    expect(a.demo, isTrue);
  });

  test('analyze() surfaces a gateway error as ApiError', () async {
    final client = ApiClient(
      'http://127.0.0.1:8000',
      httpClient: MockClient((_) async => http.Response(
          '{"error": "gateway failed: boom"}', 200,
          headers: {'content-type': 'application/json'})),
    );
    expect(
      () => client.analyze(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<ApiError>().having((e) => e.message, 'message', contains('boom'))),
    );
  });

  test('simulate() throws ApiError on not_ready (never a faked photo)', () async {
    final client = ApiClient(
      'http://127.0.0.1:8000',
      httpClient: MockClient((req) async {
        expect(req.url.path, '/api/simulate');
        return http.Response(
          '{"error": "not_ready", "message": "عکس واقعی «بعد» نیاز به کلید درگاه دارد."}',
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    expect(
      () => client.simulate(Uint8List.fromList([1, 2, 3]), [
        {'id': 'lip-filler', 'intensity': 'محسوس', 'amount': '2cc'},
      ]),
      throwsA(isA<ApiError>().having((e) => e.message, 'message', contains('کلید درگاه'))),
    );
  });

  test('simulate() returns JPEG bytes when the server sends an image', () async {
    final fakeJpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]);
    final client = ApiClient(
      'http://127.0.0.1:8000',
      httpClient: MockClient((_) async => http.Response.bytes(
          fakeJpeg, 200,
          headers: {'content-type': 'image/jpeg'})),
    );
    final out = await client.simulate(Uint8List.fromList([1, 2, 3]), [
      {'id': 'lip-filler', 'intensity': 'محسوس'},
    ]);
    expect(out, fakeJpeg);
  });

  test('checkHealth() throws a Persian ApiError when unreachable', () async {
    final client = ApiClient(
      'http://127.0.0.1:9',
      httpClient: MockClient((_) async => throw const SocketException('Connection refused')),
    );
    expect(
      () => client.checkHealth(),
      throwsA(isA<ApiError>().having((e) => e.message, 'message', contains('وصل نشد'))),
    );
  });
}
