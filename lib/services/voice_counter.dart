import 'dart:math' as math;
import 'dart:typed_data';

/// يعدّ مرات النطق من مستوى صوت الميكروفون دون أي خدمة تعرّف على الكلام،
/// فيعمل بدون إنترنت وعلى كل الأجهزة (ومنها أجهزة هواوي بلا خدمات Google).
///
/// كل مقطع كلام يليه صمت قصير يُحتسب تسبيحة واحدة. مستوى الضجيج المحيط
/// يُقاس تلقائياً، ويُعدّ الصوت كلاماً إذا علا عليه بمقدار [sensitivityDb].
class VoiceCounter {
  VoiceCounter({
    this.sensitivityDb = 12,
    this.minSpeech = const Duration(milliseconds: 220),
    this.silenceGap = const Duration(milliseconds: 320),
  });

  /// كم يجب أن يعلو الصوت على الضجيج المحيط (بالديسيبل) ليُعدّ كلاماً.
  /// القيمة الأقل تعني حساسية أعلى.
  double sensitivityDb;

  /// أقصر مقطع كلام يُحتسب (لتجاهل الطرقات والأصوات العابرة).
  final Duration minSpeech;

  /// مدة الصمت التي تفصل بين تسبيحة وأخرى.
  final Duration silenceGap;

  static const double _minDb = -90;
  static const double _absoluteFloorDb = -55;

  double? _noiseFloor;
  bool _speaking = false;
  Duration _speechTime = Duration.zero;
  Duration _silenceTime = Duration.zero;
  Duration _calibration = Duration.zero;
  double _levelDb = _minDb;

  /// آخر مستوى صوت بالديسيبل (للعرض).
  double get levelDb => _levelDb;

  /// مستوى الصوت بين ٠ و١ نسبةً إلى عتبة الكلام (١ = عند العتبة أو أعلى).
  double get relativeLevel {
    final floor = _noiseFloor ?? _absoluteFloorDb;
    final span = sensitivityDb + 6;
    return ((_levelDb - floor + 6) / span).clamp(0.0, 1.0);
  }

  bool get isSpeaking => _speaking;

  void reset() {
    _noiseFloor = null;
    _speaking = false;
    _speechTime = Duration.zero;
    _silenceTime = Duration.zero;
    _calibration = Duration.zero;
    _levelDb = _minDb;
  }

  /// مستوى مقطع صوتي PCM ‎16-bit بالديسيبل.
  static double levelOf(Int16List samples) {
    if (samples.isEmpty) {
      return _minDb;
    }
    var sum = 0.0;
    for (final s in samples) {
      sum += s * s;
    }
    final rms = math.sqrt(sum / samples.length) / 32768;
    if (rms <= 0) {
      return _minDb;
    }
    return math.max(_minDb, 20 * math.log(rms) / math.ln10);
  }

  /// يعالج مقطعاً صوتياً ويعيد عدد التسبيحات المكتملة فيه (٠ أو ١ غالباً).
  int addSamples(Int16List samples, int sampleRate) {
    if (samples.isEmpty) {
      return 0;
    }
    final chunk = Duration(
      microseconds: samples.length * 1000000 ~/ sampleRate,
    );
    return addLevel(levelOf(samples), chunk);
  }

  /// يعالج مستوى صوت (بالديسيبل) لمدة [chunk].
  int addLevel(double db, Duration chunk) {
    _levelDb = db;

    // أول نصف ثانية لقياس الضجيج المحيط.
    final floor = _noiseFloor;
    if (floor == null || _calibration < const Duration(milliseconds: 400)) {
      _calibration += chunk;
      _noiseFloor = floor == null ? db : math.min(floor, db) * 0.5 + db * 0.5;
      return 0;
    }

    final threshold = math.max(floor + sensitivityDb, _absoluteFloorDb);
    var completed = 0;

    if (db >= threshold) {
      _speechTime += chunk;
      _silenceTime = Duration.zero;
      if (!_speaking && _speechTime >= const Duration(milliseconds: 80)) {
        _speaking = true;
      }
    } else if (db < threshold - 3) {
      _silenceTime += chunk;
      if (_speaking && _silenceTime >= silenceGap) {
        if (_speechTime >= minSpeech) {
          completed = 1;
        }
        _speaking = false;
        _speechTime = Duration.zero;
      } else if (!_speaking) {
        _speechTime = Duration.zero;
      }
    }

    // يتكيّف مستوى الضجيج ببطء أثناء الصمت فقط.
    if (!_speaking && db < threshold) {
      final rate = db < floor ? 0.3 : 0.02;
      _noiseFloor = floor + (db - floor) * rate;
    }
    return completed;
  }
}
