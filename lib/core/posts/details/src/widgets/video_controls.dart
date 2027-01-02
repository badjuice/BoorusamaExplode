// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:video_player/video_player.dart' show DurationRange;

// Project imports:
import '../../../../settings/providers.dart';
import '../../../../videos/cache/providers.dart';
import '../../../../videos/player/providers.dart';
import '../../../../videos/player/widgets.dart';
import '../../../../widgets/widgets.dart';
import '../../../details_pageview/widgets.dart';
import '../../../post/types.dart';
import 'post_details_controller.dart';

class PostDetailsVideoControlsMobile<T extends Post> extends ConsumerWidget {
  const PostDetailsVideoControlsMobile({
    required this.controller,
    super.key,
  });

  final PostDetailsController<T> controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _VideoControls(
      child: LayoutBuilder(
        builder: (context, constraints) => _VideoControlsContent(
          controller: controller,
          constraints: constraints,
          playPausePadding: const EdgeInsets.all(8),
          popoverController: null,
        ),
      ),
    );
  }
}

class PostDetailsVideoControlsDesktop<T extends Post> extends StatefulWidget {
  const PostDetailsVideoControlsDesktop({
    required this.controller,
    required this.pageViewController,
    super.key,
  });

  final PostDetailsController<T> controller;
  final PostDetailsPageViewController pageViewController;

  @override
  State<PostDetailsVideoControlsDesktop<T>> createState() =>
      _PostDetailsVideoControlsDesktopState<T>();
}

class _PostDetailsVideoControlsDesktopState<T extends Post>
    extends State<PostDetailsVideoControlsDesktop<T>> {
  final _popoverController = AnchorController();

  @override
  void dispose() {
    _popoverController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: widget.pageViewController.overlay,
      builder: (context, overlay, child) => ListenableBuilder(
        listenable: _popoverController,
        builder: (context, _) => switch ((
          overlay: overlay,
          optionShowing: _popoverController.isShowing,
        )) {
          (overlay: true, optionShowing: _) ||
          (overlay: false, optionShowing: true) => _VideoControls(
            child: LayoutBuilder(
              builder: (context, constraints) => SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  child: _VideoControlsContent(
                    popoverController: _popoverController,
                    controller: widget.controller,
                    constraints: constraints,
                    playPausePadding: null,
                  ),
                ),
              ),
            ),
          ),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }
}

class _VideoControls extends StatelessWidget {
  const _VideoControls({
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final surfaceColor = Kurumi.themeOf(context).colorScheme.surface;

    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                color: surfaceColor.withValues(alpha: 0.8),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _VideoControlsContent<T extends Post> extends ConsumerWidget {
  const _VideoControlsContent({
    required this.controller,
    required this.constraints,
    required this.playPausePadding,
    required this.popoverController,
  });

  final PostDetailsController<T> controller;
  final BoxConstraints constraints;
  final EdgeInsets? playPausePadding;
  final AnchorController? popoverController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rightControls = [
      const SoundControlButton(),
      const SizedBox(width: 8),
      ValueListenableBuilder(
        valueListenable: controller.currentPost,
        builder: (context, post, child) => MoreOptionsControlButton(
          post: post,
          popoverController: popoverController,
          speed: ref.watch(
            playbackSpeedProvider(
              post.videoUrl,
            ),
          ),
          onSpeedChanged: (speed) => ref
              .read(
                playbackSpeedProvider(post.videoUrl).notifier,
              )
              .setSpeed(speed),
        ),
      ),
      const SizedBox(width: 8),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 36,
          child: Row(
            children: [
              const SizedBox(width: 4),
              Expanded(child: _SkipControls(controller: controller)),
              if (constraints.maxWidth < _kMinWidth) ...rightControls,
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const SizedBox(width: 4),
            _buildPlayPauseButton(),
            _buildLeftTime(),
            const SizedBox(width: 4),
            Expanded(
              child: _buildBar(ref),
            ),
            const SizedBox(width: 4),
            _buildRightTime(),
            if (constraints.maxWidth >= _kMinWidth) ...rightControls,
          ],
        ),
      ],
    );
  }

  Widget _buildRightTime() {
    return ValueListenableBuilder(
      valueListenable: controller.videoProgress,
      builder: (_, progress, _) => VideoTimeText(
        duration: progress.duration,
        forceHigherThanOneSecond: progress.duration.inSeconds != 0,
      ),
    );
  }

  Widget _buildLeftTime() {
    return ValueListenableBuilder(
      valueListenable: controller.videoProgress,
      builder: (_, progress, _) => VideoTimeText(
        duration: progress.position,
        forceHigherThanOneSecond: false,
      ),
    );
  }

  Widget _buildPlayPauseButton() {
    return ValueListenableBuilder(
      valueListenable: controller.currentPost,
      builder: (_, post, _) => PlayPauseButton(
        padding: playPausePadding,
        isPlaying: controller.isVideoPlaying,
        onPlayingChanged: (value) {
          if (value) {
            controller.pauseVideo(post.id, showAnimation: true);
          } else if (!value) {
            controller.playVideo(post.id, showAnimation: true);
          } else {
            // do nothing
          }
        },
      ),
    );
  }

  Widget _buildBar(WidgetRef ref) {
    return Container(
      color: Colors.transparent,
      height: 28,
      child: MultiValueListenableBuilder2(
        first: controller.currentPost,
        second: controller.videoProgress,
        builder: (context, post, progress) {
          final colors = ref.watch(
            imageViewerSettingsProvider.select((s) => s.seekBarColors),
          );

          return VideoProgressBar(
            duration: progress.duration,
            position: progress.position,
            buffered: loadedRanges(
              duration: progress.duration,
              saved:
                  ref
                      .watch(videoRangeProxyProvider)
                      ?.savedFractions(
                        post.videoUrl,
                      ) ??
                  const [],
              buffered: progress.buffered,
            ),
            onDragStart: () {
              controller.pauseVideo(post.id);
            },
            onDragEnd: () {
              controller.playVideo(post.id);
            },
            seekTo: (position) => controller.onVideoSeekTo(position, post.id),
            barHeight: 5,
            handleHeight: 6,
            drawShadow: true,
            backgroundColor: Colors.white.withValues(alpha: 0.16),
            playedColor: colors.played,
            bufferedColor: colors.loaded.withValues(alpha: 0.85),
            handleColor: colors.played,
          );
        },
      ),
    );
  }
}

const _kMinWidth = 320.0;

class VideoTimeText extends StatelessWidget {
  const VideoTimeText({
    required this.duration,
    super.key,
    this.forceHigherThanOneSecond,
  });

  final Duration duration;
  final bool? forceHigherThanOneSecond;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 40),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            formatDurationForMedia(
              duration,
              forceHigherThanOneSecond: forceHigherThanOneSecond ?? false,
            ),
            style: const TextStyle(
              fontSize: 14,
              fontFeatures: [
                FontFeature.tabularFigures(),
              ],
              letterSpacing: -0.25,
            ),
          ),
        ],
      ),
    );
  }
}

/// What the seek bar shows as loaded: the pieces saved on the phone, which
/// map to time by their share of the file. The player's own buffer is only
/// used when nothing is known about saved pieces, since after a jump it
/// reports parts that aren't saved yet.
List<DurationRange> loadedRanges({
  required Duration duration,
  required List<(double, double)> saved,
  Duration buffered = Duration.zero,
}) {
  if (duration <= Duration.zero) return const [];
  return switch (saved) {
    [] when buffered > Duration.zero => [
      DurationRange(Duration.zero, buffered),
    ],
    _ => [
      for (final (start, end) in saved)
        DurationRange(duration * start, duration * end),
    ],
  };
}

const _kSkipSteps = [-30, -10, -5, 5, 10, 30];

/// A button that unfolds jumps of 5, 10 and 30 seconds in both directions.
/// They fill the row the button sits on, so opening them moves nothing.
class _SkipControls<T extends Post> extends StatefulWidget {
  const _SkipControls({required this.controller});

  final PostDetailsController<T> controller;

  @override
  State<_SkipControls<T>> createState() => _SkipControlsState<T>();
}

class _SkipControlsState<T extends Post> extends State<_SkipControls<T>> {
  var _open = false;

  void _skip(int seconds) {
    final controller = widget.controller;
    final progress = controller.videoProgress.value;
    final amount = Duration(seconds: seconds.abs());
    controller.onVideoSeekTo(
      seconds > 0
          ? progress.seekForward(amount)
          : progress.seekBackward(amount),
      controller.currentPost.value.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.t.video_player;

    return Row(
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: _open ? strings.hide_skip : strings.show_skip,
          icon: Icon(
            _open ? Symbols.keyboard_arrow_down : Symbols.keyboard_arrow_up,
          ),
          onPressed: () => setState(() => _open = !_open),
        ),
        if (_open)
          // Every jump gets an equal share of the row, so all six fit on
          // the narrowest screen without scrolling sideways.
          Expanded(
            child: Row(
              children: [
                for (final step in _kSkipSteps)
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => _skip(step),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          step < 0 ? '\u2212${-step}s' : '+${step}s',
                          maxLines: 1,
                          style: const TextStyle(
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
