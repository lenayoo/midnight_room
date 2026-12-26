import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../services/room_session.dart';

class RoomControls extends StatelessWidget {
  const RoomControls({required this.session, required this.title, super.key});
  final RoomSession session;
  final String title;

  String _clock(Duration value) {
    final seconds = (value.inMicroseconds + 999999) ~/ 1000000;
    String pair(int n) => n.toString().padLeft(2, '0');
    final hours = seconds ~/ 3600;
    return '${hours > 0 ? "$hours:" : ""}${pair(seconds ~/ 60 % 60)}:${pair(seconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final words = context.l10n;
    final theme = Theme.of(context).textTheme;
    final playing = session.state == RoomState.playing;
    final stopped = session.state == RoomState.stopped;
    final remaining = session.remaining;
    final progress =
        1 - remaining.inMicroseconds / session.length.inMicroseconds;
    const gold = AppColors.warmBeige;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.headlineLarge?.copyWith(
            fontSize: 40,
            height: 1.1,
            shadows: const [Shadow(blurRadius: 14, color: Colors.black)],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          words.remainingLabel(_clock(remaining)),
          style: theme.bodyLarge?.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w500,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              const Divider(height: 2, thickness: 2, color: Colors.white24),
              FractionallySizedBox(
                widthFactor: progress,
                child: const Divider(height: 2, thickness: 2, color: gold),
              ),
              Align(
                alignment: Alignment(2 * progress - 1, 0),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.moonWhite,
                    boxShadow: [BoxShadow(color: gold, blurRadius: 10)],
                  ),
                  child: SizedBox.square(dimension: 10),
                ),
              ),
            ],
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          children: [
            for (final minutes in [30, 60, 120])
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(80, 48),
                  foregroundColor:
                      session.length.inMinutes == minutes
                          ? gold
                          : AppColors.moonWhite,
                  backgroundColor:
                      session.length.inMinutes == minutes
                          ? Colors.white10
                          : null,
                ),
                onPressed: session.busy ? null : () => session.select(minutes),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (session.length.inMinutes == minutes)
                      const Icon(Icons.check_rounded, size: 16),
                    Text(words.minutesLabel(minutes)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(148, 56),
                backgroundColor: gold,
                foregroundColor: AppColors.deepNavy,
              ),
              onPressed:
                  session.busy
                      ? null
                      : playing
                      ? session.pause
                      : session.play,
              icon: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: 28,
              ),
              label: Text(
                session.busy
                    ? words.loadingLabel
                    : playing
                    ? words.pauseLabel
                    : stopped
                    ? words.playLabel
                    : words.resumeLabel,
              ),
            ),
            if (!stopped)
              TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(96, 56),
                  foregroundColor: AppColors.moonWhite,
                ),
                onPressed: session.busy ? null : session.stop,
                icon: const Icon(Icons.stop_rounded),
                label: Text(words.stopLabel),
              ),
          ],
        ),
        if (session.failed) Text(words.unableToPlay(title)),
      ],
    );
  }
}
