import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';

/// طبقة التخزين المحلي (Offline First) المبنية على Hive.
///
/// تُخزَّن البيانات كنصوص JSON داخل صندوق واحد، فلا حاجة لتوليد
/// محوّلات (Adapters) ويبقى التخزين بسيطاً وسريعاً.
class CacheService {
  CacheService._(this._box);

  /// للاختبارات: صندوق Hive مفتوح مسبقاً.
  @visibleForTesting
  CacheService.withBox(this._box);

  static const String _boxName = 'tibyan_quran_cache';

  final Box<String> _box;

  /// يهيّئ Hive داخل مجلد مستندات التطبيق ويفتح صندوق التخزين.
  static Future<CacheService> init() async {
    final directory = await getApplicationDocumentsDirectory();
    Hive.init('${directory.path}/hive');
    final box = await Hive.openBox<String>(_boxName);
    return CacheService._(box);
  }

  bool contains(String key) => _box.containsKey(key);

  /// يقرأ قيمة JSON (قائمة أو كائن) من التخزين، ويعيد `null` إن لم تكن موجودة
  /// أو كانت تالفة.
  Object? readJson(String key) {
    final raw = _box.get(key);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(raw);
    } on FormatException {
      _box.delete(key);
      return null;
    }
  }

  Future<void> writeJson(String key, Object value) {
    return _box.put(key, jsonEncode(value));
  }

  Future<void> remove(String key) => _box.delete(key);

  Future<int> clear() => _box.clear();

  Future<void> close() => _box.close();
}
