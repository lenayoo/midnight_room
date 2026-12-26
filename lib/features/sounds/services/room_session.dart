import 'dart:async';
import 'package:flutter/foundation.dart';
import 'sound_player_service.dart';

enum RoomState { stopped, playing, paused }

class RoomSession extends ChangeNotifier {
  RoomSession(
    this.audio,
    this.path,
    this.volume,
    this.video, {
    Duration Function()? now,
  }) {
    final clock = Stopwatch()..start();
    _now = now ?? () => clock.elapsed;
  }

  final SoundPlayerService audio;
  final String path;
  final double volume;
  final Future<void> Function(RoomState) video;
  late final Duration Function() _now;
  Duration length = const Duration(minutes: 30);
  Duration _left = const Duration(minutes: 30);
  Duration _deadline = Duration.zero;
  RoomState state = RoomState.stopped;
  bool busy = false;
  bool failed = false;
  bool _closed = false;
  bool _interrupted = false;
  Timer? _ticker;
  Future<void>? _pending;

  Duration get remaining {
    final value = state == RoomState.playing ? _deadline - _now() : _left;
    return value.isNegative ? Duration.zero : value;
  }

  Future<void> _run(
    Future<void> Function() action, {
    bool silent = false,
  }) async {
    if (_closed || busy || _pending != null) return;
    busy = !silent;
    failed = false;
    if (busy) notifyListeners();
    try {
      await (_pending = action());
    } catch (_) {
      failed = true;
      try {
        await _reset();
      } catch (_) {}
    } finally {
      _pending = null;
      busy = false;
      if (!_closed) {
        notifyListeners();
        if (_interrupted && state == RoomState.playing) unawaited(pause());
      }
    }
  }

  Future<void> play() => _run(() async {
    if (state == RoomState.playing) return;
    _interrupted = false;
    await video(RoomState.playing);
    if (_closed || _interrupted) {
      if (!_closed) await video(RoomState.paused);
      return;
    }
    if (state == RoomState.paused) {
      await audio.resume();
    } else {
      await audio.playAsset(path, volume: volume);
    }
    if (_closed) return;
    state = RoomState.playing;
    _deadline = _now() + _left;
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
  });

  int _lastSecond = -1;
  void _tick() {
    if (busy || _pending != null) return;
    final time = remaining;
    if (time == Duration.zero) {
      unawaited(stop());
      return;
    }
    if (time.inMilliseconds <= 10000) {
      unawaited(
        _run(
          () => audio.setVolume(volume * time.inMilliseconds / 10000),
          silent: true,
        ),
      );
    } else if (time.inSeconds != _lastSecond) {
      _lastSecond = time.inSeconds;
      notifyListeners();
    }
  }

  void interrupt() {
    _interrupted = true;
    if (state == RoomState.playing) unawaited(pause());
  }

  Future<void> pause() => _command(() async {
    if (state != RoomState.playing) return;
    _left = remaining;
    if (_left == Duration.zero) return _reset();
    _ticker?.cancel();
    state = RoomState.paused;
    await audio.pause();
    await video(state);
  });

  Future<void> select(int minutes) => _command(() async {
    if (minutes == length.inMinutes) return;
    length = _left = Duration(minutes: minutes);
    _deadline = _now() + length;
    if (state != RoomState.stopped) await audio.setVolume(volume);
  });

  Future<void> _command(Future<void> Function() action) async {
    if (busy) return;
    // Wait for an in-flight fade step before changing the transport.
    try {
      await _pending;
    } catch (_) {
      return;
    }
    await _run(action);
  }

  Future<void> stop() => _command(_reset);

  Future<void> _reset() async {
    _ticker?.cancel();
    state = RoomState.stopped;
    _left = length;
    await Future.wait([audio.stop(), if (!_closed) video(state)]);
  }

  @override
  void dispose() {
    _closed = true;
    _ticker?.cancel();
    unawaited(_release());
    super.dispose();
  }

  Future<void> _release() async {
    try {
      await _pending;
    } catch (_) {}
    try {
      await audio.stop();
    } finally {
      await audio.dispose();
    }
  }
}
