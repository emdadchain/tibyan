import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';

import '../../core/app_scope.dart';
import '../../core/arabic_utils.dart';
import '../../services/tasbih_matcher.dart';
import '../../services/voice_counter.dart';

/// السبحة الصوتية: تستمع للمستخدم وتعدّ كل مرة يسبّح فيها بصوته
/// (كل مقطع كلام يليه توقف قصير = تسبيحة)، مع إمكانية العدّ باللمس.
///
/// تعتمد على مستوى صوت الميكروفون فقط، فتعمل بدون إنترنت وعلى كل الأجهزة.
class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  static const List<int> _targets = <int>[33, 99, 100, 0];
  static const int _sampleRate = 16000;

  /// مستويات الحساسية: كم يعلو الصوت على الضجيج (ديسيبل).
  static const Map<String, double> _sensitivities = <String, double>{
    'منخفضة': 18,
    'متوسطة': 12,
    'عالية': 7,
  };

  final AudioRecorder _recorder = AudioRecorder();
  final VoiceCounter _counter = VoiceCounter();

  StreamSubscription<Uint8List>? _audioSub;
  TasbihDhikr _dhikr = TasbihMatcher.adhkar.first;
  int _target = 33;
  int _count = 0;
  String _sensitivity = 'متوسطة';
  bool _listening = false;
  bool _starting = false;
  double _level = 0;
  String? _status;

  @override
  void dispose() {
    _audioSub?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _stopListening();
      return;
    }
    setState(() => _starting = true);
    try {
      if (!await _recorder.hasPermission()) {
        setState(() {
          _starting = false;
          _status = 'اسمح للتطبيق باستخدام الميكروفون من إعدادات الجوال.';
        });
        return;
      }
      _counter
        ..sensitivityDb = _sensitivities[_sensitivity]!
        ..reset();
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: _sampleRate,
          numChannels: 1,
          autoGain: true,
        ),
      );
      _audioSub = stream.listen(_onAudio, onError: (Object _) => _onError());
      setState(() {
        _starting = false;
        _listening = true;
        _status = 'أستمع إليك… قل «${_dhikr.phrase}» وتوقف لحظة بين كل مرة.';
      });
    } on Exception {
      _onError();
    }
  }

  void _onError() {
    _audioSub?.cancel();
    _audioSub = null;
    if (!mounted) {
      return;
    }
    setState(() {
      _starting = false;
      _listening = false;
      _status = 'تعذّر تشغيل الميكروفون. يمكنك العدّ باللمس.';
    });
  }

  Future<void> _stopListening() async {
    await _audioSub?.cancel();
    _audioSub = null;
    await _recorder.stop();
    if (mounted) {
      setState(() {
        _listening = false;
        _level = 0;
        _status = null;
      });
    }
  }

  void _onAudio(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    final samples = Int16List(bytes.length ~/ 2);
    for (var i = 0; i < samples.length; i++) {
      samples[i] = data.getInt16(i * 2, Endian.little);
    }
    final completed = _counter.addSamples(samples, _sampleRate);
    if (!mounted) {
      return;
    }
    if (completed > 0) {
      _increment(completed);
    }
    final level = _counter.relativeLevel;
    if ((level - _level).abs() > 0.03) {
      setState(() => _level = level);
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
    setState(() => _count = 0);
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
                          if (_listening) {
                            _status =
                                'أستمع إليك… قل «${dhikr.phrase}» وتوقف لحظة بين كل مرة.';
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
            if (_listening)
              Padding(
                padding: const EdgeInsets.fromLTRB(40, 10, 40, 0),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.mic, size: 18, color: scheme.secondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: _level,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(6),
                        color: _level >= 0.99
                            ? scheme.primary
                            : scheme.secondary,
                        backgroundColor: theme.dividerColor,
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text('الحساسية:', style: theme.textTheme.bodyMedium),
                  const SizedBox(width: 8),
                  for (final name in _sensitivities.keys)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        label: Text(name),
                        selected: name == _sensitivity,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() {
                          _sensitivity = name;
                          _counter.sensitivityDb = _sensitivities[name]!;
                        }),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _listening
                        ? scheme.error
                        : scheme.secondary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _starting ? null : _toggleListening,
                  icon: _starting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(_listening ? Icons.stop : Icons.mic),
                  label: Text(
                    _listening ? 'إيقاف الاستماع' : 'سبّح بصوتك',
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
