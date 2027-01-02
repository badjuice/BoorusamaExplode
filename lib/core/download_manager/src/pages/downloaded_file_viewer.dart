// Dart imports:
import 'dart:async';
import 'dart:io';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart' show DurationRange;

// Project imports:
import '../../../settings/providers.dart';
import '../../../videos/engines/types.dart';
import '../../../videos/player/providers.dart';
import '../../../videos/player/widgets.dart';
import 'downloaded_file_info_sheet.dart';

const _videoExtensions = {'.mp4', '.webm', '.mkv', '.mov', '.m4v'};

class DownloadedFile {
  const DownloadedFile(
    this.path, {
    this.siteUrl,
    this.postId,
    this.downloadedAt,
  });

  final String path;
  final String? siteUrl;
  final int? postId;
  final DateTime? downloadedAt;

  String get name => p.basename(path);
  bool get isVideo =>
      _videoExtensions.contains(p.extension(path).toLowerCase());
  bool get exists => File(path).existsSync();
}

void openDownloadedFiles(
  BuildContext context,
  List<DownloadedFile> files,
  int initialIndex,
) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          DownloadedFileViewer(files: files, initialIndex: initialIndex),
    ),
  );
}

class DownloadedFileViewer extends ConsumerStatefulWidget {
  const DownloadedFileViewer({
    required this.files,
    required this.initialIndex,
    super.key,
  });

  final List<DownloadedFile> files;
  final int initialIndex;

  @override
  ConsumerState<DownloadedFileViewer> createState() =>
      _DownloadedFileViewerState();
}

class _DownloadedFileViewerState extends ConsumerState<DownloadedFileViewer> {
  late final _controller = PageController(initialPage: widget.initialIndex);
  late var _page = widget.initialIndex;
  final _videoSizes = <String, Size>{};

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.files[_page];

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black54,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_page + 1} / ${widget.files.length}',
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              current.name,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: context.t.download.file_info.title,
            icon: const Icon(Symbols.info),
            onPressed: () => showDownloadedFileInfo(
              context,
              current,
              videoSize: _videoSizes[current.path],
            ),
          ),
          // Kept in place when the file is missing, so the title doesn't move.
          IconButton(
            icon: const Icon(Symbols.share),
            onPressed: current.exists
                ? () => SharePlus.instance.share(
                    ShareParams(files: [XFile(current.path)]),
                  )
                : null,
          ),
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.files.length,
        onPageChanged: (page) => setState(() => _page = page),
        itemBuilder: (context, index) => switch (widget.files[index]) {
          final f when !f.exists => const _MissingFile(),
          final f when f.isVideo => _FileVideo(
            key: ValueKey(f.path),
            path: f.path,
            active: index == _page,
            onSize: (size) => _videoSizes[f.path] = size,
          ),
          final f => _ZoomableImage(key: ValueKey(f.path), path: f.path),
        },
      ),
    );
  }
}

class _MissingFile extends StatelessWidget {
  const _MissingFile();

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        const Icon(Symbols.broken_image, size: 40, color: Colors.white70),
        Text(
          context.t.download.file_missing,
          style: const TextStyle(color: Colors.white70),
        ),
      ],
    ),
  );
}

/// A downloaded video with play/pause and a seek bar. It plays while its page
/// is the one on screen and pauses when swiped away.
class _ZoomableImage extends StatefulWidget {
  const _ZoomableImage({required this.path, super.key});

  final String path;

  @override
  State<_ZoomableImage> createState() => _ZoomableImageState();
}

/// Pinch to zoom, or double-tap to zoom 2.5x on the tapped spot and back.
class _ZoomableImageState extends State<_ZoomableImage> {
  final _transform = TransformationController();
  var _tap = Offset.zero;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    if (_transform.value.getMaxScaleOnAxis() > 1.01) {
      _transform.value = Matrix4.identity();
      return;
    }
    const scale = 2.5;
    _transform.value = Matrix4.identity()
      ..translateByDouble(
        -_tap.dx * (scale - 1),
        -_tap.dy * (scale - 1),
        0,
        1,
      )
      ..scaleByDouble(scale, scale, 1, 1);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onDoubleTapDown: (d) => _tap = d.localPosition,
    onDoubleTap: _toggleZoom,
    child: InteractiveViewer(
      transformationController: _transform,
      maxScale: 5,
      child: Center(
        child: Image.file(
          File(widget.path),
          errorBuilder: (_, _, _) => const _MissingFile(),
        ),
      ),
    ),
  );
}

const _kSpeeds = [0.25, 0.5, 1.0, 1.5, 2.0];

class _FileVideo extends ConsumerStatefulWidget {
  const _FileVideo({
    required this.path,
    required this.active,
    required this.onSize,
    super.key,
  });

  final String path;
  final bool active;
  final ValueChanged<Size> onSize;

  @override
  ConsumerState<_FileVideo> createState() => _FileVideoState();
}

class _FileVideoState extends ConsumerState<_FileVideo> {
  BooruPlayer? _player;
  final _subscriptions = <StreamSubscription<Object?>>[];
  var _position = Duration.zero;
  var _duration = Duration.zero;
  var _playing = false;
  var _dragging = false;
  var _speed = 1.0;

  void _attach(BooruPlayer player) {
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    _subscriptions
      ..clear()
      ..addAll([
        player.positionStream.listen((p) {
          if (mounted && !_dragging) setState(() => _position = p);
        }),
        player.durationStream.listen((d) {
          if (mounted) setState(() => _duration = d);
        }),
        player.playingStream.listen((p) {
          if (mounted) setState(() => _playing = p);
        }),
      ]);
    _player = player;
    if ((player.width, player.height) case (final w?, final h?)) {
      widget.onSize(Size(w.toDouble(), h.toDouble()));
    }
    setState(() {
      _duration = player.duration;
      _playing = player.isPlaying;
    });
    if (widget.active) unawaited(player.play());
  }

  @override
  void didUpdateWidget(_FileVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active == widget.active) return;
    final player = _player;
    if (player == null) return;
    unawaited(widget.active ? player.play() : player.pause());
  }

  @override
  void dispose() {
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  void _toggle() {
    final player = _player;
    if (player == null) return;
    unawaited(_playing ? player.pause() : player.play());
  }

  void _skip(int seconds) {
    final player = _player;
    if (player == null) return;
    final target = _position + Duration(seconds: seconds);
    final clamped = target < Duration.zero
        ? Duration.zero
        : target > _duration
        ? _duration
        : target;
    setState(() => _position = clamped);
    unawaited(player.seek(clamped));
  }

  void _setSpeed(double speed) {
    setState(() => _speed = speed);
    unawaited(_player?.setPlaybackSpeed(speed));
  }

  @override
  Widget build(BuildContext context) {
    final colors = ref.watch(
      imageViewerSettingsProvider.select((s) => s.seekBarColors),
    );
    final sound = ref.watch(globalSoundStateProvider);
    final ready = _player != null;

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggle,
            child: BooruVideo(
              url: Uri.file(widget.path).toString(),
              aspectRatio: null,
              sound: ref.watch(globalSoundStateProvider),
              videoPlayerEngine: VideoPlayerEngine.videoPlayerPlugin,
              shouldInitialize: widget.active || _player != null,
              onVideoPlayerCreated: _attach,
              onVideoPlayerDisposed: () => _player = null,
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: Container(
              color: Colors.black45,
              padding: const EdgeInsets.fromLTRB(4, 0, 12, 4),
              child: Row(
                children: [
                  IconButton(
                    color: Colors.white,
                    icon: const Icon(Symbols.replay_5),
                    onPressed: ready ? () => _skip(-5) : null,
                  ),
                  IconButton(
                    color: Colors.white,
                    icon: Icon(_playing ? Symbols.pause : Symbols.play_arrow),
                    onPressed: ready ? _toggle : null,
                  ),
                  IconButton(
                    color: Colors.white,
                    icon: const Icon(Symbols.forward_5),
                    onPressed: ready ? () => _skip(5) : null,
                  ),
                  // Fixed width, so the bar doesn't move as the time changes.
                  SizedBox(
                    width: 96,
                    child: Text(
                      '${_time(_position)} / ${_time(_duration)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Expanded(
                    child: SizedBox(
                      height: 28,
                      child: VideoProgressBar(
                        duration: _duration,
                        position: _position,
                        // A local file is all there.
                        buffered: [DurationRange(Duration.zero, _duration)],
                        onDragStart: () => _dragging = true,
                        onDragEnd: () => _dragging = false,
                        seekTo: (position) {
                          setState(() => _position = position);
                          unawaited(_player?.seek(position));
                        },
                        barHeight: 5,
                        handleHeight: 6,
                        drawShadow: true,
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        playedColor: colors.played,
                        bufferedColor: colors.loaded.withValues(alpha: 0.85),
                        handleColor: colors.played,
                      ),
                    ),
                  ),
                  PopupMenuButton<double>(
                    tooltip: context.t.download.file_info.speed,
                    initialValue: _speed,
                    onSelected: _setSpeed,
                    itemBuilder: (_) => [
                      for (final s in _kSpeeds)
                        PopupMenuItem(value: s, child: Text('${s}x')),
                    ],
                    child: SizedBox(
                      width: 44,
                      child: Text(
                        '${_speed}x',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    color: Colors.white,
                    icon: Icon(sound ? Symbols.volume_up : Symbols.volume_off),
                    onPressed: () =>
                        ref.read(globalSoundStateProvider.notifier).toggle(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String _time(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}
