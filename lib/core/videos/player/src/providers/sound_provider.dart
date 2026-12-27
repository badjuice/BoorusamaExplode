// Dart imports:
import 'dart:async';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../settings/providers.dart';
import '../types/video_audio_default_state.dart';

/// Whether videos play with sound. Toggling it is saved as the "mute video"
/// setting, so the next video and the next launch start the same way.
class GlobalSoundNotifier extends Notifier<bool> {
  @override
  bool build() {
    final isMuteByDefault = ref.watch(
      imageViewerSettingsProvider.select(
        (s) => s.videoAudioDefaultState.muteByDefault,
      ),
    );

    return !isMuteByDefault;
  }

  void toggle() => setState(!state);

  void setState(bool value) {
    state = value;
    unawaited(_save(value));
  }

  Future<void> _save(bool soundOn) async {
    final settings = ref.read(settingsProvider);
    final wanted = soundOn
        ? VideoAudioDefaultState.unmute
        : VideoAudioDefaultState.mute;
    if (settings.viewer.videoAudioDefaultState == wanted) return;
    await ref
        .read(settingsNotifierProvider.notifier)
        .updateSettings(
          settings.copyWith(
            viewer: settings.viewer.copyWith(videoAudioDefaultState: wanted),
          ),
        );
  }
}

final globalSoundStateProvider = NotifierProvider<GlobalSoundNotifier, bool>(
  GlobalSoundNotifier.new,
);
