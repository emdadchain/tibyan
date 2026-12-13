import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_scope.dart';
import '../core/arabic_utils.dart';
import '../core/theme.dart';
import '../models/quran_models.dart';
import '../services/api_service.dart';

/// مشغل تلاوة السورة كاملة بصوت الشيخ مشاري راشد العفاسي.
///
/// لا يُجلب رابط التلاوة إلا عند الضغط على زر التشغيل لأول مرة، توفيراً
/// لبيانات المستخدم.
class AudioPlayerBar extends StatefulWidget {
  const AudioPlayerBar({super.key, required this.chapter});

  final Chapter chapter;

  @override
  State<AudioPlayerBar> createState() => _AudioPlayerBarState();
}

class _AudioPlayerBarState extends State<AudioPlayerBar> {
  static const Duration _skipStep = Duration(seconds: 10);

  final AudioPlayer _player = AudioPlayer(playerId: 'tibyan_recitation');
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];

  PlayerState _playerState = PlayerState.stopped;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double? _dragValue;
  bool _isLoading = false;
  bool _hasSource = false;
  String? _errorMessage;

  bool get _isPlaying => _playerState == PlayerState.playing;

  @override
  void initState() {
    super.initState();
    _subscriptions
      ..add(
        _player.onPlayerStateChanged.listen((state) {
          if (mounted) {
            setState(() => _playerState = state);
          }
        }),
      )
      ..add(
        _player.onDurationChanged.listen((duration) {
          if (mounted) {
            setState(() => _duration = duration);
          }
        }),
      )
      ..add(
        _player.onPositionChanged.listen((position) {
          if (mounted && _dragValue == null) {
            setState(() => _position = position);
          }
        }),
      )
      ..add(
        _player.onPlayerComplete.listen((_) {
          if (mounted) {
            setState(() {
              _position = Duration.zero;
              _playerState = PlayerState.completed;
            });
          }
        }),
      );
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlayback() async {
    if (_isLoading) {
      return;
    }
    try {
      if (_isPlaying) {
        await _player.pause();
        return;
      }
      if (_hasSource && _playerState == PlayerState.paused) {
        await _player.resume();
        return;
      }
      if (_hasSource && _playerState == PlayerState.completed) {
        await _player.seek(Duration.zero);
        await _player.resume();
        return;
      }

      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      final audio = await AppScope.of(context).api
          .getChapterAudio(widget.chapter.id);
      await _player.play(UrlSource(audio.audioUrl));
      _hasSource = true;
    } on ApiException catch (error) {
      _setError(error.message);
    } on Exception {
      _setError('تعذر تشغيل التلاوة. تحقق من اتصالك بالإنترنت.');
    } finally {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _setError(String message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _errorMessage = message;
      _hasSource = false;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _seekBy(Duration offset) async {
    if (!_hasSource || _duration == Duration.zero) {
      return;
    }
    var target = _position + offset;
    if (target < Duration.zero) {
      target = Duration.zero;
    }
    if (target > _duration) {
      target = _duration;
    }
    await _player.seek(target);
    if (mounted) {
      setState(() => _position = target);
    }
  }

  Future<void> _stop() async {
    await _player.stop();
    if (mounted) {
      setState(() => _position = Duration.zero);
    }
  }

  static String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final text = hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
    return ArabicUtils.toArabicDigits(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final maxMillis = _duration.inMilliseconds.toDouble();
    final currentMillis = (_dragValue ?? _position.inMilliseconds.toDouble())
        .clamp(0, maxMillis > 0 ? maxMillis : 0)
        .toDouble();

    return Material(
      color: theme.brightness == Brightness.light
          ? Colors.white
          : AppColors.darkCard,
      elevation: 8,
      shadowColor: Colors.black26,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: AppColors.gold, width: 0.6),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(Icons.graphic_eq_rounded, color: AppColors.gold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'سورة ${widget.chapter.nameArabic}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                          ),
                        ),
                        Text(
                          _errorMessage ?? 'الشيخ مشاري راشد العفاسي',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: _errorMessage == null
                                ? colorScheme.onSurfaceVariant
                                : colorScheme.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'رجوع ١٠ ثوانٍ',
                    onPressed: _hasSource ? () => _seekBy(-_skipStep) : null,
                    icon: const Icon(Icons.replay_10_rounded),
                  ),
                  _PlayButton(
                    isPlaying: _isPlaying,
                    isLoading: _isLoading,
                    onPressed: _togglePlayback,
                  ),
                  IconButton(
                    tooltip: 'تقديم ١٠ ثوانٍ',
                    onPressed: _hasSource ? () => _seekBy(_skipStep) : null,
                    icon: const Icon(Icons.forward_10_rounded),
                  ),
                  IconButton(
                    tooltip: 'إيقاف',
                    onPressed: _hasSource ? _stop : null,
                    icon: const Icon(Icons.stop_rounded),
                  ),
                ],
              ),
              SizedBox(
                height: 28,
                child: Slider(
                  value: currentMillis,
                  max: maxMillis > 0 ? maxMillis : 1,
                  onChanged: maxMillis > 0
                      ? (value) => setState(() => _dragValue = value)
                      : null,
                  onChangeEnd: maxMillis > 0
                      ? (value) async {
                          final target = Duration(milliseconds: value.round());
                          await _player.seek(target);
                          if (mounted) {
                            setState(() {
                              _position = target;
                              _dragValue = null;
                            });
                          }
                        }
                      : null,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      _formatDuration(
                        Duration(milliseconds: currentMillis.round()),
                      ),
                      style: theme.textTheme.labelSmall,
                    ),
                    Text(
                      _formatDuration(_duration),
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.isPlaying,
    required this.isLoading,
    required this.onPressed,
  });

  final bool isPlaying;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: isPlaying ? 'إيقاف مؤقت' : 'تشغيل التلاوة',
      child: Material(
        color: colorScheme.primary,
        shape: const CircleBorder(
          side: BorderSide(color: AppColors.gold, width: 1.5),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: isLoading ? null : onPressed,
          child: SizedBox.square(
            dimension: 52,
            child: Center(
              child: isLoading
                  ? SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: colorScheme.onPrimary,
                      ),
                    )
                  : Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: colorScheme.onPrimary,
                      size: 30,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
