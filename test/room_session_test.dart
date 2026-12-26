import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:midnight_room/features/sounds/services/room_session.dart';
import 'package:midnight_room/features/sounds/services/sound_player_service.dart';
import 'package:midnight_room/features/sounds/presentation/screens/sound_room_screen.dart';
import 'package:midnight_room/core/localization/app_localizations.dart';
import 'package:midnight_room/data/models/sound_item.dart';

class TestAudio extends SoundPlayerService {
  final calls = <String>[];
  double gain = 0;
  @override
  Future<void> playAsset(String assetPath, {required double volume}) async {
    calls.add('play');
    gain = volume;
  }

  @override
  Future<void> resume() async {
    calls.add('resume');
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
  }

  @override
  Future<void> setVolume(double volume) async {
    gain = volume;
  }
}

Widget room(TestAudio audio) => MaterialApp(
  theme: ThemeData.dark(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: SoundRoomScreen(
    audio: audio,
    initialVolume: .8,
    sound: const SoundItem(
      id: 'test',
      title: 'Stormy Night',
      category: 'Nature',
      duration: '',
      imagePath: '',
      audioPath: 'rain',
      isPremium: false,
      isFavorite: false,
    ),
  ),
);

void main() {
  testWidgets('interruption during preparation prevents late audio', (
    tester,
  ) async {
    final audio = TestAudio();
    final ready = Completer<void>();
    final session = RoomSession(audio, 'rain', .8, (_) => ready.future);
    final start = session.play();
    session.interrupt();
    ready.complete();
    await start;
    expect(audio.calls, isEmpty);
    expect(session.state, RoomState.stopped);
    session.dispose();
  });

  testWidgets('failed room preparation allows retry', (tester) async {
    final audio = TestAudio();
    var fail = true;
    final session = RoomSession(audio, 'rain', .8, (state) async {
      if (fail && state == RoomState.playing) throw StateError('unavailable');
    });
    await session.play();
    expect(session.failed, isTrue);
    expect(session.state, RoomState.stopped);
    fail = false;
    await session.play();
    expect(session.failed, isFalse);
    expect(session.state, RoomState.playing);
    await session.select(120);
    expect(audio.calls, ['stop', 'play']);
    session.dispose();
  });

  testWidgets('duration, pause, interruption, fade and expiry', (tester) async {
    final audio = TestAudio();
    var now = Duration.zero;
    final session = RoomSession(
      audio,
      'rain',
      .8,
      (_) async {},
      now: () => now,
    );
    await Future.wait([session.play(), session.play()]);
    expect(audio.calls, ['play']);
    now = const Duration(seconds: 1);
    await session.pause();
    now += const Duration(minutes: 3);
    expect(session.remaining.inSeconds, 1799);
    await session.play();
    session.interrupt();
    await tester.pump();
    expect(session.state, RoomState.paused);
    await session.select(120);
    expect(session.remaining.inMinutes, 120);
    await session.play();
    now += const Duration(seconds: 7195);
    await tester.pump(const Duration(milliseconds: 100));
    expect(audio.gain, closeTo(.4, .001));
    now += const Duration(seconds: 5);
    await tester.pump(const Duration(milliseconds: 100));
    expect(session.state, RoomState.stopped);
    expect(session.remaining.inMinutes, 120);
    expect(audio.calls, ['play', 'pause', 'resume', 'pause', 'resume', 'stop']);
    await session.play();
    expect(audio.gain, .8);
    await session.stop();
    session.dispose();
  });

  testWidgets(
    'room controls and lifecycle on a small phone',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final audio = TestAudio();
      await tester.pumpWidget(room(audio));
      Future<void> tap(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      expect(find.text('30:00 left'), findsOneWidget);
      await tap('60 min');
      expect(find.text('1:00:00 left'), findsOneWidget);
      await tap('Play');
      await tap('Pause');
      await tap('Resume');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Resume'), findsOneWidget);
      await tap('Stop');
      expect(find.text('1:00:00 left'), findsOneWidget);
      expect(audio.calls, ['play', 'pause', 'resume', 'pause', 'stop']);
      await tester.pumpWidget(const SizedBox());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );
}
