import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// Deterministic timeline for historical ECG redraw.
///
/// Playback position is owned by an [AnimationController], so elapsed time is
/// derived from the framework ticker rather than accumulated timer callbacks.
class EcgReplayController extends ChangeNotifier {
  EcgReplayController({
    required TickerProvider vsync,
    required this.totalDuration,
  }) : _animation = AnimationController(
         vsync: vsync,
         duration: totalDuration > Duration.zero
             ? totalDuration
             : const Duration(milliseconds: 1),
       ) {
    _animation.addListener(notifyListeners);
    _animation.addStatusListener(_onStatusChanged);
  }

  final Duration totalDuration;
  final AnimationController _animation;

  double get progress => _animation.value;
  bool get isPlaying => _animation.isAnimating;
  bool get isComplete => progress >= 1;

  Duration get elapsed =>
      Duration(microseconds: (totalDuration.inMicroseconds * progress).round());

  void play() {
    if (totalDuration <= Duration.zero) return;
    if (isComplete) _animation.value = 0;
    _animation.forward();
    notifyListeners();
  }

  void pause() {
    _animation.stop();
    notifyListeners();
  }

  void restart({bool autoPlay = true}) {
    _animation.stop();
    _animation.value = 0;
    if (autoPlay && totalDuration > Duration.zero) {
      _animation.forward();
    }
    notifyListeners();
  }

  void seek(double progress) {
    _animation.value = progress.clamp(0, 1);
    notifyListeners();
  }

  void _onStatusChanged(AnimationStatus _) => notifyListeners();

  @override
  void dispose() {
    _animation
      ..removeListener(notifyListeners)
      ..removeStatusListener(_onStatusChanged)
      ..dispose();
    super.dispose();
  }
}
