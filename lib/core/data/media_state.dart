import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'storage_config.dart' as config;

abstract interface class MediaRepository {
  Future<String> upload(XFile file);
}

class CloudMedia implements MediaRepository {
  CloudMedia(
    this.uid,
    this.environment, {
    this.client,
    this.token,
    this.storageOrigin = config.storageOrigin,
    this.publishableKey = config.publishableKey,
  });
  final String uid, environment, storageOrigin, publishableKey;
  final http.Client? client;
  final Future<String?> Function()? token;

  static const root = '/storage/v1/object';
  static const photos = '$root/authenticated/journal/';
  bool owns(Uri uri) =>
      uri.origin == storageOrigin &&
      uri.path.startsWith('$photos$uid/') &&
      !uri.hasQuery &&
      !uri.hasFragment &&
      RegExp(r'^(dev|prod)/[0-9]+[.](jpeg|png)$')
          .hasMatch(uri.path.substring('$photos$uid/'.length));

  Future<Uint8List> _request(
    String method,
    Uri uri, {
    Uint8List? bytes,
    String? type,
  }) async {
    if (storageOrigin.isEmpty ||
        publishableKey.isEmpty ||
        uri.origin != storageOrigin ||
        uri.scheme != 'https') {
      throw StateError('Supabase configuration missing');
    }
    String? jwt;
    if (token != null) {
      jwt = await token!();
    } else {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.uid != uid) throw StateError('Session changed');
      jwt = await user.getIdToken();
    }
    if (jwt == null || jwt.isEmpty) throw StateError('No Firebase token');
    final request = http.Request(method, uri)..followRedirects = false;
    request.headers.addAll({
      'apikey': publishableKey,
      'Authorization': 'Bearer $jwt',
    });
    if (bytes != null) {
      request.headers['Content-Type'] = 'image/$type';
      request.bodyBytes = bytes;
    }
    final transport = client ?? http.Client();
    try {
      final response = await transport
          .send(request)
          .timeout(const Duration(seconds: 40));
      final result = await response.stream.toBytes().timeout(
        const Duration(seconds: 40),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError('Storage HTTP ${response.statusCode}');
      }
      return result;
    } finally {
      if (client == null) transport.close();
    }
  }

  @override
  Future<String> upload(XFile file) async {
    if (await file.length() > 5 * 1024 * 1024) throw const FormatException();
    final bytes = await file.readAsBytes();
    final type = imageType(bytes);
    final key =
        '$uid/$environment/${DateTime.now().microsecondsSinceEpoch}.$type';
    await _request(
      'POST',
      Uri.parse('$storageOrigin$root/journal/$key'),
      bytes: bytes,
      type: type,
    );
    return '$storageOrigin$photos$key';
  }

  Future<Uint8List> download(String url) async {
    final uri = Uri.parse(url);
    if (!uri.isAbsolute || !uri.hasAuthority || !owns(uri)) {
      throw const FormatException('Invalid photo address');
    }
    return _request('GET', uri);
  }
}

String imageType(Uint8List b) {
  if (b.length > 3 && b[0] == 255 && b[1] == 216 && b[2] == 255) return 'jpeg';
  if (b.length > 8 &&
      listEquals(b.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10])) {
    return 'png';
  }
  throw const FormatException();
}

class MediaState extends ChangeNotifier {
  MediaState(this.repository);
  final MediaRepository repository;
  bool busy = false;
  String? error;
  bool _closed = false;
  Future<String?> pick({Future<XFile?> Function()? choose}) async {
    if (busy) return null;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final file =
          await (choose?.call() ??
              ImagePicker().pickImage(
                source: ImageSource.gallery,
                maxWidth: 1920,
                imageQuality: 85,
              ));
      if (file == null || _closed) return null;
      return await repository.upload(file);
    } on FormatException {
      error = 'Виберіть JPEG або PNG до 5 МБ.';
    } catch (_) {
      error =
          'Не вдалося завантажити фото. Перевірте мережу та доступ до Storage.';
    } finally {
      busy = false;
      if (!_closed) notifyListeners();
    }
    return null;
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
