import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/app_scope.dart';
import '../../core/arabic_utils.dart';
import '../../services/tasbih_matcher.dart';

/// السبحة الصوتية: تستمع للمستخدم وتعدّ كل مرة يقول فيها الذكر المختار،
/// مع إمكانية العدّ باللمس.
class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  static const List<int> _targets = <int>[33, 99, 100, 0];

  final SpeechToText _speech = SpeechToText();

  TasbihDhikr _dhikr = TasbihMatcher.adhkar.first;
  int _target = 33;
  int _count = 0;

  /// عدد ما احتُسب من الجملة الجارية حتى لا يُعدّ التطابق مرتين.
  int _segmentCounted = 0;
  bool _wantListening = false;
  bool _speechReady = false;
  bool _initializing = false;
  String _heard = '';
  String? _localeId;
  String? _status;
  Timer? _restartTimer;

  @override
  void dispose() {
    _wantListening = false;
    _restartTimer?.cancel();
    _speech.cancel();
    super.dispose();
  }

  Future<bool> _ensureSpeech() async {
    if (_speechReady) {
      return true;
    }
    setState(() => _initializing = true);
    try {
      final ok = await _speech.initialize(
        onStatus: _onStatus,
        onError: _onError,
      );
      if (ok) {
        final locales = await _speech.locales();
        final arabic = locales.where(
          (l) => l.localeId.toLowerCase().startsWith('ar'),
        );
        _localeId = arabic
            .firstWhere(
              (l) => l.localeId.toLowerCase().contains('sa'),
              orElse: () => arabic.isNotEmpty
                  ? arabic.first
                  : LocaleName('ar-SA', 'العربية'),
            )
            .localeId;
      }
      _speechReady = ok;
      if (!ok) {
        _status =
            'التعرّف على الصوت غير متاح في جهازك أو لم يُسمح بالميكروفون. '
            'يمكنك العدّ باللمس.';
      }
    } on Exception {
      _speechReady = false;
      _status = 'تعذّر تشغيل الميكروفون. يمكنك العدّ باللمس.';
    }
    if (mounted) {
      setState(() => _initializing = false);
    }
    return _speechReady;
  }

  Future<void> _toggleListening() async {
    if (_wantListening) {
      _stopListening();
      return;
    }
    if (!await _ensureSpeech()) {
      return;
    }
    setState(() {
      _wantListening = true;
      _status = 'أستمع إليك… قل «${_dhikr.phrase}»';
    });
    await _startListening();
  }

  void _stopListening() {
    _restartTimer?.cancel();
    setState(() {
      _wantListening = false;
      _status = null;
      _heard = '';
    });
    _speech.stop();
  }

  Future<void> _startListening() async {
    if (!_wantListening || !mounted || _speech.isListening) {
      return;
    }
    _segmentCounted = 0;
    try {
      await _speech.listen(
        onResult: _onResult,
        listenOptions: SpeechListenOptions(
          localeId: _localeId,
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
          listenFor: const Duration(minutes: 1),
          pauseFor: const Duration(seconds: 4),
          contextualPhrases: <String>[_dhikr.phrase],
        ),
      );
    } on Exception {
      _scheduleRestart();
    }
  }

  /// محرّك التعرّف يتوقف بعد كل صمت، فنعيد تشغيله ما دام المستخدم يسبّح.
  void _scheduleRestart() {
    _restartTimer?.cancel();
    if (!_wantListening) {
      return;
    }
    _restartTimer = Timer(const Duration(milliseconds: 350), _startListening);
  }

  void _onStatus(String status) {
    if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      _scheduleRestart();
    }
  }

  void _onError(SpeechRecognitionError error) {
    if (error.errorMsg.contains('permission')) {
      setState(() {
        _wantListening = false;
        _status = 'اسمح للتطبيق باستخدام الميكروفون من الإعدادات.';
      });
      return;
    }
    _scheduleRestart();
  }

  void _onResult(SpeechRecognitionResult result) {
    final spoken = result.recognizedWords;
    final found = TasbihMatcher.countIn(spoken, _dhikr);
    if (found > _segmentCounted) {
      _increment(found - _segmentCounted);
      _segmentCounted = found;
    }
    setState(() => _heard = spoken);
    if (result.finalResult) {
      _segmentCounted = 0;
    }
  }

  void _increment([int by = 1]) {
    final store = AppScope.of(context).tools;
    final before = _count;
    setState(() => _count += by);
    store.addTasbih(by);
    final reachedTarget = _target > 0 && before < _target && _count >= _target;
    if (reachedTarget) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  void _reset() {
    setState(() {
      _count = 0;
      _segmentCounted = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final progress = _target == 0
        ? null
        : (_count % _target == 0 && _count > 0
              ? 1.0
              : (_count % _target) / _target);
    final rounds = _target == 0 ? 0 : _count ~/ _target;

    return Scaffold(
      appBar: AppBar(
        title: const Text('السبحة الصوتية'),
        actions: <Widget>[
          IconButton(
            tooltip: 'تصفير',
            onPressed: _reset,
            icon: const Icon(Icons.restart_alt),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            SizedBox(
              height: 56,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: <Widget>[
                  for (final dhikr in TasbihMatcher.adhkar)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      child: ChoiceChip(
                        label: Text(dhikr.phrase),
                        selected: dhikr == _dhikr,
                        onSelected: (_) => setState(() {
                          _dhikr = dhikr;
                          _segmentCounted = 0;
                          if (_wantListening) {
                            _status = 'أستمع إليك… قل «${dhikr.phrase}»';
                            _speech.stop();
                          }
                        }),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<int>(
                segments: <ButtonSegment<int>>[
                  for (final t in _targets)
                    ButtonSegment<int>(
                      value: t,
                      label: Text(
                        t == 0 ? 'مفتوح' : ArabicUtils.toArabicDigits(t),
                      ),
                    ),
                ],
                selected: <int>{_target},
                showSelectedIcon: false,
                onSelectionChanged: (value) =>
                    setState(() => _target = value.first),
              ),
            ),
            Expanded(
              child: Center(
                child: GestureDetector(
                  onTap: () => _increment(),
                  child: SizedBox(
                    width: 250,
                    height: 250,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        CircularProgressIndicator(
                          value: progress ?? 0,
                          strokeWidth: 12,
                          color: scheme.secondary,
                          backgroundColor: theme.dividerColor,
                        ),
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: scheme.primary,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Text(
                                  _dhikr.label,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: scheme.onPrimary,
                                  ),
                                ),
                                Text(
                                  ArabicUtils.toArabicDigits(_count),
                                  style: theme.textTheme.displayMedium
                                      ?.copyWith(
                                        color: scheme.onPrimary,
                                        fontSize: 64,
                                        height: 1.2,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                if (rounds > 0)
                                  Text(
                                    'الدورة ${ArabicUtils.toArabicDigits(rounds)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onPrimary.withValues(
                                        alpha: 0.7,
                                      ),
                                    ),
                                  ),
                                Text(
                                  'المس للعدّ',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onPrimary.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (_status != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _status!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            if (_heard.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
                child: Text(
                  _heard,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _wantListening
                        ? scheme.error
                        : scheme.secondary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _initializing ? null : _toggleListening,
                  icon: _initializing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(_wantListening ? Icons.stop : Icons.mic),
                  label: Text(
                    _wantListening ? 'إيقاف الاستماع' : 'سبّح بصوتك',
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
