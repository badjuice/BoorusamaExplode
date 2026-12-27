// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../posts/details/types.dart';
import '../../../../posts/slideshow/types.dart';
import '../../../../videos/engines/providers.dart';
import '../../../../videos/engines/types.dart';
import '../../../../videos/player/types.dart';
import '../../../../widgets/widgets.dart';
import '../../../routes.dart';
import '../../types/settings.dart';

class ImageViewerSettingsSection extends ConsumerWidget {
  const ImageViewerSettingsSection({
    required this.viewer,
    required this.onUpdate,
    super.key,
  });

  final ImageViewerSettings viewer;
  final void Function(ImageViewerSettings) onUpdate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KurumiSettingsHeader(label: context.t.settings.general),
        KurumiSettingsTile(
          title: Text(
            context.t.settings.image_details.ui_overlay.ui_overlay,
          ),
          selectedOption: viewer.postDetailsOverlayInitialState,
          items: PostDetailsOverlayInitialState.values,
          onChanged: (value) => onUpdate(
            viewer.copyWith(postDetailsOverlayInitialState: value),
          ),
          optionBuilder: (value) => Text(value.localize(context)),
        ),
        KurumiSettingsRadioCard(
          title: context.t.settings.image_viewer.swipe_mode,
          subtitle: context.t.settings.image_viewer.swipe_mode_disclaimer,
          entries: [
            KurumiSettingsRadioCardEntry(
              title: context.t.settings.image_viewer.swipe_modes.horizontal,
              value: PostDetailsSwipeMode.horizontal.name,
              groupValue: viewer.swipeMode.name,
              subtitle: context
                  .t
                  .settings
                  .image_viewer
                  .swipe_modes
                  .horizontal_description,
              onSelected: (value) {
                onUpdate(
                  viewer.copyWith(swipeMode: PostDetailsSwipeMode.horizontal),
                );
              },
            ),
            KurumiSettingsRadioCardEntry(
              title: context.t.settings.image_viewer.swipe_modes.vertical,
              value: PostDetailsSwipeMode.vertical.name,
              groupValue: viewer.swipeMode.name,
              subtitle: context
                  .t
                  .settings
                  .image_viewer
                  .swipe_modes
                  .vertical_description,
              onSelected: (value) {
                onUpdate(
                  viewer.copyWith(swipeMode: PostDetailsSwipeMode.vertical),
                );
              },
            ),
          ],
        ),
        const Divider(thickness: 1),
        KurumiSettingsHeader(label: context.t.settings.image_viewer.slideshow),
        KurumiSettingsTile(
          title: Text(context.t.settings.image_viewer.slideshow_mode),
          selectedOption: viewer.slideshowDirection,
          items: SlideshowDirection.values,
          onChanged: (value) => onUpdate(
            viewer.copyWith(slideshowDirection: value),
          ),
          optionBuilder: (value) => Text(value.localize(context)),
        ),
        KurumiSettingsTile(
          title: Text(context.t.settings.image_viewer.slideshow_interval),
          subtitle: Text(
            context.t.settings.image_viewer.slideshow_interval_explanation,
          ),
          selectedOption: viewer.slideshowInterval,
          items: getSlideShowIntervalPossibleValue(),
          onChanged: (newValue) => onUpdate(
            viewer.copyWith(slideshowInterval: newValue),
          ),
          optionBuilder: (value) => Text(
            context.t.time.counters.second(
              n: value < 1 ? value : value.toInt(),
            ),
          ),
        ),
        KurumiSwitchListTile(
          title: Text(context.t.settings.image_viewer.slideshow_skip),
          value: viewer.slideshowTransitionType.isSkip,
          onChanged: (value) => onUpdate(
            viewer.copyWith(
              slideshowTransitionType: value
                  ? SlideshowTransitionType.none
                  : SlideshowTransitionType.natural,
            ),
          ),
        ),
        KurumiSettingsRadioCard(
          title: context.t.settings.image_viewer.slideshow_video_behavior,
          subtitle: context
              .t
              .settings
              .image_viewer
              .slideshow_video_behavior_explanation,
          entries: [
            KurumiSettingsRadioCardEntry(
              title: context
                  .t
                  .settings
                  .image_viewer
                  .slideshow_video_behaviors
                  .wait_for_completion,
              value: SlideshowVideoBehavior.waitForCompletion,
              groupValue: viewer.slideshowVideoBehavior,
              subtitle: context
                  .t
                  .settings
                  .image_viewer
                  .slideshow_video_behaviors
                  .wait_for_completion_description,
              onSelected: (value) {
                onUpdate(
                  viewer.copyWith(
                    slideshowVideoBehavior:
                        SlideshowVideoBehavior.waitForCompletion,
                  ),
                );
              },
            ),
            KurumiSettingsRadioCardEntry(
              title: context
                  .t
                  .settings
                  .image_viewer
                  .slideshow_video_behaviors
                  .fixed_interval,
              value: SlideshowVideoBehavior.fixedInterval,
              groupValue: viewer.slideshowVideoBehavior,
              subtitle: context
                  .t
                  .settings
                  .image_viewer
                  .slideshow_video_behaviors
                  .fixed_interval_description,
              onSelected: (value) {
                onUpdate(
                  viewer.copyWith(
                    slideshowVideoBehavior:
                        SlideshowVideoBehavior.fixedInterval,
                  ),
                );
              },
            ),
          ],
        ),
        const Divider(thickness: 1),
        KurumiSettingsHeader(
          label: context.t.settings.image_viewer.video_section_title,
        ),
        SettingsNavigationTile(
          title: context.t.settings.image_viewer.video.video_player_engine,
          value: viewer.videoPlayerEngine,
          valueBuilder: (engine) => VideoEngineUtils.getUnderlyingEngineName(
            engine,
            platform: Kurumi.themeOf(context).platform,
            context: context,
          ),
          onTap: () {
            Kurumi.showAppModalBottomSheet(
              context: context,
              builder: (context) => _VideoEngineSelectorSheet(
                currentEngine: viewer.videoPlayerEngine,
                onChanged: (engine) => onUpdate(
                  viewer.copyWith(videoPlayerEngine: engine),
                ),
              ),
            );
          },
        ),
        KurumiSwitchListTile(
          title: Text(context.t.settings.image_viewer.mute_video),
          value: viewer.videoAudioDefaultState.muteByDefault,
          onChanged: (value) => onUpdate(
            viewer.copyWith(
              videoAudioDefaultState: value
                  ? VideoAudioDefaultState.mute
                  : VideoAudioDefaultState.unmute,
            ),
          ),
        ),
        KurumiSettingsTile(
          title: Text(context.t.settings.image_viewer.audio_focus.title),
          subtitle: Text(
            context.t.settings.image_viewer.audio_focus.description,
          ),
          selectedOption: viewer.videoAudioFocusMode,
          items: VideoAudioFocusMode.values,
          onChanged: (value) => onUpdate(
            viewer.copyWith(videoAudioFocusMode: value),
          ),
          optionBuilder: (value) => Text(switch (value) {
            VideoAudioFocusMode.muteWhileInterrupted =>
              context.t.settings.image_viewer.audio_focus.mute,
            VideoAudioFocusMode.pauseAndResume =>
              context.t.settings.image_viewer.audio_focus.pause,
            VideoAudioFocusMode.mixWithOthers =>
              context.t.settings.image_viewer.audio_focus.mix,
          }),
        ),
        KurumiSettingsTile(
          title: Text(context.t.settings.image_viewer.double_tap_seek),
          selectedOption: viewer.doubleTapSeekDuration,
          items: getDoubleTapSeekDurationPossibleValues(),
          onChanged: (value) => onUpdate(
            viewer.copyWith(doubleTapSeekDuration: value),
          ),
          optionBuilder: (value) => Text(
            context.t.time.counters.second(n: value),
          ),
        ),
        KurumiSettingsTile(
          title: Text(context.t.settings.image_viewer.seek_bar_colors.title),
          subtitle: Text(
            context.t.settings.image_viewer.seek_bar_colors.description,
          ),
          selectedOption: viewer.seekBarColors,
          items: SeekBarColors.values,
          onChanged: (value) => onUpdate(
            viewer.copyWith(seekBarColors: value),
          ),
          optionBuilder: (value) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ColorSwatch(color: value.loaded),
              const SizedBox(width: 4),
              _ColorSwatch(color: value.played),
              const SizedBox(width: 8),
              Text(switch (value) {
                SeekBarColors.tealPurple =>
                  context.t.settings.image_viewer.seek_bar_colors.teal_purple,
                SeekBarColors.amberBlue =>
                  context.t.settings.image_viewer.seek_bar_colors.amber_blue,
                SeekBarColors.greyRed =>
                  context.t.settings.image_viewer.seek_bar_colors.grey_red,
                SeekBarColors.limeMagenta =>
                  context.t.settings.image_viewer.seek_bar_colors.lime_magenta,
                SeekBarColors.skyOrange =>
                  context.t.settings.image_viewer.seek_bar_colors.sky_orange,
              }),
            ],
          ),
        ),
        KurumiSettingsTile(
          title: Text(context.t.settings.image_viewer.resume_buffer),
          subtitle: Text(
            context.t.settings.image_viewer.resume_buffer_description,
          ),
          selectedOption: viewer.resumeBufferSeconds,
          items: kResumeBufferOptions,
          onChanged: (value) => onUpdate(
            viewer.copyWith(resumeBufferSeconds: value),
          ),
          optionBuilder: (value) => Text(
            value == 0
                ? context.t.settings.image_viewer.resume_buffer_off
                : context.t.time.counters.second(n: value),
          ),
        ),
        KurumiSwitchListTile(
          title: Text(context.t.settings.image_viewer.enable_video_cache),
          subtitle: Text(
            context.t.settings.image_viewer.enable_video_cache_description,
          ),
          value: viewer.enableVideoCache,
          onChanged: (value) => onUpdate(
            viewer.copyWith(enableVideoCache: value),
          ),
        ),
        TextButton(
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
            ),
          ),
          onPressed: () {
            openDataAndStoragePage(ref);
          },
          child: Text(context.t.settings.image_viewer.manage_cache),
        ),
      ],
    );
  }
}

class _VideoEngineSelectorSheet extends ConsumerWidget {
  const _VideoEngineSelectorSheet({
    required this.currentEngine,
    required this.onChanged,
  });

  final VideoPlayerEngine currentEngine;
  final void Function(VideoPlayerEngine) onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final platform = Kurumi.themeOf(context).platform;

    return SettingsSheet(
      title: context.t.settings.image_viewer.video.video_player_engine,
      value: currentEngine,
      items: VideoPlayerEngine.getSupportedEnginesForPlatform(platform),
      itemBuilder: (engine) => VideoEngineUtils.getUnderlyingEngineName(
        engine,
        platform: platform,
        context: context,
      ),
      subtitleBuilder: (engine) => switch (engine) {
        VideoPlayerEngine.auto =>
          context.t.settings.image_viewer.video.engine.auto_description,
        VideoPlayerEngine.videoPlayerPlugin =>
          context.t.settings.image_viewer.video.engine.default_description,
        VideoPlayerEngine.mdk =>
          context.t.settings.image_viewer.video.engine.mdk_description,
        VideoPlayerEngine.mpv =>
          context.t.settings.image_viewer.video.engine.mpv_description,
        VideoPlayerEngine.webview =>
          context.t.settings.image_viewer.video.engine.webview_description,
      },
      onChanged: onChanged,
    );
  }
}

List<double> getSlideShowIntervalPossibleValue() => [
  0.1,
  0.25,
  0.5,
  ...[for (var i = 1; i <= 30; i += 1) i.toDouble()],
];

List<int> getDoubleTapSeekDurationPossibleValues() => [
  3,
  5,
  10,
  15,
  20,
  30,
  60,
];

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: Colors.black26),
      ),
    );
  }
}
