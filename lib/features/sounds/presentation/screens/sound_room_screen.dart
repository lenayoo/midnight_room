import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/ambient_background.dart';
import '../../../../data/models/sound_item.dart';
import '../../../ads/models/admob_ids.dart';
import '../../../ads/widgets/top_banner_ad.dart';
import '../../services/sound_player_service.dart';
import '../../services/room_session.dart';
import '../widgets/room_controls.dart';

class SoundRoomScreen extends StatefulWidget {
  const SoundRoomScreen({
    required this.sound,
    required this.initialVolume,
    this.autoStartPlayback = false,
    this.audio,
    super.key,
  });

  final SoundItem sound;
  final double initialVolume;
  final bool autoStartPlayback;
  final SoundPlayerService? audio;

  @override
  State<SoundRoomScreen> createState() => _SoundRoomScreenState();
}

class _SoundRoomScreenState extends State<SoundRoomScreen>
    with WidgetsBindingObserver {
  VideoPlayerController? _videoController;
  Future<void>? _initializeVideoFuture;
  late final RoomSession session;
  bool get _isPlaying => session.state == RoomState.playing;

  @override
  void initState() {
    super.initState();
    session = RoomSession(
      widget.audio ?? SoundPlayerService(),
      widget.sound.audioPath,
      widget.initialVolume,
      _video,
    );
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.autoStartPlayback &&
          (WidgetsBinding.instance.lifecycleState ??
                  AppLifecycleState.resumed) ==
              AppLifecycleState.resumed) {
        unawaited(session.play());
      } else {
        unawaited(_ensureVideoReady(silent: true));
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) session.interrupt();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isPlaying) unawaited(_video(RoomState.playing));
  }

  Future<void> _video(RoomState state) async {
    if (state == RoomState.playing) await _ensureVideoReady();
    if (!mounted) return;
    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == RoomState.playing &&
        !MediaQuery.disableAnimationsOf(context)) {
      await controller.play();
    } else {
      await controller.pause();
      if (mounted && state == RoomState.stopped) {
        await controller.seekTo(Duration.zero);
      }
    }
  }

  Future<void> _ensureVideoReady({bool silent = false}) async {
    final String? videoPath = widget.sound.videoPath;
    if (videoPath == null) {
      return;
    }

    final Future<void>? existingFuture = _initializeVideoFuture;
    if (existingFuture != null) {
      if (silent) {
        try {
          await existingFuture;
        } catch (_) {}
        return;
      }

      await existingFuture;
      return;
    }

    final VideoPlayerController controller = VideoPlayerController.asset(
      videoPath,
    );
    _videoController = controller;

    final Future<void> initializeFuture = _initializeVideo(controller);
    _initializeVideoFuture = initializeFuture;

    if (mounted) {
      setState(() {});
    }

    try {
      await initializeFuture;
    } catch (error) {
      if (identical(_videoController, controller)) {
        _videoController = null;
        _initializeVideoFuture = null;
      }
      if (mounted) await controller.dispose();
      if (!silent) {
        rethrow;
      }
    }
  }

  Future<void> _initializeVideo(VideoPlayerController controller) async {
    await controller.initialize();
    if (mounted) await controller.setLooping(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final VideoPlayerController? videoController = _videoController;
    session.dispose();
    if (videoController != null) {
      unawaited(videoController.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = context.l10n.soundTitle(
      widget.sound.id,
      fallback: widget.sound.title,
    );
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _videoBackground(),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x440B1020),
                  Color(0x140B1020),
                  Color(0xE00B1020),
                  Color(0xFC0B1020),
                ],
                stops: [0, .32, .73, 1],
              ),
            ),
          ),
          SafeArea(
            child: ListenableBuilder(
              listenable: session,
              builder:
                  (context, _) => Column(
                    children: [
                      if (_isPlaying && AdMobIds.shouldLoadAds)
                        const TopBannerAd(),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 0, 0),
                          child: BackButton(
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black38,
                              minimumSize: const Size.square(48),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: RoomControls(
                                session: session,
                                title: title,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _videoBackground() {
    final VideoPlayerController? videoController = _videoController;
    final Future<void>? initializeVideoFuture = _initializeVideoFuture;

    if (videoController == null || initializeVideoFuture == null) {
      return const AmbientBackground(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color(0xFF0B1020),
            Color(0xFF1B2440),
            Color(0xFF3A335C),
          ],
        ),
        child: SizedBox.expand(),
      );
    }

    return FutureBuilder<void>(
      future: initializeVideoFuture,
      builder: (BuildContext context, AsyncSnapshot<void> snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const ColoredBox(color: Color(0xFF0B1020));
        }

        return FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: videoController.value.size.width,
            height: videoController.value.size.height,
            child: VideoPlayer(videoController),
          ),
        );
      },
    );
  }
}
