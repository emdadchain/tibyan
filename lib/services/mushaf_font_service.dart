import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'api_service.dart';

/// يدير خطوط صفحات مصحف المدينة (QCF V2) من مجمع الملك فهد.
///
/// لكل صفحة خط خاص بها (≈ 0.5 – 1 ميغابايت). يُحمَّل خط الصفحة عند أول فتح
/// لها ويُحفظ في مجلد التطبيق، فتعمل الصفحة بعدها بدون إنترنت.
class MushafFontService {
  MushafFontService({http.Client? client}) : _client = client ?? http.Client();

  /// نسخة ثابتة من خطوط المجمع (QCF V2) لضمان عدم تغيّر الملفات.
  static const String _commit = '8a4f39d563ea69c994416a1692827e38156c548d';

  static const List<String> _mirrors = <String>[
    'https://raw.githubusercontent.com/mustafa0x/qpc-fonts/$_commit/mushaf-v2',
    'https://cdn.jsdelivr.net/gh/mustafa0x/qpc-fonts@$_commit/mushaf-v2',
  ];

  static const Duration _timeout = Duration(seconds: 40);

  final http.Client _client;
  final Set<int> _loaded = <int>{};
  final Map<int, Future<void>> _pending = <int, Future<void>>{};
  Directory? _directory;

  /// اسم عائلة الخط المستخدمة في نص الصفحة.
  static String familyFor(int pageNumber) => 'QCF2_P$pageNumber';

  bool isLoaded(int pageNumber) => _loaded.contains(pageNumber);

  /// يجهّز خط الصفحة: من الذاكرة، ثم من الملف المحفوظ، ثم من الإنترنت.
  Future<void> ensurePageFont(int pageNumber) {
    if (_loaded.contains(pageNumber)) {
      return Future<void>.value();
    }
    return _pending.putIfAbsent(pageNumber, () async {
      try {
        final bytes = await _readOrDownload(pageNumber);
        final loader = FontLoader(familyFor(pageNumber))
          ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
        await loader.load();
        _loaded.add(pageNumber);
      } finally {
        _pending.remove(pageNumber);
      }
    });
  }

  Future<Uint8List> _readOrDownload(int pageNumber) async {
    final file = await _fileFor(pageNumber);
    if (await file.exists()) {
      final bytes = await file.readAsBytes();
      if (bytes.length > 1024) {
        return bytes;
      }
      await file.delete();
    }

    final fileName = 'QCF2${pageNumber.toString().padLeft(3, '0')}.ttf';
    ApiException? lastError;
    for (final mirror in _mirrors) {
      try {
        final response = await _client
            .get(Uri.parse('$mirror/$fileName'))
            .timeout(_timeout);
        if (response.statusCode == 200 && response.bodyBytes.length > 1024) {
          final temp = File('${file.path}.part');
          await temp.writeAsBytes(response.bodyBytes, flush: true);
          await temp.rename(file.path);
          return response.bodyBytes;
        }
        lastError = ApiException(
          'تعذر تحميل خط الصفحة (${response.statusCode}).',
        );
      } on SocketException {
        lastError = const ApiException(
          'لا يوجد اتصال بالإنترنت لتحميل هذه الصفحة أول مرة.',
          isOffline: true,
        );
      } on TimeoutException {
        lastError = const ApiException(
          'انتهت مهلة تحميل خط الصفحة.',
          isOffline: true,
        );
      } on http.ClientException {
        lastError = const ApiException(
          'تعذر الاتصال لتحميل خط الصفحة.',
          isOffline: true,
        );
      }
    }
    throw lastError ?? const ApiException('تعذر تحميل خط الصفحة.');
  }

  Future<File> _fileFor(int pageNumber) async {
    var directory = _directory;
    if (directory == null) {
      final base = await getApplicationSupportDirectory();
      directory = Directory('${base.path}/mushaf_fonts');
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
      _directory = directory;
    }
    return File('${directory.path}/p$pageNumber.ttf');
  }

  void dispose() => _client.close();
}
