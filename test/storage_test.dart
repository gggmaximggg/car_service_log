import 'dart:typed_data';

import 'package:car_service_log/core/data/media_state.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  const storageOrigin = 'https://example.supabase.co';
  const publishableKey = 'test';

  test('Storage rejects foreign URLs before obtaining credentials', () async {
    final repo = CloudMedia(
      'me',
      'dev',
      storageOrigin: storageOrigin,
      publishableKey: publishableKey,
      token: () async => fail('Unexpected token request'),
    );
    for (final link in [
      'https://example.com/test',
      '$storageOrigin/storage/v1/object/authenticated/journal/another/dev/5.jpeg',
    ]) {
      await expectLater(repo.download(link), throwsFormatException);
    }
  });
  test('Private Supabase upload and authenticated download', () async {
    final bytes = Uint8List.fromList([255, 216, 255, 1]);
    final methods = <String>[];
    final client = MockClient((req) async {
      methods.add(req.method);
      expect(req.url.origin, storageOrigin);
      expect(req.headers['authorization'], 'Bearer test');
      expect(req.headers['apikey'], publishableKey);
      if (req.method == 'POST') {
        expect(req.bodyBytes, bytes);
        expect(req.headers['content-type'], 'image/jpeg');
        return http.Response('{}', 200);
      }
      return http.Response.bytes(bytes, 200);
    });
    final repo = CloudMedia(
      'me',
      'dev',
      storageOrigin: storageOrigin,
      publishableKey: publishableKey,
      client: client,
      token: () async => 'test',
    );
    final link = await repo.upload(XFile.fromData(bytes));
    expect(
      link,
      startsWith(
        '$storageOrigin/storage/v1/object/authenticated/journal/me/dev/',
      ),
    );
    expect(await repo.download(link), bytes);
    expect(methods, ['POST', 'GET']);
  });
}
